{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.mealie ];

  den.aspects.mealie.nixos =
    {
      config,
      mkNginxVhost,
      ...
    }:

    let
      inherit (config.codyos.site) domain;
      cfg = config.services.mealie;
    in
    {
      playbook.needs.recipes = {
        experience = "I keep and find my recipes.";
        servedBy = [
          "services.mealie"
        ];
      };

      services.mealie.enable = true;

      services.nginx.virtualHosts = mkNginxVhost {
        host = "mealie.${domain}";
        inherit (cfg) port;
      };

      nas.backups.sqlite = [
        {
          name = "mealie";
          source = "/var/lib/mealie/mealie.db";
        }
      ];
    };
}
