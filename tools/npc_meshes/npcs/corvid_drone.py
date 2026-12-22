"""Corvid's scout drone, awake: the folded ones on her chest with wings out.
A slate shell, a violet hood, one lit eye over a steel beak, three feathers a
wing and a wedge tail. Faces +Z."""

import bmesh
import vm
from vm import rot, smoothstep, tr
from voyagers import o6kit as k

from npcs._props import GLOW, INK, METAL, PLAIN, STEEL, Pen, hard

RAVEN, VIOLET, SHEEN = "2A2442", "7C6AC8", "C8BCF6"


def feather(length, width, thick=.007, bend=.0, ridge=.006):
    """A feather from the origin along -Y, its face to +Z."""
    rows = [(0.0, .36, .36), (.45, .54, .50), (.86, .46, .34)]
    bm = bmesh.new()
    loops = []
    for t, a, c in rows:
        y, z = -length * t, bend * t * t
        loops.append([bm.verts.new(q) for q in ((width * a, y, z), (0, y, z + ridge * (1 - .5 * t)), (-width * c, y, z), (0, y, z - thick))])
    for a, b in zip(loops, loops[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bm.faces.new(loops[0])
    tip = bm.verts.new((width * .22, -length, bend))
    for i in range(4):
        bm.faces.new((loops[-1][i], loops[-1][(i + 1) % 4], tip))
    return hard(bm)


def plume(length):
    a, b, q = k.srgb(RAVEN), k.srgb(VIOLET), k.srgb(SHEEN)

    def fn(co):
        t = -co[1] / length
        c = a + (b - a) * smoothstep(.05, .8, t)
        return tuple(c + (q - c) * (.65 * smoothstep(.5, 1, t) + (.3 if abs(co[0]) < .0015 else 0)))
    return fn


def build(b):
    p = Pen(b, "")
    # Shell, hood and keel.
    body = vm.loft([(-.105, .016, .014, 2), (-.060, .038, .030, 2.2), (.010, .050, .040, 2.3), (.062, .044, .038, 2.2), (.096, .034, .030, 2)], 10, cap0=.3, cap1=.3)
    p(body, k.fade("6E7F88", "C6D0D4", -.10, .06, 1), rot(x=90), INK, False)
    p(k.shard([(-.036, .020, .070), (.036, .020, .070), (-.028, .038, .100), (.028, .038, .100), (0, .058, .052), (-.030, .036, .010), (.030, .036, .010), (0, .046, -.030)], .003), "55489A")
    # The eye, out in front, and a light down its back for the match camera.
    e = tr(0, .004, .104) @ rot(x=90)
    p(vm.lathe([(.030, -.010), (.034, .004), (.030, .016), (.022, .016)], 10, False, False), "1B1728", e, PLAIN, False)
    p.lit(vm.ellipsoid(.024, .014, .024, 9, 5), GLOW, e @ tr(0, .012, 0), False)
    p.lit(k.shard([(-.010, .040, -.030), (.010, .040, -.030), (0, .058, -.022), (-.007, .030, -.078), (.007, .030, -.078), (0, .042, -.074)], 0), GLOW)
    p(hard(k.shard([(-.018, -.016, .104), (.018, -.016, .104), (0, -.004, .126), (0, -.030, .106), (0, -.044, .152)], 0)), STEEL, None, METAL)
    for s, name in ((1, "WingL"), (-1, "WingR")):
        w = Pen(b, name)
        flip = vm.scl(s, 1, 1)
        w(vm.tube([(0, 0, .010), (.060 * s, .016, .022), (.100 * s, .020, .010)], .010, 5, [.014, .011, .006]), "8797A0", None, INK, False)
        for (x, z, n, wide, sweep) in ((.085, .012, .130, .052, 62), (.055, .006, .128, .052, 38), (.020, -.002, .110, .050, 14)):
            # Feathers lie flat, faces up, fanned from out to the side to back.
            w(vm.moved(feather(n, wide, bend=.012), flip), plume(n), tr(x * s, .014 - x * .02, z) @ rot(y=-sweep * s) @ rot(x=90))
    t = Pen(b, "Tail")
    for a in (-22, 22, 0):
        t(feather(.095, .036), plume(.095), tr(0, .004 + (.006 if a == 0 else 0), 0) @ rot(y=a) @ rot(x=90))
