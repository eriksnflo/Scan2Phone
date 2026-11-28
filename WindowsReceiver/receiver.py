import json
from http.server import BaseHTTPRequestHandler, HTTPServer
import ctypes
from ctypes import wintypes

PORT = 8765
user32 = ctypes.WinDLL("user32", use_last_error=True)

INPUT_KEYBOARD = 1
KEYEVENTF_KEYUP = 0x0002
VK_RETURN = 0x0D

class KEYBDINPUT(ctypes.Structure):
    _fields_ = [("wVk", wintypes.WORD), ("wScan", wintypes.WORD),
                ("dwFlags", wintypes.DWORD), ("time", wintypes.DWORD),
                ("dwExtraInfo", ctypes.POINTER(ctypes.c_ulong))]

class INPUT_UNION(ctypes.Union):
    _fields_ = [("ki", KEYBDINPUT)]

class INPUT(ctypes.Structure):
    _fields_ = [("type", wintypes.DWORD), ("union", INPUT_UNION)]

def send_unicode(text):
    events = []
    for char in text:
        code = ord(char)
        down = INPUT(type=INPUT_KEYBOARD, union=INPUT_UNION(
            ki=KEYBDINPUT(0, code, 0x0004, 0, None)))
        up = INPUT(type=INPUT_KEYBOARD, union=INPUT_UNION(
            ki=KEYBDINPUT(0, code, 0x0004 | KEYEVENTF_KEYUP, 0, None)))
        events.extend([down, up])
    if events:
        array = (INPUT * len(events))(*events)
        user32.SendInput(len(events), array, ctypes.sizeof(INPUT))

class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        if self.path != "/scan":
            self.send_error(404)
            return
        try:
            length = int(self.headers.get("Content-Length", "0"))
            payload = json.loads(self.rfile.read(length).decode("utf-8"))
            barcode = str(payload.get("barcode", ""))
            if not barcode:
                raise ValueError("empty barcode")
            send_unicode(barcode)
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"OK")
            print("Barcode gesendet:", barcode, flush=True)
        except Exception as exc:
            self.send_error(400, str(exc))

    def log_message(self, fmt, *args):
        print(fmt % args)

if __name__ == "__main__":
    print(f"Empfang bereit auf Port {PORT}. Cursor in ein Eingabefeld setzen.")
    HTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
