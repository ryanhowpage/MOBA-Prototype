"""Music Box Ballerina (Deep Space): Orrery as the dancer of a music box.

A porcelain doll on pointe: gold ball joints, a satin bodice, a tutu of five
ruffled layers and a small gold crown round her bun. The sun is still in her
chest and the winding key in her back; her worlds are pearls now, and the wheel
behind her head is a music box's disc. She stands on the box's round lid, its
crank turning at her side.
"""

import math

import bmesh
import vm
from skinkit import Skin, turned
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import orrery as o

GOLD, GOLD_LT = "E3B04Bm", "F6D68Am"
SATIN, ROSE, BLUSH = "F4A9C4", "D9628C", "FBD3DF"
CREAM, PORCELAIN = "FFF3EC", "FFE9DC"
HAIR, HAIR_LT = "6B3A24", "A9683F"
PEARL = "FFF6F2m"


def mix(a, c, t):
    return tuple(k.srgb(a) * (1 - t) + k.srgb(c) * t)


def heart(size, deep):
    pts = []
    for i in range(12):
        t = 2 * math.pi * i / 12
        pts.append((size * math.sin(t) ** 3, size * (.8125 * math.cos(t) - .3125 * math.cos(2 * t) - .125 * math.cos(3 * t) - .0625 * math.cos(4 * t))))
    return vm.slab(pts[::-1], deep, 0)


def bead(r):
    return vm.ellipsoid(r, r, r, 6, 4)


def bow(p, m, size, color=SATIN, knot=ROSE):
    """Two loops and a knot, facing +Z."""
    n = 8 if size > .1 else 5
    if size < .1:
        color, knot = color + "n", knot + "n"
    for s in (-1, 1):
        rows = []
        for i in range(n + 1):
            t = i / n
            a = 2 * math.pi * t
            out = math.sin(math.pi * t) ** .8
            z = .20 * math.sin(a) * out
            w = lerp(.14, .52, out ** 1.3) * (1 - .30 * max(0, out - .8) / .2)
            rows.append([(s * size * out, size * (v * w + .10 * out - .10 * v * v * out), size * z) for v in ((-1, 0, 1) if size > .1 else (-1, 1))])
        face, back = k.shell(rows, size * .05)
        p.add(vm.merge(face, back), color, m)
    p.add(vm.ellipsoid(size * .17, size * .20, size * .15, 8 if size > .1 else 6, 4), knot, m)


# ------------------------------------------------------------------ head

FACE = (.122, .146, .124)


def on_face(x, y, lift=0.0):
    t = smoothstep(.02, -.14, y)
    rx, ry, rz = FACE[0] * (1 - .30 * t), FACE[1], FACE[2]
    z = rz * math.sqrt(max(.02, 1 - (x / rx) ** 2 - (y / ry) ** 2))
    return Vector((x, y, z + lift))


