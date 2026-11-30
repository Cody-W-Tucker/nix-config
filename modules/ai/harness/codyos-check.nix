{
  den.aspects.harness.homeManager =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      plugin = file: pkgs.replaceVars file { check = lib.getExe pkgs.codyos-check; };
      stopHook = hook: {
        Stop = [
          {
            hooks = [
              {
                type = "command";
                command = "codyos-check --hook=${hook}";
                timeout = 300;
              }
            ];
          }
        ];
      };
    in
    {
      home = {
        packages = [ pkgs.codyos-check ];
        file = {
          "${config.programs.pi-coding-agent.configDir}/extensions/codyos-check.js".source =
            plugin ./_codyos-check/pi.js;
          ".gemini/config/hooks.json".text = builtins.toJSON {
            codyos-check = stopHook "antigravity";
          };
        };
      };

      xdg.configFile."opencode/plugins/codyos-check.js".source = plugin ./_codyos-check/opencode.js;

      programs = {
        claude-code.settings.hooks = stopHook "claude";
        codex.hooks = stopHook "claude";
      };
    };
}
