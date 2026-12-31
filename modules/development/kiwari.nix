{ den, inputs, ... }:
{
  den.aspects.harness.includes = [ den.aspects.kiwari ];

  den.aspects.kiwari.provides.to-users.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ inputs.kiwari.packages.${pkgs.stdenv.hostPlatform.system}.kiwari ];
    };
}
