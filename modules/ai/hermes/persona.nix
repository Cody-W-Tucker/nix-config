{ den, ... }:
let
  stateHome = user: "${user.home}/.local/share/cognitive-assistant";
in
{
  den.aspects = {
    agents.includes = [ den.aspects.persona ];

    persona.nixos =
      { config, ... }:
      {
        services.restic.backups.nas-files.paths = [ (stateHome config.codyos.site.user) ];
      };
  };
}
