# AI tools

Web tools around the local models and Hermes, plus CLIs on the hosts.

## Web tools

| URL | Use |
| --- | --- |
| [memory.homehub.tv](https://memory.homehub.tv) | Hindsight: browse, edit and delete memories behind [single sign-on](single-sign-on.md). Agents cannot delete memories; only this page can. |
| [langfuse.homehub.tv](https://langfuse.homehub.tv) | Langfuse: what each agent call sent and received. Shows errors for about a minute after a restart, then recovers. |
| [opencode.homehub.tv](https://opencode.homehub.tv) | OpenCode in the browser. See [AI coding tools](harness.md). |

Hindsight banks: `cody` (you, across everything; your Hermes writes here) and `jordan` (Jordan; her Hermes writes here). Banks from the retired coding-agent plugin (`codyos`, `cognitive-assistant` and others) stay readable until you delete them. Hermes saves every 5 turns, and when a conversation switches or Hermes stops. Fact extraction runs on the NAS with Qwen 3.5 9B; only reflect answers use a hosted model. Saving and searching lag while the GPU swaps models. A very long memory can fail to rerank: the reranker rejects it instead of ranking a shortened copy.

If Langfuse still shows errors after startup, check `journalctl -u docker-langfuse-web -u docker-langfuse-worker` on the NAS.

Every hour, the NAS adds deterministic scores to recent Cognitive-Assistant memory observations in Langfuse, so you can see them alongside the traces.

At 00:30 NAS time, the NAS scores Langfuse turns from the last 48 hours with the `ca-mode-radar` local classifier. Each scored turn shows the mode requested and the mode delivered: diagnosis, execution, scaffolding or support. If the NAS is off at 00:30, that night has no catch-up run. The next night still covers the last 48 hours.

Agent traces arrive with normalized tool names, using the same names as the historical Langfuse traces. A tool keeps one name in Langfuse, so `read_file` appears as `read`. `bash` and `terminal` appear as `shell`. Project pipeline waits appear as `no_mistakes`, not as shell, so pipeline time stays separate from ordinary shell time. Only requests from the NAS itself, the home network and Tailscale can submit traces to Langfuse.

## Local models

Hermes, Karakeep, Paperless-GPT, the feed curator and Hindsight use the models on the NAS at `http://nas:8081/v1` (OpenAI-compatible, no key). Dictation on beast is the exception: Hex runs locally on beast, not on the NAS (see [Speech](speech.md)). A model loads on request, so the first answer after a pause can take longer. The embedding model (`qwen3-embedding-0.6b`) and the reranker (`bge-reranker-v2-m3`, used by Hindsight search) stay loaded once loaded. They stay alongside the 4B summarization, audio, or Vega classifier models, so switching between summarization, transcription and search does not reload them. Inkling 2 Mini and OCR each make the other models unload. The [llama-swap web UI](http://nas:8081/) shows running models, and `journalctl -u llama-swap -f` shows loads and errors.

The 4B, 9B, embedding and OCR models need enough GPU memory for all their layers. If there is not enough room, they can fail to load instead of running partly on the CPU. Inkling 2 Mini can use both GPU and CPU memory.

If a multimodal GGUF rejects images with `image input is not supported`, check that the model sets its matching projector in `_models.nix`.

## Local classifiers

Send a text or JSON input (`state`) to `POST http://nas:8081/v1/systemone` with `model: "laya"`. Vega runs on the GPU in its own worker; embeddings and the reranker stay loaded alongside it. `journalctl -u laya` shows errors. Name a classifier from `modules/ai/llama-swap/_classifiers.nix` with `classifier` (optionally `questions` as a list of its question IDs), or send your own typed `questions` instead. Each answer names its `source`: `vega`, `fallback` (an OpenCode Go decision model, Jev 1.14 by default, answered for review), or `unresolved` (neither was confident). For a fallback, read `label`; the model's raw answer is under `fallback`. Questions Vega is unsure about leave the NAS unless the classifier's `teacher` is `null`.

In the llama-swap web UI, look for **Vega (Laya GPU worker)** in the running models. `laya` remains the request name for classifiers; its peer entry does not show worker residency.

The `bookmark-route` classifier reads one saved bookmark (`title`, `url`, `type`, `summary`) and asks two independent questions: `route`, the single Agency service ID or `none` it is most worth inspecting for, and `codyos`, yes or no for whether CodyOS could adopt or adapt something specific from it. Vega answers each question or sends it to Jev, and Jev's confident answers are kept as training labels.

The nightly Langfuse scores above come from the `ca-mode-radar` classifier.

To confirm labels, pipe JSON (one object, or one per line) with `classifier`, `state` and `gold` to `sudo -u laya laya-feedback` on the NAS. `--source imported` loads bulk labels that were not individually checked. A confirmed label overrides an imported one, and both override a fallback answer. Your edits to bookmark lists also become confirmed labels (see [sorted bookmarks](feeds-and-bookmarks.md#sorted-bookmarks)). Labels and learned heads stay in `/var/lib/laya`; changing a classifier's question text starts a new set. Labels are backed up. Learned heads are not, because the refit rebuilds them from the labels.

At 1 a.m. NAS time, Laya refits on the GPU. When there is enough new feedback to refit, the refit pauses local models, including classifiers, and resumes them when it finishes. The refit has a 45-minute limit. If the refit fails or does not pass validation, Laya keeps the last published classifier. See `journalctl -u laya-train` for the result.

## CLIs

| CLI | Use |
| --- | --- |
| `gws` | Gmail, Calendar, Tasks, Contacts. Example: `gws gmail +triage --query 'in:inbox'` |
| `ba` | Baku, a headless Blender for agents, on the NAS only. It comes from Baku's own installer into `~/.local/share/baku`, runs directly without `steam-run`, and Cycles renders with OptiX while EEVEE and Workbench render on Vulkan |

## Changing it

| To change | Edit |
| --- | --- |
| Local models: add, remove, tune | [`_models.nix`](../../modules/ai/llama-swap/_models.nix) |
| Local classifiers: gateway, worker, training | [`_laya.nix`](../../modules/ai/llama-swap/_laya.nix) |
| Local classifiers: engine version | the `laya-nix` pin in [`flake.nix`](../../flake.nix) |
| Which models share the card | [`llama-swap.nix`](../../modules/ai/llama-swap/llama-swap.nix) |
| Hindsight: models, banks | [`hindsight/server.nix`](../../modules/ai/hindsight/server.nix) |
| Langfuse | [`langfuse/langfuse.nix`](../../modules/ai/langfuse/langfuse.nix) |
| Langfuse collector tool-name normalization | the `cognitive-assistant` pin in [`flake.nix`](../../flake.nix) |
| `gws` skills | [`google-workspace.nix`](../../modules/ai/google-workspace.nix) |
| Baku's libraries and Vulkan driver on the NAS | [`baku.nix`](../../modules/development/baku.nix) |
