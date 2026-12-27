"""Glass, Assassin (Drifters): a buoy mechanic who stood too close when the
buoy slipped, and came back a little out of step.

Made by Opus 5.6 (Dec 2026): a slender figure in a smoked, ribbed relay suit.
Its teal plates are cracked like a window hit from one side: the cracks run
out from the left side of the chest, lit from inside, and die away to the right. Crystal
grew where the slip touched: long orchid spars off both shoulders (the left,
the knife side, is the bigger), a crest swept back from the sealed helmet, a
few more down the left arm. Every spar and every knife is broken near its tip,
and the tip hangs a hair to one side of where it should be. The helmet is cut
like a stone, a dark ridged face pane under one bright chevron. The left hand
pinches four glass knives like a fan of cards; two more hover. The Drifter in
the rest: a flat relay pack, a buoy line and the tag of Buoy Seven on the hip,
and a half-skirt torn into points.
"""

import math

import numpy as np
import vm
from mathutils.bvhtree import BVHTree
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"  # smoked glass paint, darkened per vertex
PAINT = "rgb:FFFFFF+ink"  # everything with its own colors
FLAT = "rgb:FFFFFF"  # the same without an outline: pieces lying on others
STEEL = "rgb:4B4857+metal+ink"
PANE = "rgb:FFFFFF+metal"  # the dark face pane
LIT, VISOR = "tint", "core"
TEAL, LILAC, PALE = "6FC2B4", "B7A2E6", "D3F1E6"
ROOT, MID, TIP = "8A4FA0", "F2A2D0", "FFF0F7"
DARK, INKY, BONE, ROPE = "35313F", "15131C", "E4DDD0", "C9B79A"

BODY = k.Skin([(.735, .056, .056), (.70, .104, .078), (.66, .156, .098), (.60, .176, .112), (.53, .172, .118), (.46, .158, .114),
               (.38, .134, .100), (.30, .121, .090), (.23, .126, .092), (.16, .144, .101), (.08, .158, .108)], 2.4)
HIP = k.Skin([(.16, .150, .108), (.08, .164, .114), (.0, .176, .120), (-.12, .182, .124)], 2.4)
THIGH = k.Skin([(.05, .080, .088), (-.08, .083, .090), (-.20, .076, .083), (-.32, .065, .071), (-.44, .056, .061), (-.50, .054, .058)], 2.2)
SHIN = k.Skin([(-.46, .054, .060), (-.54, .056, .067), (-.64, .054, .067), (-.74, .045, .053), (-.84, .037, .042), (-.90, .036, .042)], 2.2)
FLOOR = -.98  # in a leg's space


# ------------------------------------------------------------------ paint

def solid(hexa, f=1.0):
    c = tuple(k.srgb(hexa) * f)
    return lambda co: c


def suit(co):
    return (.98, .95, 1.0)


def orchid(y0, y1):
    """Crystal: dark orchid at the root, nearly white at the tip."""
    a, m, t = k.srgb(ROOT), k.srgb(MID), k.srgb(TIP)

    def fn(co):
        u = min(max((co[1] - y0) / (y1 - y0), 0), 1)
        return tuple(a + (m - a) * u / .45 if u < .45 else m + (t - m) * (u - .45) / .55)
    return fn


def sheen(hexa, f, half=.04):
    """A pane's paint: brighter toward its upper corner, like a reflection."""
    c = k.srgb(hexa) * f

    def fn(co):
        return tuple(np.clip(c * lerp(.80, 1.16, smoothstep(-half, half, co[0] * .5 + co[1])), 0, 1))
    return fn


# ------------------------------------------------------------------ shapes

def clip(poly, p, n):
    """The part of a 2D polygon on the side of point p that n points away from."""
    out = []
    for i, a in enumerate(poly):
        c = poly[(i + 1) % len(poly)]
        da, dc = (a - p) @ n, (c - p) @ n
        if da <= 0:
            out.append(a)
        if (da < 0 < dc) or (dc < 0 < da):
            out.append(a + (c - a) * da / (da - dc))
    return out


def panes(b, skin, bone, at, region, seeds, lift=.010, thick=.012, gap=.008, seed=1, role=FLAT, tilt=3.0, low=.0045, paint=None):
    """Broken glass on a body: `region` (angle, height) is cut into one flat
    pane per seed point, each tipped a little its own way."""
    rng = np.random.default_rng(seed)
    r = sum(skin.section(np.mean([y for _, y in region]))) * .5 * math.pi / 180
    flat = lambda q: np.array([q[0] * r, q[1]])
    reg, pts = [flat(q) for q in region], [flat(s) for s in seeds]
    for i, s in enumerate(pts):
        poly = reg
        for j, o in enumerate(pts):
            if j != i and poly:
                n = (o - s) / np.linalg.norm(o - s)
                poly = clip(poly, (s + o) / 2 - n * gap / 2, n)
        # Corners closer than a few millimeters become one.
        poly = [q for m, q in enumerate(poly) if np.linalg.norm(q - poly[m - 1]) > low]
        if len(poly) < 3:
            continue
        mid = sum(poly) / len(poly)
        p, n = skin.around(mid[0] / r, mid[1], lift)
        f = k.place(p, n)
        inv = f.inverted()
        line = [(inv @ skin.around(q[0] / r, q[1], lift)[0]) for q in poly]
        line = [(q.x, q.y) for q in line]
        if sum(a[0] * c[1] - c[0] * a[1] for a, c in zip(line, line[1:] + line[:1])) < 0:
            line.reverse()
        t = rng.normal(0, tilt, 2)
        hexa = paint(i, mid[0] / r, mid[1]) if paint else (LILAC if rng.random() < .16 else TEAL)
        b.add(k.plate(line, thick, .0028), role, bone, at=at, local=f @ rot(x=t[0], y=t[1]), flat=True,
              color=sheen(hexa, rng.uniform(.84, 1.08)))


