{ den, ... }:
let
  stateHome = user: "${user.home}/.local/share/cognitive-assistant";
in
{
  den.aspects = {
    agents.includes = [ den.aspects.persona ];

    persona = {
      nixos =
        { config, ... }:
        {
          services.restic.backups.nas-files.paths = [ (stateHome config.codyos.site.user) ];
        };

      provides.to-users.homeManager =
        { osConfig, ... }:
        {
          home.sessionVariables.CA_HOME = stateHome osConfig.codyos.site.user;
        };
    };
  };
}
