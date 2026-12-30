"""File Karakeep bookmarks into lists with Laya's classifiers.

Laya's `bookmark-route` classifier asks two independent questions about each bookmark: `route`,
the one agency service it serves (filed to that `Agency: <service>` list), and `codyos`, whether
CodyOS could borrow from it (filed to the `CodyOS: candidates` list).

Karakeep writes only ever add. A later different answer is logged in the state database,
never removed from Karakeep.

An unsure answer does not file the bookmark for that question.

The service and CodyOS lists are the user's to curate. A bookmark they added to or took out of
an Agency list goes to Laya as their `route` label: the one Agency list it is now in, or `none`
if it is in none. One in several Agency lists teaches no route until one is left. Adding it to
or taking it out of the CodyOS list labels `codyos` yes or no. The user's labelled bookmarks are
not asked again; entries triage made and the user left alone teach nothing.
"""

import argparse
import http.client
import json
import logging
import os
import socket
import sqlite3
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from collections import Counter
from contextlib import closing
from datetime import UTC, datetime
from pathlib import Path

log = logging.getLogger(__name__)

SERVICE_LIST = "Agency: {}"
CODYOS_LIST = "CodyOS: candidates"
ROUTE = "bookmark-route"
QUESTIONS = ("route", "codyos")
NONE = "none"
TEXT_LIMIT = 4000


def now():
    return datetime.now(UTC).isoformat(timespec="seconds")


class Http:
    def __init__(self, base, token=None, timeout=60):
        self.base, self.token, self.timeout = base.rstrip("/"), token, timeout

    def call(self, method, path, body=None, query=None):
        url = self.base + path + ("?" + urllib.parse.urlencode(query) if query else "")
        data = None if body is None else json.dumps(body).encode()
        headers = {"Content-Type": "application/json"}
        if self.token:
            headers["Authorization"] = f"Bearer {self.token}"
        for attempt in range(4):
            request = urllib.request.Request(
                url, data=data, method=method, headers=headers
            )
            try:
                with urllib.request.urlopen(request, timeout=self.timeout) as response:
                    raw = response.read()
                    return json.loads(raw) if raw else None
            except urllib.error.HTTPError as exc:
                if exc.code in (429, 502, 503) and attempt < 3:
                    time.sleep(5 * (attempt + 1))
                    continue
                raise


def connect(path):
    db = sqlite3.connect(path)
    db.executescript("""
        CREATE TABLE IF NOT EXISTS answers (id TEXT PRIMARY KEY, at TEXT, answers TEXT);
        CREATE TABLE IF NOT EXISTS filed (id TEXT, target TEXT, at TEXT, PRIMARY KEY (id, target));
        CREATE TABLE IF NOT EXISTS changes (id TEXT, at TEXT, question TEXT, old TEXT, new TEXT);
        CREATE TABLE IF NOT EXISTS curated (id TEXT, list TEXT, label INTEGER, at TEXT,
                                            PRIMARY KEY (id, list));
        CREATE TABLE IF NOT EXISTS routed (id TEXT PRIMARY KEY, route TEXT, at TEXT);
    """)
    return db


def state_of(bookmark):
    """The SystemOne state: the same fields the harvest ledgers were imported with."""
    content = bookmark.get("content") or {}
    kind = content.get("type")
    title = bookmark.get("title") or content.get("title") or content.get("fileName")
    state = {
        "type": kind,
        "title": title,
        "url": content.get("url"),
        "summary": bookmark.get("summary"),
    }
    if kind == "text" and content.get("text"):
        state["text"] = content["text"][:TEXT_LIMIT]
    state = {k: v for k, v in state.items() if v}
    if not (state.get("summary") or state.get("text")):
        return None
    return state


def label(answer):
    """The label from a Laya answer (a choice or a yes/no), or None when neither Vega nor the
    fallback was sure."""
    if not isinstance(answer, dict):
        return None
    if answer.get("source") == "fallback":
        return answer.get("label")
    if answer.get("source") == "vega":
        if isinstance(answer.get("choice"), str):
            return answer["choice"]
        if isinstance(answer.get("noul"), (int, float)):
            return answer["noul"] >= 0.5
    return None


