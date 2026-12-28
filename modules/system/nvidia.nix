{ den, ... }:
let
  exporterPort = 9835;
in
{
  den.aspects = {
    nvidia = {
      prometheus-targets =
        { host, ... }:
        {
          host = host.name;
          ports.nvidia-gpu = exporterPort;
        };

      nixos =
        { config, ... }:
        {
          services = {
            xserver.videoDrivers = [ "nvidia" ];
            prometheus.exporters.nvidia-gpu.enable = true;
          };

          hardware.graphics.enable = true;

          hardware.nvidia = {
            open = true;
            powerManagement.enable = true;
            nvidiaSettings = false;
            moduleParams.nvidia.NVreg_TemporaryFilePath = "/var/tmp";
          };

          networking.firewall.interfaces.tailscale0.allowedTCPPorts = [
            config.services.prometheus.exporters.nvidia-gpu.port
          ];
        };

      desktop.includes = [ den.aspects.nvidia ];

      server = {
        includes = [ den.aspects.nvidia ];

        nixos =
          {
            config,
            host,
            lib,
            ...
          }:
          let
            nvidiaSmi = lib.getExe' config.hardware.nvidia.package "nvidia-smi";
          in
          {
            playbook.needs.gpu-cooling = {
              experience = "The graphics card runs local models all day without overheating in its small case.";
              servedBy = [ "systemd.services.nvidia-power-limit" ];
            };

            hardware.nvidia.nvidiaPersistenced = true;

            systemd.services.nvidia-power-limit = {
              description = "Cap NVIDIA GPU board power and clock speed";
              wantedBy = [ "multi-user.target" ];
              after = [ "nvidia-persistenced.service" ];
              wants = [ "nvidia-persistenced.service" ];
              serviceConfig = {
                Type = "oneshot";
                RemainAfterExit = true;
                ExecStart = [
                  "${nvidiaSmi} -pl ${toString host.nvidiaPowerLimit}"
                  "${nvidiaSmi} -lgc 210,${toString host.nvidiaMaxClock}"
                ];
              };
            };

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
  };
}
