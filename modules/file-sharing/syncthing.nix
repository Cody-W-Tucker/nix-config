{ den, ... }:
{
  den.aspects = {
    beast.includes = [ den.aspects.syncthing ];
    nas.includes = [
      den.aspects.syncthing
      den.aspects.syncthing.nginx
    ];

    syncthing.nixos =
      { config, lib, ... }:

      let
        inherit (config.codyos.site) user;
        share = "/mnt/backup/Share";
        homeFolders = [
          "Documents"
          "Music"
          "Pictures"
          "Videos"
        ];
      in
      {
        playbook.needs.shared-files = {
          experience = "My files stay in sync across my devices and are reachable from the LAN.";
          servedBy = [
            "services.syncthing"
          ];
        };

        services.syncthing = {
          enable = true;
          user = user.name;
          openDefaultPorts = true;
          overrideDevices = true;
          overrideFolders = true;
          guiAddress = lib.mkDefault "0.0.0.0:8384";
          settings = {
            options = {
              stunServers = [
                "stun.l.google.com:19302"
                "stun1.l.google.com:19302"
                "stun2.l.google.com:19302"
              ];
              urAccepted = -1;
            };
            devices = {
              beast.id = "WS3XKRH-JILABRE-NLK2NU6-BGPXTOY-TOO2K75-UYEY7HB-KO7NKAC-I37UGQ3";
              nas.id = "STU55DV-U3QK2RL-7UE5IGR-PRHOSQU-4SK4JUW-Y5YJP5R-IQLNAH2-QXAQBQQ";
            };
            folders.Share = {
              path = share;
              devices = [
                "beast"
                "nas"
              ];
              ignorePatterns = [
                "node_modules"
                "npm"
                "pnpm"
                ".pnpm-store"
                ".git"
                ".venv/"
                ".bundle/"
                ".next/"
                "tmp/"
                "__pycache__/"
                ".turbo/"
                ".trash/"
              ];
            };
          };
        };

        networking.firewall.interfaces.tailscale0.allowedTCPPorts = lib.optional (
          !lib.hasPrefix "127.0.0.1:" config.services.syncthing.guiAddress
        ) 8384;
        systemd.tmpfiles.rules = [
          "d /mnt 0755 root root - -"
          "d /mnt/backup 0755 ${user.name} users - -"
          "d ${share} 0755 ${user.name} users - -"
        ];

        fileSystems = lib.genAttrs' homeFolders (
          name:
          lib.nameValuePair "${user.home}/${name}" {
            device = "${share}/${name}";
            fsType = "none";
            options = [
              "bind"
              "nofail"
            ]
            ++ lib.optionals config.boot.zfs.enabled [
              "x-systemd.requires=zfs-mount.service"
              "x-systemd.after=zfs-mount.service"
            ];
          }
        );
      };

    syncthing.nginx.nixos =
      { config, mkNginxVhost, ... }:

      let
        inherit (config.codyos.site) domain;
      in
      {
        codyos.homepage.cards = {
          NASSyncthing = {
            group = "Network";
            order = 20;
            card = {
              href = "https://nas-syncthing.${domain}";
              icon = "syncthing";
              description = "File Synchronization - NAS";
            };
          };
          BeastSyncthing = {
            group = "Network";
            order = 30;
            card = {
              href = "https://beast-syncthing.${domain}";
              icon = "syncthing";
              description = "File Synchronization - Beast";
            };
          };
        };

        services.syncthing.guiAddress = "127.0.0.1:8384";

        services.nginx = {
          upstreams = {
            nas_syncthing.servers."127.0.0.1:8384" = { };
            beast_syncthing.servers."${config.codyos.site.hosts.beast.tailscale}:8384" = { };
          };
          virtualHosts =
            mkNginxVhost {
              host = "beast-syncthing.${domain}";
              sso = true;
              locations."/".proxyPass = "http://beast_syncthing/";
            }
            // mkNginxVhost {
              host = "nas-syncthing.${domain}";
              sso = true;
              locations."/".proxyPass = "http://nas_syncthing/";
            };
        };
      };
  };
}
