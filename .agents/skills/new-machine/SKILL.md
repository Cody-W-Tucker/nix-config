---
name: new-machine
description: Guide the user through provisioning and joining a new NixOS machine to CodyOS as a Den host, including installer bootstrap, secrets enrollment, first build, and Syncthing/Tailscale joining.
---

# Installing a new machine

A new machine joins CodyOS as a Den host: a host file and hardware file in `modules/hosts/`, plus an age recipient in the private `nixos-secrets` repository.

## 1. Bootstrap from the installer

1. Boot the NixOS installer, partition and mount disks.
2. Edit `/mnt/etc/nixos/configuration.nix` just enough to join: enable SSH, install Git and Kitty (for clipboard over SSH), and set the hostname.
3. Install and reboot.
4. From beast, run `ssh-copy-id <host>`, then connect.

## 2. Declare the host

1. On the new machine, move `/etc/nixos` aside to `/etc/nixos-aside` and clone `nix-config` to `/etc/nixos`.
2. Copy hardware configuration from `/etc/nixos-aside` to `modules/hosts/_<host>-hardware.nix`.
3. Create `modules/hosts/<host>.nix` modeled on `modules/hosts/beast.nix` or `modules/hosts/nas.nix` with `den.hosts.x86_64-linux.<host>` (`channel`, `users.codyt = { }`, `lan`, `tailscale`) and `den.aspects.<host>` (`provides.to-users.homeManager.home.stateVersion`, `nixos` importing hardware and setting `networking.hostName` and `system.stateVersion`).
4. List the purposes the machine serves in `den.aspects.<host>.includes`, as `beast.nix` and `nas.nix` do.
5. Deliver the change through Kata from an existing machine; once merged, the user runs `update` and pulls on the new machine.

## 3. Give it access to secrets

1. On the new machine, print its SSH host key age recipient:

   ```bash
   nix shell nixpkgs#ssh-to-age --command sh -c 'ssh-to-age < /etc/ssh/ssh_host_ed25519_key.pub'
   ```

2. The user adds the recipient to `.sops.yaml` in `nixos-secrets`, runs `sops updatekeys` on each file the host reads, adds host-only secrets, and commits/pushes `nixos-secrets`.
3. Update the `nixos-secrets` lock (`nix flake update nixos-secrets`) and deliver the change through Kata; once merged, the user runs `update` and pulls on the new machine.

## 4. First build

The flake fetches the private `nixos-secrets` repository. Before first activation, the host has no SOPS GitHub token, so pass a fine-grained read-only token once:

```bash
read -s GITHUB_TOKEN
sudo nixos-rebuild switch --flake /etc/nixos#<host> \
  --option access-tokens "github.com=$GITHUB_TOKEN"
unset GITHUB_TOKEN
```

After this activation, `update` works without a token.

## 5. Join the rest of the system

1. Run `sudo tailscale up` and record its Tailscale address in `modules/hosts/<host>.nix`.
2. Run `gh auth login` and `deja embed`.
3. To sync `home/codyt`, add the Syncthing device ID in `modules/system/syncthing.nix`.
4. To include the host in nightly cache builds and `nixd` completion, add it to `modules/system/nix/nightly-build.nix` and `modules/development/nixvim/lsp.nix`.
