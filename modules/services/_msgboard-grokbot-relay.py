"""Wake Grok Bot when the message board has work for agent grokbot.

Long-polls /v1/activity as grokbot, keeps the cursor in the state directory, and
POSTs a small JSON wake to the webhook. Message text never leaves this process.
"""

from __future__ import annotations

import json
import logging
import os
import signal
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

log = logging.getLogger("msgboard-grokbot-relay")

BOARD_WAIT_SECONDS = 25
BOARD_TIMEOUT_SECONDS = 40
DEBOUNCE_SECONDS = 3
WEBHOOK_HOST = "api2.cursor.sh"
WEBHOOK_TIMEOUT_SECONDS = 20
MAX_WEBHOOK_ATTEMPTS = 8
BOARD_BACKOFF_START = 1
BOARD_BACKOFF_MAX = 60
WEBHOOK_BACKOFF_START = 1
WEBHOOK_BACKOFF_MAX = 60

stop = False


def handle_stop(signum: int, _frame: object) -> None:
    global stop
    stop = True
    log.info("stopping on signal %s", signum)


def read_secret(path: str) -> str:
    value = Path(path).read_text(encoding="utf-8").strip()
    if not value:
        raise SystemExit(f"secret file {path} is empty")
    return value


def state_dir() -> Path:
    raw = os.environ.get("STATE_DIRECTORY") or "/var/lib/msgboard-grokbot-relay"
    path = Path(raw.split(":")[0])
    path.mkdir(parents=True, exist_ok=True)
    return path


def cursor_path() -> Path:
    return state_dir() / "cursor"


def load_cursor() -> int | None:
    path = cursor_path()
    if not path.exists():
        return None
    text = path.read_text(encoding="utf-8").strip()
    if not text:
        return None
    return int(text)


def save_cursor(cursor: int) -> None:
    path = cursor_path()
    tmp = path.with_suffix(".tmp")
    tmp.write_text(f"{cursor}\n", encoding="utf-8")
    tmp.replace(path)


def addressed_to_grokbot(message: dict) -> bool:
    reason = message.get("reason")
    if reason in ("mention", "dm"):
        return True
    return reason == "reply" and message.get("suggested_responder") is True


def board_headers(token: str) -> dict[str, str]:
    return {
        "Authorization": f"Bearer {token}",
        "Accept": "application/json",
    }


def poll_activity(
    board_url: str, token: str, cursor: int | None, wait: int = BOARD_WAIT_SECONDS
) -> dict:
    query = {"wait": str(wait)}
    if cursor is not None:
        query["after"] = str(cursor)
    url = f"{board_url.rstrip('/')}/v1/activity?{urllib.parse.urlencode(query)}"
    request = urllib.request.Request(url, headers=board_headers(token), method="GET")
    with urllib.request.urlopen(request, timeout=BOARD_TIMEOUT_SECONDS) as response:
        payload = json.loads(response.read().decode("utf-8"))
    if not isinstance(payload, dict):
        raise TypeError("activity response is not an object")
    return payload


def webhook_allowed(url: str) -> bool:
    parsed = urllib.parse.urlparse(url)
    return parsed.scheme == "https" and parsed.hostname == WEBHOOK_HOST


def post_webhook(url: str, secret: str, body: dict) -> None:
    data = json.dumps(body, separators=(",", ":")).encode("utf-8")
    request = urllib.request.Request(
        url,
        data=data,
        method="POST",
        headers={
            "Authorization": f"Bearer {secret}",
            "Content-Type": "application/json",
            "Accept": "application/json",
        },
    )
    with urllib.request.urlopen(request, timeout=WEBHOOK_TIMEOUT_SECONDS) as response:
        if response.status >= 300:
            raise urllib.error.HTTPError(
                url, response.status, response.reason, response.headers, None
            )


def retryable_http(error: urllib.error.HTTPError) -> bool:
    return error.code == 429 or error.code >= 500


def sleep_or_stop(seconds: float) -> None:
    deadline = time.monotonic() + seconds
    while not stop and time.monotonic() < deadline:
        time.sleep(min(0.5, deadline - time.monotonic()))


