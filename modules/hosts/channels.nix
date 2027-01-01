{ inputs, ... }:
let
  channels = {
    stable = {
      inherit (inputs) nixpkgs;
      home-manager = inputs.home-manager-stable;
      nixvim = inputs.nixvim-stable;
    };
    unstable = {
      nixpkgs = inputs.nixpkgs-unstable;
      inherit (inputs) home-manager nixvim;
    };
  };
in
{
  den.schema.host =
    { config, lib, ... }:
    let
      channel = channels.${config.channel};
    in
    {
      options = {
        channel = lib.mkOption {
          type = lib.types.enum (builtins.attrNames channels);
          description = "nixpkgs channel the host is built from (selects the paired HM and NixVim).";
        };
        nixvimModule = lib.mkOption {
          type = lib.types.raw;
          description = "NixVim Home Manager module matching the host's channel.";
        };
      };

      config = {
        instantiate = lib.mkDefault (
          args:
          channel.nixpkgs.lib.nixosSystem (
            args
            // {
              inherit (config) system;
              specialArgs = {
                inherit inputs;
                inherit (inputs) self;
              };
            }
          )
        );
        home-manager.module = lib.mkDefault channel.home-manager.nixosModules.home-manager;
        nixvimModule = lib.mkDefault channel.nixvim.homeModules.nixvim;
      };
    };
}
