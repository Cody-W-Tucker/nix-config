{
  den.aspects.harness.homeManager =
    {
      config,
      host,
      inputs,
      lib,
      osConfig,
      pkgs,
      ...
    }:
    let
      qmdEnv = {
        QMD_LLAMA_GPU = "vulkan";
        VK_ICD_FILENAMES = "/run/opengl-driver/share/vulkan/icd.d/nvidia_icd.json";
      };
      karakeepMcp = pkgs.writeShellApplication {
        name = "karakeep-mcp";
        runtimeInputs = [ pkgs.nodejs ];
        text = ''
          export KARAKEEP_API_ADDR="https://karakeep.${osConfig.codyos.site.domain}"
          KARAKEEP_API_KEY="$(< ${config.sops.secrets.karakeep-api-key.path})"
          export KARAKEEP_API_KEY
          exec npx -y @karakeep/mcp "$@"
        '';
      };
      histerMcp = pkgs.writeShellApplication {
        name = "hister-mcp";
        text = ''
          HISTER_AUTH="Bearer $(< ${config.sops.secrets.hister-access-token.path})"
          export HISTER_AUTH
          exec ${
            lib.getExe inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.mcp-remote
          } "https://hister.${osConfig.codyos.site.domain}/mcp" \
            --header "Authorization:''${HISTER_AUTH}" "$@"
        '';
      };
      upstreamFastmcp = lib.findFirst (
        dep: lib.getName dep == "fastmcp"
      ) null pkgs.mcp-nixos.dependencies;
      fastmcpSnapshotFails = host.channel == "unstable";
      patchedMcpNixos = pkgs.mcp-nixos.overridePythonAttrs (old: {
        dependencies = map (
          dep:
          if dep == upstreamFastmcp then
            dep.overridePythonAttrs (o: {
              disabledTests = (o.disabledTests or [ ]) ++ [ "test_storage_data_structure" ];
            })
          else
            dep
        ) old.dependencies;
      });
      mcpNixos = if fastmcpSnapshotFails then patchedMcpNixos else pkgs.mcp-nixos;
    in
    {
      playbook.workarounds.mcp-nixos-fastmcp-snapshot = lib.mkIf fastmcpSnapshotFails {
        reason = "fastmcp 3.4.7's test_storage_data_structure snapshots the stored OAuth client dict, and the newer mcp library adds an allowed-redirect field, so the test fails on nixpkgs unstable; stable's fastmcp builds, so only unstable hosts get the override. patchedMcpNixos disables that one test in the fastmcp that mcp-nixos depends on. mcp-nixos does not use fastmcp's OAuth proxy.";
        upstream = "https://github.com/NixOS/nixpkgs/pull/563493";
        reviewBy = "2027-01-25";
        breaks = "Beast's Home Manager generation fails to build because fastmcp, which mcp-nixos (the nixos-option-search MCP server) depends on, fails its test suite.";
        undo = "In modules/ai/harness/mcp.nix, delete the upstreamFastmcp, fastmcpSnapshotFails, patchedMcpNixos and mcpNixos bindings and this entry, and set nixos-option-search.command back to lib.getExe pkgs.mcp-nixos.";
        obsolete = upstreamFastmcp == null || upstreamFastmcp.version != "3.4.7";
      };

      sops.secrets.karakeep-api-key = { };
      sops.secrets.hister-access-token = { };

      programs.mcp = {
        enable = true;
        servers = {
          karakeep.command = lib.getExe karakeepMcp;
          hister.command = lib.getExe histerMcp;
          qmd =
            if host.localAi then
              {
                command = lib.getExe inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.qmd;
                args = [ "mcp" ];
                env = qmdEnv;
              }
            else
              {
                command = lib.getExe pkgs.openssh;
                args = [
                  "-T"
                  "-o"
                  "BatchMode=yes"
                  "nas"
                  "env ${lib.concatStringsSep " " (lib.mapAttrsToList (n: v: "${n}=${v}") qmdEnv)} qmd mcp"
                ];
              };
          exa.url = "https://mcp.exa.ai/mcp";
          context7.command = lib.getExe pkgs.context7-mcp;
          gh_grep.url = "https://mcp.grep.app";
          nixos-option-search.command = lib.getExe mcpNixos;
        };
      };
    };
}