def struck(center, region, rings, seed, r):
    """Seed points round a blow: few and close at the center, more farther out."""
    rng = np.random.default_rng(seed)
    out = []
    y0, y1 = min(y for _, y in region) - .02, max(y for _, y in region) + .02
    a0, a1 = min(a for a, _ in region) - 6, max(a for a, _ in region) + 6
    for rad, n in rings:
        off = rng.uniform(0, 1)
        for i in range(n):
            t = 2 * math.pi * (i + off + rng.uniform(-.18, .18)) / n
            q = rad * rng.uniform(.88, 1.12)
            a, y = center[0] + q * math.cos(t) / r, center[1] + q * math.sin(t)
            if a0 < a < a1 and y0 < y < y1:
                out.append((a, y))
    return out


def spar(length, r, seed, sides=5, cut=.62, slip=.20, w=.003):
    """A grown crystal along +Y with its top broken off: (body, tip, the light
    in the break). The tip hangs `slip` radii to one side. cut=1 leaves it
    whole: (body, None, None)."""
    rng = np.random.default_rng(seed)
    ph, jit = rng.uniform(0, 6), rng.uniform(.80, 1.14, sides)
    way = rng.uniform(0, 6)
    side = np.array([math.cos(way), math.sin(way)]) * r

    def ring(t, s, dy=0.0, off=0.0):
        q = [ph + 2 * math.pi * i / sides for i in range(sides)]
        o = side * (.35 * t + off)
        return [(r * s * jit[i] * math.cos(a) + o[0], length * t + dy * math.sin(a) * r, r * s * jit[i] * math.sin(a) + o[1]) for i, a in enumerate(q)]
    end = [(side[0] * .35, length, side[1] * .35)]
    if cut >= 1:
        return k.shard(ring(-.04, .62) + ring(.20, 1.0) + ring(.52, .74) + end, w * .7), None, None
    body = k.shard(ring(-.04, .62) + ring(.16, 1.0) + ring(cut, .72, .5), w)
    tip = k.shard(ring(cut + .05, .64, .5, slip) + [(end[0][0] + side[0] * slip, length, end[0][2] + side[1] * slip)], 0)
    m = Vector((side[0] * .35 * cut, length * (cut - .03), side[1] * .35 * cut))
    return body, tip, vm.tube([m, m + Vector((0, length * .12, 0))], r * .30, 4)


def grow(b, bone, at, local, length, r, seed, role=PAINT, **kw):
    """Adds a spar. A broken-off tip is all light: the part out of step."""
    body, tip, glow = spar(length, r, seed, **kw)
    b.add(body, role, bone, at=at, local=local, color=orchid(-.02 * length, length * (1 if tip is None else .80)), flat=True, ao=False)
    if tip:
        b.add(vm.merge(tip, glow), LIT, bone, at=at, local=local, ao=False)


def knife(length, w, t, seed=0):
    """A glass knife along -Y from the origin: a long sliver with one straight
    and one bellied edge and a ridge down both faces. Its last third is broken
    off and slipped sideways. Returns (blade, everything lit: the tip, the
    bellied edge and the break)."""
    def cut(u, s, off=0.0, dy=0.0):
        x0, x1 = -w * .40 * s, w * .60 * s
        ridge = -w * .06 * s
        y = -length * u
        return [(x0 + off, y - dy, 0), (x1 + off, y + dy, 0), (ridge + off, y, t * .5 * (.4 + .6 * s)), (ridge + off, y, -t * .5 * (.4 + .6 * s))]
    slip = w * .16
    blade = k.shard(cut(0, .42) + cut(.16, .92) + cut(.36, 1.0) + cut(.64, .84, 0, .016), .002)
    tip = k.shard(cut(.69, .76, slip, .016) + cut(.84, .42, slip) + [(slip - w * .20, -length, 0)], 0)
    edge = [(w * .6 * s, -length * u + dy, 0) for u, s, dy in ((.10, .70, 0), (.16, .92, 0), (.36, 1.0, 0), (.64, .84, .016))]
    glow = vm.tube([(0, -length * .60, 0), (slip * .6, -length * .72, 0)], t * .28, 4)
    return blade, vm.merge(tip, vm.tube(edge, .0038, 4, [.002, .0038, .0038, .0038]), glow)


def add_knife(b, bone, at, local, length, w, t):
    blade, lit = knife(length, w, t)
    a, m, z = k.srgb("B565A8"), k.srgb("FAB4D8"), k.srgb("FFF2F8")

    def c(co):
        u = min(max(-co[1] / length, 0), 1)
        return tuple(a + (m - a) * u / .3 if u < .3 else m + (z - m) * (u - .3) / .7)
    b.add(blade, PAINT, bone, at=at, local=local, color=c, flat=True, ao=False)
    b.add(lit, LIT, bone, at=at, local=local, ao=False)


def both(*pts):
    """Points on the middle plane as they are, the others on both sides."""
    return [q for x, y, z in pts for q in ([(x, y, z), (-x, y, z)] if x else [(0, y, z)])]


# ------------------------------------------------------------------ body

BLOW = (36, .565)  # where the slip came through
CHEST = [(-58, .425), (-24, .365), (0, .340), (24, .365), (58, .425), (66, .55), (52, .640), (17, .664), (0, .630), (-17, .664), (-52, .640), (-66, .55)]


