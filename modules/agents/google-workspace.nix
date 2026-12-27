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

  gmailTriageText =
    builtins.replaceStrings
      [
        "description: \"Gmail: Show unread inbox summary (sender, subject, date).\""
        "    cliHelp: \"gws gmail +triage --help\""
        "Show unread inbox summary (sender, subject, date)"
        "Show unread inbox summary"
        "gws gmail +triage --help"
        "gws gmail +triage\n```"
        "```bash\ngws gmail +triage\n"
        "| `--query` | — | — | Gmail search query (default: is:unread) |"
        "gws gmail +triage --max 5 --query 'from:boss'"
        "gws gmail +triage --format json | jq '.[].subject'"
        "gws gmail +triage --labels"
      ]
      [
        "description: \"Gmail: Show inbox summary (sender, subject, date).\""
        "    cliHelp: \"gws gmail +triage --query 'in:inbox' --help\""
        "Show inbox summary (sender, subject, date)"
        "Show inbox summary"
        "gws gmail +triage --query 'in:inbox' --help"
        "gws gmail +triage --query 'in:inbox'\n```"
        "```bash\ngws gmail +triage --query 'in:inbox'\n"
        "| `--query` | — | — | Gmail search query (recommended: in:inbox) |"
        "gws gmail +triage --max 5 --query 'in:inbox from:boss'"
        "gws gmail +triage --query 'in:inbox' --format json | jq '.[].subject'"
        "gws gmail +triage --query 'in:inbox' --labels"
      ]
      (builtins.readFile (googleWorkspaceSkillsRoot + "/gws-gmail-triage/SKILL.md"));

  skillDirs =
    pkgs:
    pkgs.lib.genAttrs gwsSkillNames (
      name:
      if name == "gws-gmail-triage" then
        pkgs.writeTextDir "SKILL.md" gmailTriageText
      else
        googleWorkspaceSkillsRoot + "/${name}"
    );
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
        codyos.hermes-agent.services.google-workspace = {
          use = "Cody's Gmail, Calendar, Drive, Docs and Sheets.";
          via = "the `gws` command and its `gws-*` skills";
        };

        environment.etc."hermes/skills/google-workspace".source =
          pkgs.linkFarm "hermes-google-workspace-skills"
            (
              lib.mapAttrsToList (name: path: {
                name = "tools/${name}";
                inherit path;
              }) (skillDirs pkgs)
            );

        sops.secrets."hermes-gws-oauth" = lib.mkIf enrolled {
          sopsFile = encryptedCredentials;
          format = "yaml";
          key = "oauth";
          restartUnits = [ "hermes-gws-token.service" ];
        };

        services.hermes-agent.extraPackages = [ wrapper ];

        systemd = {
          tmpfiles.rules = [
            "d ${tokenDir} 0750 root ${cfg.group} - -"
            "d ${cacheDir} 0700 ${cfg.user} ${cfg.group} - -"
          ];

          services = {
            hermes-agent.serviceConfig.ReadWritePaths = [ cacheDir ];

            hermes-gws-token = lib.mkIf enrolled {
              description = "Refresh Hermes's Google Workspace access token";
              after = [
                "network-online.target"
                "systemd-tmpfiles-setup.service"
              ];
              wants = [ "network-online.target" ];
              unitConfig.ConditionPathExists = credentials;
              environment.SSL_CERT_FILE = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
              serviceConfig = {
                Type = "oneshot";
                ExecStart = "${lib.getExe pkgs.python3} ${./_gws-refresh.py} ${credentials} ${token} ${cfg.group}";
                ProtectSystem = "strict";
                ProtectHome = true;
                PrivateTmp = true;
                NoNewPrivileges = true;
                ReadWritePaths = [ tokenDir ];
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
