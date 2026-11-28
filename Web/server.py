"""
Code-128-Scanner: Server für Windows.
Liefert die Scanner-Webseite per HTTPS ans iPhone aus (Kamerazugriff braucht HTTPS)
und tippt jeden gescannten Code ins aktive Fenster.

Setup:  pip install pynput cryptography
Start:  python server.py [--port 8443] [--token GEHEIM] [--no-enter]
"""
import argparse, datetime, ipaddress, os, socket, ssl
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.x509.oid import NameOID
from pynput.keyboard import Controller, Key

HERE = os.path.dirname(os.path.abspath(__file__))
keyboard = Controller()
args = None


def local_ips():
    ips = set()
    try:  # Haupt-IP im LAN (es wird kein Paket gesendet)
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.connect(("8.8.8.8", 80)); ips.add(s.getsockname()[0]); s.close()
    except OSError:
        pass
    try:
        ips |= {i[4][0] for i in socket.getaddrinfo(socket.gethostname(), None, socket.AF_INET)}
    except OSError:
        pass
    ips.discard("127.0.0.1")
    return sorted(ips)


def ensure_cert(ips):
    cert_path, key_path = os.path.join(HERE, "cert.pem"), os.path.join(HERE, "key.pem")
    if os.path.exists(cert_path) and os.path.exists(key_path):
        return cert_path, key_path
    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    name = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, "code128-scanner")])
    san = x509.SubjectAlternativeName(
        [x509.DNSName("localhost")] + [x509.IPAddress(ipaddress.ip_address(i)) for i in ips])
    now = datetime.datetime.now(datetime.timezone.utc)
    cert = (x509.CertificateBuilder().subject_name(name).issuer_name(name)
            .public_key(key.public_key()).serial_number(x509.random_serial_number())
            .not_valid_before(now - datetime.timedelta(days=1))
            .not_valid_after(now + datetime.timedelta(days=825))
            .add_extension(san, critical=False).sign(key, hashes.SHA256()))
    with open(cert_path, "wb") as f:
        f.write(cert.public_bytes(serialization.Encoding.PEM))
    with open(key_path, "wb") as f:
        f.write(key.private_bytes(serialization.Encoding.PEM,
                                  serialization.PrivateFormat.TraditionalOpenSSL,
                                  serialization.NoEncryption()))
    return cert_path, key_path


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path.split("?")[0] not in ("/", "/index.html"):
            return self._reply(404)
        with open(os.path.join(HERE, "index.html"), "rb") as f:
            body = f.read()
        self._reply(200, body, "text/html; charset=utf-8")

    def do_POST(self):
        if self.path != "/scan":
            return self._reply(404)
        if args.token and self.headers.get("X-Token", "") != args.token:
            return self._reply(403)
        code = self.rfile.read(int(self.headers.get("Content-Length", 0))).decode("utf-8", "replace").strip()
        if not code:
            return self._reply(400)
        print("Scan:", code)
        keyboard.type(code)
        if not args.no_enter:
            keyboard.press(Key.enter); keyboard.release(Key.enter)
        self._reply(200)

    def _reply(self, status, body=b"", ctype="text/plain"):
        self.send_response(status)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *a):
        pass


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--port", type=int, default=8443)
    p.add_argument("--token", default="")
    p.add_argument("--no-enter", action="store_true")
    args = p.parse_args()

    ips = local_ips()
    cert, key = ensure_cert(ips)
    ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    ctx.load_cert_chain(cert, key)
    server = ThreadingHTTPServer(("0.0.0.0", args.port), Handler)
    server.socket = ctx.wrap_socket(server.socket, server_side=True)

    suffix = f"?t={args.token}" if args.token else ""
    print("Server läuft. Auf dem iPhone in Safari öffnen:")
    for ip in ips:
        print(f"  https://{ip}:{args.port}/{suffix}")
    print("Strg+C zum Beenden.")
    server.serve_forever()
