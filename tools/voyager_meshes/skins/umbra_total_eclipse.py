"""Total Eclipse (Flagship): Umbra, from first contact to totality.

Thin Crescent: he is the sun in gold and ivory, with a thin bite out of his
face and a clear day for a cape. Half Covered: the shadow line runs down the
middle of him and the cape is a sunset. Black Disk: black armor with white
edges under a black disk, a tall white crown, and stars out at noon. The moon
on his face is on _disk, the cape on _cape, _cape_l and _cape_r, the rays on
Umbra's own _halo.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _burning as f
from skins import _court as court
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

GOLD, R = "F0B43Cm", .192
FACE = Vector((0, .045, .100))
WHITE_HOT = "F6F9FFg"


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = lambda c: c  # repaint() below does it all

    def split(day, night):
        """Day on his left, night on his right, with a soft edge that leans."""
        return lambda p: f.mix(night, day, smoothstep(-.018, .018, p[0] + .05 * math.sin(p[1] * 3.2)))
    ivory, brass = "F7E7BE", "F0B43C"
    keys = ("6B626B", "887D86", "77707C", "hull")
    tables = [
        {**{q: ivory for q in keys}, "D8AC58": GOLD, "F7E2A4": GOLD, "524A5C": "FFF3D2", "1D1830": "A2673A", "100D1A": "7A4A2A", "3B3252": "FFD98A", "FFF0BC": "FFD35A", "8A5A3A": "A2673A",
         "4A2A1C": "7A4A2A", "C9C2D6": "FFF3D2", "7A65AD": "FFC83Cg", "var:_corona_mat": "FFCB4Ag", "var:_gauntlet_mat": "FFD35Ag"},
        {**{q: split(ivory, "2A2440") for q in keys}, "D8AC58": split(brass, "8E6AA8"), "F7E2A4": GOLD, "524A5C": split("FFF3D2", "3A3058"), "1D1830": split("9A5A34", "1C1730"), "100D1A": split("6A3E26", "120E20"),
         "3B3252": split("FFB765", "2E2450"), "FFF0BC": "FFE2A0", "8A5A3A": "8A5A3A", "4A2A1C": "4A2A1C", "C9C2D6": "C9C2D6", "7A65AD": "FFA93Ag", "var:_corona_mat": "FFB452g", "var:_gauntlet_mat": "FFB452g"},
        {"6B626B": "1C1D28", "887D86": "2A2C3A", "77707C": "2A2C3A", "hull": "14151E", "D8AC58": "E4E9F6m", "F7E2A4": "FFFFFFm", "524A5C": "2A2C3A", "1D1830": "0E0F16", "100D1A": "090A0F", "3B3252": "14151E",
         "FFF0BC": "FFFFFF", "8A5A3A": "3A3D4C", "4A2A1C": "14151E", "C9C2D6": "E4E9F6", "7A65AD": "05060A", "var:_corona_mat": WHITE_HOT, "var:_gauntlet_mat": WHITE_HOT}]
    stars = [*range(5, 12), *range(39, 43), *range(57, 61), 71, 72, 73, 88, 89, 90, *range(178, 185)]
    gone = ["cloak", "sundial", *range(186, 213), 169] + (stars if form == 1 else [])
    s.body(drop=gone, change=f.repaint(tables[form - 1]))
    h = s.on("head")
    if form < 3:
        h.add(f.disc(R * 1.0, .022, 44), ("FFC93Cg", "FFAE46g")[form - 1], tr(*FACE))
        h.add(vm.moved(vm.lathe([(.0, .0), (R * .55, .0), (R * .50, .008), (.0, .012)], 32), rot(x=90)), ("FFE48Eg", "FFD48Ag")[form - 1], tr(*FACE) @ tr(0, 0, .009))
    else:
        h.add(f.disc(R * 1.0, .022, 44), "05060A", tr(*FACE))
    cape(s)
    for a in ("arm_l", "arm_r"):
        s.band(a, (0, -.30, 0), .098, (1, 1.06), thick=.012)
    (crescent, half, black)[form - 1](s)


def bite(d, turn, n=22):
    """Where a moon of the sun's size covers it from a distance `d`."""
    a = math.degrees(math.acos(d / 2 / R))
    one = [(math.cos(math.radians(q)) * R * .985, math.sin(math.radians(q)) * R * .985) for q in (lerp(-a, a, i / n) for i in range(n + 1))]
    two = [(d - math.cos(math.radians(q)) * R, math.sin(math.radians(q)) * R) for q in (lerp(a, -a, i / n) for i in range(1, n))]
    c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    return [(x * c - y * s, x * s + y * c) for x, y in one + two]


