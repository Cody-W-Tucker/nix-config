{
  den.aspects.hermes-cody.nixos =
    { config, pkgs, ... }:
    let
      ghConfigDir = "/run/hermes-github";
    in
    {
      sops = {
        secrets = {
          "hermes-github-token" = { };
          "opencode-api-key" = { };
        };
        templates."hermes-github-hosts" = {
          path = "${ghConfigDir}/hosts.yml";
          owner = "root";
          inherit (config.services.hermes-agent) group;
          mode = "0440";
          content = ''
            github.com:
              user: Cody-W-Tucker
              oauth_token: "${config.sops.placeholder."hermes-github-token"}"
          '';
          restartUnits = [ "hermes-agent.service" ];
        };
      };

      codyos.hermes-agent.extraEnvLines = [
        "OPENCODE_GO_API_KEY=${config.sops.placeholder."opencode-api-key"}"
        "OPENCODE_PASSWORD=${config.sops.placeholder."opencode-password"}"
        "OPENCODE_SERVER_PASSWORD=${config.sops.placeholder."opencode-password"}"
      ];

      programs.git = {
        enable = true;
        config.safe.directory = "/etc/nixos";
      };

      services.hermes-agent = {
        environment.GH_CONFIG_DIR = ghConfigDir;
        extraPackages = [
          pkgs.gh
          pkgs.nix
          pkgs.python3Minimal
          pkgs.unstable.opencode
        ];
      };
    };
}
