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
  g1["GAP: nothing in lazygit or Neovim starts a review by hand"]:::gap
  you -->|"same setup on beast and the NAS"| nv
  lang -->|"web, Python, Astro and Zig support on beast only"| nv
  nv -->|"ask for a change without leaving the file"| nine
  skills -->|"available as rules"| nine
  nine -->|"runs through"| oc
  nv -->|"commit by hand"| git
  you -->|"run no-mistakes in a terminal"| gate
  git -.- g1
  g1 -.- gate
  gate -->|"validates and opens"| pr
  classDef gap stroke:#d33,stroke-width:3px,color:#d33
```

| Part | How it's set up now | Lives in |
| --- | --- | --- |
| Neovim | The same NixVim setup and keymaps on beast and the NAS, with extra language tooling on beast. | [`modules/editor/`](../../modules/editor) |
| lazygit and git | Shell `gg` and Neovim `<Leader>gg` open lazygit; git identity, aliases and rebase pull are set on both hosts. | [`modules/shell/git.nix`](../../modules/shell/git.nix) |
| No Mistakes gate | The review pipeline agents reach through `project start` and `project ship`; a hand-started run goes through the same gate. | See [Harnesses](harnesses.md) |

## Neovim

The same editor setup follows you between beast and the NAS, with extra language help at the desk.

- **What goes in:** files on either host, with Markdown prose support and an SSH-safe clipboard.
- **What comes out:** edits and leader shortcuts for finders, lazygit, Yazi and 99; which-key shows them. Language servers cover Nix, shell, Docker and Markdown everywhere, with web, Python, Astro and Zig on beast.
- **What it relies on:** if NixVim or a plugin package is missing, the editor loses its configuration or that feature.
- **What you can change:** options, plugins, formatters, language servers and keymaps.

## 99

99 asks OpenCode to make a change without leaving the buffer.

- **What goes in:** a selection or prompt, `AGENTS.md` rules and the shared skill folders.
- **What comes out:** a proposed change through the OpenCode provider; its leader shortcuts open the prompt, search and pickers, with which-key listing them.
- **What it relies on:** if OpenCode's provider or model is unavailable, 99 requests fail.
- **What you can change:** provider, model, rules folders and `AGENTS.md` files.

## Commit and review gate

Committing by hand stops short of the review gate, which starts from a terminal.

- **What goes in:** commits made in lazygit, opened by shell `gg` or Neovim `<Leader>gg`; lazygit has no custom commands.
- **What comes out:** a branch commit. Main only takes pull requests, and the required Playbook PR gate in [`.github/workflows/playbook-pr.yml`](../../.github/workflows/playbook-pr.yml) calls No Mistakes' `require-no-mistakes`; other pull requests fail.
- **What it relies on:** bare `no-mistakes` or `git push no-mistakes <branch>`; if the gate is uninitialized or the daemon stops, commits cannot get through.
- **What you can change:** git and lazygit settings; the pipeline on [Harnesses](harnesses.md).

## Gaps

| Gap | What it costs you | A way to close it |
| --- | --- | --- |
| Nothing in lazygit or Neovim starts the No Mistakes review by hand. | After a hand commit you leave the editor, remember bare `no-mistakes` and start it from a terminal. | Add a lazygit custom command through `programs.lazygit.settings.customCommands` that runs `no-mistakes` with `output: terminal`. |

`output: terminal` suspends lazygit for an interactive command, so one custom command serves shell `gg` and Neovim `<Leader>gg`. Bare `no-mistakes` attaches or opens its wizard and infers intent from recent agent transcripts; on `/etc/nixos` main the wizard would create a branch in place.
