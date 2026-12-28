# Den conventions

Every `.nix` file here is a Den module defining `den.aspects.*`. Each feature aspect owns its `nixos` and `provides.to-users.homeManager` sides in one file, included by each host that needs it. Use the `den-trace` skill to see how an aspect reaches a host.

- **A folder says what kind of thing a file is; the aspect says what it is for.** Do not add a top-level folder for a purpose. A subfolder holds one aspect spread over several files, or a feature with its own assets.
- **Add a feature** as `modules/<kind>/<feature>.nix` defining `den.aspects.<feature>`. Group its `includes`, `nixos` and `provides.to-users.homeManager` (the host's users' Home Manager side) under one definition. To add a host, use the `new-machine` skill.
- **Order a module the way a person scans it,** skipping what it lacks. File: which hosts include it, then the aspect with `meta.need`, `includes`, `nixos` and `provides`. Inside `nixos` or `homeManager`: `imports` and options, `playbook` needs and workarounds, Homepage card, secrets, users, the service and its units, nginx vhost, firewall, backups.
- **Write a need as what the person gets from the service as they use it,** in their words. Do not promise what the config leaves off, and when two files declare the same need, change both.
- **Inclusion is the on switch:** declare `den.aspects.<host>.includes = [ den.aspects.<feature> ];` in the feature's own file for one host, or in the host file for a top-level group whose children register into it (`<group>.includes` in each child's file); `den.default.includes` for every host. `den.schema` is for typed facts and global policies.
- **A cross-host feature is one file with one aspect per side:** `nfs.server` / `nfs.client`, `paperless` / `paperless.scanner`, `opencode.web` / `opencode.remote`. Including a parent does not include its children.
- **A `_` path is not a Den module.** import-tree skips it; it holds hardware files, package functions, scripts and data. Write any other NixOS or Home Manager module as a file that contributes to its aspect, as `desktop/waybar/` does.
- **Split by inclusion, not size.** Make a separate aspect only when it must be included on its own. Keep files about 30–250 lines; one aspect may span a directory (`development/nixvim/`, `ai/harness/`).
- **Host facts** (`channel`, `localAi`, `lan`, `tailscale`, `mac`, `hardwareConfig`, `nvidiaPowerLimit`, `nvidiaMaxClock`, `maxPipelineRuns`) are set in `den.hosts.x86_64-linux.<host>` and read through Den's `host` argument, never from `networking.hostName`. Request `user` only when needed. `channel` alone picks stable or unstable nixpkgs, Home Manager and nixvim.
- **Shared facts** (domain, user, LAN and host addresses) are in `codyos.site` (`site.nix`). Never hardcode them.
- **A service keeps its secrets, nginx vhost, firewall rules, Homepage card and backup registration in its own aspect.** A tool's agent skill ships in the aspect that installs the tool.
- **When order matters, set it on the affected option**, not by include order.
- `system.stateVersion` and `home.stateVersion` stay in the host file. `defaults.nix` holds only settings that belong to no feature. Flake outputs are `flake.<output>` in `flake/`; there is no flake-parts.
- The host names `beast` and `nas` are hard-coded in `update`, `nightly-build.nix` and `development/nixvim/lsp.nix`.
