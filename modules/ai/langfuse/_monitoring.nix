{
  config,
  lib,
  pkgs,
  ...
}:
let
  port = 18889;
  directory = "/run/langfuse-metrics";
  log = "/var/log/nginx/langfuse-api.log";
  dashboard = (pkgs.formats.json { }).generate "langfuse.json" (import ./_dashboard.nix);
in
{
  services = {
    opentelemetry-collector.settings.service.telemetry.metrics = {
      level = lib.mkForce "detailed";
      readers = [
        {
          pull.exporter.prometheus = {
            host = "127.0.0.1";
            inherit port;
          };
        }
      ];
    };

    nginx.appendHttpConfig = ''
      map "$host:$uri" $langfuse_api {
        default 0;
        "~^langfuse\.${lib.escapeRegex config.codyos.site.domain}:/api/" 1;
      }
      log_format langfuse_api '$status $request_time';
      access_log ${log} langfuse_api if=$langfuse_api;
    '';

    prometheus = {
      scrapeConfigs = [
        {
          job_name = "langfuse-collector";
          scrape_interval = "15s";
          static_configs = [
            {
              targets = [ "127.0.0.1:${toString port}" ];
              labels.host = config.networking.hostName;
            }
          ];
        }
      ];
      exporters = {
        node.extraFlags = [ "--collector.textfile.directory=${directory}" ];
        nginxlog.settings.namespaces = [
          {
            name = "langfuse_api";
            format = "$status $request_time";
            source.files = [ log ];
            histogram_buckets = [
              0.05
              0.1
              0.25
              0.5
              1
              2
              5
              10
              30
              60
            ];
          }
        ];
      };
    };

    grafana.provision.dashboards.settings.providers = [
      {
        name = "langfuse";
        options.path = pkgs.linkFarm "langfuse-dashboard" { "langfuse.json" = dashboard; };
      }
    ];
  };

  systemd = {
    tmpfiles.rules = [ "d ${directory} 0755 root root -" ];
    services.langfuse-metrics = {
      description = "Measure Langfuse ingestion, ClickHouse queries and container usage";
      after = [ "docker-clickhouse.service" ];
      path = [ pkgs.docker ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.python3}/bin/python3 ${./langfuse-metrics.py} ${directory}";
        TimeoutStartSec = "40s";
        ProtectSystem = "strict";
        ReadWritePaths = [ directory ];
        ProtectHome = true;
        PrivateTmp = true;
        NoNewPrivileges = true;
        RestrictAddressFamilies = [ "AF_UNIX" ];
      };
    };
    timers.langfuse-metrics = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "minutely";
        AccuracySec = "5s";
      };
    };
  };
}
