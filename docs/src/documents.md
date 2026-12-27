# Scanning and documents (Paperless)

Paper and PDFs go into Paperless on the NAS at [paperless.homehub.tv](https://paperless.homehub.tv). Documents arrive either from the scanner button on beast or by copying files into the consume folder over NFS.

## Scan

Load pages into the iX500 on beast and press its button. Both sides scan, crop cleanly and combine into one PDF that appears in Paperless about a minute later. If the NAS is unreachable, scans wait safely on beast and arrive once it returns.

## Drop a file

Copy any PDF or Office file into `nas:/var/lib/paperless/consume` over NFS from any LAN machine with no password. Paperless imports it within seconds. Subfolders become tags automatically, so a file placed in `Taxes/2025/` gets the tags `Taxes` and `2025`.

```mermaid
flowchart LR
    scan["Scanner button (beast)"] --> held["Held on beast"]
    held -- "about every minute" --> consume["Consume directory (NAS)"]
    drop["File copied over NFS"] --> consume
    consume --> paperless["Paperless"]
```

## Find, edit and AI help

Open [paperless.homehub.tv](https://paperless.homehub.tv) behind [single sign-on](web-apps.md#signing-in-single-sign-on) to search, read and edit (uploads up to 100 MB). Both Cody's and Jordan's [Hermes](hermes.md) can also search and read Paperless documents directly through the `paperless` MCP server.

For poor scans or title suggestions, open [paperless-gpt.homehub.tv](https://paperless-gpt.homehub.tv) and pick specific documents. It runs local AI OCR and title suggestions on the NAS, changes nothing automatically, and waits for you to review every suggestion before saving back to Paperless.

## How it's built

- [Paperless, NFS consume share and scanner](../../modules/documents/paperless.nix)
- [Paperless-GPT local AI helper](../../modules/documents/paperless-gpt.nix)
- [Office document extraction (Tika)](../../modules/documents/tika.nix)
- [Hermes Paperless MCP wiring](../../modules/agents/_hermes-cody/context.nix)
