import json, os, signal, socket, time
PORT = int(os.getenv("IOT_RECEIVER_PORT", "6000"))
recv, state = {}, {"bytes": 0, "t0": time.time()}
def dump(*_):
    json.dump({"recv": recv, "bytes": state["bytes"], "duration": time.time() - state["t0"]},
              open("/tmp/iot_stats.json", "w"))
def reset(*_):
    recv.clear(); state.update(bytes=0, t0=time.time())
signal.signal(signal.SIGUSR1, dump); signal.signal(signal.SIGUSR2, reset)
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(("0.0.0.0", PORT))
while True:
    data, _ = s.recvfrom(4096)
    state["bytes"] += len(data)
    try: u = json.loads(data)["ue_id"]
    except (ValueError, KeyError): continue
    recv[u] = recv.get(u, 0) + 1
