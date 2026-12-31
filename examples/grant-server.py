#!/usr/bin/env python3
"""The examples' "own program at the computer": it runs a host that only one-time grants let in, and gives a grant to the app
that asks over HTTP. It stands for the channel an app has with its program already; it is not one: whoever knows the address
it prints gets in, so it listens on 127.0.0.1 only.

  grant-server.py [--port 7300] [--platform config.json] -- <the host's command>

The host's command is a program that calls yr_granted_run (libyremote service/granted.h) on its standard input and output:
YRemote's lab has one with a drawn screen (yremote-lab desk --port 7270 --key ... --dir ...). It gets --platform too.

  GET /<secret>/grant?perms=N     {"give": {...}, "platform": {...} or null}: a fresh grant for these YR_PERM_*
  GET /<secret>/grant?again=1     the grant given last, once more: it is used by then (what a refusal looks like)
"""
import argparse
import json
import secrets
import subprocess
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

LINE_MAX = 4096          # (proto/grant.h YR_GRANT_MSG_MAX)
WAIT_S = 20              # for the host's answer


class Host:
    """The host process: one ask at a time, the give of its id back."""

    def __init__(self, command):
        self.p = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        self.lock = threading.Lock()
        self.came = threading.Condition()
        self.gives = {}
        self.id = 0
        self.last = None
        threading.Thread(target=self.read, daemon=True).start()

    def read(self):
        for line in self.p.stdout:
            try:
                m = json.loads(line[:LINE_MAX])
            except ValueError:
                continue
            if m.get("msg") == "give":
                with self.came:
                    self.gives[m.get("id")] = m
                    self.came.notify_all()
        with self.came:          # (it ended)
            self.gives = None
            self.came.notify_all()

    def ask(self, perms):
        with self.lock:
            self.id += 1
            n = self.id
            self.p.stdin.write(json.dumps({"msg": "ask", "id": n, "perms": perms}).encode() + b"\n")
            self.p.stdin.flush()
            with self.came:
                self.came.wait_for(lambda: self.gives is None or n in self.gives, WAIT_S)
                if self.gives is None:
                    raise RuntimeError("the host ended")
                self.last = self.gives.pop(n, None)
            if self.last is None:
                raise RuntimeError("the host did not answer")
            return self.last


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--port", type=int, default=7300)
    ap.add_argument("--platform")
    ap.add_argument("--secret", default=None, help="the address's secret part (none: a new one)")
    ap.add_argument("host", nargs="+")
    a = ap.parse_args()
    platform = json.load(open(a.platform, encoding="utf-8")) if a.platform else None
    host = Host(a.host + (["--platform", a.platform] if a.platform else []))
    path = "/" + (a.secret or secrets.token_urlsafe(16)) + "/grant"

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self):
            u = urlsplit(self.path)
            q = parse_qs(u.query)
            if u.path != path:
                return self.send_error(404)
            try:
                give = host.last if "again" in q else host.ask(int(q.get("perms", ["1"])[0]))
                body = json.dumps({"give": give, "platform": platform}).encode()
            except (RuntimeError, ValueError, OSError) as e:
                return self.send_error(503, str(e))
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *_):
            pass

    s = ThreadingHTTPServer(("127.0.0.1", a.port), Handler)
    print(f"grants: http://127.0.0.1:{a.port}{path}", flush=True)
    threading.Thread(target=lambda: (host.p.wait(), s.shutdown()), daemon=True).start()
    try:
        s.serve_forever()
    except KeyboardInterrupt:
        pass
    host.p.terminate()
    return host.p.wait() if host.p.poll() not in (None, 0) else 0


if __name__ == "__main__":
    sys.exit(main())
