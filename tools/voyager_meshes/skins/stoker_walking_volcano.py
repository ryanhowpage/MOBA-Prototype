"""Walking Volcano (Flagship): Stoker as an island that got to its feet.

Form 1, Cold Rock: gray basalt columns for armor, a closed stone helm, moss on
the shoulders and a sleeping stone cone for a furnace.
Form 2, First Cracks: the stone has split and shines orange in every crack, the
cone is open and the palms on one shoulder lean and smoke.
Form 3, Eruption: black glass over molten rock, a crater's rim for a crown, the
cone pouring light, and a tiny village with lit windows safe on one shoulder.
"""

import math

import vm
from skinkit import Skin
from skins import _burning as f
from skins import _fire_rock as r
from skins import _myths as my
from skins import _powder as p
from skins import _worlds as w
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.stoker import BODY

SLOT, FIRE, HOT = "var:_slot_mat", "var:_fire_mat", "var:_hot_mat"
LEGS, TRUNK, TOP = ["var:_lava[%d]" % i for i in range(3)]
THIGH = k.Skin([(.05, .124, .129), (-.08, .126, .131), (-.22, .116, .121), (-.34, .104, .108), (-.46, .098, .102), (-.54, .102, .106), (-.62, .096, .100), (-.76, .094, .098)], 2.2)
REACH = k.Skin([(.02, .100, .100), (-.08, .100, .102), (-.18, .092, .094), (-.27, .084, .086), (-.33, .078, .080)], 2)
FORE = k.Skin([(-.03, .086, .088), (-.105, .108, .110), (-.19, .088, .090), (-.262, .072, .074)], 2)
# low, high and edge tones of the stone in each form
TONES = {1: ("7A766F", "B8B1A5", "D8D0C0"), 2: ("4E4A48", "857E77", "A79C90"), 3: ("17141D", "4A4356", "7E738E")}
MOSS = r.mottled("6B6A34", "A09A4E", 40.0)


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = lambda q: q
    low, high, edge = TONES[form]
    under = {1: "4C4946", 2: "2C2927", 3: "17141B"}[form]
    table = {"hull": under, "trim": under, "accent": under, "B4602F": high, "7E4224": low, "5E6266": low, "2B2C2F": under, "565049": low, "7A4E2D": under, "43291A": under, "8A5730": low,
             "A06C3C": low, "B4BABF": high, "C99A4A": {1: "C9C2B4", 2: "D8B98A", 3: "E8C48A"}[form], "17171A": under, "25211E": under, "121110": under}
    drop = [*range(0, 24), *range(28, 44), 45, 46, *range(47, 74), *range(77, 89), 95, *range(98, 102), 104, *range(106, 116), *range(119, 131), 137, *range(140, 144), 146, *range(148, 174), *range(174, 210),
            212, *range(214, 216), 223, *range(225, 239)]
    if form == 1:
        drop += [*range(248, 254)]
    glow = {**{i: LEGS for i in (74, 116)}, **{i: TRUNK for i in (26, 91, 96, 133, 138)}}
    paint = f.repaint(table)

    def change(q):
        # Molten rock under the plates, once they have split.
        if form > 1 and q["i"] in glow:
            q["role"], q["color"], q["ao"] = glow[q["i"]], None, False
            return True
        return paint(q)
    s.body(drop=drop, change=change)
    trunk(s, form)
    limbs(s, form)
    helm(s, form)
    cone(s, form)
    shoulders(s, form)
    shovel(s, form)


# ------------------------------------------------------------------ stone

def stone(form, seed=0.0, size=9.0):
    low, high, edge = TONES[form]
    return my.rock(low, high, edge if form < 3 else None, size, seed)


def column(rad, high, form, i=0, **kw):
    """One basalt column, its flat top a little lighter."""
    low, top, edge = (r.rgb(q) for q in TONES[form])
    seed = i * 1.7

    def color(co):
        t = r.noise(co, 16, seed)
        c = r.blend(low, top, .25 + .6 * t)
        return r.blend(c, edge, .75 * smoothstep(high - rad * .22, high - rad * .05, co[1]))
    return p.prism(rad, high, 6 if i % 3 else 5, .92, .12 * math.sin(i * 2.1), i * .7, **kw), color


