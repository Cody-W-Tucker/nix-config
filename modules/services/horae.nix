{ den, inputs, ... }:
{
  den.aspects = {
    work.includes = [ den.aspects.horae ];
    harness.includes = [ den.aspects.horae.client ];

    horae = {
      meta.need = "I track contract hours so I can bill clients and get paid.";

      nixos =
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
        in
        {
          imports = [ inputs.horae.nixosModules.horae ];

          codyos.homepage.cards.Horae = {
            group = "Work";
            order = 55;
            card = {
              href = "https://${host}";
              icon = "mdi-clock-outline";
              description = "Time Tracking";
            };
          };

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
              package = inputs.horae.packages.${pkgs.stdenv.hostPlatform.system}.default;
              inherit port;
              database.backup.enable = false;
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
        };

      client.provides.to-users.homeManager =
        { config, osConfig, ... }:
        {
          sops = {
            secrets."horae-agents-token" = { };
            templates."horae-agents-env".content = ''
              HORAE_URL=https://time.${osConfig.codyos.site.domain}
              if [ -z "''${NO_MISTAKES_GATE:-}''${GNHF_SLEEP_INHIBITED:-}" ]; then
              HORAE_TOKEN=${config.sops.placeholder."horae-agents-token"}
              else
              unset HORAE_TOKEN
              fi
            '';
          };

          codyos.harness = {
            agentEnvFiles = [ config.sops.templates."horae-agents-env".path ];
            skills.horae = ./horae/SKILL.md;
          };
        };
    };

    hermes-cody.nixos =
      { config, pkgs, ... }:
      {
        sops.secrets."horae-hermes-token" = { };

        services.hermes-agent.environment.HORAE_URL = "https://time.${config.codyos.site.domain}";

        codyos.hermes-agent = {
          extraEnvLines = [ "HORAE_TOKEN=${config.sops.placeholder."horae-hermes-token"}" ];
          services.horae = {
            use = "Cody's billable hours, timers and invoices.";
            via = "its API at `$HORAE_URL/api/v1`; follow the `horae` skill";
          };
        };

        environment.etc."hermes/skills/horae".source = pkgs.linkFarm "hermes-horae-skills" {
          "tools/horae/SKILL.md" = ./horae/SKILL.md;
        };
      };
  };
}