def head(s):
    p = s.on("head")

    def chin(co):
        t = smoothstep(.02, -.14, co.y)
        nose = .013 * math.exp(-((co.x / .013) ** 2) - ((co.y + .012) / .024) ** 2) * (co.z > 0)
        return Vector((co.x * (1 - .30 * t), co.y, co.z * (1 - .10 * t * (co.z < 0)) + nose))

    def skin(co):
        r = min(math.hypot(abs(co.x) - .058, (co.y + .036) * 1.25) / .040, 1.0)
        return mix("F79AAE", PORCELAIN, smoothstep(.1, 1.0, r)) if co.z > 0 else mix(PORCELAIN, PORCELAIN, 0)
    p.add(vm.deform(vm.ellipsoid(*FACE, 24, 16), chin), skin)
    # The seams of a doll's jaw, and a painted rosebud mouth.
    for e in (-1, 1):
        p.add(vm.tube([on_face(e * x, y, .001) for x, y in ((.030, -.066), (.031, -.088), (.027, -.112))], .0018, 3), "C98A8An")
        p.add(vm.ellipsoid(.0105, .0065, .006, 8, 4), "D6456Bn", tr(*on_face(e * .0068, -.066, .000)) @ rot(z=-14 * e))
    p.add(vm.ellipsoid(.0125, .0060, .006, 8, 4), "E86A8An", tr(*on_face(0, -.0735, .000)))
    # Eyes: lit half moons under heavy lashes.
    for e in (-1, 1):
        c = on_face(e * .046, .010, .000)
        m = tr(*c) @ rot(y=21 * e) @ rot(x=-3)
        lens = [(-.027, .003), (-.024, -.011), (-.014, -.020), (0, -.023), (.014, -.020), (.024, -.011), (.027, .003), (.014, .014), (0, .018), (-.014, .014)]
        p.add(vm.slab([(x * 1.10, y * 1.10) for x, y in lens], .010, 0), "3A2030n", m @ tr(0, 0, -.003), flat=True)
        p.add(vm.slab(lens, .013, 0), "FFFBF8n", m, flat=True)
        for rad, z, c in ((.0165, .0070, "B4446Cn"), (.0125, .0080, "F08CB4n"), (.0080, .0090, "2A1424n")):
            p.add(vm.cylinder(rad, rad, .004, 12), c, m @ tr(-.001 * e, -.002, z) @ rot(x=90) @ tr(0, -.002, 0), flat=True)
        p.add(vm.ellipsoid(.0048, .0048, .002, 6, 4), "core", m @ tr(.006, .005, .0112))
        lid = [Vector((e * x, y, .006)) for x, y in ((-.031, .002), (-.019, .014), (0, .020), (.020, .015), (.036, .004))]
        p.add(vm.tube(lid, .005, 4, [.002, .0048, .0055, .0050, .0025]), "3A2030n", m)
        for x, y, dx, dy in ((.021, .014, .010, .012), (.030, .008, .013, .008), (.036, .002, .012, .003)):
            p.add(vm.tube([Vector((e * x, y, .006)), Vector((e * (x + dx), y + dy, .010))], .003, 3, [.003, .0008]), "3A2030n", m)
        p.add(vm.tube([on_face(e * x, y, .001) for x, y in ((.026, .047), (.044, .059), (.066, .054))], .003, 4, [.0032, .0036, .0012]), "8A5236n")
        # Pearl earrings.
        q = tr(e * .117, -.050, -.004)
        p.add(bead(.010), GOLD, q)
        p.add(vm.ellipsoid(.014, .018, .014, 7, 5), PEARL, q @ tr(0, -.026, 0))
    # Hair: swept back from the brow in strands to a bun on the crown of her head.
    bun = Vector((0, .955, -.297)).normalized()

    def lock(i, t, n):
        f = 2 * math.pi * i / n
        up = .5 + .5 * math.cos(f)
        th = math.radians(lerp(112, 47, up ** 1.1) + 5 * math.cos(2 * f))
        d0 = Vector((math.sin(f) * math.sin(th), math.cos(f) * math.sin(th), math.cos(th)))
        w = d0.angle(bun)
        d = (d0 * math.sin((1 - t) * w) + bun * math.sin(t * w)) / math.sin(w)
        puff = .010 + .013 * math.sin(math.pi * min(t * 1.15, 1)) + .0045 * math.cos(math.pi * i) * (1 - t * .5)
        return Vector((d.x * (.125 + puff), d.y * (.146 + puff) + .002, d.z * (.126 + puff)))
    n = 34
    rows = [[lock(i, t, n) for t in (0, .12, .32, .56, .80, .96)] for i in range(n + 1)]
    out, lin = k.shell(rows, .010)

    def shine(co):
        a = .5 + .5 * math.sin(math.atan2(co.x, co.y + .1) * 17)
        return mix(HAIR, HAIR_LT, .25 + .45 * a * smoothstep(-.10, .14, co.y))
    p.add(out, shine)
    # The bun, coiled.
    m = tr(0, .196, -.050) @ rot(x=-16)

    def coil(co):
        a = math.atan2(co.x, co.z)
        r = 1 + .075 * math.cos(6 * a + 42 * co.y)
        return Vector((co.x * r, co.y, co.z * r))
    p.add(vm.deform(vm.ellipsoid(.078, .064, .078, 24, 10), coil), lambda co: mix(HAIR, HAIR_LT, .5 + .5 * math.cos(6 * math.atan2(co.x, co.z) + 42 * co.y)), m)
    # Neck: porcelain, with a satin choker.
    p.add(vm.lathe([(.047, -.235), (.038, -.205), (.036, -.150), (.044, -.095)], 14, False, False), PORCELAIN)
    p.add(vm.band(-.192, -.170, .043, .043, 2, .008, 16), ROSE + "n")
    p.add(vm.ellipsoid(.013, .013, .010, 8, 5), PEARL, tr(0, -.182, .046))


