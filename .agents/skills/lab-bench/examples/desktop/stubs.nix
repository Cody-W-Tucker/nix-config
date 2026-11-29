{ lib, pkgs, ... }:
{
  boot.kernelPackages = lib.mkForce pkgs.linuxPackages;
  services = {
    xserver.videoDrivers = lib.mkForce [ "modesetting" ];
    prometheus.exporters.nvidia-gpu.enable = lib.mkForce false;
  };
  hardware.nvidia.nvidiaPersistenced = lib.mkForce false;
  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = lib.mkForce null;
    NVD_BACKEND = lib.mkForce null;
    GBM_BACKEND = lib.mkForce null;
    __GLX_VENDOR_LIBRARY_NAME = lib.mkForce null;
  };
  systemd = {
    automounts = lib.mkForce [ ];
    services.greetd = {
      after = [
        "home-manager-codyt.service"
        "suid-sgid-wrappers.service"
      ];
      wants = [ "suid-sgid-wrappers.service" ];
      requires = [ "home-manager-codyt.service" ];
    };
  };
  virtualisation = {
    memorySize = 6144;
    cores = 4;
    qemu.options = [ "-vga none -device virtio-gpu-pci" ];
  };
}
