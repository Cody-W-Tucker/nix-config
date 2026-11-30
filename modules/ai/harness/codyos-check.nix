{
  den.aspects.harness.homeManager =
    { lib, pkgs, ... }:
    let
      check = lib.getExe pkgs.codyos-check;
    in
    {
      home.packages = [ pkgs.codyos-check ];

      xdg.configFile."opencode/plugins/codyos-check.js".source =
        pkgs.replaceVars ./_codyos-check/opencode.js
          {
            inherit check;
          };

      programs.claude-code.settings.hooks.Stop = [
        {
          hooks = [
            {
              type = "command";
              command = "${check} --claude";
              timeout = 300;
            }
          ];
        }
      ];
    };
}
