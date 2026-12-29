"""Wake Grok Bot when the message board has work for agent grokbot.

Any failure exits; systemd restarts the relay, which resumes from the saved cursor.
"""

import hashlib
import hmac
import json
import os
import sys
import time
from pathlib import Path
from urllib.parse import urlsplit

import httpx
from msgboard.client import Client

WEBHOOK_HOST = "api2.cursor.sh"

cursor_file = Path(os.environ["STATE_DIRECTORY"]) / "cursor"


def credential(name: str) -> str:
    path = Path(os.environ["CREDENTIALS_DIRECTORY"]) / name
    return path.read_text().strip()


def save_cursor(cursor: int) -> None:
    temporary = cursor_file.with_suffix(".tmp")
    temporary.write_text(str(cursor))
    temporary.replace(cursor_file)


def for_grokbot(message: dict) -> bool:
    return message["reason"] in ("mention", "dm") or message["suggested_responder"]


def signature(secret: str, body: bytes) -> str:
    timestamp = int(time.time())
    signed = f"{timestamp}.".encode() + body
    digest = hmac.new(secret.encode(), signed, hashlib.sha256).hexdigest()
    return f"t={timestamp},v1={digest}"


def wake(url: str, secret: str, message_ids: list[int], cursor: int) -> None:
    body = json.dumps(
        {"source": "msgboard", "message_ids": message_ids, "cursor": cursor}
    ).encode()
    response = httpx.post(
        url,
        headers={
            "Content-Type": "application/json",
            "X-Grokbot-Signature": signature(secret, body),
        },
        content=body,
        timeout=20,
    )
    if not response.is_success:
        sys.exit(f"webhook returned {response.status_code}; cursor stays at {cursor}")
    print(f"woke grokbot for {len(message_ids)} message(s)", flush=True)


webhook_url = credential("webhook-url")
webhook_secret = credential("webhook-secret")
if not webhook_secret:
    sys.exit("webhook secret is empty")
target = urlsplit(webhook_url)
if target.scheme != "https" or target.hostname != WEBHOOK_HOST:
    sys.exit(f"webhook URL must be HTTPS on {WEBHOOK_HOST}")

with Client(os.environ["BOARD_URL"], credential("board-token")) as board:
    if not cursor_file.exists():
        save_cursor(board.activity_page(limit=1)["next_cursor"])
    cursor = int(cursor_file.read_text())
    while True:
        page = board.activity_page(cursor, wait=25)
        if any(map(for_grokbot, page["messages"])):
            time.sleep(3)
            page = board.activity_page(cursor)
            message_ids = [m["id"] for m in page["messages"] if for_grokbot(m)]
            if message_ids:
                wake(webhook_url, webhook_secret, message_ids, cursor)
        cursor = page["next_cursor"]
        save_cursor(cursor)
