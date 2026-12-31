{ den, inputs, ... }:
{
  den.aspects.harness.includes = [ den.aspects.kin ];

  den.aspects.kin.provides.to-users.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ inputs.kintsugi.packages.${pkgs.stdenv.hostPlatform.system}.kin ];
    };
}
