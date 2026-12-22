{
  den.aspects.hermes-agent.nixos =
    { config, lib, ... }:
    let
      inherit (config.services.hermes-agent) user;
      egressUsers = config.codyos.hermes-agent.egressUsers;
      inherit (config.codyos.site) lan;
      owner = config.codyos.site.user.name;
      endpoint = import ./_endpoint.nix;
      hindsight = import ../hindsight/_endpoints.nix;
    in
    {
      options.codyos.hermes-agent = {
        egressUsers = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "System users whose outbound traffic follows the Hermes egress policy.";
        };
        inaccessiblePaths = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          readOnly = true;
          default = [
            "/home"
            "/root"
            "-/mnt/backup/backups"
            "-/mnt/appdata"
            "-/run/tailscale"
            "-/run/nscd"
            "-/run/ssh-unix-local"
            "-/run/postgresql"
            "-/run/docker.sock"
          ];
          description = "Paths every Hermes unit hides with InaccessiblePaths.";
        };
      };

      config.codyos.hermes-agent.egressUsers = [ user ];

      config.networking.nftables.tables.hermes-egress = {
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
            ip daddr 127.0.0.1 tcp dport ${toString hindsight.port} meta skuid != { root, ${owner}, ${user}, hindsight } reject with tcp reset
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
      config.networking.nftables.preCheckRuleset = ''
        sed ${
          lib.concatImapStringsSep " " (
            i: u: "-e 's/skuid ${u} jump/skuid ${toString (65535 - i)} jump/g'"
          ) egressUsers
        } \
            -e 's/skuid != { root, ${owner}, ${user} }/skuid != { 0, 1000, 65534 }/g' \
            -e 's/skuid != { root, ${owner}, ${user}, hindsight }/skuid != { 0, 1000, 65534, 65533 }/g' -i ruleset.conf
      '';

      config.systemd.services.hermes-agent = {
        after = [ "nftables.service" ];
        requires = [ "nftables.service" ];
        serviceConfig = {
          SupplementaryGroups = [
            "media"
            "users"
          ];
          ReadWritePaths = [
            "-/mnt/media"
            "-/mnt/projects"
            "-/mnt/knowledge"
          ];
          InaccessiblePaths = config.codyos.hermes-agent.inaccessiblePaths;
        };
      };
    };
}
