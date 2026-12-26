"""Forge God (Flagship): Crucible, from a smith to the mountain she made.

Leather Apron: a smith in a linen shirt, a long tan apron and a black iron
welding helmet, with a plain hammer and a hoop of hot horseshoes. Anvil Heart:
black iron plate with molten seams, an anvil for a chest and one on each
shoulder. Iron Mountain: slopes of black iron down to the floor, peaks for
shoulders and a crown, and a river of gold from her heart to the foot of it.
Her ladle still pours from the left hand in all three.
"""

import math
import random

import vm
from skinkit import Skin, turned
from skins import _engines as e
from skins._engines import metal, pick
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

GRILL, GOLD = "var:_grill_mat", "var:_ladle_mat"
CHEST = (0, .450, .230)     # where the pivot of her chest piece sits
BODY = k.Skin([(.73, .17, .125), (.67, .29, .175), (.58, .340, .215), (.46, .340, .232), (.30, .318, .226), (.15, .308, .230), (-.02, .275, .205)], 2.5)
IRON, IRON_LT = "2E2B2E", "6A6466"


def build(b, form):
    s = Skin(b, __file__, form)
    s.design["hide"] = ["_tongs"] if form == 3 else []
    off = list(range(2, 45)) + list(range(102, 111)) + list(range(134, 180)) + [133]
    off += pick(form, [47, 48, 60, 61] + list(range(62, 66)) + [99, 101, 130, 132], [101, 132, 62, 63, 64, 65, 51] + list(range(52, 62)), [51, 101, 132] + list(range(52, 66)) + [47, 48, 49, 50, 74, 83])
    s.body(drop=off)
    helmet(s, form)
    hammer(s, form)
    hoop(s, form)
    pick(form, apron, anvil, mountain)(s)


# ---------------------------------------------------------------- the head

