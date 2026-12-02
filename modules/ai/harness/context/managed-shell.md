The harness uses Bash and provides `python3`, `node`, and standard CLI tools. Do not assume project dependencies are installed.

Set the shell tool's working directory to the project directory. In a regular session, the harness loads its `.envrc` automatically before running each command. If a command changes to another project directory, use `direnv exec . <command>` there or start a new tool call in that directory.

In a No Mistakes run, the harness starts with its baseline tools and does not load `.envrc`. Use the repository's documented headless check commands for project-specific tools; do not approve or load `.envrc` in the run worktree.

For a missing one-off tool with no project environment, use `nix shell nixpkgs#<package> --command <tool>` instead of installing it globally.
