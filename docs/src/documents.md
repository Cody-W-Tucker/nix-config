# Documents (Paperless)

Paper and PDFs go into Paperless on the NAS, at [paperless.homehub.tv](https://paperless.homehub.tv). Two ways lead in: the scanner button on beast, or a file copied into the consume directory over NFS.

## Scan

You place the pages in the iX500 on beast and press the scanner button. Both sides of every page scan, crop to the paper with a small margin, and join into one PDF. It appears in Paperless about a minute later. When the NAS stays unreachable, scans wait on beast and arrive once it returns.

## Drop a file

You copy a PDF or Office file into `nas:/var/lib/paperless/consume` over NFS from any LAN machine, with no password. Paperless picks it up within seconds. Folders become tags, so a file under `Taxes/2025/` carries the tags `Taxes` and `2025`.

```mermaid
flowchart LR
    scan["Scanner button (beast)"] --> held["Held on beast"]
    held -- "about every minute" --> consume["Consume directory (NAS)"]
    drop["File copied over NFS"] --> consume
    consume --> paperless["Paperless"]
```

## Find and edit

You open [paperless.homehub.tv](https://paperless.homehub.tv) behind [single sign-on](single-sign-on.md) to search, read, and edit. The upload limit is 100 MB.

## AI help (Paperless-GPT)

You open [paperless-gpt.homehub.tv](https://paperless-gpt.homehub.tv) and pick documents. It changes no other document. You review each suggestion before it writes back to Paperless. It generates no tags or document types.

| Action | Done by (on the NAS) |
| --- | --- |
| Read text out of a poor scan again (AI OCR) | `glm-ocr-f16` |
| Suggest a title | `qwen-3.5-9b` |

## Changing it

| To change | Edit |
| --- | --- |
| Paperless, the share, the scanner | [`paperless.nix`](../../modules/documents/paperless.nix) |
| Paperless-GPT | [`paperless-gpt.nix`](../../modules/documents/paperless-gpt.nix) |