def who(answer):
    """Who settled a route answer: vega, jev, unsure (Jev answered without confidence) or
    unreached (Jev was needed but busy, down or timed out)."""
    source = answer.get("source") if isinstance(answer, dict) else None
    if source == "vega":
        return "vega"
    if source == "fallback":
        return "jev"
    return (
        "unreached"
        if not isinstance(answer, dict) or answer.get("fallback") is None
        else "unsure"
    )


def answered(answers):
    """True once every current question has an answer and Jev answered every one it was needed
    for. Busy, down or timed out leaves the bookmark to be asked again; an answer Jev gave but
    was unsure of stays as it is. Answers from before a question existed are asked again."""
    route = answers.get(ROUTE, {})
    return all(isinstance(route.get(qid), dict) for qid in QUESTIONS) and not any(
        isinstance(a, dict)
        and a.get("source") == "unresolved"
        and a.get("fallback") is None
        for qs in answers.values()
        for a in qs.values()
    )


def targets(answers):
    """Lists for one bookmark's answers ({classifier: {question: answer}})."""
    asked = answers.get(ROUTE, {})
    lists = []
    route = label(asked.get("route"))
    if isinstance(route, str) and route != NONE:
        lists.append(SERVICE_LIST.format(route))
    if label(asked.get("codyos")) is True:
        lists.append(CODYOS_LIST)
    return lists


def route_lists(services):
    """Each list the user curates: the question its membership answers, and the answer."""
    lists = {SERVICE_LIST.format(s): ("route", s) for s in services}
    lists[CODYOS_LIST] = ("codyos", True)
    return lists


def gold_from_lists(members, touched, sent):
    """The user's labels to send: {bookmark: gold}, for each question whose lists the user
    touched. `route` is the one Agency list the bookmark is in, or `none` when it is in none,
    and is skipped while it is in several. `codyos` is whether it is in the CodyOS list.
    Labels already sent are skipped."""
    out = {}
    for bid, questions in touched.items():
        has = members.get(bid, {})
        gold = {}
        routes = has.get("route", set())
        if "route" in questions and len(routes) <= 1:
            gold["route"] = next(iter(routes), NONE)
        if "codyos" in questions:
            gold["codyos"] = True in has.get("codyos", set())
        if gold and sent.get(bid) != json.dumps(gold, sort_keys=True):
            out[bid] = gold
    return out


def fetch_bookmarks(karakeep, path="/api/v1/bookmarks"):
    bookmarks, cursor = [], None
    while True:
        query = {"limit": 100, "includeContent": "false"}
        if cursor:
            query["cursor"] = cursor
        page = karakeep.call("GET", path, query=query)
        bookmarks += page["bookmarks"]
        cursor = page.get("nextCursor")
        if not cursor:
            return bookmarks


class UnixConnection(http.client.HTTPConnection):
    def __init__(self, path, timeout=60):
        super().__init__("localhost", timeout=timeout)
        self.socket_path = path

    def connect(self):
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.settimeout(self.timeout)
        self.sock.connect(self.socket_path)


def send_labels(path, items):
    """Human labels to Laya's feedback socket; returns how many it saved."""
    conn = UnixConnection(path)
    try:
        conn.request(
            "POST",
            "/v1/feedback",
            json.dumps({"items": items}),
            {"Content-Type": "application/json"},
        )
        response = conn.getresponse()
        body = response.read()
        if response.status != 200:
            raise ValueError(
                f"Laya refused the labels: HTTP {response.status} {body[:200]!r}"
            )
        saved = json.loads(body)["saved"]
        if saved != len(items):
            raise ValueError(f"Laya saved {saved!r} of {len(items)} labels")
        return saved
    finally:
        conn.close()


