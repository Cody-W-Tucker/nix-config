{ den, ... }:
{
  den.aspects = {
    harness.desktop.includes = [ den.aspects.deja.beast ];

    deja.beast.provides.to-users.homeManager = {
      xdg.configFile."deja/exclude".text = ''
        harness:pi
      '';
    };

    harness.provides.to-users.homeManager =
      {
        host,
        inputs,
        lib,
        osConfig,
        pkgs,
        ...
      }:
      let
        deja = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.deja-vu;
        embedding = import ./_deja-embedding.nix (
          if host.localAi then "127.0.0.1" else osConfig.codyos.site.hosts.nas.tailscale
        );
        # Deja names a project by its last two folders: here the repository's code and the run's.
        pipelineRun = "${lib.strings.replicate 12 "[0-9a-f]"}/01${lib.strings.replicate 24 "?"}";
        dejaMcp = pkgs.writeShellApplication {
          name = "deja-mcp";
          runtimeInputs = [ pkgs.sqlite ];
          text = ''
            ${lib.concatStringsSep "\n" (
              lib.mapAttrsToList (name: value: "export ${name}=${lib.escapeShellArg value}") embedding
            )}
            exec ${lib.getExe deja} mcp
          '';
        };
      in
      {
        home = {
          sessionVariables = embedding;
          packages = [
            deja
            pkgs.sqlite
          ];
        };

        xdg.configFile."deja/exclude".text = ''
          harness:claude
          ${pipelineRun}
        '';

        codyos.harness.skills.deja-search = "${deja.src}/skills/deja-search";

        programs.mcp.servers.deja.command = lib.getExe dejaMcp;

        programs.opencode.settings.plugins = [
          {
            package = "${deja.src}/extensions/opencode";
            options = {
              autoRecall = true;
              tools = false;
            };
          }
        ];
      };

    hermes-cody.nixos =
      {
        config,
        inputs,
        lib,
        pkgs,
        ...
      }:
      let
        cfg = config.services.hermes-agent;
        owner = config.codyos.site.user;
        port = 8788;
        deja = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.deja-vu;
      in
      {
        services.hermes-agent.mcpServers.deja.url = "http://127.0.0.1:${toString port}/mcp";

        systemd.services.hermes-deja-mcp = {
          description = "Read-only search over Cody's agent sessions, for Hermes";
          wantedBy = [ "multi-user.target" ];
          after = [ "home-manager-${owner.name}.service" ];
          path = [ pkgs.sqlite ];
          environment.DEJA_POLICY_FILE = pkgs.writeText "hermes-deja-policy.json" (
            builtins.toJSON {
              activations = {
                mcp.imported = false;
                search.imported = false;
              };
            }
          );
          serviceConfig = {
            User = owner.name;
            SupplementaryGroups = [ cfg.group ];
            ExecStart = "${lib.getExe deja} mcp --context-search --http 127.0.0.1:${toString port}";
            Restart = "on-failure";
            RestartSec = 10;
            NoNewPrivileges = true;
          };
        };
      };
  };
}
