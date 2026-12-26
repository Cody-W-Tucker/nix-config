{
  den,
  inputs,
  ...
}:
{
  den.aspects.beast.includes = [ den.aspects.apps ];

  den.aspects.apps = {
    nixos.programs.kdeconnect.openFirewall = true;

    provides.to-users.homeManager =
      { pkgs, ... }:
      let
        hermesPackage = inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
          pmPackages = pkgs.lib.filterAttrs (_: pkgs.lib.isDerivation) (
            pkgs.unstable.callPackage "${inputs.hermes-agent}/nix/pm-packages.nix" {
              patchelf = pkgs.unstable.patchelfUnstable // {
                overrideAttrs = _: pkgs.unstable.patchelfUnstable;
              };
            }
          );
        };
        inherit (hermesPackage) hermesDesktop;
      in
      {
        imports = [
          inputs.zen-browser.homeModules.beta
          ./_obsidian
        ];

        playbook.needs = {
          phone-and-desktop = {
            experience = "My phone pairs with the desktop and its contacts show up there.";
            servedBy = [
              "services.kdeconnect"
              "home.packages.kpeople"
            ];
          };
          pixel-buds = {
            experience = "My Pixel Buds pair with the desktop and their buttons control playback.";
            servedBy = [ "services.mpris-proxy" ];
          };
          navidrome = {
            experience = "I play my music library in Feishin.";
            partOf = "media";
            servedBy = [ "home.packages.feishin" ];
          };
          hermes-agent = {
            experience = "I ask Hermes from the desktop app or Discord, and it runs scheduled jobs and client work across my Google Workspace, notes and past sessions.";
            partOf = "local-ai";
            servedBy = [ "home.packages.hermes-desktop" ];
          };
          remote-help = {
            experience = "I help other people on their computers from my desk.";
            servedBy = [ "home.packages.rustdesk" ];
          };
          web-apps = {
            experience = "Home apps and AI chats open in their own windows, apart from my browser.";
            servedBy = [ "programs.chromium" ];
          };
          cursor = {
            experience = "Cursor is ready when I want it, since I pay for its subscription and it gives me Grok.";
            servedBy = [ "programs.cursor" ];
          };
          demos = {
            experience = "I record my screen for demos.";
            servedBy = [ "programs.obs-studio" ];
          };
        };

        playbook.workarounds.hermes-desktop-patchelf = {
          reason = "Hermes's pm-packages wrap patchelf in patchelfFixed, which backports NixOS/patchelf#672; nixpkgs' patchelf 0.19.3 already contains it, so the patch no longer applies. hermesPackage swaps in patchelfUnstable, whose overrideAttrs ignores the backport. Obsolete once pm-packages.nix, given nixpkgs' own patchelf, no longer adds that patch.";
          upstream = "https://github.com/NousResearch/hermes-agent/pull/152542";
          reviewBy = "2027-01-15";
          breaks = "Building Hermes Desktop fails because the patchelf patch Hermes backports does not apply.";
          undo = "In modules/apps/apps.nix, delete the `hermesPackage` binding with its pmPackages override (patchelf = pkgs.unstable.patchelfUnstable // ...) and take `hermesDesktop` from `inputs.hermes-agent.packages.${pkgs.stdenv.hostPlatform.system}.default` directly.";
          obsolete =
            !pkgs.lib.any
              (
                dep:
                pkgs.lib.any (patch: pkgs.lib.hasInfix "header-load-overlap" (patch.name or "")) (
                  dep.patches or [ ]
                )
              )
              (pkgs.unstable.callPackage "${inputs.hermes-agent}/nix/pm-packages.nix" { })
              .python.nativeBuildInputs;
        };

        home.sessionVariables.TERMINAL = "kitty";

        programs = {
          zsh.shellAliases = {
            ssh- = "kitty +kitten ssh";
            copy = "kitten clipboard";
          };
          kitty = {
            enable = true;
            settings = {
              remember_window_size = "no";
              auto_reload_config = "-1";
              shell_integration = "no-cursor";
              window_padding_width = "0 8";
              confirm_os_window_close = "0";
              wayland_titlebar_color = "system";
              cursor_shape = "block";
              enable_audio_bell = "no";
              cursor_trail = 1;
              cursor_trail_start_threshold = 3;
              cursor_trail_decay = "0.1 0.4";
              tab_bar_style = "powerline";
            };
          };
          cursor.enable = true;
          zen-browser = {
            enable = true;
            setAsDefaultBrowser = true;
          };
          chromium = {
            enable = true;
            commandLineArgs = [ "--load-media-router-component-extension=1" ];
          };
          obs-studio.enable = true;
        };

        services = {
          kdeconnect = {
            enable = true;
            indicator = true;
          };
          mpris-proxy.enable = true;
        };

        home.packages = with pkgs; [
          (
            (hermesDesktop.override {
              extraEnv = {
                ELECTRON_OZONE_PLATFORM_HINT = "wayland";
                HERMES_DESKTOP_NVIDIA_SWIFTSHADER = "0";
                HERMES_DESKTOP_HERMES = "";
                HERMES_DESKTOP_IGNORE_EXISTING = "1";
              };
            }).overrideAttrs
              (old: {
                postFixup = (old.postFixup or "") + ''
                  wrapProgram "$out/bin/hermes-desktop" \
                    --add-flags "--disable-features=Vulkan"
                '';
              })
          )
          libnotify
          nixd
          gcalcli
          feishin
          vesktop
          rustdesk-flutter
          imagemagick
          libsecret
          kdePackages.kpeople
        ];
      };
  };
}
