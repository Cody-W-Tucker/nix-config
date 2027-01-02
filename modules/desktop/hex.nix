{ den, inputs, ... }:
{
  den.aspects = {
    voice.dictation.includes = [ den.aspects.hex ];
    coding-agents = {
      includes = [ den.aspects.hex.agent-tools ];
      workstation.includes = [ den.aspects.hex.mcp ];
    };

    hex = {
      meta.need = "I talk to agents and apps on the desktop, and the right words appear almost at once.";

      provides.to-users.homeManager.programs.hex = {
        autostart = true;
        model = "parakeet_unified_en";
        installModel = true;
        settings = {
          shortcut_mode = "toggle";
          paste_with_shift = true;
          "meetings.enabled" = true;
          "capture.routing.agent_host" = "nas";
          "capture.routing.agent_opencode" = "opencode-web-api";
        };
      };

      mcp.provides.to-users.homeManager =
        { config, lib, ... }:
        {
          programs.mcp.servers.hex = {
            command = lib.getExe config.programs.hex.package;
            args = [ "mcp" ];
          };

          codyos.codingAgents.skills = lib.genAttrs [
            "hex"
            "hex-personal-commands"
          ] (name: "${inputs.hex}/skills/${name}");
        };
    };

    hex.agent-tools = {
      meta.need = "An agent that receives my Annotate capture reads its frames, words and marks on the host it runs on.";

      nixos.kintsugi.workarounds.hex-router-usr-bin = {
        reason = "Hex's capture router runs ssh and tar from a hard-coded /usr/bin (system_tool in crates/router/src/opencode.rs), which NixOS lacks, so programs.hex.package is upstream Hex with those two paths patched to the Nix store. --replace-fail breaks the build once upstream changes that line.";
        upstream = "https://github.com/anomalyco/hex/blob/d36b0d6f464bc435704b8767e91d3074103ab74f/crates/router/src/opencode.rs#L139-L145";
        reviewBy = "2027-03-22";
        breaks = "Annotate captures never reach OpenCode on the NAS: the router finds no sessions and falls back to clipboard only.";
        undo = "In modules/desktop/hex.nix, delete the `upstreamHex` and `hexNixTools` bindings and the `programs.hex.package` line.";
        keeps = "hex/agent-tools";
      };

      provides.to-users.homeManager =
        { pkgs, ... }:
        let
          upstreamHex = inputs.hex.packages.${pkgs.stdenv.hostPlatform.system}.hex;
          hexNixTools = upstreamHex.overrideAttrs (old: {
            postPatch = (old.postPatch or "") + ''
              substituteInPlace crates/router/src/opencode.rs \
                --replace-fail 'Path::new("/usr/bin").join(name)' \
                  'Path::new(if name == "ssh" { "${pkgs.openssh}/bin" } else { "${pkgs.gnutar}/bin" }).join(name)'
            '';
          });
        in
        {
          imports = [ inputs.hex.homeManagerModules.hex ];

          programs.hex = {
            enable = true;
            package = hexNixTools;
            settings."labs.annotate_agent_tools" = true;
          };

          codyos.codingAgents.skills.hex-annotate = "${inputs.hex}/skills/hex-annotate";
        };
    };
  };
}
