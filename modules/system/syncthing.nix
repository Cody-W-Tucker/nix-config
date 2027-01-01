{ den, ... }:
let
  guiPort = 8384;
  share = "/mnt/backup/Share";
in
{
  den.aspects = {
    backups = {
      includes = [ den.aspects.syncthing ];
      server.includes = [
        den.aspects.syncthing.nginx
        den.aspects.syncthing.phone
      ];
    };

    syncthing = {
      meta.need = {
        experience = "My documents, music, pictures and videos are the same on beast and the NAS.";
        objectives =
          { config, pkgs, ... }:
          let
            probe =
              name:
              pkgs.writeShellApplication {
                inherit name;
                runtimeInputs = [
                  pkgs.curl
                  pkgs.gnused
                  pkgs.jq
                ];
                runtimeEnv = {
                  SYNCTHING = "http://127.0.0.1:${toString guiPort}";
                  SYNCTHING_CONFIG = config.services.syncthing.configDir;
                  PROMETHEUS = "http://127.0.0.1:${toString config.services.prometheus.port}";
                };
                text = builtins.readFile ./syncthing/api.sh + builtins.readFile ./syncthing/${name}.sh;
              };
          in
          {
            files-in-sync = {
              type = "freshness";
              notifyOnly = true;
              indicator.probe = probe "files-in-sync";
              interval = "5m";
              target.max = 0;
              for = "1h";
              summary = "Files have been waiting to sync between beast and the NAS for an hour.";
              runbook = "The reading is how many files and deletions are waiting on either side while both are on, plus files or folders Syncthing reports an error for. https://nas-syncthing.${config.codyos.site.domain} lists them under Out of Sync Items and Failed Items.";
            };

            beast-connected = {
              type = "availability";
              notifyOnly = true;
              indicator.probe = probe "beast-connected";
              interval = "5m";
              target.min = 1;
              for = "30m";
              summary = "Beast is on, but Syncthing on the NAS can't reach it, so files aren't syncing.";
              runbook = "The reading is 1 when connected and 0 when beast is on but not connected. There is no reading while beast is off or asleep. Check that syncthing runs on beast, then journalctl -u syncthing on both hosts.";
            };

            no-conflict-copies = {
              type = "correctness";
              notifyOnly = true;
              indicator.probe = pkgs.writeShellApplication {
                name = "no-conflict-copies";
                runtimeInputs = [
                  pkgs.coreutils
                  pkgs.findutils
                ];
                text = "find ${share} -name '*.sync-conflict-*' -printf x | wc -c";
              };
              interval = "1h";
              target.max = 0;
              summary = "Syncthing kept two versions of a file because it changed on both machines.";
              runbook = "The reading is how many conflict copies exist. List them with find ${share} -name '*.sync-conflict-*', compare each with the file it is named after, keep the right version and delete the copy.";
            };
          };
      };

      nixos =
        { config, lib, ... }:

        let
          inherit (config.codyos.site) user;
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

          systemd.tmpfiles.rules = [ "d ${share} 0750 ${user.name} users - -" ];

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

      phone.nixos = {
        services.syncthing.settings = {
          devices.phone.id = "N3EH32A-6IST57D-YAZVM7Z-ORDEU7B-4ZP5RNA-4ZRI2TX-3QUBQKF-W3EI4QE";
          folders.Personal = {
            path = "/mnt/knowledge/Personal";
            devices = [ "phone" ];
            ignorePatterns = [
              ".git"
              ".obsidian"
            ];
          };
        };
        systemd.services.syncthing.unitConfig.RequiresMountsFor = [ "/mnt/knowledge/Personal" ];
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