def crown(s):
    p = s.on("_crown", like="head")
    m = tr(0, .172, -.044) @ rot(x=-16)
    spires, per = 7, 4
    n = spires * per

    def at(i, v):
        cell = abs((i % per) / per * 2 - 1)
        h = .034 + .060 * cell ** 2.0
        a = 2 * math.pi * (i + per / 2) / n
        r = .092 + .016 * v * h / .09
        return (math.sin(a) * r, v * h, math.cos(a) * r)
    out, lin = k.shell([[at(i, v) for v in (0, .45, 1)] for i in range(n + 1)], .010)
    p.add(out, GOLD, m)
    p.add(lin, "A8782Cm", m)
    p.add(vm.torus(.095, .0075, 28, 4), GOLD_LT, m @ tr(0, .003, 0))
    for w in range(spires):
        a = 2 * math.pi * (w * per + per / 2) / n + math.pi * per / n * 0
        i = w * per
        x, y, z = at(i, 1)
        p.add(vm.ellipsoid(.0125, .0125, .0125, 7, 5), PEARL, m @ tr(x, y + .008, z))
        b = 2 * math.pi * (w * per + per) / n
        p.add(vm.ellipsoid(.0095, .0120, .006, 7, 4), "FF7FB2g", m @ tr(math.sin(b) * .103, .022, math.cos(b) * .103) @ rot(y=math.degrees(b)))


