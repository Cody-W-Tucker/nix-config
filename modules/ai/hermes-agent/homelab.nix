{
  den.aspects.hermes-agent.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.services.hermes-agent;
      inherit (config.codyos.site) domain;
      isLoopback =
        l:
        lib.elem (l.addr or "0.0.0.0") [
          "127.0.0.1"
          "::1"
          "localhost"
        ];
      webApps = builtins.filter (
        name:
        let
          vhost = config.services.nginx.virtualHosts.${name};
        in
        lib.hasSuffix ".${domain}" name
        && ((vhost.listen or [ ]) == [ ] || !lib.all isLoopback vhost.listen)
      ) (builtins.attrNames config.services.nginx.virtualHosts);
      services = lib.mapAttrsToList (
        name: s: "- ${name}, through ${s.via}: ${s.use}"
      ) config.codyos.hermes-agent.services;
    in
    {
      options.codyos.hermes-agent.services = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              use = lib.mkOption {
                type = lib.types.str;
                description = "What Hermes uses the service for, as one sentence.";
              };
              via = lib.mkOption {
                type = lib.types.str;
                description = "How Hermes reaches it: a tool, MCP server, skill or URL.";
              };
            };
          }
        );
        default = { };
        description = "Homelab services Hermes uses, listed in its `homelab` skill.";
      };

      config.environment.etc."hermes/skills/homelab".source = pkgs.linkFarm "hermes-homelab-skills" {
        "tools/homelab" = pkgs.writeTextDir "SKILL.md" ''
          ---
          name: homelab
          description: Where Cody's services, files and web apps are, how to reach each, and what policy blocks.
          ---
          You run on the NAS as the `hermes` system user, from a declarative NixOS
          configuration. Your mutable state lives under `${cfg.stateDir}/.hermes`.
          You reach this host's services, the LAN, the tailnet and the internet.

          # Services

          ${lib.concatStringsSep "\n" services}

          # Files

          - `/mnt/media`: Cody's media library.
          - `/mnt/projects`: his projects.
          - `/mnt/knowledge`: his notes, also searchable through QMD.
          - `${cfg.workingDirectory}`: your workspace. Put files you send Cody here.

          # Web apps

          ${
            if webApps == [ ] then
              "No public web apps are exposed."
            else
              "`https://<name>.${domain}` for ${
                lib.concatMapStringsSep ", " (lib.removeSuffix ".${domain}") webApps
              }."
          }
          Apps behind Cody's sign-on answer with a login redirect; use the service above instead.

          # Policy

          Policy blocks SSH on port 22 to any host and the Starlink router and dish management,
          and hides `/home`, `/root`, the backup repository (`/mnt/backup/backups`),
          `/mnt/appdata` and system sockets. A refused connection or "Permission denied"
          there is policy, not an outage; do not debug it.
        '';
      };
    };
}
