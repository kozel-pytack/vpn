import socket, threading
LISTEN = ("0.0.0.0", 53)
UP_1F = ("127.0.0.1", 5300)
UP_HC = ("127.0.0.1", 5301)
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.bind(LISTEN)
print(f"dispatcher listen {LISTEN}", flush=True)
def get_qname(data):
    try:
        i = 12
        parts = []
        while i < len(data) and data[i] != 0:
            l = data[i]
            i += 1
            parts.append(data[i:i+l].decode(errors='ignore'))
            i += l
        return ".".join(parts).lower()
    except:
        return ""
def handle(data, addr):
    qname = get_qname(data)
    target = UP_1F if "1f" in qname else UP_HC
    try:
        s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
        s.settimeout(5)
        s.sendto(data, target)
        resp, _ = s.recvfrom(4096)
        sock.sendto(resp, addr)
        s.close()
    except Exception as e:
        print(f"fail {qname} -> {target}: {e}", flush=True)
while True:
    try:
        data, addr = sock.recvfrom(4096)
        threading.Thread(target=handle, args=(data, addr), daemon=True).start()
    except Exception as e:
        print(e, flush=True)
