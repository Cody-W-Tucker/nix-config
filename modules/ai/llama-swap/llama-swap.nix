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
        speechHistoryUrl = "http://127.0.0.1:${toString endpoint.speechHistoryPort}";

        fluidSpeechProClean =
          let
            rev = "fa588e9f87f1b9ad0ca2e2d8f7eaf84dc3803581";
            fetch =
              name: sha256:
              pkgs.fetchurl {
                url = "https://huggingface.co/FluidVoice-Labs/fluid-speech-pro-onnx/resolve/${rev}/${name}";
                inherit sha256;
              };
          in
          pkgs.linkFarm "fluid-speech-pro-clean-int8" (
            lib.mapAttrs fetch {
              "encoder-model.clean.int8.onnx" =
                "cc9ffaba4d01f3ba4ca276aa7d8b38719266522b426ee093d7f60513823f5b2b";
              "encoder-model.int8.onnx.data" = "d2f8bfbb1fa399f207cde85aa3fabee0d67f6730cb31cbf31832c10de69f9c3c";
              "decoder.clean.int8.onnx" = "38b69847defd184b0b4924d161b70cf9b454a2ba2cdf776226f74acc519a7d84";
              "decoder.int8.onnx.data" = "632c3cbf59d3e52d2f7f4dda3bf8e28c045f7a3bb3dbef0f44529ba63926efaa";
              "joiner.clean.int8.onnx" = "397e03c1de42926dc09a82ad0db3c65de92fb3600141bf5f0ab430a4161962f6";
              "joiner.int8.onnx.data" = "7473427ab99417fae8cf7025ba11507cb5dcc223194bae2f79064dde0936d0af";
              "vocab.txt" = "d58544679ea4bc6ac563d1f545eb7d474bd6cfa467f0a6e2c1dc1c7d37e3c35d";
              LICENSE = "9ba9550ad48438d0836ddab3da480b3b69ffa0aac7b7878b5a0039e7ab429411";
              NOTICE = "fb46bca8b337792a755ec6c77e0e33ebd27d181f46540e4b88382d179942625c";
            }
          );

        sherpaPython = pkgs.pkgsCuda.python313.withPackages (
          ps: with ps; [
            fastapi
            numpy
            python-multipart
            sherpa-onnx
            uvicorn
          ]
        );
        kokoroPython = pkgs.pkgsCuda.python313.withPackages (
          ps: with ps; [
            spacy-models.en_core_web_sm
            fastapi
            kokoro
            numpy
            torch
            uvicorn
          ]
        );
        kokoroAssets = pkgs.kokoro-assets;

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

          codyos = {
            localAi.models = {
              "qwen-3.5-9b" = {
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
              "fluid-speech-pro-clean" = {
                ttl = 0;
                vramMb = 1000;
                evictCost = 20;
                cmd = ''
                  ${sherpaPython}/bin/python3 ${./sherpa-onnx-openai-server.py} \
                    --host 127.0.0.1 \
                    --port ''${PORT} \
                    --model-dir ${fluidSpeechProClean} \
                    --model-id fluid-speech-pro-clean \
                    --provider cuda \
                    --num-threads 4 \
                    --max-chunk-seconds 30 \
                    --ffmpeg ${lib.getExe pkgs.ffmpeg-headless} \
                    --history-url ${speechHistoryUrl}
                '';
              };
              "kokoro-82m" = {
                ttl = 30;
                vramMb = 600;
                evictCost = 10;
                cmd = ''
                  ${kokoroPython}/bin/python3 ${./kokoro-openai-server.py} \
                    --host 127.0.0.1 \
                    --port ''${PORT} \
                    --model-id kokoro-82m \
                    --lang-code a \
                    --default-voice af_heart \
                    --voices-dir ${kokoroAssets} \
                    --model-path ${kokoroAssets}/kokoro-v1_0.pth \
                    --config-path ${kokoroAssets}/config.json
                '';
              };

              "qwen-3.5-4b" = {
                file = pkgs.fetchurl {
                  url = "https://huggingface.co/prithivMLmods/Qwen3.5-4B-NVFP4-GGUF/resolve/061283e5bc6d2f8644c0bdcdeafc8a17ee7a972c/Qwen3.5-4B-NVFP4.gguf";
                  sha256 = "09f3cf81f6940fc900cbbe3bb122eda9509a3f8101dd3177cb06f8c6d9ca991b";
                };
                mmprojFile = pkgs.fetchurl {
                  url = "https://huggingface.co/prithivMLmods/Qwen3.5-4B-NVFP4-GGUF/resolve/061283e5bc6d2f8644c0bdcdeafc8a17ee7a972c/Qwen3.5-4B.mmproj.gguf";
                  sha256 = "d207dec2942396890eceb7d3ef8d29a6fd3a361a414fc7d1ca63eeb9ceae963d";
                };
                ttl = 300;
                contextSize = 32768;
                gpuLayers = 999;
                vramMb = 5000;
                evictCost = 10;
                extraArgs = lib.splitString " " "--fit off --parallel 4 --kv-unified --reasoning off --cache-type-k q8_0 --cache-type-v q8_0 --spec-type draft-mtp --spec-draft-n-max 2 --spec-draft-n-ubatch 128 --temp 0.7 --top-p 0.8 --top-k 20 --min-p 0 --presence-penalty 1.5";
              };

              "qwen3-embedding-0.6b" = {
                file = pkgs.fetchurl {
                  url = "https://huggingface.co/Qwen/Qwen3-Embedding-0.6B-GGUF/resolve/370f27d7550e0def9b39c1f16d3fbaa13aa67728/Qwen3-Embedding-0.6B-Q8_0.gguf";
                  sha256 = "06507c7b42688469c4e7298b0a1e16deff06caf291cf0a5b278c308249c3e439";
                };
                contextSize = 4096;
                batchSize = 512;
                ubatchSize = 512;
                flashAttention = true;
                ttl = 0;
                gpuLayers = 999;
                vramMb = 1000;
                evictCost = 100;
                extraArgs = args "--fit off --embeddings --pooling last --parallel 2 --kv-unified --cache-type-k q8_0 --cache-type-v q8_0";
              };

              "inkling-2-mini" = {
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
            };

            escalate.handledUnits = [ "llama-swap[.]service" ];

            outcomes.local-ai = {
              need = "llama-swap";
              eval = "llama-swap.service stays active on ${config.networking.hostName} and serves local models within the 12 GB VRAM capacity budget.";
              target = {
                toward = "Faster local model serving and cold-start swaps with zero VRAM eviction thrash.";
              };
              alert = {
                when = ''node_systemd_unit_state{host="${config.networking.hostName}",name="llama-swap.service",state="failed"} == 1'';
                for = "5m";
                message = "Local AI model serving failed on {{ $labels.host }}. llama-swap.service has been in a failed state for over 5 minutes.";
                task = "Inspect journalctl -u llama-swap and check GPU VRAM usage and capacity router fit.";
              };
            };

            homepage.cards.LlamaSwap = {
              group = "Business";
              order = 30;
              card = {
                href = "http://${endpoint.host}:${toString endpoint.port}";
                icon = "ollama";
                description = "LLM Model Router";
              };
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
