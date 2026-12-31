#!/usr/bin/env python3
"""Checks what the server engine's sessions do behind a web server (#721).

    server_session_check.py path/to/server-community
    server_session_check.py --url http://localhost/dir --pages /var/www/dir

The first form needs nothing else: it runs the engine as a CGI program behind a
small web server of its own. The second uses a web server that already runs .lc
files with the engine: it writes its page and its session folder into --pages,
which the web server must serve at --url and let the engine write to.

The tests in tests/lcs/core/server/sessioncookie.livecodescript cover the
properties; this covers what start session then does. Exits with 1 if a check
fails.
"""

import argparse
import concurrent.futures
import http.server
import os
import re
import subprocess
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.parse
import urllib.request

TIMEOUT = 20    # seconds; a request that takes longer hangs

# strict: the sessionStrictMode; id: a sessionID the script sets; life: the
# sessionLifetime; add: appended to $_SESSION["log"]; hold: milliseconds the
# request goes on for with the session open; flush: send the headers first
PAGE = """<?lc
set the sessionSavePath to "@SESSIONS@"
if $_GET["life"] is not empty then set the sessionLifetime to $_GET["life"]
set the sessionStrictMode to ($_GET["strict"] is "1")
if $_GET["id"] is not empty then set the sessionID to $_GET["id"]
start session
put "before=" & $_SESSION["log"] & ";id=" & the sessionID & ";"
if $_GET["add"] is not empty then put $_GET["add"] after $_SESSION["log"]
if $_GET["hold"] is not empty then wait $_GET["hold"] milliseconds
if $_GET["delete"] is "1" then delete session
else stop session -- $_SESSION is saved by this, not by the end of the page
put "end"
?>"""


class CGIHandler(http.server.BaseHTTPRequestHandler):
    engine = page = None

    def do_GET(self):
        url = urllib.parse.urlsplit(self.path)
        env = {
            "GATEWAY_INTERFACE": "CGI/1.1", "SERVER_PROTOCOL": "HTTP/1.1",
            "SERVER_SOFTWARE": "server_session_check", "SERVER_NAME": "localhost",
            "SERVER_PORT": str(self.server.server_port), "REQUEST_METHOD": "GET",
            "REMOTE_ADDR": self.client_address[0], "QUERY_STRING": url.query,
            "SCRIPT_NAME": url.path, "REQUEST_URI": self.path,
            "PATH_TRANSLATED": self.page, "SCRIPT_FILENAME": self.page,
            "DOCUMENT_ROOT": os.path.dirname(self.page),
            "PATH": os.environ.get("PATH", ""),
        }
        if self.headers.get("Cookie"):
            env["HTTP_COOKIE"] = self.headers["Cookie"]
        for name in ("SystemRoot", "TEMP", "TMP", "LD_PRELOAD"):
            if name in os.environ:
                env[name] = os.environ[name]
        try:
            out = subprocess.run([self.engine], env=env, stdin=subprocess.DEVNULL,
                                 stdout=subprocess.PIPE, timeout=TIMEOUT).stdout
        except subprocess.TimeoutExpired:
            self.send_error(504)
            return
        head, _, body = out.replace(b"\r\n", b"\n").partition(b"\n\n")
        self.send_response(200)
        for line in head.decode("latin-1").split("\n"):
            name, colon, value = line.partition(":")
            if colon:
                self.send_header(name, value.strip())
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


class Reply:
    def __init__(self, body, cookie):
        found = re.search(r"before=(.*?);id=(.*?);end", body, re.S)
        self.ok = found is not None
        self.log, self.id = found.groups() if found else (None, None)
        self.cookie = cookie
        self.body = body

    def __repr__(self):
        return "log %r, id %s, cookie %s" % (self.log, self.id, self.cookie) \
            if self.ok else "no answer: %r" % self.body[:200]


