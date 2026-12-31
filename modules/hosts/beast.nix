{ den, ... }:
{
  den.hosts.x86_64-linux.beast = {
    channel = "unstable";
    localAi = false;
    maxPipelineRuns = 2;
    users.codyt = { };
    lan = "192.168.1.3";
    tailscale = "100.108.143.19";
    mac = "60:cf:84:7a:a3:4a";

    hardwareConfig = {
      workspace = [
        {
          workspace = "1";
          monitor = "DP-1";
          default = true;
        }
      ];
      monitor = [
        {
          output = "DP-1";
          mode = "2560x1440@239.97";
          position = "0x0";
          vrr = 3;
          bitdepth = 10;
          cm = "hdr";
          sdrbrightness = 1;
          sdrsaturation = 1;
          sdr_max_luminance = 340;
        }
      ];
      hypridle.suspendTimeout = 3600;
    };
  };

  den.aspects.beast = {
    includes = with den.aspects; [
      desktop
      speak.desktop
      notes.desktop
      edit
      edit.desktop
      harness
      harness.desktop
      agents.desktop
      work.desktop
      watch.desktop
      nvidia.desktop
      updates
      updates.desktop
      health
      health.desktop
      backups
      backups.desktop
      network
    ];

    provides.to-users.homeManager.home.stateVersion = "25.05";

    nixos =
      { pkgs, ... }:
      {
        imports = [
          ./_beast-hardware.nix
        ];

        kintsugi.workarounds.opensnitch-ebpf-llvm22 = {
          reason = "nixpkgs' opensnitch-ebpf compiles its BPF programs with host-target clang and then llc -march=bpf, which LLVM 23 rejects with a Target-incompatible DataLayout error; boot.kernelPackages extends linuxPackages_latest so opensnitch-ebpf builds with llvmPackages_22. The probe builds the package without the override, so obsolete stays false.";
          upstream = "https://github.com/NixOS/nixpkgs/blob/master/pkgs/os-specific/linux/opensnitch-ebpf/default.nix";
          reviewBy = "2027-01-15";
          breaks = "Beast's system fails to build because opensnitch-ebpf (the eBPF process monitor services.opensnitch uses) aborts in llc with \"Can't create a MachineFunction using a Module with a Target-incompatible DataLayout\".";
          undo = "In modules/hosts/beast.nix, set boot.kernelPackages back to pkgs.linuxPackages_latest and delete this entry and modules/hosts/_opensnitch-ebpf-probe.nix.";
          keeps = "egress-audit";
          probe = pkgs.callPackage ./_opensnitch-ebpf-probe.nix {
            inherit (pkgs.linuxPackages_latest) opensnitch-ebpf;
          };
        };

        boot.kernelPackages = pkgs.linuxPackages_latest.extend (
          _: super: {
            opensnitch-ebpf = super.opensnitch-ebpf.override { llvmPackages = pkgs.llvmPackages_22; };
          }
        );

        networking = {
          hostName = "beast";
          networkmanager.settings.connection."wifi.powersave" = 2;
        };

        system.stateVersion = "25.05";
      };
  };
}