def body(b, hips, torso, legs):
    waist = vm.split(torso, hips, .16, .14)
    b.add(vm.loft([(-.115, .100, .080, 2.4), (-.05, .156, .110, 2.5), (.04, .162, .112, 2.5), (.12, .148, .104, 2.4)], 22, cap0=.3, cap1=None), SUIT, hips, at="hips", color=suit)
    b.add(BODY.mesh(26, cap0=.2), SUIT, waist, at="torso", color=suit)
    # The breastplate, struck on the left side.
    r = sum(BODY.section(.5)) * .5 * math.pi / 180
    seeds = struck(BLOW, CHEST, ((.034, 5), (.082, 8), (.142, 10), (.215, 12), (.30, 14)), 11, r)
    panes(b, BODY, torso, "torso", CHEST, seeds, .012, .015, .0085, 3, tilt=2.6, paint=lambda i, a, y: LILAC if (i * 7) % 11 < 2 else TEAL)
    # The light in its cracks, only round the blow.
    b.add(BODY.sheet([4, -8, -14, -10, 6], [55, 62, 63, 60, 48], [.405, .46, .53, .59, .632], .0085, .003, 10)[0], LIT, torso, at="torso", ao=False)
    p, n = BODY.around(BLOW[0], BLOW[1], .004)
    f = k.place(p, n)
    for dx, dy, l, rr, ax, az, s in ((0, .004, .130, .020, 58, -30, 3), (-.016, -.010, .085, .014, 72, 34, 5), (.018, -.012, .085, .014, 92, -58, 8), (-.004, .016, .080, .012, 40, 14, 9)):
        grow(b, torso, "torso", f @ tr(dx, dy, 0) @ rot(x=ax, z=az), l, rr, s, FLAT, cut=1)
    # Bellows under it.
    for i, y in enumerate((.232, .262, .292, .322, .352)):
        rx, rz = BODY.section(y)
        b.add(vm.moved(vm.torus(1, .085, 22, 4), vm.scl(rx + .001, .085, rz + .001)), SUIT, waist, at="torso", local=tr(0, y, 0), color=solid("FFFFFF", .40))
    # Belt: team light all the way round between dark rails.
    b.add(vm.band(.148, .188, .160, .117, 2.4, .022, 26), "team", waist, at="torso", ao=False)
    for y0, y1 in ((.130, .150), (.186, .204)):
        b.add(vm.band(y0, y1, .164, .121, 2.4, .026, 26), STEEL, waist, at="torso")
    b.add(k.shard(k.slate([(0, .046), (-.034, .010), (-.020, -.036), (0, -.048), (.030, -.026), (.036, .014)], .012, -.010, (-.004, .004, .020), .62), .003), PAINT,
          waist, at="torso", local=tr(0, .166, .122), color=sheen(PALE, .95), flat=True)
    # Two mechanic's pouches on the right front of the belt.
    for a, w in ((-42, .056), (-74, .050)):
        p, n = HIP.around(a, .085, .016)
        f = k.place(p, n)
        b.add(k.block(w, .072, .034, .007, (.94, .9)), PAINT, vm.pinned(waist, .166), at="hips", local=f, color=solid(DARK, 1.15), flat=True)
        b.add(k.block(w + .006, .026, .040, .005), PAINT, vm.pinned(waist, .166), at="hips", local=f @ tr(0, .026, .001), color=solid("3E3A4C"), flat=True)
        b.add(k.block(.012, .020, .046, .003), FLAT, vm.pinned(waist, .166), at="hips", local=f @ tr(0, .016, 0), color=solid(LILAC), flat=True)
    # Hip panes in front, riding the thighs.
    for s, thigh in ((1, legs[0]), (-1, legs[1])):
        ride = lambda co, t=thigh: {hips: 1 - .8 * smoothstep(.03, -.12, co[1]), t: .8 * smoothstep(.03, -.12, co[1])}
        if s > 0:
            panes(b, HIP, ride, "hips", [(14, .11), (24, -.075), (54, -.135), (68, -.02), (62, .11)], [(24, .06), (50, .055), (34, -.05), (58, -.055)], .016, .014, .008, 21, PAINT)
    # Collar: a cut ring, open at the throat, the sealed neck inside it.
    b.add(vm.loft([(.655, .070, .066, 2), (.70, .062, .062, 2), (.790, .068, .068, 2)], 16, cap0=None, cap1=None), SUIT, torso, at="torso", color=solid("FFFFFF", .36))
    ang = (28, 72, 122, 180, 238, 288, 332)
    for i, (a, c) in enumerate(zip(ang, ang[1:])):
        h0, h1 = [.052 + .040 * (1 - math.cos(math.radians(q))) / 2 for q in (a, c)]
        pt = lambda q, h, o: (math.sin(math.radians(q)) * (.112 + .012 * h / .09 + o), .672 + h, math.cos(math.radians(q)) * (.092 + .014 * h / .09 + o) - .008)
        g = 2.0
        b.add(k.shard([pt(a + g, -.018, 0), pt(c - g, -.018, 0), pt(a + g, h0, 0), pt(c - g, h1, 0),
                       pt(a + g, -.018, -.016), pt(c - g, -.018, -.016), pt(a + g, h0, -.012), pt(c - g, h1, -.012)], .003), PAINT, torso, at="torso",
              color=solid(TEAL if i in (0, 2, 3, 5) else LILAC, (.92, .84, .98, .90, .86, 1.0)[i]), flat=True)
    pack(b, torso)


