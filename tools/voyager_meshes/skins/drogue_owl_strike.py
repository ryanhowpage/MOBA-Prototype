"""Owl Strike (Deep Space): Drogue.

A barn owl for a drop trooper: a heart-shaped mask over the sealed helmet, a
vest of breast feathers under his harness, two broad barred wings in two
halves (`_wing_l`, `_tip_l` and the right ones) in place of the chute, a barred
tail (`_fan`), feathered shins over talon boots, and the pile driver turned
into a striking talon (`_claws` on `_piton`). A silver moon on his back and a
crescent for a buckle.
"""

import math

import bmesh
import numpy as np
import vm
from skinkit import Skin, turned
from skins import _night_wings as nw
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import drogue as dg
from voyagers import o6kit as k

GOLD, TAWNY, UMBER = "E0AE66", "B97F40", "6E4A2C"
CREAM, SNOW, GRAY = "F4E2BE", "FFF8EA", "9A8F8A"
DARK, HIDE = "2C2019", "5A3C28"
SILVER, DULL = "E2E7F0", "98A0B2"
BODY = dg.BODY


# ------------------------------------------------------------------ the mask

CENTER = Vector((0, .020, -.010))


def owl(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .036, -.026), (.186, .172, .170))
    return k.su(d, k.ell(q, (0, -.070, .000), (.128, .096, .130)), .08)


def near(x, y, z, lift=0.0):
    d = Vector((x, y, z)) - CENTER
    return k.on_field(owl, CENTER, math.degrees(math.atan2(d.x, d.z)), math.degrees(math.asin(d.y / d.length)), lift, .5)[0]


def heart(a):
    """The facial disc's edge, `a` clockwise from the top: a wide heart."""
    s, c = math.sin(a), math.cos(a)
    r = .158 + .020 * abs(s) ** 1.5 - .044 * math.exp(-(min(a, 2 * math.pi - a) / .30) ** 2) - .012 * max(0, -c) ** 2
    return r * s, .022 + r * .98 * c


