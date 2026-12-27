{ den, inputs, ... }:
{
  den.aspects.harness.includes = [ den.aspects.langfuse.client ];

  den.aspects.langfuse.client.homeManager =
    {
      config,
      osConfig,
      pkgs,
      ...
    }:
    {
      imports = [
        (inputs.cognitive-assistant.lib.harness.langfuse (
          pkgs.callPackage ./_claude-package.nix {
            src = inputs.claude-observability-plugin;
            inherit (pkgs.unstable) python3;
          }
        ))
      ];

      sops = {
        secrets."opencode-langfuse-env".mode = "0400";
        templates."opencode-langfuse-env" = {
          mode = "0400";
          content = ''
            ${config.sops.placeholder."opencode-langfuse-env"}
            LANGFUSE_BASE_URL=https://langfuse.${osConfig.codyos.site.domain}
          '';
        };
      };

      codyos.harness.agentEnvFiles = [ config.sops.templates."opencode-langfuse-env".path ];
    };
}
