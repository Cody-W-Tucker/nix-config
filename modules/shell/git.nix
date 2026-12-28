{ den, ... }:
{
  den.default.includes = [ den.aspects.git ];

  den.aspects.git = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ pkgs.git ];
      };

    homeManager =
      { osConfig, ... }:
      {
        programs = {
          zsh.shellAliases.gg = "lazygit";
          gh.enable = true;
          git = {
            enable = true;
            ignores = [
              "tmp"
              ".nix-shell"
              ".direnv/"
              "__pycache__/"
            ];
            settings = {
              user = {
                name = "Cody W Tucker";
                inherit (osConfig.codyos.site.user) email;
              };
              alias.st = "status";
              init.defaultBranch = "main";
              pull.rebase = true;
              push.autoSetupRemote = true;
              core.editor = "nvim";
              color = {
                ui = "auto";
                branch = "auto";
                diff = "auto";
                status = "auto";
              };
            };
          };
          lazygit = {
            enable = true;
            settings.customCommands = [
              {
                key = "<c-n>";
                context = "global";
                description = "Start or watch the No Mistakes review";
                command = ''start=$(git branch --show-current); returned=0; back() { [ "$returned" = 1 ] && return; returned=1; [ "$start" = main ] && git switch main; }; trap 'back; exit 130' INT; trap 'back; exit 143' TERM; trap 'back; exit 129' HUP; trap back EXIT; no-mistakes; back'';
                output = "terminal";
              }
            ];
          };
        };
      };
  };
}