def disc(s):
    """The wheel behind her head: a gold music disc, scalloped, with hearts."""
    p = s.on("_gear")
    n = 60

    def ring(r0, r1, z):
        bm = bmesh.new()
        vs = []
        for i in range(n):
            a = 2 * math.pi * i / n
            c, d = math.sin(a), math.cos(a)
            ro = r1(a) if callable(r1) else r1
            vs.append([bm.verts.new((c * r, d * r, q)) for r, q in ((r0, -z), (ro - .006, -z), (ro, 0), (ro - .006, z), (r0, z))])
        for x, y in zip(vs, vs[1:] + vs[:1]):
            for j in range(5):
                bm.faces.new((x[j], x[(j + 1) % 5], y[(j + 1) % 5], y[j]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return bm
    p.add(ring(.236, lambda a: .296 + .026 * abs(math.sin(6 * a)), .013), GOLD)
    n = 32
    p.add(ring(.236, .286, .0165), ROSE + "n")
    for r in (.240, .284):
        p.add(vm.torus(r, .0068, 32, 4), GOLD_LT, rot(x=90))
    for i in range(12):
        a = 30.0 * i
        at = o.round_pt(a + 15, .322)
        p.add(bead(.0125), PEARL, tr(*at))
        c = tr(*o.round_pt(a, .262)) @ rot(z=-a)
        if i % 2 == 0:
            p.add(heart(.021, .046), GOLD_LT + "n", c, flat=True)
        else:
            p.add(bead(.010), PEARL + "n", c @ tr(0, 0, .016))
            p.add(bead(.010), PEARL + "n", c @ tr(0, 0, -.016))
    # Curled spokes to a heart at the hub, as pretty from behind.
    for i in range(8):
        pts = []
        for j in range(7):
            t = j / 6
            pts.append(Vector((.034 * math.sin(2 * math.pi * t) * (1 - .3 * t), lerp(.06, .236, t), 0)))
        p.add(vm.tube(pts, .006, 4, [lerp(.0085, .0055, j / 6) for j in range(7)]), GOLD, rot(z=-45 * i))
    p.add(vm.lathe([(.078, -.014), (.082, 0), (.078, .014)], 24), GOLD, rot(x=-90))
    p.add(heart(.050, .046), "FF8FB8g", tr(0, .004, -.004), flat=True)


# ------------------------------------------------------------------ body

BODICE = k.Skin([(.655, .152, .112), (.60, .178, .131), (.54, .186, .140), (.48, .184, .144), (.40, .160, .128), (.33, .134, .112), (.26, .118, .100), (.19, .114, .097), (.12, .130, .108), (.05, .160, .126)], 2.25)


def body(s):
    b = s.b
    torso, hips = b.bone("torso"), b.bone("hips")
    waist = vm.split(torso, hips, .15, .14)
    p = s.on("torso", waist)
    # Porcelain shoulders above the satin.
    chest = k.Skin([(.735, .046, .044), (.715, .062, .056), (.695, .112, .082), (.665, .150, .106), (.60, .170, .124), (.52, .172, .130)], 2.2)
    p.add(chest.mesh(24, cap0=None, cap1=None), PORCELAIN)

    def top(a):
        a = (a + 180) % 360 - 180
        f = max(0.0, math.cos(math.radians(a)))
        return .588 + .040 * f ** .5 * abs(math.sin(math.radians(min(abs(a), 45) * 2))) - .020 * f ** 6 - .035 * max(0.0, -math.cos(math.radians(a)))
    n = 32
    vs = (0, .14, .30, .46, .62, .80, 1)
    rows = [[BODICE.around(360 * i / n, lerp(.05, top(360 * i / n), v), .004)[0] for v in vs] for i in range(n + 1)]
    out, lin = k.shell(rows, .009)

    def satin(co):
        a = math.degrees(math.atan2(co.x, co.z))
        gloss = .5 + .5 * math.cos(math.radians(a * 2 - 50))
        c = mix(SATIN, BLUSH, .75 * gloss * smoothstep(.1, .5, co.y))
        front = smoothstep(24, 17, abs(a) * (.6 + .8 * smoothstep(.10, .40, co.y)) ** -1)
        return tuple(k.srgb(CREAM) * front + (1 - front) * k.srgb("%02X%02X%02X" % tuple(int(min(1, max(0, x)) * 255) for x in c)))
    p.add(out, satin)
    # Boning, laces down the front, and a frill along the neckline.
    for a in (58, 96, 138, 170, -58, -96, -138, -170):
        p.add(vm.tube([BODICE.around(a, lerp(.06, top(a), v), .007)[0] for v in (0, .2, .4, .6, .8, 1)], .0042, 3), ROSE + "n")
    for e in (-1, 1):
        edge = lambda y: e * 17 * (.6 + .8 * smoothstep(.10, .40, y))
        p.add(vm.tube([BODICE.around(edge(y), y, .008)[0] for y in (.06, .13, .20, .27, .34, .40)], .0055, 4), GOLD)
        for j in range(4):
            y0, y1 = .10 + .065 * j, .145 + .065 * j
            p.add(vm.tube([BODICE.around(-edge(y0) * .9, y0, .009)[0], BODICE.around(0, (y0 + y1) / 2, .013)[0], BODICE.around(edge(y1) * .9, y1, .009)[0]], .0036, 3), ROSE + "n")
    m = 54
    frill = []
    for i in range(m + 1):
        a = 360 * i / m
        w = .011 * math.cos(math.pi * i / 1.5)
        frill.append([BODICE.around(a, top(a) + dy, .008 + d + w * f)[0] for dy, d, f in ((-.012, 0, 0), (.004, .008, .6), (-.014, .024, 1.0))])
    face, back = k.shell(frill, .005)
    p.add(vm.merge(face, back), CREAM)
    # The sash: team light between two gold cords.
    p.add(k.sweep([BODICE.around(15 * i, .185, .010)[0] for i in range(24)], (0, 1, 0), k.ring_pts(.018, .012, 6), True), "team")
    for y in (.160, .210):
        p.add(k.sweep([BODICE.around(15 * i, y, .010)[0] for i in range(24)], (0, 1, 0), k.ring_pts(.0075, .0095, 4), True), GOLD)
    # Petals of gold round the sun.
    for i in range(12):
        a = 30 * i + 15
        c = o.round_pt(a, .118) + Vector((0, .48, 0))
        c, nn = BODICE.on(c.x, c.y, .012)
        p.add(vm.ellipsoid(.014, .022, .008, 7, 4), GOLD_LT + "n" if i % 2 else PEARL + "n", tr(*c) @ rot(y=math.degrees(math.atan2(nn.x, nn.z))) @ rot(z=-a))


def tutu(s):
    p = s.on("_skirt", like="hips")
    # (outer radius, height at the waist, droop, waves, depth of the waves, color low, high)
    layers = [(.440, .098, .020, 14, .011, SATIN, BLUSH), (.525, .078, .046, 16, .015, BLUSH, CREAM), (.555, .054, .078, 17, .017, SATIN, BLUSH), (.530, .026, .106, 16, .017, BLUSH, CREAM), (.465, -.002, .122, 14, .016, ROSE, SATIN)]

    def pt(q, a, v, lift=0.0):
        r1, y0, droop, waves, amp, _, _ = layers[q]
        r = lerp(.125, r1, v)
        w = math.sin(waves * a + q * 1.7) * amp * v ** 1.6
        return Vector((math.sin(a) * (r + .3 * w), y0 + .030 * math.sin(math.pi * v) - droop * v ** 1.7 + w + lift, math.cos(a) * (r + .3 * w)))
    for q, (r1, y0, droop, waves, amp, low, high) in enumerate(layers):
        n = waves * 4
        out, lin = k.shell([[pt(q, 2 * math.pi * i / n, v) for v in ((0, .5, 1) if q else (0, .4, .75, 1))] for i in range(n + 1)], .006)
        p.add(out, lambda co, r1=r1, low=low, high=high: mix(low, high, smoothstep(.35 * r1, r1, math.hypot(co.x, co.z))))
        p.add(lin, high + "n")
        if q == 0:
            p.add(k.sweep([pt(0, 2 * math.pi * i / n, 1, .003) for i in range(n)], (0, 1, 0), k.ring_pts(.0062, .0062, 3), True), GOLD)
    # The team's ribbon, run through the widest tulle, and pearls sewn on the satin.
    n = 64
    p.add(k.sweep([pt(1, 2 * math.pi * i / n, .925, .006) for i in range(n)], (0, 1, 0), k.ring_pts(.007, .017, 4), True), "team")
    for i in range(10):
        a = 2 * math.pi * (i + .5) / 10
        p.add(bead(.013), PEARL + "n", tr(*pt(0, a, .80, .006)))
        c = pt(0, 2 * math.pi * i / 10, .56, .010)
        p.add(heart(.022, .010), ROSE + "n", tr(*c) @ rot(y=36 * i) @ rot(x=-86) @ rot(z=180), flat=True)


def back_bow(s):
    p = s.on("_bow", like="torso")
    m = tr(0, .200, -.150) @ rot(y=180) @ rot(x=14)
    bow(p, m, .185)
    for e in (-1, 1):
        path = [Vector((e * x, y, z)) for x, y, z in ((.010, .190, -.160), (.045, .155, -.225), (.085, .130, -.330), (.115, .092, -.455), (.130, -.030, -.565), (.135, -.175, -.580))]
        rows = [[q + Vector((d * w, 0, 0)) for d in (-1, 0, 1)] for q, w in zip(path, (.018, .030, .038, .042, .045, .048))]
        rows[-1][1] = rows[-1][1] + Vector((0, .040, 0))
        a, c = k.shell(rows, .006)
        p.add(a, SATIN)
        p.add(c, ROSE + "n")


# ------------------------------------------------------------------ limbs

def leg(s, name, e):
    thigh, shin = s.b.leg(name, -.49, -.88)
    knee = vm.split(thigh, shin, -.49, .07)
    p, low = s.on(name, knee), s.on(name, shin)
    p.add(vm.ellipsoid(.064, .064, .064, 10, 7), GOLD, tr(0, -.02, 0))
    p.add(vm.loft([(-.03, .060, .064, 2.1), (-.12, .068, .072, 2.1), (-.28, .056, .060, 2.1), (-.40, .044, .047, 2.1), (-.455, .042, .044, 2.1)], 14, cap0=0, cap1=0), CREAM)
    p.add(vm.ellipsoid(.043, .043, .043, 10, 7), GOLD, tr(0, -.488, .002))
    p.add(vm.torus(.043, .006, 12, 4), GOLD_LT, tr(0, -.442, 0))
    low.add(vm.loft([(-.520, .038, .041, 2.1), (-.56, .044, .049, 2.1, 0, -.004), (-.64, .047, .055, 2.1, 0, -.010), (-.74, .036, .040, 2.1, 0, -.004), (-.84, .027, .029, 2.1)], 14, cap0=0, cap1=0), CREAM)
    low.add(vm.torus(.040, .006, 12, 4), GOLD_LT, tr(0, -.528, 0))
    # On pointe: a satin shoe with a flat toe, its ribbons crossed up the calf.
    shoe = [(0, -.822, -.004), (0, -.862, -.006), (0, -.892, .008), (0, -.922, .034), (0, -.950, .060), (0, -.972, .078)]
    low.add(vm.tube(shoe[1:], .03, 12, [.034, .039, .040, .034, .027]), lambda co: mix(ROSE, SATIN, smoothstep(-.965, -.90, co.y)))
    low.add(vm.torus(.034, .0055, 14, 4), ROSE, tr(0, -.862, -.004) @ rot(x=14))
    for a0 in (0, 180):
        pts = []
        for j in range(12):
            t = j / 11
            y = lerp(-.862, -.660, t)
            a = math.radians(a0 + 300 * t)
            r = lerp(.031, .049, smoothstep(-.86, -.68, y)) + .002
            pts.append(Vector((math.sin(a) * r, y, math.cos(a) * r * 1.1 - .008 * smoothstep(-.86, -.68, y))))
        low.add(vm.tube(pts, .0052, 4), ROSE + "n")
    bow(low, tr(0, -.655, .046), .040, SATIN, ROSE)


def arm(s, name, hand, e):
    b = s.b
    upper, fore = b.arm(name, -.32)
    elbow = vm.split(upper, fore, -.32, .07)
    p, u, h = s.on(name, elbow), s.on(name, upper), s.on(hand)
    u.add(vm.ellipsoid(.054, .054, .054, 10, 7), GOLD, tr(0, -.004, 0))
    p.add(vm.loft([(-.03, .040, .042, 2.1), (-.12, .040, .042, 2.1), (-.24, .032, .033, 2.1), (-.285, .030, .030, 2.1)], 12, cap0=0, cap1=0), PORCELAIN)
    p.add(vm.ellipsoid(.034, .034, .034, 10, 7), GOLD, tr(0, -.32, 0))
    # A puff of satin off the shoulder, its frill below.
    g = tr(.016 * e, -.028, 0) @ rot(z=-14 * e)

    def puffed(co):
        a = math.atan2(co.x, co.z)
        r = 1 + .055 * math.cos(9 * a) * smoothstep(.09, .03, abs(co.y))
        return Vector((co.x * r, co.y, co.z * r))
    u.add(vm.deform(vm.lathe([(.040, -.080), (.074, -.066), (.094, -.030), (.096, .006), (.078, .044), (.046, .066)], 27), puffed), lambda co: mix(SATIN, BLUSH, smoothstep(-.06, .06, co.y)), g)
    m = 30
    rows = [[(math.sin(t) * r * (1 + d * math.cos(10 * t)), y + .006 * math.cos(10 * t) * d * 10, math.cos(t) * r * (1 + d * math.cos(10 * t))) for y, r, d in ((-.070, .046, 0), (-.092, .070, .05), (-.112, .086, .09))]
            for t in [2 * math.pi * i / m for i in range(m + 1)]]
    face, back = k.shell(rows, .005)
    u.add(vm.merge(face, back), CREAM, g)
    u.add(vm.torus(.049, .0065, 14, 4), GOLD, g @ tr(0, -.074, 0))
    # Forearm and hand: porcelain, a satin cuff at the wrist.
    h.add(vm.loft([(.235, .029, .029, 2.1), (.18, .035, .036, 2.1), (.09, .029, .031, 2.1), (.02, .021, .025, 2.1)], 12, cap0=0, cap1=0), PORCELAIN)
    h.add(k.open_hand(e, .8 if e > 0 else 1.15, .98), PORCELAIN, tr(0, .020, 0))
    rows = [[(math.sin(t) * r * (1 + d * math.cos(8 * t)), y, math.cos(t) * r * (1 + d * math.cos(8 * t))) for y, r, d in ((.050, .030, 0), (.066, .046, .05), (.086, .060, .10))]
            for t in [2 * math.pi * i / 24 for i in range(25)]]
    face, back = k.shell(rows, .005)
    h.add(vm.merge(face, back), CREAM)
    h.add(vm.band(.038, .058, .033, .035, 2, .008, 14), ROSE)
    bow(h, tr(e * .040, .050, .004) @ rot(y=90 * e), .040, SATIN, GOLD)


# ------------------------------------------------------------------ worlds and the box

def pearls(s):
    for i in range(3):
        p = s.on("_planets[%d]" % i)
        r, size = .6 + i * .17, .1 - i * .015
        bow(p, tr(0, size + .036, r) @ rot(y=90), .058 - i * .006, SATIN, ROSE)
        p.add(vm.lathe([(.010, -.026), (.024, -.016), (.030, 0), (.024, .016), (.010, .026)], 8), PEARL, tr(0, 0, lerp(.30, r - size - .026, .52)) @ rot(x=90))


def box(s):
    p = s.on("_box")
    p.add(turned([(.400, .002), (.438, .004), (.444, .012), (.436, .020), (.420, .024)], 32), GOLD)
    p.add(vm.lathe([(.418, .018), (.418, .056)], 32, False, False), ROSE)
    p.add(turned([(.416, .050), (.432, .054), (.434, .062), (.424, .069), (.324, .071)], 32), GOLD)
    p.add(vm.torus(.4235, .0095, 32, 5), "team", tr(0, .037, 0))
    p.add(vm.lathe([(.400, .068), (.398, .0728), (.20, .0730), (.0, .0730)], 32, False, False), lambda co: mix(BLUSH, CREAM, smoothstep(.10, .38, math.hypot(co.x, co.z))) if math.hypot(co.x, co.z) < .39 else mix(CREAM, CREAM, 0))
    # A rose of gold inlaid in the lid, which shows that it turns.
    p.add(k.sweep([(math.sin(math.radians(11.25 * i)) * .345, .0735, math.cos(math.radians(11.25 * i)) * .345) for i in range(32)], (0, 1, 0), k.ring_pts(.002, .006, 4), True), GOLD + "n")
    for i in range(8):
        p.add(heart(.036, .006), (ROSE if i % 2 else SATIN) + "n", rot(y=45 * i) @ tr(0, .0735, .285) @ rot(x=-90), flat=True)
        p.add(bead(.010), PEARL + "n", rot(y=45 * i + 22.5) @ tr(0, .074, .375))
    q = s.on("_crank")
    q.add(vm.cylinder(.030, .026, .018, 12), GOLD, tr(-.030, 0, 0) @ rot(z=-90))
    q.add(vm.cylinder(.011, .011, .075, 8), GOLD, tr(-.020, 0, 0) @ rot(z=-90))
    q.add(vm.tube([(.050, 0, 0), (.060, .018, 0), (.060, .080, 0), (.064, .092, 0), (.080, .096, 0)], .010, 6), GOLD_LT)
    q.add(vm.ellipsoid(.030, .021, .021, 10, 7), PEARL, tr(.100, .096, 0))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["leg", "arm", "skirt", "bell", "halo", "head", *range(26, 36), *range(42, 61), 257, *range(261, 268), 271, *range(275, 279), 283, *range(287, 296)])
    head(s)
    crown(s)
    disc(s)
    body(s)
    tutu(s)
    back_bow(s)
    leg(s, "leg_l", 1)
    leg(s, "leg_r", -1)
    arm(s, "arm_l", "hand_l", 1)
    arm(s, "arm_r", "hand_r", -1)
    # The pearl her right hand casts with.
    h = s.on("hand_r")
    c = tr(.046, -.074, .006)
    h.add(vm.ellipsoid(.046, .046, .046, 12, 8), "var:_hand_mat", c)
    h.add(vm.torus(.049, .0055, 14, 3), GOLD, c @ rot(z=28))
    pearls(s)
    box(s)