def helmet(s, f):
    pen, top = s.on("head"), e.hung(s, "_crown", (0, .150, 0))
    rows = [(.255, .080, .085), (.225, .130, .140), (.150, .165, .178), (.060, .172, .188), (-.050, .160, .185), (-.110, .135, .160)]
    shell = k.Skin(rows, pick(f, 3.2, 2.6, 2.4))
    paint = pick(f, e.worn("2B2A2A", "4C4946", 9), e.worn(IRON, "3C3839", 9), e.worn("1C1B1D", "3A3739", 9))
    metal(pen, shell.mesh(26, cap0=.2, cap1=0), paint)
    pen.add(vm.lathe([(.150, -.150), (.165, -.070)], 20), "2A211C")
    if f == 1:
        # A welder's window: dark glass, one bright line in it, and a brass frame.
        out, back = shell.sheet(-44, 44, [.130, .080, .030], .006, .012, 9)
        pen.add(vm.merge(out, back), "120E0C")
        out, back = shell.sheet(-34, 34, [.094, .068], .010, .008, 9)
        pen.add(vm.merge(out, back), "core")
        edge = [shell.around(a, .134, .012)[0] for a in range(-46, 47, 11)] + [shell.around(a, .026, .012)[0] for a in range(46, -47, -11)]
        metal(pen, k.sweep(edge, (0, 1, 0), k.chamfered(.016, .016, .004), close=True), "D9A24A", ink=False)
        # Hinges, rivets and a leather cap over the crown.
        for q in (-1, 1):
            p, n = shell.around(84 * q, .090, .004)
            metal(pen, e.forward([(0, .0), (.040, .0), (.036, .022), (.020, .028), (0, .030)], 14), "D9A24A", k.place(p, n))
        metal(pen, e.rivets([shell.around(a, -.030, .003)[0] for a in range(-60, 61, 20)], .010), "8C8378", ink=False)
        cap = k.Skin([(.266, .070, .075), (.238, .134, .144), (.178, .172, .184), (.160, .176, .190)], 2.6)
        top.add(cap.mesh(24, cap0=.3, cap1=0), "9A5A2C")
        top.add(k.sweep([cap.around(a, .166, .002)[0] for a in range(0, 360, 15)], (0, 1, 0), k.chamfered(.024, .012, .003), close=True), "6A3C1C")
        for a in (0, 90, 180, 270):
            top.add(vm.tube([cap.around(a, y, .003)[0] for y in (.170, .205, .238, .262)], .005, 4), "E8C890n")
        return
    # A face cut in the iron: brow, cheeks, a burning slit.
    out, back = shell.sheet(-52, 52, [.104, .076, .048], .004, .012, 11)
    pen.add(vm.merge(out, back), "120E0C")
    out, back = shell.sheet(-46, 46, [.092, .062], .008, .008, 11)
    pen.add(vm.merge(out, back), "core")
    for q in (-1, 1):
        brow = [shell.around(a * q, y, .014)[0] for a, y in ((0, .098), (18, .108), (40, .128), (66, .150))]
        metal(pen, k.sweep(brow, (0, 1, 0), [k.chamfered(w, .030, .006) for w in (.030, .036, .040, .026)]), pick(f, 0, IRON_LT, "C98A2A"), flat=True)
        cheek = [shell.around(a * q, y, .010)[0] for a, y in ((64, .070), (46, .010), (26, -.050), (10, -.092))]
        metal(pen, k.sweep(cheek, (0, 1, 0), [k.chamfered(w, .024, .005) for w in (.020, .052, .054, .022)]), IRON_LT if f == 2 else "35322F", flat=True)
        for i in range(3):
            p, n = shell.around((12 + 11 * i) * q, -.020 - .008 * i, .006)
            pen.add(k.bar(.012, .048 - .008 * i, .008), GRILL, local=k.place(p, n))
    if f == 2:
        # A hammer's peen for a crest.
        ridge = [(.215, .045), (.190, .190), (.080, .275), (-.090, .285), (-.205, .200), (-.200, .080), (-.150, .170), (-.060, .240), (.070, .235), (.150, .170)]
        metal(top, vm.moved(vm.slab(ridge, .046, .008, 1), rot(y=-90)), IRON_LT, flat=True)
        top.add(k.sweep([(0, y + .008, z) for z, y in ridge[1:5]], (1, 0, 0), k.chamfered(.018, .014, .003)), GRILL, flat=True)
    else:
        # A crown of peaks, the tallest in front, gold running between them.
        for i, (a, h) in enumerate(((0, .200), (36, .145), (-36, .150), (74, .185), (-74, .175), (112, .120), (-112, .130), (150, .165), (-150, .155))):
            p, _ = shell.around(a, .165, -.020)
            peak(top, tr(*p) @ rot(y=a) @ rot(x=9), h, .075, i, .62)
        ring = [shell.around(a, .150, .008)[0] for a in range(0, 360, 15)]
        top.add(k.sweep(ring, (0, 1, 0), k.chamfered(.022, .014, .003), close=True), GOLD)


def peak(pen, m, h, r, seed, snow=2.0, dark="2A282D", light="7A7270", cap="FFD67A"):
    """A mountain top on +Y with snow above `snow` of its height."""
    dice = random.Random(seed * 7 + 1)
    pts, n = [(0, h, 0)], 6
    for j, (t, w) in enumerate(((0, 1.0), (.38, .60), (.72, .28))):
        for i in range(n):
            a = math.tau * (i + .5 * j) / n
            q = r * w * dice.uniform(.80, 1.18)
            pts.append((q * math.cos(a), h * t * dice.uniform(.92, 1.08), q * math.sin(a)))
    lo, hi, ice = e.rgb(dark), e.rgb(light), e.rgb(cap)

    def paint(co):
        t = co[1] / h
        c = e.blend(lo, hi, smoothstep(.0, .9, t) * .8 + .3 * e.noise(co, 14, seed) - .1)
        return e.blend(c, ice, smoothstep(snow - .04, snow + .04, t + .10 * math.sin(co[0] * 60 + co[2] * 50)))
    import bmesh
    bm = k.shard(pts, 0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True)
    pen.add(bm, paint, local=m, flat=True)


