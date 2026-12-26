{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.mealie ];

  den.aspects.mealie = {
    meta.need = "We keep and find our household recipes.";

    nixos =
      {
        config,
        mkNginxVhost,
        ...
      }:

      let
        inherit (config.codyos.site) domain;
        cfg = config.services.mealie;
        host = "mealie.${domain}";
        autheliaUser = config.services.authelia.instances.main.user;
      in
      {
        codyos.homepage.cards.Mealie = {
          group = "Tools";
          order = 56;
          card = {
            href = "https://${host}";
            icon = "mealie";
            description = "Recipes";
          };
        };

        sops = {
          secrets = {
            "mealie-oidc-client-secret" = { };
            "mealie-oidc-client-secret-hash" = {
              owner = autheliaUser;
            };
          };

          templates."mealie-env" = {
            content = ''
              OIDC_CLIENT_SECRET=${config.sops.placeholder."mealie-oidc-client-secret"}
            '';
          };
        };

        services = {
          authelia.instances.main.settings.identity_providers.oidc.clients = [
            {
              client_id = "mealie";
              client_name = "Mealie";
              client_secret = ''{{ secret "${config.sops.secrets."mealie-oidc-client-secret-hash".path}" }}'';
              public = false;
              authorization_policy = "one_factor";
              require_pkce = true;
              pkce_challenge_method = "S256";
              redirect_uris = [ "https://${host}/login" ];
              scopes = [
                "openid"
                "profile"
                "email"
              ];
              response_types = [ "code" ];
              grant_types = [ "authorization_code" ];
              token_endpoint_auth_method = "client_secret_basic";
            }
          ];

          mealie = {
            enable = true;
            credentialsFile = config.sops.templates."mealie-env".path;
            settings = {
              BASE_URL = "https://${host}";
              OIDC_AUTH_ENABLED = "true";
              OIDC_SIGNUP_ENABLED = "true";
              OIDC_CONFIGURATION_URL = "https://auth.${domain}/.well-known/openid-configuration";
              OIDC_CLIENT_ID = "mealie";
              OIDC_PROVIDER_NAME = "Authelia";
              OIDC_AUTO_REDIRECT = "true";
              OIDC_REMEMBER_ME = "true";
            };
          };

          nginx.virtualHosts = mkNginxVhost {
            inherit host;
            inherit (cfg) port;
          };
        };

        nas.backups.sqlite = [
          {
            name = "mealie";
            source = "/var/lib/mealie/mealie.db";
          }
        ];
      };
  };
}
