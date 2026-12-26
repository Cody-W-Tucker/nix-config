{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.actual-budget ];

  den.aspects.actual-budget = {
    meta.need = "I track my budget and spending in Actual.";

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
        codyos.homepage.cards.ActualBudget = {
          group = "Tools";
          order = 50;
          card = {
            href = "https://budget.${domain}";
            icon = "https://budget.${domain}/favicon.ico";
            description = "Personal Budget";
          };
        };

        services.actual = {
          enable = true;
          settings.port = 5006;
          settings.hostname = "127.0.0.1";
        };

        services.nginx.virtualHosts = mkNginxVhost {
          host = "budget.${domain}";
          port = config.services.actual.settings.port;
          proxyWebsockets = true;
        };

        nas.backups.sqlite = [
          {
            name = "actual";
            source = "/var/lib/actual/server-files/account.sqlite";
          }
        ];
      };
  };
}
