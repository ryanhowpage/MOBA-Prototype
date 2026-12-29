"""Long Winter (Flagship): Oort.

Trapper: a fur hat with ear flaps, a hide parka, snowshoes crossed on her back
and fresh snow on all of it. Icicle Crown: the parka has frozen pale and long
icicles stand up from her brow. Frost King: a midnight robe trimmed in ermine,
a crown of glowing ice, and five frozen comets on a ring round her hips. The
sealed helmet, the frost gauntlet and the team's lights are her own in every
form. The crown's spikes stand on _crest, so they jump when she casts.
"""

import math

import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins import _court as court
from skins import _ice as ice

COAT, FUR, HOSE, BOOT, STRAP, CUFF = (0, 76, 81, 97), (45, 59, 61, 75, 78, 79, 80, 90, 179), (1, 44, 60, 48, 64), (46, 62), (18, 24, 33, 38, 39, 41, 42, 57, 73, 83, 84, 99, 100, 91, 92, 93, 94), tuple(range(180, 192))


def build(b, form):
    s = Skin(b, __file__, form)
    looks = (dict(coat="9A5C30", fur="F6E8CC", hose="4A382E", boot="6B4326", strap="5A3820", cuff="E2CCA2"),
             dict(coat="9CC8E8", fur="F4FBFF", hose="3E6088", boot="6C98C0", strap="4C6C94", cuff="CDE8F8"),
             dict(coat="4C2C7E", fur="FBFAFF", hose="2C1C4E", boot="C8D8F0", strap="D8C070m", cuff="E4ECFA"))[form - 1]
    special = {}
    for ids, c in ((COAT, "coat"), (FUR, "fur"), (HOSE, "hose"), (BOOT, "boot"), (STRAP, "strap"), (CUFF, "cuff")):
        special.update({i: looks[c] for i in ids})
    if form == 3:
        special.update({i: "5A3A94" for i in (91, 92, 93, 94)})
    s.body(drop=["@_ring", "@_crest[0]", "@_crest[1]", "@_crest[2]", "@_crest[3]", 282, 281, 95] + ([] if form == 1 else [3, 8, 13, 18, 19, 20, 24, 25, 26, 38, 39, 41, 42]) + ([85, 101] if form != 2 else []) + ([86, 87, 88, 102, 103, 104, 105] if form == 1 else []), change=ice.recolor({}, special))
    (trapper, icicle, king)[form - 1](s)
    court.slim(b, (.80, .82, .62)[form - 1], 160)


def crown(s, spikes, ring=None):
    """Spikes [(angle, length, r, lean)] shared out over the four _crest pivots,
    front to back, so the crown moves in groups."""
    for deg, ln, r, lean, low, high in spikes:
        a = math.radians(deg)
        root = Vector((math.sin(a) * .180, .150 - .03 * (1 - math.cos(a)) * .5, math.cos(a) * .185 - .015))
        i = min(range(4), key=lambda q: abs(root.z - (.13 - .10 * q)))
        here = Vector((0, .16, .06 - .07 * i))
        out = Vector((math.sin(a) * lean, 1, math.cos(a) * lean))
        ice.crystal(s.on("_crest[%d]" % i), root - here, out, ln, r, low, high, 6, deg, .05)


# ------------------------------------------------------------------ form 1

