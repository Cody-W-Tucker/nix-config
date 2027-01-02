# Obsidian

Obsidian vault settings, CSS snippets, hotkeys, and community plugin configuration on `beast`. See [AGENTS.md](AGENTS.md) for vault-editing boundaries and [the Notes book page](../../../docs/src/knowledge.md).

## Custom plugin packages

Community plugins here are packaged in [packages/](../../../packages/README.md):

| Plugin | Upstream repository | Package |
| --- | --- | --- |
| `obsidian-git` | [Vinzent03/obsidian-git](https://github.com/Vinzent03/obsidian-git) | [packages/obsidian-git/package.nix](../../../packages/obsidian-git/package.nix) |
| `obsidian-linter` | [platers/obsidian-linter](https://github.com/platers/obsidian-linter) | [packages/obsidian-linter/package.nix](../../../packages/obsidian-linter/package.nix) |
| `obsidian-rollover-daily-todos` | [lumoe/obsidian-rollover-daily-todos](https://github.com/lumoe/obsidian-rollover-daily-todos) | [packages/obsidian-rollover-daily-todos/package.nix](../../../packages/obsidian-rollover-daily-todos/package.nix) |

## Files here

| Path | Purpose |
| --- | --- |
| [obsidian.nix](obsidian.nix) | `obsidian` aspect configuring `Personal` and `Base` vaults, core plugins, and desktop entry |
| [_hotkeys.nix](_hotkeys.nix) | Shared Obsidian hotkey bindings |
| [plugin-data/](plugin-data/) | JSON settings for `obsidian-git`, `obsidian-linter`, and `obsidian-rollover-daily-todos` |
| [snippets/](snippets/) | Shared CSS snippets (`hide-inactive-comments.css`, `mermaid.css`, `print.css`, `tables.css`) |
