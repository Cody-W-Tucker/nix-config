{ den, ... }:
{
  den = {
    aspects.hardware-baseline.meta.need = "Firmware updates install on their own and take effect the next time a machine reboots.";

    aspects.hardware-baseline.nixos =
      { config, lib, ... }:
      {
        boot.loader = {
          systemd-boot = {
            enable = true;
            bootCounting.enable = true;
          };
          efi.canTouchEfiVariables = true;
        };
        hardware.enableRedistributableFirmware = true;
        services.fwupd.enable = true;
        systemd = {
          services.fwupd-update = {
            description = "Install pending firmware updates without rebooting";
            wants = [ "network-online.target" ];
            after = [
              "network-online.target"
              "fwupd.service"
            ];
            serviceConfig = {
              Type = "oneshot";
              ExecStart = [
                "${lib.getExe' config.services.fwupd.package "fwupdmgr"} refresh --json"
                "${lib.getExe' config.services.fwupd.package "fwupdmgr"} update --json --no-reboot-check"
              ];
              SuccessExitStatus = [ 2 ];
            };
          };
          timers.fwupd-update = {
            wantedBy = [ "timers.target" ];
            timerConfig = {
              OnCalendar = "Sun 04:30";
              RandomizedDelaySec = "30m";
              Persistent = true;
            };
          };
        };
        hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
        swapDevices = [
          {
            device = "/swapfile";
            size = 32768;
          }
        ];
      };

    default.includes = [ den.aspects.hardware-baseline ];
  };
}