# ---------------------------------------------------------------- hammer and hoop

def hammer(s, f):
    pen = s.on("_hammer")
    pen.add(k.fist(1, .030), pick(f, "6A3C1C", IRON, IRON), local=rot(x=-90) @ scl(1.45, 1.45, 1.35))
    pen.add(vm.cylinder(.030, .027, .82, 8, .006), pick(f, e.worn("6B4526", "A9783F", 20), e.worn("1C1A1B", "3A3536", 20), e.worn("1C1A1B", "3A3536", 20)), local=tr(0, -.24, 0))
    for y in (-.20, -.13, .10, .17):
        pen.add(vm.torus(.031, .009, 10, 5), pick(f, "4A2A14", "8C5A22", "E0A63A"), local=tr(0, y, 0))
    metal(pen, vm.lathe([(.020, -.30), (.046, -.275), (.046, -.245), (.030, -.225)], 10), pick(f, "5A5652", "C98A2A", "F0BC4A"))
    y = .640
    if f == 1:
        # A plain cross-peen hammer.
        head = k.sweep([(x, y, 0) for x in (-.165, -.155, -.060, .060, .100, .200)], (0, 1, 0), [k.chamfered(a, c, q) for a, c, q in ((.110, .110, .024), (.130, .130, .026), (.110, .110, .024), (.110, .110, .024), (.108, .096, .02), (.108, .020, .004))])
        metal(pen, head, e.worn("4A4745", "8A847C", 8), flat=True)
        metal(pen, k.block(.080, .150, .080, .008), "35322F", tr(0, y, 0), flat=True)
        metal(pen, vm.cylinder(.026, .022, .020, 8), "B9B0A2", tr(0, y + .072, 0), ink=False)
        return
    w = pick(f, 0, .176, .190)
    head = k.sweep([(x, y + .02, 0) for x in (-.215, -.200, -.120, -.095, .095, .120, .200, .215)], (0, 1, 0), [k.chamfered(a, a, a * .16) for a in (w * .9, w * 1.12, w * 1.12, w * .92, w * .92, w * 1.12, w * 1.12, w * .9)])
    metal(pen, head, e.worn(IRON, IRON_LT, 8, 2) if f == 2 else e.worn("1B1A1D", "4A4544", 11, 3), flat=True)
    for x in (-1, 1):
        # Both faces are still hot from the last blow.
        pen.add(k.sweep([(.214 * x, y + .02, 0), (.224 * x, y + .02, 0)], (0, 1, 0), k.chamfered(w * .74, w * .74, .02)), GOLD, flat=True)
        for z in (-1, 1):
            d = w * .47 * z
            metal(pen, k.block(.030, w * 1.0, .014, .004), "C98A2A" if f == 2 else "F0BC4A", tr(.095 * x, y + .02, d), flat=True, ink=False)
    for z in (-1, 1):
        d = (w * .46 + .004) * z
        pen.add(e.f.crack([(-.070, y + .075, d), (-.030, y + .030, d), (-.045, y - .010, d), (.010, y - .030, d), (.060, y - .055, d)], .012, .35), GOLD)
        pen.add(e.f.crack([(-.030, y + .030, d), (.020, y + .050, d), (.065, y + .085, d)], .009, .35), GOLD)
    if f == 3:
        for i, (x, h) in enumerate(((-.150, .11), (-.050, .15), (.055, .12), (.150, .14))):
            peak(pen, tr(x, y + .10, 0), h, .062, 20 + i, .60)