def moon(s, d, turn, edge):
    p = s.on("_disk", like="head")
    m = tr(*FACE) @ tr(0, 0, .022)
    out = bite(d, turn)
    p.add(k.plate(out, .022, .005), "17131F", m, flat=True)
    inner = [Vector((x, y, .012)) for x, y in out[23:]]
    p.add(vm.tube(inner, .0055, 5), edge, m)
    rnd = random.Random(2)
    for i in range(4):
        q = Vector(rnd.choice(inner)) * .985 + Vector((math.cos(math.radians(turn)), math.sin(math.radians(turn)), 0)) * rnd.uniform(.02, .035)
        p.add(vm.torus(rnd.uniform(.008, .014), .003, 10, 4), "3A3348n", m @ tr(q.x, q.y, .012) @ rot(x=90))


def cape(s):
    form = s.form
    cl = court.Cloak(top=.70, length=(1.18, 1.34, 1.46)[form - 1], w0=.27, w1=(.46, .52, .58)[form - 1], back=.215, sweep=.20, wrap=.17, folds=3, deep=.026,
                     hem=(lambda u: 1 - .06 * u * u) if form < 3 else (lambda u: 1 - .14 * abs(math.sin(u * 9.42)) - .05 * u * u))
    rnd = random.Random(8)
    puffs = [(rnd.uniform(-.42, .42), rnd.uniform(-.50, .35), rnd.uniform(.05, .085)) for _ in range(9)]

    def day(co):
        w = 0
        for x, y, r in puffs:
            for dx, dr in ((0, 1), (.07, .75), (-.075, .7), (.13, .45)):
                q = math.hypot((co[0] - x - dx) * .9, (co[1] - y + .012 * (dr < 1)) * 1.5) / (r * dr)
                w = max(w, smoothstep(1.05, .8, q))
        return f.mix(f.ramp([(-.5, "D6F0FA"), (.1, "8CCBEA"), (.65, "5AA2D2")])(co), "FFFFFF", w)
    dusk = f.ramp([(-.68, "FFC45A"), (-.42, "FF8E3C"), (-.12, "D85A6A"), (.22, "7A3F8E"), (.65, "2E2450")])
    night = f.ramp([(-.85, "5A6188"), (-.55, "23263A"), (.65, "0C0D14")])
    paint = (day, dusk, night)[form - 1]
    lining = ("F0B43C", "3A2450", "C8D0E8")[form - 1]
    rim = (GOLD, GOLD, "F6F9FFg")[form - 1]
    for name, a, c in (("_cape_l", 0, 1), ("_cape_r", -1, 0)):
        p = s.on(name, like="torso")
        g = [[cl.at(lerp(a, c, i / 12), j / 13) for j in range(14)] for i in range(13)]
        p.add(court.sheet(g, .008), paint)
        p.add(court.sheet([[q + Vector((0, 0, .011)) for q in row[::2] + row[-1:]] for row in g[::2]], .004), lining + "n")
        p.add(vm.tube([row[-1] for row in g], .011, 5), rim)
        p.add(vm.tube([q for q in (g[-1] if c == 1 else g[0])], .009, 5), rim)
        p.add(court.sheet([[cl.at(lerp(a, c, .10 + .80 * i / 9), t, .016, True) for t in (.300, .335)] for i in range(10)], .012), "team")
        if form > 1:
            for i in range(12 if form == 3 else 6):
                u, t = lerp(a, c, rnd.uniform(.06, .94)), rnd.uniform(.12, .9 if form == 3 else .42)
                q, z = cl.at(u, t, .012), rnd.choice((.016, .022, .032))
                p.add(k.shard([(z * .3, 0, 0), (-z * .3, 0, 0), (0, z, 0), (0, -z, 0), (0, 0, -.006), (0, 0, .004)], 0), "FFF2C8g" if form == 2 else WHITE_HOT, tr(*q), flat=True)
    # The yoke, and a clasp that shows how much of the sun is left.
    y = s.on("_cape", like="torso")
    y.add(vm.tube([cl.at(u, .004) + Vector((0, .006, 0)) for u in [i / 8 * 2 - 1 for i in range(9)]], .026, 7), (GOLD, GOLD, "E4E9F6m")[form - 1])
    m = tr(0, .615, -.285) @ rot(y=180) @ rot(x=-6)
    y.add(f.disc(.082, .030, 28), (GOLD, GOLD, "E4E9F6m")[form - 1], m)
    y.add(f.disc(.060, .036, 28), ("FFD35Ag", "FFB452g", "05060A")[form - 1], m)
    y.add(vm.torus(.072, .010, 28, 5), "team", m @ tr(0, 0, .016) @ rot(x=90))