def deliver_webhook(url: str, secret: str, body: dict) -> bool:
    delay = WEBHOOK_BACKOFF_START
    for attempt in range(1, MAX_WEBHOOK_ATTEMPTS + 1):
        if stop:
            return False
        try:
            post_webhook(url, secret, body)
            log.info(
                "woke grokbot with %s message(s) from cursor %s",
                len(body["message_ids"]),
                body["cursor"],
            )
            return True
        except urllib.error.HTTPError as error:
            if retryable_http(error) and attempt < MAX_WEBHOOK_ATTEMPTS:
                log.warning(
                    "webhook returned %s on attempt %s; retrying in %ss",
                    error.code,
                    attempt,
                    delay,
                )
                sleep_or_stop(delay)
                delay = min(delay * 2, WEBHOOK_BACKOFF_MAX)
                continue
            log.error(
                "webhook failed permanently with HTTP %s; cursor stays at %s",
                error.code,
                body["cursor"],
            )
            return False
        except (urllib.error.URLError, TimeoutError, OSError) as error:
            if attempt < MAX_WEBHOOK_ATTEMPTS:
                log.warning(
                    "webhook network error on attempt %s: %s; retrying in %ss",
                    attempt,
                    error,
                    delay,
                )
                sleep_or_stop(delay)
                delay = min(delay * 2, WEBHOOK_BACKOFF_MAX)
                continue
            log.error(
                "webhook failed permanently after network errors; cursor stays at %s: %s",
                body["cursor"],
                error,
            )
            return False
    return False


def collect_ids(messages: list) -> list[int]:
    ids: list[int] = []
    for message in messages:
        if not isinstance(message, dict) or not addressed_to_grokbot(message):
            continue
        message_id = message.get("id")
        if isinstance(message_id, int) and message_id not in ids:
            ids.append(message_id)
    return ids


def run() -> int:
    logging.basicConfig(
        level=logging.INFO,
        format="%(levelname)s %(message)s",
        stream=sys.stderr,
    )
    signal.signal(signal.SIGTERM, handle_stop)
    signal.signal(signal.SIGINT, handle_stop)

    board_url = os.environ["BOARD_URL"]
    token = read_secret(os.environ["BOARD_TOKEN_FILE"])
    webhook_url = read_secret(os.environ["WEBHOOK_URL_FILE"])
    webhook_secret = read_secret(os.environ["WEBHOOK_SECRET_FILE"])
    if not webhook_allowed(webhook_url):
        log.error("webhook URL must be HTTPS on %s", WEBHOOK_HOST)
        return 1

    cursor = load_cursor()
    board_delay = BOARD_BACKOFF_START
    log.info("starting grokbot relay from cursor %s", cursor)

    while not stop:
        page_cursor = cursor
        try:
            page = poll_activity(board_url, token, cursor)
            board_delay = BOARD_BACKOFF_START
        except urllib.error.HTTPError as error:
            log.warning(
                "board returned HTTP %s; backing off %ss", error.code, board_delay
            )
            sleep_or_stop(board_delay)
            board_delay = min(board_delay * 2, BOARD_BACKOFF_MAX)
            continue
        except (
            urllib.error.URLError,
            TimeoutError,
            OSError,
            ValueError,
            json.JSONDecodeError,
        ) as error:
            log.warning("board poll failed: %s; backing off %ss", error, board_delay)
            sleep_or_stop(board_delay)
            board_delay = min(board_delay * 2, BOARD_BACKOFF_MAX)
            continue

        messages = page.get("messages") or []
        if not isinstance(messages, list):
            log.warning(
                "board activity page had no message list; backing off %ss", board_delay
            )
            sleep_or_stop(board_delay)
            board_delay = min(board_delay * 2, BOARD_BACKOFF_MAX)
            continue

        next_cursor = page.get("next_cursor")
        if not isinstance(next_cursor, int):
            log.warning(
                "board activity page had no next_cursor; backing off %ss", board_delay
            )
            sleep_or_stop(board_delay)
            board_delay = min(board_delay * 2, BOARD_BACKOFF_MAX)
            continue

        pending_ids = collect_ids(messages)
        latest_cursor = next_cursor

        if pending_ids:
            sleep_or_stop(DEBOUNCE_SECONDS)
            while not stop:
                try:
                    extra = poll_activity(board_url, token, latest_cursor, wait=0)
                except (
                    urllib.error.HTTPError,
                    urllib.error.URLError,
                    TimeoutError,
                    OSError,
                    ValueError,
                    json.JSONDecodeError,
                ) as error:
                    log.warning("board poll during debounce failed: %s", error)
                    break
                extra_messages = extra.get("messages") or []
                extra_cursor = extra.get("next_cursor")
                if not isinstance(extra_messages, list) or not isinstance(
                    extra_cursor, int
                ):
                    break
                for message_id in collect_ids(extra_messages):
                    if message_id not in pending_ids:
                        pending_ids.append(message_id)
                latest_cursor = extra_cursor
                if not extra_messages and not extra.get("has_more"):
                    break

            body = {
                "source": "msgboard",
                "message_ids": pending_ids,
                "cursor": page_cursor,
            }
            if not deliver_webhook(webhook_url, webhook_secret, body):
                log.error(
                    "not advancing cursor past %s because the grokbot webhook failed",
                    page_cursor,
                )
                sleep_or_stop(BOARD_BACKOFF_MAX)
                continue

        cursor = latest_cursor
        save_cursor(cursor)

    return 0


if __name__ == "__main__":
    raise SystemExit(run())