def trapper(s):
    hide, dark, cream = "8A5230", "5A3820", "FFF2D8"
    h = s.on("head")
    # The hat: a crown of hide in a thick roll of fur, its front flap pinned up.
    h.add(vm.ellipsoid(.212, .170, .215, 20, 9), hide, tr(0, .115, -.02))
    roll = ice.oval(.105, .222, .225, 26, -.012)
    for y, ln, puff, c in ((.075, .085, .045, "D9BE92"), (.125, .090, .052, cream)):
        h.add(ice.fringe([Vector((p[0], y + (.045 if p[2] > .08 else 0), p[2])) for p in roll], ice.away, (0, -1, 0), ln, puff, True, .8, seed=int(y * 100)), c)
    flap = [Vector((x, .170 + .012 * math.cos(x * 9), .175 - 1.2 * x * x)) for x in [lerp(-.135, .135, i / 8) for i in range(9)]]
    h.add(ice.fringe(flap, (0, 0, 1), (0, 1, .12), .125, .05, False, .85, seed=3), "FFF6E4")
    h.add(vm.moved(vm.cylinder(.030, .030, .014, 12), rot(x=78)), "D9A441m", tr(0, .215, .232))
    # Ear flaps, their ties hanging loose.
    for name, q in (("_flap_l", 1), ("_flap_r", -1)):
        p = s.on(name)
        p.add(vm.ellipsoid(.030, .135, .090, 10, 7), hide, tr(.024 * q, -.10, -.015))
        for y, ln in ((-.10, .12), (-.02, .13)):
            p.add(ice.fringe([Vector((.040 * q, y, lerp(-.095, .075, i / 6))) for i in range(7)], (q, 0, 0), (0, -1, 0), ln, .03, False, .8, seed=int(9 - y * 50)), cream if y > -.05 else "E6CDA2")
        p.add(vm.tube([(.03 * q, -.20, .0), (.05 * q, -.27, .02), (.03 * q, -.34, .03)], .008, 5), dark)
        p.add(vm.ellipsoid(.018, .024, .018, 7, 5), "D9A441m", tr(.03 * q, -.35, .03))
    ice.snow(h, [((0, .275, -.02), (.135, .040, .140)), ((.07, .262, .03), (.075, .036, .070)), ((-.06, .262, -.06), (.080, .036, .080))], cols=16, rows=7)
    # Fresh snow on the shoulders and the boots.
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        ice.snow(s.on(name), [((.03 * q, .125, 0), (.105, .045, .110)), ((.075 * q, .090, .045), (.060, .045, .060)), ((.06 * q, .095, -.055), (.060, .045, .055))], cols=14, rows=7)
        s.on(name).add(ice.fringe(ice.oval(-.02, .135, .140, 18), ice.away, (0, -1, 0), .085, .03, True, .8), cream)
    for name in ("leg_l", "leg_r"):
        ice.snow(s.on(name), [((0, -.775, .13), (.095, .034, .085)), ((.02, -.765, .09), (.060, .034, .060))], cols=12, rows=6)
    # A short cape of pelts under the snowshoes.
    c = s.on("_cape")
    for j, (y, w, z, col) in enumerate(((-.36, .27, -.10, "B98A58"), (-.20, .25, -.085, "D9B482"), (-.04, .22, -.065, "F0DDB8"))):
        c.add(ice.fringe([Vector((lerp(-w, w, i / 12), y - .02 * math.cos(i * .52), z + .10 * (i / 6 - 1) ** 2)) for i in range(13)], (0, 0, -1), (0, -1, -.05), .21, .035, False, .82, seed=j + 4), col)
    # Snowshoes, crossed.
    p = s.on("_ring")
    for q in (1, -1):
        m = tr(.0, .03, -.125 - .028 * (q > 0)) @ rot(z=34 * q)
        line = [Vector((math.sin(t) * .115 * (1 - .32 * smoothstep(.0, -1, math.cos(t))), math.cos(t) * .30 + (.0), 0)) for t in [2 * math.pi * i / 20 for i in range(21)]]
        p.add(vm.tube(line, .015, 6), "D49A52", m)
        p.add(vm.tube([(0, -.29, 0), (0, -.42, 0)], .014, 5), "D49A52", m)
        web = [vm.tube([(-x, y, 0), (x, y, 0)], .006, 4) for y, x in ((.16, .092), (.05, .112), (-.06, .104), (-.17, .075))]
        web += [vm.tube([(x, -.17 if abs(x) > .04 else -.27, .002), (x * .8, .21, .002)], .005, 4) for x in (-.062, 0, .062)]
        p.add(vm.merge(*web), "F2E2C0", m)
        p.add(k.block(.19, .040, .014, .004), dark, m @ tr(0, .05, 0), flat=True)
    p.add(k.block(.115, .115, .020, .008), dark, tr(0, .03, -.175) @ rot(z=45), flat=True)
    s.light("_ring", (0, .03, -.190), .10, (0, 0, 45), .022)
    s.light("_ring", (0, .03, -.190), .10, (0, 0, -45), .022)