def curate(db, filer, karakeep, lists, states, laya_socket, dry_run):
    """Send the lists' routes to Laya as labels (see the module docstring)."""
    members, touched, marks = {}, {}, []
    for name, (qid, value) in lists.items():
        if name not in filer.known():
            continue
        inside = {
            b["id"]
            for b in fetch_bookmarks(
                karakeep, f"/api/v1/lists/{filer.list_id(name)}/bookmarks"
            )
        }
        filed = {
            bid
            for (bid,) in db.execute(
                "SELECT id FROM filed WHERE target = ?", ("list:" + name,)
            )
        }
        for bid in inside:
            members.setdefault(bid, {}).setdefault(qid, set()).add(value)
        edited = (inside - filed) | (filed - inside)
        for bid in edited:
            touched.setdefault(bid, set()).add(qid)
        marks += [(bid, name, int(bid in inside), now()) for bid in edited]
    for bid, name in db.execute("SELECT id, list FROM curated"):
        if name in lists:
            touched.setdefault(bid, set()).add(lists[name][0])
    sent = dict(db.execute("SELECT id, route FROM routed"))
    labels = gold_from_lists(
        members, {b: q for b, q in touched.items() if b in states}, sent
    )
    if not labels:
        return set()
    if dry_run:
        for bid, gold in sorted(labels.items()):
            print(json.dumps({"bookmark": bid, "label": gold}))
        return set(labels)
    if not laya_socket:
        log.warning("%d list edits not sent: no Laya feedback socket", len(labels))
        return set()
    items = [
        {"classifier": ROUTE, "state": states[bid], "gold": gold}
        for bid, gold in labels.items()
    ]
    try:
        saved = send_labels(laya_socket, items)
    except (OSError, ValueError, KeyError) as exc:
        log.warning("list edits not sent to Laya; retrying next run: %s", exc)
        return None
    db.executemany(
        "INSERT OR REPLACE INTO routed VALUES (?, ?, ?)",
        [(b, json.dumps(g, sort_keys=True), now()) for b, g in labels.items()],
    )
    db.executemany("INSERT OR REPLACE INTO curated VALUES (?, ?, ?, ?)", marks)
    db.commit()
    log.info(
        "sent %d list edits to Laya as your labels (%d changed)", len(labels), saved
    )
    return set(labels)


def classify(laya, state):
    out = laya.call(
        "POST", "/v1/systemone", {"model": "laya", "classifier": ROUTE, "state": state}
    )
    return {ROUTE: out["answers"]}


def record_answers(db, bid, answers):
    old = db.execute("SELECT answers FROM answers WHERE id = ?", (bid,)).fetchone()
    if old:
        before = json.loads(old[0])
        for name, qs in answers.items():
            for qid, answer in qs.items():
                was = label(before.get(name, {}).get(qid))
                if (
                    was is not None
                    and label(answer) is not None
                    and was != label(answer)
                ):
                    db.execute(
                        "INSERT INTO changes VALUES (?, ?, ?, ?, ?)",
                        (
                            bid,
                            now(),
                            f"{name}.{qid}",
                            json.dumps(was),
                            json.dumps(label(answer)),
                        ),
                    )
    db.execute(
        "INSERT OR REPLACE INTO answers VALUES (?, ?, ?)",
        (bid, now(), json.dumps(answers)),
    )


class Filer:
    """Add-only Karakeep writes, each remembered so it is made once."""

    def __init__(self, db, karakeep, dry_run):
        self.db, self.karakeep, self.dry_run = db, karakeep, dry_run
        self.lists = None

    def known(self):
        if self.lists is None:
            self.lists = {
                l["name"]: l["id"]
                for l in self.karakeep.call("GET", "/api/v1/lists")["lists"]
            }
        return self.lists

    def ensure(self, names):
        """Every list triage files into exists, so the user can curate it before anything lands."""
        missing = [n for n in names if n not in self.known()]
        if self.dry_run:
            for name in missing:
                print(json.dumps({"create list": name}))
            return
        for name in missing:
            self.list_id(name)
        if missing:
            log.info("created lists: %s", ", ".join(missing))

    def list_id(self, name):
        if name not in self.known():
            icon = "🛠️" if name == CODYOS_LIST else "📂"
            self.lists[name] = self.karakeep.call(
                "POST", "/api/v1/lists", {"name": name, "icon": icon}
            )["id"]
        return self.lists[name]

    def file(self, bid, lists):
        done = {
            t
            for (t,) in self.db.execute(
                "SELECT target FROM filed WHERE id = ? AND target LIKE 'list:%'", (bid,)
            )
        }
        lists = [name for name in lists if "list:" + name not in done]
        if not lists:
            return
        if self.dry_run:
            print(json.dumps({"bookmark": bid, "lists": lists}))
            return
        for name in lists:
            self.karakeep.call(
                "PUT", f"/api/v1/lists/{self.list_id(name)}/bookmarks/{bid}"
            )
        self.db.executemany(
            "INSERT OR IGNORE INTO filed VALUES (?, ?, ?)",
            [(bid, "list:" + name, now()) for name in lists],
        )
        self.db.commit()


