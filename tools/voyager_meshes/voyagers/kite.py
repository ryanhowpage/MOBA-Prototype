"""Kite, Marksman (Drifters): the drone handler from the Scrap Belts.

Made by Opus 5.6 (Dec 2026): a slight, quick pilot in a sand canvas flight
suit under a cropped jade jacket. A sealed helmet with a swept crest, a dark
visor and one mint chevron of light; a wrist controller and a kite handle in
the raised steering hand; buoy batteries on the belt; heel jets. The rack on
the back holds three empty kite-shaped sockets, and two bowed kite tails hang
from it. The three drones are little kites themselves: four sail panels on
dark spars, a mint eye, wingtip thrusters and a tail. No two are patched alike.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT, SUIT_S = "hull+ink", "hull"
JADE, JADE_S = "paint2+ink", "paint2"
DARK, DARK_S = "trim+ink", "trim"
MINT_S = "accent"  # mint paint, not a light
PAINT = "rgb:FFFFFF"  # colored per vertex, no outline
STEEL = "rgb:A9AFA8+metal"
CREAM, GOLD, RUST = "F6EDD8", "E2A834", "B9603A"

BODY = k.Skin([(.672, .080, .074), (.640, .124, .098), (.585, .166, .118), (.500, .174, .126), (.400, .156, .118), (.300, .137, .105),
               (.215, .134, .102), (.120, .148, .110), (.020, .158, .116)], 2.4)
JACKET = k.Skin([(y, rx + .017, rz + .017) for y, rx, rz in ((.668, .092, .084), (.640, .126, .100), (.585, .168, .120), (.500, .177, .129), (.400, .166, .126), (.335, .160, .122))], 2.5)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def ring(a, b, n, y=0.0, cz=0.0):
    return [(a * math.sin(2 * math.pi * i / n), y, cz + b * math.cos(2 * math.pi * i / n)) for i in range(n)]


# ------------------------------------------------------------------ head

C = np.array((0.0, .005, 0.0))


def shell_field(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .022, -.012), (.148, .152, .166))
    d = k.su(d, k.ell(q, (0, -.062, .040), (.104, .082, .112)), .05)  # jaw
    return k.su(d, k.cap(q, (0, -.082, .120), (.030, -.074, .108), .036, .030), .035)  # breather


def on(yaw, pitch, lift=0.0):
    return k.on_field(shell_field, C, yaw, pitch, lift, reach=.35)


def visor_edge(yaw):
    """The visor's low and high edge: a wide dart, dipping to a point in front."""
    a = min(1, abs(yaw) / 76)
    return lerp(-23, 4, a ** .9), lerp(27, 15, a ** 1.6)


def visor(yaw, v, lift):
    lo, hi = visor_edge(yaw)
    return on(yaw, lerp(lo, hi, v), lift)[0]


def strip(rows, role, bone, b, at, color=None, ao=True, local=None, thick=.006):
    b.add(k.shell(rows, thick)[0], role, bone, at=at, color=color, ao=ao, local=local)


