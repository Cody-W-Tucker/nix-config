# Hosts

A host file holds the list of purposes the machine serves and its machine facts: hostname, disks, network identity, hardware imports, state versions, and `codyos.*` settings. List purposes only, never a single feature; features join a purpose from their own files (see `../AGENTS.md`).

- Do not implement a service inline. When a second host needs host logic, move it into an aspect.
- Use `provides.to-users` here only for machine-local user settings such as `home.stateVersion`.
