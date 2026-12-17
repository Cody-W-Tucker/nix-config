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
      inherit (config.codyos.hermes-agent) bots;
      inherit (import "${inputs.hermes-agent}/nix/moduleCommon.nix" { inherit lib; }) stateSubdirs;
      profiles = "${cfg.stateDir}/.hermes/profiles";
      environment = lib.generators.toKeyValue { } {
        inherit (cfg.environment)
          FIRECRAWL_API_URL
          HERMES_LANGFUSE_BASE_URL
          HERMES_LANGFUSE_VERSIONS_FILE
          ;
      };
      withheld = [
        "agenda"
        "browser"
        "catalog"
        "code_execution"
        "computer_use"
        "connections"
        "context_engine"
        "cronjob"
        "delegation"
        "desktop_ui"
        "discord"
        "discord_admin"
        "file"
        "google_meet"
        "homeassistant"
        "image_gen"
        "kanban"
        "project"
        "session_search"
        "stt"
        "terminal"
        "todo"
        "tts"
        "video"
        "video_gen"
        "vision"
        "x_search"
      ];
      settingsFor =
        name: bot:
        lib.recursiveUpdate {
          inherit (cfg.settings)
            auxiliary
            fallback_model
            model
            telemetry
            web
            ;
          agent = {
            inherit (cfg.settings.agent) max_turns reasoning_effort;
            disabled_toolsets = lib.subtractLists bot.toolsets withheld;
          };
          approvals = {
            cron_mode = "deny";
            single_query_mode = "deny";
            unattended_mode = "deny";
          };
          curator.enabled = false;
          mcp_servers = { };
          memory = {
            memory_enabled = true;
            user_profile_enabled = true;
          };
          platform_toolsets = {
            cli = bot.toolsets ++ [ "no_mcp" ];
          }
          // lib.genAttrs [
            "a2a"
            "acp"
            "api_server"
            "bluebubbles"
            "buzz"
            "cron"
            "discord"
            "email"
            "google_chat"
            "homeassistant"
            "irc"
            "line"
            "mattermost"
            "matrix"
            "ntfy"
            "photon"
            "raft"
            "signal"
            "simplex"
            "slack"
            "sms"
            "teams"
            "telegram"
            "webhook"
            "whatsapp"
            "whatsapp_cloud"
          ] (_: [ ]);
          plugins.enabled = [ "langfuse" ];
          security.allow_private_urls = false;
        } bot.settings;
      configFor =
        name: bot:
        pkgs.runCommand "hermes-bot-${name}.json"
          {
            settings = builtins.toJSON (settingsFor name bot);
            tools = builtins.toJSON bot.tools;
            passAsFile = [ "settings" ];
          }
          ''
            mkdir -p $TMPDIR/plugins
            ${lib.concatMapStringsSep "\n" (
              plugin: "ln -sfn ${plugin} $TMPDIR/plugins/nix-managed-${lib.getName plugin}"
            ) cfg.extraPlugins}
            ${cfg.package.hermesVenv}/bin/python3 -c 'import json,sys; s=json.load(open(sys.argv[1])); s["plugins"]["enabled"]=sorted(set(s["plugins"].get("enabled",[]))|set(json.loads(sys.argv[2]))); json.dump(s,open(sys.argv[3],"w"))' "$settingsPath" '${builtins.toJSON (map lib.getName cfg.extraPlugins)}' $TMPDIR/config.yaml
            HOME=$TMPDIR HERMES_HOME=$TMPDIR ${cfg.package.hermesVenv}/bin/python3 ${./_bot-config.py} "$settingsPath" "$tools" > $out
          '';
      seedScript = pkgs.writeShellApplication {
        name = "hermes-bot-seed";
        text = builtins.readFile ./_seed-bot.sh;
      };
      install =
        name: bot:
        let
          home = "${profiles}/${name}";
          botPrompts = inputs.prompts.lib.bots.${name};
          seeds = [
            "SOUL.md=${botPrompts.soul}"
          ]
          ++ lib.mapAttrsToList (
            slug: _: "skills/${slug}=${botPrompts.skills.directory}/${slug}"
          ) botPrompts.skills.files;
          metadata = (pkgs.formats.yaml { }).generate "hermes-bot-${name}-profile.yaml" {
            inherit (bot) description;
            description_auto = false;
            display_name = bot.displayName;
          };
        in
        ''
          mkdir -p ${lib.concatMapStringsSep " " (dir: "${home}/${dir}") stateSubdirs}
          touch ${home}/.no-bundled-skills
          ln -sfn ${configFor name bot} ${home}/config.yaml
          ${seedScript}/bin/hermes-bot-seed ${home} ${lib.concatStringsSep " " seeds}
          ln -sfn ${config.sops.templates."hermes-bot-env".path} ${home}/.env
          ln -sfn ${cfg.stateDir}/.hermes/plugins/nix-managed-langfuse ${home}/plugins/nix-managed-langfuse
          cmp -s ${metadata} ${home}/profile.yaml || install -m 0640 ${metadata} ${home}/profile.yaml
        '';
    in
    {
      options.codyos.hermes-agent.bots = lib.mkOption {
        default = { };
        description = "Specialist Hermes profiles. SOUL and skills seed each profile's writable copies from the prompts input under bots/<name>; the bot owns its copies and may change them, and <profile>/.seeds holds the installed baseline.";
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              displayName = lib.mkOption { type = lib.types.str; };
              description = lib.mkOption { type = lib.types.str; };
              toolsets = lib.mkOption {
                type = lib.types.listOf lib.types.str;
                description = "Hermes toolsets the bot gets in the Webapp. It gets none anywhere else.";
              };
              tools = lib.mkOption {
                type = lib.types.listOf lib.types.str;
                description = "Every tool those toolsets may resolve to. The build fails on any other.";
              };
              settings = lib.mkOption {
                type = lib.types.attrs;
                default = { };
                description = "Hermes settings merged over the shared bot settings.";
              };
            };
          }
        );
      };

      config = {
        codyos.hermes-agent.bots.tmv-sales = {
          displayName = "TMV Sales";
          description = "Researches one named account and drafts one first message. Never sends, and has no access to the CRM or email.";
          toolsets = [
            "clarify"
            "memory"
            "skills"
            "web"
          ];
          tools = [
            "clarify"
            "memory"
            "skill_manage"
            "skill_view"
            "skills_list"
            "web_extract"
            "web_search"
          ];
          settings.memory.memory_char_limit = 6000;
        };

        services.hermes-agent.settings.gateway.multiplex_profiles = true;

        sops.templates."hermes-bot-env" = {
          owner = cfg.user;
          content = ''
            ${environment}
            OPENCODE_GO_API_KEY=${config.sops.placeholder."opencode-api-key"}
            FIRECRAWL_API_KEY=${config.sops.placeholder.firecrawl-api-key}
            ${config.sops.placeholder."opencode-langfuse-env"}
          '';
          restartUnits = [ "hermes-agent.service" ];
        };

        systemd.services.hermes-agent.preStart = lib.mkAfter (
          lib.concatStrings (lib.mapAttrsToList install bots)
        );
      };
    };
}
