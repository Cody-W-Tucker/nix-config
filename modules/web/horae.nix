{ den, inputs, ... }:
{
  den.aspects = {
    nas.includes = [ den.aspects.horae ];
    horae.meta.need = "I track my time and projects in Horae.";
  };

  den.aspects.horae.nixos =
    {
      config,
      mkNginxVhost,
      pkgs,
      ...
    }:
    let
      inherit (config.codyos.site) domain user;
      host = "time.${domain}";
      port = 3040;
      autheliaUser = config.services.authelia.instances.main.user;
      emailDomain = builtins.elemAt (builtins.split "@" user.email) 2;
      horaePackage = (pkgs.extend (pkgs.lib.composeExtensions inputs.horae.overlays.shared-nixpkgs (
        _final: prev: {
          dioxus-cli = prev.dioxus-cli.override {
            wasm-bindgen-cli_0_2_127 = prev.wasm-bindgen-cli_0_2_126;
          };
        }
      ))).horae;
    in
    {
      imports = [ inputs.horae.nixosModules.horae ];

      sops = {
        secrets = {
          "horae-api-cursor-key" = { };
          "horae-oidc-client-secret" = { };
          "horae-oidc-client-secret-hash" = {
            owner = autheliaUser;
          };
        };

        templates."horae-env" = {
          content = ''
            HORAE_OIDC_CLIENT_SECRET=${config.sops.placeholder."horae-oidc-client-secret"}
          '';
        };
      };

      services = {
        authelia.instances.main.settings.identity_providers.oidc = {
          claims_policies.horae.id_token = [
            "email"
            "email_verified"
            "name"
            "preferred_username"
          ];
          clients = [
            {
              client_id = "horae";
              client_name = "Horae";
              client_secret = ''{{ secret "${config.sops.secrets."horae-oidc-client-secret-hash".path}" }}'';
              public = false;
              authorization_policy = "one_factor";
              claims_policy = "horae";
              redirect_uris = [ "https://${host}/auth/callback" ];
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
        };
        horae = {
          enable = true;
          package = horaePackage;
          inherit port;
          database = {
            createLocally = true;
            backup.enable = false;
          };
          secretKeyFile = config.sops.templates."horae-env".path;
          api.cursorKeyFile = config.sops.secrets."horae-api-cursor-key".path;
        };
        nginx.virtualHosts = mkNginxVhost {
          inherit host port;
        };
      };

      environment.systemPackages = [ config.services.horae.package ];

      systemd.services.horae.environment = {
        HORAE_OIDC_ISSUER = "https://auth.${domain}";
        HORAE_OIDC_CLIENT_ID = "horae";
        HORAE_OIDC_REDIRECT_URL = "https://${host}/auth/callback";
        HORAE_OIDC_AUTO_PROVISION_DOMAINS = emailDomain;
        HORAE_SECURE_COOKIES = "1";
      };

      codyos.homepage.cards.Horae = {
        group = "Tools";
        order = 55;
        card = {
          href = "https://${host}";
          icon = "mdi-clock-outline";
          description = "Time Tracking";
        };
      };
    };
}
