{ den, inputs, ... }:

let
  googleWorkspaceSkillsRoot = inputs.googleworkspace-cli + "/skills";

  gwsSkillNames = [
    "gws-shared"
    "gws-calendar"
    "gws-calendar-agenda"
    "gws-calendar-insert"
    "gws-gmail"
    "gws-gmail-read"
    "gws-gmail-reply"
    "gws-gmail-send"
    "gws-gmail-triage"
    "gws-people"
    "gws-tasks"
  ];

  cli = pkgs: inputs.googleworkspace-cli.packages.${pkgs.stdenv.hostPlatform.system}.gws;
in
{
  den.aspects.google-workspace = {
    desktop.provides.to-users.homeManager =
      { pkgs, ... }:
      {
        home.packages = [ (cli pkgs) ];
      };

    hermes.includes = [ den.aspects.google-workspace.desktop ];

    hermes.nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        cfg = config.services.hermes-agent;
        gws = cli pkgs;
        encryptedCredentials = inputs.nixos-secrets + "/secrets/hermes-gws.yaml";
        enrolled = builtins.pathExists encryptedCredentials;
        credentials = config.sops.secrets."hermes-gws-oauth".path;
        tokenDir = "/run/hermes-gws";
        cacheDir = "/run/hermes-gws-cache";
        token = "${tokenDir}/access-token";
        wrapper = pkgs.writeShellScriptBin "gws" ''
          export GOOGLE_WORKSPACE_CLI_CONFIG_DIR=${cacheDir}
          if [[ ''${1-} == --help || ''${1-} == --version ]]; then
            exec ${lib.getExe gws} "$@"
          fi
          if [[ ! -s ${token} || ! -r ${token} ]]; then
            echo 'gws: no Hermes access token; check hermes-gws-token.timer and hermes-gws-token.service on the NAS.' >&2
            exit 1
          fi
          export GOOGLE_WORKSPACE_CLI_TOKEN="$(<${token})"
          exec ${lib.getExe gws} "$@"
        '';
      in
      {
        environment.etc."hermes/skills/google-workspace".source =
          pkgs.linkFarm "hermes-google-workspace-skills"
            (
              lib.mapAttrsToList (name: path: {
                name = "tools/${name}";
                inherit path;
              }) (lib.genAttrs gwsSkillNames (name: googleWorkspaceSkillsRoot + "/${name}"))
            );

        sops.secrets."hermes-gws-oauth" = lib.mkIf enrolled {
          sopsFile = encryptedCredentials;
          key = "oauth";
          restartUnits = [ "hermes-gws-token.service" ];
        };

        services.hermes-agent.extraPackages = [ wrapper ];

        systemd = {
          services = {
            hermes-agent.serviceConfig = {
              RuntimeDirectory = baseNameOf cacheDir;
              RuntimeDirectoryMode = "0700";
            };

            hermes-gws-token = lib.mkIf enrolled {
              description = "Refresh Hermes's Google Workspace access token";
              after = [ "network-online.target" ];
              wants = [ "network-online.target" ];
              unitConfig.ConditionPathExists = credentials;
              serviceConfig = {
                Type = "oneshot";
                Group = cfg.group;
                RuntimeDirectory = baseNameOf tokenDir;
                RuntimeDirectoryMode = "0750";
                RuntimeDirectoryPreserve = true;
                ExecStart = "${lib.getExe pkgs.python3} ${./_refresh-token.py} ${credentials} ${token} ${cfg.group}";
                ProtectSystem = "strict";
                ProtectHome = true;
                PrivateTmp = true;
                NoNewPrivileges = true;
              };
            };
          };

          timers.hermes-gws-token = lib.mkIf enrolled {
            wantedBy = [ "timers.target" ];
            timerConfig = {
              OnBootSec = "15s";
              OnCalendar = "*:0/20";
            };
          };
        };
      };
  };
}
