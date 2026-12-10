{ den, ... }:
{
  den.aspects.harness.includes = [ den.aspects.monitoring.client ];

  den.aspects.monitoring.client.homeManager =
    {
      config,
      host,
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      onNas = host.name == "nas";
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
      sops.secrets.grafana-mcp-token = lib.mkIf onNas { };
      home.file = lib.mkIf onNas { ${launcher}.source = lib.getExe grafanaMcp; };

      programs.mcp.servers.grafana =
        if onNas then
          { command = lib.getExe grafanaMcp; }
        else
          {
            command = lib.getExe pkgs.openssh;
            args = [
              "-T"
              "-o"
              "BatchMode=yes"
              "nas"
              ''exec "$HOME/${launcher}"''
            ];
          };
    };
}
