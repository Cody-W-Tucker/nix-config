{
  den.aspects.nixvim.provides.to-users.homeManager =
    {
      config,
      inputs,
      pkgs,
      ...
    }:
    let
      plugin99 = pkgs.vimUtils.buildVimPlugin {
        pname = "99";
        version = "unstable-${inputs.neovim-99.shortRev}";
        src = inputs.neovim-99;
        nvimRequireCheck = "99";
      };
    in
    {
      programs.nixvim = {
        extraPlugins = [ plugin99 ];

        extraConfigLua = ''
          local _99 = require("99")

          _99.setup({
            provider = _99.Providers.OpenCodeProvider,
            model = "opencode-go/hy3",
            completion = {
              source = "cmp",
              custom_rules = {
                "${config.home.homeDirectory}/.agents/skills",
                "${config.home.homeDirectory}/.config/opencode/skills",
                "/etc/nixos/.agents/skills",
              },
            },
            md_files = { "AGENTS.md" },
            tmp_dir = "./tmp",
          })

          local ok, wk = pcall(require, "which-key")
          if ok then
            wk.add({
              { "<leader>9", group = "99" },
            })
          end
        '';
      };
    };
}
