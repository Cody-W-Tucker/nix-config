# Hermes

Hermes starts when the NAS boots and runs as its own system user. On beast, use [the Waybar voice button](speech.md#talking-to-hermes) for a spoken conversation.

## Open the Webapp

Join Tailscale and open [the Hermes Webapp](http://nas:9119). Hermes saves and recalls memories in the `cody` bank. Open [Hindsight](ai-tools.md) to browse them.

When Hermes Desktop is connected to the NAS, the microphone button sends audio to Hermes on the NAS for transcription. The desktop does not have to connect to the speech service separately.

Cron results and cross-platform messages go to the `#hermes-home` Discord channel and your Telegram DM. These home channels are set in Nix; `/sethome` does not last past the next activation.

## Apply a configuration change

Make changes to Nix-managed settings in Nix. Activation restores those settings and preserves settings Hermes manages, including skill toggles. Check the service on the NAS with `systemctl status hermes-agent` and its log with `journalctl -u hermes-agent`.

If you remove a key from Nix, remove it from the live configuration too. Activation does not delete keys omitted from Nix.

After rotating a Hermes secret and applying the new configuration, restart Hermes if needed: `sudo systemctl restart hermes-agent`.

## What Hermes helps with

Ask Hermes about personal and business work: meetings, commitments, correspondence, client context, and the household.

Hermes does not edit software or infrastructure repositories, and does not start or dispatch coding work. When a request needs a software change, Hermes clarifies the need and gives a short brief to carry into a coding session.

## What Hermes can reach

Hermes uses QMD to search your indexed notes; your home directory is not mounted in its terminal. The terminal reaches your services, the LAN, the tailnet and the internet. SSH on port 22 and the Starlink router and dish management stay blocked.

Ask Hermes about unread feed articles from [Miniflux](feeds-and-bookmarks.md). Name a feed or ask for recent unread items.

Put an EPUB in its workspace and ask Hermes to add it to your [books](media.md). Hermes puts the book on the Reading shelf, so it syncs to your Kobo. If the book is already in the library, Hermes reports it as a duplicate and adds nothing.

Ask Hermes about [Home Assistant](web-apps.md) by area and device. Name the room first, for example "kitchen motion sensor". Hermes searches for the matching entity and lists candidates before acting.

Once Google Workspace is authorized, ask Hermes to triage your inbox, reply to a message or add an event. Put attachments in its workspace. In the private secrets repo, open `sops edit secrets/hermes-gws.yaml`. Add the JSON from `gws auth export --unmasked` as a YAML block string under `oauth: |-`, indenting every JSON line by two spaces. Use a `gws` login with only the scopes you want Hermes to have, and keep the export out of terminal output and chat. Follow [the secret update steps](secrets.md#add-or-change-a-secret) to publish the encrypted file and update the NAS's lock. A login on your own account does not sign Hermes in.

The long-lived credential stays outside Hermes. `gws` in the terminal uses a short-lived access token; any command in that terminal can read it while it is valid. If `gws` reports no access token and `systemctl status hermes-gws-token.timer` says the unit is missing, finish enrollment above. If the timer exists, check `journalctl -u hermes-gws-token` for refresh errors.

To check Gmail access without sending anything, ask Hermes to run `gws gmail users labels list --params '{"userId":"me"}'` in its terminal. A successful token refresh alone does not verify that the terminal can use Gmail.

### Take notes in a Google Meet

Ask Hermes to attend a specific Google Meet as a visible, muted note-taker. Tell every participant before it joins, and proceed only with their agreement. Hermes reads the meeting live captions. It does not record audio, and it does not join meetings on its own.

For a first try, host a test meeting with consenting participants and ask Hermes to join that meeting. Hermes joins only when you ask it in a chat. A schedule or another app cannot send it to a meeting.

Caption text comes from Google Meet, and Hermes handles it as part of that chat. Treat meeting text as visible to Google and to the model serving the chat.

## Track commitments and clients

Ask Hermes to remember a commitment, then ask what you owe and when. Ask Hermes to keep notes on a client or project, then ask for its current state. Hermes does not remind you on its own; ask for the list. These lists live only in Hermes; the coding tools cannot see them.

## Manage skills

Enter `/skills` in a chat. Install and enable skills in Hermes; a CodyOS update does not reinstall them.

To start the default profile with only CodyOS tool skills, use the starter files after the NAS update. Stop Hermes before moving its skill library. This keeps a copy of the old library and leaves chats, memory, and named profiles alone. Scheduled jobs that reference an archived skill need that skill restored before they can use it again.

```bash
sudo systemctl stop hermes-agent
sudo -u hermes bash -eu -c '
  cd /var/lib/hermes/.hermes
  for pack in cli deja google-workspace homelab reading; do
    test -d "/etc/hermes/starter-skills/$pack"
  done
  archive=$(mktemp -d ./skills-backup.XXXXXXXX)
  install -d -m 2770 "$archive/starter"
  cp -rL --no-preserve=mode,ownership /etc/hermes/starter-skills/*/. "$archive/starter/"
  if [ -d skills ]; then mv -- skills "$archive/"; fi
  mv -- "$archive/starter" skills
  touch .no-bundled-skills
'
```

If the copy succeeds, start `hermes-agent` again. Enter `/skills` in a chat to check the starter list. Hermes can also include its own essential skills.

## Changing it

| To change | Edit |
| --- | --- |
| Service, secrets, firewall, backups | [`hermes-agent.nix`](../../modules/ai/hermes-agent/hermes-agent.nix) |
| Models, per-platform tool access, channels, voice | [`settings.nix`](../../modules/ai/hermes-agent/settings.nix) |
| Plugins | [`plugins.nix`](../../modules/ai/hermes-agent/plugins.nix) |
| Egress policy and hidden paths | [`egress.nix`](../../modules/ai/hermes-agent/egress.nix) |
| Services, files and web apps Hermes knows | [`homelab.nix`](../../modules/ai/hermes-agent/homelab.nix) |
| Role instructions, MCP tools, note and session search | [`context.nix`](../../modules/ai/hermes-agent/context.nix) |
| Feeds, EPUB import, Reading shelf | [`reading.nix`](../../modules/ai/hermes-agent/reading.nix) |
| Google Workspace token refresh | [`_gws-token/`](../../modules/ai/_gws-token) |
