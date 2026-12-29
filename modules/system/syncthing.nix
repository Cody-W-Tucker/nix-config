{ den, ... }:
let
  guiPort = 8384;
in
{
  den.aspects = {
    backups = {
      includes = [ den.aspects.syncthing ];
      server.includes = [ den.aspects.syncthing.nginx ];
    };

    syncthing = {
      meta.need = "My documents, music, pictures and videos are the same on beast and the NAS.";

      nixos =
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
          services.syncthing = {
            enable = true;
            user = user.name;
            openDefaultPorts = true;
            guiAddress = lib.mkDefault "0.0.0.0:${toString guiPort}";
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

          systemd.tmpfiles.rules = [ "d ${share} 0755 ${user.name} users - -" ];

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

          networking.firewall.extraInputRules =
            lib.optionalString (!lib.hasPrefix "127.0.0.1:" config.services.syncthing.guiAddress)
              ''
                iifname "tailscale0" ip saddr ${config.codyos.site.hosts.nas.tailscale} tcp dport ${toString guiPort} accept
              '';
        };

      nginx.nixos =
        { config, mkNginxVhost, ... }:

        let
          inherit (config.codyos.site) domain;
        in
        {
          codyos.homepage.cards = {
            NASSyncthing = {
              group = "System";
              order = 20;
              card = {
                href = "https://nas-syncthing.${domain}";
                icon = "syncthing";
                description = "File Synchronization - NAS";
              };
            };
            BeastSyncthing = {
              group = "System";
              order = 30;
              card = {
                href = "https://beast-syncthing.${domain}";
                icon = "syncthing";
                description = "File Synchronization - Beast";
              };
            };
          };

          services.syncthing.guiAddress = "127.0.0.1:${toString guiPort}";

          services.nginx = {
            upstreams = {
              nas_syncthing.servers."${config.services.syncthing.guiAddress}" = { };
              beast_syncthing.servers."${config.codyos.site.hosts.beast.tailscale}:${toString guiPort}" = { };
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
                locations."/" = {
                  proxyPass = "http://nas_syncthing/";
                  recommendedProxySettings = false;
                  extraConfig = ''
                    proxy_set_header Host localhost;
                    proxy_set_header X-Real-IP $remote_addr;
                    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
                    proxy_set_header X-Forwarded-Proto $scheme;
                    proxy_set_header X-Forwarded-Host $host;
                  '';
                };
              };
          };
        };
    };
  };
}