def pack(b, torso):
    """The flat relay pack that feeds the helmet."""
    out = [(-.060, -.118), (.060, -.118), (.088, -.060), (.084, .070), (.050, .112), (-.050, .112), (-.084, .070), (-.088, -.060)]
    at = tr(0, .490, -.140) @ rot(y=180)
    b.add(k.shard(k.slate(out, .030, -.040, None, .80), .006), PAINT, torso, at="torso", local=at, color=solid("3B3848"), flat=True)
    b.add(k.block(.022, .150, .012, .004), "team", torso, at="torso", local=at @ tr(0, .004, .031), ao=False, flat=True)
    for s in (-1, 1):
        rim = [(.018, -.084), (.046, -.078), (.060, -.040), (.058, .040), (.036, .080), (.018, .080)]
        rim = [(x * s, y) for x, y in rim][::s]
        b.add(k.plate(rim, .012, .003), FLAT, torso, at="torso", local=at @ tr(0, .002, .032), color=sheen(TEAL if s > 0 else LILAC, .92, .1), flat=True)
        # Hoses up to the helmet.
        b.add(vm.tube([(.058 * s, .585, -.142), (.078 * s, .650, -.150), (.070 * s, .705, -.132), (.046 * s, .730, -.090)], .0125, 7), PAINT, torso, at="torso", color=solid(DARK, 1.2))
        for t in ((.071 * s, .628, -.150), (.077 * s, .672, -.146)):
            b.add(vm.torus(.0135, .0045, 8, 4), FLAT, torso, at="torso", local=tr(*t) @ rot(x=16), color=solid(LILAC, .9))
        # Shoulder-blade panes each side of it.
        reg = [(124 * s, .47), (150 * s, .42), (150 * s, .60), (134 * s, .650), (112 * s, .630)]
        panes(b, BODY, torso, "torso", reg, [(126 * s, .60), (140 * s, .54), (142 * s, .46)] if s > 0 else [(130 * s, .60), (140 * s, .49)], .011, .012, .008, 31, PAINT)
    grow(b, torso, "torso", tr(.060, .570, -.166) @ rot(x=-34) @ rot(z=-34), .190, .024, 14)
    grow(b, torso, "torso", tr(.078, .520, -.166) @ rot(x=-40) @ rot(z=-66), .120, .017, 15, cut=1)


def shoulders(b, torso):
    """The spars: a big stand on the left, a smaller one on the right."""
    stands = {1: ((0, 0, .37, .042, -38, -14), (.030, .046, .235, .031, -52, 26), (-.040, .030, .20, .027, -14, 18), (.034, -.052, .27, .034, -62, -34), (-.030, -.050, .175, .024, -16, -40), (.052, .004, .16, .022, -84, 6)),
              -1: ((0, 0, .27, .034, -40, -14), (.026, .042, .165, .024, -56, 26), (.030, -.044, .185, .026, -64, -32), (-.030, .006, .13, .020, -12, 8))}
    for s, spars in stands.items():
        f = tr(.196 * s, .688, -.004)
        size = 1.0 if s > 0 else .88
        # The dark socket it grew through, and the team light round its foot.
        rim = [(.074 * size * math.cos(a) * (1.0 if i % 2 else 1.1), .092 * size * math.sin(a) * (1.0 if i % 2 else 1.08)) for i, a in enumerate([2 * math.pi * j / 9 for j in range(9)])]
        b.add(k.shard([(x, -.020, z) for x, z in rim] + [(x * .74, .026, z * .74) for x, z in rim], .004), PAINT, torso, at="torso", local=f @ rot(z=-24 * s), color=solid(DARK, 1.2), flat=True)
        arc = [(.082 * size * math.cos(a) * s, .004, .100 * size * math.sin(a)) for a in [math.radians(lerp(-104, 104, i / 12)) for i in range(13)]]
        b.add(vm.tube(arc, .0095, 5), "team", torso, at="torso", local=f @ rot(z=-24 * s), ao=False)
        for i, (x, z, l, r, az, ax) in enumerate(spars):
            grow(b, torso, "torso", f @ tr(x * s, .008 - .020 * (x > .02), z) @ rot(x=ax, z=az * s), l * 1.06, r, 40 + i + (20 if s < 0 else 0), cut=.60 if l > .19 else 1)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.47, -.90)
    knee = vm.split(thigh, shin, -.47, .13)
    b.add(vm.loft([(r[0], r[1], r[2], 2.2) for r in THIGH.rings[:-1]] + [(r[0], r[1], r[2], 2.2, 0, -.006) for r in SHIN.rings[1:]], 16, cap0=.4, cap1=None),
          SUIT, knee, at=name, color=suit)
    s = side
    # Thigh panes on the front and outside; the left ones still lit.
    region = [(-34 * s, -.150), (30 * s, -.105), (98 * s, -.140), (112 * s, -.260), (70 * s, -.372), (4 * s, -.392), (-34 * s, -.290)]
    seeds = [(-14, -.19), (30, -.165), (82, -.18), (98, -.27), (46, -.245), (2, -.275), (62, -.325), (16, -.345), (-22, -.31)] if s > 0 else \
            [(-12, -.20), (40, -.17), (88, -.22), (36, -.28), (-14, -.32), (72, -.32)]
    panes(b, THIGH, thigh, name, region, [(a * s, y) for a, y in seeds], .010, .014, .0085, 50 + s, PAINT if s < 0 else FLAT, tilt=2)
    if s > 0:
        b.add(THIGH.sheet([-16, -24, -20, 14], [56, 84, 88, 52], [-.355, -.29, -.21, -.150], .006, .003, 8)[0], LIT, thigh, at=name, ao=False)
    b.add(vm.band(-.418, -.396, .068, .073, 2.2, .012, 14), STEEL, thigh, at=name)
    # Knee: a cut stone.
    b.add(k.shard([(0, .088, .010), (-.034, .040, .004), (.034, .034, .004), (-.040, -.022, 0), (.038, -.030, 0), (.004, -.082, .006), (-.003, .012, .044), (.002, -.026, .042),
                   (-.032, 0, -.026), (.032, 0, -.026)], .004), PAINT, vm.split(thigh, shin, -.47, .05), at=name, local=tr(0, -.470, .056), color=sheen(PALE, .92, .08), flat=True)
    # Greave: two long facets meeting in a ridge, a third outside.
    top, low = -.545, -.850
    ridge = [(0, top, .098), (.004 * s, -.66, .096), (0, low, .070)]
    for q, paint in ((1, TEAL), (-1, LILAC)):
        e = [(.046 * q, top + .020, .060), (.060 * q, -.65, .040), (.042 * q, low + .012, .030)]
        g = .0035 * q
        front = [(x + g, y, z) for x, y, z in ridge] + e
        back = [(x * .86, y, z - .016) for x, y, z in front]
        b.add(k.shard(front + back, .003), PAINT, shin, at=name, color=lambda co, p=paint: tuple(k.srgb(p) * lerp(.72, 1.05, smoothstep(low, top, co[1]))), flat=True)
    b.add(k.shard([(.062 * s, -.560, .034), (.067 * s, -.66, .020), (.047 * s, -.80, .012), (.062 * s, -.570, -.034), (.064 * s, -.66, -.040), (.046 * s, -.76, -.026),
                   (.050 * s, -.560, .030), (.052 * s, -.66, -.036), (.036 * s, -.78, 0), (.050 * s, -.575, -.030)], .003), PAINT, shin, at=name, color=solid("4E8E88"), flat=True)
    # Two pads on the calf.
    for y in (-.60, -.68):
        b.add(k.block(.056, .064, .018, .006), PAINT, shin, at=name, local=tr(0, y, -.066 if y > -.65 else -.060) @ rot(x=-4), color=solid(DARK, 1.2), flat=True)
    # Boot: slim, high in the heel, drawn to a point.
    path = [(0, -.850, -.002), (0, -.890, .010), (0, -.918, .046), (0, -.940, .096), (0, -.955, .140), (0, -.964, .178)]
    size = [(.088, .092), (.090, .096), (.088, .080), (.086, .058), (.066, .040), (.018, .018)]
    b.add(k.sweep(path, (1, 0, 0), [k.chamfered(w, h, min(w, h) * .30) for w, h in size]), PAINT, shin, at=name, flat=True, color=solid("37343F"))
    b.add(k.shard(both((0, -.905, .098), (.034, -.920, .092), (.046, -.952, .096), (.030, -.950, .148), (0, -.926, .150), (0, -.962, .190), (.012, -.964, .180)), .003), PAINT, shin, at=name,
          color=lambda co: tuple(k.srgb(TEAL) * lerp(1.05, .72, smoothstep(.09, .19, co[2]))), flat=True)
    sole = [(-.034, -.002), (.034, -.002), (.049, .070), (.048, .122), (.026, .172), (0, .194), (-.026, .172), (-.048, .122), (-.049, .070)]
    b.add(k.plate(sole, .018, .004), PAINT, shin, at=name, local=tr(0, FLOOR + .0095, 0) @ rot(x=90) @ vm.scl(1, 1, -1), color=solid(INKY), flat=True)
    b.add(k.shard([(x, y, z) for x, z in ((-.034, .012), (.034, .012), (-.030, -.052), (.030, -.052)) for y in (-.912,)] +
                  [(x, FLOOR + .001, z) for x, z in ((-.026, .006), (.026, .006), (-.020, -.050), (.020, -.050))], .004), PAINT, shin, at=name, color=solid(INKY, 1.4), flat=True)
    b.add(vm.band(-.866, -.840, .052, .056, 2.2, .014, 14), STEEL, shin, at=name)
    b.add(k.block(.064, .018, .050, .004), FLAT, shin, at=name, local=tr(0, -.884, .046) @ rot(x=36), color=solid(LILAC, .8), flat=True)


