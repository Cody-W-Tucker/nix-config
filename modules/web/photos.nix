{ den, ... }:
{
  den.aspects = {
    nas.includes = [ den.aspects.photos ];
    photos.meta.need = "Photos and videos from our phones land in the family library.";
  };

  den.aspects.photos.nixos =
    {
      config,
      lib,
      mkNginxVhost,
      pkgs,
      ...
    }:

    let
      inherit (config.codyos.site) domain;
      inherit (pkgs.immich) machine-learning;
      pillowJxl = lib.findFirst (dep: lib.getName dep == "pillow-jxl-plugin") null (
        machine-learning.dependencies or [ ]
      );
      upstreamOpenexr = lib.findFirst (dep: lib.getName dep == "openexr") null (
        if pillowJxl == null then [ ] else pillowJxl.nativeBuildInputs or [ ]
      );
      python = if upstreamOpenexr == null then null else upstreamOpenexr.pythonModule;
      needsOpenexrBuildTools =
        upstreamOpenexr != null
        && python != null
        && (
          lib.versionOlder python.pkgs.build.version "1.6.1"
          || lib.versionOlder python.pkgs.scikit-build-core.version "1.1.1"
        );
      immichPython = pkgs.python3.override {
        packageOverrides = final: prev: {
          onnxruntime = prev.onnxruntime.override { inherit (pkgs.pkgsCuda) onnxruntime; };
          openexr =
            let
              build =
                if lib.versionOlder prev.build.version "1.6.1" then
                  prev.build.overridePythonAttrs {
                    version = "1.6.1";
                    src = pkgs.fetchFromGitHub {
                      owner = "pypa";
                      repo = "build";
                      tag = "1.6.1";
                      hash = "sha256-gzNjBVxt2x1qeNyPfJ+thp33/AYyyxAri+Pcd+UVow4=";
                    };
                  }
                else
                  prev.build;
              scikit-build-core =
                if lib.versionOlder prev.scikit-build-core.version "1.1.1" then
                  (prev.scikit-build-core.override { inherit build; }).overridePythonAttrs (old: {
                    version = "1.1.2";
                    src = pkgs.fetchFromGitHub {
                      owner = "scikit-build";
                      repo = "scikit-build-core";
                      tag = "v1.1.2";
                      hash = "sha256-/t2NEmArJsPmlTnwzLzoFViBUkC9LNEVDbdBAEPcoHg=";
                    };
                    disabledTests = old.disabledTests ++ [ "test_cmake_namespace_dir_is_not_a_module" ];
                  })
                else
                  prev.scikit-build-core;
              openexr = prev.openexr.override { inherit scikit-build-core; };
            in
            openexr.overrideAttrs (old: {
              nativeBuildInputs = map (
                input: if input == final.pypaBuildHook then input.override { inherit build; } else input
              ) old.nativeBuildInputs;
            });
        };
      };
    in
    {
      codyos.homepage.cards.Photos = {
        group = "Collect";
        order = 20;
        card = {
          href = "https://photos.${domain}";
          icon = "immich";
          description = "Photo Management";
        };
      };

      services.immich = {
        enable = true;
        package = pkgs.immich.override {
          immich-ml = pkgs.immich-ml.override { python3 = immichPython; };
        };
        host = "127.0.0.1";
        mediaLocation = "/mnt/backup/photos";
        group = "media";

        machine-learning.environment = {
          CUDA_VISIBLE_DEVICES = "0";
        };
        accelerationDevices = [
          "/dev/nvidiactl"
          "/dev/nvidia0"
          "/dev/nvidia-uvm"
        ];
      };

      playbook.workarounds.immich-openexr-build-tools = {
        reason = "immichPython uses newer PyPA build tools only for the OpenEXR Python bindings: the pinned nixpkgs tools do not meet OpenEXR 3.5.4's build requirements.";
        upstream = "https://github.com/NixOS/nixpkgs/pull/601466";
        reviewBy = "2027-01-15";
        breaks = "The NAS rebuild stops at OpenEXR, a test dependency of the JPEG XL plugin used by Immich machine learning.";
        undo = "In modules/web/photos.nix, remove the openexr entry from immichPython's packageOverrides, its build-tool bindings, and this workaround entry.";
        keeps = "photos";
        obsolete = config.services.immich.enable && !needsOpenexrBuildTools;
      };

      users.users.immich.extraGroups = [
        "video"
        "render"
        "media"
      ];

      services.nginx.virtualHosts = mkNginxVhost {
        host = "photos.${domain}";
        inherit (config.services.immich) port;
        proxyWebsockets = true;
        locationExtraConfig = ''
          client_max_body_size 50000M;
          proxy_read_timeout   600s;
          proxy_send_timeout   600s;
          send_timeout         600s;
        '';
      };
    };
}
