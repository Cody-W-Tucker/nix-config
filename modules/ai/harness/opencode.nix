{ den, inputs, ... }:
let
  webPort = 4096;

  missingCargoGitHashes = {
    "https://github.com/anomalyco/rune#270b48787271918a6585bd5179a16da100c845a4" =
      "sha256-0rKkskE63z27uKbWP/BocmXZ+QGpLaLtsL2j4C5yogs=";
    "https://github.com/anomalyco/psychoscript#8e22e3f360341c831c7483b6fa3589da310fd180" =
      "sha256-uTNGxrulqKNyjryYfWK0Aqg3l8W+ufcFyt++iOaTYrM=";
  };
  upstreamDesktopHashes =
    (builtins.fromJSON (builtins.readFile "${inputs.opencode}/nix/hashes.json")).desktop;
  upstreamDesktop = system: inputs.opencode.packages.${system}.desktop;
  desktop =
    system:
    (upstreamDesktop system).override {
      desktopHashes = upstreamDesktopHashes // {
        cargoGit = upstreamDesktopHashes.cargoGit // missingCargoGitHashes;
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
              locationExtraConfig = "proxy_read_timeout 3600s;";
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
            upstreamCargoGitIds = map (spec: spec.id) (upstreamDesktop system).passthru.updaters.cargoGitMeta;
            missingIds = builtins.attrNames missingCargoGitHashes;
          in
          {
            playbook.workarounds.opencode-desktop-rune-hash = {
              reason = "anomalyco/opencode's nix/hashes.json has no desktop.cargoGit hashes for the Rune and Psychoscript revisions packages/desktop/Cargo.lock locks (missingCargoGitHashes), so desktop.nix falls back to lib.fakeHash; the opencode harness module overrides the desktop package's desktopHashes argument to add them.";
              upstream = "https://github.com/anomalyco/opencode/blob/dev/nix/hashes.json";
              reviewBy = "2027-01-15";
              breaks = "The OpenCode desktop package fails to build with a hash mismatch in the fixed-output derivations for the locked Rune and Psychoscript revisions, so Beast cannot install the OpenCode desktop window.";
              undo = "In modules/ai/harness/opencode.nix, delete missingCargoGitHashes, upstreamDesktopHashes and the desktop override in the top-level let, rename upstreamDesktop to desktop, and delete upstreamCargoGitIds, missingIds and this entry.";
              keeps = "opencode/desktop";
              obsolete = builtins.any (
                id: upstreamDesktopHashes.cargoGit ? ${id} || !(builtins.elem id upstreamCargoGitIds)
              ) missingIds;
              probe = pkgs.writeShellApplication {
                name = "opencode-desktop-rune-hash-probe";
                runtimeInputs = [
                  pkgs.gnugrep
                  pkgs.jq
                ];
                text = ''
                  specs=$(grep -o 'anomalyco/\(rune\|psychoscript\)?rev=[0-9a-f]*' ${inputs.opencode}/packages/desktop/Cargo.lock | sort -u || true)
                  for spec in $specs; do
                    repo=$(printf '%s' "$spec" | cut -d/ -f2 | cut -d? -f1)
                    rev=$(printf '%s' "$spec" | cut -d= -f2)
                    if ! jq -e --arg id "https://github.com/anomalyco/$repo#$rev" '.desktop.cargoGit[$id]' ${inputs.opencode}/nix/hashes.json >/dev/null; then
                      echo "nix/hashes.json has no hash for $repo $rev"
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