def arm(b, name, side, hand):
    upper, fore = b.arm(name, -.29)
    elbow = vm.split(upper, fore, -.29, .12)
    left = side > 0
    # The left forearm leans to where the knife hand turns.
    z = (lambda y: .040 * smoothstep(-.40, -.66, y)) if left else (lambda y: 0)
    rings = [(.050, .038, .040), (.028, .056, .060), (-.03, .058, .063), (-.10, .052, .056), (-.20, .045, .048), (-.29, .042, .045), (-.36, .047, .049), (-.45, .042, .044),
             (-.54, .034, .036), (-.612, .031, .033)]
    b.add(vm.loft([(y, a, c, 2.1, 0, z(y)) for y, a, c in rings], 14, cap0=.5, cap1=.5), SUIT, elbow, at=name, color=suit)
    for y in (-.262, -.290, -.318):
        b.add(vm.torus(.046, .0075, 12, 4), SUIT, elbow, at=name, local=tr(0, y, 0), color=solid("FFFFFF", .40))
    us = k.Skin([(.04, .050, .056), (0, .058, .063), (-.10, .052, .056), (-.20, .045, .048), (-.26, .043, .046)], 2.1)
    s = side
    panes(b, us, upper, name, [(-6 * s, .012), (174 * s, .012), (168 * s, -.10), (120 * s, -.150), (90 * s, -.185), (50 * s, -.140), (2 * s, -.095)],
          [(a * s, y) for a, y in ((30, -.02), (90, -.01), (145, -.03), (24, -.08), (70, -.075), (118, -.085), (90, -.145))], .010, .012, .007, 60 + s, PAINT, tilt=2)
    b.add(vm.band(-.222, -.200, .053, .056, 2.1, .014, 14), "team", upper, at=name, ao=False)
    # Bracer: cracked on the knife side, two whole plates on the other.
    fs = k.Skin([(-.33, .046, .048), (-.36, .047, .049), (-.45, .042, .044), (-.54, .034, .036), (-.60, .032, .034)], 2.1)
    lean = tr(0, 0, .014 if left else 0)
    region = [(-8 * s, -.352), (90 * s, -.332), (188 * s, -.352), (184 * s, -.46), (150 * s, -.545), (90 * s, -.570), (30 * s, -.545), (-4 * s, -.46)]
    seeds = ((40, -.38), (110, -.37), (165, -.40), (14, -.44), (76, -.43), (130, -.455), (46, -.50), (96, -.51), (150, -.51)) if left else ((36, -.40), (140, -.40), (60, -.50), (128, -.50))
    if left:
        b.add(vm.moved(fs.sheet(10 * s, 165 * s, [-.53, -.46, -.37], .005, .003, 7)[0], tr(0, 0, .010)), LIT, fore, at=name, ao=False)
    panes(b, vm_shift(fs, .014) if left else fs, fore, name, region, [(a * s, y) for a, y in seeds], .010, .012, .007, 70 + s, FLAT if left else PAINT, tilt=2)
    b.add(vm.band(-.600, -.572, .043, .045, 2.1, .016, 14, 0, z(-.585)), STEEL, fore, at=name)
    if left:
        # Crystal still creeping down the arm.
        for y, a, l, r, t, sd in ((-.115, 128, .085, .015, 52, 81), (-.335, 150, .120, .019, 38, 82), (-.385, 122, .080, .014, 46, 83), (-.44, 146, .060, .011, 44, 84)):
            sk = us if y > -.3 else fs
            p, n = sk.around(a, y, .004)
            grow(b, upper if y > -.3 else fore, name, tr(p.x, p.y, p.z + z(y)) @ rot(y=a) @ rot(x=t), l * 1.1, r * .9, sd, FLAT, cut=1)
    if not left:
        h = b.bone("hand_r")
        b.add(k.open_hand(-1, .8, .90), PAINT, h, at="hand_r", local=tr(0, .004, 0), color=solid("34313D"))
        b.add(vm.ellipsoid(.030, .030, .031, 10, 6), PAINT, fore, at=name, local=tr(0, -.612, 0), color=solid("34313D"))
        # Cut plates over the back of the hand and the knuckles.
        b.add(k.shard(k.slate([(-.026, .026), (.026, .026), (.032, -.020), (0, -.034), (-.032, -.020)], .008, -.006, None, .7), .002), PAINT, h, at="hand_r",
              local=tr(-.022, -.044, 0) @ rot(y=-90), color=sheen(TEAL, .95), flat=True)


