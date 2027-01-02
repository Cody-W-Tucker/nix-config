# CodyOS

Declarative NixOS and Home Manager configuration for `beast` (workstation) and `nas` (server), composed with Den aspects.

- **Book:** [Online manual](https://cody-w-tucker.github.io/nix-config/) · [docs/src/index.md](docs/src/index.md)
- **Agent rules:** [AGENTS.md](AGENTS.md)
- **Direction:** [STRATEGY.md](STRATEGY.md)

## Repository map

| Directory | What is here | Entry point |
| --- | --- | --- |
| `modules/` | Den aspects for hosts, services, AI, desktop, dev, system, and flake outputs | [modules/README.md](modules/README.md) |
| `packages/` | Local Nix packages and custom plugin derivations | [packages/README.md](packages/README.md) |
| `checks/` | Ast-grep lint rules, test fixtures, and CI protection policy | [checks/README.md](checks/README.md) |
| `.github/` | PR gate, docs deployment, Renovate, and Dependabot workflows | [.github/README.md](.github/README.md) |
| `docs/` | Source for the CodyOS manual (`mdBook`) | [docs/src/index.md](docs/src/index.md) |
