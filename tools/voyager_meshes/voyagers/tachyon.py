"""Tachyon, Marksman (Kestrel celestial): a slim gunner a beat ahead.

Made by Opus 5.6 (Dec 2026): a sealed time-trial helmet, drawn out to a tail
that the halo of twelve clock ticks turns on, with a dark visor and two round
gunsight lenses, one run out a long step ahead of the other. A short white
flight coat with violet lapels, gold-inlaid shoulder plates and two tails
barred like a kestrel's; the chest chronometer on its harness, with the round
that hit before she fired hanging from it; and, pinned to her back, the paper
target from her first day on Kestrel's range, its middle already shot out.
Twin long pistols: a pale slide over a dark barrel and a lit accelerator tube.
The afterimage is a glass copy of the whole figure, pistols still low.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

COAT = "hull+ink"
VIOLET = "paint2+ink"
DARK = "trim+ink"
PAINT = "rgb:FFFFFF+ink"  # colored per vertex
MARK = "rgb:FFFFFF"  # the same without an outline, for small marks
GOLD = "rgb:D9A93C+metal"
STEEL = "rgb:9C9AA6+metal"
# Thin and small pieces take no outline: it would swallow them.
COAT_S, VIOLET_S, DARK_S = "hull", "paint2", "trim"
SCOPE = "rgb:3B3066"  # gun-blue violet: lens barrels
GLOVE = "rgb:4A3E78+ink"  # lighter than the grips they hold
WHITE_HEX, VIOLET_HEX, GOLD_HEX, INK_HEX = "E2E4E8", "6D4BC8", "E2B13C", "1E1A28"

BODY = k.Skin([(.700, .075, .070), (.675, .112, .086), (.645, .154, .102), (.600, .180, .116), (.520, .183, .126), (.440, .172, .126), (.360, .153, .114),
               (.270, .138, .104), (.180, .147, .112), (.080, .168, .128), (-.030, .170, .134)], 2.4)
LEG = k.Skin([(.060, .086, .104), (-.070, .092, .108), (-.180, .085, .099), (-.280, .076, .086), (-.370, .068, .077), (-.440, .064, .073), (-.500, .063, .072),
              (-.560, .067, .076), (-.620, .072, .080), (-.700, .066, .072), (-.800, .056, .060), (-.900, .056, .060)], 2.3)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


# ------------------------------------------------------------------ head

def _helm(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .032, -.016), (.119, .127, .146))
    d = k.su(d, k.ell(q, (0, -.048, .024), (.088, .078, .100)), .05)
    d = k.su(d, k.cap(q, (0, -.072, .078), (0, -.098, .092), .030, .022), .04)
    d = k.su(d, k.ell(q, (.070, -.046, .044), (.034, .046, .054)), .03)
    return k.su(d, k.cap(q, (0, .088, .108), (.090, .070, .066), .015, .012), .025)


def _ray(starts, dirs):
    """Where rays from inside the helmet leave it."""
    c, d = np.array(starts, float), np.array(dirs, float)
    d /= np.linalg.norm(d, axis=1)[:, None]
    t = np.full(len(d), .34)
    for _ in range(90):
        t -= np.clip(_helm(c + d * t[:, None]), -.01, .03) * .7
    return c + d * t[:, None], d


def on_helm(yaw, pitch, lift=0.0):
    a, b = math.radians(yaw), math.radians(pitch)
    p, d = _ray([(0, 0, 0)], [(math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b))])
    return Vector(p[0] + d[0] * lift), Vector(d[0])


def patch(yaws, low, high, rows, lift):
    """A grid of points on the helmet between two edges, each fn(yaw) -> pitch."""
    return [[on_helm(y, lerp(low(y), high(y), j / (rows - 1)), lift)[0] for j in range(rows)] for y in yaws]


def streak(x, a0, a1, n, lift):
    """A line over the crown at `x` from the brow (a0) back to the nape (a1)."""
    ang = [math.radians(lerp(a0, a1, i / (n - 1))) for i in range(n)]
    p, d = _ray([(x, .01, -.015)] * n, [(0, math.sin(a), math.cos(a)) for a in ang])
    return [Vector(q + e * lift) for q, e in zip(p, d)], [Vector(e) for e in d]


def lens(add, x, stages, z_glass, r_glass):
    """One gunsight lens: (radius, z) stages of a barrel, then the glass."""
    at = tr(x, .034, 0) @ rot(x=90)
    add(vm.lathe(stages, 14), SCOPE, at, flat=True)
    r, z = stages[-1]
    add(vm.torus(r - .003, .0062, 16, 5), GOLD, tr(x, .034, z) @ rot(x=90))
    add(vm.ellipsoid(r_glass, .010, r_glass, 18, 5), "core", tr(x, .034, z_glass) @ rot(x=90), ao=False)


def head(b):
    h = b.bone("head")
    add = lambda bm, role, local=None, bone=h, **kw: b.add(bm, role, bone, at="head", local=local, **kw)
    add(vm.loft([(-.200, .074, .070, 2), (-.120, .062, .060, 2), (-.030, .058, .058, 2)], 12, cap0=None, cap1=None), DARK_S)
    for y in (-.142, -.116):
        add(vm.torus(.066, .0095, 12, 3), DARK_S, tr(0, y, 0))
    # Shell: the dome and jaw, drawn out to a tail behind.
    add(k.sculpt(_helm, (0, 0, 0), k.dense_front(18, 12), [-70, -56, -46, -38, -30, -21, -11, 0, 11, 22, 33, 45, 58, 72]), COAT)
    tail = tr(0, .040, -.080) @ rot(x=-90)
    add(vm.loft([(-.010, .104, .108, 2.1, 0, 0), (.040, .092, .096, 2.1, 0, .008), (.095, .070, .076, 2.1, 0, .018), (.140, .048, .056, 2.1, 0, .028),
                 (.172, .034, .042, 2.1, 0, .034)], 18, cap0=None, cap1=0), COAT, tail)
    # The tail's bearing for the halo, and a team lamp at its tip.
    add(vm.lathe([(.092, .062), (.097, .070), (.093, .082), (.080, .086)], 18, False, False), GOLD, tr(0, .057, -.080) @ rot(x=-90))
    add(vm.loft([(.166, .040, .048, 2.1, 0, .034), (.184, .038, .046, 2.1, 0, .035)], 14, cap0=0, cap1=0), DARK, tail)
    add(vm.ellipsoid(.031, .038, .022, 12, 8), "team", tr(0, .075, -.264), ao=False)

    # Visor: dark violet glass, a peak over it, a frame round it.
    low = lambda y: -7 - 9 * math.cos(math.radians(y * 1.35)) ** 2
    high = lambda y: 29 - 7 * (abs(y) / 66) ** 2
    yaws = [lerp(-66, 66, i / 14) for i in range(15)]
    g = patch(yaws, low, high, 5, .006)
    add(k.shell(g, .008)[0], MARK, color=k.fade("2A2147", "8570DC", -.010, .080, 1), ao=False)
    rim = [c[0] for c in g] + g[-1][1:-1] + [c[-1] for c in reversed(g)] + list(reversed(g[0][1:-1]))
    add(k.sweep(rim, (0, 1, 0), k.ring_pts(.0070, .0070, 5), close=True), DARK_S)
    for y0, w in ((44, 7), (55, 3)):
        s = [[on_helm(y0 + w * i - 8 * j / 2, lerp(-6, 20, j / 2), .0085)[0] for j in range(3)] for i in range(2)]
        add(k.shell(s, .002)[0], MARK, color=flat("CFC4F6"), ao=False)
    # Two round lenses: her left eye's sits flush, the right eye's is a beat ahead.
    lens(add, .057, [(.044, .100), (.044, .142), (.041, .150)], .143, .037)
    lens(add, -.057, [(.045, .100), (.045, .160), (.036, .164), (.036, .196), (.042, .201), (.042, .236), (.039, .242)], .235, .035)
    add(vm.torus(.038, .0045, 14, 4), GOLD, tr(-.057, .034, .180) @ rot(x=90))
    add(k.block(.024, .016, .070, .004), COAT_S, tr(-.057, .080, .196), flat=True)
    add(k.block(.030, .020, .022, .004), DARK_S, tr(0, .034, .140), flat=True)

    # Jaw guard: violet, with breather slots.
    yaws = [lerp(-58, 58, i / 10) for i in range(11)]
    add(k.shell(patch(yaws, lambda y: -58 + 8 * (abs(y) / 58) ** 2, lambda y: -25 + 9 * (abs(y) / 58) ** 1.5, 5, .009), .010)[0], VIOLET)
    for s in (-1, 1):
        for i in range(3):
            p, n = on_helm(s * (15 + 11 * i), -36 + 3 * i, .010)
            add(k.block(.0085, .034 - .004 * i, .010, .002), DARK_S, k.place(p, n) @ rot(z=-14 * s), flat=True)
    p, n = on_helm(0, -39, .010)
    add(k.plate([(-.012, -.020), (.012, -.020), (.017, .016), (-.017, .016)], .012, .003), GOLD, k.place(p, n), flat=True)
    # Speed streaks over the crown: one broad, one thin, run back on to the tail.
    pts, nrm = streak(.0, 44, 132, 9, .005)
    add(vm.ribbon(pts, nrm, .05, .009, [lerp(.070, .038, i / 8) for i in range(9)]), VIOLET_S)
    pts, nrm = streak(.054, 42, 122, 8, .004)
    add(vm.ribbon(pts, nrm, .012, .008, [lerp(.015, .007, i / 7) for i in range(8)]), GOLD)
    # Ear cups.
    for s in (-1, 1):
        cup = tr(.112 * s, .004, -.014) @ rot(z=-90 * s)
        add(vm.cylinder(.046, .040, .026, 14, .006), DARK, cup)
        add(vm.torus(.032, .0055, 14, 4), GOLD, cup @ tr(0, .026, 0))
        add(vm.cylinder(.020, .017, .010, 10, .003), VIOLET_S, cup @ tr(0, .022, 0))


def halo(b):
    t = b.bone("_ticks")
    add = lambda bm, local: b.add(bm, "var:_tick_mat", t, at="_ticks", local=local, ao=False)
    for i in range(12):
        a = 30 * i
        if i % 3 == 0:
            o = [(-.010, .212), (.010, .212), (.019, .285), (0, .322), (-.019, .285)]
        else:
            o = [(-.0085, .240), (.0085, .240), (.0115, .292), (-.0115, .292)]
        add(vm.slab(o, .020, .004, 1), rot(z=-a))
        # The thin dial line between ticks.
        arc = [(.262 * math.sin(math.radians(a + d)), .262 * math.cos(math.radians(a + d)), 0) for d in (7.5, 12.5, 17.5, 22.5)]
        add(vm.tube(arc, .0036, 4), None)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .12, .16)
    add = lambda bm, role, w=torso, local=None, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    # Undersuit, breeches.
    add(vm.loft([(y, *BODY.section(y), 2.4) for y in (.690, .645, .600, .520, .440, .360, .270, .180, .060)], 22, cap0=.3, cap1=None), DARK, waist)
    add(vm.loft([(.075, .170, .130, 2.4), (-.035, .172, .136, 2.4), (-.092, .135, .110, 2.4)], 22, cap0=None, cap1=.5), VIOLET, hips)

    # Flight coat, open over the chest, cut away at the hem.
    ys = [.668, .640, .600, .540, .460, .380, .300, .235, .188]
    gap = [48, 46, 43, 39, 33, 27, 25, 29, 37]
    lift = [.014, .016, .017, .016, .017, .018, .019, .020, .026]
    n = 23
    g = [[BODY.around(lerp(a, 360 - a, i / (n - 1)), y, d + .0045 * math.cos(i * 1.9) * smoothstep(.46, .2, y))[0] for y, a, d in zip(ys, gap, lift)] for i in range(n)]
    out, lining = k.shell(g, .012)
    add(out, COAT, waist)
    add(lining, VIOLET_S, waist)
    hem = [c[-1] for c in g]
    add(k.sweep(hem, (0, 1, 0), k.ring_pts(.0075, .0075, 5)), GOLD, waist)
    # Lapels: folded back, widest at the chest, notched at the collar.
    for s in (-1, 1):
        ly = [.655, .615, .612, .560, .480, .400, .330]
        wide = [15, 26, 19, 29, 22, 13, 3]
        rows = [[BODY.around(s * (float(np.interp(-y, [-v for v in ys], gap)) - 2 + w * u), y, .031 - .006 * u)[0] for y, w in zip(ly, wide)] for u in (0, .33, .66, 1)]
        add(k.shell(rows, .011)[0], VIOLET, waist)
        add(k.sweep([c for c in rows[-1]], (0, 0, 1), k.ring_pts(.0052, .0052, 4)), GOLD, waist)
        # Seam and a slanted pocket on each front.
        p, m = BODY.around(s * 58, .325, .024)
        f = k.place(p, m) @ rot(z=16 * s)
        add(k.block(.074, .024, .012, .004), COAT_S, waist, f, flat=True)
        add(k.bar(.060, .005, .010), VIOLET_S, waist, f @ tr(0, -.014, .001))

    # A violet flank under each arm, edged in gold.
    for s in (-1, 1):
        fy = [.560, .480, .400, .320, .250, .205]
        a0, a1 = [92, 86, 84, 86, 90, 94], [104, 112, 118, 122, 124, 125]
        add(k.shell([[BODY.around(s * lerp(p, q, u), y, .0245)[0] for y, p, q in zip(fy, a0, a1)] for u in (0, .33, .67, 1)], .008)[0], VIOLET_S, waist)
        pn = [BODY.around(s * (p - 1), y, .027) for y, p in zip(fy, a0)]
        add(vm.ribbon([p for p, _ in pn], [m for _, m in pn], .009, .008), GOLD, waist)

    # High collar, standing clear of the helmet, violet inside.
    def col(u, t):
        a = math.radians(lerp(52, 308, u))
        back = .5 - .5 * math.cos(a)
        r = lerp(.128, .176, t)
        return (r * math.sin(a) * 1.02, lerp(.640, lerp(.712, .770, back), t), -.004 + math.cos(a) * lerp(.112, .152, t))
    g = [[col(i / 16, j / 3) for j in range(4)] for i in range(17)]
    out, lining = k.shell(g, .011)
    add(out, COAT)
    add(lining, VIOLET_S)
    add(k.sweep([c[-1] for c in g], (0, 1, 0), k.ring_pts(.0075, .0075, 5)), GOLD)

    # Shoulder plates: a curved white plate, a gold inlay, a lit edge.
    for s in (-1, 1):
        def plate(u, v, up=0.0):
            x = lerp(.122, .322, u)
            return (s * x, .714 + up - .012 * u - .088 * u ** 2.6 - .020 * abs(v) ** 2.5, v * lerp(.110, .128, math.sin(u * math.pi * .8)))
        add(k.shell([[plate(i / 6, lerp(-1, 1, j / 8)) for j in range(9)] for i in range(7)], .016)[0], COAT)
        add(k.shell([[plate(lerp(.20, .80, i / 4), lerp(-.74, .74, j / 6), .0055) for j in range(7)] for i in range(5)], .006)[0], MARK, color=flat(GOLD_HEX))
        # A rewind mark cut into the gold: two arrowheads pointing back.
        for z in (.030, -.034):
            rows = []
            for i in range(4):  # from the point to the wide end
                w = .19 * i / 3 + .004
                rows.append([plate(.50 + w * d, (z - .040 + .062 * i / 3) / .12, .0095) for d in (-1, 0, 1)])
            add(k.shell(rows, .003)[0], VIOLET_S, ao=False)
        add(vm.tube([plate(1.0, lerp(-.80, .80, j / 6), .002) for j in range(7)], .0095, 5), "tint", ao=False)

    # Belt: dark webbing over the team light, a gold buckle, rounds in loops.
    add(vm.band(.140, .190, .166, .131, 2.5, .020, 22), DARK, waist)
    add(vm.band(.100, .139, .181, .143, 2.5, .024, 22), "team", waist, ao=False)
    add(k.block(.078, .060, .022, .007), GOLD, waist, tr(0, .156, .134), flat=True)
    add(k.block(.040, .028, .010, .003), DARK_S, waist, tr(0, .156, .146), flat=True)
    for s in (-1, 1):
        for i in range(4):
            p, m = BODY.around(s * (28 + 9 * i), .166, .030)
            add(vm.lathe([(.0085, -.030), (.0050, .030)], 6), GOLD, waist, k.place(p, m))
        p, m = BODY.around(s * 82, .100, .040)
        f = k.place(p, m)
        add(k.block(.086, .088, .044, .009), DARK, vm.pinned(waist, .145), f, flat=True)
        add(k.block(.092, .036, .050, .007), VIOLET_S, vm.pinned(waist, .145), f @ tr(0, .030, 0), flat=True)
        add(vm.cylinder(.008, .007, .008, 8, .002), GOLD, vm.pinned(waist, .145), f @ tr(0, .018, .024) @ rot(x=90))


def chronometer(b, torso):
    add = lambda bm, role, local=None, bone=torso, **kw: b.add(bm, role, bone, at="torso", local=local, **kw)
    # Harness: four straps that run under the lapels.
    for s in (-1, 1):
        for way in (((.060, .540), (.090, .590), (.108, .636)), ((.062, .420), (.092, .372), (.112, .330))):
            pn = [BODY.on(s * x, y, .010) for x, y in way]
            add(vm.ribbon([p for p, _ in pn], [m for _, m in pn], .034, .012), VIOLET_S)
            add(k.block(.044, .016, .012, .003), GOLD, k.place(BODY.on(s * way[1][0] * .92, (way[0][1] + way[1][1]) / 2, .014)[0], pn[1][1]) @ rot(z=(-34 if way[0][1] > .5 else 34) * s), flat=True)
    face = tr(0, .48, 0) @ rot(x=90)
    add(vm.lathe([(.090, .096), (.112, .104), (.116, .118), (.112, .134), (.104, .138)], 24), DARK, face, flat=True)
    add(vm.torus(.099, .0115, 26, 6), "team", tr(0, .48, .138) @ rot(x=90), ao=False)
    add(vm.lathe([(.090, .118), (.090, .1395)], 24, False, True), MARK, face, color=flat("F2ECDA"), ao=False)
    for i in range(12):
        big = i % 3 == 0
        add(k.bar(.0095 if big else .0055, .026 if big else .014, .003), MARK, tr(0, .48, .1405) @ rot(z=-30 * i) @ tr(0, .070 if big else .075, 0), color=flat(INK_HEX), ao=False)
    # A small second dial, and the fixed gold hand: the shot, already struck.
    add(vm.torus(.019, .0024, 12, 3), MARK, tr(0, .444, .141) @ rot(x=90), color=flat(VIOLET_HEX), ao=False)
    add(vm.slab([(-.006, 0), (.006, 0), (0, .052)], .004, 0), MARK, tr(0, .48, .1425) @ rot(z=-52), color=flat(VIOLET_HEX), ao=False)
    d = b.bone("_dial")
    b.add(vm.slab([(-.007, -.020), (.007, -.020), (.0042, .066), (0, .080), (-.0042, .066)], .005, 0), MARK, d, at="_dial", local=tr(0, 0, .002), color=flat("C8322F"), ao=False)
    b.add(vm.cylinder(.0125, .010, .010, 10, .002), GOLD, d, at="_dial", local=rot(x=90))
    # Crown and pushers on top, a loop below.
    add(vm.cylinder(.016, .016, .024, 10, .004), GOLD, tr(0, .592, .121))
    for s in (-1, 1):
        add(vm.cylinder(.0095, .0095, .022, 8, .003), GOLD, tr(0, .48, .121) @ rot(z=-32 * s) @ tr(0, .110, 0))
    # The round that hit before she fired, on a short chain.
    f = b.bone("_fob")
    hang = lambda bm, role, local, **kw: b.add(bm, role, f, at="_fob", local=local, **kw)
    for i in range(4):
        hang(vm.moved(vm.torus(.0085, .0026, 7, 3), vm.scl(1, 1, 1.35)), GOLD, tr(0, -.012 - .0165 * i, .004) @ rot(y=90 * (i % 2)) @ rot(x=90))
    hang(vm.lathe([(.0135, -.122), (.0165, -.119), (.0165, -.113), (.0130, -.111), (.0160, -.108), (.0160, -.082)], 9), GOLD, tr(0, 0, .006))
    hang(vm.lathe([(.0150, -.082), (.0115, -.070), (.0040, -.062)], 9), "tint", tr(0, 0, .006), ao=False)


def target(b):
    """The paper target from the range, pinned to the back of her coat."""
    t = b.bone("_target")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, t, at="_target", local=local, **kw)

    def sheet(u, v):
        curl = max(0.0, v - .74) / .26
        return (.112 * u, .010 - .290 * v + .018 * curl ** 2, -.006 - .046 * curl ** 2 - .006 * u * u)
    out, back = k.shell([[sheet(lerp(-1, 1, i / 6), v) for v in (0, .37, .74, .83, .92, 1)] for i in range(7)], .004)
    add(vm.merge(out, back), PAINT, color=flat("EFE6CD"))
    for r, c in ((.092, INK_HEX), (.074, "EFE6CD"), (.057, VIOLET_HEX), (.039, "EFE6CD"), (.024, INK_HEX)):
        add(vm.cylinder(r, r, .0022, 24 if r > .05 else 14), MARK, tr(0, -.108, -.0115 - (.1 - r) * .05) @ rot(x=-90), color=flat(c), ao=False)
    add(vm.ellipsoid(.0150, .003, .0150, 12, 4), "tint", tr(0, -.108, -.0178) @ rot(x=90), ao=False)
    for s in (-1, 1):
        add(vm.ellipsoid(.0115, .0115, .009, 8, 5), GOLD, tr(.094 * s, -.010, -.014))


def tails(b):
    for s, name in ((-1, "_coat[0]"), (1, "_coat[1]")):
        c = b.bone(name)
        o = Vector((.08 * s, .18, -.12))
        ts = [0, .10, .22, .34, .46, .58, .582, .66, .662, .76, .762, .92, .922, 1.0]
        paint = [WHITE_HEX] * 6 + [VIOLET_HEX] * 2 + [WHITE_HEX] * 2 + [VIOLET_HEX] * 2 + [GOLD_HEX] * 2

        def at(u, t):
            p, m = BODY.around(180 - s * (3 + 62 * u), .200, .030)
            long = .660 - .30 * abs(u - .34) ** 1.2 - .10 * max(0, .34 - u)
            wave = .017 * math.cos(u * 9.4) * smoothstep(0, .6, t)
            q = p + m * (.052 * t + wave) + Vector((0, 0, -.022 * t))
            return Vector((q.x + s * .012 * t, .200 - long * t, q.z)) - o
        cols = [i / 8 for i in range(9)]
        out, lining = k.shell([[at(u, t) for t in ts] for u in cols], .010)
        lines = {}
        for u in cols:
            for t, h in zip(ts, paint):
                lines[tuple(round(v, 5) for v in at(u, t))] = tuple(k.srgb(h))
        keys = np.array(list(lines))
        vals = list(lines.values())
        near = lambda co: vals[int(((keys - np.array(co)) ** 2).sum(1).argmin())]
        b.add(out, PAINT, c, at=name, color=near)
        b.add(lining, VIOLET_S, c, at=name)
        # Two buttons where the tail is gathered into the coat.
        p = at(.18, .03) + Vector((0, 0, -.004))
        b.add(vm.ellipsoid(.014, .014, .008, 8, 5), GOLD, c, at=name, local=tr(*p))


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.47, -.885)
    knee = vm.split(thigh, shin, -.47, .12)
    add = lambda bm, role, w, local=None, **kw: b.add(bm, role, w, at=name, local=local, **kw)
    add(vm.loft([(y, x, z, 2.3) for y, x, z in LEG.rings if y > -.6], 14, cap0=.4, cap1=None), VIOLET, knee)
    k.boot(b, name, shin, -.97, DARK, sole="rgb:15121C+ink", w=.84, length=.90, top=.415, shaft=1.0, segs=14)
    # White greave up the front of the boot, a gold line down it, and a toe cap.
    ys = [-.545, -.600, -.660, -.730, -.800, -.850]
    half = [30, 58, 64, 60, 50, 26]
    add(k.shell([[LEG.around(lerp(-a, a, i / 8), y, .018 + (.004 if i == 4 else 0))[0] for y, a in zip(ys, half)] for i in range(9)], .012)[0], COAT, shin)
    add(vm.ribbon([LEG.around(0, y, .027)[0] for y in ys[:-1]], [LEG.around(0, y)[1] for y in ys[:-1]], .012, .006, [.020, .017, .014, .011, .006]), GOLD, shin)
    add(vm.sphere_patch(.066, -80, 80, 4, 74, 10, 4, ry=.056, rz=.088, center=(0, -.946, .088)), COAT_S, shin)
    add(vm.band(-.578, -.558, .082, .089, 2.3, .012, 14), GOLD, shin)
    # Knee cup.
    pad = tr(0, -.470, .052)
    add(vm.ellipsoid(.058, .064, .036, 12, 7), COAT, vm.split(thigh, shin, -.47, .06), pad)
    add(vm.ellipsoid(.026, .030, .012, 8, 5), GOLD, vm.split(thigh, shin, -.47, .06), pad @ tr(0, 0, .030))
    # White streak down the outside of the breeches.
    way = [(80, .020), (84, -.080), (88, -.180), (92, -.280), (98, -.380)]
    pn = [LEG.around(a * side, y, .007) for a, y in way]
    add(vm.ribbon([p for p, _ in pn], [m for _, m in pn], .04, .010, [.050, .044, .036, .026, .010]), COAT_S, thigh)
    # Thigh rig: two straps and an open holster, empty: both guns are out.
    for y, rx, rz in ((-.130, .099, .114), (-.262, .086, .098)):
        add(vm.band(y - .012, y + .012, rx, rz, 2.3, .014, 14), DARK_S, thigh)
    f = tr(.104 * side, -.185, .010) @ rot(y=90 * side)
    add(k.sweep([(0, .070, 0), (0, -.030, 0), (0, -.135, 0)], (1, 0, 0), [k.chamfered(.096, .046, .012), k.chamfered(.084, .044, .012), k.chamfered(.050, .034, .009)]), DARK, thigh, f, flat=True)
    add(k.bar(.074, .010, .026), MARK, thigh, f @ tr(0, .068, 0), color=flat("0E0B14"))
    add(k.block(.022, .092, .012, .003), GOLD, thigh, f @ tr(-.010 * side, -.020, .023) @ rot(z=6), flat=True)


def arm(b, name, side):
    a = b.bone(name)  # stiff: the pistols aim along it
    add = lambda bm, role, local=None, **kw: b.add(bm, role, a, at=name, local=local, **kw)
    rings = [(.052, .046), (.028, .066), (-.040, .069), (-.105, .064), (-.150, .066), (-.185, .059), (-.215, .064), (-.250, .058), (-.290, .062)]
    add(vm.loft([(y, r, r, 2.1) for y, r in rings], 13, cap0=.5, cap1=None), COAT)
    add(vm.band(-.142, -.112, .075, .075, 2.1, .014, 15), "team", ao=False)
    # Turned cuff, violet with a gold edge.
    add(vm.loft([(-.262, .070, .070, 2.1), (-.275, .077, .077, 2.1), (-.335, .084, .084, 2.1), (-.342, .078, .078, 2.1)], 15, cap0=0, cap1=0), VIOLET)
    add(vm.torus(.0815, .0065, 15, 3), GOLD, tr(0, -.336, 0))
    # Gauntlet with a white guard on the outside.
    fore = k.Skin([(-.330, .056, .056), (-.400, .055, .057), (-.470, .048, .050), (-.545, .042, .046)], 2.1)
    add(fore.mesh(12, cap0=0, cap1=None), DARK)
    out, _ = fore.sheet([90 * side - 52 * w for w in (.75, 1, .9, .35)], [90 * side + 52 * w for w in (.75, 1, .9, .35)], [-.352, -.400, -.470, -.530], .012, .012, 7)
    add(out, COAT)
    pn = [fore.around(90 * side, y, .018) for y in (-.372, -.430, -.500)]
    add(vm.ribbon([p for p, _ in pn], [m for _, m in pn], .012, .006, [.022, .016, .008]), VIOLET_S)
    add(vm.band(-.548, -.528, .049, .053, 2.1, .010, 12), GOLD)
    add(k.fist(-side, .021), GLOVE, tr(.002 * side, -.618, -.068))


# ------------------------------------------------------------------ pistols
# Their space: +Z is forward, +Y up; the hand holds the grip under the origin.

def pistol(b, name):
    g = b.bone(name)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, g, at=name, local=local, **kw)
    c = lambda w, h: k.chamfered(w, h, min(w, h) * .22)
    run = lambda y, stops: k.sweep([(0, y, z) for z, _, _ in stops], (1, 0, 0), [c(w, h) for _, w, h in stops])
    # Slide: pale, stepped, with grip cuts and an open port.
    add(run(.042, [(-.092, .046, .048), (-.074, .066, .070), (.170, .066, .070), (.196, .056, .058), (.232, .056, .058)]), COAT, flat=True)
    for i in range(4):
        add(k.bar(.070, .048, .0085), DARK_S, tr(0, .040, -.054 + i * .019) @ rot(x=14))
    add(k.block(.026, .012, .072, .003), DARK_S, tr(-.016, .074, .080), flat=True)
    add(k.bar(.014, .006, .056), GOLD, tr(-.016, .078, .080))
    for s in (-1, 1):
        # A violet rewind mark on each side.
        for z in (.066, .108):
            tri = vm.slab([(-.020, 0), (.016, .021), (.016, -.021)], .005, 0)
            add(tri, VIOLET_S, tr(.0335 * s, .040, z) @ rot(y=-90))
    # Frame, trigger and guard.
    add(run(-.012, [(-.066, .042, .036), (-.050, .052, .046), (.226, .052, .046), (.244, .040, .034)]), DARK, flat=True)
    add(vm.tube([(0, -.030, .112), (0, -.074, .106), (0, -.090, .076), (0, -.082, .040), (0, -.064, .028)], .0075, 5), STEEL)
    add(vm.tube([(0, -.030, .066), (0, -.052, .070), (0, -.068, .062)], .0055, 5), GOLD)
    # Grip: violet scales, a gold base plate.
    gr = tr(0, -.105, -.030) @ rot(x=-15)
    add(k.sweep([(0, .080, 0), (0, 0, -.002), (0, -.085, 0)], (1, 0, 0), [k.chamfered(.044, .070, .010), k.chamfered(.042, .064, .010), k.chamfered(.048, .076, .010)]), DARK, gr, flat=True)
    add(k.block(.056, .020, .086, .005), GOLD, gr @ tr(0, -.094, .002), flat=True)
    # Barrel: dark, held by three pale hoops, over a lit accelerator tube.
    add(vm.lathe([(.026, .225), (.026, .400), (.024, .600)], 8), DARK, tr(0, .046, 0) @ rot(x=90), flat=True)
    add(vm.lathe([(.0155, .235), (.0155, .575)], 8), "tint", tr(0, -.006, 0) @ rot(x=90), ao=False)
    for z in (.262, .372, .482):
        add(k.block(.060, .106, .024, .007), COAT, tr(0, .022, z), flat=True)
        add(vm.torus(.0165, .0050, 9, 3), GOLD, tr(0, -.006, z + .055) @ rot(x=90))
    # Rib and sights along the top.
    add(k.bar(.020, .016, .345), DARK_S, tr(0, .080, .405))
    add(k.bar(.009, .008, .330), "tint", tr(0, .090, .400), ao=False)
    add(k.block(.036, .022, .018, .004), DARK_S, tr(0, .084, -.050), flat=True)
    add(k.block(.012, .026, .022, .003), GOLD, tr(0, .094, .586), flat=True)
    # Muzzle brake, with side ports and a gold crown.
    add(run(.028, [(.560, .058, .080), (.572, .070, .092), (.632, .070, .092), (.648, .054, .072)]), COAT, flat=True)
    for z in (.590, .614):
        add(k.bar(.074, .040, .010), DARK_S, tr(0, .040, z) @ rot(x=-12))
    add(vm.torus(.0230, .0070, 12, 5), GOLD, tr(0, .046, .650) @ rot(x=90))
    add(vm.cylinder(.020, .020, .003, 10), MARK, tr(0, .046, .647) @ rot(x=90), color=flat("0E0B14"), ao=False)


# ------------------------------------------------------------------ afterimage

def ghost(b):
    """A plain glass copy of her, arms down and pistols still low: she has not fired yet."""
    g = b.bone("_ghost")
    add = lambda bm, local=None: b.add(bm, "var:_ghost_mat", g, at="_ghost", local=local, ao=False)
    up = tr(0, .97, 0)
    add(vm.loft([(y, x + .014, z + .014, 2.4) for y, x, z in ((.680, .100, .080), (.600, .180, .112), (.500, .183, .124), (.270, .140, .104), (.080, .168, .128), (-.080, .160, .120))], 14, cap0=.2, cap1=.2), up)
    hd = tr(0, .97 + .7875, 0)
    add(vm.loft([(-.115, .060, .060, 2, 0, .050), (-.060, .100, .115, 2, 0, .020), (.030, .122, .148, 2, 0, -.012), (.110, .092, .112, 2, 0, -.016), (.150, .045, .055, 2, 0, -.016)], 14, cap0=.2, cap1=.3), hd)
    add(vm.lathe([(.090, .080), (.060, .140), (.034, .190)], 12), hd @ tr(0, .055, 0) @ rot(x=-90))
    for x, z in ((-.053, .240), (.053, .152)):
        add(vm.lathe([(.044, .110), (.044, z)], 10), hd @ tr(x, .034, 0) @ rot(x=90))
    for s in (-1, 1):
        add(vm.loft([(-.04, .088, .104, 2.3), (-.28, .076, .086, 2.3), (-.47, .066, .076, 2.3), (-.62, .078, .086, 2.3), (-.88, .058, .070, 2.3), (-.965, .064, .110, 2.6, 0, .035)], 8, cap0=.2, cap1=0), up @ tr(.12 * s, 0, 0))
        # Coat tail.
        add(k.shell([[(s * lerp(.012, .165, i / 3), .200 - (.62 - .22 * abs(i / 3 - .34)) * t, -lerp(.150, .070, (i / 3) ** 2) - .11 * t) for t in (0, .5, 1)] for i in range(4)], .010)[0], up)
        shoulder = up @ tr(.25 * s, .59, 0) @ rot(x=-10) @ rot(z=3 * s)
        add(vm.loft([(.040, .066, .066, 2.1), (-.200, .064, .064, 2.1), (-.330, .080, .080, 2.1), (-.440, .050, .050, 2.1), (-.660, .046, .056, 2.4)], 8, cap0=.4, cap1=.2), shoulder)
        gun = shoulder @ tr(0, -.64, .04) @ rot(x=90)
        add(k.sweep([(0, .030, z) for z in (-.085, .230, .232, .560, .562, .650)], (1, 0, 0), [k.chamfered(w, h, .014) for w, h in ((.064, .100), (.064, .100), (.046, .080), (.046, .080), (.068, .092), (.068, .092))]), gun)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    b.keep_part("_flashes[0]")
    b.keep_part("_flashes[1]")
    body(b, hips, torso)
    chronometer(b, torso)
    target(b)
    tails(b)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    head(b)
    halo(b)
    pistol(b, "_guns[0]")
    pistol(b, "_guns[1]")
    ghost(b)
