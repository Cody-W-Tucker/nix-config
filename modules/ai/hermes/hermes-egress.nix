{
  den.aspects.hermes.nixos =
    { config, lib, ... }:
    let
      inherit (config.codyos.site) lan;
      inherit (config.codyos.hermes-agent) egressUsers;
      inherit (config.services.hermes-agent) user;
      owner = config.codyos.site.user.name;
      loopbackPorts = lib.sort builtins.lessThan (
        lib.unique config.codyos.hermes-agent.localLoopbackPorts
      );
    in
    {
      options.codyos.hermes-agent = {
        egressUsers = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "System users whose outbound traffic follows the Hermes egress policy.";
        };
        localLoopbackPorts = lib.mkOption {
          type = lib.types.listOf lib.types.port;
          default = [ ];
          description = "Loopback TCP ports restricted to root, the site owner and the Hermes user.";
        };
      };

      config.networking.nftables = {
        tables.hermes-egress = {
          family = "inet";
          content = ''
            chain hermes-reject {
              limit rate 10/second burst 50 packets log prefix "egress-hermes: " level info flags skuid
              meta l4proto tcp reject with tcp reset
              reject
            }

            chain output {
              type filter hook output priority filter; policy accept;
              # Loopback is not authentication: do not expose Cody's search to other users.
              ${lib.optionalString (loopbackPorts != [ ])
                "ip daddr 127.0.0.1 tcp dport { ${
                  lib.concatMapStringsSep ", " toString loopbackPorts
                } } meta skuid != { root, ${owner}, ${user} } reject with tcp reset"
              }
              # Kernel-generated traffic such as IPv6 neighbor discovery has no socket UID.
              ${lib.concatMapStringsSep "\n" (u: "meta skuid ${u} jump hermes-output") egressUsers}
            }

            chain hermes-output {
              # The gateway/dashboard may reply to clients that connected inbound.
              ct direction reply accept
              tcp dport 22 jump hermes-reject
              # Starlink's router and dish answer management calls without a login.
              ip daddr { ${lan.gateway}, ${lan.dish} } jump hermes-reject
            }
          '';
        };
        preCheckRuleset = ''
          sed ${
            lib.concatImapStringsSep " " (
              i: u: "-e 's/skuid ${u} jump/skuid ${toString (65535 - i)} jump/g'"
            ) egressUsers
          } \
              -e 's/skuid != { root, ${owner}, ${user} }/skuid != { 0, 1000, 65534 }/g' -i ruleset.conf
        '';
      };
    };
}
