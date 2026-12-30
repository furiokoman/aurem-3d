#!/usr/bin/env python3
"""Small room relay for coop_net.gd and versus_net.gd, only for tests.

  tests/relay.py [port]        then SPIRIT_RELAY=ws://127.0.0.1:<port>/ws

The first client without ?raum= opens room TESTA; "raum=TESTA" joins it. What the
messages mean stands at the top of scripts/core/net.gd.
"""
import asyncio
import base64
import hashlib
import json
import struct
import sys
import urllib.parse

ROOMS = {}


def frame(text):
    b = text.encode()
    n = len(b)
    head = b"\x81" + (bytes([n]) if n < 126 else b"\x7e" + struct.pack(">H", n) if n < 65536 else b"\x7f" + struct.pack(">Q", n))
    return head + b


async def read_frame(r):
    a, b = await r.readexactly(2)
    n = b & 127
    if n == 126:
        n = struct.unpack(">H", await r.readexactly(2))[0]
    elif n == 127:
        n = struct.unpack(">Q", await r.readexactly(8))[0]
    mask = await r.readexactly(4) if b & 128 else b"\0\0\0\0"
    data = bytearray(await r.readexactly(n))
    for i in range(n):
        data[i] ^= mask[i & 3]
    return a & 15, bytes(data)


async def client(r, w):
    head = (await r.readuntil(b"\r\n\r\n")).decode()
    query = urllib.parse.parse_qs(urllib.parse.urlparse(head.split(" ")[1]).query)
    key = next(l.split(":", 1)[1].strip() for l in head.split("\r\n") if l.lower().startswith("sec-websocket-key"))
    accept = base64.b64encode(hashlib.sha1((key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11").encode()).digest()).decode()
    w.write(("HTTP/1.1 101 Switching Protocols\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Accept: %s\r\n\r\n" % accept).encode())
    code = query.get("raum", ["TESTA"])[0]
    if "raum" in query and code not in ROOMS:
        w.write(frame(json.dumps({"t": "fehler", "grund": "raum_unbekannt"})))
        return w.close()
    room = ROOMS.setdefault(code, {"next": 1, "all": {}})
    me = room["next"]
    room["next"] += 1

    def tell(msg, to=None):
        for i, o in list(room["all"].items()):
            if i != me and (to is None or i == to):
                o.write(frame(msg))

    others = list(room["all"])
    room["all"][me] = w
    w.write(frame(json.dumps({"t": "raum", "v": 2, "code": code, "spieler": me, "max": 12, "mitspieler": others, "host": min(room["all"])})))
    tell(json.dumps({"t": "partner", "spieler": me, "da": True, "host": min(room["all"])}))
    try:
        while True:
            op, data = await read_frame(r)
            if op == 8:
                break
            if op not in (1, 2):
                continue
            m = json.loads(data)
            if m.get("t") == "ping":
                w.write(frame(json.dumps({"t": "pong", "ts": m.get("ts", 0)})))
                continue
            m["von"] = me
            tell(json.dumps(m), m.get("an"))
    except (asyncio.IncompleteReadError, ConnectionError):
        pass
    room["all"].pop(me, None)
    if room["all"]:
        tell(json.dumps({"t": "partner", "spieler": me, "da": False, "host": min(room["all"])}))
    else:
        ROOMS.pop(code, None)
    w.close()


async def main():
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
    server = await asyncio.start_server(client, "127.0.0.1", port)
    async with server:
        await server.serve_forever()


asyncio.run(main())
