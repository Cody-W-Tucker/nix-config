// Runs codyos-check at Pi's last actionable boundary and, when it finds a
// problem, adds its report and asks for one more turn. The script checks each
// unchanged state once, so this cannot loop. Aborted runs skip this event.
// @check@ is filled in by ../codyos-check.nix.
const CHECK = "@check@"

export default function (pi) {
  pi.on("agent_before_settle", async (event, ctx) => {
    const result = await pi.exec(CHECK, [ctx.cwd], { timeout: 300_000 })
    if (result.code !== 1 || !result.stdout.trim()) return
    return {
      entries: [
        ...event.entries,
        { type: "custom_message", customType: "codyos-check", content: result.stdout.trim(), display: true },
      ],
      continue: true,
    }
  })
}
