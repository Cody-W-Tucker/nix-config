{ den, ... }:
{
  den.aspects = {
    work = {
      includes = [ den.aspects.paperless ];
      desktop.includes = [ den.aspects.paperless.scanner ];
    };

    paperless = {
      meta.need = "I scan mail and contracts, then ask an agent what they say and what I need to do.";

      nixos =
        {
          config,
          host,
          mkNginxVhost,
          ...
        }:

        let
          inherit (config.codyos.site) domain;
        in
        {
          codyos.homepage.cards.Paperless = {
            group = "Work";
            order = 60;
            card = {
              href = "https://paperless.${domain}";
              icon = "paperless";
              description = "Document Management";
            };
          };

          sops.secrets."paperless-password" = { };

          services = {
            nfs.server = {
              enable = true;
              exports = ''
                ${config.services.paperless.consumptionDir} ${config.codyos.site.lan.subnet}(rw,sync,no_subtree_check,all_squash,anonuid=${toString config.ids.uids.paperless},anongid=${toString config.ids.gids.paperless})
              '';
            };

            paperless = {
              enable = true;
              mediaDir = "/mnt/backup/documents";
              consumptionDirIsPublic = true;
              passwordFile = config.sops.secrets.paperless-password.path;
              settings = {
                PAPERLESS_ADMIN_USER = config.codyos.site.user.name;
                PAPERLESS_TIKA_ENABLED = "true";
                PAPERLESS_TIKA_URL = "http://127.0.0.1:${toString config.services.tika.port}";
                PAPERLESS_CONSUMER_RECURSIVE = "true";
                PAPERLESS_CONSUMER_SUBDIRS_AS_TAGS = "true";
                PAPERLESS_CONSUMER_POLLING = "1";
                PAPERLESS_URL = "https://paperless.${domain}";
                PAPERLESS_ALLOWED_HOSTS = "127.0.0.1";
                USE_X_FORWARD_HOST = "true";
                USE_X_FORWARD_PORT = "true";
                PAPERLESS_ENABLE_HTTP_REMOTE_USER = "true";
                PAPERLESS_LOGOUT_REDIRECT_URL = "https://auth.${domain}/logout";
              };
            };

            nginx.virtualHosts = mkNginxVhost {
              host = "paperless.${domain}";
              inherit (config.services.paperless) port;
              sso = true;
              ssoBypass = [ "/api/" ];
              locationExtraConfig = ''
                client_max_body_size 100M;

                proxy_set_header Upgrade $http_upgrade;
                proxy_set_header Connection "upgrade";

                proxy_set_header X-Forwarded-Host $server_name;
                add_header Referrer-Policy "strict-origin-when-cross-origin";
              '';
            };
          };

          networking.firewall.interfaces.${host.lanInterface}.allowedTCPPorts = [ 2049 ];

          nas.backups.sqlite = [
            {
              name = "paperless";
              source = "/var/lib/paperless/db.sqlite3";
            }
          ];
        };

      scanner.meta.need = "A document I scan lands in Paperless.";

      scanner.nixos =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          site = config.codyos.site;
          scan = pkgs.writeShellScript "paperless-scan" ''
            set -eu
            umask 077
            # Keep the working directory and page images if scanning or conversion fails.
            work=$(mktemp -d /var/lib/paperless-scanning/scan-XXXXXXXX)
            cd "$work"
            # Detect each page's end within a legal-length scan area. Software cropping
            # is disabled because it cut off content during an iX500 duplex scan.
            scanimage -d "$SCANBD_DEVICE" --batch='image%04d.pnm' --source "ADF Duplex" --mode Color --resolution 300dpi --page-height 355.6 -y 355.6 --ald=yes
            mkdir cropped
            for image in image*; do
              # Expand the detected bounds by 2 mm at 300 dpi, without exceeding the scan.
              set -- $(${pkgs.imagemagick}/bin/magick "$image" -format '%w %h' info:)
              width=$1 height=$2
              set -- $(${pkgs.imagemagick}/bin/magick "$image" -fuzz 15% -trim -format '%w %h %X %Y' info:)
              crop_width=$1 crop_height=$2 x=$3 y=$4
              if [ "$crop_width" -le 1 ] || [ "$crop_height" -le 1 ]; then
                cp "$image" "cropped/$image"
                continue
              fi
              left=$((x - 24)); top=$((y - 24))
              right=$((x + crop_width + 24)); bottom=$((y + crop_height + 24))
              [ "$left" -ge 0 ] || left=0
              [ "$top" -ge 0 ] || top=0
              [ "$right" -le "$width" ] || right=$width
              [ "$bottom" -le "$height" ] || bottom=$height
              ${pkgs.imagemagick}/bin/magick "$image" -crop "$((right - left))x$((bottom - top))+$left+$top" +repage "cropped/$image"
            done
            ${pkgs.imagemagick}/bin/convert cropped/image* -density 300 scan.pdf
            test -s scan.pdf
            name="Scan-$(date +%Y%m%d-%H%M%S)-''${work##*-}.pdf"
            mv scan.pdf "/var/lib/paperless-scanning/pending/$name"
            rm -f image* cropped/image*
            rmdir cropped
            cd /
            rmdir "$work"
          '';
          deliver = pkgs.writeShellScript "paperless-scan-deliver" ''
            set -eu
            umask 077
            pending=/var/lib/paperless-scanning/pending
            destination=/mnt/paperless-consume
            exec 9> /var/lib/paperless-scanning/delivery.lock
            flock -n 9 || exit 0
            for file in "$pending"/*.pdf; do
              [ -f "$file" ] || continue
              # Trigger the automount and refuse to write into an unmounted directory.
              ls "$destination" >/dev/null
              mountpoint -q "$destination" || exit 1
              name=''${file##*/}
              cp "$file" "$destination/$name.tmp"
              mv "$destination/$name.tmp" "$destination/$name"
              rm "$file"
            done
          '';
          tools = [
            pkgs.coreutils
            pkgs.util-linux
            pkgs.sane-backends
            pkgs.imagemagick
            pkgs.ghostscript
          ];
          scanbdConf = pkgs.writeText "scanbd.conf" ''
            global {
              debug = true
              debug-level = 3
              user = scanner
              group = scanner
              scriptdir = /etc/scanbd/scripts
              pidfile = /run/scanbd.pid
              timeout = 500
              environment {
                device = "SCANBD_DEVICE"
                action = "SCANBD_ACTION"
              }
              multiple_actions = true
              action scan {
                filter = "^scan.*"
                numerical-trigger {
                  from-value = 1
                  to-value = 0
                }
                desc = "Scan to Paperless"
                script = "scan.script"
              }
            }
          '';
        in
        {
          users.users.scanner = {
            isSystemUser = true;
            uid = config.ids.uids.scanner;
            group = "scanner";
            extraGroups = [ "lp" ];
          };

          system.fsPackages = [ pkgs.nfs-utils ];

          systemd = {
            mounts = [
              {
                what = "${site.hosts.nas.lan}:/var/lib/paperless/consume";
                where = "/mnt/paperless-consume";
                type = "nfs";
                options = "noatime";
                requires = [ "network-online.target" ];
                after = [ "network-online.target" ];
                mountConfig.TimeoutSec = "10s";
              }
            ];
            automounts = [
              {
                where = "/mnt/paperless-consume";
                wantedBy = [ "remote-fs.target" ];
                automountConfig.TimeoutIdleSec = "60s";
              }
            ];
            tmpfiles.rules = [
              "d /var/lib/paperless-scanning 0700 scanner scanner -"
              "d /var/lib/paperless-scanning/pending 0700 scanner scanner -"
            ];
            services = {
              scanbd = {
                description = "ScanSnap button polling";
                wantedBy = [ "multi-user.target" ];
                path = tools;
                environment.HOME = "/var/lib/paperless-scanning";
                serviceConfig = {
                  ExecStart = "${pkgs.scanbd}/bin/scanbd -c /etc/scanbd/scanbd.conf -f";
                  Restart = "on-failure";
                };
              };

              paperless-scan-delivery = {
                description = "Deliver queued scans to Paperless";
                path = tools;
                serviceConfig = {
                  Type = "oneshot";
                  User = "scanner";
                  Group = "scanner";
                  ExecStart = deliver;
                };
              };
            };
            timers.paperless-scan-delivery = {
              wantedBy = [ "timers.target" ];
              timerConfig = {
                OnBootSec = "1min";
                OnUnitInactiveSec = "1min";
              };
            };
          };

          hardware.sane.enable = true;

          environment.etc."scanbd/scanbd.conf".source = scanbdConf;
          environment.etc."scanbd/scripts/scan.script".source = scan;
        };
    };

    hermes-cody.nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        paperless = config.services.paperless;
      in
      {
        sops.secrets."paperless-ai-env" = { };

        services.hermes-agent.mcpServers.paperless = {
          command = lib.getExe' pkgs.nodejs "npx";
          args = [
            "-y"
            "@baruchiro/paperless-mcp@2.3.1"
          ];
          env = {
            PAPERLESS_URL = "http://127.0.0.1:${toString paperless.port}";
            PAPERLESS_PUBLIC_URL = paperless.settings.PAPERLESS_URL;
            PAPERLESS_API_KEY = "\${PAPERLESS_API_TOKEN}";
          };
        };

        codyos.hermes-agent = {
          extraEnvLines = [ config.sops.placeholder."paperless-ai-env" ];
          services.paperless = {
            use = "Cody's scanned and filed documents.";
            via = "the `paperless` MCP server";
          };
        };
      };
  };
}