# ------------------------------------------------------------------ form 2

def icicle(s):
    low, high = "3E9AD8", "F0FBFF"
    h = s.on("head")
    # A frosted hood, a band of ice, and the crown standing on it.
    h.add(ice.fringe(ice.oval(.165, .205, .210, 24, -.01), ice.away, (0, -1, 0), .080, .03, True, .7), "F4FBFF")
    ice.snow(h, [((0, .185, -.03), (.165, .050, .165)), ((.05, .20, .02), (.08, .04, .08))], cols=16, rows=6)
    spikes = []
    for i in range(13):
        deg = 360 / 13 * i
        front = .5 + .5 * math.cos(math.radians(deg))
        tall = (.31 if i % 2 == 0 else .19) * lerp(.72, 1.0, front)
        spikes.append((deg, tall, .036 if i % 2 == 0 else .026, .20, low, high))
    crown(s, spikes)
    # Icicles from the brow, sleeves and hem; a mantle of them on the shoulders.
    ice.icicles(h, [(math.sin(math.radians(a)) * .208, .125, math.cos(math.radians(a)) * .212) for a in list(range(55, 306, 25))], .13, 7, .015)
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(name)
        for j, (deg, up, ln) in enumerate(((90, .9, .27), (35, .55, .20), (145, .55, .21), (90, .15, .17))):
            a = math.radians(deg)
            d = Vector((math.sin(a) * q, up, math.cos(a)))
            ice.crystal(p, Vector((.05 * q, .06, 0)) + d.normalized() * .035, d, ln, .042, low, high, 6, 20 * j, .06)
        ice.icicles(p, [(math.sin(math.radians(a)) * .135, -.02, math.cos(math.radians(a)) * .14) for a in range(0, 360, 36)], .15, 11 + q, .016)
    w = s.on("torso", court.legs(s.b))
    ice.icicles(w, [(math.sin(math.radians(a)) * .405, -.265, math.cos(math.radians(a)) * .325) for a in range(0, 360, 15)], .20, 5, .019)
    t = s.on("torso")
    # Frost over the coat's front, a snowflake for a buckle.
    t.add(ice.snowflake(.120, .013, .016), "F4FCFF", tr(0, .43, .262) @ rot(x=-3), flat=True)
    s.light("torso", (0, .43, .268), .07, (0, 180, 45), .07)
    for q in (1, -1):
        t.add(vm.tube([(.10 * q, .66, .20), (.17 * q, .50, .235), (.14 * q, .30, .25)], .012, 5, [.004, .012, .004]), "F4FCFF")
    # A cape of frozen fur in four rows.
    c = s.on("_cape")
    for j, (y, wd, z, col) in enumerate(((-.62, .33, -.16, "6FB4E2"), (-.42, .31, -.13, "9CD0F0"), (-.22, .28, -.10, "CDE9FA"), (-.03, .24, -.07, "F6FCFF"))):
        c.add(ice.fringe([Vector((lerp(-wd, wd, i / 14), y, z + .13 * (i / 7 - 1) ** 2)) for i in range(15)], (0, 0, -1), (0, -1, -.08), .26, .04, False, .7, seed=j + 14), col)
    # The tow ring is a great flake now.
    p = s.on("_ring")
    p.add(ice.snowflake(.30, .018, .020, ((.35, .30), (.60, .30), (.80, .16)), 6, 0), "D8F2FFg", tr(0, 0, -.165), flat=True)
    p.add(vm.moved(vm.torus(.150, .013, 24, 5), rot(x=90)), "E8F8FF", tr(0, 0, -.165))
    p.add(vm.moved(vm.torus(.085, .016, 20, 5), rot(x=90)), "team", tr(0, 0, -.178))