def head(b):
    h, torso = b.bone("head"), b.bone("torso")
    neck = [(-.165, .058, .056, 2)]
    for i in range(3):
        neck += [(-.150 + i * .022, .064, .062, 2), (-.139 + i * .022, .056, .054, 2)]
    b.add(vm.loft(neck, 14, cap0=None, cap1=None), DARK_S, vm.split(h, torso, -.130, .06), at="head")
    b.add(k.sculpt(shell_field, C, k.dense_front(16, 13), [-74, -60, -48, -37, -26, -15, -4, 8, 20, 33, 47, 62, 76]), SUIT, h, at="head")
    # Sealed visor: dark glass, sky at the top, one streak and the lit chevron.
    n, m = 20, 5
    bm = bmesh.new()
    vs = [[bm.verts.new(visor(lerp(-76, 76, i / n), j / m, .007)) for j in range(m + 1)] for i in range(n + 1)]
    for i in range(n):
        for j in range(m):
            bm.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
    b.add(bm, PAINT, h, at="head", ao=False, color=k.fade("0F1C1B", "2F6B60", -.03, .085, 1))
    edge = [visor(y, 1, .005) for y in np.linspace(-76, 76, 15)] + [visor(y, 0, .005) for y in np.linspace(76, -76, 15)]
    b.add(k.sweep(edge, (0, 1, .2), k.ring_pts(.0095, .0095, 5), close=True), DARK_S, h, at="head")
    for s in (-1, 1):
        # Each arm of the chevron, thinning toward the temple.
        g = []
        for i in range(8):
            t = i / 7
            mid, w = lerp(.30, .60, t ** .8), lerp(.135, .055, t)
            g.append([visor(s * lerp(0, 61, t), mid + w * e, .0125) for e in (-1, 1)])
        strip(g, "core", h, b, "head", ao=False, thick=.004)
    for y0, w in ((34, 6), (45, 2.5)):
        strip([[visor(y0 + w * i - 9 * v, .66 + .28 * v, .0105) for v in (0, 1)] for i in (0, 1)], PAINT, h, b, "head", flat("A9DCCB"), False, thick=.003)
    # Jade shell plates over the crown, split by the crest.
    for s in (-1, 1):
        g = []
        for i in range(7):
            t = i / 6
            yaw = lerp(8, 118, t)
            lo = visor_edge(yaw)[1] + 8 if yaw < 76 else lerp(23, 12, (yaw - 76) / 42)
            hi = lerp(66, 44, t)
            g.append([on(s * yaw, lerp(lo, hi, j / 3), .008)[0] for j in range(4)])
        strip(g, JADE_S, h, b, "head", thick=.012)
        # Two mint chevrons behind it: Kite's mark.
        for j in range(2):
            q = [on(s * (126 + j * 13 + e), p, .007)[0] for e, p in ((0, 34), (9, 20), (0, 6))]
            b.add(k.sweep(q, (0, 0, 1), k.chamfered(.010, .011, .003)), MINT_S, h, at="head", flat=True)
    # A jade guard closes the jaw below the visor.
    g = []
    for i in range(13):
        yaw = lerp(-78, 78, i / 12)
        g.append([on(yaw, lerp(visor_edge(yaw)[0] - 3.5, lerp(-60, -38, abs(yaw) / 78), j / 3), .008)[0] for j in range(4)])
    strip(g, JADE_S, h, b, "head", thick=.012)
    # Crest: a tall swept fin, like a bird's.
    fin = [(-.095, .128), (-.050, .168), (.030, .176), (.150, .222), (.236, .252), (.196, .190), (.165, .110), (.166, .052), (.10, .10), (0, .13)]
    face = rot(y=90)  # outline x runs to the back
    b.add(k.plate([(x - .015, y) for x, y in reversed(fin)], .026, .007), JADE, h, at="head", local=face, flat=True)
    b.add(k.plate([(.070, .180), (.110, .195), (.176, .172), (.150, .150), (.100, .160)][::-1], .034, .004), PAINT, h, at="head", local=face, flat=True, color=flat(GOLD))
    for s in (-1, 1):
        # Ear cup, and a small swept fin behind it.
        e = tr(.140 * s, .004, -.030) @ rot(z=-90 * s)
        b.add(vm.lathe([(.046, -.012), (.056, -.004), (.056, .012), (.046, .024)], 14), DARK, h, at="head", local=e)
        b.add(vm.lathe([(.040, .020), (.036, .030), (.022, .032)], 14), JADE_S, h, at="head", local=e)
        b.add(vm.torus(.030, .0055, 14, 4), "team", h, at="head", local=e @ tr(0, .031, 0), ao=False)
        b.add(k.plate([(-.012, -.020), (.070, .002), (.128, .040), (.050, .046), (-.016, .034)], .014, .004), MINT_S, h, at="head",
              local=tr(.172 * s, .012, -.064) @ rot(y=90 - 10 * s) @ rot(z=6), flat=True, ao=False)
        # Breather cans under the jaw.
        p, q = on(27 * s, -36, .008)
        f = k.place(p, q) @ rot(x=90)
        b.add(vm.lathe([(.026, -.014), (.028, .008), (.022, .020)], 11), DARK, h, at="head", local=f)
        b.add(vm.lathe([(.017, .018), (.015, .024)], 9), MINT_S, h, at="head", local=f)
    p, q = on(0, -34, .010)
    for i in range(3):
        b.add(k.bar(.034 - .007 * i, .0065, .010), DARK_S, h, at="head", local=k.place(p, q) @ tr(0, .013 - .013 * i, 0), flat=True)
    # Marigold tape over an old crack, and the team lamp on the nape.
    for a in (-32, 38):
        p, q = on(-52, -25, .010)
        b.add(k.block(.056, .015, .006, .002), PAINT, h, at="head", local=k.place(p, q) @ rot(z=a), flat=True, color=flat(GOLD))
    p, q = on(180, -12, .004)
    b.add(k.block(.082, .034, .020, .006), DARK_S, h, at="head", local=k.place(p, q), flat=True)
    b.add(k.block(.064, .018, .014, .004), "team", h, at="head", local=k.place(p, q) @ tr(0, 0, .008), ao=False, flat=True)
    # Whip aerial on its own pivot.
    a = b.bone("_antenna")
    b.add(vm.cylinder(.014, .010, .034, 8, .003), DARK_S, a, at="_antenna", local=tr(0, -.006, 0))
    b.add(vm.tube([(0, .02, 0), (-.012, .12, -.018), (-.036, .225, -.060)], .0058, 5, [.007, .0055, .004]), STEEL, a, at="_antenna")
    b.add(vm.ellipsoid(.014, .014, .014, 8, 6), "tint", a, at="_antenna", local=tr(-.036, .230, -.062), ao=False)


