{ den, ... }:
let
  endpoint = import ../ai/hermes/_hermes-cody-endpoint.nix;
  qmdEnv = {
    QMD_LLAMA_GPU = "vulkan";
    VK_ICD_FILENAMES = "/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json";
  };
in
{
  den.aspects = {
    harness.includes = [ den.aspects.qmd.client ];
    notes.server.includes = [ den.aspects.qmd.server ];
    hermes-cody.includes = [ den.aspects.qmd.hermes ];

    qmd = {
      client.provides.to-users.homeManager =
        {
          host,
          inputs,
          lib,
          pkgs,
          ...
        }:
        {
          programs.mcp.servers.qmd =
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
        };

      hermes = {
        nixos = {
          services.hermes-agent.mcpServers.qmd.url = "http://127.0.0.1:${toString endpoint.qmdPort}/mcp";

          codyos.hermes-agent = {
            localLoopbackPorts = [ endpoint.qmdPort ];
            services.qmd = {
              use = "Search over Cody's notes in `/mnt/knowledge`.";
              via = "the `qmd` MCP server";
            };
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
                Environment = lib.mapAttrsToList (n: v: "${n}=${v}") qmdEnv;
                Restart = "on-failure";
                RestartSec = 10;
              };
              Install.WantedBy = [ "default.target" ];
            };
          };
      };

      server.provides.to-users.homeManager =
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
          home.packages = [ qmd ];

          systemd.user = {
            services.qmd-index = {
              Unit.Description = "Refresh the QMD index of Cody's notes";
              Service = {
                Type = "oneshot";
                ExecStart = [
                  "${lib.getExe qmd} update"
                  "${lib.getExe qmd} embed"
                ];
                Environment = lib.mapAttrsToList (n: v: "${n}=${v}") qmdEnv;
              };
            };

            timers.qmd-index = {
              Unit.Description = "Refresh the QMD index of Cody's notes hourly";
              Timer = {
                OnCalendar = "hourly";
                Persistent = true;
              };
              Install.WantedBy = [ "timers.target" ];
            };
          };
        };
    };
  };
}
