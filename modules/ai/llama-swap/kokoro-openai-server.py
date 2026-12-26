import argparse
import io
import wave
from contextlib import asynccontextmanager
from pathlib import Path

import numpy as np
import torch
from fastapi import FastAPI, HTTPException
from fastapi.responses import Response
from kokoro import KPipeline
from pydantic import BaseModel

OPENAI_TO_KOKORO_VOICE = {
    "alloy": "af_alloy",
    "echo": "am_adam",
    "fable": "af_bella",
    "onyx": "am_michael",
    "nova": "af_heart",
    "shimmer": "af_sky",
    "coral": "af_heart",
}


def _normalize_voice(v: str | None) -> str:
    if not v:
        return v or ""
    parts = []
    for part in v.split(","):
        part = part.strip().lower().removesuffix(".pt")
        parts.append(OPENAI_TO_KOKORO_VOICE.get(part, part))
    return ",".join(parts)


def _shipped_voices(voices_dir: str | None) -> dict[str, str]:
    if not voices_dir:
        return {}
    return {p.stem: str(p) for p in Path(voices_dir).glob("*.pt") if p.is_file()}


def _audio_to_wav_bytes(audio: np.ndarray, sample_rate: int = 24000) -> bytes:
    audio = np.asarray(audio, dtype=np.float32)
    if audio.ndim != 1:
        audio = np.squeeze(audio)
    audio = np.clip(audio, -1.0, 1.0)
    pcm16 = (audio * 32767.0).astype(np.int16)

    buf = io.BytesIO()
    with wave.open(buf, "wb") as wav_file:
        wav_file.setnchannels(1)
        wav_file.setsampwidth(2)
        wav_file.setframerate(sample_rate)
        wav_file.writeframes(pcm16.tobytes())
    return buf.getvalue()


class SpeechRequest(BaseModel):
    model: str | None = None
    input: str
    voice: str | None = None
    speed: float = 1.0
    response_format: str | None = "wav"


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="OpenAI-compatible Kokoro TTS server")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, required=True)
    parser.add_argument("--model-id", required=True)
    parser.add_argument(
        "--lang-code",
        default="a",
        help="Kokoro language code (a=American, b=British, etc.)",
    )
    parser.add_argument("--repo-id", default="hexgrad/Kokoro-82M")
    parser.add_argument("--default-voice", default="af_heart")
    parser.add_argument(
        "--voices-dir",
        default=None,
        help="Directory of pre-fetched <voice>.pt files (e.g. from pkgs.kokoro) for fully offline use",
    )
    parser.add_argument(
        "--model-path",
        default=None,
        help="Path to pre-fetched kokoro-v1_0.pth (or equivalent) from pkgs.kokoro",
    )
    parser.add_argument(
        "--config-path",
        default=None,
        help="Path to pre-fetched config.json from pkgs.kokoro",
    )
    return parser


def create_app(args: argparse.Namespace) -> FastAPI:
    @asynccontextmanager
    async def lifespan(app: FastAPI):
        repo_id = args.repo_id

        if not torch.cuda.is_available():
            raise RuntimeError("Kokoro requires CUDA")

        kmodel = None
        if args.model_path and args.config_path:
            from kokoro.model import KModel

            kmodel = (
                KModel(
                    repo_id=repo_id,
                    config=args.config_path,
                    model=args.model_path,
                    disable_complex=True,
                )
                .to("cuda")
                .eval()
            )

        app.state.pipeline = KPipeline(
            lang_code=args.lang_code,
            repo_id=repo_id,
            model=kmodel or True,
            device="cuda",
        )
        app.state.model_id = args.model_id
        app.state.default_voice = args.default_voice
        app.state.voices = _shipped_voices(args.voices_dir)
        yield

    app = FastAPI(lifespan=lifespan)

    @app.get("/")
    @app.get("/health")
    @app.get("/v1/health")
    async def health():
        return {"status": "ok"}

    @app.get("/models")
    @app.get("/v1/models")
    async def models():
        return {
            "object": "list",
            "data": [
                {
                    "id": app.state.model_id,
                    "object": "model",
                    "owned_by": "local",
                }
            ],
        }

    @app.get("/audio/voices")
    @app.get("/v1/audio/voices")
    async def voices():
        if app.state.voices:
            return {
                "object": "list",
                "data": [
                    {"id": n, "object": "voice"} for n in sorted(app.state.voices)
                ],
            }
        dv = getattr(app.state, "default_voice", None)
        return {
            "object": "list",
            "data": ([{"id": dv, "object": "voice"}] if dv else []),
        }

    @app.post("/audio/speech")
    @app.post("/v1/audio/speech")
    async def speech(payload: SpeechRequest):
        text = (payload.input or "").strip()
        if not text:
            raise HTTPException(status_code=400, detail="Missing input text")

        voice = _normalize_voice(payload.voice or app.state.default_voice)
        voice = ",".join(app.state.voices.get(v, v) for v in voice.split(","))
        speed = float(payload.speed) if payload.speed else 1.0

        try:
            generator = app.state.pipeline(text, voice=voice, speed=speed)
            chunks = []
            for _gs, _ps, audio in generator:
                if audio is not None:
                    chunks.append(np.asarray(audio).squeeze())
            if not chunks:
                raise HTTPException(status_code=500, detail="No audio generated")
            audio = np.concatenate(chunks) if len(chunks) > 1 else chunks[0]
        except Exception as e:
            raise HTTPException(
                status_code=500, detail=f"Kokoro generation failed: {e}"
            ) from e

        return Response(content=_audio_to_wav_bytes(audio), media_type="audio/wav")

    return app


def main():
    args = build_parser().parse_args()
    import uvicorn

    uvicorn.run(create_app(args), host=args.host, port=args.port, log_level="info")


if __name__ == "__main__":
    main()
