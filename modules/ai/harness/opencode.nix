{ den, inputs, ... }:
let
  webPort = 4096;
in
{
  den.aspects = {
    harness = {
      desktop.includes = [
        den.aspects.opencode.desktop
        den.aspects.opencode.remote
      ];

      server.includes = [
        den.aspects.opencode.web
        den.aspects.opencode.browse.server
      ];

      includes = [ den.aspects.opencode.browse ];

      provides.to-users.homeManager =
        { lib, pkgs, ... }:
        {
          playbook.workarounds.opencode-stylix-tui = {
            reason = "Stylix sets programs.opencode.tui, which OpenCode 2 replaced with programs.opencode.cli, so programs.opencode.tui is forced empty and cli.theme selects the stylix theme.";
            upstream = "https://github.com/nix-community/stylix/pull/2537";
            reviewBy = "2027-03-25";
            breaks = "Every Beast build warns that programs.opencode.tui is ignored by OpenCode 2.";
            undo = "In modules/ai/harness/opencode.nix, delete `tui = lib.mkForce { };` and this entry; delete cli.theme too if Stylix now sets it.";
            obsolete = !lib.hasInfix "tui = " (builtins.readFile "${inputs.stylix}/modules/opencode/hm.nix");
          };

          programs = {
            zsh.shellAliases.op = "opencode";
            opencode = {
              enable = true;
              enableMcpIntegration = true;
              mutableSettings = true;
              tui = lib.mkForce { };
              cli.theme = {
                name = "stylix";
                mode = "system";
              };
              settings = {
                autoupdate = false;
                small_model = "opencode-go/deepseek-v4.1-flash";
                agents = {
                  explore.model = "openai/gpt-6-luna";
                  general.model = "opencode-go/deepseek-v4.1-flash";
                };
                formatter = true;
                default_agent = "build";
                permission.external_directory = {
                  "/nix/store" = "allow";
                  "/nix/store/**" = "allow";
                };
                lsp.nix = {
                  command = [
                    "${lib.getExe pkgs.nixd}"
                    "--config=${builtins.toJSON { formatting.command = [ (lib.getExe pkgs.nixfmt) ]; }}"
                  ];
                  extensions = [ ".nix" ];
                };
              };
            };
          };
        };
    };

    opencode = {
      web = {
        nixos =
          { config, mkNginxVhost, ... }:
          let
            inherit (config.codyos.site) domain;
          in
          {
            codyos.homepage.cards.OpenCode = {
              group = "Work";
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
              locationExtraConfig = "proxy_read_timeout 600s;";
            };
          };

        provides.to-users.homeManager =
          {
            config,
            lib,
            osConfig,
            pkgs,
            ...
          }:
          {
            home.packages = [
              (pkgs.writeShellApplication {
                name = "opencode-web-api";
                runtimeInputs = [ pkgs.gnused ];
                text = ''
                  OPENCODE_PASSWORD="$(sed -n 's/^OPENCODE_SERVER_PASSWORD=//p' ${
                    osConfig.sops.templates."opencode-env".path
                  })"
                  export OPENCODE_PASSWORD
                  exec ${lib.getExe config.programs.opencode.package} --server http://127.0.0.1:${toString webPort} "$@"
                '';
              })
            ];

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
        { config, osConfig, ... }:
        {
          sops.secrets."opencode-password" = { };

          programs.zsh.shellAliases.op- = ''
            OPENCODE_SERVER_PASSWORD="$(<${config.sops.secrets."opencode-password".path})" \
            opencode --server https://opencode.${osConfig.codyos.site.domain}
          '';
        };

      desktop = {
        meta.need = {
          experience = "I drive OpenCode in a desktop window.";
          partOf = "agents-anywhere";
        };

        nixos =
          { pkgs, ... }:
          {
            programs.nix-ld = {
              enable = true;
              libraries = pkgs.opencode-desktop.passthru.nixLdLibraries;
            };
          };

        provides.to-users.homeManager =
          { pkgs, ... }:
          let
            inherit (pkgs.stdenv.hostPlatform) system;
          in
          {
            home.packages = [ inputs.llm-agents.packages.${system}.opencode-desktop ];
          };
      };

      browse = {
        meta.need = {
          experience = "Agents can use my Chromium browser, on beast or on the NAS.";
          partOf = "agents-anywhere";
        };

        provides.to-users.homeManager =
          { lib, pkgs, ... }:
          let
            inherit (pkgs.stdenv.hostPlatform) system;
            browse = inputs.llm-agents.packages.${system}.opencode-browse;
          in
          {
            home.packages = [ browse ];

            programs.opencode.settings.mcp.servers.browse = {
              type = "local";
              command = [
                (lib.getExe browse)
                "mcp"
              ];
            };
          };

        server = {
          nixos = {
            networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
              19988
              19990
              19991
              19992
              19993
              19994
              19995
              19996
              19997
            ];
          };

          provides.to-users.homeManager = {
            xdg.configFile."browse/config.json".text = builtins.toJSON {
              hostname = "0.0.0.0";
            };
          };
        };
      };
    };
  };
}
