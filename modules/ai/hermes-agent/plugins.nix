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
          requiresHermes,
          patch ? "",
        }:
        pkgs.runCommand name { } ''
          cp -R ${src} "$out"
          chmod -R u+w "$out"
          substituteInPlace "$out/plugin.yaml" \
            --replace-fail 'requires_hermes: ">=${requiresHermes}"' 'requires_hermes: ">=0.0.0"'
          ${patch}
        '';
      homeassistant = buildPlugin {
        name = "homeassistant";
        src =
          officialPlugin "homeassistant" "de573b2d884606d8e00895e3ce347a6e52e38959"
            "sha256-6/5LYUVT/cwGKF3+zvrTkb9nbpMHgdUQ5vyREgm5w2w=";
        requiresHermes = "0.21.5";
      };
      langfuse = buildPlugin {
        name = "langfuse";
        src =
          officialPlugin "langfuse" "a4e311e433f1470b1fec15434deea6a05e8644eb"
            "sha256-q9gpwik7FUp2z6H69z5eoq7qNZYvdi6KvU7fOG796C4=";
        requiresHermes = "0.21.7";
        patch = ''
          ${pkgs.python3}/bin/python ${inputs.cognitive-assistant}/langfuse/patch-hermes.py "$out"
        '';
      };
      advancedDelegation = buildPlugin {
        name = "advanced-delegation";
        src =
          officialPlugin "advanced-delegation" "bedc9e74ef792864cd7198a8e43cedd5b585ace7"
            "sha256-Dp9707nwpbsOe0N1hDuzvl7oHyP97G8puiNRQZz3bWs=";
        requiresHermes = "0.22.5";
      };
      agenda = buildPlugin {
        name = "agenda";
        src = inputs.hermes-agenda;
        requiresHermes = "0.23.0";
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
        inherit (sdk) pname version;
        format = "pyproject";
        src = sdk.src pkgs.fetchPypi;
        build-system = [ pyPkgs.uv-build ];
        postPatch = ''
          substituteInPlace pyproject.toml \
            --replace-fail 'uv_build>=0.11.2,<0.12.0' 'uv_build>=0.11.2'
        '';
        dependencies = [ pyPkgs.backoff ];
        dontCheckRuntimeDeps = true;
        doCheck = false;
        pythonImportsCheck = [ ];
      };
    in
    {
      playbook.workarounds = {
        hermes-plugin-version-gate = {
          reason = "Hermes's Nix package stamps its version as 0.0.0, so its requires_hermes check rejects every plugin that names a minimum; buildPlugin rewrites requires_hermes to >=0.0.0. Its --replace-fail breaks the build once a plugin changes its minimum.";
          upstream = "https://github.com/NousResearch/hermes-agent/pull/147100";
          reviewBy = "2027-03-25";
          breaks = "Hermes refuses to load its Home Assistant, Langfuse, agenda and advanced-delegation plugins with \"requires hermes >=X, running 0.0.0\".";
          undo = "In modules/ai/hermes-agent/plugins.nix, delete the substituteInPlace on plugin.yaml from buildPlugin, its requiresHermes argument and every requiresHermes value.";
          obsolete = lib.versionAtLeast cfg.package.version "0.23.0";
        };
        hermes-langfuse-uv-build = {
          reason = "Langfuse ${sdk.version} caps uv_build below 0.12 while Hermes's Python set has 0.12.x, so langfuse415 relaxes the bound. Its --replace-fail breaks the build once a newer Langfuse drops the cap.";
          upstream = "https://github.com/NousResearch/hermes-agent/issues/48576";
          reviewBy = "2027-01-15";
          breaks = "The Hermes Langfuse plugin package fails to build because its uv_build requirement is capped below the 0.12 that Hermes's Python set ships.";
          undo = "In modules/ai/hermes-agent/plugins.nix, delete the `postPatch` that runs substituteInPlace on pyproject.toml from langfuse415; delete langfuse415 entirely and put pyPkgs.langfuse in `codyos.hermes-agent.extraPythonPackages` only once both hermes-langfuse-uv-build and hermes-langfuse-venv-deps read obsolete.";
          obsolete = lib.versionOlder sdk.version pyPkgs.langfuse.version;
        };
        hermes-langfuse-venv-deps = {
          reason = "`codyos.hermes-agent.extraPythonPackages` join Hermes's sealed venv, and nixpkgs' pydantic brings its own annotated-types build, which collides with the lock's even at the same version (0.8.0 on 2026-12-25). langfuse415 lists only backoff, the one dependency Hermes's lock lacks, and skips the runtime-deps check; the rest come from the venv. No evaluation-time signal shows when the collision stops, so obsolete stays false; at review, retry building langfuse415 with pyPkgs.langfuse's dependencies.";
          upstream = "https://github.com/NousResearch/hermes-agent/commit/8b11f47bc7";
          reviewBy = "2027-01-15";
          breaks = "The Hermes Python environment fails to build because the annotated-types from nixpkgs' pydantic collides with the one in Hermes's lock.";
          undo = "In modules/ai/hermes-agent/plugins.nix, delete langfuse415's `dependencies = [ pyPkgs.backoff ]` override together with `dontCheckRuntimeDeps`, and let `codyos.hermes-agent.extraPythonPackages` use the nixpkgs langfuse with its regular dependencies; delete langfuse415 entirely only once both hermes-langfuse-uv-build and hermes-langfuse-venv-deps read obsolete.";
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