def hoop(s, f):
    """What circles her: horseshoes, ingots, then small anvils on broken rock."""
    ring = s.on("_ring")
    for i in range(5):
        c = i * 72.0
        lo, hi = pick(f, (3, 69), (7, 65), (14, 58))
        pts, secs = [], []
        for j in range(12):
            a = math.radians(c + lerp(lo, hi, j / 11))
            w = pick(f, .013, .020, .016) + (.010 * math.sin(j * math.pi / 11) if f > 1 else 0)
            pts.append((math.cos(a) * .90, 0, math.sin(a) * .90))
            secs.append(k.chamfered(w * 2, w * 1.4, w * .4))
        metal(ring, k.sweep(pts, (0, 1, 0), secs), pick(f, e.worn("3A3735", "6E665C", 9), e.worn(IRON, IRON_LT, 9), e.worn("1B1A1D", "4A4544", 9)), flat=True)
        if f == 3:
            up = [Vector(p) + Vector((0, .018, 0)) for p in pts[1:-1]]
            ring.add(e.f.crack(up, .009, .3), GOLD)
        m = rot(y=-c) @ tr(.90, 0, 0) @ rot(y=90)
        if f == 1:
            shoe = [(.062 * math.sin(q), .070 * math.cos(q) + .010, 0) for q in [math.radians(d) for d in range(-142, 143, 26)]]
            ring.add(k.sweep(shoe, (0, 0, 1), k.chamfered(.018, .032, .004)), GOLD, local=m, flat=True)
        elif f == 2:
            ring.add(k.block(.150, .046, .066, .008, (.84, .74)), GOLD, local=m @ tr(0, .040, 0), flat=True)
            metal(ring, k.block(.110, .024, .084, .005), "C98A2A", m @ tr(0, .008, 0), flat=True, ink=False)
        else:
            anvil_shape(ring, m @ tr(0, .035, 0), .46, "3A3637", GOLD)


def anvil_shape(pen, m, size, color, hot=None, horn=1):
    """An anvil: waist, foot, a face with a square heel and a horn along +X."""
    m = m @ scl(size, size, size)
    if horn < 0:
        m = m @ rot(y=180)
    metal(pen, k.shard([(x * a, y, z * c) for a in (-1, 1) for c in (-1, 1) for x, y, z in ((.150, -.150, .105), (.140, -.105, .095), (.085, -.075, .060))], .006), color, m, flat=True)
    metal(pen, k.block(.150, .110, .100, .008), color, m @ tr(0, -.045, 0), flat=True)
    metal(pen, k.shard([(x, y, z * c) for c in (-1, 1) for x, y, z in ((-.200, .085, .078), (-.200, .035, .072), (-.080, -.010, .055), (.110, .085, .078), (.110, .010, .062))], .006), color, m, flat=True)
    metal(pen, vm.tube([(.095, .046, 0), (.170, .052, 0), (.240, .064, 0), (.300, .084, 0)], .05, 8, [.052, .043, .026, .006]), color, m)
    if hot:
        pen.add(k.block(.300, .014, .140, .004), hot, local=m @ tr(-.045, .088, 0), flat=True)


# ---------------------------------------------------------------- form 1

