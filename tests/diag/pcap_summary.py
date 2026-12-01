# DIAG ONLY: summarizes an Ethernet pcap of the client <-> server UDP traffic.
import struct, sys, collections
path, host = sys.argv[1], sys.argv[2]
hb = bytes(int(x) for x in host.split('.'))
f = open(path, 'rb'); gh = f.read(24)
le = gh[:4] == b'\xd4\xc3\xb2\xa1'
E = '<' if le else '>'
pk = []
while True:
    h = f.read(16)
    if len(h) < 16: break
    ts, tu, incl, orig = struct.unpack(E + 'IIII', h)
    d = f.read(incl)
    if len(d) < 34 or d[12:14] != b'\x08\x00': continue
    ip = d[14:]
    tot = struct.unpack('>H', ip[2:4])[0]
    fo = struct.unpack('>H', ip[6:8])[0]
    frag = (fo & 0x2000) != 0 or (fo & 0x1fff) != 0
    df = (fo & 0x4000) != 0
    src = ip[12:16]
    pk.append((ts + tu / 1e6, 'IN ' if src == hb else 'OUT', tot, frag, df, ip[9]))
if not pk: print('no packets'); sys.exit()
t0 = pk[0][0]
import time
bins = collections.OrderedDict()
for t, d, n, fr, df, pr in pk:
    k = (int((t - t0) * 2) / 2.0, d)
    b = bins.setdefault(k, [0, 0, 0, 0, 0])
    b[0] += 1; b[1] += n; b[2] = max(b[2], n); b[3] += fr; b[4] += (pr != 17)
print('first packet at', time.strftime('%H:%M:%S', time.gmtime(t0)))
for (s, d), b in bins.items():
    print(f"t={s:6.1f} {d} n={b[0]:4d} bytes={b[1]:7d} maxlen={b[2]:5d} frags={b[3]} nonudp={b[4]}")
big = [p for p in pk if p[2] > 1300]
print('packets over 1300 bytes:', len(big), 'max', max(p[2] for p in pk))
for p in big[:40]:
    print(f"  t={p[0]-t0:7.3f} {p[1]} len={p[2]} frag={p[3]} df={p[4]}")
