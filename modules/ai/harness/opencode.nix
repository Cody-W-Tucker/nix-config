{ den, inputs, ... }:
let
  webPort = 4096;
in
{
  den.aspects = {
    beast.includes = [
      den.aspects.opencode.desktop
      den.aspects.opencode.remote
    ];
    nas.includes = [ den.aspects.opencode.web ];

    harness.homeManager.imports = [ inputs.cognitive-assistant.lib.harness.opencode ];

    opencode = {
      web = {
        nixos =
          { config, mkNginxVhost, ... }:
          let
            inherit (config.codyos.site) domain;
          in
          {
            codyos.homepage.cards.OpenCode = {
              group = "Tools";
              order = 20;
              card = {
                href = "https://opencode.${domain}";
                icon = "opencode";
                description = "OpenCode Web";
              };
            };

            sops.secrets."opencode-password" = {
              owner = config.codyos.site.user.name;
            };

            sops.templates."opencode-env" = {
              content = ''
                OPENCODE_SERVER_PASSWORD=${config.sops.placeholder."opencode-password"}
              '';
              owner = config.codyos.site.user.name;
            };

            services.nginx.virtualHosts = mkNginxVhost {
              host = "opencode.${domain}";
              port = webPort;
              proxyWebsockets = true;
            };
          };

        provides.to-users.homeManager =
          { osConfig, ... }:
          {
            programs.opencode.web = {
              enable = true;
              extraArgs = [
                "--hostname"
                "127.0.0.1"
                "--port"
                (toString webPort)
              ];
            };

            systemd.user.services.opencode-web = {
              Unit = {
                Wants = [ "sops-nix.service" ];
                After = [ "sops-nix.service" ];
              };
              Service.EnvironmentFile = [ osConfig.sops.templates."opencode-env".path ];
            };
          };

        provides.to-users.user.linger = true;
      };

      remote.provides.to-users.homeManager =
        { osConfig, config, ... }:
        {
          sops.secrets."opencode-password" = { };

          programs.zsh.shellAliases.op- = ''
            OPENCODE_SERVER_PASSWORD="$(<${config.sops.secrets."opencode-password".path})" \
            opencode --server https://opencode.${osConfig.codyos.site.domain}
          '';
        };

      desktop.meta.need = {
        experience = "I drive OpenCode in a desktop window, and its agents can use a browser.";
        partOf = "agents-anywhere";
      };

      desktop = {
        nixos =
          { pkgs, ... }:
          {
            programs.nix-ld = {
              enable = true;
              libraries =
                inputs.opencode.packages.${pkgs.stdenv.hostPlatform.system}.desktop.passthru.nixLdLibraries;
            };
          };

        provides.to-users.homeManager =
          { lib, pkgs, ... }:
          let
            inherit (pkgs.stdenv.hostPlatform) system;
            browse = inputs.llm-agents.packages.${system}.opencode-browse;
          in
          {
            home.packages = [
              inputs.opencode.packages.${system}.desktop
              browse
            ];
            programs.opencode.settings.mcp.servers.browse = {
              type = "local";
              command = [
                (lib.getExe browse)
                "mcp"
              ];
            };
          };
      };
    };
  };
}