def apron(s):
    """The bib and straps over the shirt, tools in the pocket, a scarf."""
    pen = s.on("torso")
    tan, dark = "B8743A", "6A3C1C"
    ys = [.640, .560, .440, .320, .200]
    deg = [26, 38, 52, 60, 64]
    out, back = BODY.sheet([-d for d in deg], deg, ys, .020, .016, 11)
    pen.add(out, e.worn("9A5A2C", "C98648", 7, 1))
    pen.add(back, dark)
    for q in (-1, 1):
        edge = [BODY.around(d * q, y, .024)[0] for d, y in zip(deg, ys)]
        pen.add(vm.tube(edge, .008, 5), "F0D8A8n")
        front = [BODY.around(24 * q, .630, .028)[0], Vector((.150 * q, .715, .130)), Vector((.140 * q, .752, 0)), Vector((.110 * q, .700, -.160)), BODY.around(180 - 6 * q, .560, .024)[0], BODY.around(180 + 34 * q, .380, .024)[0], BODY.around(180 + 62 * q, .220, .022)[0]]
        nrm = [(0, .2, 1), (.1, 1, .5), (0, 1, 0), (0, .6, -1), (0, 0, -1), (-.4 * q, 0, -1), (-.8 * q, 0, -.6)]
        pen.add(vm.ribbon(front, nrm, .050, .014), dark)
        p, n = BODY.around(24 * q, .608, .030)
        metal(pen, e.forward([(0, .0), (.026, .0), (.024, .010), (.012, .014), (0, .014)], 12), "D9A24A", k.place(p, n), ink=False)
    pen.add(vm.tube([BODY.around(a, .640, .024)[0] for a in range(-26, 27, 13)], .009, 5), "F0D8A8n")
    # A pocket with a rule, tongs and chalk in it.
    p, n = BODY.around(0, .400, .034)
    m = k.place(p, n)
    pen = e.hung(s, "_chest", CHEST)
    pen.add(vm.slab(k.chamfered(.210, .130, .020), .026, .005, 1), "8F5228", local=m, flat=True)
    pen.add(k.bar(.026, .130, .012), "F0D67A", local=m @ tr(-.060, .080, 0), flat=True)
    metal(pen, k.bar(.016, .150, .012), "6E665C", m @ tr(.0, .085, 0) @ rot(z=6), flat=True)
    pen.add(vm.cylinder(.012, .012, .070, 8), "F4EEE0", local=m @ tr(.055, .055, 0))
    pen = s.on("torso")
    # A red cloth is too close to a team, so hers is mustard.
    ring = [(.205 * math.sin(a), .700 + .012 * math.sin(a * 3), .165 * math.cos(a)) for a in [math.tau * i / 18 for i in range(18)]]
    pen.add(k.sweep(ring, (0, 1, 0), k.chamfered(.070, .044, .016), close=True), e.worn("A8862A", "E2BE4E", 12))
    s.light("torso", (0, .480, -.262), .240)
    # Leather caps on the shoulders over a lit hoop.
    for q, arm in ((1, "arm_l"), (-1, "arm_r")):
        a = s.on("_rock_l" if q > 0 else "_rock_r")
        cap = k.Skin([(.175, .060, .075), (.140, .135, .150), (.070, .172, .185), (-.010, .176, .190)], 2.3)
        a.add(cap.mesh(20, cap0=.3, cap1=0), e.worn("7A4622", "A86A36", 9, 2), local=tr(.020 * q, 0, 0))
        for y in (.0, .080):
            a.add(k.sweep([cap.around(d, y, .003)[0] + Vector((.020 * q, 0, 0)) for d in range(0, 360, 20)], (0, 1, 0), k.chamfered(.020, .010, .003), close=True), dark)


# ---------------------------------------------------------------- form 2

def plates(pen, seed=0, seams=True):
    """Black iron over her chest and back, split by seams that never cooled."""
    for sheet, lift in (((-86, 86), .020), ((94, 266), .020)):
        out, back = BODY.sheet(sheet[0], sheet[1], [.655, .560, .440, .320, .215], lift, .020, 13)
        metal(pen, vm.merge(out, back), e.worn(IRON, "565053", 9, seed))
    if seams:
        rows = (((-62, .62), (-52, .54), (-58, .46), (-46, .38), (-52, .30), (-42, .23)), ((60, .62), (50, .55), (58, .45), (47, .36), (54, .29), (46, .23)),
                ((128, .62), (140, .52), (130, .42), (142, .33), (134, .24)), ((-128, .62), (-140, .52), (-130, .42), (-142, .33), (-134, .24)), ((180, .62), (173, .53), (184, .43), (176, .33), (182, .24)),
                ((90, .56), (90, .42), (90, .26)), ((-90, .56), (-90, .42), (-90, .26)), ((-52, .54), (-36, .56), (-26, .62)), ((50, .55), (36, .57), (26, .63)))
        for r in rows:
            pen.add(e.f.crack([BODY.around(d, y, .024)[0] for d, y in r], .013, .4), GRILL)


