{ den, inputs, ... }:
let
  webPort = 4096;

  upstreamDesktop = system: inputs.opencode.packages.${system}.desktop;
  desktop =
    system:
    (upstreamDesktop system).overrideAttrs (old: {
      preInstall = (old.preInstall or "") + ''
        profile="target/${(upstreamDesktop system).stdenv.hostPlatform.rust.cargoShortTarget}/$cargoBuildType"
        if [ ! -d "$profile/i18n" ] && [ -d "$profile/build/i18n" ]; then
          mv "$profile/build/i18n" "$profile/i18n"
        fi
      '';
    });
in
{
  den.aspects = {
    beast.includes = [
      den.aspects.opencode.desktop
      den.aspects.opencode.remote
      den.aspects.opencode.browse
    ];
    nas.includes = [
      den.aspects.opencode.web
      den.aspects.opencode.browse
      den.aspects.opencode.browse.server
    ];

    harness.homeManager =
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
              locationExtraConfig = "proxy_read_timeout 600s;";
            };
          };

        provides.to-users.homeManager =
          {
            osConfig,
            config,
            lib,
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
        { osConfig, config, ... }:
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
          { lib, pkgs, ... }:
          let
            inherit (pkgs.stdenv.hostPlatform) system;
          in
          {
            playbook.workarounds.opencode-desktop-i18n-dir = {
              reason = "Cargo 1.100 adds a directory level to build-script OUT_DIRs (target/<triple>/<profile>/build/<crate>/<hash>/out), so opencode-i18n's build.rs, which takes OUT_DIR's third ancestor as the profile directory, writes the externalized locales to <profile>/build/i18n while nix/desktop.nix's postInstall requires <profile>/i18n. The desktop binding's preInstall moves the directory into place.";
              upstream = "https://github.com/anomalyco/opencode/blob/dev/packages/desktop/crates/opencode-i18n/build.rs";
              reviewBy = "2027-01-15";
              breaks = "The OpenCode desktop package compiles, then fails at install with \"missing required i18n directory target/x86_64-unknown-linux-gnu/release/i18n\", so Beast cannot install the OpenCode desktop window.";
              undo = "In modules/ai/harness/opencode.nix, delete the overrideAttrs preInstall from the desktop binding in the top-level let, rename upstreamDesktop to desktop, and delete this entry.";
              keeps = "opencode/desktop";
              obsolete =
                !lib.hasInfix "ancestors().nth(3)" (
                  builtins.readFile "${inputs.opencode}/packages/desktop/crates/opencode-i18n/build.rs"
                );
            };

            programs.nix-ld = {
              enable = true;
              libraries = (desktop system).passthru.nixLdLibraries;
            };
          };

        provides.to-users.homeManager =
          { pkgs, ... }:
          let
            inherit (pkgs.stdenv.hostPlatform) system;
          in
          {
            home.packages = [ (desktop system) ];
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