# ------------------------------------------------------------------ body

def kite_outline(w, up, down):
    return [(0, up), (-w, 0), (0, -down), (w, 0)]


def diamond(w, up, down, r):
    """A kite-shaped frame lying in the XY plane."""
    pts = []
    o = [Vector((x, y, 0)) for x, y in kite_outline(w, up, down)]
    for i, p in enumerate(o):  # cut corners, so the frame keeps its width
        a, c = o[i - 1], o[(i + 1) % 4]
        pts += [p.lerp(a, .10), p.lerp(c, .10)]
    return k.sweep(pts, (0, 0, 1), k.chamfered(r * 1.5, r, r * .28), close=True)


def body(b, hips, torso):
    waist = vm.split(torso, hips, .13, .16)
    add = lambda bm, role, w=torso, local=None, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    b.add(vm.loft([(-.105, .110, .090, 2.4), (-.05, .152, .112, 2.5), (.03, .160, .118, 2.5), (.09, .152, .113, 2.5)], 20, cap0=.35, cap1=None), SUIT, hips, at="hips")
    add(BODY.mesh(22, cap0=.2), SUIT, waist)
    for y in (.170, .200, .285, .312):  # gathers above and below the belt
        add(k.sweep([BODY.around(a, y, .001)[0] for a in range(0, 360, 24)], (0, 1, 0), k.ring_pts(.011, .008, 4), close=True), SUIT_S, waist)

    # Cropped jacket, open down the front, with a rolled hem.
    ys = [.655, .630, .585, .520, .450, .385, .335]
    out, lining = JACKET.sheet([20, 16, 13, 11, 11, 13, 17], [340, 344, 347, 349, 349, 347, 343], ys, 0, .016, 25)
    add(out, JADE)
    add(lining, DARK_S)
    hem = [JACKET.around(a, .335, -.004)[0] for a in range(17, 344, 17)]
    add(k.sweep(hem, (0, 1, 0), k.ring_pts(.017, .013, 6)), DARK_S)
    for s in (-1, 1):
        # Cream piping, and two cream chevrons on each breast.
        add(vm.tube([JACKET.around(s * a, y, .001)[0] for a, y in zip((20, 16, 13, 11, 11, 13, 17), ys)], .0065, 4), PAINT, color=flat(CREAM))
        for j in range(2):
            q = [JACKET.around(s * lerp(24, 53, e / 6), .496 - .042 * j + .030 * abs(e / 3 - 1), .005) for e in range(7)]
            add(vm.ribbon([p for p, _ in q], [n for _, n in q], .019, .007), PAINT, color=flat(CREAM))
        # Stand collar round the helmet's jaw.
        g = []
        for i in range(8):
            deg = lerp(24, 172, i / 7)
            r = math.radians(deg) * s
            g.append([(math.sin(r) * (.098 + .062 * v), .640 + lerp(.040, .075, i / 7) * v, math.cos(r) * (.092 + .060 * v)) for v in (0, .55, 1)])
        w, ins = k.shell(g, .010)
        add(w, JADE)
        add(ins, DARK_S)
        add(vm.tube([c[-1] for c in g], .0065, 4), PAINT, color=flat(CREAM))
        # Harness over the shoulder, under the rack.
        pts, nrm = [], []
        for x, y in ((.112, .330), (.112, .42), (.110, .51), (.104, .585), (.098, .630)):
            p, n = JACKET.on(s * x, y, .010)
            pts.append(p); nrm.append(n)
        for y, z, n in ((.680, .055, (0, 1, .6)), (.695, -.005, (0, 1, 0)), (.675, -.075, (0, 1, -.6)), (.60, -.135, (0, .3, -1))):
            pts.append(Vector((.104 * s, y, z))); nrm.append(Vector(n))
        add(vm.ribbon(pts, nrm, .036, .012), DARK_S)
        p, n = JACKET.on(s * .112, .400, .012)
        add(k.block(.050, .032, .014, .004), STEEL, torso, k.place(p, n), flat=True)
        # Leg strap of the harness, belt to thigh.
        pts, nrm = zip(*[BODY.around(s * a, y, .010) for a, y in ((36, .335), (40, .29), (44, .245))])
        add(vm.ribbon(list(pts), list(nrm), .030, .010), DARK_S, waist)
    # Kite badge on the zip: cream and jade quarters in a dark frame.
    p, n = JACKET.around(0, .400, .010)
    f = k.place(p, n)
    add(k.block(.150, .030, .012, .004), DARK_S, torso, f, flat=True)
    badge(b, torso, "torso", f @ tr(0, 0, .010), .046, .050, .068)

    # Belt: team light over dark webbing, a steel clasp.
    add(vm.band(.222, .264, .156, .124, 2.4, .022, 22), "team", waist, ao=False)
    add(vm.band(.180, .224, .163, .130, 2.4, .026, 22), DARK, waist)
    add(k.block(.070, .052, .022, .006), STEEL, waist, tr(0, .206, .134), flat=True)
    add(k.block(.034, .024, .012, .003), PAINT, waist, tr(0, .206, .145), flat=True, color=flat(GOLD))
    # Buoy batteries, right hip: three fat cells in a holster.
    p, n = BODY.around(-72, .120, .030)
    f = k.place(p, n)
    add(k.block(.128, .070, .046, .008), DARK, torso, f @ tr(0, -.010, 0), flat=True)
    for i in range(3):
        c = f @ tr(-.040 + .040 * i, -.040, .006)
        add(vm.lathe([(.016, 0), (.0185, .006), (.0185, .100), (.015, .108)], 9), PAINT, torso, c, color=lambda co: tuple(k.srgb(GOLD if co.y > .070 else CREAM)))
        add(vm.cylinder(.0095, .0095, .014, 7), "tint", torso, c @ tr(0, .106, 0), ao=False)
    # Tool roll and a spare rotor, left hip.
    p, n = BODY.around(76, .105, .032)
    f = k.place(p, n)
    add(k.block(.105, .100, .052, .010), JADE, torso, f, flat=True)
    add(k.block(.111, .038, .058, .007), DARK_S, torso, f @ tr(0, .034, 0), flat=True)
    add(k.bar(.020, .022, .010), STEEL, torso, f @ tr(0, .016, .030), flat=True)
    for i, (x, ln) in enumerate(((-.032, .050), (-.008, .066), (.018, .040))):
        add(k.block(.012, ln, .012, .003), STEEL if i % 2 else PAINT, torso, f @ tr(x, .055 + ln / 2, 0), flat=True, color=None if i % 2 else flat(RUST))


