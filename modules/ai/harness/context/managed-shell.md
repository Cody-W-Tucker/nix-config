The harness uses Bash with a baseline of the core utilities, Git, jq, ripgrep, `python3` and `node`. Each command also runs in the project's own environment on top of that: the project's `.envrc` when one applies, otherwise its flake's default dev shell. Do not assume project dependencies are installed outside that environment.

Set the shell tool's working directory to the project directory. If a command changes to another project directory, start a new tool call in that directory so its environment loads.

In a No Mistakes run, the harness skips `.envrc` but still loads the flake's default dev shell. Use the repository's documented headless check commands; do not approve or load `.envrc` in the run worktree.

For a missing one-off tool, use `nix shell nixpkgs#<package> --command <tool>` instead of installing it globally.
