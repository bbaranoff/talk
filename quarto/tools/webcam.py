#!/usr/bin/env python3
"""webcam.py [port]: the decks on http://localhost:8040/talk.html and /talk2.html, with the speaker's webcam
at the bottom right (includes/webcam.html, added on the fly: the files and the published decks do not have it).
Listens on 127.0.0.1 only. A browser gives the camera to localhost, not to a page opened as a file."""
import os, re, sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8040

class H(SimpleHTTPRequestHandler):
    def __init__(self, *a): super().__init__(*a, directory=ROOT)
    def log_message(self, *a): pass
    def end_headers(self):
        self.send_header("Cache-Control", "no-cache"); super().end_headers()
    def do_GET(self):
        path = self.path.split("?")[0]
        if path == "/":
            self.send_response(302); self.send_header("Location", "/talk.html"); return self.end_headers()
        if path in ("/talk.html", "/talk2.html"):
            page = open(ROOT + path, encoding="utf-8").read(); i = page.rindex("</body>")
            page = (page[:i] + open(ROOT + "/includes/webcam.html", encoding="utf-8").read() + page[i:]).encode()
            self.send_response(200); self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(page))); self.end_headers()
            return self.wfile.write(page)
        m = re.fullmatch(r"bytes=(\d+)-(\d*)", self.headers.get("Range", "")); f = self.translate_path(self.path)
        if not m or not os.path.isfile(f): return super().do_GET()
        size = os.path.getsize(f); a = int(m[1]); b = min(int(m[2] or size - 1), size - 1)   # the videos: seek
        if a > b: return self.send_error(416)
        self.send_response(206); self.send_header("Content-Type", self.guess_type(f))
        self.send_header("Accept-Ranges", "bytes"); self.send_header("Content-Range", "bytes %d-%d/%d" % (a, b, size))
        self.send_header("Content-Length", str(b - a + 1)); self.end_headers()
        with open(f, "rb") as h:
            h.seek(a); left = b - a + 1
            while left and (c := h.read(min(left, 1 << 16))): self.wfile.write(c); left -= len(c)
    def handle_one_request(self):
        try: super().handle_one_request()
        except (BrokenPipeError, ConnectionResetError): self.close_connection = True

print("http://localhost:%d/talk.html   http://localhost:%d/talk2.html   (w: webcam on/off, Ctrl-C: stop)" % (PORT, PORT), flush=True)
try: ThreadingHTTPServer(("127.0.0.1", PORT), H).serve_forever()
except KeyboardInterrupt: pass
