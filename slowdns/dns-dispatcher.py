import socket, threading, time, itertools, os
# GENERIC - auto-detect domain, bind semua IP
def get_domain():
    for p in ["/etc/xray/domain", "/etc/slowdns/domain", "/root/nsdomain"]:
        try:
            d=open(p).read().strip().lower()
            if d: return d
        except: pass
    return "esqueen.my.id"
DOMAIN = get_domain()
LISTEN = ("0.0.0.0", 53)
UPS = {f".ns.st.{DOMAIN}": ("127.0.0.1", 5302), f".ns.1f.{DOMAIN}": ("127.0.0.1", 5300), f".ns.{DOMAIN}": ("127.0.0.1", 5301)}
SUFFIXES = tuple(UPS.keys())
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.bind(LISTEN)
up_socks = {}
maps = {}
counter = itertools.count(1)
lock = threading.Lock()
def get_qname(data):
    try:
        i=12; parts=[]
        while i < len(data) and data[i]!=0:
            l=data[i]; i+=1; parts.append(data[i:i+l].decode(errors='ignore')); i+=l
        return ".".join(parts).lower()
    except: return ""
def recv_loop(name, usock):
    while True:
        try:
            resp, _ = usock.recvfrom(4096)
            if len(resp) < 2: continue
            with lock:
                ent = maps.pop((resp[:2], name), None)
            if ent:
                orig, addr, _ = ent
                resp = orig + resp[2:]
                try: sock.sendto(resp, addr)
                except: pass
        except Exception:
            time.sleep(0.001)
for name, target in UPS.items():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.connect(target)
    up_socks[name]=s
    threading.Thread(target=recv_loop, args=(name, s), daemon=True).start()
print(f"dispatcher v3-generic listen {LISTEN} domain={DOMAIN}", flush=True)
while True:
    try:
        data, addr = sock.recvfrom(4096)
        if len(data) < 13: continue
        q = get_qname(data)
        target_name = None
        for suffix in SUFFIXES:
            if q.endswith(suffix):
                target_name = suffix; break
        if not target_name: continue
        new_id = next(counter) % 65536
        new_id_b = new_id.to_bytes(2, 'big')
        with lock:
            if len(maps) > 20000:
                now = time.time()
                for k in list(maps.keys()):
                    if now - maps[k][2] > 10: del maps[k]
            maps[(new_id_b, target_name)] = (data[:2], addr, time.time())
        try: up_socks[target_name].send(new_id_b + data[2:])
        except Exception as e: print(f"send fail {e}", flush=True)
    except Exception as e:
        print(e, flush=True)
