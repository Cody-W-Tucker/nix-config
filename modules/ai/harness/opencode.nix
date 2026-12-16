{ den, inputs, ... }:
let
  webPort = 4096;

  runeId = "https://github.com/anomalyco/rune#b96620364dcf91b9fa2b8835f2973c3e5469569a";
  upstreamDesktopHashes =
    (builtins.fromJSON (builtins.readFile "${inputs.opencode}/nix/hashes.json")).desktop;
  upstreamDesktop = system: inputs.opencode.packages.${system}.desktop;
  desktop =
    system:
    (upstreamDesktop system).override {
      desktopHashes = upstreamDesktopHashes // {
        cargoGit = upstreamDesktopHashes.cargoGit // {
          ${runeId} = "sha256-uAh45H3qMSEcORoVNiW7wN7U4QOCsXPIPBi51A+J5bc=";
        };
      };
    };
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

      desktop = {
        meta.need = {
          experience = "I drive OpenCode in a desktop window.";
          partOf = "agents-anywhere";
        };

        nixos =
          { pkgs, ... }:
          let
            inherit (pkgs.stdenv.hostPlatform) system;
            upstreamRuneIds = map (spec: spec.id) (upstreamDesktop system).passthru.updaters.cargoGitMeta;
          in
          {
            playbook.workarounds.opencode-desktop-rune-hash = {
              reason = "anomalyco/opencode's nix/hashes.json has no desktop.cargoGit hash for the Rune revision packages/desktop/Cargo.lock locks, so desktop.nix falls back to lib.fakeHash; the opencode harness module overrides the desktop package's desktopHashes argument to add it.";
              upstream = "https://github.com/anomalyco/opencode/blob/dev/nix/hashes.json";
              reviewBy = "2027-01-15";
              breaks = "The OpenCode desktop package fails to build with a hash mismatch in the fixed-output derivation rune-b966203, so Beast cannot install the OpenCode desktop window.";
              undo = "In modules/ai/harness/opencode.nix, delete runeId, upstreamDesktopHashes and the desktop override in the top-level let, rename upstreamDesktop to desktop, and delete upstreamRuneIds and this entry.";
              keeps = "opencode/desktop";
              obsolete = upstreamDesktopHashes.cargoGit ? ${runeId} || !(builtins.elem runeId upstreamRuneIds);
              probe = pkgs.writeShellApplication {
                name = "opencode-desktop-rune-hash-probe";
                runtimeInputs = [
                  pkgs.gnugrep
                  pkgs.jq
                ];
                text = ''
                  revs=$(grep -o 'anomalyco/rune?rev=[0-9a-f]*' ${inputs.opencode}/packages/desktop/Cargo.lock | sort -u | cut -d= -f2 || true)
                  for rev in $revs; do
                    if ! jq -e --arg id "https://github.com/anomalyco/rune#$rev" '.desktop.cargoGit[$id]' ${inputs.opencode}/nix/hashes.json >/dev/null; then
                      echo "nix/hashes.json has no hash for Rune $rev"
                      exit 0
                    fi
                  done
                  exit 1
                '';
              };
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
