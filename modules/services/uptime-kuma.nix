{ den, ... }:
{
  den.aspects.work.server.includes = [ den.aspects.uptime-kuma ];

  den.aspects.uptime-kuma = {
    meta.need = {
      experience = "I find out when a customer's website goes down.";
      partOf = "monitoring";
    };

    nixos =
      {
        config,
        mkNginxVhost,
        ...
      }:

      let
        inherit (config.codyos.site) domain;
      in
      {
        codyos.homepage.cards.UptimeKuma = {
          group = "Work";
          order = 80;
          card = {
            href = "https://uptime.${domain}";
            icon = "uptime-kuma";
            description = "Uptime Monitoring";
          };
        };

        services.uptime-kuma = {
          enable = true;
          settings = {
            UPTIME_KUMA_HOST = "127.0.0.1";
            UPTIME_KUMA_PORT = "3002";
          };
        };

        services.nginx.virtualHosts = mkNginxVhost {
          host = "uptime.${domain}";
          port = config.services.uptime-kuma.settings.UPTIME_KUMA_PORT;
          proxyWebsockets = true;
          sso = true;
          ssoBypass = [ "/api/push/" ];
        };

        nas.backups.sqlite = [
          {
            name = "uptime-kuma";
            source = "/var/lib/uptime-kuma/kuma.db";
          }
        ];
      };
  };
}
