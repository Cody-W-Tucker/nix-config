# Packages

Custom local Nix packages auto-discovered into `pkgs` by [modules/flake/_overlay.nix](../modules/flake/_overlay.nix) and exposed as flake outputs by [modules/flake/packages.nix](../modules/flake/packages.nix). See [AGENTS.md](AGENTS.md) for packaging and `updateScript` rules.

| Package | Upstream / Source | Used in CodyOS for | Files |
| --- | --- | --- | --- |
| `crm-cli` | [dzhng/crm.cli](https://github.com/dzhng/crm.cli) | Headless CLI CRM for Cody's Hermes ([crm.nix](../modules/ai/hermes/cody/crm.nix)) | [crm-cli/package.nix](crm-cli/package.nix) |
| `den-routing-diff` | Local | `turn-check` step reporting Den aspect routing changes | [den-routing-diff/package.nix](den-routing-diff/package.nix), [den-routing-diff/README.md](den-routing-diff/README.md) |
| `host-build` | Local | Pipeline `lint` command building checks, both hosts, and `runtime-truth` checks | [host-build/package.nix](host-build/package.nix) |
| `laya-vega` | [Cody-W-Tucker/laya-nix](https://github.com/Cody-W-Tucker/laya-nix) | Vega local classifier Python package ([laya.nix](../modules/ai/models/laya.nix)) | [laya-vega/package.nix](laya-vega/package.nix) |
| `msgboard` | [huggingface/msgboard](https://github.com/huggingface/msgboard) | Self-hosted message board server/CLI ([msgboard.nix](../modules/services/msgboard.nix)) | [msgboard/package.nix](msgboard/package.nix) |
| `obsidian-git` | [Vinzent03/obsidian-git](https://github.com/Vinzent03/obsidian-git) | Obsidian Git community plugin ([obsidian.nix](../modules/desktop/obsidian/obsidian.nix)) | [obsidian-git/package.nix](obsidian-git/package.nix) |
| `obsidian-linter` | [platers/obsidian-linter](https://github.com/platers/obsidian-linter) | Obsidian Linter community plugin ([obsidian.nix](../modules/desktop/obsidian/obsidian.nix)) | [obsidian-linter/package.nix](obsidian-linter/package.nix) |
| `obsidian-rollover-daily-todos` | [lumoe/obsidian-rollover-daily-todos](https://github.com/lumoe/obsidian-rollover-daily-todos) | Obsidian daily-todos rollover plugin ([obsidian.nix](../modules/desktop/obsidian/obsidian.nix)) | [obsidian-rollover-daily-todos/package.nix](obsidian-rollover-daily-todos/package.nix) |
| `update` | Local | Pulls `main` and runs `nixos-rebuild switch` on `beast` (and `--nas`) | [update/package.nix](update/package.nix) |
| `update-nix-packages` | Local | Runs `nix-update` across local packages with `passthru.updateScript` | [update-nix-packages/package.nix](update-nix-packages/package.nix), [update-nix-packages/README.md](update-nix-packages/README.md) |
