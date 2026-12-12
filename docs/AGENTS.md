# CodyOS manual

Write for a capable NixOS user. Use “beast” and “the NAS” in prose, `beast` and `nas` in code.
Name a host only where the experience differs. A scan from beast to Paperless on the NAS is an example of a flow worth diagramming.

## Page ownership and exceptions

- Put deployment commands in [Building and updating](src/getting-started.md) and checks in [Checks and standards](src/checks.md). Link there from other pages.
- Recovery keeps its numbered steps in the book: restoring from [Backups](src/backups.md) and bringing up a [new machine](src/new-machine.md). You follow them when a host, and with it the agents and skills, may be gone.
- [The Den layout](src/den-native-layout.md) explains why CodyOS uses aspects. This rationale is part of working in the repository.
- Keep agent conventions and recipes in [modules/AGENTS.md](../modules/AGENTS.md). Hindsight and deja hold the history behind decisions.

## CodyOS checks and publishing

`nix build .#checks.x86_64-linux.docs` builds the book as part of `nix flake check`.
Pull requests rely on the local check. [The docs workflow](../.github/workflows/docs.yml) publishes to GitHub Pages on pushes to `main`.
