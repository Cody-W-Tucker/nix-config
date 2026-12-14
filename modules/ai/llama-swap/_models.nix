{ pkgs }:
let
  args = pkgs.lib.splitString " ";
  hf =
    repo: rev: name: sha256:
    pkgs.fetchurl {
      url = "https://huggingface.co/${repo}/resolve/${rev}/${name}";
      inherit sha256;
    };

  qwenNonThinkingSampling = args "--temp 0.7 --top-p 0.8 --top-k 20 --min-p 0 --presence-penalty 1.5";
in
{
  "qwen-3.5-4b" = {
    file =
      hf "prithivMLmods/Qwen3.5-4B-NVFP4-GGUF" "061283e5bc6d2f8644c0bdcdeafc8a17ee7a972c"
        "Qwen3.5-4B-NVFP4.gguf"
        "09f3cf81f6940fc900cbbe3bb122eda9509a3f8101dd3177cb06f8c6d9ca991b";
    mmprojFile =
      hf "prithivMLmods/Qwen3.5-4B-NVFP4-GGUF" "061283e5bc6d2f8644c0bdcdeafc8a17ee7a972c"
        "Qwen3.5-4B.mmproj.gguf"
        "d207dec2942396890eceb7d3ef8d29a6fd3a361a414fc7d1ca63eeb9ceae963d";
    ttl = 300;
    contextSize = 32768;
    gpuLayers = 999;
    extraArgs =
      args "--fit off --parallel 4 --kv-unified --reasoning off --cache-type-k q8_0 --cache-type-v q8_0 --spec-type draft-mtp --spec-draft-n-max 2 --spec-draft-n-ubatch 128"
      ++ qwenNonThinkingSampling;
  };
  "qwen-3.5-9b" = {
    file =
      hf "Freenixi/AxionML-Qwen3.5-9B-NVFP4-GGUF" "cdee5403df67340395261ca79293a33c77e0ace1"
        "AxionML-Qwen3.5-9B-NVFP4.gguf"
        "02fb0dfdb0497e7ac8f3d3691f6cae164ee2c712fae3cfd4f20e7a1dbf39928d";
    ttl = 300;
    contextSize = 32768;
    gpuLayers = 999;
    extraArgs =
      args "--fit off --reasoning off --parallel 4 --kv-unified --cache-type-k q8_0 --cache-type-v q8_0"
      ++ qwenNonThinkingSampling;
  };
  "inkling-2-mini" = {
    file =
      hf "oracomputing/Inkling-2-Mini-Ora-GGUF" "bb3f8842fbaa865e000796de404d737b604b2728"
        "Inkling-2-Mini-Ora-2.4bpw.gguf"
        "f81ccaa973398ca861ddbd84b7cfe951730454f3dcdd7febd15b854f7cd35a51";
    contextSize = 32768;
    ttl = 300;
    batchSize = 512;
    ubatchSize = 32;
    gpuLayers = 999;
    extraArgs =
      args "--fit off --parallel 1 --cache-type-k q4_0 --cache-type-v q4_0 --no-op-offload --load-mode none --cpu-moe --moe-cache-mib 5600 --jinja --chat-template-kwargs"
      ++ [ "{\"reasoning_effort\":\"none\"}" ]
      ++ args "--temp 1.0";
  };
  "qwen3-embedding-0.6b" = {
    file =
      hf "Qwen/Qwen3-Embedding-0.6B-GGUF" "370f27d7550e0def9b39c1f16d3fbaa13aa67728"
        "Qwen3-Embedding-0.6B-Q8_0.gguf"
        "06507c7b42688469c4e7298b0a1e16deff06caf291cf0a5b278c308249c3e439";
    contextSize = 8192;
    batchSize = 512;
    ubatchSize = 512;
    flashAttention = true;
    ttl = 300;
    gpuLayers = 999;
    extraArgs = args "--fit off --embeddings --pooling last --parallel 8 --kv-unified --cache-type-k q8_0 --cache-type-v q8_0";
  };
  "glm-ocr-f16" = {
    file =
      hf "ggml-org/GLM-OCR-GGUF" "65a42de1148dbed2297e922b5dbc7d9b70c36578" "GLM-OCR-f16.gguf"
        "b06675e983db9593db78603b06f097e48c0cf078b37731c0a09612f4a249cf6f";
    mmprojFile =
      hf "ggml-org/GLM-OCR-GGUF" "65a42de1148dbed2297e922b5dbc7d9b70c36578" "mmproj-GLM-OCR-Q8_0.gguf"
        "9c4b58e33e316ed142eb5dcb41abec3844d3e6e5dc361ffb782c3fa9d175141f";
    contextSize = 12000;
    batchSize = 1024;
    ubatchSize = 512;
    ttl = 5;
    gpuLayers = 999;
    extraArgs = args "--samplers top_k --top-k 1 --temp 0 --repeat-penalty 1.1 --repeat-last-n 256 --cache-type-k q8_0 --fit off";
  };
  "s1-mini" = {
    file =
      hf "superwhisper/s1-mini-GGUF" "34add00a48a2e5d24e5a4ee5405a99620a3a240c" "s1-mini-q4_k_m.gguf"
        "3b41ebe2502cbd03e811d5d16b022f5ab551eda58d62597d152f89535003c634";
    contextSize = 8192;
    batchSize = 512;
    ubatchSize = 512;
    ttl = 0;
    gpuLayers = 999;
    extraArgs =
      args "--fit off --jinja --chat-template-kwargs"
      ++ [ "{\"enable_thinking\":false}" ]
      ++ args "--temp 0";
  };
}
