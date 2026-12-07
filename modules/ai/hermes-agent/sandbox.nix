{
  den.aspects.hermes-agent.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.codyos.hermes-agent;
      inherit (config.services.hermes-agent) user;
      owner = config.codyos.site.user.name;
      endpoint = import ./_endpoint.nix;
      ports = lib.concatMapStringsSep ", " toString;
      hiddenSockets = [
        "/run/tailscale"
        "/run/nscd"
        "/run/ssh-unix-local"
        "/run/postgresql"
        "/run/docker.sock"
      ];
      option =
        type: description:
        lib.mkOption {
          inherit type description;
          default = [ ];
        };
    in
    {
      options.codyos.hermes-agent = with lib.types; {
        egress.loopbackPorts = option (listOf port) "TCP ports on IPv4 loopback that Hermes may connect to.";
        sandbox.binds = option (listOf (attrsOf (either str bool))) "Entries for plugins.entries.bubblewrap.settings.binds.";
        sandbox.homeAllow = option (listOf str) "Entries for plugins.entries.bubblewrap.settings.home_allow.";
      };

      config = {
        codyos.hermes-agent = {
          egress.loopbackPorts = [ 53 ];
          sandbox.binds = [
            {
              src = "/etc/nixos";
              readonly = true;
            }
          ];
        };

        services.hermes-agent = {
          extraPackages = with pkgs; [
            bubblewrap
            util-linux
          ];
          settings = {
            terminal = {
              backend = "bubblewrap";
              cwd = config.services.hermes-agent.workingDirectory;
              degraded_mode = "fail";
              timeout = 600;
            };
            plugins.entries.bubblewrap.settings = {
              profile = "network";
              memory_mb = 2048;
              cpu_seconds = 600;
              home_default_deny = "all";
              home_allow = cfg.sandbox.homeAllow;
              hide = hiddenSockets;
              inherit (cfg.sandbox) binds;
            };
          };
        };

        networking.nftables.tables.hermes-egress = {
          family = "inet";
          content = ''
            set private4 {
              type ipv4_addr; flags interval
              elements = { 0.0.0.0/8, 10.0.0.0/8, 100.64.0.0/10, 127.0.0.0/8, 169.254.0.0/16,
                           172.16.0.0/12, 192.168.0.0/16, 224.0.0.0/4, 255.255.255.255/32 }
            }

            chain output {
              type filter hook output priority filter; policy accept;
              # Loopback is not authentication: do not expose Cody's search to other users.
              ip daddr 127.0.0.1 tcp dport { ${
                ports [
                  endpoint.qmdPort
                  endpoint.dejaPort
                ]
              } } meta skuid != { root, ${owner}, ${user} } reject with tcp reset
              # Kernel-generated traffic such as IPv6 neighbor discovery has no socket UID.
              meta skuid ${user} jump hermes-output
            }

            chain hermes-output {
              # The gateway/dashboard may reply to clients that connected inbound.
              ct direction reply ct state established accept
              ip daddr 127.0.0.1 tcp dport { ${ports (lib.unique cfg.egress.loopbackPorts)} } accept
              ip daddr 127.0.0.1 udp dport 53 accept

              tcp dport 22 reject with tcp reset
              fib daddr type local reject
              ip daddr @private4 reject
              # The LAN's global IPv6 prefix cannot be told apart from the internet.
              meta nfproto ipv6 reject
            }
          '';
        };
        networking.nftables.preCheckRuleset = ''
          sed -e 's/skuid ${user} jump/skuid 65534 jump/g' \
              -e 's/skuid != { root, ${owner}, ${user} }/skuid != { 0, 1000, 65534 }/g' -i ruleset.conf
        '';

        systemd.services.hermes-agent = {
          after = [ "nftables.service" ];
          requires = [ "nftables.service" ];
          serviceConfig.InaccessiblePaths = [
            "/home"
            "/root"
            "-/mnt"
            "-/data"
          ]
          ++ map (path: "-${path}") hiddenSockets;
        };
      };
    };
}
