---
name: lab-bench
description: Boot the smallest CodyOS VM that can prove a feature or new capability, run one full usability pass in it as Cody would, record what it teaches, and hand the running VM to Cody to try. Use for higher-stakes changes whose failure only shows when the system runs or is used, such as a service flow, sandbox, mount, permission, keybind or desktop redesign, or a bookmarked candidate, before the change goes to a pull request. Before declaring sandbox, mount, permission, or network-isolation changes ready, run the smallest end-to-end lab usability test that exercises the affected behavior.
---

# Lab bench

A lab is a throwaway QEMU VM built from the worktree's own Den aspects plus stand-ins. The agent uses it the way Cody would, from the docs and the request, and keeps changing the Nix until the experience matches. A lab is optional. Use it when the stakes justify a few minutes of VM time, not for every change.

## When to use it

| The change | Check |
| --- | --- |
| A setting, package, keybind label, docs | Eval or build (the `codyos-verify` skill); no lab |
| A service flow, sandbox, mount, permission, timer, listener, user-side surprise | Lab, aspects mode |
| The desktop: binds, launcher, Waybar, idle, a redesign of how Cody works | Lab, host mode |
| A bookmarked or planned candidate Cody might adopt | Lab: package it, run it, show it |
| GPU, CUDA, real disks or data, state already on a host, external APIs | Not in a lab; build it and say the runtime part is unproven |

## The spec comes first

Write the experience before building anything, in the PR draft or notes:

1. **The request**, in Cody's words.
2. **The promised experience**: the `docs/src/` page section that covers it, or for a new capability, a draft of what Cody will press, open or run and what then happens. The draft travels with the scenario; the no-mistakes document step still writes `docs/src/`.
3. **The tasks** Cody would actually do, written from that page, not from the Nix.

## Build the smallest lab

All builds and VMs run on the NAS (`ssh nas`), as Cody's user, never on beast. Keep a VM to 8 GB and 4 cores and never use the NAS GPU. Work under `/tmp/lab/<name>/` on the NAS, where `<name>` is `$b` below: the branch name, or the short HEAD sha in a detached-HEAD worktree.

Run this from the change's worktree:

```bash
b=$(git branch --show-current); b=${b:-$(git rev-parse --short HEAD)}; [ -n "$b" ] || { echo "lab-bench: cannot derive lab name" >&2; exit 1; }; w=$(git rev-parse --show-toplevel); s=$w/.agents/skills/lab-bench
ssh nas mkdir -p /tmp/lab/$b/bench
rsync -a --delete --exclude .git $w/ nas:/tmp/lab/$b/src/
rsync -a $s/flake.nix $s/examples/<example>/ nas:/tmp/lab/$b/bench/
ssh nas "cd /tmp/lab/$b/bench && nix build \"path:\$PWD#driver\" \
  --override-input codyos path:/tmp/lab/$b/src -o driver && mkdir -p out \
  && ./driver/bin/nixos-test-driver -o out </dev/null"
```

The driver needs `out` to exist, and stdin from `/dev/null`: with an ssh pipe as stdin it can hang at `start all VLans` before QEMU starts.

Build and run as two steps, and run only if the build produced a new `driver`: chained with `;`, a failed build silently reruns the previous driver.

The VM's user-mode network reaches the NAS itself, so an address the lab does not serve (the `192.168.15.1` namespace, a LAN IP) lands on the real service. Set `virtualisation.restrictNetwork = true` in `stubs.nix` and make the scenario check that it is talking to the lab's own service before trusting a result.

The bench is `flake.nix` plus three files you write from the closest example:

- **`lab.nix`** picks what boots. **Aspects mode** (`examples/backups`): `aspects = a: [ ... ]` lists only the aspects the scenario touches; Den resolves their NixOS side. **Host mode** (`examples/desktop`): `host = "beast"` boots the whole host with Home Manager; use it when the user side, the desktop or cross-aspect wiring matters. `channel` matches the host (`beast` is unstable, `nas` stable).
- **`stubs.nix`** replaces what a VM cannot have. Stand-ins only; never change what is being tested.
- **`scenario.py`** is the usability pass (NixOS test driver Python).

Use den-trace to find which aspects a feature pulls in. The bench resolves aspects with Den's internal `aspects.resolve`; when a Den bump breaks it, fix the bench and record it.

### Stand-ins that are known to work

**Never bind-mount a mock over a Coreutils executable, even in a private mount namespace.** On the NAS, `sleep`, `rm`, `uname` and `cat` resolve to the same binary. A fake `sleep` called `rm`, which ran the fake `sleep` again. A fake `uname` did the same through `cat`. Both exhausted host memory.

Check the actual command paths with `readlink -f` before mocking. Put mocks in a temporary directory first on the test's `PATH`. If the script resets `PATH` or uses absolute paths, supply explicit test paths in a disposable copy. Verify command resolution inside the test environment before running it. A mount namespace alone sets no process or memory limits.

