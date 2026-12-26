"""Mammoth (Deep Space): Oort.

The big one from the cave wall. A mammoth's mask closed over the sealed helmet,
with a trunk that bends on three joints (_trunk), great curled tusks and small
furred ears (_ear_l, _ear_r); a humped coat in three long rows with snow lying
on it (_wool_l and _wool_r swing), and a hide shield on the right arm (_shield) with the
herd painted on it in red ocher.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from skins import _fur as fur
from skins._fur import blend, put, rgb
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

COAT = ["5A2E1A", "8A4A28", "BC733E", "E8A766"]
UNDER = ["43210F", "6E3A20", "9A5A30", "C8884E"]
IVORY = ["C9AE84", "EBDDBE", "FBF4E2", "FFFDF4"]
HIDE, OCHER, SOOT, BONE, SNOW = "DCC39A", "A63A1E", "4A2A1C", "F0E4C8", "EEF6FF"


# ------------------------------------------------------------------ the head

def skull(p):
    q = k.mirror(p)
    d = k.ell(p, (0, .020, -.010), (.232, .235, .238))
    d = k.su(d, k.ell(p, (0, .215, -.045), (.190, .185, .185)), .13)      # the high dome
    d = k.su(d, k.ell(p, (0, .070, .170), (.135, .150, .110)), .08)       # brow down to the trunk
    d = k.su(d, k.ell(q, (.135, -.105, .150), (.082, .090, .100)), .05)   # tusk roots
    return k.ss(d, k.ell(q, (.142, .085, .232), (.040, .032, .040)), .030)


def skull_paint(p):
    y, z = p[:, 1], p[:, 2]
    c = np.tile(k.srgb("7C4326"), (len(p), 1))
    c = k.mix(c, k.srgb("A8653A"), k.step(.08, .24, z) * .8)
    c = k.mix(c, k.srgb("5A2E1A"), k.step(.05, -.20, y) * .5)
    c = k.mix(c, k.srgb("2C1710"), k.step(.045, .026, np.hypot(np.abs(p[:, 0]) - .142, (y - .085) * 1.2)) * k.step(.12, .16, z))
    lines = .5 + .5 * np.sin(y * 95)
    return c * (1 - .16 * lines * k.step(.16, .24, z) * k.step(.14, .08, np.abs(p[:, 0])))[:, None]


def trunk(s):
    """Ringed, bending on the three joints of _trunk."""
    pts = [(0, .110, .200), (0, .020, .262), (0, -.120, .330), (0, -.290, .372), (0, -.460, .375), (0, -.610, .400), (0, -.700, .480), (0, -.690, .580), (0, -.615, .625)]
    line = fur.smooth([Vector(p) for p in pts], 5)
    m = len(line) - 1
    radii = [lerp(.112, .042, (i / m) ** .80) * (1.035 if i % 2 else .955) for i in range(m + 1)]
    bm = vm.tube(line, .1, 12, radii)
    bones = [s.b.bone("head")] + [s.b.bone("_trunk[%d]" % i) for i in range(3)]
    at = [.10, .34, .60]    # where along it each joint turns

    def near(co):
        return min(range(m + 1), key=lambda i: (line[i] - Vector(co)).length_squared)

    def weights(co):
        t, out, left = near(co) / m, {}, 1.0
        for i in (2, 1, 0):
            w = smoothstep(at[i] - .07, at[i] + .07, t) * left
            if w > 0:
                out[bones[i + 1]] = w
            left -= w
        if left > 0:
            out[bones[0]] = left
        return out

    def color(co):
        i = near(co)
        c = blend(rgb("A8653A"), rgb("7C4326"), i / m)
        under = smoothstep(.2, 1, (Vector(co) - line[i]).normalized().dot(Vector((0, .45, -.9)))) if i else 0
        c = blend(c, rgb("D8A27A"), .55 * under)
        return tuple(x * (1.05 if i % 2 else .78) for x in c)
    put(s, "head", bm, color, weights=weights)
    # The two fingers at its tip, and hair down its back.
    for q in (-1, 1):
        put(s, "head", vm.ellipsoid(.020, .036, .022, 7, 5), "C88A60", local=tr(.022 * q, -.588, .634), weights=lambda co: {bones[3]: 1.0})
    spots, w = [], []
    for i in range(6, m - 14, 3):
        d = (line[i + 1] - line[i - 1]).normalized()
        for q in (-1, 1):
            n = (Vector((.95 * q, 0, .55))).normalized()
            n = (n - d * n.dot(d)).normalized()
            spots.append((line[i] + n * radii[i] * .92, n, d, .125, .058, .002))
    bm, paint = fur.locks(spots, COAT, 91, rings=3)
    put(s, "head", bm, paint, weights=weights, ink=False)


def mask(s):
    yaws = k.dense_front(22, 12)
    bm, paint = fur.head(skull, (0, .06, .0), yaws, [-64, -48, -36, -27, -19, -12, -5, 1, 6, 11, 17, 26, 38, 52, 70], skull_paint)
    put(s, "head", bm, paint)
    trunk(s)
    for q in (-1, 1):
        at = tr(.142 * q, .085, .206) @ rot(y=20 * q)
        s.on("head").add(vm.ellipsoid(.034, .028, .018, 12, 6), "FFB24Ag", local=at)
        put(s, "head", vm.ellipsoid(.013, .019, .010, 8, 4), "1A0E08", local=at @ tr(-.004 * q, -.004, .016), ink=False)
        put(s, "head", vm.ellipsoid(.006, .006, .005, 6, 3), "FFFFFF", local=at @ tr(.008, .008, .023), ink=False)
        put(s, "head", vm.ellipsoid(.052, .020, .034, 10, 5), "8E5330", local=at @ tr(0, .030, .004) @ rot(z=-16 * q), ink=False)
        pts = [(.130, -.060, .170), (.165, -.200, .280), (.250, -.350, .400), (.340, -.390, .570), (.360, -.290, .735), (.285, -.140, .830), (.170, -.050, .835)]
        bm, paint = fur.horn([(x * q, y, z) for x, y, z in pts], .064, .014, IVORY, 10, 5)
        put(s, "head", bm, paint)
        put(s, "head", vm.torus(.066, .017, 12, 5), "5A2E1A", local=k.place((.141 * q, -.108, .207), (.25 * q, -.75, .60)) @ rot(x=90), ink=False)
        # Two painted bands on each tusk.
        for i, w in ((9, 1.0), (11, 1.0)):
            line = fur.smooth([Vector((x * q, y, z)) for x, y, z in pts], 5)
            put(s, "head", vm.torus(lerp(.064, .014, (i / 30) ** 1.15) + .001, .008, 12, 4), OCHER, local=k.place(line[i], line[i + 1] - line[i - 1]) @ rot(x=90), ink=False)
        # Ears: small, round and warm.
        node = "_ear_l" if q > 0 else "_ear_r"
        g = [[Vector(((.010 + .150 * v) * q, .010 + .095 * u * math.sin(math.pi * (.16 + .74 * v)) - .07 * v * v, -.020 - .030 * math.cos(u * 1.6) * v - .04 * v)) for v in (0, .3, .6, .85, 1)] for u in (-1, -.5, 0, .5, 1)]
        out, back = k.shell(g, .020)
        put(s, node, vm.merge(out, back), "7C4326")
        spots = [(Vector(((.03 + .036 * i) * q, .03 - .02 * i, -.012)), Vector((0, .1, 1)), Vector((.45 * q, -1, 0)), .14, .062, .004) for i in range(4)]
        bm, paint = fur.locks(spots, COAT, 80 + q, rings=3)
        put(s, node, bm, paint, ink=False)
    # Team light on a cord round the brow.
    brow = [Vector(k.on_field(skull, (0, .06, 0), yaw, pitch, .008, .75)[0]) for yaw, pitch in ((-62, 36), (-42, 41), (-20, 45), (0, 47), (20, 45), (42, 41), (62, 36))]
    s.on("head").add(vm.tube(fur.smooth(brow, 3), .017, 6), "team")
    # The topknot, then hair falling in two rows round the sides and back.
    at = fur.round_body([(.40, .06, .06), (.35, .135, .130), (.24, .195, .190), (.10, .235, .235), (-.05, .240, .240), (-.20, .220, .220)], 2, cz=-.035)
    open_ = lambda deg, y: min(deg, 360 - deg) < (62 if y < .15 else 40)
    side = fur.rows(at, [.02, .18, .30], [15, 14, 11], [.42, .34, .28], [.120, .120, .110], 3, skip=open_, flare=.10, lift=[.006, .016, .024])
    bm, paint = fur.locks(side, COAT, 5)
    put(s, "head", bm, paint, ink=False)
    top = []
    for i in range(11):
        a = 2 * math.pi * i / 11
        d = Vector((math.sin(a), 0, math.cos(a)))
        top.append((d * .022 + Vector((0, .392, -.040)), Vector((d.x * .6, 1, d.z * .6)), d + Vector((0, -.42, 0)), .25 if d.z > .2 else .30, .110, .020))
    bm, paint = fur.locks(top, ["8A4A28", "BC733E", "E8A766", "FFD49A"], 7)
    put(s, "head", bm, paint, ink=False)


# ------------------------------------------------------------------ the coat

def snow(s, node, p, n, size, seed):
    """Snow lying on her: a soft lump with a drooping edge."""
    f = lambda q: k.ell(q, (0, 0, 0), (size[0], size[1], size[2])) + .012 * np.sin(q[:, 0] * 38 + seed) * np.sin(q[:, 2] * 33 + seed * 2)
    yaws, _ = k.turn(14, 5)
    bm = k.sculpt(f, (0, 0, 0), yaws, [-50, -22, 4, 30, 58, 80], .5)
    put(s, node, bm, lambda co: blend(rgb("A9C2DE"), rgb(SNOW), smoothstep(-size[1], size[1] * .5, co.y)), local=k.place(p, n) @ rot(x=90), ink=False)


def coat(s):
    # The hump behind her head, under the hair.
    hump = lambda p: k.su(k.ell(p, (0, .70, -.170), (.300, .175, .190)), k.ell(p, (0, .50, -.215), (.255, .240, .150)), .10)
    bm = k.sculpt(hump, (0, .62, -.17), k.turn(20, 5)[0], [-70, -45, -22, 0, 20, 40, 62, 80], .6)
    put(s, "torso", bm, "6E3A20")
    at = fur.round_body([(.88, .16, .16), (.80, .285, .270), (.68, .350, .330), (.45, .375, .350), (.20, .385, .345), (.0, .395, .345)], 2.2, cz=-.035)
    body = fur.rows(at, [.33, .55], [17, 16], [.42, .40], [.165, .165], 21, flare=.05, lift=[.008, .032])
    bm, paint = fur.locks(body, UNDER, 22)
    put(s, "torso", bm, paint, ink=False)
    mane = fur.rows(at, [.755], [15], .36, .165, 23, flare=.10, lift=.050)
    bm, paint = fur.locks(mane, COAT, 24)
    put(s, "torso", bm, paint, ink=False)
    hip = fur.round_body([(.12, .320, .280), (-.10, .345, .300), (-.45, .365, .325)], 2.2, cz=-.01)
    wool = fur.swing(s, "hips", {90: "_wool_l", 270: "_wool_r"})
    under = fur.rows(hip, [-.12], [16], [.60], .165, 25, flare=.07)
    over = fur.rows(hip, [.06], [16], [.46], .165, 26, flare=.09, lift=.036)
    bm, paint = fur.locks(under, COAT, 27)
    put(s, "hips", bm, paint, weights=wool)
    bm, paint = fur.locks(over, UNDER, 28)
    put(s, "hips", bm, paint, weights=wool, ink=False)
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        arm = fur.round_body([(.14, .08, .08), (.06, .150, .155), (-.05, .160, .165), (-.30, .130, .135), (-.45, .125, .130)], 2)
        spots = fur.rows(arm, [-.24, .06], [9, 10], [.27, .23], [.125, .135], 31 + q, flare=.12, lift=[.004, .02])
        bm, paint = fur.locks(spots, COAT, 33 + q)
        put(s, name, bm, paint, ink=False)
        snow(s, name, (.01 * q, .118, -.01), (.25 * q, 1, .05), (.125, .040, .118), 1 + q)
    for name, seed in (("leg_l", 41), ("leg_r", 45)):
        leg = fur.round_body([(-.45, .125, .135), (-.80, .130, .155)], 2, cz=.01)
        bm, paint = fur.locks(fur.rows(leg, [-.58], [9], .27, .120, seed, flare=.20), COAT, seed + 1)
        put(s, name, bm, paint, ink=False)
    snow(s, "torso", (.02, .865, -.215), (0, 1, -.35), (.215, .050, .130), 5)
    s.light("torso", (0, .500, -.440), .30, high=.055)
    for name in ("arm_l", "arm_r"):
        s.band(name, (0, -.120, 0), .205, thick=.022)
    # A strap of beads across the front, with the ocher horn she paints from.
    for i in range(9):
        a = math.radians(-60 + 15 * i)
        p = Vector((math.sin(a) * .345, .735 - .085 * math.cos(a), math.cos(a) * .345 + .010))
        put(s, "torso", vm.ellipsoid(.026, .026, .026, 8, 5) if i % 2 else vm.moved(vm.lathe([(.020, .03), (.022, 0), (.012, -.050), (.002, -.085)], 7), tr(0, 0, 0)), (BONE, OCHER)[i % 2], local=tr(*p))


# ------------------------------------------------------------------ the shield

def line_of(pts, w, close=False):
    """A brush stroke through 2D points, `w` wide in its middle."""
    p = fur.smooth([Vector((x, y, 0)) for x, y in pts], 3)
    n = len(p) - 1
    return vm.ribbon(p, [(0, 0, 1)] * (n + 1), w, .006, [w * (.62 + .38 * math.sin(math.pi * i / n)) for i in range(n + 1)])


def shield(s):
    R = .355
    dish = lambda x, y: .070 * (1 - (x * x + y * y) / (R * R))
    face = tr(-.120, .150, .085) @ rot(y=-52) @ rot(x=-4)
    pen = lambda bm, c, m=None, **kw: put(s, "_shield", bm, c, local=face @ m if m is not None else face, **kw)
    # Stretched hide over a dished frame; its edge a little uneven.
    bm, paint = vm.bmesh.new(), fur.Paint()
    n, ringsr = 28, (0, .30, .55, .78, .94, 1.0)
    wob = lambda a: 1 + .018 * math.sin(3 * a + 1) + .012 * math.sin(7 * a)
    loops = []
    for f in ringsr[1:]:
        loops.append([paint.vert(bm, (R * f * wob(a) * math.sin(a), R * f * wob(a) * math.cos(a), dish(R * f * math.sin(a), R * f * math.cos(a))),
                                 blend(rgb("F0DCB4"), rgb("B08A5C"), f ** 3 + .10 * math.sin(a * 5 + f * 9))) for a in (2 * math.pi * i / n for i in range(n))])
    mid = paint.vert(bm, (0, 0, dish(0, 0)), rgb("F0DCB4"))
    back = paint.vert(bm, (0, 0, -.012), rgb("7A5232"))
    rim = [paint.vert(bm, (R * wob(a) * .98 * math.sin(a), R * wob(a) * .98 * math.cos(a), -.020), rgb("7A5232")) for a in (2 * math.pi * i / n for i in range(n))]
    loops.append(rim)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((mid, loops[0][i], loops[0][j]))
        bm.faces.new((back, rim[j], rim[i]))
        for a, c in zip(loops, loops[1:]):
            bm.faces.new((a[i], c[i], c[j], a[j]))
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    pen(bm, paint)
    # A ring of team light just inside the frame.
    s.on("_shield").add(vm.torus(R * .86, .014, 32, 6), "team", local=face @ tr(0, 0, dish(R * .86, 0) + .008) @ rot(x=90))
    # The frame: two mammoth ribs bound together, laced to the hide.
    ring = [Vector((R * 1.035 * wob(a) * math.sin(a), R * 1.035 * wob(a) * math.cos(a), -.004)) for a in (2 * math.pi * i / n for i in range(n))]
    pen(k.sweep(ring, (0, 0, 1), k.ring_pts(.030, .024, 7), close=True), BONE)
    for i in range(14):
        a = 2 * math.pi * (i + .5) / 14
        p, d = Vector((math.sin(a), math.cos(a), 0)) * R * wob(a), Vector((math.sin(a), math.cos(a), 0))
        pen(vm.tube([p * .865 + Vector((0, 0, .026)), p * 1.0 + Vector((0, 0, .032)), p * 1.10 + Vector((0, 0, .004))], .0095, 5), SOOT, ink=False)
    # Painted with a finger: the herd, the hunters, a hand, the sun.
    def draw(bm, c, x=0.0, y=0.0, size=1.0, turn=0.0):
        bm = vm.moved(bm, tr(x, y, 0) @ rot(z=turn) @ scl(size, size, 1))
        for v in bm.verts:
            v.co.z += dish(v.co.x, v.co.y) * 1.0 + .0065
        pen(bm, c, ink=False, ao=False)
    beast = [(-.135, -.020), (-.150, .030), (-.115, .072), (-.060, .080), (-.020, .095), (.020, .082), (.045, .102), (.078, .108), (.104, .082), (.112, .040), (.128, -.005), (.122, -.052),
             (.138, -.060), (.146, -.010), (.140, .015), (.104, .005), (.088, -.010), (.084, -.075), (.056, -.075), (.052, -.026), (.012, -.030), (-.052, -.030), (-.060, -.078), (-.090, -.078), (-.092, -.026), (-.118, -.030)]
    beast = beast[::-1]

    def animal(x, y, size, c):
        draw(vm.slab(beast, .005, 0), c, x, y, size)
        draw(line_of([(.100, .010), (.150, -.030), (.200, -.010), (.205, .040)], .016), BONE if c == OCHER else c, x, y, size)
        draw(line_of([(-.142, .030), (-.170, .000), (-.172, -.040)], .010), c, x, y, size)
    animal(-.030, .060, 1.42, OCHER)
    animal(-.130, -.120, .62, SOOT)
    animal(-.215, .205, .40, OCHER)
    for x, y, t in ((.055, -.165, 8), (.115, -.150, -6), (.175, -.120, 6)):
        draw(vm.merge(line_of([(0, .034), (0, -.012)], .014), line_of([(0, -.008), (-.020, -.052)], .009), line_of([(0, -.008), (.018, -.052)], .009), line_of([(-.036, .036), (0, .020), (.034, .040)], .008),
                      vm.moved(vm.slab([(.013 * math.cos(math.pi * i / 4), .013 * math.sin(math.pi * i / 4)) for i in range(8)], .005, 0), tr(0, .050, 0))), OCHER, x, y, 1.15, t)
        draw(line_of([(.036, -.050), (.038, .090)], .007), SOOT, x, y, 1.15, t)
    draw(line_of([(math.cos(a) * r, math.sin(a) * r) for a, r in ((i * .62, .006 + .0042 * i) for i in range(14))], .012), "D8782C", .195, .185, 1.0)
    palm = vm.merge(vm.slab([(.026 * math.cos(math.pi * i / 5), .030 * math.sin(math.pi * i / 5)) for i in range(10)], .005, 0), *[line_of([(.020 * u, .015), (.034 * u, .064 - .010 * abs(u))], .013) for u in (-1, -.35, .35, 1)], line_of([(.018, -.006), (.050, .016)], .013))
    draw(palm, "7A2A16", -.035, -.262, .95, 12)
    # Two teeth and a tuft hang from the bottom edge.
    for x in (-.06, .06):
        pen(vm.lathe([(.016, .02), (.019, 0), (.010, -.048), (.002, -.080)], 7), BONE, tr(x, -R * 1.10, .0), ink=False)
    bm, paint = fur.locks([(Vector((x, -R * 1.06, .0)), Vector((0, 0, 1)), Vector((x, -1, 0)), .16, .050, .0) for x in (-.030, .0, .030)], [SOOT, OCHER, "E8A766"], 66, rings=3)
    pen(bm, paint, ink=False)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["horn_toggle", "ice<arm", "skirt"] + list(range(86, 90)) + list(range(102, 106)) + list(range(76, 81)) + list(range(133, 138)) + list(range(254, 283)))
    mask(s)
    coat(s)
    shield(s)
