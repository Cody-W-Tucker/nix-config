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
      {
        imports = [ inputs.zen-browser.homeModules.beta ];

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
