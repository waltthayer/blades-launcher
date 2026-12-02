#!/usr/bin/env python3
import json
import socket
import struct
import sys
from pathlib import Path

HOST = "127.0.0.1"
PORT = 6742
MAGIC = b"ORGB"

PKT_REQUEST_CONTROLLER_COUNT = 0
PKT_REQUEST_CONTROLLER_DATA = 1
PKT_SET_CLIENT_NAME = 50
PKT_UPDATE_LEDS = 1050

def send_pkt(sock, dev_id: int, pkt_id: int, payload: bytes = b""):
    hdr = struct.pack("<4sIII", MAGIC, dev_id, pkt_id, len(payload))
    sock.sendall(hdr + payload)

def recv_exact(sock, n: int) -> bytes:
    buf = bytearray()
    while len(buf) < n:
        chunk = sock.recv(n - len(buf))
        if not chunk:
            raise EOFError("Socket closed")
        buf.extend(chunk)
    return bytes(buf)

def recv_pkt(sock):
    hdr = recv_exact(sock, 16)
    magic, dev_id, pkt_id, size = struct.unpack("<4sIII", hdr)
    if magic != MAGIC:
        raise ValueError("Invalid OpenRGB magic")
    payload = recv_exact(sock, size) if size > 0 else b""
    return dev_id, pkt_id, payload

def extract_colors_from_controller_payload(payload: bytes):
    # OpenRGB puts [uint16 num_colors][num_colors * (R, G, B, 0)] at the tail of controller data
    colors = []
    if len(payload) < 8:
        return colors
    for num in range(1, min(2048, (len(payload) - 2) // 4) + 1):
        off = len(payload) - (2 + num * 4)
        if off < 4:
            break
        n_val = struct.unpack_from("<H", payload, off)[0]
        if n_val == num:
            valid = True
            parsed = []
            for i in range(num):
                r, g, b, pad = struct.unpack_from("<BBBB", payload, off + 2 + i * 4)
                if pad != 0:
                    valid = False
                    break
                parsed.append((r, g, b))
            if valid:
                colors = parsed
                break
    return colors

def read_openrgb_sdk():
    s = socket.create_connection((HOST, PORT), timeout=0.6)
    try:
        send_pkt(s, 0, PKT_SET_CLIENT_NAME, b"BladesLauncher\x00")
        send_pkt(s, 0, PKT_REQUEST_CONTROLLER_COUNT)
        _, _, cnt_buf = recv_pkt(s)
        count = struct.unpack("<I", cnt_buf[:4])[0]
        if count == 0:
            return {"connected": True, "devices": 0, "colors": []}

        all_cols = []
        for idx in range(min(count, 8)):
            send_pkt(s, idx, PKT_REQUEST_CONTROLLER_DATA)
            _, _, data = recv_pkt(s)
            all_cols.extend(extract_colors_from_controller_payload(data))

        lit = [c for c in all_cols if (c[0] + c[1] + c[2]) > 24]
        if not lit and all_cols:
            lit = all_cols
        if not lit:
            return {"connected": True, "devices": count, "colors": []}

        primary = lit[0]
        secondary = lit[len(lit) // 2]
        for c in lit:
            if abs(c[0] - primary[0]) + abs(c[1] - primary[1]) + abs(c[2] - primary[2]) > 55:
                secondary = c
                break

        return {
            "connected": True,
            "devices": count,
            "primary": "#{:02x}{:02x}{:02x}".format(*primary),
            "secondary": "#{:02x}{:02x}{:02x}".format(*secondary),
        }
    finally:
        s.close()

def push_openrgb_color(r: int, g: int, b: int):
    s = socket.create_connection((HOST, PORT), timeout=0.6)
    try:
        send_pkt(s, 0, PKT_SET_CLIENT_NAME, b"BladesLauncher\x00")
        send_pkt(s, 0, PKT_REQUEST_CONTROLLER_COUNT)
        _, _, cnt_buf = recv_pkt(s)
        count = struct.unpack("<I", cnt_buf[:4])[0]
        for idx in range(min(count, 8)):
            send_pkt(s, idx, PKT_REQUEST_CONTROLLER_DATA)
            _, _, data = recv_pkt(s)
            cols = extract_colors_from_controller_payload(data)
            if not cols:
                continue
            n = len(cols)
            body = bytearray(struct.pack("<IH", 4 + 2 + n * 4, n))
            for _ in range(n):
                body.extend(struct.pack("<BBBB", r, g, b, 0))
            send_pkt(s, idx, PKT_UPDATE_LEDS, bytes(body))
        return {"ok": True, "devices": count}
    finally:
        s.close()

def main():
    if len(sys.argv) < 2:
        return
    cmd = sys.argv[1]
    if cmd == "--read":
        try:
            print(json.dumps(read_openrgb_sdk()))
        except Exception as e:
            print(json.dumps({"connected": False, "error": str(e)}))
    elif cmd == "--push" and len(sys.argv) >= 5:
        try:
            r, g, b = int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4])
            print(json.dumps(push_openrgb_color(r, g, b)))
        except Exception as e:
            print(json.dumps({"ok": False, "error": str(e)}))

if __name__ == "__main__":
    main()