def plates(pen, form, skin, rings, n, seed, tall, wide, skip=None):
    """The split crust over a body: plates with gaps the fire shows through."""
    at = f.tube_of(rings, 360, 0)
    gap, thick, lift = {1: (.004, .016, .002), 2: (.008, .018, .003), 3: (.018, .024, .005)}[form]
    for i, (bm, _) in enumerate(f.crust(at, n, seed, wide, tall, gap, thick, lift, skip)):
        pen.add(bm, stone(form, i * .6 + seed, 11), flat=True)


def body_rings(skin, y0, y1):
    ys = [y for y, *_ in skin.rings if y1 < y < y0]
    return [(y, *skin.section(y)) for y in [y0, *ys, y1]]


# ------------------------------------------------------------------ trunk and limbs

def trunk(s, form):
    b = s.b
    waist = vm.split(b.bone("torso"), b.bone("hips"), .13, .20)
    pen = s.on("torso", weights=waist)
    plates(pen, form, BODY, body_rings(BODY, .72, .20), 30, 5, .56, 1.7)
    plates(pen, form, BODY, body_rings(BODY, .125, -.05), 13, 8, .20, 1.45)
    # The breastplate: hanging columns like an organ's pipes.
    tops = (.500, .560, .590, .575, .600, .580, .595, .555, .505)
    feet = (.395, .330, .300, .255, .235, .262, .292, .345, .400)
    chest = s.on("torso", weights=waist)
    for i in range(9):
        x = (i - 4) * .046
        q, n = BODY.on(x, (tops[i] + feet[i]) / 2, .012)
        bm, color = column(.029, tops[i] - feet[i], form, i)
        chest.add(bm, color, k.place(q, (n.x, 0, n.z)) @ tr(0, feet[i] - tops[i], 0) @ tr(0, (tops[i] - feet[i]) / 2, 0), flat=True)
        if form == 3 or form > 1 and i % 2:
            q, n = BODY.on(x + .023, (tops[i] + feet[i]) / 2, .024)
            chest.add(r.crack([(q.x, y, q.z) for y in (tops[i] - .02, q.y, feet[i] + .02)], .007 if form == 2 else .013), TRUNK)
    # Team light: a seam across the pipes, and one round the belt line behind.
    pts = [BODY.on(x, .425, .046)[0] for x in (-.165, -.11, -.055, 0, .055, .11, .165)]
    s.on("torso").add(k.sweep(pts, (0, 1, 0), k.chamfered(.026, .016, .004)), "team", flat=True)
    # Gorget: broken stones round the neck.
    for i in range(11):
        a = 2 * math.pi * i / 11
        pen.add(f.chunk(.058, i + 5, (1.1, .75, .9), 9), stone(form, i), tr(math.sin(a) * .175, .735 + .012 * math.sin(i * 2.3), .022 + math.cos(a) * .165) @ rot(y=i * 40), flat=True)
    # Belt of small columns laid side by side.
    for i in range(16):
        a = 360 * i / 16
        q, n = BODY.around(a, .150, .010)
        bm, color = column(.030, .085 + .02 * (i % 3 == 0), form, i + 20)
        pen.add(bm, color, k.place(q, (n.x, 0, n.z)) @ tr(0, -.045, 0), flat=True)


