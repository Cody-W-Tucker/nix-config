{ den, inputs, ... }:
{
  den.aspects.harness.includes = [ den.aspects.langfuse.client ];

  den.aspects.langfuse.client.homeManager =
    {
      config,
      lib,
      osConfig,
      pkgs,
      ...
    }:
    {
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

      programs = {
        opencode.settings.plugins = [
          "${
            inputs.cognitive-assistant.packages.${pkgs.stdenv.hostPlatform.system}.langfuse-opencode
          }/lib/langfuse-opencode"
        ];
        pi-coding-agent = {
          settings.packages = [ "npm:@langfuse/pi-observability-plugin@0.1.2" ];
          extraPackages = [ pkgs.nodejs ];
        };
        claude-code = {
          settings.env.CC_LANGFUSE_CAPTURE_IMAGES = "false";
          plugins.langfuse-observability = pkgs.callPackage ./_claude-package.nix {
            inherit (pkgs.unstable) python3;
          };
        };
      };

      codyos.harness.agentEnvFiles = [ config.sops.templates."opencode-langfuse-env".path ];

      playbook.workarounds = {
        langfuse-claude-uv-build = {
          reason = "Langfuse 4.15.2 caps uv_build below 0.12 while nixpkgs has 0.12.x, so _claude-package.nix relaxes the bound. Its --replace-fail breaks the build once a newer Langfuse drops the cap.";
          upstream = "https://github.com/langfuse/langfuse-python/blob/main/pyproject.toml";
          reviewBy = "2027-01-15";
          breaks = "The Claude Langfuse package fails to build because its uv_build requirement is capped below the 0.12 that nixpkgs ships.";
          undo = "In modules/ai/langfuse/_claude-package.nix, delete the `postPatch` that runs substituteInPlace on pyproject.toml; if nixpkgs' langfuse is new enough, delete the whole `packageOverrides` langfuse override and the `python` binding around it, using `python3` directly for pythonEnv.";
          files = [ ./_claude-package.nix ];
          obsolete = lib.versionOlder "4.15.2" pkgs.unstable.python3.pkgs.langfuse.version;
        };
      };
    };
}
