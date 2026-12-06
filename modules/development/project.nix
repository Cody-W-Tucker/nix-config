{ den, inputs, ... }:
{
  den.default.includes = [ den.aspects.project ];

  den.aspects.project.provides.to-users.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ inputs.playbook.packages.${pkgs.stdenv.hostPlatform.system}.project ];
    };
}
