import html
import http.cookiejar
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

CALIBRE_WEB = os.environ["CALIBRE_WEB_URL"].rstrip("/")
USERNAME = os.environ["CALIBRE_WEB_USERNAME"]
SHELF_NAME = os.environ["READING_SHELF_NAME"]
LISTEN_PORT = int(os.environ["LISTEN_PORT"])
PASSWORD = (
    (Path(os.environ["CREDENTIALS_DIRECTORY"]) / "password").read_text().rstrip("\n")
)

CSRF_INPUT = re.compile(r'name="csrf_token" value="([^"]+)"')
SIDEBAR_SHELF = re.compile(
    r'<a href="[^"]*/shelf/(\d+)"><span class="glyphicon glyphicon-list shelf"></span>\s*(.*?)\s*<span class="badge'
)


class ShelfError(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status


class KeepRedirects(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise urllib.error.HTTPError(req.full_url, code, msg, headers, fp)


cookies = http.cookiejar.CookieJar()
calibre_web = urllib.request.build_opener(
    urllib.request.ProxyHandler({}),
    urllib.request.HTTPCookieProcessor(cookies),
    KeepRedirects(),
)


def request(path, data=None, headers=None):
    req = urllib.request.Request(CALIBRE_WEB + path, data=data, headers=headers or {})
    try:
        with calibre_web.open(req, timeout=30) as response:
            return (
                response.status,
                response.headers,
                response.read().decode(errors="replace"),
            )
    except urllib.error.HTTPError as error:
        return error.code, error.headers, error.read().decode(errors="replace")
    except OSError as error:
        raise ShelfError(502, f"Calibre-Web is unreachable: {error}") from error


def csrf_token(page):
    match = CSRF_INPUT.search(page)
    if not match:
        raise ShelfError(502, "Calibre-Web page has no CSRF token")
    return html.unescape(match.group(1))


def log_in():
    cookies.clear()
    status, _, page = request("/login")
    if status != 200:
        raise ShelfError(502, f"Calibre-Web login page returned {status}")
    form = urllib.parse.urlencode(
        {
            "username": USERNAME,
            "password": PASSWORD,
            "remember_me": "on",
            "next": "/",
            "csrf_token": csrf_token(page),
        }
    ).encode()
    status, _, _ = request(
        "/login", form, {"Content-Type": "application/x-www-form-urlencoded"}
    )
    if status != 302:
        raise ShelfError(502, f"Calibre-Web login as the shelf owner failed ({status})")


def book_page(book_id, may_log_in=True):
    status, headers, page = request(f"/book/{book_id}")
    signed_in = status == 200 and 'id="logout"' in page
    needs_login = (
        (status == 200 and not signed_in)
        or status in (401, 403)
        or "/login" in headers.get("Location", "")
    )
    if signed_in:
        return page
    if needs_login and may_log_in:
        log_in()
        return book_page(book_id, may_log_in=False)
    if needs_login:
        raise ShelfError(502, "Calibre-Web did not accept the shelf owner's session")
    if status in (302, 404):
        raise ShelfError(404, f"Calibre has no book with ID {book_id}")
    raise ShelfError(502, f"Calibre-Web book page returned {status}")


def reading_shelf_id(page):
    matches = {
        int(shelf_id)
        for shelf_id, name in SIDEBAR_SHELF.findall(page)
        if html.unescape(name) == SHELF_NAME
    }
    if len(matches) != 1:
        raise ShelfError(
            502,
            f"Expected one private shelf named {SHELF_NAME!r}, found {len(matches)}",
        )
    return matches.pop()


def on_shelf(page, shelf_id, book_id):
    return f'data-href="/shelf/remove/{shelf_id}/{book_id}"' in page


def shelve(book_id):
    page = book_page(book_id)
    shelf_id = reading_shelf_id(page)
    if not on_shelf(page, shelf_id, book_id):
        status, _, body = request(
            f"/shelf/add/{shelf_id}/{book_id}",
            b"",
            {"X-Requested-With": "XMLHttpRequest", "X-CSRFToken": csrf_token(page)},
        )
        if status != 204 and "already part of the shelf" not in body:
            raise ShelfError(
                502, f"Calibre-Web refused to shelve the book ({status}): {body[:200]}"
            )
        page = book_page(book_id)
    if not on_shelf(page, shelf_id, book_id):
        raise ShelfError(
            502, "Calibre-Web did not show the book on the shelf afterwards"
        )
    return {"book_id": book_id, "shelf": SHELF_NAME, "on_shelf": True}


def requested_book_id(body):
    try:
        request_body = json.loads(body)
    except ValueError as error:
        raise ShelfError(400, 'Send JSON like {"book_id": 123}') from error
    if not isinstance(request_body, dict) or set(request_body) != {"book_id"}:
        raise ShelfError(400, 'Send only {"book_id": 123}')
    book_id = request_body["book_id"]
    if not isinstance(book_id, int) or isinstance(book_id, bool) or book_id < 1:
        raise ShelfError(400, "book_id must be a positive integer")
    return book_id


class Handler(BaseHTTPRequestHandler):
    def reply(self, status, body):
        payload = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    def do_POST(self):
        try:
            try:
                length = int(self.headers.get("Content-Length") or 0)
            except ValueError as error:
                raise ShelfError(400, "Send a valid Content-Length") from error
            if length < 0:
                raise ShelfError(400, "Send a valid Content-Length")
            if length > 4096:
                raise ShelfError(413, "Request body too large")
            self.reply(200, shelve(requested_book_id(self.rfile.read(length))))
        except ShelfError as error:
            self.log_error("%s", error)
            self.reply(error.status, {"error": str(error), "on_shelf": False})

    def log_message(self, format, *args):
        sys.stderr.write(format % args + "\n")


HTTPServer(("127.0.0.1", LISTEN_PORT), Handler).serve_forever()
