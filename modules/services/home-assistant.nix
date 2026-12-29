{ den, ... }:
{
  den.aspects = {
    home.includes = [ den.aspects.home-assistant ];

    home-assistant = {
      meta.need = "I see the whole house on one dashboard, control it by hand and ask Hermes to write its automations.";

      nixos =
        {
          config,
          host,
          lib,
          mkNginxVhost,
          ...
        }:

        let
          inherit (config.codyos.site) domain;
        in
        {
          playbook.needs.music-assistant = {
            experience = "I play music on the speakers around the house.";
            partOf = "watch";
            servedBy = [ "services.music-assistant" ];
          };

          codyos = {
            homepage.cards = {
              MusicAssistant = {
                group = "Watch";
                order = 30;
                card = {
                  href = "https://music-assistant.${domain}";
                  icon = "music-assistant";
                  description = "Music Management";
                };
              };

              HomeAssistant = {
                group = "Home";
                order = 10;
                card = {
                  href = "https://home-assistant.${domain}";
                  icon = "home-assistant";
                  description = "Home Automation";
                };
              };
            };
          };

          services = {
            music-assistant = {
              enable = true;
              openFirewall = true;
              providers = [
                "airplay"
                "alexa"
                "audible"
                "audiobookshelf"
                "builtin"
                "chromecast"
                "hass"
                "hass_players"
                "lastfm_scrobble"
                "listenbrainz_scrobble"
                "musicbrainz"
                "musiccast"
                "opensubsonic"
                "pandora"
                "roku_media_assistant"
                "sendspin"
                "sonos"
                "sonos_s1"
                "soundcloud"
                "squeezelite"
                "subsonic_scrobble"
                "sync_group"
                "tunein"
                "ytmusic"
              ];
            };

            home-assistant = {
              enable = true;
              extraComponents = [
                "music_assistant"
                "zha"
                "androidtv_remote"
                "cast"
              ];
              extraPackages = ps: [
                ps.aiohue
                ps."starlink-grpc-core"
                ps."ha-philipsjs"
                ps.androidtvremote2
                ps.pychromecast
                ps.pymetno
                ps.gtts
                ps."kegtron-ble"
                ps."ibeacon-ble"

                ps."jellyfin-apiclient-python"
                ps.aiopyarr
                ps."transmission-rpc"
                ps.aioimmich
                ps.adguardhome
                ps.aiosyncthing
                ps."python-overseerr"
                ps.tailscale

                ps.aiodhcpwatcher
                ps.aiodiscover
                ps."cached-ipaddress"
                ps."async-upnp-client"
                ps.aiousbwatcher
                ps.serialx
                ps.zeroconf

                ps.bleak
                ps."bleak-retry-connector"
                ps."bluetooth-adapters"
                ps."bluetooth-auto-recovery"
                ps."bluetooth-data-tools"
                ps."dbus-fast"
                ps.habluetooth
              ];
              config = {
                default_config = { };
                automation = "!include automations.yaml";
                homeassistant = {
                  name = "HomeHub";
                  unit_system = "us_customary";
                };
                mobile_app = { };
                prometheus = { };

                dhcp = { };
                ssdp = { };
                usb = { };
                zeroconf = { };
                bluetooth = { };
              };
            };

            nginx.virtualHosts = lib.mergeAttrsList (
              lib.mapAttrsToList
                (
                  name: port:
                  mkNginxVhost {
                    host = "${name}.${domain}";
                    inherit port;
                    proxyWebsockets = true;
                  }
                )
                {
                  home-assistant = 8123;
                  music-assistant = 8095;
                }
            );
          };

          networking.firewall.interfaces.${host.lanInterface}.allowedUDPPorts = [ 5353 ];

          nas.backups.sqlite = [
            {
              name = "home-assistant";
              source = "/var/lib/hass/home-assistant_v2.db";
            }
          ];

          nas.backups.sqliteMatching = [
            {
              name = "home-assistant";
              directory = "/var/lib/hass";
              pattern = "zigbee.db";
            }
          ];

          services.restic.backups.nas-files = {
            paths = [ "/var/lib/hass" ];
            exclude = map (name: "/var/lib/hass/${name}") [
              "home-assistant_v2.db*"
              "zigbee.db*"
              "home-assistant.log*"
              "backups"
              "deps"
              "tts"
            ];
          };
        };
    };

    hermes-cody.nixos =
      {
        config,
        pkgs,
        ...
      }:
      let
        homeassistant = pkgs.runCommand "homeassistant" { } ''
          cp -R ${
            pkgs.fetchFromGitHub {
              owner = "NousResearch";
              repo = "hermes-official-plugins";
              rev = "de573b2d884606d8e00895e3ce347a6e52e38959";
              hash = "sha256-6/5LYUVT/cwGKF3+zvrTkb9nbpMHgdUQ5vyREgm5w2w=";
            }
          }/homeassistant "$out"
          chmod -R u+w "$out"
        '';
      in
      {
        sops.secrets."hass-token" = { };

        codyos.hermes-agent = {
          extraEnvLines = [ "HASS_TOKEN=${config.sops.placeholder."hass-token"}" ];
          services.home-assistant = {
            use = "Cody's home: lights, climate, sensors and automations.";
            via = "the `ha_*` tools";
          };
        };

        services.hermes-agent = {
          extraPlugins = [ homeassistant ];
          environment.HASS_URL = "http://127.0.0.1:8123";
        };
      };
  };
}