# ------------------------------------------------------------------ form 3

def king(s):
    low, high, gold = "3C6EE0", "EAF8FF", "E2C468m"
    h = s.on("head")
    # The crown: gothic points of ice with light in them, on a gold band.
    h.add(vm.lathe([(.195, .115), (.222, .120), (.226, .170), (.212, .180), (.190, .175)], 28, False, False), gold, scl(1, 1, 1.02) @ tr(0, 0, -.01))
    h.add(ice.fringe(ice.oval(.128, .218, .222, 26, -.012), ice.away, (0, -1, 0), .055, .025, True, .85), "FBFAFF")
    for i in range(10):
        a = math.radians(36 * i)
        h.add(vm.ellipsoid(.017, .022, .012, 7, 5), "8FE8FFg" if i % 2 == 0 else "C0A0FFg", tr(math.sin(a) * .228, .148, math.cos(a) * .232 - .012) @ rot(y=36 * i))
    spikes = []
    for i in range(10):
        deg = 36 * i
        f = .5 + .5 * math.cos(math.radians(deg))
        spikes.append((deg, (.30 if i % 2 == 0 else .185) * lerp(.85, 1.0, f), .046 if i % 2 == 0 else .032, .10, low, high))
    crown(s, spikes)
    for i in range(4):
        s.on("_crest[%d]" % i).add(k.crystal(.20 - .02 * i, .026, 5), "A8F0FFg", rot(x=-90) @ tr(0, 0, -.02), flat=True)
    # An ermine mantle over ice pauldrons.
    t = s.on("torso")
    rows = ((.60, .315, .245, .15, "E4E6F6"), (.68, .280, .225, .14, "F4F4FC"), (.75, .215, .195, .13, "FFFFFF"))
    for j, (y, rx, rz, ln, c) in enumerate(rows):
        t.add(ice.fringe(ice.oval(y, rx, rz, 28), ice.away, (0, -1, 0), ln, .045, True, .86, seed=j + 2), c)
    for j, (y, rx, rz) in enumerate(((.565, .350, .285), (.645, .322, .270))):
        for i in range(10):
            a = math.radians(36 * i + 18 * j)
            t.add(k.shard([(-.012, .02, 0), (.012, .02, 0), (0, -.035, .004), (0, .01, .012), (0, .01, -.008)], 0), "1C1838n", tr(math.sin(a) * rx, y, math.cos(a) * rz) @ rot(y=math.degrees(a)), flat=True)
    t.add(vm.ellipsoid(.045, .055, .022, 10, 6), "8FE8FFg", tr(0, .53, .285))
    t.add(vm.moved(vm.torus(.052, .012, 16, 5), rot(x=90) ), gold, tr(0, .53, .283) @ scl(1, 1.18, 1))
    for q in (1, -1):
        t.add(vm.tube([(.045 * q, .53, .285), (.15 * q, .56, .28), (.24 * q, .62, .23)], .011, 5), gold)
        t.add(vm.tube([(.10 * q, .44, .245), (.13 * q, .30, .25), (.10 * q, .10, .285), (.16 * q, -.10, .30)], .014, 5), gold)
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(name)
        for j, (deg, up, ln, r) in enumerate(((90, 1.0, .25, .050), (50, .7, .19, .040), (130, .7, .20, .040))):
            a = math.radians(deg)
            d = Vector((math.sin(a) * q, up, math.cos(a)))
            ice.crystal(p, Vector((.06 * q, .03, 0)) + d.normalized() * .05, d, ln, r, low, high, 6, 25 * j, .05)
        p.add(ice.fringe(ice.oval(-.30, .130, .135, 18), ice.away, (0, -1, 0), .075, .03, True, .85), "FBFAFF")
        p.add(vm.torus(.138, .013, 20, 5), gold, tr(0, -.27, 0))
    # The long cloak, its hem in ermine and its lining cold blue.
    cl = court.Cloak(top=.66, length=1.36, w0=.25, w1=.50, back=.20, sweep=.20, wrap=.16, folds=4, deep=.026)
    c = s.on("_cape", court.layered_cloak(s.b, "_cape", .85), like="torso")
    # Clear the parka as the torso twists on attack. Rotate every layer
    # around the shoulder seam, including the fringe and snowflakes.
    c.place = c.place @ tr(0, .66, -.20) @ rot(x=10) @ tr(0, -.66, .20)
    out, inn = cl.cloth(30, 9)
    c.add(out, ice.fade("8A56CC", "3C2468", -.70, .60))
    c.add(inn, "7FB8F0")
    c.add(cl.strip(.86, .885), gold)
    c.add(cl.strip(.60, .625, .80), "team")
    c.add(ice.fringe([Vector(p) + Vector((0, .05, 0)) for p in cl.edge(1.0, 30)], (0, 0, -1), (0, -1, 0), .13, .035, False, .86, seed=9), "FBFAFF")
    for i in range(8):
        v = cl.at((i + .5) / 4 - 1, .985, .035)
        c.add(k.shard([(-.012, .02, 0), (.012, .02, 0), (0, -.035, -.004), (0, .01, -.012), (0, .01, .008)], 0), "1C1838n", tr(*v), flat=True)
    # Snowflakes sewn in silver, and the great flake where the tow ring was.
    for u, t0, r in ((-.50, .40, .085), (.50, .40, .085), (-.36, .74, .095), (.36, .74, .095)):
        v = cl.at(u, t0, .020)
        c.add(ice.snowflake(r, .009, .008, ((.55, .34),), 6, 0), "DCEBFF", tr(*v) @ rot(y=180 - 16 * u), flat=True)
    p = s.on("_ring")
    p.add(ice.snowflake(.27, .017, .018, ((.35, .30), (.60, .30), (.80, .16)), 6, 0), "A8ECFFg", tr(0, -.03, -.135) @ rot(x=6), flat=True)
    p.add(vm.moved(vm.torus(.175, .014, 26, 5), rot(x=96)), gold, tr(0, -.03, -.135))
    p.add(vm.moved(vm.torus(.090, .017, 20, 5), rot(x=96)), "team", tr(0, -.03, -.150))
    # Five frozen comets in orbit round the hips.
    o = s.on("_belt")
    R = .64
    for i in range(5):
        a = math.radians(72 * i)
        at = Vector((math.sin(a) * R, .02 * math.cos(3 * a), math.cos(a) * R))
        ice.bright(o, vm.ellipsoid(.058, .052, .062, 7, 5), ice.fade("7FB4F0", "FFFFFF", -.05, .05), tr(*at) @ rot(y=50 * i, x=20), True)
        for j in range(3):
            d = Vector((math.sin(a + j * 2.1), .6 - .5 * j, math.cos(a + j * 2.1)))
            ice.crystal(o, at + d.normalized() * .035, d, .070, .018, "5AA8F0", "F4FCFF", 5)
        for j, (dr, dy, span, r) in enumerate(((0, 0, 46, .030), (.030, .022, 32, .015), (-.030, -.018, 36, .015))):
            pts = [Vector((math.sin(a - math.radians(span * t)) * (R + dr * t), at.y + dy * t, math.cos(a - math.radians(span * t)) * (R + dr * t))) for t in [n / 6 for n in range(7)]]
            o.add(vm.tube(pts, r, 5, [r * (1 - .95 * n / 6) for n in range(7)]), "8FDCFFg" if j == 0 else "D8F6FFg")