def limbs(s, form):
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        pen = s.on(name)
        plates(pen, form, THIGH, body_rings(THIGH, .03, -.74), 24, 11 + q, .78, .70)
        # Hanging columns over the thigh and up the shin, broken toes.
        for i, (d, top, foot, rad) in enumerate(((-34, -.03, -.27, .034), (-8, -.02, -.33, .036), (20, -.03, -.30, .036), (48, -.04, -.24, .034), (76, -.05, -.20, .032))):
            at, n = THIGH.around(d * q, (top + foot) / 2, .010)
            bm, color = column(rad, top - foot, form, i + 30)
            pen.add(bm, color, k.place(at, (n.x, 0, n.z)) @ tr(0, (foot - top) / 2, 0), flat=True)
            if form == 3 and i:
                g = [THIGH.around((d - 14) * q, y, .030)[0] for y in (top - .03, (top + foot) / 2, foot + .02)]
                pen.add(r.crack(g, .012), LEGS)
        for i, (d, top, rad) in enumerate(((-52, -.60, .030), (-26, -.54, .034), (2, -.50, .037), (30, -.545, .034), (56, -.61, .030))):
            at, n = THIGH.around(d * q, -.70, .012)
            bm, color = column(rad, top + .83, form, i + 40)
            pen.add(bm, color, k.place(at, (n.x, 0, n.z)) @ tr(0, -.13, 0), flat=True)
            if form == 3 and i:
                pen.add(r.crack([THIGH.around((d - 14) * q, y, .034)[0] for y in (top - .02, -.70, -.80)], .012), LEGS)
        for i, x in enumerate((-.054, .012, .070)):
            pen.add(f.chunk(.052, i + 50, (.9, .80, 1.15), 9), stone(form, i + 3), tr(x * q, -.838, .165 - abs(x) * .4), flat=True)
    for n_, q in (("l", 1), ("r", -1)):
        up, fore = s.on("_reach_" + n_), s.on("_fore_" + n_)
        plates(up, form, REACH, body_rings(REACH, -.02, -.31), 11, 21 + q, .30, .56)
        # Bracer: columns set round the forearm, longest outside.
        for i in range(8):
            a = 360 * i / 8
            at, n = FORE.around(a, -.150, .006)
            long = .165 + .030 * (i % 2)
            bm, color = column(.038, long, form, i + 60)
            fore.add(bm, color, k.place(at, (n.x, 0, n.z)) @ tr(0, -long / 2, 0) @ rot(x=6), flat=True)
        grip = s.on("_grip_" + n_)
        for i in range(3):
            grip.add(f.chunk(.030, i + 70, (1, .8, .7), 8), stone(form, i), tr(.022 * -q, .040 - .040 * i, .100), flat=True)


# ------------------------------------------------------------------ helm

def helm(s, form):
    pen = s.on("head")
    field = lambda q: k.su(k.su(k.ell(q, (0, .010, 0), (.168, .172, .184)), k.ell(q, (0, -.080, .040), (.140, .110, .150)), .04), k.ell(q, (0, .090, .070), (.140, .070, .120)), .03)
    pen.add(k.sculpt(field, (0, 0, 0), [22.5 * i for i in range(16)], [-74, -50, -28, -8, 12, 32, 52, 74], .5), stone(form, 2, 7), flat=True)
    # Brow ledge, the slot under it, and a beard of hanging columns.
    pen.add(my.crag(4, (.178, .040, .066), 18, .006), stone(form, 5), tr(0, .092, .142) @ rot(x=10), flat=True)
    pen.add(k.block(.220, .050, .040, .008), "16120F", tr(0, .036, .178), flat=True)
    pen.add(k.block(.182, .024, .030, .005), SLOT, tr(0, .036, .190), flat=True)
    for i in range(7):
        x = (i - 3) * .043
        long = .205 - .026 * abs(i - 3) - .012 * (i % 2)
        bm, color = column(.027, long, form, i + 80)
        pen.add(bm, color, tr(x, .006 - long, .176 - 2.6 * x * x) @ rot(x=-5), flat=True)
    for q in (-1, 1):
        pen.add(my.crag(9 + q, (.045, .080, .075), 14, .005), stone(form, 8), tr(.158 * q, .010, .010), flat=True)
    if form > 1:
        view = (0, .01, 0)
        for rows in (((-8, 48), (2, 62), (-14, 76)), ((30, 50), (52, 38), (64, 20), (84, 8)), ((-34, 48), (-58, 30), (-80, 32)), ((130, 40), (160, 20), (176, 34), (205, 10)), ((150, -14), (182, -6), (214, -24))):
            pen.add(r.crack([r.on_field(field, view, a, e, .001) for a, e in rows], .0085 if form == 2 else .012), TOP)
    if form == 1:
        for i, (yaw, e, z) in enumerate(((-60, 62, .050), (10, 78, .046), (120, 58, .044))):
            at = r.on_field(field, (0, .01, 0), yaw, e, -.004)
            pen.add(vm.ellipsoid(z, z * .34, z, 9, 5), MOSS, r.aim(at, at))
    if form < 3:
        return
    # The crown: a crater's rim of glass, hot inside.
    c = s.on("_crown")
    c.add(vm.torus(.142, .020, 24, 6), TOP, tr(0, .010, 0) @ scl(1, 1, 1.06))
    for i in range(13):
        a = 2 * math.pi * i / 13
        long = .125 + .040 * math.sin(i * 2.4) + (.035 if i in (0, 12, 1) else 0)
        d = Vector((math.sin(a) * .42, 1, math.cos(a) * .42))
        c.add(r.shard(long, .044, 5, waist=.25, seed=i), r.mottled("131117", "4C4456", 16, i), r.aim((math.sin(a) * .156, -.020, math.cos(a) * .166), d, math.degrees(a)), flat=True)


