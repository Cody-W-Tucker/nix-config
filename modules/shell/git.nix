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
                command = ''start=$(git branch --show-current); returned=0; back() { if [ "$returned" = 1 ]; then return 0; fi; returned=1; if [ "$start" = main ]; then git switch main; return $?; fi; return 0; }; trap 'trap - EXIT INT TERM HUP; back; s=$?; if [ $s -ne 0 ]; then exit $s; fi; exit 130' INT; trap 'trap - EXIT INT TERM HUP; back; s=$?; if [ $s -ne 0 ]; then exit $s; fi; exit 143' TERM; trap 'trap - EXIT INT TERM HUP; back; s=$?; if [ $s -ne 0 ]; then exit $s; fi; exit 129' HUP; trap back EXIT; no-mistakes; nmstatus=$?; trap - EXIT INT TERM HUP; back; s=$?; if [ $s -ne 0 ]; then exit $s; fi; exit $nmstatus'';
                output = "terminal";
              }
            ];
          };
        };
      };
  };
}