def badge(b, bone, at, m, w, up, down, deep=.010):
    """A small kite: four quarters, cream and jade, in a dark frame."""
    b.add(diamond(w, up, down, .011), DARK_S, bone, at=at, local=m, flat=True)
    o = kite_outline(w, up, down)
    for i in range(4):
        x0, y0 = o[i]
        x1, y1 = o[(i + 1) % 4]
        q = [(0, 0), (x0, y0), (x1, y1)]
        b.add(vm.slab(q, deep, 0), PAINT if i % 2 else JADE_S, bone, at=at, local=m, flat=True, ao=False, color=flat(CREAM) if i % 2 else None)


def rack(b, torso):
    """The drone rack: a dark spine and spars, three kite-shaped sockets with
    lit contacts, two boost nozzles and the tails."""
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=local, **kw)
    m = tr(0, .46, -.178)
    add(k.block(.150, .400, .070, .014), DARK, m, flat=True)
    add(k.block(.330, .050, .050, .010), DARK, m @ tr(0, -.040, -.006), flat=True)
    for x, y in ((0, .165), (-.108, .000), (.108, .000)):
        f = m @ tr(x, y, -.048)
        add(vm.slab(kite_outline(.076, .074, .142), .018, 0), DARK_S, f, flat=True)
        add(diamond(.084, .082, .152, .018), SUIT, f @ tr(0, 0, -.010), flat=True)
        # Contacts where a drone clips in: Kite's chevron and a pin, lit.
        for y0, w in ((.026, .038), (-.014, .032)):
            add(k.sweep([(-w, y0 - w * .75, 0), (0, y0, 0), (w, y0 - w * .75, 0)], (0, 0, 1), k.chamfered(.014, .013, .003)), "tint", f @ tr(0, 0, -.013), ao=False, flat=True)
        add(k.bar(.013, .030, .012), "tint", f @ tr(0, -.080, -.012), ao=False, flat=True)
    # Charge meters in the team's color on the spine.
    for i in range(3):
        add(k.block(.060 - .010 * i, .015, .016, .003), "team", m @ tr(0, -.092 - .026 * i, -.036), ao=False, flat=True)
    # Boost pack: two bells under the spars.
    for s in (-1, 1):
        n = tr(.062 * s, .262, -.205) @ rot(x=14)
        add(vm.lathe([(.022, .070), (.034, .055), (.036, .015), (.030, -.005), (.044, -.050), (.037, -.050), (.022, -.015)], 13, True, False), STEEL, n)
        add(vm.cylinder(.031, .026, .012, 12), "tint", n @ tr(0, -.040, 0), ao=False)
        add(vm.band(.018, .040, .039, .039, 2, .008, 12), JADE_S, n)
        # A cable from the spine to the shoulder harness.
        add(vm.tube([(.060 * s, .56, -.200), (.115 * s, .60, -.190), (.140 * s, .635, -.120), (.128 * s, .660, -.060)], .0085, 5), PAINT, color=flat(GOLD if s > 0 else "3C4441"))
    for name, s in (("_tail_l", 1), ("_tail_r", -1)):
        t = b.bone(name)
        add(vm.tube([(.125 * s, .400, -.180), (.140 * s, .300, -.200), (.135 * s, .235, -.205)], .0095, 5), DARK_S)
        ln = .50 if s > 0 else .40
        tail(b, t, name, ln, 5, .056, tr(), s, back=.10)


