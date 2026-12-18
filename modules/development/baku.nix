{ den, ... }:
{
  den.aspects = {
    nas.includes = [ den.aspects.baku ];

    baku.nixos =
      { config, pkgs, ... }:
      {
        programs.nix-ld = {
          enable = true;
          libraries = [
            pkgs.stdenv.cc.cc.lib
            pkgs.libGL
            pkgs.libx11
            pkgs.libxext
            pkgs.libxt
            pkgs.libsm
            pkgs.libice
            config.hardware.nvidia.package
          ];
        };
      };
  };
}
