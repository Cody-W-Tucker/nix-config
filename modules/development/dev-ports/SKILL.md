---
name: dev-server
description: Start a dev server on the NAS that Cody can open from beast or his phone over Tailscale, then send him its link. Use when Cody asks for a dev server, a live preview, or a link to something you are running.
---

# Dev server

The NAS serves every port from 23000 to 23099 at `https://dev-<port>.homehub.tv`, with a valid certificate, to Cody's devices at home and on the tailnet. Nothing else needs opening: nginx on the NAS forwards each name to `127.0.0.1:<port>`.

## Steps

1. **Pick a port.** Run `dev-port`. It checks the live machine and prints a free port and its link:

   ```bash
   read -r port url < <(dev-port)
   ```

   If `dev-port` is not found, you are not on the NAS. Tell Cody these links only work for dev servers running on the NAS; do not open firewall ports instead.

2. **Start the server on that port, bound to `127.0.0.1`.** Use `127.0.0.1`, not `localhost` (which can resolve to `::1` only) or `0.0.0.0`. Where the tool supports it, make the server fail if the port is taken instead of moving to another one, so the link stays right. Astro and Next.js have no strict-port flag and move to the next free port if `$port` is taken; step 3 catches that for every tool:

   | Tool | Command |
   | --- | --- |
   | Vite | `npx vite --host 127.0.0.1 --port "$port" --strictPort` |
   | Astro | `npx astro dev --host 127.0.0.1 --port "$port"` |
   | Next.js | `npx next dev -H 127.0.0.1 -p "$port"` |
   | Static files | `python3 -m http.server "$port" --bind 127.0.0.1` |

   Run it in the background so it outlives your turn, with its output in a log file, and remember its PID (`$!`).

3. **Verify the server you started is listening on `$port`, then check it answers** before sending anything. A `curl` alone is not enough: if the port was taken in the meantime, `$port` may answer from another process while your server moved elsewhere. First confirm the log reports listening on `$port` (not another port) and that `ss -ltnp "sport = :$port"` lists a listening PID that is your started process or its child. If either shows a different port or an unrelated PID, stop the server you started, run `dev-port` again, and restart on the new port. Only then run `curl -fsS -o /dev/null "http://127.0.0.1:$port/"`; if it fails, read the log.

4. **Send Cody the link** (`$url`), and say what is running and how to stop it.

5. **Stop the server** when Cody is done with it, so the port frees up.

## What the server sees

- nginx sends `Host: localhost:<port>`, so Vite and similar tools accept the request without `allowedHosts`. The real name arrives in `X-Forwarded-Host`.
- Live reload works: websockets are forwarded.
- Next.js may block live reload from the `dev-<port>` origin; add that host to `allowedDevOrigins` in `next.config`.
- There is no login. Anyone on Cody's home network or tailnet can open the link, so do not serve secrets or credentials.
