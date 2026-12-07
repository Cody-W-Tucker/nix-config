{
  den.aspects.hermes-agent.nixos =
    { config, ... }:
    let
      inherit (config.services.hermes-agent) user;
      inherit (config.codyos.site) lan;
      owner = config.codyos.site.user.name;
      endpoint = import ./_endpoint.nix;
    in
    {
      networking.nftables.tables.hermes-egress = {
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
            ip daddr 127.0.0.1 tcp dport { ${toString endpoint.qmdPort}, ${toString endpoint.dejaPort} } meta skuid != { root, ${owner}, ${user} } reject with tcp reset
            # Kernel-generated traffic such as IPv6 neighbor discovery has no socket UID.
            meta skuid ${user} jump hermes-output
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
      networking.nftables.preCheckRuleset = ''
        sed -e 's/skuid ${user} jump/skuid 65534 jump/g' \
            -e 's/skuid != { root, ${owner}, ${user} }/skuid != { 0, 1000, 65534 }/g' -i ruleset.conf
      '';

      systemd.services.hermes-agent = {
        after = [ "nftables.service" ];
        requires = [ "nftables.service" ];
        serviceConfig = {
          SupplementaryGroups = [
            "media"
            "users"
          ];
          ReadWritePaths = [
            "/mnt/media"
            "/mnt/projects"
            "/mnt/knowledge"
          ];
          InaccessiblePaths = [
            "/home"
            "/root"
            "-/mnt/backup/backups"
            "-/mnt/appdata"
            "-/run/tailscale"
            "-/run/nscd"
            "-/run/ssh-unix-local"
            "-/run/postgresql"
            "-/run/docker.sock"
            "-/run/current-system/sw/bin/ssh"
            "-/run/current-system/sw/bin/scp"
            "-/run/current-system/sw/bin/sftp"
          ];
        };
      };
    };
}
