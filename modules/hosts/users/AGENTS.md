# User profiles

`codyt.nix` is the `codyt` user aspect: the account and the Home Manager profile. The editor is in `modules/development/nixvim/`, coding agents in `modules/ai/coding-agents/`, and shell, git and CLI tools in `modules/development/`.

- A user setting for every host goes in an aspect here that `codyt.nix` includes. A whole feature joins a purpose from its own file instead.
- Host-specific user settings come from the owning feature's `provides.to-users.homeManager` (`desktop`, `opencode.remote`). Each GUI app has its own file in `modules/desktop/`.
- `inputs` comes from `extraSpecialArgs` in `home-manager.nix`.
- A new user is a new aspect, not a special case of Cody's paths.
