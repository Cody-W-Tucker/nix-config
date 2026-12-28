{
  den.aspects = {
    harness.homeManager =
      {
        config,
        host,
        inputs,
        lib,
        osConfig,
        pkgs,
        ...
      }:
      let
        qmdEnv = {
          QMD_LLAMA_GPU = "vulkan";
          VK_ICD_FILENAMES = "/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json";
        };
        karakeepMcp = pkgs.writeShellApplication {
          name = "karakeep-mcp";
          runtimeInputs = [ pkgs.nodejs ];
          text = ''
            export KARAKEEP_API_ADDR="https://karakeep.${osConfig.codyos.site.domain}"
            KARAKEEP_API_KEY="$(< ${config.sops.secrets.karakeep-api-key.path})"
            export KARAKEEP_API_KEY
            exec npx -y @karakeep/mcp "$@"
          '';
        };
        histerMcp = pkgs.writeShellApplication {
          name = "hister-mcp";
          text = ''
            HISTER_AUTH="Bearer $(< ${config.sops.secrets.hister-access-token.path})"
            export HISTER_AUTH
            exec ${
              lib.getExe inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.mcp-remote
            } "https://hister.${osConfig.codyos.site.domain}/mcp" \
              --header "Authorization:''${HISTER_AUTH}" "$@"
          '';
        };
      in
      {
        sops.secrets.karakeep-api-key = { };
        sops.secrets.hister-access-token = { };

        programs.mcp = {
          enable = true;
          servers = {
            karakeep.command = lib.getExe karakeepMcp;
            hister.command = lib.getExe histerMcp;
            qmd =
              if host.localAi then
                {
                  command = lib.getExe inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.qmd;
                  args = [ "mcp" ];
                  env = qmdEnv;
                }
              else
                {
                  command = lib.getExe pkgs.openssh;
                  args = [
                    "-T"
                    "-o"
                    "BatchMode=yes"
                    "nas"
                    "env ${lib.concatStringsSep " " (lib.mapAttrsToList (n: v: "${n}=${v}") qmdEnv)} qmd mcp"
                  ];
                };
            exa.url = "https://mcp.exa.ai/mcp";
            context7.command = lib.getExe pkgs.context7-mcp;
            gh_grep.url = "https://mcp.grep.app";
            nixos-option-search.command =
              lib.getExe
                inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system}.mcp-nixos;
          };
        };
      };

    hermes-cody =
      let
        endpoint = import ../agents/_hermes-cody-endpoint.nix;
      in
      {
        nixos = {
          services.hermes-agent.mcpServers.qmd.url = "http://127.0.0.1:${toString endpoint.qmdPort}/mcp";

          codyos.hermes-agent.services.qmd = {
            use = "Search over Cody's notes in `/mnt/knowledge`.";
            via = "the `qmd` MCP server";
          };
        };

        provides.to-users.homeManager =
          {
            inputs,
            lib,
            pkgs,
            ...
          }:
          let
            qmd = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.qmd;
          in
          {
            systemd.user.services.qmd-mcp = {
              Unit.Description = "QMD search over Cody's notes, for Hermes";
              Service = {
                ExecStart = "${lib.getExe qmd} mcp --http --host 127.0.0.1 --port ${toString endpoint.qmdPort}";
                Environment = [
                  "QMD_LLAMA_GPU=vulkan"
                  "VK_ICD_FILENAMES=/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json"
                ];
                Restart = "on-failure";
                RestartSec = 10;
              };
              Install.WantedBy = [ "default.target" ];
            };

            home.packages = [ qmd ];
          };
      };
  };
}
