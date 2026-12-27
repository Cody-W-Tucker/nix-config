{ den, ... }:
{
  den.aspects.nas.includes = [ den.aspects.paperless-gpt ];

  den.aspects.paperless-gpt = {
    meta.need = {
      experience = "I pick a poor scan and approve the text and title a local model suggests for it.";
      partOf = "paperless";
    };

    includes = [ den.aspects.docker ];

    nixos =
      {
        config,
        mkNginxVhost,
        ...
      }:

      let
        inherit (config.codyos.site) domain;
        dataDirs = map (dir: "/var/lib/paperless-gpt/${dir}") [
          "prompts"
          "config"
        ];
      in
      {
        codyos.homepage.cards.PaperlessGPT = {
          group = "Collect";
          order = 50;
          card = {
            href = "https://paperless-gpt.${domain}";
            icon = "paperless-gpt";
            description = "AI Document Assistant";
          };
        };

        sops.secrets."paperless-ai-env" = { };

        systemd.tmpfiles.rules = [
          "d /var/lib/paperless-gpt 0755 root root -"
        ]
        ++ map (dir: "d ${dir} 0755 10001 10001 -") dataDirs;

        virtualisation.oci-containers.containers.paperless-gpt = {
          image = "icereed/paperless-gpt:latest@sha256:d668941a829552cc0eddbc7c22506b3480dfbf61bd0d6eae881ad9fcfe2de70c";
          environment = {
            PAPERLESS_BASE_URL = "http://127.0.0.1:28981";
            LISTEN_INTERFACE = ":28983";
            LLM_PROVIDER = "openai";
            OPENAI_BASE_URL = "http://127.0.0.1:8081/v1";
            OPENAI_API_KEY = "sk-llama-swap";
            LLM_MODEL = "qwen-3.5-9b";
            OCR_PROVIDER = "llm";
            IMAGE_MAX_RENDER_DPI = "300";
            VISION_LLM_PROVIDER = "openai";
            VISION_LLM_MODEL = "glm-ocr-f16";
            VISION_LLM_MAX_TOKENS = "2048";
            TZ = config.time.timeZone;
            LOG_LEVEL = "info";
            AUTO_GENERATE_TAGS = "false";
            AUTO_GENERATE_DOCUMENT_TYPE = "false";
          };
          environmentFiles = [
            config.sops.secrets.paperless-ai-env.path
          ];
          volumes = [
            "/var/lib/paperless-gpt/prompts:/app/prompts"
            "/var/lib/paperless-gpt/config:/app/config"
          ];
          extraOptions = [ "--network=host" ];
        };

        services.nginx.virtualHosts = mkNginxVhost {
          host = "paperless-gpt.${domain}";
          port = 28983;
          proxyWebsockets = true;
          sso = true;
        };

        services.restic.backups.nas-files.paths = dataDirs;
      };
  };
}
