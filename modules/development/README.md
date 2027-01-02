# Development

Editor, shell, Git, Kata/Kintsugi workflow CLIs, and local dev tooling across `beast` and `nas`. See [Edit by hand](../../docs/src/development.md) and [Harnesses](../../docs/src/coding-agents.md).

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [Cody-W-Tucker/kata](https://github.com/Cody-W-Tucker/kata) | `kata` delivery CLI, skill, and agent context | [kata.nix](kata.nix), [kata.md](kata.md) |
| [Cody-W-Tucker/kintsugi](https://github.com/Cody-W-Tucker/kintsugi) | `kin` CLI and `kintsugi-{coverage,needs,repair,workarounds}` skills | [kin.nix](kin.nix) |
| [nix-community/nixvim](https://github.com/nix-community/nixvim) | Declarative Neovim editor configuration | [nixvim/](nixvim/README.md) |
| [manic-systems/nib](https://github.com/manic-systems/nib) | Nix language server inside Neovim | [nixvim/nib.nix](nixvim/nib.nix) |
| [WhoSowSee/whatchanged.yazi](https://github.com/WhoSowSee/whatchanged.yazi) | Yazi plugin listing git-changed files | [shell.nix](shell.nix) |
| [ShikherVerma/yazi-plugins](https://github.com/ShikherVerma/yazi-plugins) | Yazi `vscode-git-gutter` plugin | [shell.nix](shell.nix) |

## Files and directories

| Path | Purpose |
| --- | --- |
| [nixvim/](nixvim/README.md) | Neovim configuration, LSP, keymaps, AI helper (`99`), and workstation tools |
| [kata.nix](kata.nix), [kata.md](kata.md) | Installs `kata` CLI, `kata` skill, and delivery instructions into harnesses |
| [kin.nix](kin.nix) | Installs `kin` CLI and Kintsugi skills into `coding-agents` |
| [git.nix](git.nix) | Git, `gh`, and `lazygit` (including No Mistakes commit integration) |
| [shell.nix](shell.nix) | Zsh, Starship prompt, Yazi file manager, and CLI utilities |
| [baku.nix](baku.nix) | `nix-ld` and Vulkan ICD environment on `nas` for Baku video rendering |
| [dev-ports.nix](dev-ports.nix), [dev-ports/](dev-ports/) | NAS HTTPS reverse proxy (`dev-230xx`) with `dev-port` script ([dev-port.sh](dev-ports/dev-port.sh)) and [SKILL.md](dev-ports/SKILL.md) |
