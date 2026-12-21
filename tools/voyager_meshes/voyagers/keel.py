"""Keel, Warden (Castellan officers): a calm, weathered captain.

Made by Opus 5.6 (Dec 2026) from its own description-only Keel, rebuilt for
the match: a sculpted face with a white beard, a flared ivory cap with a
winged badge, a fitted greatcoat with an ivory double-breasted front, teal
lining and brass braid, a long skirt in folds that opens over armored boots,
one steel shoulder and one fringed epaulette. The grav anchor has a ring at
the top, an eight-sided shaft with a glowing slot, a round housing with a
gravity core, segmented arms, broad flukes and a hammer block at the foot.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

IVORY = "rgb:DDD6C4+ink"
TEAL = "rgb:2F8079+ink"
LEATHER = "rgb:2A231F+ink"
BLACK = "rgb:17191A+ink"
STEEL = "rgb:A3ACAF+metal+ink"
IRON = "rgb:3A4245+metal+ink"
BRASS = "rgb:C9A24E+metal"
WHITE = "rgb:FFFFFF"
CLOTH = "rgb:DDD6C4"
GRIP = "rgb:4A3326"

HEAD = 1.3  # sculpt units to head size


# ------------------------------------------------------------------ face
# Sculpt axes: x to the side, y back (the face looks along -y), z up.

def _skull(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .016, .038), (.077, .098, .096))
    d = k.su(d, k.ell(q, (0, -.022, -.052), (.058, .064, .07)), .05)
    d = k.su(d, k.cap(q, (.052, .012, -.052), (.03, -.062, -.098), .016, .014), .045)
    d = k.su(d, k.ell(q, (0, -.076, -.103), (.026, .019, .02)), .03)
    d = k.su(d, k.ell(q, (.047, -.052, -.022), (.022, .024, .017)), .035)
    d = k.su(d, k.ell(q, (.024, -.068, -.058), (.026, .024, .03)), .03)
    d = k.ss(d, k.ell(q, (.033, -.103, .003), (.022, .018, .0135)), .018)
    return k.su(d, k.cap(q, (.012, -.0895, .0215), (.05, -.073, .024), .0095, .0085), .014)


def _beard(p):
    """How much beard grows here (0..1)."""
    q = k.mirror(p)
    x, y, z = q.T
    m = k.step(-.026, -.046, z + .026 * k.step(.01, -.07, y))
    m = np.maximum(m, k.step(.043, .032, x) * k.step(-.046, -.055, z + .25 * np.clip(x - .012, 0, 1)) * k.step(-.07, -.085, y))
    m = np.maximum(m, k.step(.052, .064, x) * k.step(-.05, -.03, y) * k.step(.02, .0, y))
    lip = np.sqrt((x / .021) ** 2 + ((z + .0765) / .0068) ** 2) + (y > -.05) * 9
    return m * k.step(.75, 1.2, lip) * k.step(.06, .03, y)


def _hair(p):
    q = k.mirror(p)
    x, y, z = q.T
    return k.step(-.018, .0, y) * k.step(-.08, -.055, z + .25 * np.clip(.03 - y, 0, 1))


def _head(p):
    q = k.mirror(p)
    d = _skull(p)
    d = k.su(d, k.cap(q, (0, -.0895, .017), (0, -.119, -.032), .009, .0125), .013)
    d = k.su(d, k.ell(q, (.0125, -.104, -.0395), (.0095, .012, .0095)), .008)
    d = k.su(d, k.ell(q, (.0325, -.0715, .001), (.0165, .0165, .0115)), .004)  # eyes, lids
    d = k.su(d, k.cap(q, (0, -.099, -.0692), (.018, -.0895, -.0725), .0058, .003), .006)
    d = k.su(d, k.cap(q, (0, -.098, -.0795), (.015, -.0895, -.0775), .0066, .003), .006)
    b = _beard(p)
    chin = k.step(-.085, -.12, q[:, 2]) * k.step(-.03, -.07, q[:, 1])
    strand = np.sin(q[:, 0] * 420 + np.sin(q[:, 2] * 60) * 1.5) * .0012
    d = d - b * (.0115 + .014 * chin + strand)
    d = k.su(d, k.cap(q, (.003, -.1095, -.0565), (.035, -.087, -.074), .0085, .005), .006)  # mustache
    return d - _hair(p) * .0085


def _head_paint(p):
    q = k.mirror(p)
    x, y, z = q.T
    c = np.tile(k.srgb("8C6049"), (len(p), 1))
    c = k.mix(c, k.srgb("A86A52"), .6 * np.exp(-((x - .045) ** 2 + (z + .025) ** 2) / .0005) * (y < -.03))
    c = k.mix(c, k.srgb("A86A52"), .6 * np.exp(-(x ** 2 + (z + .036) ** 2) / .0003) * (y < -.09))
    c = k.mix(c, k.srgb("8F4A42"), 1.0 * (np.sqrt((x / .021) ** 2 + ((z + .0745) / .0085) ** 2) < 1) * (y < -.075))
    c = k.mix(c, k.srgb("5E3A2C"), .7 * np.exp(-((x - .0325) ** 2 / .0006 + (z - .003) ** 2 / .0002)) * (y < -.05))
    shade = .5 + .5 * np.sin(x * 420 + np.sin(z * 60) * 1.5)
    white = np.outer(1 - shade, k.srgb("B4B3AE")) + np.outer(shade, k.srgb("EEECE6"))
    m = np.maximum(_beard(p), _hair(p))
    must = k.cap(q, (.003, -.1095, -.0565), (.035, -.087, -.074), .0085, .005) < .0025
    m = np.where(must, 1.0, np.clip(m * 1.6 - .3, 0, 1))
    return k.mix(c, white, m)


def _to_sculpt(p):
    return np.stack([p[:, 0], -p[:, 2], p[:, 1]], -1) / HEAD


def on_head(field, yaw, pitch, lift=0.0, center=(0, 0, -.004)):
    """A point of the sculpted head (head space) and its outward direction."""
    a, b = math.radians(yaw), math.radians(pitch)
    d = np.array([math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)])
    t = .3
    for _ in range(90):
        t -= np.clip(field(np.array([np.array(center) + d * t]))[0], -.01, .03) * .7
    return np.array(center) + d * (t + lift), d


def head(b):
    h = b.bone("head")
    field = lambda p: _head(_to_sculpt(p)) * HEAD
    pitches = [-72, -58, -49, -44, -40, -36.5, -33, -30, -27, -24, -21, -18, -15, -12, -9, -6, -3, 0, 3, 6, 9, 13, 20]
    b.add(k.sculpt(field, (0, 0, -.004), k.dense_front(34, 14), pitches), WHITE + "+ink", h, at="head",
          color=k.paint(lambda p: _head_paint(_to_sculpt(p))), ao=False)
    eye = k.srgb("E6DFD2")

    def iris(p):
        # Local to the eye: it looks along +Z.
        a = np.degrees(np.arccos(np.clip(p[:, 2] / np.linalg.norm(p, axis=1), -1, 1)))
        return np.where((a < 15)[:, None], k.srgb("0C0806"), np.where((a < 36)[:, None], k.srgb("B8772E"), eye))
    for s in (-1.0, 1.0):
        c = Vector((.0325 * s, .0005, .0755)) * HEAD
        b.add(vm.moved(vm.ellipsoid(.0145 * HEAD, .0145 * HEAD, .0145 * HEAD, 10, 8), rot(x=90)), WHITE + "+ink", h, at="head",
              local=tr(*c) @ rot(y=4 * s) @ k.vm.scl(1, .55, 1), color=k.paint(iris), ao=False)
        # Upper lid, brow, ear.
        lid = [(x * HEAD * s, z * HEAD, y * HEAD) for x, z, y in ((.0185, .0035, .0865), (.026, .0088, .0912), (.036, .0092, .0895), (.047, .0035, .0800))]
        b.add(vm.tube(lid, .0035, 5, [.002, .0038, .0038, .002]), "rgb:8C6049+ink", h, at="head")
        brow = [(x * HEAD * s, z * HEAD, y * HEAD) for x, z, y in ((.011, .0195, .1005), (.024, .0275, .099), (.038, .0290, .0935), (.054, .0190, .077))]
        b.add(vm.tube(brow, .007, 6, [.005, .0078, .0072, .003]), WHITE + "+ink", h, at="head")
        b.add(vm.ellipsoid(.012, .042, .026, 8, 6), "rgb:8C6049+ink", h, at="head",
              local=tr(.0815 * HEAD * s, -.004, -.018) @ rot(y=-18 * s))
    # Comms piece on the left ear, a small steady light.
    b.add(vm.cylinder(.02, .017, .016, 12, .003), BLACK, h, at="head", local=tr(.108, .006, -.012) @ rot(z=-90))
    b.add(vm.cylinder(.01, .008, .006, 10), "core", h, at="head", local=tr(.124, .006, -.012) @ rot(z=-90), ao=False)
    cap(b, h)


def cap(b, h):
    tilt = tr(0, .055, 0) @ rot(x=-5)
    n = 24
    b.add(vm.loft([(-.012, .124, .143, 2.1), (.0, .127, .146, 2.1), (.036, .128, .147, 2.1), (.042, .124, .143, 2.1)], n, cap0=None, cap1=None),
          "trim+ink", h, at="head", local=tilt)
    crown = [(.036, .126, .145, 2.1), (.062, .142, .160, 2.1, 0, .002), (.092, .166, .182, 2.1, 0, .003), (.110, .176, .192, 2.1, 0, .003),
             (.121, .174, .190, 2.1, 0, .003), (.127, .160, .176, 2.1, 0, .003), (.128, .10, .11, 2.1, 0, .003)]
    b.add(vm.loft(crown, n, cap0=None, cap1=0.05), IVORY, h, at="head", local=tilt)
    for y, rx, rz, w in ((.113, .1775, .1935, .0052), (.037, .1295, .1485, .0050), (-.010, .1265, .1455, .0045)):
        ring = [(rx * math.sin(2 * math.pi * i / n), y, rz * math.cos(2 * math.pi * i / n) + (.003 if y > .1 else 0)) for i in range(n)]
        b.add(k.sweep(ring, (0, 1, 0), k.ring_pts(w, w, 4), close=True), BRASS, h, at="head", local=tilt)
    # Peak: a curved black visor with a brass edge.
    rows = []
    for i in range(13):
        a = math.radians(lerp(-68, 68, i / 12))
        base = np.array([.125 * math.sin(a), .0, .144 * math.cos(a)])
        out = .052 * math.cos(a) ** .7
        rows.append([base + np.array([math.sin(a) * out * t * .45, -.032 * t * math.cos(a) - .012 * t * t, math.cos(a) * out * t]) for t in (0, .5, 1.0)])
    top, under = k.shell(rows, .007)
    b.add(top, BLACK, h, at="head", local=tilt)
    b.add(under, BLACK, h, at="head", local=tilt)
    b.add(vm.tube([r[2] for r in rows], .0045, 5), BRASS, h, at="head", local=tilt)
    # Winged badge with a teal light.
    front = tilt @ tr(0, .078, .176) @ rot(x=-32)
    b.add(vm.cylinder(.019, .017, .012, 14, .003), BRASS, h, at="head", local=front @ rot(x=90))
    b.add(vm.ellipsoid(.0115, .0115, .008, 12, 6), "tint", h, at="head", local=front @ tr(0, 0, .013), ao=False)
    for s in (-1, 1):
        for j, (dx, dy, w) in enumerate(((.070, .030, .012), (.062, .010, .011), (.046, -.008, .009))):
            wing = [(.014 * s, -.004 + dy * .2), (dx * s, dy), (dx * .72 * s, dy - w), (.012 * s, -.016 + dy * .1)]
            b.add(vm.slab(wing if s < 0 else wing[::-1], .007, .0015, 1), BRASS, h, at="head",
                  local=front @ tr(0, 0, .004 - abs(dx) * .12 * 0) @ rot(y=0), flat=True)


# ------------------------------------------------------------------ coat

BODY = [(.70, .135, .112), (.655, .205, .138), (.60, .243, .160), (.52, .252, .174), (.42, .236, .170), (.32, .205, .152),
        (.24, .192, .146), (.17, .198, .152)]


def section(y):
    for a, b in zip(BODY, BODY[1:]):
        if a[0] >= y >= b[0]:
            t = (a[0] - y) / (a[0] - b[0])
            return lerp(a[1], b[1], t), lerp(a[2], b[2], t)
    return BODY[-1][1:] if y < BODY[-1][0] else BODY[0][1:]


def on_body(x, y, lift=0.0, back=False, n=2.5):
    rx, rz = section(y)
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n) * (-1 if back else 1)
    nr = Vector((math.copysign(abs(x / rx) ** (n - 1), x) / rx, 0, math.copysign(abs(z / rz) ** (n - 1), z) / rz)).normalized()
    return Vector((x, y, z)) + nr * lift, nr


def skirt(phi, t, off=0.0):
    """The coat skirt: phi round from the front (0) over his left, t down."""
    q = t ** .92
    folds = math.sin(phi * 7 + .6) + .4 * math.sin(phi * 12 + 2.1)
    folds = folds * .9 if folds > 0 else -abs(folds) ** 1.25 * 1.1
    amp = .034 * t ** .95
    rx, rz = .200 + .150 * q, .154 + .150 * q
    drop = lerp(.235, -.50, t) - .03 * math.cos(phi) * -t * (1 if math.cos(phi) < 0 else .6)
    return (math.sin(phi) * (rx + folds * amp + off), drop, math.cos(phi) * (rz + folds * amp + off))


def coat(b, hips, torso, legs):
    thigh_l, thigh_r = legs
    swing = [b.bone(n) for n in ("_coat_l", "_coat_r", "_coat_b")]

    def rule(co):
        up = smoothstep(.10, .27, co[1])
        leg = smoothstep(.06, -.46, co[1]) * .62
        left = smoothstep(-.12, .12, co[0])
        low = 1.0 - up
        # The skirt hangs from its own three pivots, so it can swing; the legs
        # still push it out of their way.
        cloth = smoothstep(.17, -.12, co[1]) * low * (1 - leg)
        back = smoothstep(1.5, 2.6, abs(math.atan2(co[0], co[2])))
        return {torso: up, hips: low * (1 - leg) - cloth, swing[0]: cloth * (1 - back) * left, swing[1]: cloth * (1 - back) * (1 - left),
                swing[2]: cloth * back, thigh_l: low * leg * left, thigh_r: low * leg * (1 - left)}

    n = 2.5
    b.add(vm.loft([(y, rx, rz, n) for y, rx, rz in BODY], 28, cap0=0.2, cap1=None), "hull+ink", rule, at="torso")
    # Skirt halves, open at the front and slit at the back, teal inside.
    for s in (-1, 1):
        rows, hem, line, turn, edge = [], [], [], [], []
        for i in range(23):
            u = i / 22
            col = []
            for j in range(10):
                t = j / 9
                a, e = .27 + .20 * t ** .8, math.pi - (.012 + .03 * t)
                col.append(skirt(s * lerp(a, e, u), t))
            rows.append(col)
            e0, e1 = .27 + .20, math.pi - .042
            hem.append(skirt(s * lerp(e0, e1, u), .975, .004))
            line.append(skirt(s * lerp(e0, e1, u), .905, .002))
        out, _ = k.shell(rows, .012)
        _, lining = k.shell([[c[j] for j in (0, 3, 6, 9)] for c in rows[::2]], .012)
        b.add(out, "hull+ink", rule, at="torso")
        b.add(lining, TEAL, rule, at="torso")
        b.add(k.sweep(hem, (0, 1, 0), k.ring_pts(.021, .0095, 6)), BRASS, rule, at="torso")
        b.add(k.sweep(line, (0, 1, 0), k.ring_pts(.007, .006, 4)), BRASS, rule, at="torso")
        # The front corner turned back to show the lining.
        for j in range(9):
            t = lerp(.06, .955, j / 8)
            a = .27 + .20 * t ** .8
            w = .05 + .36 * t
            turn.append([skirt(s * (a + w * i / 4), t, .006 + .016 * math.sin(math.pi * i / 4) * t) for i in range(5)])
            edge.append(skirt(s * (a + w), t, .011))
        flap, _ = k.shell(turn, .008)
        b.add(flap, TEAL, rule, at="torso")
        b.add(k.sweep(edge, (1, 0, 0), k.ring_pts(.0075, .006, 4)), BRASS, rule, at="torso")
        c = Vector(skirt(s * (.47 + .30), .90, .026))
        b.add(vm.ellipsoid(.02, .02, .012, 10, 6), BRASS, rule, at="torso", local=k.place(c, (c.x, 0, c.z)))

    # Ivory chest panel with a brass edge, buttons and a seam.
    ys = [.262, .32, .38, .44, .50, .56, .605, .64]
    half = [.062, .078, .096, .113, .130, .143, .138, .112]
    grid, brass = [], {-1: [], 1: []}
    for i in range(9):
        u = lerp(-1, 1, i / 8)
        grid.append([on_body(u * w, y, .010)[0] for y, w in zip(ys, half)])
    for y, w in zip(ys, half):
        for s in (-1, 1):
            brass[s].append(on_body(s * w, y, .011)[0])
    panel, _ = k.shell(grid, .014)
    b.add(panel, CLOTH, torso, at="torso")
    for s in (-1, 1):
        b.add(vm.tube(brass[s], .0075, 6), BRASS, torso, at="torso")
        for y in (.31, .39, .47, .55):
            w = np.interp(y, ys, half) * .68
            p, nr = on_body(s * w, y, .012)
            b.add(vm.ellipsoid(.0175, .0175, .011, 8, 5), BRASS, torso, at="torso", local=k.place(p, nr))
    b.add(vm.tube([on_body(0, y, .011)[0] for y in ys], .0035, 5), BRASS, torso, at="torso")
    # Medal bars on his left chest.
    for r in range(2):
        for c, col in enumerate((BRASS, "tint", IVORY)):
            p, nr = on_body(.165 + c * .024, .545 - r * .022, .006)
            b.add(k.block(.021, .017, .01, .002), col.replace("+ink", ""), torso, at="torso", local=k.place(p, nr), flat=True)

    # Back: a spine of steel clasps with brass frogging.
    for i in range(6):
        y = .60 - i * .058
        p, nr = on_body(0, y, .004, True)
        b.add(k.block(.036, .036, .022, .006), STEEL, torso, at="torso", local=k.place(p, nr), flat=True)
        for s in (-1, 1):
            pts = [on_body(s * lerp(.018, .125 - i * .008, t), y + .030 * t * t, .004, True)[0] for t in (0, .5, 1)]
            b.add(vm.tube(pts, .005, 4, [.006, .005, .003]), BRASS, torso, at="torso")

    # Belt: leather, with the team light all the way round on its lower edge.
    b.add(vm.band(.225, .278, .212, .166, n, .025, 28), LEATHER, vm.split(torso, hips, .24, .1), at="torso")
    b.add(vm.band(.198, .226, .211, .166, n, .025, 28), "team", vm.split(torso, hips, .24, .1), at="torso", ao=False)
    b.add(k.plate([(-.045, -.034), (.045, -.034), (.054, 0), (.045, .034), (-.045, .034), (-.054, 0)], .02, .005), BRASS, torso,
          at="torso", local=tr(0, .245, .172), flat=True)
    b.add(vm.slab([(.0, -.024), (.007, -.007), (.024, 0), (.007, .007), (0, .024), (-.007, .007), (-.024, 0), (-.007, -.007)], .008, .001, 1),
          IRON, torso, at="torso", local=tr(0, .245, .185), flat=True)
    for x in (-.115, .115):
        p, nr = on_body(x, .245, .024)
        b.add(k.block(.056, .062, .036, .008), LEATHER, vm.rigid(hips), at="torso", local=k.place(p, nr), flat=True)
        b.add(k.block(.015, .026, .008, .002), BRASS, vm.rigid(hips), at="torso",
              local=k.place(p + nr * .02 + Vector((0, .012, 0)), nr), flat=True)
    # Bedroll canister at the back of the belt.
    b.add(vm.cylinder(.036, .036, .19, 10, .008), IVORY, hips, at="torso", local=tr(.095, .262, -.198) @ rot(z=90))
    for x in (-.088, -.032, .032, .088):
        b.add(vm.cylinder(.040, .040, .020, 10), BRASS, hips, at="torso", local=tr(x + .010, .262, -.198) @ rot(z=90))

    # Collar: a standing collar open at the front, brass edge, steel gorget.
    rows, rim = [], []
    for i in range(19):
        a = lerp(.40, 2 * math.pi - .40, i / 18)
        back = (1 - math.cos(a)) / 2
        row = [(math.sin(a) * (.112 + .024 * h), .668 + .02 * back + (.052 + .040 * back) * h, math.cos(a) * (.098 + .026 * h) - .008 * h)
               for h in (0, .5, 1.0)]
        rows.append(row)
        rim.append(row[-1])
    out, lining = k.shell(rows, .011)
    b.add(out, "hull+ink", torso, at="torso")
    b.add(lining, TEAL, torso, at="torso")
    b.add(vm.tube(rim, .0058, 5), BRASS, torso, at="torso")
    b.add(vm.loft([(.66, .088, .080, 2), (.72, .074, .072, 2), (.77, .072, .072, 2)], 16, cap0=None, cap1=None), BLACK, torso, at="torso")
    b.add(vm.band(.690, .716, .086, .083, 2, .012, 18), STEEL, torso, at="torso")


# ------------------------------------------------------------------ limbs

def leg(b, name, thigh, shin):
    knee = vm.split(thigh, shin, -.46, .13)
    s = 1 if name == "leg_l" else -1
    b.add(vm.loft([(.06, .092, .098, 2.2), (-.12, .090, .096, 2.2), (-.30, .078, .084, 2.2), (-.44, .068, .074, 2.2), (-.56, .064, .068, 2.2)],
                  12, cap0=.4, cap1=None), "trim", knee, at=name)
    boot = [(-.932, .066, .128, 2.8, 0, .040), (-.915, .074, .137, 2.8, 0, .040), (-.875, .073, .122, 2.5, 0, .030), (-.825, .064, .084, 2.3, 0, .008),
            (-.72, .064, .070, 2.2, 0, -.004), (-.60, .078, .082, 2.2), (-.545, .082, .086, 2.2)]
    b.add(vm.loft(boot, 16, cap0=0, cap1=None), LEATHER, knee, at=name)
    b.add(vm.loft([(-.95, .074, .140, 3.0, 0, .040), (-.928, .080, .146, 3.0, 0, .040)], 16, cap0=0, cap1=0), BLACK, shin, at=name)
    # Steel toe cap.
    b.add(vm.sphere_patch(.074, -88, 88, 3, 80, 10, 5, ry=.052, rz=.088, center=(0, -.928, .098)), STEEL, shin, at=name)
    # Shin guard, knee cup and thigh plate, brass edged.
    def guard(rows_y, ang, lift, role, bone, edge=True):
        g = []
        for i in range(8):
            a = math.radians(lerp(-ang, ang, i / 7))
            g.append([(math.sin(a) * (rx + lift), y, math.cos(a) * (rz + lift)) for y, rx, rz in rows_y])
        out, _ = k.shell(g, .012)
        b.add(out, role, bone, at=name)
        if edge:
            for row in (0, -1):
                b.add(vm.tube([c[row] for c in g], .0055, 4), BRASS, bone, at=name)
    guard([(-.80, .064, .076), (-.70, .066, .072), (-.60, .080, .084), (-.52, .086, .090)], 62, .008, STEEL, shin)
    guard([(-.38, .074, .080), (-.28, .082, .088), (-.16, .090, .096)], 52, .006, IVORY, thigh)
    b.add(vm.ellipsoid(.046, .052, .030, 12, 8), IVORY, vm.split(thigh, shin, -.46, .05), at=name, local=tr(0, -.462, .070))
    b.add(vm.band(-.565, -.535, .087, .091, 2.2, .014, 14), BRASS, shin, at=name)
    b.add(vm.band(-.835, -.812, .068, .082, 2.3, .012, 14, cz=.006), BRASS, shin, at=name)


def arm(b, name, side):
    upper, fore = b.arm(name, -.29)
    elbow = vm.split(upper, fore, -.29, .13)
    # Sleeve with folds gathered above and below the elbow.
    rings = []
    for y, r in ((.075, .060), (.04, .086), (-.02, .091), (-.08, .084), (-.13, .081), (-.17, .076), (-.20, .080), (-.225, .073), (-.25, .078),
                 (-.28, .071), (-.31, .076), (-.335, .069), (-.36, .074), (-.40, .066), (-.45, .064)):
        rings.append((y, r, r * .97, 2.1))
    b.add(vm.loft(rings, 14, cap0=.6, cap1=None), "hull+ink", elbow, at=name)
    # Deep teal cuff with three brass bands.
    b.add(vm.loft([(-.52, .071, .071, 2.1), (-.515, .078, .078, 2.1), (-.42, .083, .083, 2.1), (-.413, .076, .076, 2.1)], 16, cap0=0, cap1=0),
          TEAL, fore, at=name)
    for j in range(3):
        y = -.497 + j * .027
        r = lerp(.080, .083, j / 2)
        b.add(vm.torus(r, .0055, 14, 3), BRASS, fore, at=name, local=tr(0, y, 0))
    hy = (b.mat(name).inverted() @ b.mat("hand_l" if side > 0 else "hand_r").translation).y
    b.add(vm.loft([(-.50, .050, .050, 2), (hy + .045, .044, .046, 2)], 12, cap0=None, cap1=None), IVORY, fore, at=name)
    b.add(k.fist(side, .021), IVORY, fore, at=name, local=tr(.006 * side, hy - .010, .004))
    return upper


def shoulders(b, up_l, up_r):
    # Right: a layered steel pauldron under the anchor, team light on its rim.
    for j, (y, r, drop) in enumerate(((.052, .112, -8), (-.012, .116, -30), (-.066, .112, -34))):
        g = []
        for i in range(14):
            a = math.radians(lerp(-190, 12, i / 13))
            col = []
            for p in ((74, 48, 20, drop) if j == 0 else (14, 0, drop + 8 if j == 1 else -14)):
                q = math.radians(p)
                col.append((math.cos(a) * r * math.cos(q), y + r * .92 * math.sin(q), math.sin(a) * -r * math.cos(q)))
            g.append(col)
        out, _ = k.shell(g, .011)
        b.add(out, STEEL, up_r, at="arm_r")
        b.add(vm.tube([c[-1] for c in g], .006, 5), "team" if j == 1 else BRASS, up_r, at="arm_r", ao=j != 1)
    # Left: a teal epaulette board with a brass crescent, fringe and team light.
    base = tr(.012, .098, 0) @ rot(z=-14)
    board = [(-.105, -.036), (.02, -.058), (.062, -.050), (.082, 0), (.062, .050), (.02, .058), (-.105, .036)]
    b.add(k.plate(board, .018, .005), TEAL, up_l, at="arm_l", local=base @ rot(x=-90), flat=True)
    rim = [(x, .012, -y) for x, y in board]
    b.add(vm.tube(rim, .006, 5), BRASS, up_l, at="arm_l", local=base)
    crescent = [(.082 * math.cos(a) + .010, .004, .070 * math.sin(a)) for a in [math.radians(lerp(-100, 100, i / 12)) for i in range(13)]]
    b.add(vm.tube(crescent, .012, 6), BRASS, up_l, at="arm_l", local=base)
    for i in range(10):
        a = math.radians(lerp(-92, 92, i / 9))
        p = base @ Vector((.084 * math.cos(a) + .010, 0, .072 * math.sin(a)))
        b.add(vm.tube([(p.x, p.y, p.z), (p.x + .010 * math.cos(a), p.y - .035, p.z + .008 * math.sin(a)), (p.x + .008 * math.cos(a), p.y - .070, p.z + .008 * math.sin(a))],
                      .0075, 4), BRASS, up_l, at="arm_l")
    b.add(vm.cylinder(.016, .013, .012, 12, .003), "team", up_l, at="arm_l", local=base @ tr(.02, .008, 0), ao=False)


# ------------------------------------------------------------------ the grav anchor

def anchor(b):
    a, ring = b.bone("_anchor"), b.bone("_ring")
    # Ring at the top (its own node: it swells on the ultimate) and stock.
    b.add(vm.torus(.115, .024, 24, 6), "var:_ring_mat", ring, at="_ring", ao=False)
    b.add(k.block(.072, .07, .06, .010), IRON, a, at="_anchor", local=tr(0, .612, 0), flat=True)
    b.add(k.block(.088, .084, .078, .012), IRON, a, at="_anchor", local=tr(0, .46, 0), flat=True)
    for s in (-1, 1):
        b.add(vm.cylinder(.025, .015, .20, 10), STEEL, a, at="_anchor", local=tr(.035 * s, .46, 0) @ rot(z=-90 * s))
        b.add(vm.ellipsoid(.034, .034, .034, 10, 7), BRASS, a, at="_anchor", local=tr(.248 * s, .46, 0))
        b.add(vm.cylinder(.029, .029, .020, 10, .004), BRASS, a, at="_anchor", local=tr(.075 * s, .46, 0) @ rot(z=-90 * s))
    b.add(vm.cylinder(.028, .028, .07, 10), STEEL, a, at="_anchor", local=tr(0, .53, 0))
    # Wrapped grip.
    wrap = []
    for i in range(9):
        y = .40 - i * .03
        wrap += [(y, .030, .030, 2), (y - .015, .0355, .0355, 2)]
    b.add(vm.loft(wrap, 10, cap0=0, cap1=0), GRIP, a, at="_anchor")
    for y in (.405, .125):
        b.add(vm.cylinder(.045, .045, .026, 12, .006), BRASS, a, at="_anchor", local=tr(0, y - .013, 0))
    # Shaft: eight-sided, widening to the housing, a glowing slot front and back.
    ys = [.115, .06, .03, -.25, -.50, -.56]
    ws, ds = [.056, .066, .080, .092, .106, .126], [.054, .058, .066, .074, .080, .088]
    b.add(k.sweep([(0, y, 0) for y in ys], (1, 0, 0), [k.chamfered(w, d, w * .24) for w, d in zip(ws, ds)]), STEEL, a, at="_anchor", flat=True)
    for s in (-1, 1):
        def on(y):
            return s * .5 * np.interp(-y, [-q for q in ys], ds)
        for role, w, y0, y1, dep, ao in ((IRON, .019, -.02, -.49, .010, True), ("tint", .0085, -.045, -.465, .018, False)):
            pts = [(-w * .8, y0), (0, y0 + .018), (w * .8, y0), (w, y1), (0, y1 - .018), (-w, y1)]
            o = vm.slab(pts[::-1], dep, .002, 1)
            for v in o.verts:
                v.co.z += on(v.co.y)
            b.add(o, role, a, at="_anchor", ao=ao, flat=True)
        # One brass tally per ship brought home.
        for i in range(7):
            y = -.18 - i * .046
            b.add(vm.rbox(.010, .013, .044, .1, 1), BRASS, a, at="_anchor",
                  local=tr(s * (.5 * np.interp(-y, [-q for q in ys], ws) + .002), y, 0), flat=True)
    for y, w, d in ((.015, .096, .082), (-.115, .100, .086), (-.505, .126, .098)):
        b.add(k.sweep([(0, y + .015, 0), (0, y - .015, 0)], (1, 0, 0), k.chamfered(w, d, .024)), BRASS, a, at="_anchor", flat=True)
    # Carry handle on the back, where his right hand holds it.
    b.add(vm.tube([(-.03, -.60, -.035), (-.100, -.606, -.048), (-.121, -.609, -.075), (-.123, -.611, -.185)], .019, 8), GRIP, a, at="_anchor")
    b.add(vm.ellipsoid(.027, .027, .020, 8, 6), BRASS, a, at="_anchor", local=tr(-.123, -.611, -.192))
    # Housing: a thick ring round the gravity core.
    c = tr(0, -.68, 0) @ rot(x=90)
    prof = [(.094, -.040), (.112, -.056), (.138, -.056), (.158, -.036), (.158, .036), (.138, .056), (.112, .056), (.094, .040)]
    n = 24
    pts = [(math.cos(2 * math.pi * i / n), 0, math.sin(2 * math.pi * i / n)) for i in range(n)]
    house = vm.bmesh.new()
    loops = [[house.verts.new((r * x, h, r * z)) for r, h in prof] for x, _, z in pts]
    for i in range(n):
        p, q = loops[i], loops[(i + 1) % n]
        for j in range(len(prof)):
            m = (j + 1) % len(prof)
            house.faces.new((p[j], p[m], q[m], q[j]))
    vm.bmesh.ops.recalc_face_normals(house, faces=house.faces)
    b.add(house, STEEL, a, at="_anchor", local=c, flat=True)
    b.add(vm.ellipsoid(.058, .058, .058, 12, 8), "rgb:0B0E12", a, at="_anchor", local=c, ao=False)
    for t, r in ((rot(), .077), (rot(x=62), .070), (rot(z=-55), .073)):
        b.add(vm.torus(r, .0048, 16, 4), "tint", a, at="_anchor", local=c @ t, ao=False)
    for s in (-1, 1):
        b.add(vm.torus(.108, .008, n, 4), BRASS, a, at="_anchor", local=c @ tr(0, .057 * s, 0))
        b.add(vm.torus(.127, .0045, n, 4), "tint", a, at="_anchor", local=c @ tr(0, .0575 * s, 0), ao=False)
    # Arms: two plated segments a side with a glowing joint, then the fluke.
    for s in (-1, 1):
        def curve(t):
            q = math.radians(lerp(6, 96, t))
            return (s * (.115 + .285 * math.sin(q)), -.46 - .275 * math.cos(q) + .02 * t, 0)
        for t0, t1 in ((.02, .46), (.54, 1.0)):
            seg = [curve(lerp(t0, t1, i / 5)) for i in range(6)]
            sec = []
            for i in range(6):
                t = lerp(t0, t1, i / 5)
                w, d = lerp(.115, .066, t), lerp(.098, .064, t)
                f = .86 if i in (0, 5) else 1.0
                sec.append(k.chamfered(d * f, w * f, w * .24))
            b.add(k.sweep(seg, (0, 0, 1), sec), STEEL, a, at="_anchor", flat=True)
            tm = (t0 + t1) / 2
            w, d = lerp(.115, .066, tm) + .010, lerp(.098, .064, tm) + .010
            b.add(k.sweep([curve(tm - .035), curve(tm), curve(tm + .035)], (0, 0, 1), k.chamfered(d, w, w * .24)), BRASS, a, at="_anchor", flat=True)
        b.add(vm.tube([curve(.40), curve(.5), curve(.60)], .030, 8), "tint", a, at="_anchor", ao=False)
        tip = Vector(curve(1.0))
        place = tr(tip.x, tip.y + .012, 0) @ rot(z=-6 * s)
        fluke = [(0, .205), (-.048, .120), (-.098, .018), (-.086, -.024), (-.034, -.012), (-.026, -.040), (.026, -.040), (.034, -.012), (.086, -.024), (.098, .018), (.048, .120)]
        b.add(k.plate(fluke, .042, .009), STEEL, a, at="_anchor", local=place, flat=True)
        inner = [(0, .160), (-.034, .100), (-.068, .024), (-.022, .014), (0, .022), (.022, .014), (.068, .024), (.034, .100)]
        b.add(vm.slab(inner, .050, .002, 1), TEAL, a, at="_anchor", local=place, flat=True)
        b.add(vm.slab([(0, .130), (-.007, .085), (0, .038), (.007, .085)], .056, .001, 1), "tint", a, at="_anchor", local=place, ao=False, flat=True)
    # Hammer block at the foot.
    b.add(k.block(.13, .06, .09, .010), IRON, a, at="_anchor", local=tr(0, -.845, 0), flat=True)
    b.add(k.block(.235, .085, .155, .018), STEEL, a, at="_anchor", local=tr(0, -.905, 0), flat=True)
    for s in (-1, 1):
        b.add(k.block(.022, .094, .164, .007), BRASS, a, at="_anchor", local=tr(.078 * s, -.905, 0), flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    thigh_l, shin_l = b.leg("leg_l", -.46, -.875)
    thigh_r, shin_r = b.leg("leg_r", -.46, -.875)
    coat(b, hips, torso, (thigh_l, thigh_r))
    leg(b, "leg_l", thigh_l, shin_l)
    leg(b, "leg_r", thigh_r, shin_r)
    up_l = arm(b, "arm_l", 1)
    up_r = arm(b, "arm_r", -1)
    shoulders(b, up_l, up_r)
    head(b)
    anchor(b)