# ------------------------------------------------------------------ the cone

def cone(s, form):
    pen = s.on("_pack")
    y0, y1, n = -.320, .520, 18
    rings = []
    for j, t in enumerate((0, .10, .22, .36, .50, .64, .78, .90, 1.0)):
        rad = lerp(1.0, .37, t ** .82)
        row = []
        for i in range(n):
            a = 2 * math.pi * i / n
            saw = abs(((a * 6 / (2 * math.pi) + .08 * math.sin(4 * t)) % 1) * 2 - 1)
            q = rad * (1 - .15 * saw * (1 - .35 * t) + .035 * math.sin(3 * a + 5 * t))
            y = lerp(y0, y1, t) + (.018 * math.sin(3 * a + 1) if t == 1 else 0)
            row.append((math.sin(a) * .300 * q, y, .020 + math.cos(a) * .262 * q))
        rings.append(row)
    # The rim turns in and drops to the mouth.
    rings.append([(x * .66, y1 - .030, .020 + (z - .020) * .66) for x, _, z in rings[-1]])
    pen.add(my.skinned(rings), stone(form, 3, 8), flat=True)
    # Feet of columns round the base, and the straps' place taken by two ribs of rock.
    for i in range(9):
        a = math.radians(70 + 220 * i / 8)
        bm, color = column(.044, .150 + .055 * math.sin(i * 2.2) ** 2, form, i + 90)
        pen.add(bm, color, tr(math.sin(a) * .290, -.375, .020 + math.cos(a) * .255), flat=True)
    for q in (-1, 1):
        pen.add(vm.tube([(.13 * q, .235, .335), (.150 * q, .255, .235), (.140 * q, .200, .130)], .034, 6), TONES[form][0])
    # Team light: a band laid round the cone.
    m = tr(0, .285, .020) @ scl(1, 1, .875)
    pen.add(vm.torus(.186, .014, 26, 5), "team", m)
    # The hearth behind, and the slab that closes it.
    s.on("_fire").add(f.disc(.110, .012, 18), FIRE, tr(0, 0, -.082))
    for i in range(9):
        a = 2 * math.pi * i / 9
        pen.add(f.chunk(.044, i + 110, (1, 1, .9), 8), stone(form, i), tr(math.sin(a) * .128, math.cos(a) * .128, -.222), flat=True)
    door = s.on("_door")
    pen_m = tr(-.180, 0, -.050)
    if form == 1:
        door.add(my.crag(21, (.150, .150, .034), 18, .006), stone(form, 6), pen_m, flat=True)
    else:
        for i, (x, y, z) in enumerate(((-.050, .042, .062), (.048, .046, .058), (.0, -.050, .070))):
            door.add(my.crag(22 + i, (z, z * .82, .026), 14, .005), stone(form, i + 6), pen_m @ tr(x, y, 0), flat=True)
    mouth = s.on("_crater")
    lid = s.on("_lid")
    if form == 1:
        # Asleep: the lid sits in the mouth.
        lid.add(my.crag(31, (.106, .034, .094), 18, .006), stone(form, 9), tr(0, .002, .120), flat=True)
        for i, (x, y, z, q) in enumerate(((.10, .10, -.16, .060), (-.13, -.04, -.155, .066), (.02, .30, -.115, .044))):
            pen.add(vm.ellipsoid(q, q * .8, .016, 9, 5), MOSS, k.place((x, y, z), (x, .10, z)))
        return
    mouth.add(f.disc(.080, .012, 16), FIRE, tr(0, -.022, .020) @ rot(x=90))
    mouth.add(vm.torus(.082, .012, 18, 5), TOP, tr(0, -.010, .020))
    # Pushed off: the lid leans on the rim.
    lid.add(my.crag(31, (.086, .024, .080), 16, .005), stone(form, 9), tr(-.055, -.030, -.040) @ rot(x=-58, y=24), flat=True)

    def side(deg, t):
        a = math.radians(deg)
        rad = lerp(1.0, .37, t ** .82)
        saw = abs(((a * 6 / (2 * math.pi) + .08 * math.sin(4 * t)) % 1) * 2 - 1)
        q = rad * (1 - .15 * saw * (1 - .35 * t) + .035 * math.sin(3 * a + 5 * t)) + .012
        return (math.sin(a) * .300 * q, lerp(y0, y1, t), .020 + math.cos(a) * .262 * q)
    runs = ((200, 1.0, .62, 14), (150, .98, .56, -10), (236, .96, .44, 16), (112, .96, .50, 8)) if form == 2 else (
        (196, 1.0, .58, 10), (158, 1.0, .30, -12), (222, 1.0, .22, 14), (120, 1.0, .20, 10), (250, 1.0, .34, -10), (86, 1.0, .40, 8), (276, 1.0, .40, 6))
    for i, (d, t0, t1, bend) in enumerate(runs):
        pts = [side(d + bend * math.sin(j * 1.9 + i), lerp(t0, t1, j / 5)) for j in range(6)]
        z = .010 if form == 2 else .019
        pen.add(vm.tube([Vector(q) for q in pts], z, 6, [z * 1.3, z * 1.1, z, z * .95, z * .8, z * (.3 if form == 2 else 1.1)]), TOP)


