{ den, inputs, ... }:
{
  den.aspects.local-models.includes = [ den.aspects.laya ];

  den.aspects.laya = {
    meta.need = {
      experience = "Links I save are sorted the way I would sort them, and the sorting keeps learning my taste.";
      servedBy = [
        "systemd.services.laya"
        "systemd.services.laya-train"
        "systemd.timers.laya-train"
        "environment.systemPackages.laya-feedback"
      ];
    };

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        endpoint = import ./_endpoint.nix;
        llamaSwap = "http://127.0.0.1:${toString endpoint.port}";
      in
      {
        imports = [ inputs.laya-nix.nixosModules.default ];

        config = {
          services.laya = {
            enable = true;
            cudaSupport = true;
            package = inputs.laya-nix.packages.${pkgs.stdenv.hostPlatform.system}.laya-nix-cuda;
            port = endpoint.layaPort;
            workerUrl = "${llamaSwap}/upstream/vega";
            environmentFile = config.sops.templates."laya-env".path;
            train = {
              llamaSwapUrl = llamaSwap;
              bindsTo = [ "llama-swap.service" ];
              extraAfter = [ "llama-swap.service" ];
            };
          };

          sops.secrets."opencode-api-key" = { };
          sops.templates."laya-env" = {
            content = ''
              OPENCODE_GO_API_KEY=${config.sops.placeholder."opencode-api-key"}
            '';
            restartUnits = [ "laya.service" ];
          };

          codyos.localAi.models.vega = {
            ttl = 600;
            vramMb = 1500;
            evictCost = 20;
            cmd = "${config.services.laya.command} worker --device cuda --port \${PORT} --state-dir /run/vega/policies";
            env = lib.mapAttrsToList (key: value: "${key}=${value}") (
              config.services.laya.environment
              // {
                HF_HOME = "/run/vega/hf";
                HF_HUB_OFFLINE = "1";
                TRITON_CACHE_DIR = "/var/cache/llama-swap/vega-triton";
              }
            );
            checkEndpoint = "/health";
            name = "Vega (Laya GPU worker)";
          };
          services.llama-swap.settings.peers.laya-gateway = {
            proxy = "http://127.0.0.1:${toString endpoint.layaPort}";
            models = [ "laya" ];
            timeouts.responseHeader = 300;
          };

          systemd.services.llama-swap = {
            wants = [ "laya.service" ];
            after = [ "laya.service" ];
            serviceConfig.BindReadOnlyPaths = [
              "-${config.services.laya.policiesDir}:/run/vega/policies"
              "-${config.services.laya.hubDir}:/run/vega/hf/hub"
            ];
          };
          nas.backups.sqlite = [
            {
              name = "laya-labels";
              source = "/var/lib/laya/labels.sqlite";
            }
          ];
        };
      };
  };
}
