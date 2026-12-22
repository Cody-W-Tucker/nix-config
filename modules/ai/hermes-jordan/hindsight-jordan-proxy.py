import http.client
import json
import posixpath
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, quote, unquote, urlsplit


def body_banks(value):
    if isinstance(value, dict):
        for key, item in value.items():
            if key in ("bank_id", "bankId") and isinstance(item, str):
                yield item
            elif key in ("bank_ids", "bankIds") and isinstance(item, list):
                for entry in item:
                    if isinstance(entry, str):
                        yield entry
            yield from body_banks(item)
    elif isinstance(value, list):
        for item in value:
            yield from body_banks(item)


class Handler(BaseHTTPRequestHandler):
    bank = "jordan"
    upstream_port = 8888
    max_body = 64 * 1024 * 1024

    def log_message(self, fmt, *args):
        sys.stderr.write("%s %s\n" % (self.address_string(), fmt % args))

    def _reply(self, status, body):
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def _forbidden(self):
        self._reply(403, b'{"detail":"bank not allowed"}')

    def _normalized_path(self, raw_path):
        path = raw_path
        for _ in range(3):
            decoded = unquote(path)
            if decoded == path:
                break
            path = decoded
        if "\\" in path or any(ord(char) < 32 for char in path):
            return None
        normalized = posixpath.normpath("/" + path.lstrip("/"))
        return normalized

    def _allowed(self, path):
        if path in ("/v1/version", "/version", "/health"):
            return self.command in ("GET", "HEAD")
        prefix = f"/v1/default/banks/{self.bank}"
        return path == prefix or path.startswith(prefix + "/")

    def _handle(self):
        split = urlsplit(self.path)
        if split.scheme or split.netloc:
            return self._forbidden()
        path = self._normalized_path(split.path)
        if path is None or not self._allowed(path):
            return self._forbidden()
        query = parse_qs(split.query, keep_blank_values=True)
        for key in ("bank_id", "bankId"):
            if any(value != self.bank for value in query.get(key, [])):
                return self._forbidden()
        for key in ("bank_ids", "bankIds"):
            if any(value != self.bank for values in query.values() for value in values if key in query):
                return self._forbidden()
        length = int(self.headers.get("Content-Length") or 0)
        if length < 0 or length > self.max_body:
            return self._reply(413, b'{"detail":"body too large"}')
        body = self.rfile.read(length) if length else b""
        if body:
            try:
                parsed = json.loads(body)
            except ValueError:
                parsed = None
            if parsed is not None and any(bank != self.bank for bank in body_banks(parsed)):
                return self._forbidden()
        forward_path = "/".join(quote(segment, safe="") for segment in path.split("/"))
        if split.query:
            forward_path += "?" + split.query
        headers = {
            key: value
            for key, value in self.headers.items()
            if key.lower() not in ("host", "content-length", "connection", "proxy-connection")
        }
        headers["Host"] = f"127.0.0.1:{self.upstream_port}"
        if body:
            headers["Content-Length"] = str(len(body))
        try:
            conn = http.client.HTTPConnection("127.0.0.1", self.upstream_port, timeout=120)
            conn.request(self.command, forward_path, body=body or None, headers=headers)
            response = conn.getresponse()
            data = response.read()
            status = response.status
            response_headers = [
                (key, value)
                for key, value in response.getheaders()
                if key.lower() not in ("transfer-encoding", "content-length", "connection")
            ]
            conn.close()
        except OSError:
            return self._reply(502, b'{"detail":"upstream unavailable"}')
        self.send_response(status)
        for key, value in response_headers:
            self.send_header(key, value)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(data)

    do_GET = _handle
    do_POST = _handle
    do_PUT = _handle
    do_PATCH = _handle
    do_DELETE = _handle
    do_HEAD = _handle
    do_OPTIONS = _handle


def main():
    port = int(sys.argv[1])
    Handler.upstream_port = int(sys.argv[2])
    Handler.bank = sys.argv[3]
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()


if __name__ == "__main__":
    main()
