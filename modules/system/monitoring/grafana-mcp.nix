{ den, ... }:
{
  den.aspects = {
    monitoring-stack.includes = [ den.aspects.grafana-mcp.server ];
    coding-agents.workstation.includes = [ den.aspects.grafana-mcp.client ];

    grafana-mcp = {
      server.provides.to-users.homeManager =
        {
          config,
          lib,
          osConfig,
          pkgs,
          ...
        }:
        let
          launcher = ".local/libexec/grafana-mcp";
          grafanaMcp = pkgs.writeShellApplication {
            name = "grafana-mcp";
            text = ''
              export GRAFANA_URL="http://127.0.0.1:${toString osConfig.services.grafana.settings.server.http_port}"
              GRAFANA_SERVICE_ACCOUNT_TOKEN="$(< ${lib.escapeShellArg config.sops.secrets.grafana-mcp-token.path})"
              export GRAFANA_SERVICE_ACCOUNT_TOKEN
              exec ${lib.getExe pkgs.mcp-grafana}
            '';
          };
        in
        {
          sops.secrets.grafana-mcp-token = { };
          home.file.${launcher}.source = lib.getExe grafanaMcp;
          programs.mcp.servers.grafana.command = lib.getExe grafanaMcp;
        };

      client.provides.to-users.homeManager =
        { lib, pkgs, ... }:
        {
          programs.mcp.servers.grafana = {
            command = lib.getExe pkgs.openssh;
            args = [
              "-T"
              "-o"
              "BatchMode=yes"
              "nas"
              ''exec "$HOME/.local/libexec/grafana-mcp"''
            ];
          };
        };
    };
  };
}
