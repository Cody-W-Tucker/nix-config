{
  den,
  inputs,
  lib,
  ...
}:
{
  den = {
    default.includes = [ den.aspects.home-manager ];

    aspects.home-manager.nixos.home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      backupFileExtension = "backup";
      sharedModules = [ inputs.sops-nix.homeModules.sops ];
      extraSpecialArgs = { inherit inputs; };
    };

    migrations.user-host-content.acknowledged = true;
    schema.host.includes = [ den.batteries.mutual-provider ];

    schema.user.classes = lib.modules.mkDefault [
      "user"
      "homeManager"
    ];
  };
}
