import argparse
from threading import Lock
from typing import Annotated

import torch
import uvicorn
from fastapi import FastAPI
from pydantic import BaseModel, Field
from sentence_transformers import CrossEncoder


class RerankRequest(BaseModel):
    query: str
    documents: Annotated[list[str], Field(min_length=1, max_length=40)]
    top_n: Annotated[int, Field(ge=1)] | None = None


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("model")
    parser.add_argument("--port", type=int, required=True)
    args = parser.parse_args()

    encoder = CrossEncoder(
        args.model,
        device="cuda",
        max_length=2048,
        local_files_only=True,
        model_kwargs={"torch_dtype": torch.float16},
    )
    if not torch.isfinite(
        torch.as_tensor(encoder.predict([("warmup", "warmup")]))
    ).all():
        raise RuntimeError("HS Rerank One produced a non-finite warmup score")

    app = FastAPI()
    lock = Lock()

    @app.get("/health")
    def health():
        return {"status": "ok"}

    @app.post("/v1/rerank")
    def rerank(request: RerankRequest):
        with lock:
            try:
                scores = encoder.predict(
                    [(request.query, document) for document in request.documents],
                    batch_size=4,
                    show_progress_bar=False,
                )
            finally:
                torch.cuda.empty_cache()
        results = [
            {"index": index, "relevance_score": float(score)}
            for index, score in enumerate(scores)
        ]
        results.sort(key=lambda result: result["relevance_score"], reverse=True)
        return {"results": results[: request.top_n]}

    uvicorn.run(app, host="127.0.0.1", port=args.port)


if __name__ == "__main__":
    main()
