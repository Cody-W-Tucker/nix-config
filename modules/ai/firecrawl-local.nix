{
  den,
  inputs,
  ...
}:
let
  hostAddress = "127.0.0.1";
  port = 18094;
  apiUrl = "http://${hostAddress}:${toString port}";
in
{
  den.aspects = {
    nas.includes = [ den.aspects.firecrawl-local.server ];
    hermes-agent.includes = [ den.aspects.firecrawl-local.hermes ];
    harness.includes = [ den.aspects.firecrawl-local.client ];

    firecrawl-local = {
      server.nixos =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          package = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.firecrawl-local;
        in
        {
          sops.secrets.firecrawl-api-key = { };
          sops.templates.firecrawl-local-env = {
            content = ''
              FIRECRAWL_API_KEY=${config.sops.placeholder.firecrawl-api-key}
              FIRECRAWL_LOCAL_TOKEN=${config.sops.placeholder.firecrawl-api-key}
            '';
            restartUnits = [ "firecrawl-local.service" ];
          };

          systemd.services.firecrawl-local = {
            description = "Firecrawl Local web extraction API";
            wantedBy = [ "multi-user.target" ];
            wants = [ "network-online.target" ];
            after = [ "network-online.target" ];
            environment = {
              FIRECRAWL_CLOUD = "auto";
              FIRECRAWL_LOCAL_HOME = "/var/lib/firecrawl-local";
              FIRECRAWL_LOCAL_ALLOW_PRIVATE = "false";
            };
            serviceConfig = {
              ExecStart = "${lib.getExe package} serve --host ${hostAddress} --port ${toString port}";
              EnvironmentFile = config.sops.templates.firecrawl-local-env.path;
              DynamicUser = true;
              StateDirectory = "firecrawl-local";
              PrivateTmp = true;
              ProtectHome = true;
              Restart = "on-failure";
            };
          };
        };

      hermes.nixos =
        { config, ... }:
        {
          sops.templates.hermes-firecrawl-env = {
            content = ''
              FIRECRAWL_API_KEY=${config.sops.placeholder.firecrawl-api-key}
            '';
            restartUnits = [ "hermes-agent.service" ];
          };

          services.hermes-agent = {
            environment.FIRECRAWL_API_URL = apiUrl;
            environmentFiles = [ config.sops.templates.hermes-firecrawl-env.path ];
          };

          codyos.hermes-agent.services.firecrawl = {
            use = "Extract public web pages and crawl sites locally, with Firecrawl Cloud fallback.";
            via = "the built-in web extraction and crawl tools";
          };
        };

      client.homeManager =
        {
          config,
          host,
          lib,
          pkgs,
          ...
        }:
        let
          mcp = pkgs.writeShellApplication {
            name = "firecrawl-nas-mcp";
            text = ''
              export FIRECRAWL_API_URL=${lib.escapeShellArg apiUrl}
              FIRECRAWL_API_KEY="$(< ${lib.escapeShellArg config.sops.secrets.firecrawl-api-key.path})"
              export FIRECRAWL_API_KEY
              exec ${lib.getExe pkgs.unstable.firecrawl-mcp}
            '';
          };
        in
        {
          sops.secrets.firecrawl-api-key = lib.mkIf host.localAi { mode = "0400"; };
          home.packages = lib.optional host.localAi mcp;

          programs.mcp.servers.firecrawl =
            if host.localAi then
              {
                command = lib.getExe mcp;
              }
            else
              {
                command = lib.getExe pkgs.openssh;
                args = [
                  "-T"
                  "-o"
                  "BatchMode=yes"
                  "nas"
                  "firecrawl-nas-mcp"
                ];
              };
        };
    };
  };
}
