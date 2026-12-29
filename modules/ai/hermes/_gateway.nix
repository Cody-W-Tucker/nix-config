{
  config,
  inputs,
  lib,
  mkNginxVhost,
  pkgs,
}:
{
  user,
  stateDir,
  subdomain,
  webappPort,
  apiPort,
  hindsight,
  extraPlugins,
}:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  hermesHome = "${stateDir}/.hermes";
  webHost = "${subdomain}.${config.codyos.site.domain}";

  localModels = {
    base_url = "http://127.0.0.1:8081/v1";
    api_key = "local-only";
  };
  smallLocalModel = localModels // {
    provider = "custom";
    model = "qwen-3.5-4b";
  };

  hindsightPlugin = pkgs.runCommand "hermes-plugin-hindsight" { } ''
    cp -R ${llmAgents.hindsight.src}/hindsight-integrations/hermes "$out"
  '';

  databases = [
    "state.db"
    "kanban.db"
    "projects.db"
  ];
  rebuildable = [
    ".disk_reserve"
    "cache"
    "checkpoints"
    "logs"
    "models_dev_cache.json"
    "runtime"
    "tools"
  ];
  liveDatabases = [
    "**/*.db"
    "**/*.db-wal"
    "**/*.db-shm"
  ];
in
{
  inherit hermesHome;

  hermes = {
    settings = {
      stt = {
        provider = "openai";
        openai = localModels // {
          model = "fluid-speech-pro-clean";
        };
      };
      tts = {
        provider = "openai";
        openai = localModels // {
          model = "kokoro-82m";
        };
      };
      auxiliary = {
        title_generation = smallLocalModel;
        profile_describer = smallLocalModel;
      };
      security.allow_private_urls = true;
      memory.provider = "hindsight";
      web.extract_backend = "firecrawl";
      browser.executable_path = lib.getExe pkgs.chromium;
      telemetry.shared_metrics = {
        enabled = false;
        send = false;
      };
      plugins.enabled = map lib.getName extraPlugins;
      webapp = {
        enabled = true;
        port = webappPort;
        public_url = "https://${webHost}";
      };
    };
    environment = {
      API_SERVER_PORT = toString apiPort;
      AGENT_BROWSER_EXECUTABLE_PATH = lib.getExe pkgs.chromium;
    };
    hermesHomeFiles."hindsight/config.json" = builtins.toJSON (
      {
        mode = "local_external";
        api_url = "http://127.0.0.1:8888";
        retain_every_n_turns = 5;
      }
      // hindsight
    );
    extraPackages = [
      pkgs.curl
      pkgs.jq
      pkgs.chromium
      llmAgents.agent-browser
    ];
  };

  linkHindsightPlugin = "ln -sfn ${hindsightPlugin} ${hermesHome}/plugins/hindsight";
  secondsToFinishRunningJobs = 210;

  webAddressAndBackups = {
    services = {
      nginx.virtualHosts = mkNginxVhost {
        host = webHost;
        port = webappPort;
        proxyWebsockets = true;
      };
      restic.backups.nas-files = {
        paths = [
          hermesHome
          "${stateDir}/workspace"
        ];
        exclude = map (path: "${hermesHome}/${path}") (rebuildable ++ liveDatabases);
      };
    };
    nas.backups.sqlite = map (filename: {
      name = user;
      source = "${hermesHome}/${filename}";
      inherit filename;
    }) databases;
  };
}