| Missing in a VM | Stand-in |
| --- | --- |
| SOPS secrets (aspects mode) | the `sops.secrets` option stub in `examples/backups/stubs.nix`; the scenario writes `/run/secrets/<name>` with a test value. Host mode evaluates real sops and only warns |
| NAS disks and shares | tmpfs `virtualisation.fileSystems` at the same paths |
| ZFS | disable `services.sanoid` |
| NVIDIA | default kernel, `modesetting`, null the NVIDIA session variables (`examples/desktop/stubs.nix`) |
| Hyprland graphics | `-vga none -device virtio-gpu-pci`; Mesa falls back to llvmpipe |
| NFS automounts from the NAS | `systemd.automounts = mkForce [ ]`, never `systemd.mounts` (that removes `run-wrappers.mount` and breaks PAM login) |
| Login | greetd after `home-manager-codyt`, or Hyprland starts with its default config and every bind test is a lie |
| hyprlock `path = screenshot` | llvmpipe has no screencopy, so the lock screen shows only the background `color`; compare against a run of `origin/main` on the same bench, not against the host |
| A web UI to look at | add `pkgs.chromium` in `stubs.nix` and run `chromium --headless=new --screenshot` with `--host-resolver-rules` pointing the vhost at 127.0.0.1, then `copy_from_vm` |
| Web login flows (forms, redirects, cookies) | `python3.withPackages (p: [ p.selenium ])` with `pkgs.chromium` and `pkgs.chromedriver`, `--headless=new --no-sandbox --ignore-certificate-errors`; `networking.hosts."127.0.0.1"` lists the vhosts, and the ACME self-signed fallback serves TLS |
| VPN-confined apps (`vpnConfinement`) | import `inputs.vpn-confinement.nixosModules.default`, set `systemd.services.<app>.vpnConfinement.enable = mkForce false`, and add the namespace address to `lo` with a oneshot unit (`networking.interfaces.lo` does not apply it) |
| `pkgs.unstable` or repo packages (aspects mode) | `nixpkgs.overlays = [ inputs.self.overlays.default ];` in `stubs.nix`, as `modules/system/nix/nix.nix` does on the hosts |
| A VPN to prove egress | extra nodes beside `machine` (add `// import ./nodes.nix` to the bench's `nodes`): a `vpn` node running `networking.wireguard` with NAT out `eth1`, and a `web` node that echoes the client address; write test-only keys into `/run/secrets/server-wg.conf` and restart `wg.service`. Requests through the tunnel arrive from the `vpn` node's address, direct ones from the NAS's |
| Media folders on tmpfs | the tmpfs starts empty; a unit whose `ReadWritePaths` or `RequiresMountsFor` names a missing folder fails at `NAMESPACE`, so let the feature's own unit create its folders rather than seeding them in the scenario |

## The usability pass

Do Cody's tasks from the spec, the way he would: keypresses (`machine.send_key("meta_l-q")`), commands as `codyt`, a browser for web UIs. After each step, record:

- **Structured state**: `hyprctl -j clients|activeworkspace|activewindow` as `codyt`, `systemctl show`, service APIs, files.
- **The screen**: `machine.screenshot(name)`, then copy `out/*.png` back and look at it.
- **The journal** when something fails.
- **Ergonomics**: keystrokes per task, chords and reach, conflicts, waits, what was hard to find.

Confirm first that the VM runs Cody's config, not a default (for the desktop, Home Manager's Hyprland config exists before Hyprland starts). A pass on defaults proves nothing.

Each run ends in one of four outcomes:

1. **Docs, system and request agree and it feels right.** The capability works.
2. **Docs and system disagree.** The docs drifted or the system regressed.
3. **They agree but the experience is poor.** This is the finding: fix the design, not the test.
4. **The request cannot be met as asked.** Report what is missing as a candidate.

Iterate only through Nix changes in the worktree: edit, `rsync`, rebuild, rerun (about a minute for a small lab). Never fix the VM by hand; the config that passes must be the config that ships. End with a clean run of the final config.

## Hand it to Cody

When the pass succeeds and the change is one Cody will feel, offer him the running lab:

```bash
ssh nas "cd /tmp/lab/$b/bench && mkdir -p out && LAB_HOLD=/tmp/lab/$b/release QEMU_OPTS='-vnc 127.0.0.1:1' \
  nohup ./driver/bin/nixos-test-driver -o out </dev/null > run.log 2>&1 &"
ssh nas "grep -m1 'READY for Cody' /tmp/lab/$b/bench/run.log"
```

Before telling Cody it is ready, check the connection yourself from beast:

```bash
ssh -fN -L 5901:127.0.0.1:5901 nas
nix shell nixpkgs#vncdo -c vncdo -s 127.0.0.1::5901 capture /tmp/lab-vnc.png
```

Cody connects the same way, with a VNC viewer on `localhost:5901`. Untested: beast's own Hyprland may catch `SUPER` chords before the viewer does. If it does, try the viewer in fullscreen with keyboard grab, and record what worked here. The scenario's `hold_for_cody()` keeps the VM up until `ssh nas touch /tmp/lab/$b/release`, or four hours. Tell him what to try, taken from the spec.

## Record what it taught

- **The PR** gets a "Lab evidence" section: the request, the tasks, the outcome of each, screenshots that matter, and what changed between the first and the last run (dependencies, user-side surprises, stand-ins). Label it as VM evidence: declared and tried in a lab, not observed on a host.
- **deja** (mode `remember`, naming each changed feature's file): every surprise, failed attempt and stand-in a later lab will need.
- **This skill**: a new stand-in or pitfall that will recur goes into the tables above in the same PR.

Remove `/tmp/lab/<name>` on the NAS when the PR merges, and check `pgrep -a qemu` is clean after every run.
