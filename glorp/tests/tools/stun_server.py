"""Servidor STUN mínimo para nat_test.sh: responde en cada dirección ip:puerto que recibe."""
import select
import socket
import struct
import sys

socks = []
for where in sys.argv[1:]:
    ip, port = where.split(":")
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind((ip, int(port)))
    socks.append(s)
while True:
    for s in select.select(socks, [], [])[0]:
        q, (ip, port) = s.recvfrom(1500)
        if len(q) >= 20 and q[:2] == b"\0\1":
            mapped = bytes(a ^ b for a, b in zip(socket.inet_aton(ip), b"\x21\x12\xa4\x42"))
            s.sendto(b"\1\1\0\x0c" + q[4:20] + struct.pack(">HHBBH", 0x20, 8, 0, 1, port ^ 0x2112) + mapped, (ip, port))
