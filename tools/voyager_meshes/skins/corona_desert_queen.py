"""Desert Queen (Deep Space): Corona.

A tall lapis crown that leans back from the brow, a beaded collar as wide as
her shoulders, a pleated linen cape with a winged sun across the back and a
lapis panel down the front. The hood is gone: the sealed helmet shows, its
half-risen sun lined in gold like painted eyes. The crown hangs on `_crown`.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _desert as d
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import corona as c
from voyagers import o6kit as k

LAPIS, GOLD, TEAL, CORAL, LINEN = d.LAPIS, d.GOLD, d.TEAL, d.CORAL, d.LINEN


def crown_pt(deg, v, lift=0.0):
    """The headdress, head space: v 0 at the brow (and nape) to 1 at the top."""
    a = math.radians(deg)
    f = math.cos(a)
    low = .080 * smoothstep(-1, 1, f) * 1.0 - .085 * smoothstep(1, -1, f)
    rx, rz = lerp(.122, .176, v ** 1.15) + lift, lerp(.122, .180, v ** 1.05) + lift
    return Vector((math.sin(a) * rx, lerp(low, .455 + .030 * f, v), .004 - .150 * v + f * rz))


def crown(s):
    p = s.on("_crown", like="head")
    us = [i / 26 for i in range(27)]
    ts = [0, .05, .14, .18, .32, .46, .50, .53, .62, .65, .69, .84, .95, 1]

    def paint(u, t):
        if t < .05 or .14 < t < .18 or t > .95 or .46 < t < .50 or .65 < t < .69:
            return GOLD + "m"
        if .05 < t < .14:
            return (TEAL if int(u * 26) % 2 else CORAL) + "n"
        if .50 < t < .53 or .62 < t < .65:
            return CORAL + "n"
        if .53 < t < .62:
            return (TEAL if int(u * 26) % 2 else d.PALE) + "n"
        return LAPIS
    d.sheet(p, lambda u, t: crown_pt(360 * u - 180, t), us, ts, paint, thick=.010)
    # The flat top, a little domed, with a gold sun on it.
    top = [[crown_pt(360 * i / 26, 1).lerp(Vector((0, .478, -.146)), q) + Vector((0, .010 * math.sin(q * math.pi / 2), 0)) for q in (0, .35, .7, .98)] for i in range(27)]
    p.add(k.shell(top, .006)[0], LAPIS)
    p.add(vm.tube([crown_pt(360 * i / 28, 1.0, .002) for i in range(29)], .014, 6), GOLD + "m")
    p.add(vm.moved(vm.cylinder(.060, .055, .012, 16, .003), tr(0, .478, -.146) @ rot(x=4)), GOLD + "mn")
    d.cobra(p, crown_pt(0, .10, .010), .165, 1.25)
    # A small sun held over the cobra.
    p.add(vm.moved(vm.cylinder(.030, .030, .014, 16, .003), tr(*(crown_pt(0, .10) + Vector((0, .245, .052)))) @ rot(x=90)), "FFDF90g")
    p.add(vm.moved(vm.torus(.032, .007, 16, 5), tr(*(crown_pt(0, .10) + Vector((0, .245, .057)))) @ rot(x=90)), GOLD + "mn")
    p.add(vm.tube([crown_pt(0, .10) + Vector(q) for q in ((0, .172, .056), (0, .215, .054))], .007, 5), GOLD + "mn")
    # Two ribbons from the band at the nape.
    for side, name in ((1, "_ribbon_l"), (-1, "_ribbon_r")):
        r = s.on(name, like="head")

        def at(u, t, side=side):
            return Vector(((.038 + .060 * t) * side + u * lerp(.018, .034, t), -.010 - .40 * t, -.150 - .115 * math.sin(math.pi * min(t * 1.1, 1) * .55) - .012 * math.sin(t * 9)))
        d.sheet(r, at, [-1, -.6, .6, 1], [0, .2, .4, .6, .78, .84, .94, 1], lambda u, t: GOLD + "mn" if abs(u) > .6 or t > .94 or .78 < t < .84 else CORAL, thick=.008, out=(0, 0, -1))


def face(s):
    """Gold round the sealed helmet: ear disks, side bands and painted eyes."""
    h = s.on("head")

    def on(x, y, lift=.004):
        z = .104 * math.sqrt(max(0, 1 - (x / .106) ** 2 - ((y + .002) / .132) ** 2)) + .006
        n = Vector((x / .106 ** 2, (y + .002) / .132 ** 2, (z - .006) / .104 ** 2)).normalized()
        return Vector((x, y, z)) + n * lift
    for side in (-1, 1):
        for path, r in (((.030, .058), (.060, .052), (.084, .034)), .0050), (((.030, -.010), (.056, -.022), (.070, -.046), (.062, -.066)), .0045):
            q = d.k_smooth([on(x * side, y) for x, y in path], 3)
            h.add(vm.tube(q, r, 5, d.taper([.0030, r, r, .0012], len(q))), GOLD + "mn")
        # The side of the head: linen cloth held by a disk, and three strings of beads.
        h.add(vm.cylinder(.042, .036, .022, 16, .005), GOLD + "m", tr(.098 * side, -.012, -.004) @ rot(z=-90 * side))
        h.add(vm.cylinder(.025, .022, .012, 12, .003), TEAL + "n", tr(.118 * side, -.012, -.004) @ rot(z=-90 * side))
        for i in range(3):
            pts = [Vector(((.112 + .006 * j) * side, -.056 - .025 * j, -.024 + .020 * i)) for j in range(5)]
            d.beads(h, pts, .0105, [GOLD + "mn", TEAL + "n", CORAL + "n"], 1.1, 5)
    # The cap of linen over the back of the helmet, under the crown.
    cap = [[Vector((math.sin(math.radians(a)) * r, y, math.cos(math.radians(a)) * r * .98 - .004)) for y, r in ((.090, .100), (.02, .118), (-.05, .118), (-.12, .104), (-.175, .100))] for a in range(75, 286, 14)]
    h.add(k.shell(cap, .008)[0], LINEN)


def collar_pt(deg, t, lift=0.0):
    a = math.radians(deg)
    side = abs(math.sin(a))
    rx = float(np.interp(t, [0, .3, .65, 1], [.108, .185, .275, .352]))
    rz = float(np.interp(t, [0, .3, .65, 1], [.104, .142, .178, .212]))
    y = .800 - .030 * t - (.235 - .135 * side ** 1.5) * t ** 1.45 - .010 * math.cos(a)
    return Vector((math.sin(a) * (rx + lift * .8), y + lift, math.cos(a) * (rz + lift * .8)))


def collar(s):
    b = s.b
    torso = b.bone("_collar")
    arms = {1: b.arm("arm_l", c.ELBOW if hasattr(c, "ELBOW") else -.30)[0], -1: b.arm("arm_r", c.ELBOW if hasattr(c, "ELBOW") else -.30)[0]}

    def rule(co):
        w = smoothstep(.20, .33, abs(co[0])) * .35
        return {torso: 1 - w, arms[1 if co[0] > 0 else -1]: w} if w > 0 else {torso: 1.0}
    t = s.on("torso", rule)
    d.collar(t, collar_pt, [(0, .10, GOLD + "mn", .012), (.10, .14, d.GOLD_DK + "n", .005), (.14, .30, TEAL + "n", .008), (.30, .34, GOLD + "mn", .012), (.34, .50, CORAL + "n", .008),
                            (.50, .54, GOLD + "mn", .012), (.54, .70, LAPIS + "n", .008), (.70, .74, GOLD + "mn", .012), (.74, .82, "team", .010), (.82, 1.0, GOLD + "m", .014)], 34)
    d.drops(t, collar_pt, 1.0, 1.12, [TEAL + "n", CORAL + "n", LAPIS + "n"], 24, .0180)
    # Rows of cut beads standing on the wide bands.
    for at, n, col in ((.22, 22, d.PALE), (.42, 26, d.PALE), (.62, 30, TEAL)):
        parts = [vm.moved(vm.ellipsoid(.0075, .012, .006, 4, 3), k.place(collar_pt(360 * i / n, at, .010), Vector((math.sin(2 * math.pi * i / n), 1.0, math.cos(2 * math.pi * i / n))))) for i in range(n)]
        t.add(vm.merge(*parts), col + "n")


CAPE_Y = [.73, .60, .42, .20, .0, -.20, -.40, -.58]


def cape_pt(u, t, lift=0.0):
    """The cape, torso space: u -1..1 round the back, t 0..1 down."""
    y = .735 - 1.27 * t
    up = lambda v: float(np.interp(-y, [-q for q in CAPE_Y], v))
    rx, rz = up([.215, .262, .285, .300, .350, .430, .500, .560]), up([.150, .205, .228, .235, .285, .365, .432, .480])
    a = math.radians(180 - 92 * u)
    f = .013 * math.cos(u * math.pi * 11) * smoothstep(.02, .5, t) + lift
    y += .040 * (1 - t) ** 6 * (1 - u * u)
    return Vector((math.sin(a) * (rx + f), y, math.cos(a) * (rz + f) - .012))


def cape(s):
    b = s.b
    halves = [b.bone(q) for q in ("_cape_l", "_cape_r", "_cape_l_low", "_cape_r_low")]

    def rule(co):
        # The four parts of the cloth, in the torso's space.
        left, low = smoothstep(-.10, .10, co[0]), smoothstep(.38, -.14, co[1])
        return {q: w for q, w in zip(halves, (left * (1 - low), (1 - left) * (1 - low), left * low, (1 - left) * low)) if w > 0}
    p = s.on("torso", rule)
    us = d.steps((-1, -.93, 1), (-.93, .93, 22), (.93, 1, 1))
    ts = [0, .035, .14, .26, .38, .50, .62, .74, .84, .885, .905, .965, 1]

    def paint(u, t):
        if abs(u) > .93 or t < .035 or t > .965 or .885 < t < .905:
            return GOLD + "m"
        if t > .905:
            return LAPIS
        return LINEN if int((u + .93) / 1.86 * 22) % 2 else "DDD0B4"
    d.sheet(p, cape_pt, us, ts, paint, lining="B9CBE6", thick=.012, out=(0, 0, -1))
    out = lambda u: (math.sin(math.radians(180 - 92 * u)), 0, math.cos(math.radians(180 - 92 * u)))
    d.braid(p, cape_pt, d.line((-.90, .70), (.90, .70), 26), out, .036, "team", .012, .016)
    # The winged sun: three rows of feathers each side of a gold disk.
    for side in (-1, 1):
        for j, (col, w0, r0, r1) in enumerate(((GOLD + "mn", .030, .00, .055), (TEAL + "n", .034, .05, .125), (LAPIS + "n", .038, .115, .205))):
            n = 6 + j
            for i in range(n):
                q = (i + .5) / n
                u0 = side * (.13 + .60 * q)
                top = .245 - .060 * math.sin(q * math.pi * .55)
                ln = (r1 - r0) * (1 - .45 * q)
                a = (u0 + side * r0 * (.3 + .8 * q), top + r0 * (1 - .45 * q))
                e = (a[0] + side * ln * (.3 + .9 * q), a[1] + ln)
                path = d.line(a, e, 2)
                ns = [d.normal(cape_pt, x, y, out(x)) for x, y in path]
                p.add(vm.ribbon([cape_pt(x, y) + m * (.013 - .002 * j) for (x, y), m in zip(path, ns)], ns, .03, .012, [w0, w0, w0 * .45]), col)
    m0 = cape_pt(0, .26)
    f = k.place(m0 + Vector((0, 0, -.018)), Vector((0, .0, -1)))
    p.add(vm.cylinder(.070, .064, .020, 20, .004), GOLD + "m", f @ rot(x=90))
    p.add(vm.cylinder(.046, .044, .010, 16, .002), "FFDF90g", f @ tr(0, 0, .012) @ rot(x=90))
    # Clasps where it leaves the collar.
    for side in (-1, 1):
        q = cape_pt(.86 * side, .03)
        p.add(vm.ellipsoid(.030, .030, .020, 10, 6), CORAL + "n", tr(*q))
        p.add(vm.torus(.030, .008, 12, 5), GOLD + "mn", tr(*q) @ rot(z=-70 * side))


def apron_pt(u, t, lift=0.0):
    w = lerp(.082, .128, t)
    y = .085 - .70 * t - .060 * t * (1 - abs(u))
    return Vector((u * w, y, c.skirt_r(y)[1] * 1.03 + .020 - .10 * (u * w) ** 2 / .1 + lift))


def apron(s):
    p = s.on("_apron", like="hips")
    ts = [0, .04]
    for i in range(5):
        ts += [.04 + .18 * i + .13, .04 + .18 * i + .155, .04 + .18 * (i + 1)]
    ts[-1] = .95
    ts.append(1)
    us = [-1, -.80, -.4, 0, .4, .80, 1]
    d.sheet(p, apron_pt, us, ts, lambda u, t: GOLD + "m" if abs(u) > .8 or t < .04 or t > .95 or any(.13 < t - .04 - .18 * i < .155 for i in range(5)) else LAPIS, thick=.016, out=(0, 0, 1))
    for i in range(5):
        q = apron_pt(0, .04 + .18 * i + .065, .006)
        col = (TEAL, CORAL, d.PALE)[i % 3]
        p.add(vm.ellipsoid(.020 + .002 * i, .026, .010, 8, 5), col + "n", tr(*q))
        for side in (-1, 1):
            p.add(vm.ellipsoid(.009, .022, .006, 6, 4), GOLD + "mn", tr(*(q + Vector((side * (.040 + .004 * i), 0, 0)))) @ rot(z=-24 * side))
    # The girdle it hangs from.
    h = s.on("hips")
    h.add(vm.band(.066, .124, .192, .152, 2.2, .020, 30), GOLD + "m")
    for i in range(18):
        a = math.radians(20 * i)
        h.add(vm.ellipsoid(.014, .014, .008, 6, 4), (TEAL, CORAL)[i % 2] + "n", tr(math.sin(a) * .194, .095, math.cos(a) * .154) @ rot(y=20 * i))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["mantle", 98, 103] + list(range(140, 159)) + [1, 5, 6, 10, 11])
    crown(s)
    face(s)
    collar(s)
    cape(s)
    apron(s)
    d.slim(b, 25500)
