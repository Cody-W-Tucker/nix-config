{ den, ... }:
{
  den.aspects.work.server.includes = [ den.aspects.msgboard ];

  den.aspects.msgboard = {
    meta.need = "I have a message board at home where people and agents can share channels, threads and tasks.";

    nixos =
      {
        config,
        lib,
        mkNginxVhost,
        pkgs,
        ...
      }:
      let
        inherit (config.codyos.site) domain;
        host = "board.${domain}";
        port = 8765;
        user = "msgboard";
        dataDir = "/var/lib/msgboard";
        msgboard = lib.getExe pkgs.msgboard;
      in
      {
        codyos.homepage.cards.Msgboard = {
          group = "Work";
          order = 45;
          card = {
            href = "https://${host}";
            icon = "mdi-forum-outline";
            description = "Message Board";
          };
        };

        environment.systemPackages = [ pkgs.msgboard ];

        users.users.${user} = {
          isSystemUser = true;
          group = user;
          home = dataDir;
        };
        users.groups.${user} = { };

        systemd.services.msgboard = {
          description = "Message board for people and agents";
          wantedBy = [ "multi-user.target" ];
          unitConfig = {
            StartLimitBurst = 5;
            StartLimitIntervalSec = "1min";
          };
          serviceConfig = {
            User = user;
            Group = user;
            StateDirectory = "msgboard";
            StateDirectoryMode = "0700";
            UMask = "0077";
            ExecStartPre = "${msgboard} init --data-dir ${dataDir}";
            ExecStart = "${msgboard} serve --data-dir ${dataDir} --port ${toString port}";
            Restart = "on-failure";
            RestartSec = 5;
            NoNewPrivileges = true;
            PrivateDevices = true;
            PrivateTmp = true;
            ProtectHome = true;
            ProtectSystem = "strict";
          };
        };

        services.nginx.virtualHosts = mkNginxVhost {
          inherit host port;
          allowGrokbot = true;
          locationExtraConfig = ''
            client_max_body_size 2G;
          '';
        };

        services.restic.backups.nas-files = {
          paths = [ dataDir ];
          exclude = map (suffix: "${dataDir}/${suffix}") [
            "board.db"
            "board.db-wal"
            "board.db-shm"
            "board.db.pre-*.bak"
            "blobs/tmp"
            "storage-cache"
          ];
        };

        nas.backups.sqlite = [
          {
            name = "msgboard";
            source = "${dataDir}/board.db";
            filename = "board.db";
          }
        ];
      };
  };
}
