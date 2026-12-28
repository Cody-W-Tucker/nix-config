{ den, ... }:
{
  den.aspects.desktop.includes = [ den.aspects.vesktop ];

  den.aspects.vesktop.provides.to-users.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.vesktop ];
    };
}