def mask(s):
    h = s.on("head")
    yaws, pitch = k.turn(26, 14)
    top, low = k.srgb(GOLD), k.srgb("8C6844")

    def coat(co):
        w = smoothstep(-.10, .14, co[1])
        f = .5 + .5 * math.sin(co[0] * 95 + 2 * math.sin(co[2] * 40)) * math.sin(co[2] * 90 + co[1] * 60)
        return tuple(low + (top - low) * w * (.72 + .28 * f))
    h.add(k.sculpt(owl, CENTER, yaws, pitch, .5), coat)
    # The disc: a shallow bowl round each eye with a white ridge between them.
    n, rows = 40, (1.0, .86, .66, .44, .22, .0)

    def disc(x, y, t):
        """Depth of the face: the rim stands proud, the eyes sit in hollows."""
        base = .168 - 1.15 * x * x - .9 * (y - .02) ** 2
        for side in (-1, 1):
            base -= .024 * math.exp(-(((x - .072 * side) / .050) ** 2 + ((y - .040) / .052) ** 2))
        ridge = .030 * math.exp(-(x / .020) ** 2) * smoothstep(-.12, -.02, y) * smoothstep(.19, .10, y)
        return base + ridge + .012 * smoothstep(.72, 1, t)
    bm, loops, cols, pts = bmesh.new(), [], [], []
    snow, cream, edge = (k.srgb(c) for c in (SNOW, "F0D9B0", "9C6A38"))
    for t in rows[:-1]:
        loop = []
        for i in range(n):
            x, y = heart(2 * math.pi * i / n)
            x, y = x * t, .022 + (y - .022) * t
            p = Vector((x, y, disc(x, y, t)))
            loop.append(bm.verts.new(p))
            near_eye = math.exp(-(((abs(x) - .050) / .034) ** 2 + ((y - .036) / .050) ** 2))
            c = snow + (cream - snow) * smoothstep(.45, .9, t) + (edge - cream) * (t > .95)
            pts.append(p)
            cols.append(c * (1 - .42 * near_eye) + k.srgb("A8683C") * .42 * near_eye)
        loops.append(loop)
    mid = bm.verts.new((0, .022, disc(0, .022, 0)))
    pts.append(mid.co.copy())
    cols.append(snow)
    for a, c in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], c[j], c[i]))
    for i in range(n):
        bm.faces.new((loops[-1][i], loops[-1][(i + 1) % n], mid))
    # Its edge goes back into the head.
    back = [bm.verts.new((v.co.x * .96, .022 + (v.co.y - .022) * .96, v.co.z - .060)) for v in loops[0]]
    pts += [v.co.copy() for v in back]
    cols += [edge * .7] * n
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((loops[0][j], loops[0][i], back[i], back[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.z for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    h.add(bm, nw.spots(pts, cols))
    # A ruff of small stiff feathers round the disc.
    for i in range(27):
        a = 2 * math.pi * (i + .5) / 27
        x, y = heart(a)
        z = disc(x, y, 1) - .020
        l = .058 + .010 * abs(math.sin(a))
        h.add(nw.feather(l, .046, nw.SHORT, -.012), nw.plume(l, UMBER, GOLD, None, .1, .7), tr(x * .93, .022 + (y - .022) * .93, z) @ rot(z=180 - math.degrees(a)) @ rot(x=-24))
    for side in (-1, 1):
        # Black eyes, wet and very large.
        e = tr(.074 * side, .040, .136) @ rot(y=13 * side)
        h.add(vm.moved(vm.ellipsoid(.040, .045, .026, 16, 10), e), "120C0Am")
        h.add(vm.torus(.041, .0055, 18, 5), "6B4226n", e @ tr(0, 0, .004) @ vm.scl(1, 1.12, 1) @ rot(x=90))
        h.add(vm.ellipsoid(.0095, .0115, .005, 8, 5), "FFFFFFg", e @ tr(.012, .017, .0225))
        h.add(vm.ellipsoid(.0045, .0050, .003, 6, 4), "FFFFFFg", e @ tr(-.012, -.012, .0235))
        # Small tufts at the brow, and the brow itself.
        for i, (l, up) in enumerate(((.115, 148), (.088, 134))):
            h.add(nw.feather(l, .050, nw.POINT, .01), nw.plume(l, UMBER, "3E2A1C", GOLD, 0), tr(*near(.108 * side, .150, .02 - .03 * i, -.014)) @ rot(z=up * side) @ rot(x=-12))
        # His team's light, over each ear.
        d = tr(*near(.17 * side, .000, -.045, -.004)) @ rot(z=-90 * side)
        h.add(vm.cylinder(.040, .036, .020, 14, .004), HIDE, d)
        h.add(vm.cylinder(.027, .025, .010, 12), "team", d @ tr(0, .018, 0))
    # The bill: narrow, hooked, set deep under the ridge.
    bill = [((0, .020, .176), .013, .010), ((0, -.012, .200), .019, .018), ((0, -.044, .204), .016, .017), ((0, -.074, .188), .008, .010), ((0, -.088, .174), .002, .003)]
    h.add(k.sweep([p for p, _, _ in bill], (-1, 0, 0), [[(-w, -t), (-w, .2 * t), (0, t), (w, .2 * t), (w, -t)] for _, w, t in bill]), k.fade("B5822E", "F6D68A", -.085, .01, 1))
    # Lapped feathers over the crown and the back of the head.
    for y, a0, a1, n_, l, up in ((.158, 100, 260, 6, .115, 40), (.100, 82, 278, 10, .125, 26), (.030, 78, 282, 11, .125, 15), (-.045, 74, 286, 11, .125, 14)):
        for i in range(n_):
            a = lerp(a0, a1, (i + (.5 if int(y * 1000) % 2 else 0)) / (n_ - 1))
            g = math.radians(a)
            p = near(math.sin(g) * .17, y, math.cos(g) * .17 - .026, -.010)
            nw.soft(h, nw.feather(l, .078, nw.SHORT, .006), nw.plume(l, TAWNY, (GOLD, "C7A98A")[i % 2], GRAY, .1), nw.hang(p, a, up))
    # The helmet's seal shows under the chin.
    h.add(vm.band(-.185, -.150, .100, .100, 2, .020, 20), DULL + "m")


# ------------------------------------------------------------------ the vest

def vest(s):
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .14))
    # Breast: pale and speckled, back: gold.
    for q, y in enumerate((.665, .580, .495, .410, .325)):
        n = 6 + q % 2
        for i in range(n):
            a = lerp(-70, 70, i / (n - 1))
            p, _ = BODY.around(a, y - .010 * math.cos(math.radians(a)), .012)
            l = .118
            rows, paint = nw.barred(l, SNOW, "8A5E3A", 1, .74, .98, .55, tip=CREAM) if (i + q) % 2 else (None, nw.plume(l, CREAM, SNOW))
            nw.soft(t, nw.feather(l, .082, nw.SHORT, .006, rows=rows), paint, nw.hang(p, a, 11))
    for q, y in enumerate((.655, .540, .425, .310)):
        n = 6 + q % 2
        for i in range(n):
            a = lerp(104, 256, i / (n - 1))
            p, _ = BODY.around(a, y, .010)
            nw.soft(t, nw.feather(.165, .118, nw.SHORT, .006), nw.plume(.165, TAWNY, GOLD, GRAY, .1), nw.hang(p, a, 9))
    # A moon on his back: silver, cratered, his team's light round it.
    m = tr(0, .400, -.180) @ rot(y=180) @ rot(x=6)
    t.add(vm.moved(vm.ellipsoid(.092, .092, .030, 24, 8), m), SILVER + "m")
    t.add(vm.torus(.100, .013, 26, 6), "team", m @ rot(x=90))
    for x, y, r in ((.030, .026, .021), (-.034, .010, .028), (.006, -.044, .018), (.046, -.024, .011), (-.022, .056, .011)):
        z = .030 * math.sqrt(max(0, 1 - (x * x + y * y) / .0085))
        t.add(vm.torus(r, .0045, 12, 4), DULL + "mn", m @ tr(x, y, z) @ rot(x=90))
    # The crescent at the harness buckle.
    c = tr(0, .415, .188) @ rot(z=-24)
    out = [(.066 * math.cos(a), .066 * math.sin(a)) for a in np.linspace(math.radians(52), math.radians(308), 15)]
    inn = [(.024 + .050 * math.cos(a), .050 * math.sin(a)) for a in np.linspace(math.radians(290), math.radians(70), 13)]
    t.add(k.plate(out + inn, .020, .004), SILVER + "m", c, flat=True)
    # Shoulder feathers, over the arm plates.
    for name, side in (("arm_l", 1), ("arm_r", -1)):
        a_ = s.on(name, s.b.arm(name, -.29)[0])
        for q, (y, r, l, n) in enumerate(((-.010, .070, .150, 5), (.034, .060, .120, 5))):
            for i in range(n):
                a = lerp(-78, 78, i / (n - 1))
                g = math.radians(a)
                rows, paint = nw.barred(l, GOLD, UMBER, 2, .35, .98, .30)
                nw.soft(a_, nw.feather(l, .080, nw.SHORT, .0, rows=rows), paint, tr(side * math.cos(g) * r, y, math.sin(g) * r * 1.15) @ rot(y=(90 - a) * side if side > 0 else -90 + a) @ rot(x=-14))


# ------------------------------------------------------------------ the wings

def wing(s, side):
    flip = vm.scl(side, 1, 1)
    inner = s.on("_wing_l" if side > 0 else "_wing_r")
    outer = s.on("_tip_l" if side > 0 else "_tip_r", like="_wing_l" if side > 0 else "_wing_r")
    elbow, wrist, hand = Vector((.17, .16, -.035)), Vector((.36, .17, -.02)), Vector((.50, .20, .0))

    def lay(pen, p, l, w, deg, paint, rows=None, shape=nw.BROAD, tilt=0.0, bend=.0, soft=0):
        """Lays a feather from `p` pointing `deg` up from outward."""
        m = tr(*p) @ rot(z=deg + 90) @ rot(x=tilt)
        bm = nw.feather(l, w, shape, bend, cup=.04, ridge=.06, thick=.009, rows=rows)
        f = flip @ m
        back = f.inverted()
        if soft:
            nw.soft(pen, vm.moved(bm, f), lambda co: paint(back @ Vector(co)), None, f.to_3x3() @ Vector((0, 0, soft)))
        else:
            pen.add(vm.moved(bm, f), lambda co: paint(back @ Vector(co)))
    # Primaries, from the wrist and hand: long, round-tipped, barred.
    n = 8
    for i in range(n):
        t = i / (n - 1)
        l = lerp(.60, .52, t) if i else .53
        rows, paint = nw.barred(l, GOLD, "8E6236", 4, .30, .98, .30, back=UMBER, tip="F0CE92")
        lay(outer, hand.lerp(wrist, t) + Vector((0, 0, -.006 * i)), l, .118, lerp(38, -46, t), paint, rows, bend=-.05)
    # Secondaries along the forearm and elbow.
    n = 7
    for i in range(n):
        t = i / (n - 1)
        l = lerp(.50, .36, t)
        rows, paint = nw.barred(l, "EBC183", "8E6236", 3, .35, .98, .30, back=UMBER, tip=CREAM)
        p = wrist.lerp(elbow, min(1, t * 1.7)).lerp(Vector((.03, .04, -.02)), max(0, t * 1.7 - 1) / .7)
        lay(inner, p + Vector((0, 0, -.010 - .006 * i)), l, .112, lerp(-52, -98, t), paint, rows, bend=-.03)
    # Coverts in front and behind: white below, gold and gray above.
    for z, low, high, tl in ((.016, SNOW, CREAM, 5), (-.062, TAWNY, GOLD, -5)):
        for r, (cnt, l) in enumerate(((6, .25), (5, .16))):
            for i in range(cnt):
                t = i / (cnt - 1)
                pen, p, d = (outer, hand.lerp(wrist, t / .45), lerp(28, -34, t / .45)) if t < .45 else (inner, wrist.lerp(Vector((.05, .07, -.02)), (t - .45) / .55), lerp(-50, -92, (t - .45) / .55))
                paint = nw.plume(l, low, high, "C9A06A", .1)
                lay(pen, p + Vector((0, .010 + .012 * r, z + (.010 * r + .003 * i) * (1 if z > 0 else -1))), l, .108, d, paint, None, nw.SHORT, tl, soft=-1 if z > 0 else 1)
    # The arm of the wing, feathered short, with his team's light on it.
    for pen, a, b_, r0, r1 in ((inner, Vector((-.02, -.01, -.02)), elbow, .046, .040), (inner, elbow, wrist, .040, .034), (outer, wrist, hand + Vector((.03, .02, .01)), .034, .014)):
        pen.add(vm.moved(vm.tube([a, a.lerp(b_, .5) + Vector((0, .008, 0)), b_], r0, 8, [r0, (r0 + r1) / 2, r1]), flip), k.fade(TAWNY, "F2D8A6", -.02, .22, 1))
    for pen, pts in ((inner, (elbow, elbow.lerp(wrist, .5), wrist)), (outer, (wrist, wrist.lerp(hand, .6), hand))):
        pen.add(vm.moved(vm.tube([p + Vector((0, .038, -.006)) for p in pts], .012, 6), flip), "team")
    # A leather cuff and buckle where the wing meets the harness.
    inner.add(vm.moved(vm.moved(vm.cylinder(.056, .052, .060, 14, .008), tr(.02, .01, -.022) @ rot(z=-46)), flip), HIDE)


def tail(s):
    f = s.on("_fan")
    f.add(k.block(.150, .050, .050, .010), HIDE, flat=True)
    for i, (a, l) in enumerate(((-34, .32), (34, .32), (-20, .38), (20, .38), (-7, .42), (7, .42))):
        rows, paint = nw.barred(l, GOLD, "8E6236", 3, .34, .98, .30, back=SNOW, tip=CREAM)
        f.add(nw.feather(l, .122, nw.BROAD, -.03, rows=rows), paint, tr(-.0026 * a, 0, -.014 - .006 * i) @ rot(y=180) @ rot(x=-22) @ rot(z=a))


# ------------------------------------------------------------------ talons

def claw(pen, m, l, r=.017):
    """A black claw along -Y, hooking toward +Z's far side."""
    pts = [(0, 0, 0), (0, -l * .40, l * .17), (0, -l * .75, l * .14), (0, -l, -l * .05)]
    pen.add(vm.tube(pts, r, 7, [r * .80, r, r * .62, r * .06]), "3A3338m", m)


def feet(s, name, side):
    thigh, shin = s.b.leg(name, -.46, -.84)
    f = s.on(name, shin)
    # Feather breeches, white and loose, down to the ankle.
    knee = s.on(name, vm.split(thigh, shin, -.46, .10))
    for q, (y, rx, rz, n, l) in enumerate(((-.655, .072, .080, 9, .175), (-.540, .080, .090, 9, .185), (-.430, .084, .094, 8, .185))):
        for i in range(n):
            a = 360 * (i + .5 * (q % 2)) / n
            g = math.radians(a)
            nw.soft(f if q < 2 else knee, nw.feather(l, .080, nw.SHORT, .008), nw.plume(l, "D8B98A", SNOW, None, .0, .6), nw.hang((math.sin(g) * rx, y, math.cos(g) * rz), a, 9))
    # Scaled ankles and toes: three in front, one behind.
    floor = -.945
    scale = lambda co: tuple(k.srgb("D9A24A") * (.80 + .20 * math.cos(math.sqrt(co[1] ** 2 + co[2] ** 2) * 230)))
    f.add(vm.loft([(-.780, .046, .048, 2.2), (-.845, .044, .050, 2.2), (-.885, .056, .070, 2.4, 0, .010), (floor + .028, .058, .080, 2.4, 0, .014)], 12, cap0=0, cap1=.3), scale)
    f.add(vm.band(-.842, -.806, .062, .066, 2.1, .018, 14), HIDE)
    f.add(vm.band(-.832, -.816, .066, .070, 2.1, .010, 14), "team")
    for a, l in ((-27, .150), (0, .170), (27, .150), (180, .085)):
        m = tr(0, floor, .020) @ rot(y=a)
        toe = [Vector((0, .044, .030)), Vector((0, .050, .030 + l * .45)), Vector((0, .032, .030 + l * .80)), Vector((0, .027, .030 + l))]
        f.add(vm.tube([m @ p for p in toe], .025, 8, [.030, .026, .025, .019]), scale)
        f.add(vm.tube([m @ Vector((0, y, .030 + l + z)) for y, z in ((.032, -.012), (.037, .024), (.022, .054), (.002, .066))], .013, 6, [.014, .015, .009, .001]), "2A2428m")


def talon(s):
    """The pile driver: a leather sheath, silver rings, and three claws that
    open and drive home."""
    p = s.on("_piton")
    X = -.09
    p.add(vm.loft([(.175, .044, .050, 2.6, X), (.120, .052, .060, 2.6, X), (-.060, .050, .060, 2.6, X), (-.135, .042, .052, 2.6, X)], 14, cap0=.2, cap1=.3), HIDE)
    for y in (.118, -.070):
        p.add(vm.band(y - .014, y + .014, .058, .066, 2.6, .014, 16, X), SILVER + "m")
        p.add(k.block(.110, .024, .100, .004), HIDE, tr(-.020, y, 0), flat=True)
    p.add(vm.tube([(X - .050, .100, 0), (X - .056, .025, 0), (X - .050, -.052, 0)], .009, 5), "team")
    for i in range(5):
        l = .105 - .008 * i
        rows, paint = nw.barred(l, GOLD, UMBER, 1, .6, .95, .5)
        p.add(nw.feather(l, .052, nw.SHORT, .0, rows=rows), paint, tr(X - .046, .165 - .045 * i, 0) @ rot(y=-90) @ rot(x=-16))
    p.add(vm.ellipsoid(.042, .034, .048, 12, 8), SILVER + "m", tr(X, -.142, 0))
    for i in range(3):
        c = s.on("_claws[%d]" % i)
        way = 1 if i < 2 else -1
        m = rot(y=(0 if i < 2 else 180) + (22, -22, 0)[i]) @ rot(x=16)
        c.add(vm.ellipsoid(.022, .026, .022, 8, 6), "D9A24A")
        c.add(vm.tube([m @ Vector(q) for q in ((0, 0, 0), (0, -.045, .026), (0, -.080, .026))], .016, 7, [.019, .017, .016]), "D9A24A")
        c.add(vm.tube([m @ Vector(q) for q in ((0, -.068, .028), (0, -.120, .042), (0, -.170, .032), (0, -.214, -.010))], .015, 7, [.015, .017, .011, .001]), SILVER + "m")


def build(b):
    s = Skin(b, __file__)

    def change(p):
        i = p["i"]
        if i in (24, 25, 28, 29, 13, 176, 201, 236, 263):  # webbing
            p["color"] = lambda co: tuple(k.srgb(HIDE))
        elif i in (15, 18, 21):
            p["color"] = lambda co: tuple(k.srgb("7A5636"))
        elif p["role"] == dg.PAINT and ("plate_on" in p["by"] or i in (177, 202, 239, 266, 237, 264)):
            p["color"] = k.fade("8A6034", GOLD, -.5, .1, 1)
        elif i in (252, 267):  # gloves
            p["color"] = lambda co: tuple(k.srgb("4A3222"))
        elif i in (40, 44):
            p["color"] = lambda co: tuple(k.srgb(SILVER))
    legs = list(range(179, 193)) + list(range(204, 221)) + [193, 221]
    s.body(drop=["helmet", "shield", "chute", "canopy", "@_pistons[0]", "@_pistons[1]"] + list(range(3, 12)) + [2, 26, 27, 30, 31, 32, 33, 34, 35, 36, 37, 173, 198, 194, 195, 196, 222, 223, 224, 225, 226, 228, 229, 230, 231,
           233, 234, 235, 240, 251, 255, 256, 257, 258, 260, 261, 262] + list(range(241, 251)) + legs + list(range(268, 289)), change=change)
    mask(s)
    vest(s)
    wing(s, 1)
    wing(s, -1)
    tail(s)
    feet(s, "leg_l", 1)
    feet(s, "leg_r", -1)
    talon(s)
