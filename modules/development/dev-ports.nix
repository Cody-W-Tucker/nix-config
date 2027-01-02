{ den, ... }:
let
  prefix = "230";
  devPort =
    pkgs: domain:
    pkgs.writeShellApplication {
      name = "dev-port";
      runtimeInputs = [
        pkgs.coreutils
        pkgs.gawk
        pkgs.gnugrep
        pkgs.iproute2
      ];
      runtimeEnv = {
        DEV_PORT_FIRST = "${prefix}00";
        DEV_PORT_LAST = "${prefix}99";
        DEV_PORT_DOMAIN = domain;
      };
      text = builtins.readFile ./dev-ports/dev-port.sh;
    };
in
{
  den.aspects = {
    network.gateway.includes = [ den.aspects.dev-ports ];

    dev-ports.nixos =
      {
        config,
        lib,
        mkNginxVhost,
        pkgs,
        ...
      }:
      let
        inherit (config.codyos.site) domain;
      in
      {
        environment.systemPackages = [ (devPort pkgs domain) ];

        services.nginx.virtualHosts = mkNginxVhost {
          host = "~^dev-(?<port>${prefix}\\d\\d)\\.${lib.escapeRegex domain}$";
          locations."/" = {
            proxyPass = "http://127.0.0.1:$port";
            proxyWebsockets = true;
            recommendedProxySettings = false;
            extraConfig = ''
              proxy_set_header Host localhost:$port;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Proto $scheme;
              proxy_set_header X-Forwarded-Host $host;
            '';
          };
        };
      };

    hermes-cody.nixos =
      { config, pkgs, ... }:
      {
        services.hermes-agent.extraPackages = [ (devPort pkgs config.codyos.site.domain) ];

        environment.etc."hermes/skills/dev-server".source = pkgs.linkFarm "hermes-dev-server-skills" {
          "tools/dev-server/SKILL.md" = ./dev-ports/SKILL.md;
        };
      };

    coding-agents.provides.to-users.homeManager.codyos.codingAgents.skills.dev-server =
      ./dev-ports/SKILL.md;
  };
}