def vm_shift(skin, dz):
    """The same body moved forward by dz."""
    class Moved(k.Skin):
        def _lift(self, *a):
            p, n = super()._lift(*a)
            return p + Vector((0, 0, dz)), n
    return Moved(skin.rings, skin.n)


def knife_hand(b):
    """The left hand and its four knives. The hand turns with the fan, so the
    fingers never leave the knives: they lie along the front of the tangs, the
    thumb presses from behind, and the knives slide between them as the fan
    opens and shuts."""
    f = b.bone("_fan")
    glove = solid("34313D")
    b.add(vm.ellipsoid(.032, .034, .032, 12, 8), PAINT, f, at="_fan", color=glove)
    b.add(vm.moved(vm.rbox(.082, .070, .030, .42, 2), tr(0, -.044, .019)), PAINT, f, at="_fan", color=glove)
    for i, (x, l) in enumerate(((-.030, .066), (-.010, .076), (.0105, .072), (.030, .056))):
        y, r = -.074, (.0112, .0116, .0112, .0100)[i]
        pts = [(x, y + .012, .020), (x * 1.10, y - l * .38, .0235), (x * 1.24, y - l * .72, .0190), (x * 1.34, y - l, .0125)]
        b.add(vm.tube(pts, r, 7, [r, r * 1.04, r * .96, r * .72]), PAINT, f, at="_fan", color=glove)
        b.add(k.shard(k.slate([(-.009, .012), (.009, .012), (.010, -.010), (0, -.017), (-.010, -.010)], .005, -.004, None, .7), .0015), FLAT, f, at="_fan",
              local=tr(x * 1.07, y - l * .24, .0335), color=solid(TEAL if i % 2 else LILAC, .95), flat=True)
    b.add(vm.tube([(-.030, -.018, .012), (-.054, -.046, -.004), (-.046, -.078, -.026), (-.018, -.096, -.0345), (.004, -.102, -.0335)], .012, 7, [.014, .0135, .012, .0112, .008]),
          PAINT, f, at="_fan", color=glove)
    b.add(k.shard(k.slate([(-.028, .024), (.028, .024), (.034, -.016), (0, -.032), (-.034, -.016)], .008, -.006, None, .7), .002), PAINT, f, at="_fan",
          local=tr(0, -.040, .036), color=sheen(TEAL, .95), flat=True)
    for i in range(4):
        name = "_blades[%d]" % i
        kb, z = b.bone(name), -.0025 - .0062 * i
        b.add(k.bar(.020, .112, .0052), FLAT, kb, at=name, local=tr(0, -.092, z), color=solid("6A6480"))
        # A slim collar where the glass starts, just past the fingertips.
        b.add(k.block(.036, .020, .0150, .003), PAINT, kb, at=name, local=tr(0, -.160, z), color=solid(INKY, 1.6), flat=True)
        add_knife(b, kb, name, tr(.004, -.166, z) @ vm.scl(-1 if i < 2 else 1, 1, 1), .300 - .018 * abs(i - 1.5), .062, .020)


def hovering(b):
    """The two free knives, whole: tip first round their orbit."""
    for i in range(2):
        name = "_hover[%d]" % i
        h = b.bone(name)
        m = tr(.55, 0, 0) @ rot(x=90) @ tr(0, .060, 0)
        add_knife(b, h, name, m, .310, .076, .024)
        b.add(k.shard([(x, y, z) for x, y in ((-.044, .004), (-.030, .020), (.030, .020), (.052, -.006), (.016, -.004), (-.016, -.004)) for z in (-.011, .011)], .003), PAINT, h, at=name, local=m,
              color=solid("4B4660"), flat=True)
        b.add(vm.lathe([(.013, .016), (.0145, .040), (.0125, .070), (.015, .096)], 8), PAINT, h, at=name, local=m, color=solid(INKY, 1.6))
        for y in (.034, .052, .070):
            b.add(vm.torus(.0145, .0035, 8, 4), FLAT, h, at=name, local=m @ tr(0, y, 0) @ rot(x=10), color=solid(LILAC, .8))
        b.add(k.shard([(.020, .100, 0), (-.020, .100, 0), (0, .100, .016), (0, .100, -.016), (0, .128, 0), (0, .088, 0)], .002), PAINT, h, at=name, local=m, color=solid(TEAL), flat=True)


# ------------------------------------------------------------------ helmet