def tail(b, bone, at, length, waves, width, m, s=1, back=.10, bows=2, bow=GOLD):
    """A cloth kite tail hanging from the origin, with bows tied along it."""
    def path(t):
        return Vector((.018 * s * math.sin(t * waves), -length * t, -back * t ** 1.4 + .010 * math.cos(t * waves * 1.2) - .010))
    n = 9
    rows = []
    for i in range(n):
        t = i / (n - 1)
        p, a = path(t), .5 * math.sin(t * waves + .6)
        w = width * .5 * (1 - .15 * t)
        d = Vector((math.cos(a), 0, math.sin(a))) * w
        rows.append([p - d, p + d])
    # A swallowtail at the end.
    rows[-1][0].y -= .030
    b.add(k.shell(rows, .006)[0], PAINT, bone, at=at, local=m, color=lambda co: tuple(k.srgb(CREAM)))
    for j in range(bows):
        t = (j + .75) / (bows + .15)
        c = m @ tr(*path(t)) @ rot(y=12 * (-1) ** j, z=8 * (-1) ** j)
        z = .020 + width * .75
        for e in (-1, 1):
            wing = [(e * .004, .006), (e * z, (.010 + width * .42)), (e * z * .86, 0), (e * z, -(.010 + width * .42)), (e * .004, -.006)]
            b.add(vm.slab(wing if e < 0 else wing[::-1], .012, 0), PAINT, bone, at=at, local=c @ rot(y=16 * e), flat=True, color=flat(bow))
        b.add(k.block(.013, .017, .018, .003), DARK_S, bone, at=at, local=c, flat=True)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.40, -.74)
    knee = vm.split(thigh, shin, -.40, .12)
    # Loose canvas trousers, gathered into the boots.
    b.add(vm.loft([(.05, .066, .078, 2.2), (-.05, .080, .090, 2.2), (-.16, .078, .088, 2.2), (-.27, .070, .078, 2.2), (-.35, .066, .072, 2.2), (-.395, .062, .070, 2.2),
                   (-.45, .068, .076, 2.2, 0, -.006), (-.505, .072, .080, 2.2, 0, -.006), (-.545, .054, .060, 2.2)], 14, cap0=.4, cap1=None), SUIT, knee, at=name)
    f = -.82
    b.add(vm.loft([(f + .020, .050, .100, 2.7, 0, .040), (f + .042, .056, .108, 2.7, 0, .038), (f + .080, .054, .092, 2.4, 0, .024), (f + .120, .048, .064, 2.2, 0, .004),
                   (f + .20, .052, .060, 2.1, 0, -.004), (f + .285, .064, .070, 2.1, 0, -.004)], 14, cap0=0, cap1=None), DARK, shin, at=name)
    b.add(vm.loft([(f, .055, .110, 2.8, 0, .040), (f + .022, .060, .117, 2.8, 0, .040)], 14, cap0=0, cap1=0), PAINT, shin, at=name, color=flat(CREAM))
    b.add(vm.sphere_patch(.060, -86, 86, 0, 78, 9, 4, ry=.046, rz=.070, center=(0, f + .024, .086)), JADE_S, shin, at=name)
    b.add(vm.band(-.560, -.530, .071, .077, 2.1, .014, 14, cz=-.004), DARK_S, shin, at=name)
    # Jade greave with a cream chevron, and a kite-shaped knee plate.
    sk = k.Skin([(-.72, .049, .064), (-.66, .053, .062), (-.60, .058, .066), (-.54, .070, .076), (-.44, .072, .080)], 2.1)
    ys = [-.545, -.590, -.640, -.690, -.722]
    out, _ = sk.sheet([-62, -66, -58, -44, -22], [62, 66, 58, 44, 22], ys, .012, .012, 7)
    b.add(out, JADE, shin, at=name)
    q = [sk.around(lerp(-42, 42, e / 8), -.624 + .046 * abs(e / 4 - 1), .018) for e in range(9)]
    b.add(vm.ribbon([p for p, _ in q], [n for _, n in q], .018, .007), PAINT, shin, at=name, color=flat(CREAM))
    kn = k.slate([(0, .070), (-.050, .010), (0, -.075), (.050, .010)], .026, -.006, (0, .006, .040))
    b.add(k.shard(kn, .006), JADE, vm.split(thigh, shin, -.40, .05), at=name, local=tr(0, -.405, .072) @ rot(x=-4), flat=True)
    # Heel jet, just ahead of the afterburn streak.
    j = tr(0, -.752, -.050) @ rot(x=-82)
    b.add(vm.lathe([(.024, 0), (.036, .012), (.036, .048), (.030, .060), (.040, .088), (.033, .088), (.020, .064)], 12, True, False), STEEL, shin, at=name, local=j)
    b.add(vm.cylinder(.029, .029, .010, 11), "tint", shin, at=name, local=j @ tr(0, .070, 0), ao=False)
    b.add(k.block(.030, .080, .030, .006), DARK_S, shin, at=name, local=tr(0, -.690, -.066), flat=True)
    # Thigh strap: a pocket on one side, a rust patch on the other.
    b.add(vm.band(-.205, -.180, .086, .096, 2.2, .012, 14), DARK_S, thigh, at=name)
    sk = k.Skin([(-.10, .080, .090), (-.20, .076, .086), (-.30, .069, .077)], 2.2)
    p, n = sk.around(66 * side, -.205, .014)
    if side > 0:
        m = k.place(p, n)
        b.add(k.block(.080, .105, .036, .008), SUIT, thigh, at=name, local=m, flat=True)
        b.add(k.block(.086, .034, .042, .006), JADE_S, thigh, at=name, local=m @ tr(0, .038, 0), flat=True)
    else:
        out, _ = sk.sheet(-10, 34, [-.225, -.262, -.300], .004, .006, 4)
        b.add(out, PAINT, thigh, at=name, color=flat(RUST))


