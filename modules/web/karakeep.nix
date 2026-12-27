{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.karakeep ];

  den.aspects.karakeep = {
    meta.need = {
      experience = "I save links in Karakeep, find them again and take ideas for CodyOS from them.";
      partOf = "context";
    };

    nixos =
      {
        config,
        lib,
        mkNginxVhost,
        pkgs,
        ...
      }:
      let
        inherit (config.codyos.site) domain;
      in
      {
        codyos.localAi.models."qwen-3.5-4b" = {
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

        codyos.homepage.cards.Karakeep = {
          group = "Tools";
          order = 60;
          card = {
            href = "https://karakeep.${domain}";
            icon = "karakeep";
            description = "Bookmark Manager";
          };
        };

        services = {
          karakeep = {
            enable = true;
            extraEnvironment = {
              PORT = "3005";
              DB_WAL_MODE = "true";
              DISABLE_SIGNUPS = "true";
              DISABLE_NEW_RELEASE_CHECK = "true";
              OPENAI_BASE_URL = "http://127.0.0.1:8081/v1";
              OPENAI_API_KEY = "sk-llama-swap";

              INFERENCE_TEXT_MODEL = "qwen-3.5-4b";
              OCR_USE_LLM = "true";
              INFERENCE_IMAGE_MODEL = "qwen-3.5-4b";
              INFERENCE_CONTEXT_LENGTH = "24576";
              INFERENCE_ENABLE_AUTO_SUMMARIZATION = "true";

              EMBEDDING_ENABLE_AUTO_INDEXING = "true";
              EMBEDDING_TEXT_MODEL = "qwen3-embedding-0.6b";
              EMBEDDING_DIMENSIONS = "1024";
              EMBEDDING_CONTEXT_LENGTH = "4096";
              MAX_ASSET_SIZE_MB = "100";
            };
          };

          nginx.virtualHosts = mkNginxVhost {
            host = "karakeep.${domain}";
            port = 3005;
            proxyWebsockets = true;
          };

          restic.backups.nas-files.paths = [
            "/var/lib/karakeep/assets"
            "/var/lib/karakeep/settings.env"
          ];
        };

        nas.backups.sqlite = [
          {
            name = "karakeep";
            source = "/var/lib/karakeep/db.db";
            filename = "db.db";
          }
        ];
      };
  };
}
