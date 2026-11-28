"""
Empfänger für den Code-128-Scanner (Windows).
Tippt jeden eingehenden Code ins aktive Fenster, wie ein USB-Barcodescanner.

Start:  python receiver.py [--port 8765] [--token GEHEIM] [--no-enter]
Setup:  pip install pynput
"""
import argparse
import socket
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

from pynput.keyboard import Controller, Key

keyboard = Controller()
args = None


class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        if self.path != "/scan":
            return self._reply(404)
        if args.token and self.headers.get("X-Token", "") != args.token:
            return self._reply(403)
        length = int(self.headers.get("Content-Length", 0))
        code = self.rfile.read(length).decode("utf-8", errors="replace").strip()
        if not code:
            return self._reply(400)
        print(f"Scan: {code}")
        keyboard.type(code)
        if not args.no_enter:
            keyboard.press(Key.enter)
            keyboard.release(Key.enter)
        self._reply(200)

    def _reply(self, status):
        self.send_response(status)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def log_message(self, *a):
        pass


def local_ips():
    try:
        return sorted({i[4][0] for i in socket.getaddrinfo(socket.gethostname(), None, socket.AF_INET)})
    except OSError:
        return []


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--port", type=int, default=8765)
    p.add_argument("--token", default="")
    p.add_argument("--no-enter", action="store_true", help="keine Enter-Taste nach dem Code")
    args = p.parse_args()

    print("Empfänger läuft. In der iPhone-App eine dieser IPs eintragen:")
    for ip in local_ips():
        print(f"  {ip}:{args.port}")
    print("Strg+C zum Beenden.")
    ThreadingHTTPServer(("0.0.0.0", args.port), Handler).serve_forever()
