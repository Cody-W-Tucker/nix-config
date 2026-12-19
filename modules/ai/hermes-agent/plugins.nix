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
      llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
      publishedLangfuseManifest = "${config.codyos.site.user.home}/.cache/cognitive-assistant/langfuse-versions.json";
      langfuseManifest = "/run/hermes-langfuse-versions/langfuse-versions.json";
      buildPlugin =
        {
          name,
          rev,
          hash,
          requiresHermes,
          owner ? "NousResearch",
          repo ? "hermes-official-plugins",
          subdir ? name,
          patch ? "",
        }:
        pkgs.runCommand name { } ''
          cp -R ${
            pkgs.fetchFromGitHub {
              inherit
                owner
                repo
                rev
                hash
                ;
            }
          }/${subdir} "$out"
          chmod -R u+w "$out"
          substituteInPlace "$out/plugin.yaml" \
            --replace-fail 'requires_hermes: ">=${requiresHermes}"' 'requires_hermes: ">=0.0.0"'
          ${patch}
        '';
      homeassistant = buildPlugin {
        name = "homeassistant";
        rev = "de573b2d884606d8e00895e3ce347a6e52e38959";
        hash = "sha256-6/5LYUVT/cwGKF3+zvrTkb9nbpMHgdUQ5vyREgm5w2w=";
        requiresHermes = "0.21.5";
      };
      langfuse = buildPlugin {
        name = "langfuse";
        rev = "a4e311e433f1470b1fec15434deea6a05e8644eb";
        hash = "sha256-q9gpwik7FUp2z6H69z5eoq7qNZYvdi6KvU7fOG796C4=";
        requiresHermes = "0.21.7";
        patch = ''
          ${pkgs.python3}/bin/python ${inputs.cognitive-assistant}/langfuse/patch-hermes.py "$out"
        '';
      };
      advancedDelegation = buildPlugin {
        name = "advanced-delegation";
        rev = "bedc9e74ef792864cd7198a8e43cedd5b585ace7";
        hash = "sha256-Dp9707nwpbsOe0N1hDuzvl7oHyP97G8puiNRQZz3bWs=";
        requiresHermes = "0.22.5";
      };
      googleMeet = buildPlugin {
        name = "google-meet";
        rev = "6620f7ca295d86cc622e9dc4d5817fd5a695297f";
        hash = "sha256-YxZ5+TSOeLy4JCdPPpwNwBQBLB2+WevKd8fXcjsXc7E=";
        requiresHermes = "0.23.3";
        patch = ''
          substituteInPlace "$out/pyproject.toml" \
            --replace-fail 'playwright==1.64.0' 'playwright==${playwright.version}'
        '';
      };
      agenda = buildPlugin {
        name = "agenda";
        owner = "zzzubair";
        repo = "hermes-agenda";
        subdir = ".";
        rev = "28d6eceea3622a24a4b910dcd02a183ff504a140";
        hash = "sha256-JhwXcWQx3+qNeAc/0+I+t+D/tz6JVwOLqh0wI2uMWY4=";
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
      langfuse415 = pyPkgs.buildPythonPackage rec {
        pname = "langfuse";
        version = "4.15.2";
        format = "pyproject";
        src = pkgs.fetchPypi {
          inherit pname version;
          hash = "sha256-f4GPOMwi2rqI/c7GLSrdzuThjRr0Upl4ttB1AehraUY=";
        };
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
      notTypingExtensions = builtins.filter (dep: (dep.pname or "") != "typing-extensions");
      withoutTypingExtensions = old: {
        propagatedBuildInputs = notTypingExtensions (old.propagatedBuildInputs or [ ]);
        nativeCheckInputs = (old.nativeCheckInputs or [ ]) ++ [ pyPkgs.typing-extensions ];
        passthru = old.passthru // {
          requiredPythonModules = notTypingExtensions (old.passthru.requiredPythonModules or [ ]);
        };
      };
      playwright = pyPkgs.playwright.overrideAttrs withoutTypingExtensions;
    in
    {
      playbook.workarounds = {
        hermes-google-meet-playwright = {
          reason = "The pinned google-meet plugin requires Playwright 1.64.0 while Hermes's Python environment provides ${playwright.version}, so its buildPlugin patch follows the environment's Playwright version. obsolete stays false because no reliable eval-time signal exists: the upstream requirement lives in the fetched plugin source, which cannot be read during evaluation. The patch's --replace-fail breaks the build once a newer pinned plugin drops or changes the playwright==1.64.0 text and accepts Hermes's Playwright.";
          upstream = "https://github.com/NousResearch/hermes-official-plugins/blob/6620f7ca295d86cc622e9dc4d5817fd5a695297f/google-meet/pyproject.toml";
          reviewBy = "2027-01-15";
          breaks = "Building the google-meet Hermes plugin fails because its exact Playwright requirement does not match the Playwright package in Hermes's Python environment.";
          undo = "In modules/ai/hermes-agent/plugins.nix, delete the `patch` from googleMeet and this workaround entry once the pinned google-meet plugin accepts the Playwright version Hermes provides.";
          obsolete = false;
        };
        hermes-langfuse-uv-build = {
          reason = "Langfuse 4.15.2 caps uv_build below 0.12 while Hermes's Python set has 0.12.x, so langfuse415 relaxes the bound. Its --replace-fail breaks the build once a newer Langfuse drops the cap.";
          upstream = "https://github.com/NousResearch/hermes-agent/issues/48576";
          reviewBy = "2027-01-15";
          breaks = "The Hermes Langfuse plugin package fails to build because its uv_build requirement is capped below the 0.12 that Hermes's Python set ships.";
          undo = "In modules/ai/hermes-agent/plugins.nix, delete the `postPatch` that runs substituteInPlace on pyproject.toml from langfuse415; delete langfuse415 entirely and put pyPkgs.langfuse in extraPythonPackages only once both hermes-langfuse-uv-build and hermes-langfuse-venv-deps read obsolete.";
          obsolete = lib.versionOlder "4.15.2" pyPkgs.langfuse.version;
        };
        hermes-langfuse-venv-deps = {
          reason = "extraPythonPackages join Hermes's sealed venv, and nixpkgs' pydantic brings annotated-types 0.7.0, which collides with the lock's 0.8.0. langfuse415 lists only backoff, the one dependency Hermes's lock lacks, and skips the runtime-deps check; the rest come from the venv.";
          upstream = "https://github.com/NousResearch/hermes-agent/commit/8b11f47bc7";
          reviewBy = "2027-01-15";
          breaks = "The Hermes Python environment fails to build because annotated-types 0.7.0 from nixpkgs' pydantic collides with the 0.8.0 in Hermes's lock.";
          undo = "In modules/ai/hermes-agent/plugins.nix, delete langfuse415's `dependencies = [ pyPkgs.backoff ]` override together with `dontCheckRuntimeDeps`, and let extraPythonPackages use the nixpkgs langfuse with its regular dependencies; delete langfuse415 entirely only once both hermes-langfuse-uv-build and hermes-langfuse-venv-deps read obsolete.";
          obsolete = lib.versionAtLeast pyPkgs.annotated-types.version "0.8.0";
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

      services.hermes-agent = {
        extraPlugins = [
          homeassistant
          langfuse
          agenda
          googleMeet
          advancedDelegation
        ];
        extraPythonPackages = [
          hindsightPython
          langfuse415
          playwright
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
              "google-meet"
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