class Checks:
    def __init__(self, url):
        self.url = url
        self.failed = 0
        self.pool = concurrent.futures.ThreadPoolExecutor(64)

    def get(self, cookie=None, **query):
        request = urllib.request.Request(self.url + "?" + urllib.parse.urlencode(query))
        if cookie:
            request.add_header("Cookie", "LCSESSION=" + cookie)
        try:
            with urllib.request.urlopen(request, timeout=TIMEOUT + 5) as answer:
                sent = re.search("LCSESSION=([^;]*)", answer.headers.get("Set-Cookie") or "")
                return Reply(answer.read().decode("utf-8", "replace"), sent and sent.group(1))
        except (urllib.error.URLError, OSError) as error:
            return Reply(str(error), None)

    def later(self, cookie=None, **query):
        return self.pool.submit(self.get, cookie, **query)

    def check(self, what, passed, *shown):
        print(("ok    " if passed else "FAIL  ") + what)
        if not passed:
            self.failed += 1
            for each in shown:
                print("        ", each)

    def run(self, rounds):
        for strict in (0, 1):
            self.one_after_another(strict)
            self.at_once(strict)
            self.script_id(strict)
            self.expired(strict)
            self.deleted_while_waited_for(strict)
            self.busy(strict, rounds)
        self.cookie_id()

    def one_after_another(self, strict):
        first = self.get(strict=strict, add="a")
        second = self.get(first.cookie, strict=strict, add="b")
        third = self.get(first.cookie, strict=strict)
        self.check("strict %d: a session goes on from request to request" % strict,
                   first.log == "" and second.log == "a" and third.log == "ab"
                   and first.id == first.cookie == second.id == third.id,
                   first, second, third)

    def at_once(self, strict):
        started = self.get(strict=strict, add="a")
        begun = time.time()
        slow = self.later(started.cookie, strict=strict, add="b", hold=1500)
        time.sleep(0.5)
        quick = self.later(started.cookie, strict=strict, add="c")
        slow, quick = slow.result(), quick.result()
        took = time.time() - begun
        last = self.get(started.cookie, strict=strict)
        self.check("strict %d: two requests of one session at once: the second waits, "
                   "sees what the first saved, and neither hangs" % strict,
                   slow.log == "a" and quick.log == "ab" and last.log == "abc" and took < 10,
                   slow, quick, last, "took %.1f s" % took)

    def script_id(self, strict):
        name = "script%d%d" % (strict, time.time_ns())
        slow = self.later(id=name, strict=strict, add="a", hold=1500)
        time.sleep(0.5)
        quick = self.later(name, strict=strict, add="b")
        slow, quick = slow.result(), quick.result()
        self.check("strict %d: a second request finds a session whose id a script set, "
                   "before the first request has ended" % strict,
                   slow.id == quick.id == quick.cookie == name and quick.log == "a",
                   slow, quick)

    def expired(self, strict):
        old = self.get(strict=strict, add="old", life=1)
        # it is in the index as expired, and has a file with data
        time.sleep(2.2)
        both = [self.later(old.cookie, strict=strict, add="n", hold=700) for _ in range(2)]
        both = [each.result() for each in both]
        if strict:
            self.check("strict 1: an expired session's id is not taken, and its data is not read",
                       all(r.ok and r.log == "" and r.id != old.id for r in both), *both)
        else:
            self.check("strict 0: an expired session is taken under its id, without its old "
                       "data, and two requests at once share it",
                       sorted(r.log or "" for r in both) == ["", "n"]
                       and all(r.id == old.id for r in both), *both)

    def deleted_while_waited_for(self, strict):
        started = self.get(strict=strict, add="old")
        first = self.later(started.cookie, strict=strict, hold=1500, delete=1)
        time.sleep(0.5)
        second = self.later(started.cookie, strict=strict, add="new").result()
        first.result()
        after = self.get(second.cookie, strict=strict)
        self.check("strict %d: a session deleted while a request waits for it: the request "
                   "starts from nothing%s, and what it saves is kept"
                   % (strict, " under a new id" if strict else ""),
                   second.log == "" and after.log == "new"
                   and (second.id != started.id) == bool(strict),
                   started, second, after)

    def busy(self, strict, rounds):
        """New sessions while other requests end, and so clean up."""
        def visitor(number):
            lost = []
            for turn in range(rounds):
                if number % 2:
                    reply = self.get(strict=strict, add="x", id="busy%d_%d_%d_%d"
                                     % (strict, number, turn, time.time_ns()))
                else:
                    reply = self.get(strict=strict, add="x")
                again = self.get(reply.cookie, strict=strict)
                if again.log != "x" or again.id != reply.id:
                    lost.append((reply, again))
            return lost
        lost = sum(self.pool.map(visitor, range(16)), [])
        self.check("strict %d: %d new sessions on a busy site keep what they saved"
                   % (strict, 16 * rounds), not lost, "%d lost" % len(lost), *lost[:2])

    def cookie_id(self):
        planted = "PLANTED%d" % time.time_ns()
        strict = self.get(planted, strict=1)
        self.check("strict 1: an id from a cookie that names no session is not taken",
                   strict.ok and strict.id == strict.cookie != planted, strict)
        default = self.get(planted, strict=0)
        self.check("strict 0: it is taken, as before",
                   default.id == default.cookie == planted, default)


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("engine", nargs="?")
    parser.add_argument("--url")
    parser.add_argument("--pages")
    parser.add_argument("--rounds", type=int, default=15,
                        help="new sessions for each of 16 visitors (default 15)")
    options = parser.parse_args()
    if not options.engine and not (options.url and options.pages):
        parser.error("give the engine, or both --url and --pages")

    with tempfile.TemporaryDirectory(dir=options.pages) as folder:
        sessions = os.path.join(folder, "sessions")
        os.mkdir(sessions)
        if options.pages:
            os.chmod(folder, 0o755)
            os.chmod(sessions, 0o777)
        page = os.path.join(folder, "session.lc")
        with open(page, "w") as file:
            file.write(PAGE.replace("@SESSIONS@", sessions.replace("\\", "/")))

        if options.engine:
            CGIHandler.engine = os.path.abspath(options.engine)
            CGIHandler.page = page.replace("\\", "/")
            server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), CGIHandler)
            threading.Thread(target=server.serve_forever, daemon=True).start()
            url = "http://127.0.0.1:%d/session.lc" % server.server_port
        else:
            url = "%s/%s/session.lc" % (options.url.rstrip("/"), os.path.basename(folder))

        checks = Checks(url)
        checks.run(options.rounds)
        print("%d failed" % checks.failed if checks.failed else "all passed")
        return 1 if checks.failed else 0


if __name__ == "__main__":
    sys.exit(main())
