{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.authelia ];

  den.aspects.authelia.nixos =
    {
      config,
      mkNginxVhost,
      ...
    }:
    let
      inherit (config.codyos.site) domain user;
      host = "auth.${domain}";
      port = 9091;
      instance = config.services.authelia.instances.main;
      stateDir = "/var/lib/${instance.user}";
      secretFor = name: {
        "authelia-${name}".owner = instance.user;
      };
    in
    {
      sops.secrets =
        secretFor "jwt-secret"
        // secretFor "session-secret"
        // secretFor "storage-key"
        // secretFor "password-hash";

      sops.templates."authelia-users" = {
        owner = instance.user;
        content = builtins.toJSON {
          users.${user.name} = {
            displayname = user.name;
            inherit (user) email;
            password = config.sops.placeholder."authelia-password-hash";
          };
        };
      };

      services.authelia.instances.main = {
        enable = true;
        secrets = {
          jwtSecretFile = config.sops.secrets."authelia-jwt-secret".path;
          sessionSecretFile = config.sops.secrets."authelia-session-secret".path;
          storageEncryptionKeyFile = config.sops.secrets."authelia-storage-key".path;
        };
        settings = {
          theme = "auto";
          server.address = "tcp://127.0.0.1:${toString port}/";
          authentication_backend = {
            password_change.disable = true;
            password_reset.disable = true;
            file.path = config.sops.templates."authelia-users".path;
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