def arm(b, name, side):
    upper, fore = b.arm(name, -.25)
    elbow = vm.split(upper, fore, -.25, .11)
    b.add(vm.loft([(.040, .040, .042, 2.1), (.015, .060, .062, 2.1), (-.05, .064, .066, 2.1), (-.13, .058, .060, 2.1), (-.19, .056, .058, 2.1), (-.235, .050, .052, 2.1),
                   (-.29, .055, .057, 2.1), (-.35, .054, .056, 2.1), (-.42, .046, .048, 2.1)], 13, cap0=.5, cap1=None), SUIT, elbow, at=name)
    # Jacket sleeve cap: jade, with a kite plate on top and a team band.
    b.add(vm.loft([(.052, .046, .050, 2.2), (.030, .070, .073, 2.2), (-.03, .077, .079, 2.2), (-.085, .073, .075, 2.2), (-.10, .066, .068, 2.2)], 14, cap0=.4, cap1=None), JADE, upper, at=name)
    pl = k.slate([(0, .058), (-.050, .004), (0, -.082), (.050, .004)], .022, -.008, (0, 0, .032))
    b.add(k.shard(pl, .005), PAINT, upper, at=name, local=tr(.076 * side, -.004, 0) @ rot(y=90 * side) @ rot(x=-14), flat=True, color=flat(CREAM))
    b.add(vm.band(-.128, -.102, .070, .072, 2.2, .012, 14), "team", upper, at=name, ao=False)
    b.add(vm.band(-.262, -.232, .061, .063, 2.1, .012, 13), DARK_S, elbow, at=name)
    # Glove cuff.
    b.add(vm.loft([(-.395, .050, .052, 2.1), (-.41, .060, .062, 2.1), (-.44, .058, .060, 2.1), (-.475, .036, .040, 2.1)], 13, cap0=None, cap1=None), DARK, fore, at=name)
    if side > 0:
        steer(b, name, fore)
    else:
        palm(b, name, fore)