def run(args, token):
    karakeep = Http(args.karakeep_url, token)
    llama = Http(args.llama_url, timeout=300)
    db_path = Path(args.state_dir) / "state.sqlite"
    with closing(connect(db_path)) as db:
        filer = Filer(db, karakeep, args.dry_run)
        bookmarks = fetch_bookmarks(karakeep)
        states = {b["id"]: s for b in bookmarks if (s := state_of(b))}
        created = {b["id"]: b.get("createdAt", "") for b in bookmarks}
        log.info("%d bookmarks, %d ready to triage", len(bookmarks), len(states))

        lists = route_lists(args.services)
        filer.ensure(lists)
        labelled = curate(
            db, filer, karakeep, lists, states, args.laya_feedback, args.dry_run
        )

        if args.ids:
            queue = [bid for bid in args.ids if bid in states]
        else:
            seen = {
                bid
                for bid, answers in db.execute("SELECT id, answers FROM answers")
                if answered(json.loads(answers))
            }
            if labelled is not None:
                seen |= labelled
            seen |= {bid for (bid,) in db.execute("SELECT id FROM routed")}
            queue = sorted(
                (bid for bid in states if bid not in seen),
                key=created.get,
                reverse=True,
            )
        office = datetime.now().weekday() < 5 and 8 <= datetime.now().hour < 17
        limit = args.office_limit if office and not args.ids else args.limit
        failures, tally = 0, Counter()
        for bid in queue[:limit]:
            try:
                answers = classify(llama, states[bid])
            except (urllib.error.URLError, OSError, KeyError, ValueError) as exc:
                failures += 1
                log.warning("Laya could not classify %s: %s", bid, exc)
                if failures >= 3:
                    log.error("stopping after 3 failed classifications")
                    break
                continue
            failures = 0
            for qid in QUESTIONS:
                tally[qid, who(answers[ROUTE].get(qid))] += 1
            if not args.dry_run:
                record_answers(db, bid, answers)
                db.commit()
            filer.file(bid, targets(answers))
        log.info(
            "asked about %d of %d waiting bookmarks",
            sum(tally.values()) // len(QUESTIONS),
            len(queue),
        )
        for qid in QUESTIONS:
            log.info(
                "%s: vega %d, jev %d, unsure %d, unreached %d",
                qid,
                *(tally[qid, k] for k in ("vega", "jev", "unsure", "unreached")),
            )


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "--state-dir",
        default=os.environ.get("STATE_DIRECTORY", "/var/lib/karakeep-triage"),
    )
    parser.add_argument("--karakeep-url", default="http://127.0.0.1:3005")
    parser.add_argument("--llama-url", default="http://127.0.0.1:8081")
    parser.add_argument(
        "--limit", type=int, default=400, help="bookmarks to classify per run"
    )
    parser.add_argument(
        "--office-limit",
        type=int,
        default=50,
        help="bookmarks to classify per run on weekdays from 8 to 5",
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="print the Karakeep writes instead of making them; Laya is still asked",
    )
    parser.add_argument("--ids", nargs="+", help="classify only these bookmark IDs")
    parser.add_argument(
        "--services",
        nargs="*",
        default=[],
        help="service-routing question IDs; each gets an `Agency: <id>` list",
    )
    parser.add_argument(
        "--laya-feedback", help="Laya's feedback socket for the user's list edits"
    )
    args = parser.parse_args()
    logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
    credentials = os.environ.get("CREDENTIALS_DIRECTORY")
    token = (
        (Path(credentials) / "karakeep-api-key").read_text().strip()
        if credentials
        else os.environ.get("KARAKEEP_API_KEY")
    )
    if not token:
        sys.exit("no Karakeep API key")
    Path(args.state_dir).mkdir(parents=True, exist_ok=True)
    run(args, token)


if __name__ == "__main__":
    main()
