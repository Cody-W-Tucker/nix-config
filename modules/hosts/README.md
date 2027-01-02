# Hosts

Host definitions for `beast` and `nas`, channel selection, hardware configurations, and user wiring. Hosts compose responsibility-based purpose aspects that match the chapters in [the CodyOS book](../../docs/src/index.md); see [../AGENTS.md](../AGENTS.md) and [AGENTS.md](AGENTS.md) for Den host conventions.

## Files and directories

| Path | Purpose |
| --- | --- |
| [beast.nix](beast.nix) | Workstation host facts, monitor/Hypridle config, `beast` purpose includes, and `opensnitch-ebpf` workaround |
| [nas.nix](nas.nix) | Server host facts, GPU limits, `nas` purpose includes, and ZFS/storage settings |
| [channels.nix](channels.nix) | `channel` host schema option (`stable` / `unstable`) selecting matching nixpkgs, Home Manager, and NixVim |
| [users/](users/) | User aspect (`codyt.nix`), Home Manager wiring (`home-manager.nix`), and [users/AGENTS.md](users/AGENTS.md) |
| [_beast-hardware.nix](_beast-hardware.nix), [_nas-hardware.nix](_nas-hardware.nix) | Generated hardware/filesystem definitions (skipped by `import-tree`) |
| [_opensnitch-ebpf-probe.nix](_opensnitch-ebpf-probe.nix) | Workaround obsolescence probe for `opensnitch-ebpf` on `beast` |
