{ den, ... }:
let
  cachePort = 5000;
  markerPort = 5001;
  markerPath = "/gc-generation";
  gcState = "harmonia-gc";
  refresh = "harmonia-narinfo-refresh";
in
{
  den.aspects = {
    system-updates.builder.includes = [ den.aspects.binary-cache.server ];
    system-updates.client.includes = [ den.aspects.binary-cache.client ];

    binary-cache.server = {
      includes = [ den.aspects.nightly-build ];

      nixos =
        { config, pkgs, ... }:
        let
          publishGeneration = pkgs.writeShellApplication {
            name = "harmonia-publish-gc-generation";
            runtimeInputs = [ pkgs.coreutils ];
            text = ''
              stateDir="''${STATE_DIRECTORY:-/var/lib/${gcState}}"
              generation=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
              printf '%s\n' "$generation" > "$stateDir/generation.new"
              mv -f "$stateDir/generation.new" "$stateDir/generation"
            '';
          };
        in
        {
          sops.secrets."nas-cache-signing-key" = { };

          services.harmonia = {
            cache = {
              enable = true;
              signKeyPaths = [ config.sops.secrets."nas-cache-signing-key".path ];
              settings.priority = 30;
            };
            gc = {
              enable = true;
              automatic = true;
              dates = "weekly";
              deleteOlderThan = "7d";
            };
          };

          systemd.services.harmonia-gc.serviceConfig = {
            StateDirectory = gcState;
            ExecStopPost = "${publishGeneration}/bin/harmonia-publish-gc-generation";
          };

          services.nginx.virtualHosts."harmonia-gc-tailnet" = {
            listen = [
              {
                addr = "0.0.0.0";
                port = markerPort;
              }
            ];
            extraConfig = ''
              if ($from_grokbot) {
                return 403;
              }
            '';
            locations."= ${markerPath}".extraConfig = ''
              allow ${config.codyos.site.hosts.beast.tailscale};
              deny all;
              alias /var/lib/${gcState}/generation;
              default_type text/plain;
              open_file_cache off;
              add_header Cache-Control no-store always;
              access_log off;
              log_not_found off;
            '';
          };

          networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
            cachePort
            markerPort
          ];
        };
    };

    binary-cache.client.nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        nas = config.codyos.site.hosts.nas.tailscale;
        cache = "http://${nas}:${toString cachePort}";
        marker = "http://${nas}:${toString markerPort}${markerPath}";
        cacheDir = "/root/.cache/nix";
        refreshNarinfo = pkgs.writeShellApplication {
          name = refresh;
          runtimeInputs = [
            pkgs.coreutils
            pkgs.curl
            pkgs.sqlite
          ];
          text = ''
            clearNarinfo() {
              shopt -s nullglob
              for db in ${cacheDir}/binary-cache-v*.sqlite; do
                cleared=$(sqlite3 -bail -ifexists -cmd '.timeout 5000' "$db" "
                  DELETE FROM NARs WHERE present = $1 AND cache IN (
                    SELECT id FROM BinaryCaches WHERE rtrim(url, '/') = '${cache}'
                  );
                  SELECT changes();
                ")
                if [[ "$2" == "log" ]]; then
                  printf 'Harmonia GC %s: cleared %s positive entries from %s\n' "$3" "$cleared" "$db"
                fi
              done
            }

            clearNarinfo 0 silent

            response=$(curl --noproxy '*' --silent --max-time 5 --max-filesize 64 --write-out '\n%{http_code}' '${marker}' || true)
            code="''${response##*$'\n'}"
            if [[ "$code" == "404" ]]; then
              clearNarinfo 1 log unknown
              exit 0
            fi
            if [[ "$code" != "200" ]]; then
              exit 0
            fi
            generation="''${response%$'\n'*}"
            generation="''${generation//$'\n'/}"
            generation="''${generation//$'\r'/}"
            if [[ ! "$generation" =~ ^[0-9a-f]{32}$ ]]; then
              echo "Invalid Harmonia GC generation" >&2
              exit 1
            fi
            seen="''${STATE_DIRECTORY:-/var/lib/${refresh}}/generation"
            if [[ -f "$seen" && "$(<"$seen")" == "$generation" ]]; then
              exit 0
            fi

            clearNarinfo 1 log "$generation"

            printf '%s\n' "$generation" > "$seen.new"
            mv -f "$seen.new" "$seen"
          '';
        };
      in
      {
        nix.settings = {
          extra-substituters = lib.mkOrder 400 [ cache ];
          extra-trusted-public-keys = lib.mkOrder 400 [
            "nas-cache-1:Uy5hdzmlVo4igOUVu0aZSZz6Y97QLF2ly2sJK21wLPg="
          ];
          connect-timeout = 5;
        };

        systemd.services.${refresh} = {
          description = "Refresh Harmonia cache metadata after NAS garbage collection";
          serviceConfig = {
            Type = "oneshot";
            ExecStart = "${refreshNarinfo}/bin/${refresh}";
            StateDirectory = refresh;
            StateDirectoryMode = "0700";
            ProtectSystem = "strict";
            ReadWritePaths = [ "-${cacheDir}" ];
            NoNewPrivileges = true;
          };
        };

        systemd.timers.${refresh} = {
          wantedBy = [ "timers.target" ];
          timerConfig = {
            OnBootSec = "30s";
            OnUnitInactiveSec = "1min";
            AccuracySec = "5s";
          };
        };
      };
  };
}
