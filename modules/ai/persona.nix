{ den, ... }:
let
  stateHome = user: "${user.home}/.local/share/cognitive-assistant";
in
{
  den.aspects = {
    nas.includes = [ den.aspects.persona ];

    persona = {
      nixos =
        { config, ... }:
        {
          nas.backups.dataDirectories = [ (stateHome config.codyos.site.user) ];
        };

      provides.to-users.homeManager =
        { osConfig, ... }:
        {
          home.sessionVariables.CA_HOME = stateHome osConfig.codyos.site.user;
        };
    };
  };
}
