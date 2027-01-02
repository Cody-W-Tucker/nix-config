{ den, ... }:
{
  den.aspects.network.gateway.includes = [ den.aspects.authelia ];

  den.aspects.authelia.nixos =
    {
      config,
      lib,
      mkNginxVhost,
      pkgs,
      ...
    }:
    let
      inherit (config.codyos.site) domain user;
      host = "auth.${domain}";
      port = 9092;
      instance = config.services.authelia.instances.main;
      stateDir = "/var/lib/${instance.user}";
      usersFile = "/run/${instance.user}/users.json";
      usersTemplate = pkgs.writeText "authelia-users.json" (
        builtins.toJSON {
          users.${user.name} = {
            displayname = user.name;
            inherit (user) email;
          };
        }
      );
    in
    {
      sops.secrets = {
        "authelia-jwt-secret" = { };
        "authelia-session-secret" = { };
        "authelia-storage-key" = { };
        "authelia-oidc-hmac-secret" = {
          owner = instance.user;
        };
        "authelia-oidc-jwks-key" = {
          owner = instance.user;
        };
      };

      systemd.services.${instance.user} = {
        preStart = lib.mkBefore ''
          ${lib.getExe pkgs.jq} --rawfile hash "$CREDENTIALS_DIRECTORY/password-hash" \
            '.users[].password = ($hash | rtrimstr("\n"))' ${usersTemplate} > ${usersFile}
        '';
        serviceConfig = {
          LoadCredential = "password-hash:${config.sops.secrets."codyt-password".path}";
          RuntimeDirectory = instance.user;
          RuntimeDirectoryMode = "0700";
          UMask = "0077";
        };
      };

      services.authelia.instances.main = {
        enable = true;
        environmentVariables.X_AUTHELIA_CONFIG_FILTERS = "template";
        secrets = {
          jwtSecretFile = config.sops.secrets."authelia-jwt-secret".path;
          sessionSecretFile = config.sops.secrets."authelia-session-secret".path;
          storageEncryptionKeyFile = config.sops.secrets."authelia-storage-key".path;
          oidcHmacSecretFile = config.sops.secrets."authelia-oidc-hmac-secret".path;
          oidcIssuerPrivateKeyFile = config.sops.secrets."authelia-oidc-jwks-key".path;
        };
        settings = {
          theme = "auto";
          server.address = "tcp://127.0.0.1:${toString port}/";
          authentication_backend = {
            password_change.disable = true;
            password_reset.disable = true;
            file.path = usersFile;
          };
          access_control = {
            default_policy = "deny";
            rules = [
              {
                domain = [ "*.${domain}" ];
                policy = "one_factor";
              }
            ];
          };
          session.cookies = [
            {
              inherit domain;
              authelia_url = "https://${host}";
              default_redirection_url = "https://${domain}";
            }
          ];
          storage.local.path = "${stateDir}/db.sqlite3";
          notifier.filesystem.filename = "${stateDir}/notification.txt";
        };
      };

      services.nginx.virtualHosts = mkNginxVhost {
        inherit host port;
      };

      nas.backups.sqlite = [
        {
          name = "authelia";
          source = "${stateDir}/db.sqlite3";
        }
      ];
    };
}
