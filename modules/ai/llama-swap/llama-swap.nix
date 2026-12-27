{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.llama-swap ];

  den.aspects.llama-swap = {
    meta.need = {
      experience = "Local models answer my apps, my agents and my voice notes.";
      partOf = "local-ai";
    };

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        cfg = config.codyos.localAi;
        endpoint = import ./_endpoint.nix;
        user = config.codyos.site.user.name;
        group = "users";
        llamaCpp = pkgs.unstable.pkgsCuda.llama-cpp;
        args = lib.splitString " ";

        llamaServerCommand =
          name: model:
          let
            escape = lib.strings.escapeShellArg;
          in
          lib.concatStringsSep " " (
            [
              (escape (lib.getExe' llamaCpp "llama-server"))
              "--port"
              (escape "\${PORT}")
              "-m"
              (escape "${model.file}")
              "--alias"
              (escape name)
              "--no-webui"
              "--flash-attn"
              (escape (if model.flashAttention then "on" else "off"))
            ]
            ++ lib.optionals (model.gpuLayers != null) [
              "--n-gpu-layers"
              (escape (toString model.gpuLayers))
            ]
            ++ [
              "-c"
              (escape (toString model.contextSize))
              "-b"
              (escape (toString model.batchSize))
              "-ub"
              (escape (toString model.ubatchSize))
              "-t"
              (escape (toString model.threads))
            ]
            ++ lib.optionals (model.mmprojFile != null) [
              "--mmproj"
              (escape "${model.mmprojFile}")
            ]
            ++ map escape model.extraArgs
          );
      in
      {
        options.codyos.localAi = {
          vramLimitMb = lib.mkOption {
            type = lib.types.ints.positive;
            default = 12000;
            description = "Total GPU VRAM budget in MB managed by llama-swap's capacity router.";
          };

          models = lib.mkOption {
            default = { };
            description = "Local AI models served by llama-swap.";
            type = lib.types.attrsOf (
              lib.types.submodule {
                options = {
                  cmd = lib.mkOption {
                    type = lib.types.nullOr lib.types.str;
                    default = null;
                  };
                  file = lib.mkOption {
                    type = lib.types.nullOr lib.types.package;
                    default = null;
                  };
                  mmprojFile = lib.mkOption {
                    type = lib.types.nullOr lib.types.package;
                    default = null;
                  };
                  contextSize = lib.mkOption {
                    type = lib.types.ints.positive;
                    default = 65536;
                  };
                  batchSize = lib.mkOption {
                    type = lib.types.ints.positive;
                    default = 2048;
                  };
                  ubatchSize = lib.mkOption {
                    type = lib.types.ints.positive;
                    default = 1024;
                  };
                  threads = lib.mkOption {
                    type = lib.types.ints.positive;
                    default = 6;
                  };
                  gpuLayers = lib.mkOption {
                    type = lib.types.nullOr lib.types.ints.unsigned;
                    default = null;
                  };
                  flashAttention = lib.mkOption {
                    type = lib.types.bool;
                    default = true;
                  };
                  extraArgs = lib.mkOption {
                    type = lib.types.listOf lib.types.str;
                    default = [ ];
                  };
                  ttl = lib.mkOption {
                    type = lib.types.ints.unsigned;
                    default = 600;
                  };
                  vramMb = lib.mkOption {
                    type = lib.types.ints.unsigned;
                  };
                  evictCost = lib.mkOption {
                    type = lib.types.ints.unsigned;
                    default = 0;
                  };
                  env = lib.mkOption {
                    type = lib.types.nullOr (lib.types.listOf lib.types.str);
                    default = null;
                  };
                  checkEndpoint = lib.mkOption {
                    type = lib.types.nullOr lib.types.str;
                    default = null;
                  };
                  name = lib.mkOption {
                    type = lib.types.nullOr lib.types.str;
                    default = null;
                  };
                };
              }
            );
          };
        };

        config = {
          assertions = lib.concatLists (
            lib.mapAttrsToList (name: model: [
              {
                assertion = (model.cmd != null) != (model.file != null);
                message = "codyos.localAi.models.${name} must set exactly one of `cmd` or `file`.";
              }
              {
                assertion = model.vramMb <= cfg.vramLimitMb;
                message = "codyos.localAi.models.${name}.vramMb (${toString model.vramMb}) exceeds codyos.localAi.vramLimitMb (${toString cfg.vramLimitMb}).";
              }
            ]) cfg.models
          );

          codyos.localAi.models."qwen-3.5-9b" = {
            file = pkgs.fetchurl {
              url = "https://huggingface.co/Freenixi/AxionML-Qwen3.5-9B-NVFP4-GGUF/resolve/cdee5403df67340395261ca79293a33c77e0ace1/AxionML-Qwen3.5-9B-NVFP4.gguf";
              sha256 = "02fb0dfdb0497e7ac8f3d3691f6cae164ee2c712fae3cfd4f20e7a1dbf39928d";
            };
            ttl = 300;
            contextSize = 32768;
            ubatchSize = 512;
            gpuLayers = 999;
            vramMb = 9500;
            evictCost = 10;
            extraArgs = lib.splitString " " "--fit off --reasoning off --parallel 2 --kv-unified --cache-type-k q8_0 --cache-type-v q8_0 --temp 0.7 --top-p 0.8 --top-k 20 --min-p 0 --presence-penalty 1.5";
          };

          codyos.localAi.models."inkling-2-mini" = {
            file = pkgs.fetchurl {
              url = "https://huggingface.co/oracomputing/Inkling-2-Mini-Ora-GGUF/resolve/bb3f8842fbaa865e000796de404d737b604b2728/Inkling-2-Mini-Ora-2.4bpw.gguf";
              sha256 = "f81ccaa973398ca861ddbd84b7cfe951730454f3dcdd7febd15b854f7cd35a51";
            };
            contextSize = 32768;
            ttl = 300;
            batchSize = 512;
            ubatchSize = 32;
            gpuLayers = 999;
            vramMb = 8000;
            evictCost = 10;
            extraArgs =
              args "--fit off --parallel 1 --cache-type-k q4_0 --cache-type-v q4_0 --no-op-offload --load-mode none --cpu-moe --moe-cache-mib 5600 --jinja --chat-template-kwargs"
              ++ [ "{\"reasoning_effort\":\"none\"}" ]
              ++ args "--temp 1.0";
          };

          codyos.homepage.cards.LlamaSwap = {
            group = "Business";
            order = 30;
            card = {
              href = "http://${endpoint.host}:${toString endpoint.port}";
              icon = "ollama";
              description = "LLM Model Router";
            };
          };

          services.llama-swap = {
            enable = true;
            package = pkgs.unstable.llama-swap;
            inherit (endpoint) port;
            listenAddress = "0.0.0.0";
            settings = {
              healthCheckTimeout = 60;
              logToStdout = "both";
              models = lib.mapAttrs (
                name: model:
                {
                  cmd = if model.cmd != null then model.cmd else llamaServerCommand name model;
                  inherit (model) ttl;
                  capacities.vram = model.vramMb;
                  evict_cost = model.evictCost;
                }
                // lib.optionalAttrs (model.env != null) { inherit (model) env; }
                // lib.optionalAttrs (model.checkEndpoint != null) { inherit (model) checkEndpoint; }
                // lib.optionalAttrs (model.name != null) { inherit (model) name; }
              ) cfg.models;
              routing.router = {
                use = "capacity";
                settings.capacity.pools.vram = cfg.vramLimitMb;
              };
            };
          };

          environment.systemPackages = [ llamaCpp ];

          systemd.services.llama-swap = {
            environment = {
              HF_HOME = "/var/cache/llama-swap/huggingface";
              XDG_CACHE_HOME = "/var/cache/llama-swap";
              LD_LIBRARY_PATH = lib.concatStringsSep ":" [
                "/run/opengl-driver/lib"
                "/run/current-system/sw/lib"
              ];
            };
            serviceConfig = {
              CacheDirectory = "llama-swap";
              ProcSubset = lib.mkForce "all";
              ProtectProc = lib.mkForce "default";
              DynamicUser = lib.mkForce false;
              User = user;
              Group = group;
            };
          };

          systemd.tmpfiles.rules = [
            "d /var/cache/llama-swap 0755 ${user} ${group} - -"
            "d /var/cache/llama-swap/huggingface 0755 ${user} ${group} - -"
          ];

          networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ endpoint.port ];
        };
      };
  };
}
