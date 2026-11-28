from http.server import BaseHTTPRequestHandler, HTTPServer
import ctypes
import json

PORT = 8765
user32 = ctypes.windll.user32
KEYEVENTF_UNICODE = 0x0004
KEYEVENTF_KEYUP = 0x0002
INPUT_KEYBOARD = 1

class KEYBDINPUT(ctypes.Structure):
    _fields_ = [
        ("wVk", ctypes.c_ushort), ("wScan", ctypes.c_ushort),
        ("dwFlags", ctypes.c_ulong), ("time", ctypes.c_ulong),
        ("dwExtraInfo", ctypes.c_void_p)
    ]

class INPUT_UNION(ctypes.Union):
    _fields_ = [("ki", KEYBDINPUT)]

class INPUT(ctypes.Structure):
    _fields_ = [("type", ctypes.c_ulong), ("union", INPUT_UNION)]

def send_unicode_char(code, flags):
    event = INPUT(INPUT_KEYBOARD, INPUT_UNION(ki=KEYBDINPUT(0, code, flags, 0, None)))
    user32.SendInput(1, ctypes.byref(event), ctypes.sizeof(INPUT))

def press_enter():
    down = INPUT(INPUT_KEYBOARD, INPUT_UNION(ki=KEYBDINPUT(0x0D, 0, 0, 0, None)))
    up = INPUT(INPUT_KEYBOARD, INPUT_UNION(ki=KEYBDINPUT(0x0D, 0, KEYEVENTF_KEYUP, 0, None)))
    user32.SendInput(1, ctypes.byref(down), ctypes.sizeof(INPUT))
    user32.SendInput(1, ctypes.byref(up), ctypes.sizeof(INPUT))

def type_text(text):
    for char in text:
        code = ord(char)
        send_unicode_char(code, KEYEVENTF_UNICODE)
        send_unicode_char(code, KEYEVENTF_UNICODE | KEYEVENTF_KEYUP)

class Handler(BaseHTTPRequestHandler):
    def do_POST(self):
        if self.path != "/scan":
            self.send_error(404)
            return
        try:
            size = int(self.headers.get("Content-Length", "0"))
            if size < 1 or size > 2048:
                self.send_error(400, "Invalid length")
                return
            code = self.rfile.read(size).decode("utf-8").strip()
            if not code or any(ord(c) < 32 for c in code):
                self.send_error(400, "Invalid barcode")
                return

            type_text(code)
            if self.headers.get("X-Append-Enter", "1") == "1":
                press_enter()

            body = json.dumps({"ok": True}).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            print("Barcode eingegeben:", code)
        except Exception as exc:
            self.send_error(500, str(exc))

    def log_message(self, fmt, *args):
        print(fmt % args)

if __name__ == "__main__":
    print("Code128 Windows-Empfänger auf Port 8765 gestartet.")
    print("Auf dem PC ein Eingabefeld anklicken und mit dem iPhone scannen.")
    print("Nur in einem vertrauenswürdigen privaten WLAN verwenden.")
    HTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
