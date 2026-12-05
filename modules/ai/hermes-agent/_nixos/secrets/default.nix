{ config, ... }:

let
  githubConfigDir = "/run/hermes-github";
in
{
  services.hermes-agent = {
    environment.GH_CONFIG_DIR = githubConfigDir;
    environmentFiles = [ config.sops.templates."hermes-dashboard-env".path ];
  };

  systemd.tmpfiles.rules = [ "d ${githubConfigDir} 0755 root root -" ];

  sops = {
    secrets = {
      "hermes" = { };
      "hermes-github-token" = { };
      "opencode-api-key" = { };
      "karakeep-api-key" = { };
      "paperless-ai-env" = { };
      "mealie-api-key" = { };
      "opencode-password" = { };
      "hass-token" = { };
      "hermes-dashboard" = { };
    };

    templates = {
      "hermes-github-hosts" = {
        path = "${githubConfigDir}/hosts.yml";
        owner = "root";
        group = config.services.hermes-agent.group;
        mode = "0440";
        content = ''
          github.com:
            user: Cody-W-Tucker
            oauth_token: "${config.sops.placeholder."hermes-github-token"}"
        '';
        restartUnits = [ "hermes-agent.service" ];
      };

      "hermes-env" = {
        content = ''
          OPENCODE_GO_API_KEY=${config.sops.placeholder."opencode-api-key"}
          OPENCODE_SERVER_PASSWORD=${config.sops.placeholder."opencode-password"}
          KARAKEEP_API_KEY=${config.sops.placeholder."karakeep-api-key"}
          MEALIE_API_KEY=${config.sops.placeholder."mealie-api-key"}
          HASS_TOKEN=${config.sops.placeholder."hass-token"}
          ${config.sops.placeholder."paperless-ai-env"}
        '';
        restartUnits = [ "hermes-agent.service" ];
      };

      "hermes-agent-env" = {
        content = config.sops.placeholder."hermes";
        restartUnits = [ "hermes-agent.service" ];
      };

      "hermes-dashboard-env" = {
        content = config.sops.placeholder."hermes-dashboard";
        restartUnits = [ "hermes-agent.service" ];
      };
    };
  };
}
