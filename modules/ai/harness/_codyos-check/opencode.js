// Runs codyos-check when an OpenCode turn ends and, when it reports anything,
// sends its report back into the session. The script
// reports each unchanged failure once, so this cannot loop.
// @check@ is filled in by ../codyos-check.nix.
import { execFile } from "node:child_process"

const CHECK = "@check@"
const TURN_END = new Set([
  "session.execution.succeeded",
  "session.execution.failed",
  "session.execution.interrupted",
  "session.idle",
])

function check(directory) {
  return new Promise((resolve) => {
    execFile(CHECK, [directory], { timeout: 300_000, maxBuffer: 1 << 20 }, (error, stdout) => {
      if (error && error.code !== 1) console.error(`[codyos-check] ${error?.message || error}`)
      resolve(stdout.trim())
    })
  })
}

async function setup(ctx) {
  const running = new Set()
  const stop = new AbortController()
  const loop = (async () => {
    for await (const event of ctx.event.subscribe({ signal: stop.signal })) {
      if (!TURN_END.has(event?.type)) continue
      const sessionID = event.data?.sessionID
      if (!sessionID || running.has(sessionID)) continue
      running.add(sessionID)
      try {
        const session = await ctx.session.get({ sessionID })
        // Sub-agents report to a parent whose own turn end is checked.
        if (!session || session.parentID) continue
        if (session.location?.directory && session.location.directory !== ctx.location?.directory) continue
        const directory = session.location?.directory || ctx.location?.directory || process.cwd()
        const report = await check(directory)
        if (report) await ctx.session.prompt({ sessionID, text: report })
      } catch (error) {
        console.error(`[codyos-check] ${error?.message || error}`)
      } finally {
        running.delete(sessionID)
      }
    }
  })().catch(() => {})

  return async () => {
    stop.abort()
    await loop
  }
}

export default { id: "codyos-check", setup }