def anvil(s):
    pen = s.on("torso")
    plates(pen)
    chest = e.hung(s, "_chest", CHEST)
    anvil_shape(chest, tr(-.020, .440, .270) @ rot(x=6), 1.05, e.worn("8A8482", "C4BCB4", 8), GOLD)
    p = tr(-.020, .395, .345)
    chest.add(e.slab_star(4, .050, .018, .016), GOLD, local=p @ tr(0, .0, .005), flat=True)
    collar = [(.235 * math.sin(a), .690, .185 * math.cos(a)) for a in [math.tau * i / 20 for i in range(20)]]
    metal(pen, k.sweep(collar, (0, 1, 0), k.chamfered(.080, .040, .010), close=True), IRON_LT, flat=True)
    pen.add(k.sweep([(x * 1.09, y + .010, z * 1.10) for x, y, z in collar], (0, 1, 0), k.chamfered(.018, .010, .003), close=True), GRILL)
    s.light("torso", (0, .500, -.272), .260)
    # Shoulder anvils, their horns out.
    for q, arm in ((1, "arm_l"), (-1, "arm_r")):
        a = s.on("_rock_l" if q > 0 else "_rock_r")
        anvil_shape(a, tr(-.010 * q, .120, 0) @ scl(1, 1, 1.45), .92, e.worn("5E585A", "9A9292", 8, 3), GRILL, q)
        for z in (-.120, .120):
            metal(a, e.rivets([(.02 * q + x, -.015, z * 1.02) for x in (-.09, 0, .09)], .014), "C98A2A", ink=False)
    # Tassets: iron leaves round the hips with hot edges.
    legs = s.on("hips")
    for i, deg in enumerate((-58, -20, 20, 58, 104, 142, 180, 218, 256)):
        a = math.radians(deg)
        m = tr(.265 * math.sin(a), .110, .205 * math.cos(a)) @ rot(y=deg) @ rot(x=-13)
        ln = .400 if abs(deg) == 20 else .330
        leaf = [(-.080, 0), (.080, 0), (.092, -ln * .55), (.0, -ln), (-.092, -ln * .55)]
        metal(legs, vm.slab(leaf[::-1], .024, .006, 1), e.worn(IRON, "565053", 9, i), m, flat=True)
        legs.add(k.sweep([(x, y, .012) for x, y in ((.086, -ln * .55), (.0, -ln * .97), (-.086, -ln * .55))], (0, 0, 1), k.chamfered(.012, .014, .003)), GRILL, local=m, flat=True)
        metal(legs, k.bar(.016, ln * .7, .012), "C98A2A", m @ tr(0, -ln * .38, .014), flat=True, ink=False)


# ---------------------------------------------------------------- form 3

def slope(deg, t, lift=0.0):
    """A point of the mountain below her waist: t 0 at the belt, 1 at its foot."""
    a = math.radians(deg)
    y = lerp(.165, -.835, t)
    r = lerp(.300, .560, t ** .82) * (1 + .15 * math.sin(a * 7 + 1.2) * smoothstep(.05, .6, t) + .06 * math.sin(a * 13 + t * 9))
    r += .030 * math.sin(t * 17 + a * 3)
    return Vector((math.sin(a) * (r + lift), y, math.cos(a) * (r * lerp(.76, .92, t) + lift)))


RIVER = [(4, .02), (9, .12), (-3, .22), (-13, .32), (-4, .44), (11, .54), (17, .65), (6, .77), (-9, .88), (-6, 1.0)]