SKULL = both((.046, .150, .050), (.042, .158, -.056), (.088, .098, .092), (.112, .090, -.016), (.090, .096, -.104), (.126, .014, -.018), (.108, .020, .066), (.106, .004, -.104),
             (.050, .066, -.152), (.058, -.030, -.146), (.056, -.108, -.100), (.104, -.078, -.008), (.080, -.104, .030), (0, .112, .116))
FACE = both((.076, .078, .100), (0, .092, .132), (.098, .020, .076), (.088, -.044, .072), (0, -.006, .153), (.046, -.100, .092), (0, -.106, .120), (.060, .060, .020), (.040, -.090, .020))


class Raised:
    """Adds pieces to a Build, all moved by one transform."""

    def __init__(self, b, m):
        self.b, self.m = b, m

    def add(self, bm, role, bone, at="", local=None, **kw):
        return self.b.add(bm, role, bone, at=at, local=self.m @ local if local else self.m, **kw)


def helmet(b):
    h = b.bone("head")
    b = Raised(b, tr(0, .044, .004))  # clear of the breastplate
    skull, face = k.shard(SKULL, .005), k.shard(FACE, .004)
    shade = k.srgb("8883A0")
    b.add(skull.copy(), PAINT, h, at="head", color=lambda co: tuple(shade * lerp(.70, 1.10, smoothstep(-.12, .15, co[1]))), flat=True)
    b.add(face.copy(), PANE, h, at="head", color=lambda co: tuple(k.srgb("221D30") * lerp(.8, 1.9, smoothstep(-.02, .10, co[1]))), flat=True)
    trees = [BVHTree.FromBMesh(m) for m in (skull, face)]

    def hit(p, d, lift=0.0):
        """Where a ray meets the outside of the helmet, and the way it faces."""
        best = None
        for t in trees:
            loc, n, _, dist = t.ray_cast(Vector(p), Vector(d).normalized())
            if loc is not None and (best is None or dist < best[2]):
                best = (loc, n, dist)
        n = best[1] if best[1].dot(Vector(d)) < 0 else -best[1]
        return best[0] + n * lift, n

    front = lambda x, y, lift=0.0: hit((x, y, .5), (0, 0, -1), lift)[0]
    # The chevron: one bright cut, widest at the nose.
    pts, secs = [], []
    for i in range(15):
        u = lerp(-1, 1, i / 14)
        x, y = .083 * u, -.022 + .068 * abs(u) ** .92
        pts.append(front(x if abs(u) > .02 else .0005, y, .0015))
        w = lerp(.0165, .0035, abs(u) ** 1.15)
        secs.append([(w, 0), (w * .5, .004), (-w * .5, .004), (-w, 0), (-w * .5, -.004), (w * .5, -.004)])
    b.add(k.sweep(pts, (0, 1, 0), secs), VISOR, h, at="head", ao=False)
    # Cracks across the pane from the left temple.
    for line in (((.078, .066), (.058, .056), (.044, .064), (.022, .052)), ((.058, .056), (.050, .034), (.056, .024)), ((.080, -.010), (.062, -.030), (.048, -.026), (.030, -.052)), ((.062, -.030), (.056, -.056))):
        b.add(vm.tube([front(x, y, .0008) for x, y in line], .0022, 4, [.0030, .0026, .0022, .0010][:len(line)]), LIT, h, at="head", ao=False)
    # Cheek guards and a two-slot breather, teal.
    for s in (-1, 1):
        g = [(.101, .034, .080), (.112, .030, .030), (.104, -.034, .078), (.112, -.040, .020), (.056, -.104, .104), (.084, -.112, .026), (.074, -.084, .098)]
        g = [(x * s, y, z) for x, y, z in g]
        b.add(k.shard(g + [(x * .88, y, z - .014) for x, y, z in g], .003), PAINT, h, at="head", color=lambda co: tuple(k.srgb(TEAL) * lerp(.70, 1.05, smoothstep(-.11, .03, co[1]))), flat=True)
        # Ear: the relay receiver, a cut disc with a lit stud.
        p, n = hit((.5 * s, .006, -.036), (-s, 0, 0), .006)
        e = k.place(p, n)
        b.add(k.shard([(.034 * math.cos(a), .034 * math.sin(a), -.012) for a in [math.pi * j / 3 for j in range(6)]] + [(.024 * math.cos(a), .024 * math.sin(a), .014) for a in [math.pi * j / 3 for j in range(6)]], .003),
              PANE, h, at="head", local=e, color=solid("5C586C"), flat=True)
        b.add(k.shard([(.012 * math.cos(a), .012 * math.sin(a), .010) for a in [math.pi * j / 2 for j in range(4)]] + [(0, 0, .024)], 0), "team", h, at="head", local=e, ao=False, flat=True)
    b.add(k.shard(both((.026, -.066, .120), (.032, -.098, .104), (0, -.060, .144), (0, -.106, .134), (.024, -.080, .080)), .003), FLAT, h, at="head", color=solid(DARK, 1.5), flat=True)
    # A pale brow blade over the pane.
    g = both((0, .096, .140), (0, .124, .124), (.086, .084, .110), (.100, .108, .074))
    b.add(k.shard(g + [(x * .96, y, z - .016) for x, y, z in g], .003), PAINT, h, at="head", color=solid(PALE, .90), flat=True)
    # The back of it: panes either side of a strip of team light.
    back = lambda x, y, lift: tuple(hit((x, y, -.5), (0, 0, 1), lift)[0])
    b.add(k.sweep([back(0, y, .006) for y in (.112, .080, .040, -.010, -.050, -.090)], (1, 0, 0), k.chamfered(.018, .014, .004)), "team", h, at="head", ao=False, flat=True)
    n = 0
    cuts = k.shard(SKULL, 0)
    for face in cuts.faces:
        c, d = face.calc_center_median(), face.normal
        if d.z < -.25 and d.y < .55 and face.calc_area() > .0012:
            # A cut of the helmet itself, laid over with a pane.
            f = k.place(c + d * .003, d)
            line = [f.inverted() @ v.co for v in face.verts]
            line = [(q.x * (1 - .012 / q.length), q.y * (1 - .012 / q.length)) for q in line]
            if sum(a[0] * e[1] - e[0] * a[1] for a, e in zip(line, line[1:] + line[:1])) < 0:
                line.reverse()
            b.add(k.plate(line, .010, .0025), FLAT, h, at="head", local=f, color=solid(TEAL if c.x * (1 if c.y > 0 else -1) > 0 else LILAC, .88), flat=True)
            n += 1
    assert n, "no panes on the helmet's back"
    # The crest: a blade of spars swept back over the crown, a few more where
    # it crept down the left side.
    for i, (x, y, z, l, r, ax, az, whole) in enumerate(((0, .140, .052, .150, .021, -50, 0, 1), (.002, .146, .004, .235, .030, -58, 0, 0), (0, .140, -.052, .275, .033, -72, 0, 0), (0, .112, -.104, .215, .027, -88, 0, 0),
                                                        (.040, .134, -.018, .170, .020, -66, -20, 1), (.066, .108, -.066, .160, .019, -82, -26, 1), (.104, .084, .012, .110, .014, -62, -40, 1))):
        grow(b, h, "head", tr(x, y, z) @ rot(x=ax) @ rot(z=az), l * 1.12, r, 100 + i, FLAT if whole else PAINT, cut=1)


