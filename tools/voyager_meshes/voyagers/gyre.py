"""Gyre, Warden (Kestrel weather flight): the eye of a gas giant's storm.

Made by Opus 5.6 (Dec 2026): a stocky weather pilot in a pale pressure suit
and survival vest, whose helmet burst when the storm took the place of her
head. A small banded world turns in the broken shell, its belts sliding past
one another, with the great red spot for an eye under a dark cloud brow. The
fleece of her jacket became a mantle of thunderheads with lightning in it;
three storm rings carry wind streaks and bits of the helmet; each open hand
holds a little funnel cloud. She still wears her instruments: a lit barometer
on the chest, a cup wind gauge on a mast, a radiosonde and a flight tag.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
SLATE = "trim+ink"
WHITE = "rgb:FFFFFF+ink"  # painted per vertex
PLAIN = "rgb:FFFFFF"  # the same without an outline: small or airy pieces
METAL = "rgb:9AA3AC+metal+ink"
BRASS = "rgb:C99A3F+metal"
RUST = "rgb:B4502B+ink"
RUBBER = "rgb:23272E"
LEATHER = "rgb:6E4030+ink"
HIDE = "rgb:6E4030"
STRAP = "rgb:B4502B"

BODY = k.Skin([(.735, .150, .120), (.69, .230, .158), (.60, .272, .184), (.48, .272, .188), (.36, .250, .176), (.24, .230, .166),
               (.12, .228, .166), (.02, .230, .168)], 2.6)
WORLD = .250  # radius of the storm


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


# ---------------------------------------------------------------- clouds

def cloud(balls, cols=16, rows=10, soft=.035, center=(0, 0, 0)):
    """A thunderhead: balls [(x, y, z, r)] melted together."""
    def field(p):
        d = None
        for x, y, z, r in balls:
            e = np.linalg.norm(p - np.array((x, y, z)), axis=1) - r
            d = e if d is None else k.su(d, e, soft)
        return d
    yaws, pitches = k.turn(cols, rows, 78)
    return k.sculpt(field, center, yaws, pitches, reach=.5)


def shade(low, high, y0, y1):
    return k.fade(low, high, y0, y1, 1)


def wisp(points, radii, thin=.6, side=(1, 0, 0), segs=8):
    """A streak of cloud along points, flattened to `thin`."""
    return k.sweep(points, side, [k.ring_pts(r, r * thin, segs) for r in radii])


def curl(cx, cy, r0, r1, a0, a1, n):
    """Points of a closing spiral (x, y), degrees."""
    out = []
    for i in range(n):
        t = i / (n - 1)
        a, r = math.radians(lerp(a0, a1, t)), lerp(r0, r1, t)
        out.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return out


def bolt(points, w):
    """A flat lightning bolt through (x, y) points, facing back and front."""
    n = len(points)
    left, right = [], []
    for i, (x, y) in enumerate(points):
        h = w * (1 - .85 * i / (n - 1))
        left.append((x - h, y))
        right.append((x + h, y))
    return vm.slab(left + right[::-1], .012, 0)


# ---------------------------------------------------------------- head

def belt(y0, y1, off, colors, seed, segs=48, rows=4):
    """One cloud belt of the world, between two heights, round its own axis."""
    lo, hi, mid = (k.srgb(c) for c in colors)
    bm = bmesh.new()
    grid = []
    for j in range(rows + 1):
        t = j / rows
        y = lerp(y0, y1, t)
        base = math.sqrt(WORLD ** 2 - y * y)
        row = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            lump = math.sin(math.pi * t) * (.009 + .003 * math.sin(5 * a + seed + 3 * t))
            r = base + lump
            row.append(bm.verts.new((r * math.sin(a), y - off, r * math.cos(a))))
        grid.append(row)
    for a, b in zip(grid, grid[1:]):
        for i in range(segs):
            m = (i + 1) % segs
            bm.faces.new((a[i], a[m], b[m], b[i]))

    def paint(co):
        a, t = math.atan2(co[0], co[2]), (co[1] + off - y0) / (y1 - y0)
        v = t * 2.2 + .30 * math.sin(3 * a + seed) + .22 * math.sin(7 * a - 2 * seed + 5 * t) + .12 * math.sin(11 * a + 9 * t)
        w = .5 + .5 * math.sin(v * 2.9 + seed)
        c = lo + (hi - lo) * smoothstep(.25, .75, w)
        return tuple(c + (mid - c) * smoothstep(.72, 1, .5 + .5 * math.sin(v * 5.3 + 2 * seed)) * .8)
    return bm, paint


def cap(sign, colors, segs=36, rows=6):
    """A pole of the world with the storm winding into it."""
    lo, hi = (k.srgb(c) for c in colors)
    p0 = math.degrees(math.asin(.166 / WORLD))
    bm = vm.sphere_patch(WORLD + .001, 0, 360, p0 * sign, 89 * sign, segs, rows)
    for v in bm.verts:
        p = math.asin(max(-1, min(1, abs(v.co.y) / (WORLD + .001))))
        v.co *= 1 + .022 * math.sin(3 * math.atan2(v.co.x, v.co.z) + p * 9) * math.cos(p)

    def paint(co):
        p = math.asin(max(-1, min(1, abs(co[1]) / co.length)))
        w = .5 + .5 * math.sin(3 * math.atan2(co[0], co[2]) + p * 9)
        return tuple(lo + (hi - lo) * smoothstep(.3, .7, w))
    return bm, paint


def shell_top(deg):
    """How high the broken helmet still stands (pitch) at a yaw, front 0."""
    a = abs((deg + 180) % 360 - 180)
    jag = (11, -5, 6, -9, 13, -4, 3, -10, 8, -3, 10, -8)[int(round(deg / 10)) % 12]
    return lerp(-33, 14, smoothstep(35, 165, a)) + jag * lerp(.55, 1, smoothstep(30, 70, a))


def shell(b, h):
    """What is left of her helmet: a cup with a torn rim, scorched inside."""
    n, rows = 36, (0, .3, .6, .85, 1)

    def wall(levels):
        bm = bmesh.new()
        loops = []
        for r, f in levels:
            loop = []
            for i in range(n):
                y, p = math.radians(i * 10), math.radians(lerp(-64, shell_top(i * 10), f))
                loop.append(bm.verts.new((r * math.sin(y) * math.cos(p), r * math.sin(p), r * math.cos(y) * math.cos(p))))
            loops.append(loop)
        for a, c in zip(loops, loops[1:]):
            for i in range(n):
                j = (i + 1) % n
                bm.faces.new((a[i], c[i], c[j], a[j]))
        bm.normal_update()
        return bm
    out = wall([(.292, f) for f in rows])
    if sum(f.normal.dot(f.calc_center_median()) for f in out.faces) < 0:
        bmesh.ops.reverse_faces(out, faces=out.faces)
    lining = wall([(.292, 1), (.270, 1), (.270, .5)])
    if sum(f.normal.dot(f.calc_center_median()) for f in lining.faces) > 0:
        bmesh.ops.reverse_faces(lining, faces=lining.faces)
    cream, soot, rust = k.srgb("EFE9DB"), k.srgb("4A4644"), k.srgb("B4502B")

    def paint(co):
        yaw = math.degrees(math.atan2(co[0], co[2]))
        pit = math.degrees(math.asin(max(-1, min(1, co[1] / co.length))))
        f = (pit + 64) / (shell_top(round(yaw / 10) * 10) + 64)
        c = rust if 95 < abs(yaw) < 135 else cream
        return tuple(c + (soot - c) * smoothstep(.84, 1.0, f) * .75)
    b.add(out, WHITE, h, at="head", color=paint, ao=False)
    b.add(lining, PLAIN, h, at="head", color=flat("4A4644"), ao=False)
    # Bits of it still hanging in the wind above the tear.
    for yaw, pit, s, turn in ((62, 2, 1.0, 20), (-70, 6, .8, -35), (104, 26, .9, 70), (-112, 24, 1.1, 10), (150, 40, .8, 40), (-158, 44, .7, 80)):
        a, p = math.radians(yaw), math.radians(pit)
        d = Vector((math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
        q = [(-.036, -.026), (.030, -.034), (.042, .012), (-.006, .040)]
        b.add(vm.slab([(x * s, y * s) for x, y in q], .016, .003, 1), PLAIN, h, at="head", local=k.place(d * .312, d) @ rot(z=turn, x=12),
              color=flat("B4502B" if s == .9 else "EFE9DB"), flat=True, ao=False)
    # Hinge pods where the visor used to swing, and the microphone.
    for s in (-1, 1):
        pod = tr(.268 * s, -.085, .010) @ rot(z=-90 * s)
        b.add(vm.cylinder(.056, .048, .040, 12, .008), SLATE, h, at="head", local=pod)
        b.add(vm.cylinder(.030, .026, .016, 10, .004), BRASS, h, at="head", local=pod @ tr(0, .038, 0))
    b.add(vm.tube([(.285, -.115, .04), (.265, -.155, .14), (.190, -.182, .235), (.125, -.178, .272)], .0095, 6), RUBBER, h, at="head")
    b.add(vm.ellipsoid(.032, .020, .020, 10, 6), RUBBER, h, at="head", local=tr(.105, -.176, .280) @ rot(y=20))
    # Team light round the cup and up its back.
    lit = [(.297 * math.sin(math.radians(a)) * math.cos(math.radians(-46)), .297 * math.sin(math.radians(-46)), .297 * math.cos(math.radians(a)) * math.cos(math.radians(-46)))
           for a in range(0, 360, 15)]
    b.add(k.sweep(lit, (0, 1, 0), k.ring_pts(.012, .009, 5), close=True), "team", h, at="head", ao=False)
    spine = [(0, .297 * math.sin(math.radians(p)), -.297 * math.cos(math.radians(p))) for p in range(-40, 6, 9)]
    b.add(k.sweep(spine, (1, 0, 0), k.chamfered(.040, .016, .004)), "team", h, at="head", ao=False)


def spot(b, h):
    """The great red spot: her eye."""
    a, p = math.radians(9), math.radians(-7)
    d = Vector((math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
    f = k.place(d * (WORLD + .004), d) @ rot(z=-6)

    def sag(x, y, z=0.0):
        return (x, y, z - (x * x + y * y) / (2 * WORLD))

    def oval(rx, ry, z, r, n=20, wave=0.0):
        pts = [sag(rx * math.cos(2 * math.pi * i / n), ry * math.sin(2 * math.pi * i / n), z) for i in range(n)]
        sec = [k.ring_pts(r * (1 + wave * math.sin(i * 1.7)), r * .8, 6) for i in range(n)]
        return k.sweep(pts, (0, 0, 1), sec, close=True)
    b.add(oval(.108, .072, .004, .017, 20, .22), PLAIN, h, at="head", local=f, color=flat("FFF1D6"), ao=False)
    b.add(oval(.087, .054, .010, .011), "rgb:7A2416", h, at="head", local=f, ao=False)
    eye = vm.deform(vm.ellipsoid(.082, .050, .022, 18, 8), lambda c: Vector(sag(c.x, c.y, c.z + .006)))
    b.add(eye, "var:_spot_mat", h, at="head", local=f, ao=False)
    wind = []
    for i in range(24):
        t = i / 23
        q, r = math.radians(200 + 560 * t), lerp(.12, .86, t)
        x, y = .080 * r * math.cos(q), .048 * r * math.sin(q)
        wind.append(sag(x, y, .008 + .022 * math.sqrt(max(0, 1 - r * r))))
    b.add(vm.tube(wind, .004, 5, [lerp(.0065, .0025, i / 23) for i in range(24)]), "rgb:4A0E0A", h, at="head", local=f, ao=False)
    # A dark cloud brow, heavy over the eye.
    brow = [sag(x, y, z) for x, y, z in ((-.150, .030, .000), (-.115, .066, .012), (-.065, .088, .018), (-.005, .092, .020), (.055, .084, .018), (.110, .060, .012), (.150, .018, .002))]
    b.add(wisp(brow, [.008, .021, .026, .024, .028, .020, .006], .75, (0, 0, 1)), PLAIN, h, at="head", local=f, color=flat("4D6073"), ao=False)


def head(b):
    h = b.bone("head")
    b.add(vm.ellipsoid(.243, .243, .243, 14, 8), "rgb:5A3324", h, at="head", ao=False)
    edges = (-.172, -.088, -.002, .083, .168)
    paints = (("7E3A24", "B4643C", "D89A62"), ("F4E3C2", "E0BC8A", "FFF6E2"), ("A44A28", "CF7C48", "E9B27A"), ("EBCF9E", "C98F55", "FBEBCB"))
    for i in range(4):
        name = "_bands[%d]" % i
        bm, paint = belt(edges[i], edges[i + 1], -.13 + i * .085, paints[i], 1.3 + i * 2.1)
        b.add(bm, WHITE, b.bone(name), at=name, color=paint, ao=False)
    bm, paint = cap(1, ("54708A", "A9C3D0"))
    b.add(bm, WHITE, h, at="head", color=paint, ao=False)
    spot(b, h)
    shell(b, h)
    # Cloud torn off the top of the world, streaming back.
    pl = b.bone("_plume")
    for x, up, long, r, c in ((.015, .050, .42, .088, "FFEBC8"), (-.120, -.055, .30, .050, "DDB37E"), (.128, -.060, .32, .052, "A9C3D0")):
        pts, rad = [], []
        for i in range(12):
            t = i / 11
            pts.append((x * (1 + .35 * t) + .020 * math.sin(t * 7 + x * 30), up + .085 * math.sin(t * 2.4) - .10 * t * t + .10 * max(0, t - .7), .085 - long * t))
            rad.append(r * (1 - t ** 1.7) * (1 + .20 * math.sin(i * 2.3 + x * 20)) + .005)
        b.add(wisp(pts, rad, .70, (1, 0, 0), 9), WHITE, pl, at="_plume", color=flat(c))


# ---------------------------------------------------------------- mantle

def mantle(b, torso):
    low, high = "46537A", "FFE4B8"
    # Over the shoulders, coming forward like a fleece collar.
    for i, s in ((7, -1), (8, 1)):
        name = "_puffs[%d]" % i
        balls = [(.015 * s, .010, .000, .098), (.055 * s, -.030, .050, .066), (.060 * s, -.020, -.055, .070), (-.085 * s, .030, .055, .066),
                 (-.105 * s, -.020, .118, .056), (-.080 * s, .045, -.070, .072), (.030 * s, .080, .010, .050),
                 (.105 * s, .030, .010, .040), (.045 * s, .045, .075, .044), (.070 * s, .045, -.060, .042), (-.030 * s, .000, .100, .044), (.085 * s, -.060, .010, .046)]
        b.add(cloud(balls, 20, 13, .016), WHITE, b.bone(name), at=name, color=shade(low, high, -.075, .075))
    # Across the back.
    for i, balls in enumerate(([(0, -.012, 0, .086), (-.050, .030, .010, .056), (.030, .050, -.020, .058), (-.010, -.045, -.040, .062), (.045, -.020, -.055, .044), (-.055, -.015, -.050, .040)],
                               [(0, .026, -.018, .100), (-.045, .050, -.030, .052), (.045, -.035, -.050, .060), (.040, .060, -.030, .042), (-.050, -.040, -.055, .044)],
                               [(0, -.004, -.005, .084), (.050, .045, -.025, .056), (-.035, -.045, -.050, .058), (-.040, .050, -.040, .044), (.050, -.030, -.055, .044)],
                               [(0, 0, 0, .092), (.050, .035, .010, .058), (-.030, .045, -.030, .056), (.010, -.050, -.035, .060), (-.045, -.020, -.055, .042), (.055, -.010, -.050, .040)])):
        name = "_puffs[%d]" % i
        b.add(cloud(balls, 14, 10, .016), WHITE, b.bone(name), at=name, color=shade(low, high, -.062, .072))
    # It piles down the back in uneven heaps, darker toward the hem.
    heaps = {4: ((.028, .030, .090), (.052, -.100, .096), (.026, -.225, .070)),
             5: ((.080, .035, .082), (.066, -.095, .072), (.090, -.215, .092), (.070, -.345, .060)),
             6: ((.116, .020, .094), (.090, -.110, .078), (.126, -.215, .078))}
    for i, heap in heaps.items():
        name = "_puffs[%d]" % i
        for j, (x, y, r) in enumerate(heap):
            a = i * 2.1 + j * 1.7
            balls = [(0, 0, 0, r)] + [(r * .66 * math.cos(a + n * 1.35), r * .60 * math.sin(a + n * 1.35), -r * (.28 + .12 * (n % 2)), r * (.60, .42, .54, .36, .48)[n]) for n in range(5)]
            b.add(cloud(balls, 11, 8, .012), PLAIN, b.bone(name), at=name, local=tr(x, y, -.030 - .010 * j),
                  color=shade(("46537A", "3F4A6C", "384262", "333C58")[j], ("FFE4B8", "F1D6B4", "D3BFB6", "A79FAE")[j], -r * .55, r * .85))
    # Lightning caught between them.
    for pts, z in (([(-.095, .56), (-.075, .47), (-.108, .455), (-.082, .345), (-.112, .325), (-.085, .20)], -.312),
                   ([(.100, .53), (.082, .45), (.116, .43), (.088, .34), (.114, .32), (.098, .23)], -.318)):
        b.add(bolt(pts, .017), "tint", torso, at="torso", local=tr(0, 0, z), ao=False)


# ---------------------------------------------------------------- body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .12, .18)
    b.add(vm.loft([(-.135, .165, .115, 2.6, 0, .004), (-.06, .220, .152, 2.7), (.05, .228, .164, 2.7), (.11, .224, .163, 2.7)], 20, cap0=.3, cap1=None), SUIT, hips, at="hips")
    b.add(BODY.mesh(22, cap0=.3), SUIT, waist, at="torso")
    # Survival vest: two fronts and a quilted back, with a rolled edge.
    ys = [.665, .60, .52, .43, .34, .25, .18]
    for s in (-1, 1):
        inner = [33, 30, 28, 26, 25, 26, 29]
        out, lining = BODY.sheet([a * s for a in inner], [97 * s] * 7, ys, .016, .018, 7)
        b.add(out, SLATE, waist, at="torso")
        b.add(vm.tube([BODY.around(a * s, y, .018)[0] for a, y in zip(inner, ys)], .0085, 5), HIDE, waist, at="torso")
        # Pouches with flaps.
        for y, w, hh in ((.255, .105, .092),):
            p, n = BODY.around(62 * s, y, .034)
            f = k.place(p, n)
            b.add(k.block(w, hh, .046, .010), LEATHER, waist, at="torso", local=f, flat=True)
            b.add(k.block(w + .008, .034, .054, .008), RUST, waist, at="torso", local=f @ tr(0, hh * .36, 0), flat=True)
            b.add(k.block(.018, .018, .010, .003), BRASS, waist, at="torso", local=f @ tr(0, hh * .20, .030), flat=True)
        # Harness strap from shoulder to belt.
        pts, nrm = [], []
        for i in range(8):
            t = i / 7
            q, n = BODY.around(lerp(52, 44, t) * s, lerp(.665, .13, t), .026)
            pts.append(q)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, .044, .012), STRAP, waist, at="torso")
        q, n = BODY.around(50 * s, .560, .032)
        b.add(k.block(.056, .034, .012, .004), BRASS, torso, at="torso", local=k.place(q, n) @ rot(z=8 * s), flat=True)
    back, _ = BODY.sheet(98, 262, ys, .016, .018, 11)
    b.add(back, SLATE, waist, at="torso")
    # Belt: the team light over a leather strap, parachute buckle in front.
    b.add(vm.band(.048, .118, .246, .184, 2.7, .020, 22), LEATHER, hips, at="torso")
    b.add(vm.band(.070, .096, .253, .191, 2.7, .014, 22), "team", hips, at="torso", ao=False)
    b.add(vm.cylinder(.050, .046, .026, 8, .005), METAL, hips, at="torso", local=tr(0, .083, .182) @ rot(x=90))
    b.add(vm.cylinder(.026, .024, .014, 10, .003), RUST, hips, at="torso", local=tr(0, .083, .206) @ rot(x=90))
    # Skirt of the vest, open at front, over the hips.
    hem = k.Skin([(.06, .244, .182), (-.02, .258, .194), (-.09, .272, .206)], 2.6)
    for d0, d1, c in ((34, 146, 9), (214, 326, 9)):
        out, _ = hem.sheet(d0, d1, [.055, -.01, -.06, -.095], .004, .014, c)
        b.add(out, SLATE, hips, at="torso")
        b.add(vm.tube([hem.around(lerp(d0, d1, i / 8), -.093, .000)[0] for i in range(9)], .009, 5), HIDE, hips, at="torso")

    # The barometer: a lit dial in a brass bezel.
    m = tr(0, .455, .200) @ rot(x=-3)
    b.add(k.block(.236, .196, .036, .014), METAL, torso, at="torso", local=m @ tr(0, 0, -.006), flat=True)
    f = m @ rot(x=90)
    b.add(vm.cylinder(.094, .090, .030, 18, .006), SLATE, torso, at="torso", local=f)
    b.add(vm.cylinder(.078, .078, .006, 24), "tint", torso, at="torso", local=f @ tr(0, .029, 0), ao=False)
    b.add(vm.torus(.083, .0095, 22, 5), BRASS, torso, at="torso", local=f @ tr(0, .032, 0))
    for i in range(9):
        a = -130 + 32.5 * i
        b.add(k.bar(.007, .020 if i % 2 == 0 else .012, .004), RUBBER, torso, at="torso", local=m @ rot(z=a) @ tr(0, .062, .036))
    b.add(vm.slab([(-.006, -.022), (.006, -.022), (.0035, .050), (-.0035, .050)], .006, 0), "rgb:8E2B17", torso, at="torso", local=m @ tr(0, 0, .040) @ rot(z=52))
    b.add(vm.cylinder(.012, .010, .010, 8), RUBBER, torso, at="torso", local=f @ tr(0, .034, 0))
    for s in (-1, 1):
        for y in (-.074, .074):
            b.add(vm.cylinder(.010, .009, .008, 6), BRASS, torso, at="torso", local=m @ tr(.098 * s, y, .010) @ rot(x=90))
    # Pressure hose from the dial round to the back.
    b.add(vm.tube([(-.105, .400, .200), (-.170, .370, .205), (-.245, .385, .130), (-.285, .42, .02), (-.250, .45, -.12)], .014, 6), RUBBER, torso, at="torso")

    # Neck: bellows and the locking ring under the broken helmet.
    b.add(vm.loft([(.69, .150, .130, 2), (.715, .164, .150, 2), (.735, .150, .140, 2), (.755, .160, .150, 2), (.775, .146, .140, 2)], 16, cap0=None, cap1=None),
          RUBBER, torso, at="torso")
    b.add(vm.band(.700, .735, .200, .180, 2, .026, 20), METAL, torso, at="torso")

    # Mast for the wind gauge, off the back of the harness.
    b.add(vm.tube([(-.150, .300, -.185), (-.225, .480, -.235), (-.262, .720, -.265), (-.27, 1.150, -.27)], .012, 6), METAL, torso, at="torso")
    b.add(k.block(.070, .110, .050, .010), SLATE, torso, at="torso", local=tr(-.150, .300, -.188), flat=True)
    g = b.bone("_gauge")
    b.add(vm.cylinder(.019, .015, .050, 10, .004), BRASS, g, at="_gauge", local=tr(0, -.025, 0))
    for i in range(3):
        a = rot(y=120 * i)
        b.add(vm.tube([(0, 0, 0), (0, 0, .088)], .006, 5), METAL, g, at="_gauge", local=a)
        cup = vm.loft([(-.030, .010, .010, 2), (-.024, .024, .024, 2), (0, .036, .036, 2), (.004, .034, .034, 2), (-.014, .018, .018, 2)], 10, cap0=0, cap1=0)
        b.add(cup, PLAIN, g, at="_gauge", local=a @ tr(0, 0, .108) @ rot(z=90), color=flat("D8693A" if i == 0 else "F1EBDD"), ao=False)

    # Radiosonde on the right hip.
    p, n = BODY.around(-82, .010, .050)
    f = k.place(p, n)
    b.add(k.block(.090, .115, .062, .010), WHITE, hips, at="torso", local=f, color=flat("EFE9DB"), flat=True)
    b.add(k.block(.094, .026, .066, .006), RUST, hips, at="torso", local=f @ tr(0, .022, 0), flat=True)
    b.add(k.block(.036, .022, .012, .003), "tint", hips, at="torso", local=f @ tr(0, -.028, .030), ao=False, flat=True)

    # Flight tag, loose at the left hip.
    t = b.bone("_tags")
    b.add(vm.torus(.017, .0045, 12, 5), BRASS, t, at="_tags", local=tr(.030, -.018, .050) @ rot(x=90))
    g2 = [[(.030 + (u - .5) * .062 + .010 * math.sin(v * 3), -.034 - .235 * v, .054 + .014 * math.sin(v * 5.5 + u)) for v in [j / 7 for j in range(8)]] for u in (0, .5, 1)]
    out, lin = k.shell(g2, .008)
    b.add(vm.merge(out, lin), "rgb:C23A22", t, at="_tags")
    for v in (.24, .50, .76):
        b.add(k.bar(.038, .013, .004), "rgb:F1EBDD", t, at="_tags", local=tr(.030 + .010 * math.sin(v * 3), -.034 - .235 * v, .056 + .014 * math.sin(v * 5.5 + .5)))


# ---------------------------------------------------------------- limbs

def leg(b, name, s):
    thigh, shin = b.leg(name, -.44, -.805)
    knee = vm.split(thigh, shin, -.44, .15)
    b.add(vm.loft([(.06, .100, .112, 2.3), (-.05, .124, .130, 2.3), (-.15, .122, .128, 2.3), (-.27, .110, .116, 2.3), (-.36, .098, .104, 2.3), (-.44, .094, .100, 2.3),
                   (-.52, .096, .102, 2.3), (-.60, .092, .098, 2.3), (-.66, .084, .090, 2.3)], 14, cap0=.5, cap1=None), SUIT, knee, at=name)
    sk = k.Skin([(-.05, .124, .130), (-.15, .122, .128), (-.27, .110, .116), (-.36, .098, .104)], 2.3)
    # Pressure panels on the thigh, laced down the outside.
    out, _ = sk.sheet(-46 * s, 48 * s, [-.075, -.13, -.20, -.27, -.325], .010, .014, 7)
    b.add(out, SLATE, thigh, at=name)
    lace = []
    for i in range(8):
        lace.append(sk.around((66 if i % 2 else 98) * s, -.085 - i * .032, .006)[0])
    b.add(vm.tube(lace, .0065, 4), STRAP, thigh, at=name)
    for a in (60, 104):
        b.add(vm.tube([sk.around(a * s, y, .003)[0] for y in (-.07, -.15, -.23, -.32)], .008, 4), HIDE, thigh, at=name)
    # Kneepad: a cupped plate on straps.
    kp = vm.split(thigh, shin, -.44, .05)
    b.add(vm.ellipsoid(.074, .086, .040, 10, 6), SLATE, kp, at=name, local=tr(0, -.445, .088))
    b.add(k.plate(k.chamfered(.078, .100, .022), .016, .005), METAL, kp, at=name, local=tr(0, -.445, .124), flat=True)
    b.add(k.plate(k.chamfered(.050, .016, .004), .012, .003), RUST, kp, at=name, local=tr(0, -.445, .131), flat=True)
    for y, bone in ((-.385, thigh), (-.500, shin)):
        b.add(vm.band(y - .012, y + .012, .104, .110, 2.3, .012, 14), HIDE, bone, at=name)
    # Heavy flight boots with a rolled cuff and two buckles.
    k.boot(b, name, shin, -.88, SLATE, sole="rgb:23272E+ink", toe="rgb:9AA3AC+metal+ink", w=1.42, length=1.16, top=.27, shaft=1.05, segs=14)
    b.add(vm.loft([(-.640, .118, .122, 2.2), (-.625, .130, .134, 2.2), (-.595, .130, .134, 2.2), (-.580, .112, .116, 2.2)], 14, cap0=None, cap1=None),
          WHITE, shin, at=name, color=flat("E9D9BC"))
    for y, r, cz in ((-.690, .103, -.003), (-.752, .102, .008)):
        b.add(vm.band(y - .013, y + .013, r, r * 1.10, 2.3, .014, 14, 0, cz), STRAP, shin, at=name)
        b.add(k.block(.022, .036, .034, .004), BRASS, shin, at=name, local=tr((r + .002) * s, y, .030 + cz), flat=True)


def arm(b, name, s):
    upper, fore = b.arm(name, -.28)
    elbow = vm.split(upper, fore, -.28, .12)
    b.add(vm.loft([(.070, .055, .058, 2.1), (.040, .088, .092, 2.1), (-.02, .098, .104, 2.1), (-.09, .092, .098, 2.1), (-.13, .082, .088, 2.1), (-.155, .087, .093, 2.1),
                   (-.20, .078, .084, 2.1), (-.225, .083, .088, 2.1), (-.28, .072, .078, 2.1), (-.31, .076, .082, 2.1), (-.37, .068, .072, 2.1)], 14, cap0=.5, cap1=None),
          SLATE, elbow, at=name)
    # Elbow patch and the wing's band on the upper arm.
    b.add(vm.ellipsoid(.050, .068, .030, 10, 6), LEATHER, vm.split(upper, fore, -.28, .05), at=name, local=tr(0, -.28, -.064))
    b.add(vm.band(-.168, -.140, .092, .098, 2.1, .012, 14), STRAP, upper, at=name)
    # Gauntlet: flared cuff, plate, team light.
    b.add(vm.loft([(-.345, .062, .066, 2.2), (-.335, .092, .096, 2.2), (-.355, .094, .098, 2.2), (-.42, .076, .080, 2.2), (-.49, .064, .068, 2.2), (-.515, .062, .066, 2.2)],
                  14, cap0=None, cap1=None), SUIT, fore, at=name)
    b.add(vm.band(-.352, -.334, .0985, .1025, 2.2, .012, 14), HIDE, fore, at=name)
    b.add(vm.band(-.452, -.428, .0775, .0815, 2.2, .010, 16), "team", fore, at=name, ao=False)
    b.add(vm.band(-.522, -.496, .069, .073, 2.2, .014, 14), METAL, fore, at=name)
    b.add(k.block(.022, .070, .070, .007), METAL, fore, at=name, local=tr(.086 * s, -.392, 0) @ rot(z=-14 * s), flat=True)
    b.add(k.open_hand(s, 1.35, 1.22), SLATE, fore, at=name, local=tr(0, -.520, .004))


def funnel(b, i):
    """The little twister under one hand, spinning on its own axis."""
    name = "_vortex[%d]" % i
    v = b.bone(name)
    b.add(vm.loft([(-.165, .006, .006, 2), (-.110, .015, .015, 2), (-.050, .026, .026, 2), (0, .040, .040, 2)], 10, cap0=0, cap1=0), "tint", v, at=name, ao=False)
    for j, (c, w) in enumerate((("FFF4DF", .020), ("D8693A", .015), ("A9C3D0", .015))):
        pts, sec = [], []
        for n in range(14):
            t = n / 13
            a = math.radians(120 * j + 500 * t)
            r = lerp(.092, .016, t ** .75)
            pts.append((r * math.cos(a), .012 - .195 * t, r * math.sin(a)))
            q = w * (min(1, t * 5 + .15)) * lerp(1, .35, t)
            sec.append(k.ring_pts(q, q * .5, 4))
        b.add(k.sweep(pts, (0, 1, 0), sec), PLAIN, v, at=name, color=flat(c), ao=False)


def rings(b):
    """Three storm rings: a lit thread carrying wind streaks and debris."""
    for i in range(3):
        name = "_ring_parts[%d]" % i
        v = b.bone(name)
        r = .444 + .08 * i
        f = rot(x=8 * i, z=6 * (i - 1))
        role, thick = (("tint", .0075), ("team", .0115), ("tint", .0075))[i]
        b.add(vm.torus(r, thick, 40, 4), role, v, at=name, local=f, ao=False)
        turn = 1 if i % 2 == 0 else -1
        for j in range(3):
            a0 = 120 * j + 40 * i
            span = (78, 58, 66)[j]
            pts, rad = [], []
            for n in range(12):
                t = n / 11
                a = math.radians(a0 + turn * span * t)
                q = r + .012 * math.sin(t * 6 + j)
                pts.append((q * math.sin(a), .010 * math.sin(t * 5 + i), q * math.cos(a)))
                rad.append(.004 + (.030 - .004 * j) * math.sin(math.pi * (1 - t) ** 1.8) ** .8 * (1 + .14 * math.sin(n * 2.3)))
            b.add(wisp(pts, rad, .55, (0, 1, 0), 6), PLAIN, v, at=name, local=f, color=flat(("FFF4DF", "E3C091", "C5D6DF")[(i + j) % 3]), ao=False)
            # A flake of helmet or ice riding between the streaks.
            a = math.radians(a0 - turn * 22)
            q = [(-.026, -.016), (.018, -.024), (.030, .010), (-.004, .026)]
            b.add(vm.slab(q, .016, .003, 1), PLAIN, v, at=name, local=f @ tr(r * math.sin(a), .012, r * math.cos(a)) @ rot(x=30 * j, y=40 * i + 70 * j, z=25),
                  color=flat(("EFE9DB", "B4502B", "9AA3AC")[(i + 2 * j) % 3]), flat=True, ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    mantle(b, torso)
    head(b)
    rings(b)
    funnel(b, 0)
    funnel(b, 1)
