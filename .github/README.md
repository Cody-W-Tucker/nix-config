# GitHub Automation

Pull request gating, book deployment, and dependency update workflows. Uses reusable workflows from [Cody-W-Tucker/kiwari](https://github.com/Cody-W-Tucker/kiwari); see [packages/update-nix-packages/README.md](../packages/update-nix-packages/README.md) and [Updates and repair](../docs/src/system-updates.md) for the full update schedule.

| File | Purpose |
| --- | --- |
| [workflows/kiwari-pr.yml](workflows/kiwari-pr.yml) | `Require No Mistakes` / `Kiwari PR gate` — Kiwari owns GitHub PR enforcement (verifying the PR passed No Mistakes), while `kata` handles branch delivery and `no-mistakes` runs the local pipeline |
| [workflows/renovate.yml](workflows/renovate.yml) | Monthly and manual Renovate runs opening draft PRs for container images and scoped npm packages in `modules/**/*.nix` (configured in [renovate.json](../renovate.json)) |
| [workflows/docs.yml](workflows/docs.yml) | Builds and publishes `docs/` to GitHub Pages on pushes to `main` |
| [dependabot.yml](dependabot.yml) | Monthly Dependabot updates for GitHub Actions in `.github/workflows/*.yml` |
