{ den, inputs, ... }:
{
  den = {
    aspects.beast.includes = [ den.aspects.hex ];
    aspects.hex = {
      meta.need = "I dictate into any app on the desktop and a local model on this machine pastes it.";

      provides.to-users.homeManager = {
        imports = [ inputs.hex.homeManagerModules.hex ];

        programs.hex = {
          enable = true;
          autostart = true;
          model = "parakeet_unified_en";
          installModel = true;
          settings = {
            shortcut_mode = "toggle";
            paste_with_shift = true;
          };
        };
      };
    };
  };
}
