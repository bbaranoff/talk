# vty.py PORT CMD...: send "enable" then each command to an Osmocom VTY (mobile 4247, msc 4254), print the answers
import socket, sys, time, re
port = int(sys.argv.pop(1)); s = socket.create_connection(("127.0.0.1", port), timeout=5)
def lire(t):
    buf = b""; fin = time.time() + t
    while time.time() < fin:
        s.settimeout(max(0.05, fin - time.time()))
        try: d = s.recv(4096)
        except socket.timeout: break
        if not d: break
        buf += d
    return re.sub(rb"\xff[\xfb-\xfe].", b"", buf).decode("utf-8", "replace").replace("\r", "")
lire(0.5); s.sendall(b"enable\r\n"); lire(0.5)
for c in sys.argv[1:]:
    s.sendall(c.encode() + b"\r\n")
    out = lire(2.0)
    print("\n".join(l for l in out.split("\n") if l.strip() and not l.startswith("OsmocomBB")))
s.close()
