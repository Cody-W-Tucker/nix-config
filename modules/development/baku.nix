{ den, ... }:
{
  den.aspects = {
    coding-agents.server.includes = [ den.aspects.baku ];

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

    baku.provides.to-users.homeManager =
      { osConfig, ... }:
      let
        vulkanDriver = {
          VK_DRIVER_FILES = "${osConfig.hardware.nvidia.package}/share/vulkan/icd.d/nvidia_icd.json";
        };
      in
      {
        home.sessionVariables = vulkanDriver;
        systemd.user.sessionVariables = vulkanDriver;
      };
  };
}