# ------------------------------------------------------------------ shoulders

def palm(pen, at, h, bend, leaves, trunk="6B5540", seed=0):
    """A palm `h` tall on `at`, leaning along +X by `bend`."""
    pts = [(bend * h * (i / 5) ** 1.7, h * i / 5, 0) for i in range(6)]
    pen.add(vm.tube([Vector(q) for q in pts], h * .05, 6, [h * lerp(.062, .034, i / 5) * (1.15 if i % 2 else 1) for i in range(6)]), trunk, at)
    top = Vector(pts[-1])
    for i in range(7):
        a = 2 * math.pi * i / 7 + seed
        d = Vector((math.cos(a), 0, math.sin(a)))
        side = Vector((-d.z, 0, d.x))
        ln = h * (.52 + .08 * math.sin(i * 2.2))
        g = [top + d * (ln * t) + Vector((0, h * (.20 * math.sin(t * 2.4) - .30 * t * t), 0)) for t in (0, .25, .5, .75, 1)]
        my.plain(pen, vm.ribbon(g, [Vector((0, 1, 0))] * 5, h * .09, h * .014, [h * .02, h * .085, h * .095, h * .060, h * .008]), leaves, at)


def shoulders(s, form):
    for name, q in (("_rock_l", 1), ("_rock_r", -1)):
        pen = s.on(name)
        # A cluster of columns, tallest in the middle, over the team's rim.
        spots = [(0, 0)] + [(math.cos(a) * .070, math.sin(a) * .070) for a in [i * math.pi / 3 for i in range(6)]] + [(math.cos(a) * .118, math.sin(a) * .130) for a in [i * math.pi / 4.5 + .2 for i in range(9)]]
        flat = form == 3 and q > 0
        for i, (x, z) in enumerate(spots):
            if x * q < -.095:
                continue
            far = math.hypot(x, z)
            top = (.085 if flat else .115 - far * .45 + .026 * math.sin(i * 2.7 + q)) if far < .10 else (.050 if flat else .050 + .022 * math.sin(i * 1.9))
            bm, color = column(.041, top + .10, form, i + 120)
            pen.add(bm, color, tr(x + .014 * q, -.100 + (.03 if far < .10 else 0), z) @ rot(z=-far * 60 * (1 if x > 0 else -1) * .6), flat=True)
        if form == 1:
            for i, (x, y, z, w_) in enumerate(((.01 * q, .130, .0, .058), (.075 * q, .075, .055, .046), (.055 * q, .080, -.080, .050), (-.02 * q, .098, .075, .036))):
                pen.add(vm.ellipsoid(w_, w_ * .36, w_ * .9, 9, 5), MOSS, tr(x, y, z))
        if form == 2:
            for a in (10, 80, 160):
                e = math.radians(a)
                pen.add(vm.tube([(math.cos(e) * z * q, y, math.sin(e) * z - .02) for z, y in ((.05, .118), (.10, .070), (.135, .010), (.142, -.045))], .008, 5, [.003, .009, .009, .003]), TRUNK)
        if form == 3:
            for i in range(5):
                a = math.radians(-70 + 35 * i)
                pen.add(r.shard(.120, .040, 5, seed=i), r.mottled("131117", "4C4456", 16, i), r.aim((math.cos(a) * .115 * q, -.030, math.sin(a) * .125), (math.cos(a) * .9 * q, 1, math.sin(a) * .9), 30 * i), flat=True)
    if form > 1:
        pen = s.on("_palms")
        burnt = form == 3
        leaf = "4A3A34" if burnt else r.mottled("8A8A3C", "C2B455", 30.0)
        palm(pen, tr(.030, -.030, .025) @ rot(y=205, z=4), .270, .55, leaf, "3A2E28" if burnt else "6B5540", 0)
        palm(pen, tr(-.040, -.040, -.040) @ rot(y=160), .215, .75, leaf, "3A2E28" if burnt else "6B5540", 1)
        for x, z, h in ((.030, .025, .27), (-.040, -.040, .215)):
            pen.add(vm.torus(.022, .007, 8, 4), TRUNK, tr(x, -.018, z))
    if form == 3:
        # Safe on the left: a meadow, five houses and a lamp for each window.
        v = s.on("_village")
        v.add(vm.lathe([(.100, -.045), (.128, -.012), (.124, .004), (.0, .008)], 14, True, False), r.mottled("8A8A48", "B8AC62", 40.0), flat=True)
        v.add(vm.torus(.127, .008, 20, 4), "team", tr(0, -.014, 0))
        for i, (x, z, turn, w_) in enumerate(((.052, .050, 20, .052), (-.026, .074, -15, .046), (.076, -.026, 70, .046), (.0, -.004, 0, .060), (-.066, -.010, -60, .044), (.010, -.080, 160, .048))):
            w.cottage(v, tr(x, .004, z) @ rot(y=turn), w_, w_ * .72, w_ * .95, tile=("B8674A", "8A5A78", "A8763A")[i % 3], glass="FFC24Ag", chimney=i % 2 == 0)


