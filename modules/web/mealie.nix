{ den, ... }:
{
  den.aspects = {
    nas.includes = [ den.aspects.mealie ];
    mealie.meta.need = "We keep and find our household recipes.";
  };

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
