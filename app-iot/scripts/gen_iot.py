#!/usr/bin/env python3
# usage : gen_iot.py <durée_s>   (dans le conteneur ran, en root)
import json, os, socket, subprocess, sys, threading, time
DEST = (os.environ["IOT_IP"], int(os.getenv("IOT_RECEIVER_PORT", "6000")))
PERIOD = float(os.getenv("IOT_PERIOD_S", "1"))
PAYLOAD = int(os.getenv("IOT_PAYLOAD_BYTES", "100"))
DURATION = float(sys.argv[1]) if len(sys.argv) > 1 else 60
FAKE = int(os.getenv("IOT_FAKE_UES", "0"))  # mode test sans 5G

def mmtc_ifaces():
    out = subprocess.check_output(["ip", "-o", "-4", "addr", "show"], text=True)
    f = [l.split() for l in out.splitlines()]
    r = [x[1] for x in f if x[1].startswith("uesimtun") and x[3].startswith("10.46.")]
    return sorted(r, key=lambda n: int(n[8:]))

sent, lock = 0, threading.Lock()

def write_sent():
    open("/tmp/iot_sent.tmp", "w").write(str(sent))
    os.replace("/tmp/iot_sent.tmp", "/tmp/iot_sent")

def reporter():  # écrit le nombre de messages envoyés, toutes les 0,5 s
    while True:
        write_sent(); time.sleep(0.5)

def worker(ue_id, ifc):
    global sent
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    if ifc:
        s.setsockopt(socket.SOL_SOCKET, socket.SO_BINDTODEVICE, ifc.encode())
    time.sleep(PERIOD * (ue_id % 100) / 100)  # étale les envois
    end, seq = time.time() + DURATION, 0
    while time.time() < end:
        msg = json.dumps({"ue_id": ue_id, "seq": seq, "ts": time.time()}).encode().ljust(PAYLOAD, b" ")
        s.sendto(msg, DEST); seq += 1
        with lock: sent += 1
        time.sleep(PERIOD)

ifs = [None] * FAKE if FAKE else mmtc_ifaces()
threading.Thread(target=reporter, daemon=True).start()
ths = [threading.Thread(target=worker, args=(i, f)) for i, f in enumerate(ifs)]
[t.start() for t in ths]; [t.join() for t in ths]
write_sent()
print(f"SENT={sent} UES={len(ifs)}")
