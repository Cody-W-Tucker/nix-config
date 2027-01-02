# NixVim

Declarative Neovim configuration for `beast` and `nas`. See [the Edit by hand book page](../../../docs/src/development.md).

## External repositories

| Repository | Used in CodyOS for | Config |
| --- | --- | --- |
| [nix-community/nixvim](https://github.com/nix-community/nixvim) | Base Neovim module framework (`stable` on `nas`, `unstable` on `beast`) | [nixvim.nix](nixvim.nix), [workstation.nix](workstation.nix) |
| [ThePrimeagen/99](https://github.com/ThePrimeagen/99) | In-editor AI editing plugin (`<Leader>9`) | [99.nix](99.nix) |
| [manic-systems/nib](https://github.com/manic-systems/nib) | Nix language server (`nib lsp`) | [nib.nix](nib.nix) |

## Files here

| File | Purpose |
| --- | --- |
| [nixvim.nix](nixvim.nix) | Core `nixvim` aspect shared across hosts |
| [workstation.nix](workstation.nix) | `beast`-only plugins, formatters (`prettier`), `wl-copy` clipboard, and `nixd` |
| [99.nix](99.nix) | Builds and configures the `99` Neovim plugin |
| [keymaps.nix](keymaps.nix) | `<Leader>` keybindings including `<Leader>gg` for `lazygit` |
| [lsp.nix](lsp.nix) | Shared LSP servers (`nixd`, `lua_ls`, `pyright`, `ts_ls`, `bashls`, etc.) |
| [nib.nix](nib.nix) | Configures the `nib` Nix LSP server |
| [startup.nix](startup.nix), [_startup-probe.nix](_startup-probe.nix), [startup-cursor-guard.patch](startup-cursor-guard.patch) | Dashboard startup screen with cursor-guard patch, workaround, and probe |