def steer(b, name, fore):
    """The steering arm: a wrist controller, and a kite handle in the fist."""
    b.add(k.fist(-1, .017), JADE, fore, at=name, local=tr(0, -.518, 0) @ vm.scl(.95, .95, .95))
    c = tr(.060, -.335, 0) @ rot(y=90)
    b.add(k.block(.094, .130, .036, .010), JADE, fore, at=name, local=c, flat=True)
    b.add(k.block(.070, .066, .014, .004), DARK_S, fore, at=name, local=c @ tr(0, .020, .018), flat=True)
    b.add(k.block(.056, .052, .008, .002), "core", fore, at=name, local=c @ tr(0, .020, .024), ao=False, flat=True)
    for y in (.022, .004):
        b.add(k.sweep([(-.016, y, 0), (0, y + .013, 0), (.016, y, 0)], (0, 0, 1), k.chamfered(.004, .006, .001)), DARK_S, fore, at=name, local=c @ tr(0, .004, .029), ao=False, flat=True)
    b.add(vm.cylinder(.012, .009, .022, 8, .002), STEEL, fore, at=name, local=c @ tr(-.020, -.038, .016) @ rot(x=90))
    b.add(vm.ellipsoid(.011, .011, .011, 8, 5), PAINT, fore, at=name, local=c @ tr(-.020, -.038, .042), color=flat(GOLD))
    b.add(k.bar(.026, .010, .010), PAINT, fore, at=name, local=c @ tr(.018, -.038, .020), color=flat(CREAM), flat=True)
    # The handle: a bar through the fist, a hoop past the knuckles, a lit tip.
    h = tr(.012, -.530, 0)
    b.add(vm.moved(vm.cylinder(.0155, .0155, .190, 9, .003), rot(x=90) @ tr(0, -.095, 0)), PAINT, fore, at=name, local=h, color=flat(CREAM))
    hoop = [(0, 0, -.088), (0, -.045, -.092), (0, -.092, -.050), (0, -.104, 0), (0, -.092, .050), (0, -.045, .092), (0, 0, .088)]
    b.add(k.sweep(hoop, (1, 0, 0), k.chamfered(.020, .014, .004)), PAINT, fore, at=name, local=h, flat=True, color=flat(CREAM))
    for z in (-.090, .090):
        b.add(k.block(.030, .032, .018, .004), DARK_S, fore, at=name, local=h @ tr(0, 0, z), flat=True)
    b.add(vm.cylinder(.012, .008, .060, 8, .002), DARK_S, fore, at=name, local=h @ tr(0, -.160, 0))
    b.add(k.shard([(0, .030, 0), (0, -.040, 0), (.020, 0, 0), (-.020, 0, 0), (0, 0, .020), (0, 0, -.020)], 0), "tint", fore, at=name, local=h @ tr(0, -.180, 0), ao=False, flat=True)


def palm(b, name, fore):
    """The recoil hand: an open palm with a repulsor in it, fed from a cuff."""
    b.add(k.open_hand(-1, .55, 1.0), JADE, fore, at=name, local=tr(0, -.462, 0) @ vm.scl(1.05, 1.0, 1.05))
    b.add(vm.lathe([(.055, -.395), (.066, -.385), (.066, -.350), (.055, -.340)], 13), JADE, fore, at=name)
    b.add(vm.band(-.375, -.360, .070, .070, 2, .010, 14), "tint", fore, at=name, ao=False)
    b.add(k.block(.026, .092, .058, .007), DARK_S, fore, at=name, local=tr(-.056, -.305, 0), flat=True)
    b.add(vm.tube([(-.060, -.345, .020), (-.066, -.41, .026), (-.044, -.485, .012)], .0075, 5), PAINT, fore, at=name, color=flat(GOLD))
    f = tr(.022, -.518, .002) @ rot(z=-90)
    b.add(vm.lathe([(.026, -.006), (.028, .006), (.022, .010)], 12), STEEL, fore, at=name, local=f)
    b.add(vm.ellipsoid(.018, .006, .018, 10, 5), "tint", fore, at=name, local=f @ tr(0, .010, 0), ao=False)
    b.add(vm.lathe([(.024, -.004), (.026, .008), (.016, .013)], 12), DARK_S, fore, at=name, local=tr(-.026, -.512, .002) @ rot(z=90))


# ------------------------------------------------------------------ drones

