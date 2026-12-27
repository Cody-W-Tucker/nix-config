{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.context ];

  den.aspects.context = {
    meta.need = "My tools collect, curate and retrieve the context I need.";

    includes = with den.aspects; [
      hindsight
      hister
      karakeep
      miniflux
    ];

    nixos =
      { lib, pkgs, ... }:
      let
        args = lib.splitString " ";
      in
      {
        codyos.localAi.models = {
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
        };
      };
  };
}