def rays(pen, n, r, paint, wide, thick=.012, turn=0.0):
    """Rays round the disc: paint and length by fn(i, angle)."""
    for i in range(n):
        a = 360 * i / n + turn
        got = paint(i, a)
        if got:
            col, ln = got
            pen.add(f.blade(ln, wide, thick, .92, 0, 1.0, 2), col, rot(z=-a) @ tr(0, r, 0), flat=True)


# ------------------------------------------------------------------ 1

def crescent(s):
    moon(s, .305, 145, "FF9E3Cg")
    h = s.on("_halo")
    h.add(f.hoop(.268, .026, .020, 48), GOLD)
    rays(h, 24, .275, lambda i, a: ((GOLD, .215) if i % 4 == 0 else (GOLD, .135) if i % 2 == 0 else ("FFD35Ag", .085)), .026)
    t = s.on("torso")
    # A little sun on his chest, and rays over the shoulders.
    m = tr(0, .50, .205)
    t.add(f.disc(.052, .022, 22), "FFD35Ag", m)
    for i in range(12):
        t.add(f.blade(.075 if i % 2 == 0 else .045, .015, .010, .9, 0, 1, 2), GOLD, m @ rot(z=30 * i) @ tr(0, .050, 0), flat=True)
    for i, p in enumerate(("_pauldrons[0]", "_pauldrons[1]")):
        d = -1 if i == 0 else 1
        q = s.on(p)
        for j, up in enumerate((68, 40, 12)):
            q.add(f.blade(.15, .034, .014, .85, 0, 1, 2), GOLD if j != 1 else "FFD35Ag", tr(.115 * d, .11 - .035 * j, 0) @ rot(z=-(90 - up) * d) @ tr(0, .07, 0) @ rot(y=90), flat=True)


# ------------------------------------------------------------------ 2

def half(s):
    moon(s, .150, 180, "FFE2A0g")
    h = s.on("_halo")
    h.add(f.hoop(.268, .026, .020, 48, 0, 180), GOLD)
    h.add(f.hoop(.268, .020, .020, 48, 180, 360), "4A3A70")

    def paint(i, a):
        if 0 < a < 180:
            return (GOLD, .24) if i % 4 == 0 else (GOLD, .15) if i % 2 == 0 else ("FFB452g", .10)
        return ("3A2C58", .30 if i % 4 == 0 else .20) if i % 2 == 0 else ("B48AE0g", .09)
    rays(h, 24, .275, paint, .027, turn=7.5)
    t = s.on("torso")
    m = tr(0, .50, .205)
    t.add(f.hoop(.050, .026, .022, 30, 0, 180), "FFB452g", m)
    t.add(f.hoop(.050, .026, .022, 30, 180, 360), "17131F", m)
    for i in range(12):
        lit = 0 < 30 * i + 15 < 180
        t.add(f.blade(.075 if i % 2 == 0 else .045, .015, .010, .9, 0, 1, 2), GOLD if lit else "4A3A70", m @ rot(z=-30 * i - 15) @ tr(0, .058, 0), flat=True)
    # Sun rays on one shoulder, the points of a moon on the other.
    q = s.on("_pauldrons[1]")
    for j, up in enumerate((74, 48, 22, -4)):
        q.add(f.blade(.19, .036, .014, .85, 0, 1, 2), GOLD if j % 2 == 0 else "FFB452g", tr(.105 * 1, .12 - .035 * j, 0) @ rot(z=-(90 - up)) @ tr(0, .07, 0) @ rot(y=90), flat=True)
    q = s.on("_pauldrons[0]")
    for j, (up, ln) in enumerate(((82, .30), (52, .24), (20, .18))):
        q.add(f.blade(ln, .042, .014, .8, .05, .8, 4), f.ramp([(0, "1C1730"), (ln * .6, "3A2C58"), (ln, "B48AE0")]), tr(-.105, .11 - .04 * j, 0) @ rot(z=(90 - up)) @ tr(0, .06, 0) @ rot(y=90), flat=True)


