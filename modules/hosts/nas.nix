{ den, ... }:
{
  den.hosts.x86_64-linux.nas = {
    channel = "stable";
    localAi = true;
    nvidiaPowerLimit = 123;
    nvidiaMaxClock = 2100;
    maxPipelineRuns = 8;
    users.codyt = { };
    lan = "192.168.1.2";
    tailscale = "100.81.249.65";
    lanInterface = "enp6s0";
  };

  den.aspects.nas = {
    includes = with den.aspects; [
      personal-assistants.server
      voice.transcription
      reading
      work.server
      home
      media.server
      media-downloads
      knowledge.index
      development
      coding-agents.server
      local-models
      nvidia.power-limited
      system-updates.builder
      monitoring.collector
      backups.server
      network.gateway
    ];

    provides.to-users.homeManager.home.stateVersion = "25.11";

    nixos =
      {
        config,
        host,
        lib,
        ...
      }:
      let
        inherit (config.codyos) site;
      in
      {
        imports = [ ./_nas-hardware.nix ];

        boot = {
          kernelParams = [ "zfs.zfs_arc_max=8589934592" ];
          supportedFilesystems = [ "zfs" ];
          zfs.extraPools = [ "backup" ];
          zfs.forceImportRoot = false;
        };

        fileSystems = lib.genAttrs' [ "Projects" "Knowledge" ] (
          folder:
          lib.nameValuePair "${site.user.home}/${folder}" {
            device = "/mnt/${lib.toLower folder}";
            fsType = "none";
            options = [ "bind" ];
          }
        );

        services = {
          tailscale = {
            useRoutingFeatures = "server";
            extraSetFlags = [
              "--advertise-routes=${site.lan.subnet}"
              "--accept-dns=false"
            ];
          };
          zfs.autoScrub.enable = true;
          btrfs.autoScrub = {
            enable = true;
            fileSystems = [
              "/"
              "/mnt/appdata"
            ];
          };
        };

        networking = {
          hostName = "nas";
          hostId = "60f0861b";
          networkmanager.ensureProfiles.profiles."Wired connection 1" = {
            connection = {
              id = "Wired connection 1";
              uuid = "faa5cfb6-2e8f-34f2-981e-194fbc74a105";
              type = "802-3-ethernet";
              interface-name = host.lanInterface;
              autoconnect = true;
              autoconnect-priority = 100;
            };
            ipv4 = {
              method = "manual";
              addresses = "${site.hosts.nas.lan}/${toString site.lan.prefixLength}";
              inherit (site.lan) gateway;
              may-fail = false;
            };
            ipv6.method = "auto";
          };
        };

        hardware = {
          bluetooth.enable = true;
        };

        system.stateVersion = "26.05";

      };
  };
}
