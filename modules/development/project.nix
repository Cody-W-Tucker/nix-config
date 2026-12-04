{ den, inputs, ... }:
{
  den.aspects = {
    beast.includes = [ den.aspects.project ];

    project.provides.to-users.homeManager =
      { pkgs, ... }:
      {
        home.packages = [ inputs.dev-templates.packages.${pkgs.stdenv.hostPlatform.system}.project ];
      };
  };
}
