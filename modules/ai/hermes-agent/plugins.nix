{ inputs, ... }:
{
  den.aspects.hermes-agent.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.services.hermes-agent;
      python = cfg.package.python;
      pyPkgs = python.pkgs;
      sdk = import ../langfuse/_sdk.nix;
      llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      publishedLangfuseManifest = "${config.codyos.site.user.home}/.cache/cognitive-assistant/langfuse-versions.json";
      langfuseManifest = "/run/hermes-langfuse-versions/langfuse-versions.json";
      officialPlugin =
        name: rev: hash:
        "${
          pkgs.fetchFromGitHub {
            owner = "NousResearch";
            repo = "hermes-official-plugins";
            inherit rev hash;
          }
        }/${name}";
      buildPlugin =
        {
          name,
          src,
          patch ? "",
        }:
        pkgs.runCommand name { } ''
          cp -R ${src} "$out"
          chmod -R u+w "$out"
          ${patch}
        '';
      homeassistant = buildPlugin {
        name = "homeassistant";
        src =
          officialPlugin "homeassistant" "de573b2d884606d8e00895e3ce347a6e52e38959"
            "sha256-6/5LYUVT/cwGKF3+zvrTkb9nbpMHgdUQ5vyREgm5w2w=";
      };
      langfuse = buildPlugin {
        name = "langfuse";
        src =
          officialPlugin "langfuse" "a4e311e433f1470b1fec15434deea6a05e8644eb"
            "sha256-q9gpwik7FUp2z6H69z5eoq7qNZYvdi6KvU7fOG796C4=";
        patch = ''
          ${pkgs.python3}/bin/python ${inputs.cognitive-assistant}/langfuse/patch-hermes.py "$out"
        '';
      };
      advancedDelegation = buildPlugin {
        name = "advanced-delegation";
        src =
          officialPlugin "advanced-delegation" "bedc9e74ef792864cd7198a8e43cedd5b585ace7"
            "sha256-Dp9707nwpbsOe0N1hDuzvl7oHyP97G8puiNRQZz3bWs=";
      };
      agenda = buildPlugin {
        name = "agenda";
        src = inputs.hermes-agenda;
      };
      hindsight = pkgs.runCommand "hermes-plugin-hindsight" { } ''
        cp -R ${llmAgents.hindsight.src}/hindsight-integrations/hermes "$out"
      '';
      hindsightClient = llmAgents.hindsight-client.override { python3 = python; };
      hindsightPython = pyPkgs.toPythonModule (
        pkgs.runCommand "hermes-hindsight-python"
          {
            pname = "hermes-hindsight-python";
            inherit (hindsightClient) version;
          }
          ''
            mkdir -p "$out/${python.sitePackages}"
            cp -R "${hindsightClient}/${python.sitePackages}/." "$out/${python.sitePackages}/"
          ''
      );
      langfuse415 = pyPkgs.buildPythonPackage {
        inherit (sdk) pname version format;
        src = sdk.src pkgs.fetchPypi;
        dependencies = [ pyPkgs.backoff ];
        dontCheckRuntimeDeps = true;
        pythonImportsCheck = [ ];
      };
    in
    {
      playbook.workarounds = {
        hermes-langfuse-venv-deps = {
          reason = "`codyos.hermes-agent.extraPythonPackages` join Hermes's sealed venv, and nixpkgs' pydantic brings its own annotated-types build, which collides with the lock's even at the same version (0.8.0 on 2026-12-25). langfuse415 lists only backoff, the one dependency Hermes's lock lacks, and skips the runtime-deps check; the rest come from the venv. No evaluation-time signal shows when the collision stops, so obsolete stays false; at review, retry building langfuse415 with pyPkgs.langfuse's dependencies.";
          upstream = "https://github.com/NousResearch/hermes-agent/commit/8b11f47bc7";
          reviewBy = "2027-01-15";
          breaks = "The Hermes Python environment fails to build because the annotated-types from nixpkgs' pydantic collides with the one in Hermes's lock.";
          undo = "In modules/ai/hermes-agent/plugins.nix, delete langfuse415's `dependencies = [ pyPkgs.backoff ]` override together with `dontCheckRuntimeDeps`, and let `codyos.hermes-agent.extraPythonPackages` use the nixpkgs langfuse with its regular dependencies.";
          obsolete = false;
        };
      };

      codyos.hermes-agent.services = {
        home-assistant = {
          use = "Cody's home: lights, climate, sensors and automations.";
          via = "the `ha_*` tools";
        };
        hindsight = {
          use = "Your long-term memory of Cody.";
          via = "your memory tools";
        };
        langfuse = {
          use = "Traces of your own runs.";
          via = "the Langfuse plugin, which records them on its own";
        };
      };

      systemd = {
        services.hermes-agent.preStart = ''
          ln -sfn ${hindsight} ${cfg.stateDir}/.hermes/plugins/hindsight
        '';
        services.hermes-langfuse-versions = {
          description = "Share published Langfuse versions with Hermes";
          before = [ "hermes-agent.service" ];
          wantedBy = [ "multi-user.target" ];
          path = [ pkgs.coreutils ];
          serviceConfig = {
            Type = "oneshot";
            User = config.codyos.site.user.name;
            Group = cfg.group;
            RuntimeDirectory = "hermes-langfuse-versions";
            RuntimeDirectoryMode = "0750";
            RuntimeDirectoryPreserve = "yes";
          };
          script = ''
            if [ -r "${publishedLangfuseManifest}" ]; then
              install -m 0440 "${publishedLangfuseManifest}" "${langfuseManifest}.new"
              mv -f "${langfuseManifest}.new" "${langfuseManifest}"
            else
              rm -f "${langfuseManifest}"
            fi
          '';
        };
        paths.hermes-langfuse-versions = {
          description = "Watch the published Langfuse version manifest";
          wantedBy = [ "multi-user.target" ];
          pathConfig.PathChanged = publishedLangfuseManifest;
        };
      };

      codyos.hermes-agent.extraPythonPackages = [
        hindsightPython
        langfuse415
      ];

      services.hermes-agent = {
        extraPlugins = [
          homeassistant
          langfuse
          agenda
          advancedDelegation
        ];
        environment = {
          HASS_URL = "http://127.0.0.1:8123";
          HERMES_LANGFUSE_BASE_URL = "https://langfuse.${config.codyos.site.domain}";
          HERMES_LANGFUSE_VERSIONS_FILE = langfuseManifest;
        };
        hermesHomeFiles."hindsight/config.json" = builtins.toJSON {
          mode = "local_external";
          api_url = "http://127.0.0.1:8888";
          bank_id = "cody";
          auto_retain = true;
          retain_every_n_turns = 5;
          auto_recall = true;
          memory_mode = "hybrid";
          recall_min_scores.reranker = 0.05;
        };
        settings = {
          browser.executable_path = lib.getExe pkgs.chromium;
          plugins = {
            enabled = [
              "langfuse"
              "homeassistant"
              "advanced-delegation"
              "agenda"
            ];
            entries.agenda.settings.reminders = "off";
          };
          delegation = {
            backend = "model_map";
            backends.model_map.options = [
              {
                name = "fast";
                description = "Preferred for initial context gathering, focused read-only exploration, and lookups.";
                provider = "opencode-go";
                model = "deepseek-v4.1-flash";
              }
              {
                name = "medium";
                description = "Routine implementation, refactoring, and targeted verification.";
                provider = "opencode-go";
                model = "hy4";
              }
              {
                name = "heavy";
                description = "Complex debugging, architecture, security review, and consequential tradeoffs.";
                provider = "openai-codex";
                model = "gpt-6.1-sol";
                reasoning_effort = "high";
              }
            ];
          };
        };
      };
    };
}