# ------------------------------------------------------------------ loose parts

def drape(b, legs, hips):
    """The torn half-skirt: right side round to the back."""
    p = b.bone("_drape")
    base = Vector((-.09, .125, -.09))
    cols, rows, g, hem = 17, 8, [], []
    for i in range(cols):
        u = i / (cols - 1)
        a = lerp(-58, -196, u)
        end = lerp(.30, .50, math.sin(math.pi * min(u * 1.15, 1)) ** .8) * (1.0 if i % 2 == 0 else .76) * (1.10 if i in (6, 12) else 1.0)
        col = []
        for j in range(rows):
            t = j / (rows - 1)
            y = lerp(.120, .120 - end, t)
            q, n = HIP.around(a, max(y, -.12), .012 + .088 * t ** 1.2 + .013 * math.sin(i * 1.55) * t ** .7)
            col.append(tuple(Vector((q.x, y, q.z)) - base))
        g.append(col)
    out, lining = k.shell(g, .008)
    ash, dark = k.srgb("6E6788"), k.srgb("3A3450")

    def cloth(co):
        t = smoothstep(-.02, -.42, co[1])
        c = ash + (dark - ash) * t
        return tuple(c)

    def swing(co):
        w = .60 * smoothstep(-.06, -.40, co[1]) * smoothstep(.10, -.02, co[0])
        return {p: 1 - w, legs[1]: w}
    b.add(out, PAINT, swing, at="_drape", color=cloth)
    b.add(lining, FLAT, swing, at="_drape", color=solid("7FA9A6", .62))
    # Teal piping down to each point, and glass beads that weigh them.
    edge = [Vector(c[-1]) for c in g]
    b.add(vm.tube([q + Vector((0, 0, 0)) for q in edge], .0050, 4), FLAT, swing, at="_drape", color=solid(TEAL))
    for i in range(2, cols - 1, 2):
        q = edge[i]
        b.add(k.shard([(0, .010, 0), (.008, -.004, 0), (-.008, -.004, 0), (0, -.004, .008), (0, -.004, -.008), (0, -.034, 0)], 0), FLAT, lambda co, w=swing(q): w, at="_drape", local=tr(*q),
              color=orchid(.01, -.034), flat=True)
    top = [Vector(c[0]) + Vector((0, -.004, 0)) for c in g]
    b.add(vm.tube(top, .0105, 5), PAINT, p, at="_drape", color=solid(DARK, 1.2))


def tether(b):
    """A coil of buoy line on a clip, and the tag of Buoy Seven."""
    p = b.bone("_tether")
    n = 46
    pts = []
    for i in range(n):
        a, t = 2 * math.pi * 3 * i / (n - 1), i / (n - 1)
        pts.append((.016 + .030 * t + .004 * math.sin(a * 2), -.098 + .070 * math.cos(a), (.044 + .004 * math.sin(3 * t)) * math.sin(a)))
    b.add(vm.tube(pts, .0068, 5), PAINT, p, at="_tether", color=solid(ROPE))
    for y in (-.032,):
        b.add(k.block(.052, .030, .024, .004), PAINT, p, at="_tether", local=tr(.032, y, 0), color=solid(DARK, 1.3), flat=True)
    clipp = [(.030, .012 + .024 * math.cos(a), .015 * math.sin(a)) for a in [2 * math.pi * i / 10 for i in range(11)]]
    b.add(vm.tube(clipp, .0052, 5), STEEL, p, at="_tether")
    tag = tr(.050, -.094, .030) @ rot(y=68) @ rot(z=6)
    b.add(k.plate([(-.020, -.044), (.020, -.044), (.026, -.036), (.026, .026), (.012, .040), (-.012, .040), (-.026, .026), (-.026, -.036)], .008, .002), PAINT, p, at="_tether", local=tag, color=solid(BONE), flat=True)
    b.add(vm.merge(vm.moved(k.bar(.026, .0065, .004), tr(0, .008, .0045)), vm.moved(k.bar(.0065, .044, .004), tr(.0045, -.013, .0045) @ rot(z=-18))), FLAT, p, at="_tether", local=tag, color=solid("3E7F79"))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = (b.leg("leg_l", -.47, -.90)[0], b.leg("leg_r", -.47, -.90)[0])
    body(b, hips, torso, legs)
    shoulders(b, torso)
    for name, side in (("leg_l", 1), ("leg_r", -1)):
        leg(b, name, side)
    arm(b, "arm_l", 1, "hand_l")
    arm(b, "arm_r", -1, "hand_r")
    knife_hand(b)
    hovering(b)
    helmet(b)
    drape(b, legs, hips)
    tether(b)