def mountain(s):
    import bmesh
    pen = s.on("hips")
    dice = random.Random(5)
    n, rows = 20, 7
    bm = bmesh.new()
    g = [[bm.verts.new(slope(360 * (i + .5 * (j % 2)) / n + dice.uniform(-5, 5), j / (rows - 1) + (dice.uniform(-.02, .02) if 0 < j < rows - 1 else 0))) for i in range(n)] for j in range(rows)]
    for j in range(rows - 1):
        for i in range(n):
            q = (i + 1) % n
            a, c, d, h = g[j][i], g[j][q], g[j + 1][q], g[j + 1][i]
            for tri in (((a, c, h), (c, d, h)) if j % 2 == 0 else ((a, c, d), (a, d, h))):
                bm.faces.new(tri)
    # Turned in at the foot, so nobody looks up into it.
    inner = [bm.verts.new((v.co.x * .86, v.co.y + .03, v.co.z * .86)) for v in g[-1]]
    for i in range(n):
        bm.faces.new((g[-1][i], g[-1][(i + 1) % n], inner[(i + 1) % n], inner[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.dot(Vector((f.calc_center_median().x, 0, f.calc_center_median().z))) for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    lo, hi, warm = e.rgb("2C2A2F"), e.rgb("8A8280"), e.rgb("B87A2A")

    def paint(co):
        r = math.hypot(co[0], co[2] / .84)
        t = (co[1] + .835) / 1.0
        up = smoothstep(-.05, .06, r - lerp(.560, .300, max(t, 0) ** .82))
        c = e.blend(lo, hi, .15 + .75 * up + .25 * (e.noise(co, 11, 2) - .5))
        near = 1 - smoothstep(.05, .20, min(abs(co[0] - slope(d, q).x) + abs(co[1] - slope(d, q).y) for d, q in RIVER)) if co[2] > 0 else 0
        return e.blend(c, warm, near * .6)
    pen.add(bm, paint, flat=True)
    river(pen, [slope(d, t, .012) for d, t in RIVER], [.036, .044, .048, .054, .062, .068, .076, .086, .100, .116])
    for path in (((60, .10), (66, .25), (58, .42), (70, .60), (62, .80), (68, .98)), ((-64, .14), (-58, .32), (-70, .50), (-60, .70), (-66, .96)), ((176, .08), (186, .26), (174, .46), (188, .68), (178, .98)), ((-13, .32), (-28, .42), (-34, .56), (-30, .70)), ((17, .65), (30, .74), (34, .88), (30, 1.0))):
        pen.add(e.f.crack([slope(d, t, .006) for d, t in path], .015, .4), GOLD)
    # Small things that say how big she is: pines, and a village with its lamps lit.
    for d, t, h in ((36, .46, .085), (43, .52, .070), (40, .60, .090), (-44, .30, .075), (-50, .37, .085), (-43, .84, .100), (-50, .78, .080), (84, .55, .085), (92, .62, .095), (-96, .56, .090), (-88, .64, .080), (128, .60, .095), (136, .68, .080), (-134, .62, .090)):
        leaves, trunk = e.pine(h * 1.6, h * .60)
        p = slope(d, t, -.012)
        pen.add(leaves, "5E9450", local=tr(*p), flat=True)
    for d, t in ((52, .74), (57, .79), (47, .80), (-30, .20), (-112, .78), (150, .82), (-152, .80)):
        p = slope(d, t, .004)
        m = tr(*p) @ rot(y=d)
        pen.add(k.block(.070, .056, .070, .004), "E6D9C0", local=m, flat=True)
        pen.add(vm.slab([(-.046, 0), (.046, 0), (0, .044)], .084, .002, 1), "A85A30", local=m @ tr(0, .028, 0), flat=True)
        pen.add(k.bar(.030, .030, .008), "FFD98Ag", local=m @ tr(0, 0, .036), flat=True)
    # Her team, a lit road round the mountain.
    for t in (.36,):
        pts = [slope(d, t + .02 * math.sin(math.radians(d) * 3), .016) for d in range(24, 337, 8)]
        pen.add(k.sweep(pts, (0, 1, 0), k.chamfered(.026, .018, .004)), "team")

    top = s.on("torso")
    out, back = BODY.sheet(0, 352, [.660, .590, .500, .400, .300, .200, .120], .022, .016, 23)
    bmesh.ops.triangulate(out, faces=out.faces)
    for v in out.verts:
        v.co += Vector((v.co.x, 0, v.co.z)).normalized() * .034 * (e.noise(v.co, 16, 4) - .3)
    top.add(out, e.worn("2C2A2F", "7E7674", 12, 6), flat=True)
    # The heart the river starts from.
    p, nrm = BODY.around(0, .500, .036)
    m = k.place(p, nrm)
    chest = e.hung(s, "_chest", CHEST)
    metal(chest, k.sweep([(.088 * math.sin(a), .100 * math.cos(a), 0) for a in [math.tau * i / 7 for i in range(7)]], (0, 0, 1), k.chamfered(.044, .046, .010), close=True), "35322F", m, flat=True)
    chest.add(vm.ellipsoid(.074, .086, .030, 14, 8), GOLD, local=m)
    river(top, [BODY.around(d, y, .040)[0] for d, y in ((0, .42), (-5, .35), (4, .27), (6, .19), (4, .12))], [.040, .030, .032, .032, .032])
    for r in (((14, .54), (26, .60), (38, .64)), ((-14, .54), (-28, .58), (-40, .65)), ((-60, .60), (-68, .48), (-58, .36), (-66, .22)), ((60, .60), (70, .46), (60, .34), (68, .20)), ((180, .62), (172, .50), (186, .38), (176, .22))):
        top.add(e.f.crack([BODY.around(d, y, .044)[0] for d, y in r], .013, .4), GOLD)
    s.light("torso", (0, .430, -.292), .240)
    # The ridge at her back: the seat the mountain made of itself.
    for i, (x, y, h, r) in enumerate(((0, .48, .47, .150), (-.170, .44, .42, .130), (.175, .44, .39, .130), (-.300, .40, .28, .105), (.300, .40, .30, .105))):
        peak(top, tr(x, y, -.300 + abs(x) * .2) @ rot(z=-x * 26), h, r, 40 + i, .66)
    for q, arm in ((1, "arm_l"), (-1, "arm_r")):
        a = s.on("_rock_l" if q > 0 else "_rock_r")
        for i, (x, y, z, h, r, lean) in enumerate(((.030, .02, .010, .300, .185, 8), (.110, .0, .080, .190, .120, 24), (.100, .0, -.090, .215, .125, 20), (-.070, .02, .090, .150, .100, -6))):
            peak(a, tr(x * q, y, z) @ rot(z=-lean * q), h, r, 60 + i + 10 * q, .62)
        a.add(e.f.crack([(.02 * q, .24, .085), (.05 * q, .17, .130), (.03 * q, .10, .165), (.07 * q, .03, .190)], .016, .4), GOLD)
        leaves, _ = e.pine(.075, .028)
        a.add(leaves, "5E9450", local=tr(.185 * q, .055, .040), flat=True)


def river(pen, pts, widths):
    """Molten gold down a slope, dark banks to both sides."""
    line = e.f.spline(pts, 4)
    n = len(line) - 1
    w = [widths[min(int(i / 4), len(widths) - 1)] for i in range(n + 1)]
    nrm = [Vector((p.x * .6, .25, max(p.z, .1))).normalized() for p in line]
    metal(pen, vm.ribbon([p - q * .004 for p, q in zip(line, nrm)], nrm, .1, .016, [a * 1.55 for a in w]), "8A5A22")
    pen.add(vm.ribbon([p + q * .010 for p, q in zip(line, nrm)], nrm, .1, .016, w), GOLD)
