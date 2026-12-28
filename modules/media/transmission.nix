{ den, ... }:
{
  den.aspects = {
    media.includes = [ den.aspects.transmission ];

    transmission = {
      meta.need = "Library downloads finish without me watching them.";

      nixos =
        {
          config,
          inputs,
          pkgs,
          ...
        }:

        {
          sops.secrets."server-wg.conf" = {
            sopsFile = inputs.nixos-secrets.paths.serverWireguardSopsFile;
            mode = "0400";
          };

          vpnNamespaces.wg = {
            enable = true;
            wireguardConfigFile = config.sops.secrets."server-wg.conf".path;
            portMappings = [ 9091 ];
            vpn.allowedTCPPorts = [ 60729 ];
            vpn.allowedUDPPorts = [ 60729 ];
          };

          services.transmission = {
            enable = true;
            package = pkgs.transmission_4;
            group = "media";
            openRPCPort = true;
            settings = {
              download-dir = "/mnt/media/Downloads";
              incomplete-dir = "/mnt/media/Downloads/incomplete";
              incomplete-dir-enabled = true;
              umask = 2;
              dht-enabled = true;
              encryption = 1;
              anti-brute-force-enabled = true;
              anti-brute-force-threshold = 10;
              blocklist-enabled = true;
              blocklist-url = "https://github.com/Naunter/BT_BlockLists/raw/master/bt_blocklists.gz";
              preallocation = 1;
              ratio-limit = 1.0;
              ratio-limit-enabled = true;
              idle-seeding-limit-enabled = true;
              idle-seeding-limit = 30;
              speed-limit-up = 0;
              speed-limit-up-enabled = true;
              speed-limit-down = 0;
              speed-limit-down-enabled = true;
              download-queue-enabled = false;
              download-queue-size = 10;

              alt-speed-enabled = true;
              alt-speed-down = 10240;
              alt-speed-up = 1280;
              alt-speed-time-enabled = true;
              alt-speed-time-begin = 480;
              alt-speed-time-end = 1380;
              alt-speed-time-day = 126;
              peer-limit-global = 200;
              peer-limit-per-torrent = 60;
              upload-slots-per-torrent = 8;
              rpc-whitelist-enabled = true;
              rpc-whitelist = "192.168.15.1,192.168.15.5";
              rpc-authentication-required = false;
              rpc-bind-address = "192.168.15.1";

              peer-port = 60729;
            };
          };

          systemd.services.transmission = {
            vpnConfinement = {
              enable = true;
              vpnNamespace = "wg";
            };
            unitConfig.RequiresMountsFor = [ "/mnt/media" ];
          };

          networking.nftables.tables.wg-nas-only = {
            family = "inet";
            content = ''
              chain forward {
                type filter hook forward priority filter; policy accept;
                oifname "wg-br" ct status dnat drop
              }
            '';
          };
        };
    };
  };
}
