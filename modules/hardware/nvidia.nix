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
        {
          playbook.needs = lib.optionalAttrs (host ? nvidiaPowerLimit) {
            gpu-cooling = {
              experience = "The graphics card runs local models all day without overheating in its small case.";
              partOf = "local-ai";
              servedBy = [ "systemd.services.nvidia-power-limit" ];
            };
          };

          services = {
            xserver.videoDrivers = [ "nvidia" ];
            prometheus.exporters.nvidia-gpu = {
              enable = true;
              port = exporterPort;
            };
          };

          hardware.graphics.enable = true;

          hardware.nvidia = {
            open = true;
            powerManagement.enable = true;
            nvidiaPersistenced = host ? nvidiaPowerLimit;
            nvidiaSettings = false;
            moduleParams.nvidia.NVreg_TemporaryFilePath = "/var/tmp";
          };

          systemd.services = lib.optionalAttrs (host ? nvidiaPowerLimit) {
            nvidia-power-limit = {
              description = "Cap NVIDIA GPU board power and clock speed";
              wantedBy = [ "multi-user.target" ];
              after = [ "nvidia-persistenced.service" ];
              wants = [ "nvidia-persistenced.service" ];
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                ExecStart = [
                  "${lib.getExe' config.hardware.nvidia.package "nvidia-smi"} -pl ${toString host.nvidiaPowerLimit}"
                ]
                ++
                  lib.optional (host ? nvidiaMaxClock)
                    "${lib.getExe' config.hardware.nvidia.package "nvidia-smi"} -lgc 210,${toString host.nvidiaMaxClock}";
              };
            };
          };

          nix.settings = lib.mkIf host.localAi {
            extra-substituters = [
              "https://cache.nixos-cuda.org"
              "https://cache.flox.dev"
            ];
            extra-trusted-public-keys = [
              "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
              "flox-cache-public-1:7F4OyH7ZCnFhcze3fJdfyXYLQw/aV7GEed86nQ7IsOs="
            ];
          };

          networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
            config.services.prometheus.exporters.nvidia-gpu.port
          ];
        };
    };
  };
}
