# Secrets

Secret values live encrypted in the private `nixos-secrets` repository, a locked flake input of this repo. Each host decrypts, at switch time, only the secrets that its included aspects declare.

## Add or change a secret

You edit the file with `sops` in your `nixos-secrets` checkout, then commit and push it yourself. Agents never touch that step. You tell an agent once the secret is pushed, and it updates the `nixos-secrets` lock and commits it. Until then the pushed value reaches no host. Until [Building and updating](getting-started.md) runs, the locked value changes nothing live. For a new secret the agent also declares it in the file of the service that uses it under a quoted name. Files that mix secrets and settings use `sops.templates`.

## Add a host

A new host decrypts only after its SSH host key becomes a recipient. Its first build also needs a GitHub token passed by hand, because the token that fetches the private inputs is itself a secret. See [Installing a new machine](new-machine.md#3-give-it-access-to-secrets). GitHub Actions uses the `NIX_SECRETS_READ` repository secret for the same access.

## Changing it

| To change | Edit |
| --- | --- |
| sops-nix setup on every host | [`secrets.nix`](../../modules/secrets.nix) |
| A service's secrets | That service's own file. Multi-value example: [`hermes-agent.nix`](../../modules/ai/hermes-agent/hermes-agent.nix) |
