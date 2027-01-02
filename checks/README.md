# Checks

Ast-grep lint rules, rule test fixtures, and CI protection configuration enforced by [Cody-W-Tucker/kiwari](https://github.com/Cody-W-Tucker/kiwari) via [modules/flake/checks.nix](../modules/flake/checks.nix).

| Path | Purpose |
| --- | --- |
| [kiwari.yml](kiwari.yml) | Languages enabled for `kiwari lint` (`bash`, `javascript`, `lua`, `nix`, `python`) |
| [protection.yml](protection.yml) | Exception note explaining why `verify` runs locally instead of in GitHub CI (private `nixos-secrets`) |
| [rules/](rules/) | Custom ast-grep rules (`den-no-hostname-select.yml`, `no-consumer-callpackage.yml`, `no-localhost-url.yml`, [rules/bash/](rules/bash/), [rules/python/](rules/python/)) |
| [tests/](tests/) | Rule test cases and [__snapshots__/](tests/__snapshots__/) verified by `kiwari lint` |
