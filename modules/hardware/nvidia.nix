{ den, ... }:
let
  exporterPort = 9835;
in
{
  den.aspects = {
    beast.includes = [ den.aspects.nvidia ];
    nas.includes = [ den.aspects.nvidia ];

    nvidia = {
      prometheus-targets =
        { host, ... }:
        {
          host = host.name;
          ports.nvidia-gpu = exporterPort;
        };

      nixos =
        {
          config,
          host,
          lib,
          ...
        }:
        let
          upstreamNvidia = config.boot.kernelPackages.nvidiaPackages.production;
          patchDisplayWake = host ? nvidiaDisplayWakePatch;
          patchedOpen = upstreamNvidia.open.overrideAttrs (old: {
            patches = (old.patches or [ ]) ++ [ ./_nvidia-flip-event-timeout.patch ];
          });
          nvidiaPackage =
            if patchDisplayWake then
              upstreamNvidia.overrideAttrs (old: {
                passthru = (old.passthru or { }) // {
                  open = patchedOpen;
                };
              })
            else
              upstreamNvidia;
        in
        {
          services = {
            xserver.videoDrivers = [ "nvidia" ];
            prometheus.exporters.nvidia-gpu = {
              enable = true;
              port = exporterPort;
            };
          };

          hardware.nvidia = {
            open = true;
            powerManagement.enable = true;
            nvidiaPersistenced = true;
            package = nvidiaPackage;
            nvidiaSettings = false;
            moduleParams.nvidia.NVreg_TemporaryFilePath = "/var/tmp";
          };

          networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
            config.services.prometheus.exporters.nvidia-gpu.port
          ];

          playbook.needs =
            lib.optionalAttrs (host ? nvidiaPowerLimit) {
              gpu-cooling = {
                experience = "The graphics card runs local models all day without overheating in its small case.";
                partOf = "local-ai";
                servedBy = [ "systemd.services.nvidia-power-limit" ];
              };
            }
            // lib.optionalAttrs patchDisplayWake {
              display-wake = {
                experience = "Beast's monitor comes back reliably after DPMS-off or suspend instead of staying dark until the monitor is power-cycled.";
                servedBy = [ "hardware.nvidia.package" ];
              };
            };

          playbook.workarounds = lib.optionalAttrs patchDisplayWake {
            nvidia-flip-event-timeout = {
              reason = "NVIDIA open kernel modules 620.85.02 deadlock blocking atomic commits against the NVKMS event thread on DPMS/suspend wake (upstream issue #1361), so hardware.nvidia.package appends upstream PR #1572, which keeps the event thread free of DRM locks. The fix is an unmerged draft PR with no released version containing it, so no version predicate can detect obsolescence yet; the review date forces a re-check, and the patch failing to apply fails the build loudly when upstream text moves.";
              upstream = "https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1572";
              reviewBy = "2027-03-31";
              breaks = "Beast's Samsung monitor sometimes stays dark after a DPMS or suspend wake ('Flip event timeout on head 0' in the kernel log) until the monitor is power-cycled or the machine rebooted.";
              undo = "In modules/hardware/nvidia.nix, delete the nvidiaPackage override and the playbook.workarounds.nvidia-flip-event-timeout entry, restore `package = config.boot.kernelPackages.nvidiaPackages.production;`, and delete modules/hardware/_nvidia-flip-event-timeout.patch.";
              files = [ "modules/hardware/_nvidia-flip-event-timeout.patch" ];
              keeps = "display-wake";
            };
          };

          systemd.services = lib.optionalAttrs (host ? nvidiaPowerLimit) {
            nvidia-power-limit = {
              description = "Cap NVIDIA GPU board power (nvidia-smi -pl)";
              wantedBy = [ "multi-user.target" ];
              after = [
                "nvidia-persistenced.service"
                "systemd-udev-settle.service"
              ];
              wants = [ "nvidia-persistenced.service" ];
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                ExecStart = "${lib.getExe' config.hardware.nvidia.package "nvidia-smi"} -pl ${toString host.nvidiaPowerLimit}";
              };
            };
          };

          nixpkgs.config.cudaSupport = true;
          nix.settings = {
            extra-substituters = [
              "https://cache.nixos-cuda.org"
              "https://cache.flox.dev"
            ];
            extra-trusted-public-keys = [
              "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
              "flox-cache-public-1:7F4OyH7ZCnFhcze3fJdfyXYLQw/aV7GEed86nQ7IsOs="
            ];
          };
        };
    };
  };
}
