{ den, ... }:
{
  den.aspects.development.includes = [ den.aspects.git ];

  den.aspects.git = {
    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ pkgs.git ];
      };

    provides.to-users.homeManager =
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
            settings = {
              update.method = "never";
              customCommands = [
                {
                  key = "<c-n>";
                  context = "global";
                  description = "Start or watch the No Mistakes review";
                  command = ''
                    if [ "$(git branch --show-current)" = main ]; then
                      trap 'git switch main' EXIT
                      trap 'exit 130' INT TERM HUP
                    fi
                    no-mistakes
                  '';
                  output = "terminal";
                }
              ];
            };
          };
        };
      };
  };
}
