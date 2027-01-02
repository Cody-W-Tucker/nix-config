{ den, inputs, ... }:
{
  den.aspects.coding-agents.includes = [ den.aspects.langfuse.client ];

  den.aspects.langfuse.client.provides.to-users.homeManager =
    {
      config,
      osConfig,
      pkgs,
      ...
    }:
    {
      imports = [
        (inputs.cognitive-assistant.lib.harness.langfuse (
          pkgs.callPackage ./_claude-plugin.nix {
            src = inputs.claude-observability-plugin;
            inherit (pkgs.unstable) python3;
          }
        ))
      ];

      sops = {
        secrets."opencode-langfuse-env" = { };
        templates."opencode-langfuse-env".content = ''
          ${config.sops.placeholder."opencode-langfuse-env"}
          LANGFUSE_BASE_URL=https://langfuse.${osConfig.codyos.site.domain}
        '';
      };

      codyos.codingAgents.agentEnvFiles = [ config.sops.templates."opencode-langfuse-env".path ];
    };
}
