{ pkgs, ... }:
let
  section = {
    oldfilesDirectory = false;
    align = "center";
    foldSection = false;
    margin = 5;
    defaultColor = "";
    oldfilesAmount = 0;
  };
in
{
  playbook.workarounds.startup-nvim-cursor-guard = {
    reason = "startup.nvim restores the cursor 1ms after drawing without checking that its buffer is still current, so programs.nixvim.plugins.startup.package adds a patch that checks first. No evaluation-time signal shows a fix, so obsolete stays false; the patch stops applying once upstream changes those lines.";
    upstream = "https://github.com/max397574/startup.nvim/blob/master/lua/startup/init.lua";
    reviewBy = "2027-03-25";
    breaks = "Pressing a key as Neovim's start screen appears can open a picker and fail with \"Invalid cursor line: out of range\".";
    undo = "In modules/editor/_plugins/startup.nix, delete the `package` override and this entry, then delete startup-cursor-guard.patch.";
    files = [ ./startup-cursor-guard.patch ];
  };

  programs.nixvim.plugins.startup = {
    enable = true;
    package = pkgs.vimPlugins.startup-nvim.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ ./startup-cursor-guard.patch ];
    });
    settings = {
      header = section // {
        type = "text";
        title = "Header";
        content = [
          "░█████╗░░█████╗░██████╗░██╗░░░██╗  ░██╗░░░░░░░██╗░█████╗░░██████╗  ██╗░░██╗███████╗██████╗░███████╗"
          "██╔══██╗██╔══██╗██╔══██╗╚██╗░██╔╝  ░██║░░██╗░░██║██╔══██╗██╔════╝  ██║░░██║██╔════╝██╔══██╗██╔════╝"
          "██║░░╚═╝██║░░██║██║░░██║░╚████╔╝░  ░╚██╗████╗██╔╝███████║╚█████╗░  ███████║█████╗░░██████╔╝█████╗░░"
          "██║░░██╗██║░░██║██║░░██║░░╚██╔╝░░  ░░████╔═████║░██╔══██║░╚═══██╗  ██╔══██║██╔══╝░░██╔══██╗██╔══╝░░"
          "╚█████╔╝╚█████╔╝██████╔╝░░░██║░░░  ░░╚██╔╝░╚██╔╝░██║░░██║██████╔╝  ██║░░██║███████╗██║░░██║███████╗"
          "░╚════╝░░╚════╝░╚═════╝░░░░╚═╝░░░  ░░░╚═╝░░░╚═╝░░╚═╝░░╚═╝╚═════╝░  ╚═╝░░╚═╝╚══════╝╚═╝░░╚═╝╚══════╝"
        ];
        highlight = "Statement";
      };
      body = section // {
        type = "mapping";
        title = "Menu";
        content = [
          [
            " Find File"
            "Telescope find_files"
            "ff"
          ]
          [
            "󰍉 Find Word"
            "Telescope live_grep"
            "fg"
          ]
          [
            " Recent Files"
            "Telescope oldfiles"
            "fo"
          ]
          [
            " File Browser"
            "Yazi"
            "-"
          ]
        ];
        highlight = "string";
      };
      options.paddings = [
        1
        3
      ];
      parts = [
        "header"
        "body"
      ];
    };
  };
}
