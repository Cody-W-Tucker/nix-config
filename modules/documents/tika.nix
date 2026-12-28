{ den, ... }:
{
  den.aspects = {
    paperless.includes = [ den.aspects.tika ];

    tika = {
      meta.need = {
        experience = "Paperless reads the text of the office files and email I drop in.";
        partOf = "paperless";
      };

      nixos =
        { config, mkNginxVhost, ... }:

        let
          inherit (config.codyos.site) domain;
        in
        {
          services.tika = {
            enable = true;
            listenAddress = "127.0.0.1";
          };

          services.nginx.virtualHosts = mkNginxVhost {
            host = "tika.${domain}";
            inherit (config.services.tika) port;
            sso = true;
            locationExtraConfig = ''
              proxy_set_header X-Tika-OCRLanguage "chi_sim+eng";
            '';
          };
        };
    };
  };
}
