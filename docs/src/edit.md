# Edit by hand

Neovim is the editor on both hosts, and lazygit is the commit screen from either the shell or Neovim. Main only accepts pull requests, so a hand commit still needs the No Mistakes gate.

```mermaid
flowchart LR
  you(["You"])
  nv{{"Neovim"}}
  lang["Language help"]
  nine["99"]
  oc["OpenCode"]
  git["lazygit"]
  gate["No Mistakes gate"]
  pr["Pull request"]
  skills["Skills the harnesses use"]
  you -->|"same setup on beast and the NAS"| nv
  lang -->|"web, Python, Astro and Zig support on beast only"| nv
  nv -->|"ask for a change without leaving the file"| nine
  skills -->|"available as rules"| nine
  nine -->|"runs through"| oc
  nv -->|"commit by hand"| git
  git -->|"Ctrl-N starts or watches the review"| gate
  gate -->|"validates and opens"| pr
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Neovim | The same NixVim setup and keymaps on beast and the NAS, with extra language tooling on beast. | [`modules/development/nixvim/`](../../modules/development/nixvim) |
| lazygit and git | Shell `gg` and Neovim `<Leader>gg` open lazygit, where Ctrl-N runs the review; git identity, aliases and rebase pull are set on both hosts. Lazygit never updates itself, so Nix alone changes its version. | [`modules/development/git.nix`](../../modules/development/git.nix) |
| No Mistakes gate | The review pipeline agents reach through `kata start` and `kata submit`; a hand-started run goes through the same gate. On `sprint/*` and `part/*` branches `kata` refuses, so old locked `project` instructions still apply there, though the `project` command no longer exists in CodyOS. | [`modules/development/kata.nix`](../../modules/development/kata.nix); see [Harnesses](harnesses.md) |

## Neovim

The same editor setup follows you between beast and the NAS, with extra language help at the desk.

- **What goes in:** files on either host, with Markdown prose support and an SSH-safe clipboard.
- **What comes out:** edits and leader shortcuts for finders, lazygit, Yazi and 99, listed by which-key. Language servers cover Nix, shell, Docker and Markdown everywhere, with web, Python, Astro and Zig on beast. For Nix, nib reports errors and style hints, nixd stays for option completion, duplicated nixd findings are suppressed, and Nix completion shows each name once. Nib also runs as a flake check.
- **What it relies on:** if NixVim or a plugin package is missing, the editor loses its configuration or that feature.
- **What you can change:** options, plugins, formatters, language servers and keymaps.

## 99

99 asks OpenCode to make a change without leaving the buffer.

- **What goes in:** a selection or prompt, `AGENTS.md` rules and the shared skill folders.
- **What comes out:** a proposed change through the OpenCode provider; its leader shortcuts open the prompt, search and pickers, with which-key listing them.
- **What it relies on:** if OpenCode's provider or model is unavailable, 99 requests fail.
- **What you can change:** provider, model, rules folders and `AGENTS.md` files.

## Commit and review gate

Ctrl-N starts the review from the lazygit screen you committed on, without leaving through a terminal.

- **What goes in:** commits made in lazygit, opened by shell `gg` or Neovim `<Leader>gg`; Ctrl-N runs bare `no-mistakes` in a terminal. Terminal output suspends lazygit, so one command serves both entry points.
- **What comes out:** a branch commit, then a reviewed pull request. Main only takes pull requests, gated by the required `require-no-mistakes` check. From main, the wizard creates its branch, and Ctrl-N switches the checkout back to main afterwards.
- **What it relies on:** bare `no-mistakes` attaches to a running review or opens its wizard, inferring intent from recent agent transcripts. `update` refuses a checkout that is not on main, and the nightly NAS switch skips one with uncommitted changes, unpushed commits or a branch without an upstream, so returning there matters. An uninitialized gate or stopped daemon blocks commits.
- **What you can change:** git and lazygit settings; the pipeline on [Harnesses](harnesses.md).
