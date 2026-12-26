"""End Of Days (Flagship): Epoch, who is three times of day.

Dawn: a clockmaker with a bowler hat (_crown), a leather apron with her tools
(_apron), a watch on a chain (_chain), a coat in the colors of the morning and
half a sun rising behind her. High Noon: white and gold, a sundial for a crown
(_crown, its pointer on _gnomon) and a mantle of rays (_cloak, _cloak_l,
_cloak_r). Midnight: a black clock face worn as a cloak with its two hands at
twelve (_dial_hour, _dial_minute), and a crown of clock hands, all upright.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _burning as f
from skins import _court as court
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

ROSE, GOLD, SILVER = "D99A6Am", "F2B834m", "CBD5E6m"
NIGHT = "151828"


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = lambda c: c  # repaint() below does it all
    dawn = f.ramp([(.35, "FFDFA4"), (.75, "FFB98A"), (1.15, "F08C92"), (1.65, "A884C4"), (2.0, "8A78C8")])
    tables = [
        {"EFE2C4": dawn, "CB9A45": ROSE, "2B2833": "4A3350", "1D1A22": "3A2430", "1F6F6A": "8A4468", "0E2A2E": "3A2440", "tint": "FFD9A6g", "core": "FFF2DCg",
         "var:_dial_mat": "FFC48Ag", "var:_hand_mat": "FFF0D4g", "var:_caesium": "FFD9A6g"},
        {"EFE2C4": "FFFDF4", "CB9A45": GOLD, "2B2833": "8A6420", "1D1A22": "5A3E14", "1F6F6A": "F6D27A", "0E2A2E": "FFF3C8", "tint": "FFD24Ag", "core": "7A4E10",
         "var:_dial_mat": "FFD861g", "var:_hand_mat": "FFFFFFg", "var:_caesium": "FFE68Ag"},
        {"EFE2C4": "2C3458", "CB9A45": SILVER, "2B2833": "181B2E", "1D1A22": "0B0C14", "1F6F6A": "4A5AA0", "0E2A2E": "07080F", "tint": "C9D8FFg", "core": "FFFFFFg",
         "var:_dial_mat": "C9D8FFg", "var:_hand_mat": "FFFFFFg", "var:_caesium": "C9D8FFg"}]
    halo = list(range(178, 202))
    studs = list(range(23, 38)) + list(range(45, 60))
    gone = [174, 175, 176, 177] + studs
    if form == 1:
        gone += halo + [93, 94, 95]
    if form == 2:
        gone += halo + [96, 97, 98, 99, 100, 101, 102, 103]
    if form == 3:
        gone += [77, 78, 79, 80, 197, 198, 199, 200]
    s.body(drop=gone, change=f.repaint(tables[form - 1]))
    # Her team, where the default look shows none: elbows and the small of the back.
    for a in ("arm_l", "arm_r"):
        s.band(a, (0, -.205, 0), .075, (1, 1.02), thick=.013)
    s.light("torso", (0, .36, -.165), .15, high=.040)
    (morning, noon, midnight)[form - 1](s)
    if form > 1:
        court.slim(b, (.74, .56)[form - 2], 150)


def watch(s, case, face, hand):
    c = s.on("_chain")
    pts = [Vector(q) for q in ((.02, .02, .05), (-.02, -.04, .075), (-.06, -.09, .080), (-.09, -.13, .070))]
    for i in range(9):
        t = i / 8 * 3
        j = min(int(t), 2)
        q = pts[j].lerp(pts[j + 1], t - j)
        c.add(vm.torus(.013, .004, 8, 4), case, tr(*q) @ rot(x=90 * (i % 2), z=30))
    m = tr(-.09, -.205, .070) @ rot(y=-24)
    c.add(f.disc(.068, .034, 26), case, m)
    c.add(f.disc(.056, .010, 26), face, m @ tr(0, 0, .016))
    c.add(vm.torus(.060, .007, 26, 5), case, m @ tr(0, 0, .018) @ rot(x=90))
    c.add(vm.cylinder(.012, .012, .026, 8), case, m @ tr(0, .078, 0))
    for a, ln in ((0, .044), (180, .030)):
        c.add(f.hand(ln, .006, .004, 1), hand, m @ tr(0, 0, .024) @ rot(z=a), flat=True)


def panel(rows, thick=.014, cols=8):
    """Cloth in front of the hips: rows of (half width, y, z), curved round."""
    return court.sheet([[Vector((x * w, y, z - .10 * (x * w / .2) ** 2 * .6)) for w, y, z in rows] for x in [i / cols * 2 - 1 for i in range(cols + 1)]], thick)


# ------------------------------------------------------------------ 1

def morning(s):
    h = s.on("_crown")
    lean = rot(z=-7) @ rot(x=-7)
    h.add(vm.lathe([(.156, -.012), (.160, .030), (.156, .080), (.132, .122), (.082, .148), (.0, .156)], 26, True, True), "5A3658", lean)
    brim = [[Vector((math.sin(a) * r, .002 + .030 * abs(math.sin(a)) ** 3 * (r - .14) / .08 + .010 * (r > .2), math.cos(a) * r * 1.06)) for r in (.140, .185, .222, .236)] for a in [2 * math.pi * i / 30 for i in range(31)]]
    h.add(court.sheet(brim, .013), "5A3658", lean)
    h.add(vm.tube([row[-1] for row in brim], .009, 5), ROSE, lean)
    h.add(vm.band(.010, .040, .163, .163, 2, .010, 28), "team", lean)
    h.add(vm.band(.040, .052, .163, .163, 2, .010, 28), ROSE, lean)
    # A stack of loupes on the hat band, pushed up on the right.
    m = lean @ tr(-.080, .078, .150) @ rot(y=-28) @ rot(x=-24)
    for r, z in ((.050, 0), (.040, .026), (.031, .050)):
        h.add(vm.moved(vm.cylinder(r, r * .94, .028, 18, .004), rot(x=90)), ROSE, m @ tr(0, 0, z))
    h.add(f.disc(.025, .010, 14), "FFE9C0g", m @ tr(0, 0, .066))
    # Apron: bib and skirt of worn leather, stitched, with a tool roll.
    a = s.on("_apron", court.legs(s.b, hold=.7))
    leather = f.ramp([(-.62, "7A4426"), (-.2, "9C5C32"), (.1, "B0703E")])
    a.add(panel([(.120, .075, .075), (.150, -.06, .105), (.172, -.30, .135), (.176, -.55, .150), (.150, -.60, .152)]), leather)
    for d in (-1, 1):
        a.add(vm.tube([Vector((d * (w - .012), y, z - .10 * ((w - .012) / .2) ** 2 * .6 + .012)) for w, y, z in ((.120, .07, .075), (.150, -.06, .105), (.172, -.30, .135), (.176, -.54, .150))], .004, 4), "FFD9A6")
    a.add(panel([(.120, -.13, .132), (.128, -.29, .152)], .018), "7A4426")
    for i, (x, col) in enumerate(((-.085, "D8DEE4m"), (-.042, ROSE), (0, "C45A48"), (.042, "D8DEE4m"), (.085, "E8B86A"))):
        z = .142 - .3 * x * x
        a.add(vm.tube([Vector((x, -.20, z)), Vector((x * 1.04, -.085 + .012 * (i % 2), z + .006))], .012, 6, [.011, .007]), col)
        a.add(vm.ellipsoid(.013, .018, .010, 7, 5), ("5A3658", "FFD9A6")[i % 2], tr(x * 1.04, -.078 + .012 * (i % 2), z + .006))
    t = s.on("torso")
    t.add(court.sheet([[Vector((x * .086, y, .172 - .4 * (x * .086) ** 2)) for y in (.24, .33, .425)] for x in (-1, -.5, 0, .5, 1)], .012), leather)
    for d in (-1, 1):
        t.add(vm.tube([Vector((x * d, y, z)) for x, y, z in ((.080, .42, .172), (.118, .56, .158), (.120, .70, .115), (.085, .77, -.02), (.05, .62, -.160))], .011, 5), "7A4426")
    # A soft shawl collar and a bow tie instead of the armor collar.
    t.add(vm.lathe([(.130, .755), (.155, .770), (.150, .815), (.112, .835), (.100, .815)], 22, False, False), "FFE9CC")
    for d in (-1, 1):
        t.add(k.shard([(0, 0, 0), (.062 * d, .030, .01), (.062 * d, -.030, .01), (.035 * d, 0, .022)], .004), "C4486A", tr(0, .735, .165), flat=True)
    watch(s, ROSE, "FFF2DC", "4A3350")
    # The sun comes up behind her: half a dial, a low sun, rays.
    w = s.on("halo")
    w.add(f.hoop(.515, .026, .022, 60, -96, 96), ROSE)
    w.add(f.hoop(.455, .010, .010, 60, -96, 96), "FFC48Ag")
    w.add(k.bar(1.06, .020, .022), ROSE, tr(0, -.056, 0))
    for i in range(7):
        a_ = -90 + 30 * i
        w.add(f.blade(.115 if i % 3 else .150, .020, .008, .8), ("FFC48Ag", "FF9E86g")[i % 2], rot(z=-a_) @ tr(0, .30, 0), flat=True)
        w.add(vm.ellipsoid(.016, .016, .012, 8, 5), ROSE, rot(z=-a_) @ tr(0, .487, .012))
    pts = [(math.cos(math.radians(q)) * .245, math.sin(math.radians(q)) * .245 - .046) for q in range(0, 181, 12)]
    w.add(k.plate(pts, .012, .003), f.ramp([(-.05, "FFB07A"), (.10, "FFD9A0"), (.20, "FFF0CC")]), tr(0, 0, -.010), flat=True)


# ------------------------------------------------------------------ 2

def noon(s):
    m = rot(x=16)
    c = s.on("_crown")
    # A sundial, worn like a hat: plate, hour ring, rays.
    c.add(vm.lathe([(.150, -.020), (.158, .010), (.150, .040), (.270, .052), (.286, .064), (.280, .078), (.0, .078)], 36, True, True), GOLD, m)
    c.add(vm.lathe([(.0, .076), (.262, .076), (.262, .084), (.0, .084)], 36), "FFFDF4", m)
    c.add(vm.torus(.190, .005, 40, 4), GOLD, m @ tr(0, .085, 0))
    c.add(vm.torus(.290, .011, 40, 6), "team", m @ tr(0, .062, 0))
    for i in range(12):
        a = 30 * i
        q = m @ rot(y=a) @ tr(0, .087, .224) @ rot(x=-90) @ rot(z=180)
        c.add(f.numeral(f.ROMAN[(12 - i + 6) % 12], .050, .006, .16), "8A5A10n", q, flat=True)
    for i in range(24):
        ln = .110 if i % 2 == 0 else .060
        c.add(vm.moved(f.blade(ln, .022, .010, .95, 0, 1), rot(x=90)), GOLD if i % 2 == 0 else "FFE68Ag", m @ rot(y=15 * i) @ tr(0, .062, .285), flat=True)
    g = s.on("_gnomon")
    g.add(k.plate([(.10, 0), (.10, .012), (-.115, .235), (-.135, .235), (-.075, .0)], .018, .004), GOLD, m @ rot(y=-90), flat=True)
    g.add(vm.ellipsoid(.030, .030, .030, 14, 8), "FFF6CCg", m @ tr(0, .250, -.125))
    g.add(k.plate([(-.012, -.004), (.012, -.004), (.004, .17), (-.004, .17)], .003, .0004), "C89A48n", m @ tr(0, .088, .0) @ rot(x=90), flat=True)
    # Shoulders of rays.
    for d in (-1, 1):
        a = s.on("arm_l" if d > 0 else "arm_r")
        for i, ang in enumerate((78, 50, 22, -6)):
            a.add(f.blade(.215 - .022 * abs(i - 1), .042, .016, .7, 0, .8), GOLD if i % 2 else "FFFDF4", tr(.030 * d, .045 - .012 * i, 0) @ rot(z=-(90 - ang) * d) @ rot(y=90), flat=True)
        a.add(vm.ellipsoid(.075, .085, .100, 16, 9), "FFFDF4", tr(.030 * d, .015, 0))
        a.add(vm.torus(.092, .010, 22, 5), GOLD, tr(.030 * d, .015, 0) @ rot(z=62 * d))
        a.add(vm.ellipsoid(.034, .034, .034, 12, 7), "FFD861g", tr(.098 * d, .058, 0))
    # A mantle whose hem is rays.
    for name, x0, x1 in (("_cloak_l", .02, 1), ("_cloak", -.36, .36), ("_cloak_r", -1, -.02)):
        p = s.on(name, like="torso")
        mid = name == "_cloak"
        for row, (top, ln) in enumerate(((.70, .62), (.70, .84))) if not mid else ((1, (.70, 1.02)),):
            n = 5 if not mid else 3
            for i in range(n):
                u = lerp(x0, x1, (i + .5) / n)
                ln_ = ln * (1 - .20 * abs(u))
                a0, a1 = Vector((u * .20, top, -.150 + .10 * u * u)), Vector((u * .46, top - ln_, -.300 + .13 * u * u - .02 * (1 - row)))
                d_ = a1 - a0
                q = tr(*a0) @ rot(z=math.degrees(math.atan2(d_.x, -d_.y))) @ rot(x=math.degrees(math.atan2(-d_.z, -d_.y))) @ tr(0, 0, -.012 * (2 - row) + (.03 if mid else 0))
                p.add(vm.moved(f.blade(d_.length, .062, .009, .30, 0, .55, 5), vm.scl(1, -1, 1)), f.ramp([(-d_.length, "F2A81E"), (-d_.length * .72, "FFD861"), (-d_.length * .45, "FFFDF4")]), q, flat=True)
    p = s.on("_cloak", like="torso")
    p.add(vm.tube([Vector((x * .21, .715 - .02 * x * x, -.165 + .10 * x * x)) for x in (-1, -.6, -.2, .2, .6, 1)], .020, 7), GOLD)
    p.add(f.disc(.070, .026, 26), GOLD, tr(0, .600, -.205))
    p.add(f.disc(.052, .034, 26), "team", tr(0, .600, -.207))
    # A gold stole in front.
    a = s.on("_apron", court.legs(s.b, hold=.7))
    a.add(panel([(.060, .075, .085), (.075, -.30, .138), (.082, -.62, .155), (.010, -.74, .158)], .014, 6), f.ramp([(-.74, "F2A81E"), (-.45, "FFD861"), (-.2, "FFFDF4")]))
    a.add(f.disc(.040, .012, 18), "FFD861g", tr(0, -.42, .158) @ rot(x=6))
    for i in range(8):
        a.add(f.blade(.034 if i % 2 else .050, .010, .006, .9, 0, 1, 3), GOLD, tr(0, -.42, .158) @ rot(z=45 * i) @ tr(0, .040, 0), flat=True)
    watch(s, GOLD, "FFFDF4", "8A5A10")
    # The sun stands straight behind her.
    w = s.on("halo")
    w.add(f.hoop(.330, .034, .022, 48), GOLD)
    w.add(f.hoop(.290, .012, .012, 48), "FFF0B0g")
    for i in range(24):
        big = i % 2 == 0
        w.add(f.blade(.26 if i % 6 == 0 else .19 if big else .12, .030 if big else .020, .010, .85, 0, .9, 3), GOLD if big else "FFE68Ag", rot(z=15 * i) @ tr(0, .345, 0), flat=True)


# ------------------------------------------------------------------ 3

def midnight(s):
    # The crown: every hand at twelve.
    c = s.on("_crown")
    c.add(vm.lathe([(.150, -.045), (.164, -.035), (.166, .005), (.154, .018), (.146, .0)], 28, False, False), SILVER, rot(x=-6))
    c.add(vm.torus(.166, .009, 28, 5), "team", rot(x=-6) @ tr(0, -.014, 0))
    for i in range(12):
        a = 30 * i
        big = i % 3 == 0
        back = .5 - .5 * math.cos(math.radians(a))
        ln = (.26 if big else .17) + .10 * back
        c.add(f.hand(ln, .024 if big else .015, .010, 0 if big else 1), SILVER if big else "C9D8FFg", rot(x=-6) @ rot(y=a) @ tr(0, .008, .154), flat=True)
    g = s.on("_gnomon")
    g.add(f.hand(.44, .034, .014, 0), SILVER, tr(0, -.09, -.185), flat=True)
    g.add(vm.ellipsoid(.024, .024, .020, 12, 7), "FFFFFFg", tr(0, .06, -.175))
    # The dial cloak.
    tilt = rot(x=13)
    p = s.on("_cloak")
    m = tr(0, -.42, -.150) @ tilt @ rot(y=180)
    p.add(f.disc(.440, .020, 56), f.ramp([(-.45, "12152A"), (.1, "1E2444"), (.45, "303A6C")]), m)
    p.add(f.hoop(.440, .030, .032, 56), SILVER, m)
    p.add(f.hoop(.300, .007, .008, 48), "C9D8FFg", m @ tr(0, 0, .012))
    for i in range(12):
        a = 30 * i
        r = .365
        q = m @ tr(math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r, .013)
        p.add(f.numeral(f.ROMAN[i], .085 if i % 3 == 0 else .062, .007, .15), "F4F8FFg" if i % 3 == 0 else SILVER, q @ rot(z=-a), flat=True)
    for i in range(4):
        p.add(f.hoop(.440, .018, .040, 56, 90 * i + 28, 90 * i + 62), "team", m)
    rnd = random.Random(4)
    for i in range(22):
        a, r = rnd.uniform(0, 6.28), rnd.uniform(.06, .27)
        p.add(vm.ellipsoid(*(rnd.choice((.005, .007, .010)),) * 2, .004, 5, 3), "FFFFFFg", m @ tr(math.cos(a) * r, math.sin(a) * r, .011))
    p.add(vm.cylinder(.030, .026, .040, 16, .005), SILVER, m @ tr(0, 0, .020) @ rot(x=90))
    s.on("_dial_hour").add(f.hand(.215, .036, .010, 0), "F4F8FFg", tilt @ rot(y=180), flat=True)
    s.on("_dial_minute").add(f.hand(.330, .024, .010, 0), SILVER, tilt @ rot(y=180), flat=True)
    # Night falls from the shoulders on both sides of it.
    for d in (-1, 1):
        q = s.on("_cloak_l" if d > 0 else "_cloak_r", like="torso")

        def at(u, t, d=d):
            x = lerp(.13, .34, u) + (lerp(.02, .23, u)) * t ** .8
            fold = .024 * math.cos(u * math.pi * 3.2) * smoothstep(.05, .6, t)
            low = 1.52 - .16 * u + (.05 if int(u * 10) % 2 else 0)
            return Vector((x * d, .735 - .10 * u * u - low * t, lerp(-.185, -.02, u ** 1.5) - .20 * t - fold))
        grid = [[at(i / 10, j / 9) for j in range(10)] for i in range(11)]
        q.add(court.sheet(grid, .012), f.ramp([(-.85, "5468B8"), (-.35, "2A3262"), (.4, "161A30")]))
        for u in (0, 1):
            q.add(vm.tube([at(u, j / 9) for j in range(10)], .010, 5), SILVER)
        q.add(vm.tube([at(i / 10, 1) for i in range(11)], .009, 5), "C9D8FFg")
        for i in range(9):
            u, t = rnd.uniform(.12, .9), rnd.uniform(.25, .92)
            q.add(vm.ellipsoid(.009, .009, .009, 5, 3), "FFFFFFg", tr(*(at(u, t) + Vector((.004 * d, 0, -.010)))))
        # Spires on the shoulders.
        a = s.on("arm_l" if d > 0 else "arm_r")
        for i, (ln, x) in enumerate(((.24, .015), (.18, .062), (.12, .104))):
            a.add(f.hand(ln, .030 - .004 * i, .012, 1), SILVER, tr(x * d, .035 - .02 * i, -.01) @ rot(z=-8 * i * d) @ rot(y=70), flat=True)
    # A long tabard with the hour on it.
    a = s.on("_apron", court.legs(s.b, hold=.7))
    a.add(panel([(.075, .075, .085), (.090, -.30, .138), (.098, -.66, .156), (.0, -.80, .160)], .014, 6), f.ramp([(-.8, "39457A"), (-.4, "1C2140"), (.1, "10121E")]))
    a.add(f.numeral("XII", .110, .010, .15), "F4F8FFg", tr(0, -.36, .156) @ rot(x=5), flat=True)
    a.add(f.hand(.16, .020, .008, 0), SILVER, tr(0, -.62, .166) @ rot(x=4), flat=True)
    watch(s, SILVER, "0B0C14", "F4F8FFg")