# ------------------------------------------------------------------ 3

def black(s):
    p = s.on("_disk", like="head")
    m = tr(*FACE) @ tr(0, 0, .022)
    p.add(f.disc(R * 1.02, .026, 48), "030407", m)
    p.add(vm.torus(R * 1.03, .010, 48, 6), WHITE_HOT, m @ rot(x=90))
    # One bead of light, always about to break out.
    p.add(vm.ellipsoid(.026, .026, .018, 12, 7), "FFFFFFg", m @ tr(R * .72, R * .72, .006))
    for a in (0, 45, 90, 135):
        p.add(k.shard([(.007, 0, 0), (-.007, 0, 0), (0, .070, 0), (0, -.070, 0), (0, 0, .006), (0, 0, -.006)], 0), "FFFFFFg", m @ tr(R * .72, R * .72, .012) @ rot(z=a), flat=True)
    # The crown: streamers, long along one line, short across it.
    h = s.on("_halo")
    h.add(f.hoop(.262, .020, .020, 56), "E4E9F6m")
    rnd = random.Random(6)

    def paint(i, a):
        up = abs(math.cos(math.radians(a - 8)))
        side = abs(math.sin(math.radians(a - 8)))
        ln = .10 + .26 * up ** 6 + .15 * side ** 8 + rnd.uniform(0, .07)
        return ("F6F9FFg" if i % 2 == 0 else "E4E9F6m", ln if i % 2 == 0 else ln * .62)
    rays(h, 40, .268, paint, .019, .009)
    for a, ln in ((0, .44), (-24, .30), (24, .30), (90, .27), (-90, .27)):
        h.add(f.blade(ln, .060, .003, .9, 0, .9, 3), "C9D6FFa", rot(z=-a) @ tr(0, .275, -.012), flat=True)
    t = s.on("torso")
    m = tr(0, .50, .205)
    t.add(f.disc(.054, .024, 26), "030407", m)
    t.add(vm.torus(.056, .008, 26, 6), WHITE_HOT, m @ rot(x=90) @ tr(0, .010, 0))
    for i in range(8):
        t.add(f.blade(.12 if i % 4 == 0 else .06, .012, .008, .9, 0, 1, 2), "E4E9F6m", m @ rot(z=45 * i) @ tr(0, .058, 0), flat=True)
    # A high black collar behind the disk, edged in light.
    for d in (-1, 1):
        g = [[Vector((math.sin(math.radians(a)) * lerp(.20, .33, v) * d, .70 + lerp(0, .20 + .10 * math.sin(math.radians(a - 20)), v), math.cos(math.radians(a)) * lerp(.19, .30, v) - .02)) for v in (0, .5, 1)] for a in range(80, 171, 15)]
        t.add(court.sheet(g, .014), "14151E")
        t.add(vm.tube([r[-1] for r in g], .009, 5), WHITE_HOT)
        q = s.on("_pauldrons[1]" if d > 0 else "_pauldrons[0]")
        for j, (up, ln) in enumerate(((84, .34), (58, .27), (32, .20), (6, .15))):
            q.add(f.blade(ln, .042, .014, .8, 0, .8, 4), f.ramp([(ln * .1, "14151E"), (ln * .55, "3A3D4C"), (ln * .8, "E4E9F6"), (ln, "FFFFFF")]), tr(.10 * d, .115 - .035 * j, 0) @ rot(z=-(90 - up) * d) @ tr(0, .06, 0) @ rot(y=90), flat=True)