def drone(b, i):
    """One drone, nose out from Kite. Sails: nose left, nose right, tail left,
    tail right (as the drone sees them)."""
    at = "%d/0" % (i + 1)
    d = b.bone(at)
    m = rot(y=90)  # built nose to +Z
    add = lambda bm, role, local=tr(), **kw: b.add(bm, role, d, at=at, local=m @ local, **kw)
    nose, end, peak = Vector((0, -.004, .215)), Vector((0, .002, -.240)), Vector((0, .082, .030))
    tip = {1: Vector((.185, -.006, .035)), -1: Vector((-.185, -.006, .035))}
    skins = ((CREAM, None, None, CREAM), (None, CREAM, CREAM, GOLD), (CREAM, None, RUST, CREAM))[i]
    for n, (a, s) in enumerate(((nose, 1), (nose, -1), (end, 1), (end, -1))):
        tri = [a, tip[s], peak]
        mid = (a + tip[s] + peak) / 3
        tri = [p.lerp(mid, .03) for p in tri]
        c = skins[n]
        add(k.shard([(p.x, p.y + dy, p.z) for p in tri for dy in (.004, -.012)], 0), PAINT if c else JADE_S, flat=True, color=flat(c) if c else None, ao=False)
    # Tally marks on the nose: which drone this is.
    for j in range(i + 1):
        t = .52 + .15 * j
        q = [nose.lerp(peak, t).lerp(nose.lerp(tip[e], t), abs(e) * .75) + Vector((0, .009, 0)) for e in (-1, 1)]
        add(vm.tube([q[0], nose.lerp(peak, t) + Vector((0, .012, .016)), q[1]], .0060, 4), PAINT, color=flat(GOLD), ao=False)
    # Dark spars and a frame round the edge.
    rim = []
    o = [nose, tip[1], end, tip[-1]]
    for j, p in enumerate(o):
        rim += [p.lerp(o[j - 1], .08), p.lerp(o[(j + 1) % 4], .08)]
    add(k.sweep(rim, (0, 1, 0), k.chamfered(.020, .016, .005), close=True), SUIT, flat=True)
    add(k.sweep([nose, peak, end], (1, 0, 0), k.chamfered(.014, .012, .004)), DARK_S, flat=True)
    add(k.sweep([tip[1], peak, tip[-1]], (0, 0, 1), k.chamfered(.014, .012, .004)), DARK_S, flat=True)
    # Lamp on the peak, seen from the match camera.
    add(vm.lathe([(.026, -.010), (.026, .008), (.019, .013)], 10), STEEL, tr(*peak))
    add(vm.ellipsoid(.017, .013, .017, 9, 5), "core", tr(*peak) @ tr(0, .012, 0), ao=False)
    # Hull slung under the sails, with the eye in its nose.
    r = rot(x=90)
    add(vm.loft([(-.150, .022, .020, 2.4, 0, .002), (-.09, .044, .036, 2.6, 0, .006), (.03, .058, .046, 2.7, 0, .010), (.120, .052, .042, 2.6, 0, .010), (.190, .046, .038, 2.3, 0, .010)],
                12, cap0=.2, cap1=0), JADE, r @ tr(0, 0, .012))
    e = tr(0, -.024, .205) @ rot(x=-16)
    add(vm.lathe([(.038, -.016), (.050, -.008), (.050, .012), (.040, .020), (.034, .008)], 13, True, False), DARK, e @ r)
    add(vm.ellipsoid(.037, .037, .024, 12, 7), "core", e @ tr(0, 0, .008), ao=False)
    add(vm.ellipsoid(.013, .013, .008, 8, 4), DARK_S, e @ tr(0, 0, .029), ao=False)
    # A brow over the eye, each at its own tilt: that is its face.
    add(k.block(.096, .014, .046, .004), JADE_S if skins[0] else PAINT, e @ tr(0, .042, .012) @ rot(x=14, z=(-9, 0, 10)[i]), flat=True, color=None if skins[0] else flat(CREAM))
    for s in (-1, 1):
        # Wingtip thrusters and a skid.
        t = tr(.172 * s, -.016, .020) @ rot(x=-90)
        add(vm.lathe([(.012, -.040), (.021, -.028), (.021, .030), (.025, .046), (.018, .046)], 9, True, False), STEEL, t)
        add(vm.cylinder(.0185, .0185, .006, 9), "tint", t @ tr(0, .036, 0), ao=False)
        add(vm.tube([(.030 * s, -.045, .080), (.052 * s, -.082, .070), (.050 * s, -.086, -.030), (.028 * s, -.045, -.060)], .0065, 4), STEEL)
    j = tr(0, -.010, -.150) @ rot(x=-90)
    add(vm.lathe([(.020, 0), (.026, .012), (.032, .040), (.024, .040)], 10, True, False), STEEL, j)
    add(vm.cylinder(.023, .023, .006, 10), "tint", j @ tr(0, .028, 0), ao=False)
    # Its own short tail (local -X is behind the nose).
    name = "_ribbons[%d]" % i
    tail(b, b.bone(name), name, .230, 4, .036, tr(-.034, .000, 0) @ rot(y=90), 1, back=.055, bows=2, bow=(GOLD, RUST, "7FC4AB")[i])


def build(b: vm.Build):
    for i in range(2):
        b.keep_part("_streaks[%d]" % i)  # the afterburn, drawn by the script
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    rack(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    head(b)
    for i in range(3):
        drone(b, i)
