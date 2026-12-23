{ lib, ... }:
let
  tmpfs = {
    fsType = "tmpfs";
    device = "tmpfs";
  };
in
{
  options.sops.secrets = lib.mkOption {
    default = { };
    type = lib.types.attrsOf (
      lib.types.submodule (
        { name, ... }:
        {
          options.path = lib.mkOption {
            type = lib.types.str;
            default = "/run/secrets/${name}";
          };
        }
      )
    );
  };

  config = {
    services = {
      postgresql.enable = true;
      sanoid.enable = lib.mkForce false;
    };
    virtualisation = {
      memorySize = 2048;
      cores = 2;
      fileSystems = {
        "/mnt/projects" = tmpfs;
        "/mnt/appdata" = tmpfs;
        "/mnt/backup/backups" = tmpfs;
      };
    };
  };
}
