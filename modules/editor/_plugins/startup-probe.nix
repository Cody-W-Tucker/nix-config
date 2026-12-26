{
  coreutils,
  neovim-unwrapped,
  vimPlugins,
  writeShellScript,
  writeText,
}:
let
  init = writeText "startup-nvim-probe.lua" ''
    vim.opt.rtp:prepend("${vimPlugins.plenary-nvim}")
    vim.opt.rtp:prepend("${vimPlugins.startup-nvim}")
    require("startup").setup({ theme = "dashboard" })
    vim.api.nvim_create_autocmd("VimEnter", {
      callback = function()
        vim.schedule(function()
          require("startup").display(true)
          local shown = vim.o.filetype == "startup"
          vim.cmd("enew!")
          vim.defer_fn(function()
            local messages = vim.fn.execute("messages")
            if messages:find("Invalid cursor line", 1, true) then
              vim.cmd("cquit 10")
            elseif shown and vim.trim(messages) == "" then
              vim.cmd("cquit 11")
            end
            io.stderr:write(messages .. "\n")
            vim.cmd("cquit 12")
          end, 500)
        end)
      end,
    })
  '';
in
writeShellScript "startup-nvim-cursor-guard-probe" ''
  HOME=$(${coreutils}/bin/mktemp -d)
  export HOME XDG_CACHE_HOME=$HOME XDG_DATA_HOME=$HOME XDG_STATE_HOME=$HOME
  ${coreutils}/bin/timeout 60 ${neovim-unwrapped}/bin/nvim --headless -u ${init}
  case $? in
    10) exit 0 ;;
    11) exit 1 ;;
    *) exit 2 ;;
  esac
''