# ------------------------------------------------------------------ the shovel

def shovel(s, form):
    pen = s.on("_shovel")
    low, high, edge = TONES[form]
    # The shaft is one long column, bound with vine where he holds it.
    pen.add(vm.moved(p.prism(.0235, 1.40, 6, .9), tr(0, -.74, 0)), stone(form, 4, 14), flat=True)
    for y0, h in ((-.50, .20), (.02, .25)):
        pts = [(math.cos(i * 1.05) * .024, y0 + h * i / 24, math.sin(i * 1.05) * .024) for i in range(25)]
        pen.add(vm.tube([Vector(q) for q in pts], .0075, 4), "7A6A3E" if form == 1 else "4A3A2C")
    pen.add(f.chunk(.052, 130, (1, .8, 1), 10), stone(form, 7), tr(0, -.735, 0), flat=True)
    # The blade: five columns side by side, broken off to a lip.
    for i in range(5):
        x = (i - 2) * .064
        y0, y1 = .640 + .022 * abs(i - 2), 1.075 - .030 * abs(i - 2) + .012 * (i % 2)
        bm, color = column(.041, y1 - y0, form, i + 140)
        pen.add(vm.moved(bm, scl(1, 1, .55)), color, tr(x, y0, .004 + .010 * abs(i - 2)), flat=True)
    pen.add(my.crag(41, (.175, .050, .042), 18, .005), stone(form, 11), tr(0, .640, -.004), flat=True)
    lip = s.on("_shovel_edge", like="_shovel")
    line = [(-.162, .880, .022), (-.164, .960, .022), (-.150, 1.020, .018), (-.080, 1.060, .008), (0, 1.092, .002), (.080, 1.060, .008), (.150, 1.020, .018), (.164, .960, .022), (.162, .880, .022)]
    lip.add(vm.tube([Vector(q) for q in line], .013, 6, [.004] + [.013] * 7 + [.004]), HOT)
    if form > 1:
        for x in (-.096, -.032, .032, .096):
            lip.add(vm.tube([Vector((x, y, .026)) for y in (1.03, .93, .80 + abs(x), .72 + abs(x))], .008, 5, [.010, .009, .007, .003]), HOT)
