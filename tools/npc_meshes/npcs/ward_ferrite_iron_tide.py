"""The Iron Tide ward: gone from the harbor since low tide. Made by Opus 5.6 (Dec 2026).

A ball of black filings standing up in spikes round the lens, a rusted trident
for a crown and a collar of green sea.
"""

from npcs._flagwards import *

IRONB, SPIKES, RUST, OXIDE, SEA = "26282E", "454A56", "B4623A", "DC925A", "3E8E8A"


def build(b):
    stand(b, RUST, IRONB, SEA, "rock", "chain", "strut", "stone")
    h = Head(b)
    h(ball(.110, .110, .106, 12, 8), IRONB)
    n = 34
    for i in range(n):
        y = 1 - 2 * (i + .5) / n
        a = i * 2.39996
        q = math.sqrt(1 - y * y)
        v = vm.Vector((q * math.cos(a), y, q * math.sin(a)))
        if v.z > .62 or v.y < -.85:
            continue
        l = .080 + .030 * ((i * 7) % 5) / 4
        h.cut(vm.moved(vm.lathe([(.026, 0), (.011, l * .5), (.001, l)], 5), rot(x=90)), SPIKES if i % 3 else IRONB, k.place(v * .100, v), ao=False)
    h(disc(.078, .020, 14), IRONB, tr(0, 0, .084))
    h.eye(RUST, .100, 0, .058, .014)
    for m in spin(8, 12):
        h(horn([(0, -.110, .070), (0, -.106, .120), (0, -.076, .150), (.012, -.066, .134)], .018, .004, 5), SEA, m, ao=False)
    t = tr(0, .080, -.030)
    h(vm.cylinder(.012, .012, .180, 7), RUST, t)
    h(vm.tube([(-.076, .270, 0), (-.070, .200, 0), (-.030, .160, 0), (.030, .160, 0), (.070, .200, 0), (.076, .270, 0)], .012, 6), RUST, t)
    for x, y in ((-.076, .256), (.076, .256), (0, .270)):
        h.cut(vm.slab([(-.024, 0), (0, .012), (.024, 0), (0, .074)], .016, 0, 1), OXIDE, t @ tr(x, y, 0))
    h(vm.cylinder(.012, .012, .110, 7), RUST, t @ tr(0, .160, 0))
    h(ball(.022, segs=8, rings=6), OXIDE, t @ tr(0, .160, 0))
    h.beacon(RUST, .270, .040, -.090, .070)
    h.back(-.196, 0, .070)
