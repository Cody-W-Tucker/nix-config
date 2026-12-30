{
  den,
  lib,
  ...
}:
let
  inherit (lib) types;
  inherit (lib.options) mkOption;

  hostFacts = lib.attrsets.mapAttrs (
    _: host:
    {
      inherit (host) lan tailscale;
    }
    // lib.attrsets.optionalAttrs (host ? mac) { inherit (host) mac; }
  ) den.hosts.x86_64-linux;

  userNames = lib.lists.unique (
    lib.lists.concatMap (host: map (user: user.userName) (lib.attrsets.attrValues host.users)) (
      lib.attrsets.attrValues den.hosts.x86_64-linux
    )
  );
  primaryUserName =
    if lib.lists.length userNames == 1 then
      lib.lists.head userNames
    else
      throw "codyos.site.user.name: den hosts declare users ${toString userNames}; set it explicitly.";
in
{
  den.default.includes = [ den.aspects.site ];

  den.aspects.site.nixos =
    { config, ... }:
    let
      cfg = config.codyos.site;

      hostType = types.submodule {
        options = {
          lan = mkOption {
            type = types.str;
            description = "Static LAN IPv4 address.";
          };
          tailscale = mkOption {
            type = types.str;
            description = "Tailscale IPv4 address.";
          };
          mac = mkOption {
            type = types.nullOr types.str;
            default = null;
            description = "Wired MAC address (Wake-on-LAN).";
          };
        };
      };
    in
    {
      options.codyos.site = {
        domain = mkOption {
          type = types.str;
          default = "homehub.tv";
          description = "Public domain. Services are served as <name>.<domain> under one wildcard ACME certificate.";
        };

        user = {
          name = mkOption {
            type = types.str;
            default = primaryUserName;
            defaultText = lib.options.literalMD "the single Den user entity across `den.hosts` (`codyt`)";
            description = "Primary user account name.";
          };
          email = mkOption {
            type = types.str;
            default = "cody@tmvsocial.com";
            description = "Primary user's email address (git identity, ACME registration).";
          };
          home = mkOption {
            type = types.str;
            default = "/home/${cfg.user.name}";
            defaultText = lib.options.literalExpression ''"/home/''${config.codyos.site.user.name}"'';
            readOnly = true;
            description = "Primary user's home directory.";
          };
        };

        lan = {
          subnet = mkOption {
            type = types.str;
            default = "192.168.1.0/24";
            description = "LAN subnet in CIDR notation.";
          };
          prefixLength = mkOption {
            type = types.int;
            default = 24;
            description = "LAN prefix length.";
          };
          gateway = mkOption {
            type = types.str;
            default = "192.168.1.1";
            description = "LAN default gateway (Starlink router).";
          };
          broadcast = mkOption {
            type = types.str;
            default = "192.168.1.255";
            description = "LAN broadcast address (Wake-on-LAN).";
          };
        };

        hosts = mkOption {
          type = types.attrsOf hostType;
          description = "Addresses of the machines in this flake, keyed by hostname (populated from the den host attributes in modules/system/site.nix).";
        };

        grokbot = {
          tailscale = mkOption {
            type = types.str;
            default = "100.67.127.24";
            description = "Tailscale IPv4 address of the Grok Bot device (Machines page, device grokbot-user-162765595). Nginx uses this to admit that device only to the message board.";
          };
          tailscaleIPv6 = mkOption {
            type = types.str;
            default = "fd7a:115c:a1e0::7537:7f19";
            description = "Tailscale IPv6 address of the Grok Bot device. Nginx listens on IPv6 as well as IPv4.";
          };
        };
      };

      config.codyos.site.hosts = lib.modules.mkOptionDefault hostFacts;
    };
}
