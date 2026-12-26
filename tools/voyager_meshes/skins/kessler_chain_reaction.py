"""Chain Reaction (Flagship): Kessler, and what one loose bolt led to.

Form 1, One Satellite: a clean white suit with gold foil, solar panels on her
back and one tidy satellite on her orbit.
Form 2, Bright Scrap: the suit is patched out of torn plates, copper light in
the seams, and her orbit is full of bright scrap.
Form 3, Ring City: a night-dark suit with lit windows, spires on the helmet,
and round her the ruins of a ring city in seven pieces (_scraps).
The bolt is there in every form (_bolt).
"""

import math

import bmesh
import numpy as np
import skinkit
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins import _orbits as o

WHITE, FOG, GOLD, CELL = "F3F1EA", "B9BEC8", "E9AE3C", "22408C"
STEEL, IRON, COPPER, SPARK = "B9C0C8", "4A4E58", "D8783A", "FFB43C"
NIGHT, SLATE, EDGE, LAMP = "20274A", "444F80", "9FABD8", "FFC860"


def build(b, form):
    s = Skin(b, __file__, form)
    s.rng = np.random.default_rng(40 + form)
    base(s, form)
    (satellite_suit, scrap_suit, city_suit)[form - 1](s)
    pendant(s, form)
    (one_satellite, scrap_ring, ring_city)[form - 1](s)


# ------------------------------------------------------------------ her own suit

def base(s, form):
    drop = ["helmet", "scraps", "patch", "blanket", "hook", "pack"] + list(range(5, 15)) + list(range(130, 150))
    if form == 1:
        table = {"hull": WHITE, "paint2": GOLD + "m", "trim": "3C4356", "accent": GOLD + "m", "tint": GOLD + "g", "core": "FFE2A0g",
                 "B4BAC0": "DDE2E8m", "7C838C": "8D95A3m", "C0713C": GOLD + "m", "D3A85A": GOLD + "m", "D9D6CC": WHITE}
        rest = "3C4356"
    elif form == 2:
        table = {"hull": o.speckle("7D8590", "565D69", 7), "paint2": COPPER + "m", "trim": "2B2E38", "accent": COPPER + "m", "tint": SPARK + "g", "core": "FFD98Ag",
                 "B4BAC0": STEEL + "m", "7C838C": "6C737Em", "C0713C": COPPER + "m", "D3A85A": SPARK + "m", "D9D6CC": STEEL}
        rest = "2B2E38"
    else:
        table = {"hull": NIGHT, "paint2": SLATE + "m", "trim": "10131F", "accent": GOLD + "m", "tint": LAMP + "g", "core": "FFE9B4g",
                 "B4BAC0": EDGE + "m", "7C838C": SLATE + "m", "C0713C": GOLD + "m", "D3A85A": GOLD + "m", "D9D6CC": EDGE}
        rest = "10131F"
    s.body(drop=drop, change=o.dress(table, rest))


def windows(pen, rows, color=LAMP + "g", size=(.012, .016)):
    """Lit windows: (place on +Z faces) as one piece."""
    pen.add(vm.merge(*[vm.moved(o.pane(*size), m @ tr(0, 0, .0025)) for m in rows]), color)


def foil(s, node, d0, d1, rows, seed, color=GOLD + "m"):
    """Crinkled foil round her: flat facets."""
    r = np.random.default_rng(seed)
    bm = o.wrap(d0, d1, rows, .012, 12)
    for v in bm.verts:
        n = Vector((v.co.x, 0, v.co.z)).normalized()
        v.co += n * float(r.uniform(-.004, .010)) + Vector((0, float(r.uniform(-.006, .006)), 0))
    s.on(node).add(bm, color, flat=True)


def limbs(s, node, paint, edge, y=-.61, r=.082):
    """A shin guard with a bright rim, on a leg."""
    s.on(node).add(o.wrap(-100, 100, [(y + .125, r * .92, r), (y + .04, r * 1.04, r * 1.1), (y - .11, r * .84, r * .92)], .014, 8), paint)
    for yy, q in ((y + .127, .94), (y - .112, .87)):
        s.on(node).add(vm.tube([o.around(lerp(-100, 100, i / 10), r * q + .002, r * (q + .08) + .002, yy) for i in range(11)], .008, 5), edge)


def solar(m, w, h, cols, rows):
    """A panel in the XY plane: (frame, dark cells, light cells)."""
    frame = [vm.moved(k.block(w, h, .016, .004), m)]
    a, c = [], []
    for i in range(cols):
        for j in range(rows):
            p = m @ tr((i + .5) * w / cols - w / 2, (j + .5) * h / rows - h / 2, .0)
            (a if (i + j) % 2 else c).append(vm.moved(k.bar(w / cols * .86, h / rows * .86, .024), p))
    return vm.merge(*frame), vm.merge(*a), vm.merge(*c)


# ------------------------------------------------------------------ form 1

def satellite_suit(s):
    o.helmet(s, WHITE, ("5A3408", "FFC65A"), rim=GOLD + "m", seal="8D95A3")
    o.glints(s, "head", [(-24, 14, .012), (-31, 7, .006)], "FFF6DCg")
    # Ear pods and the stripe over the crown.
    for q in (1, -1):
        s.on("head").add(vm.moved(vm.cylinder(.050, .042, .035, 14, .008), tr(.186 * q, .015, 0) @ rot(z=-90 * q)), GOLD + "m")
    s.on("head").add(vm.tube([Vector((0, .015 + math.sin(a) * .190, math.cos(a) * .188)) for a in [math.radians(38 + 11 * i) for i in range(11)]], .014, 6), GOLD + "m")
    # The dish listens behind her.
    m = tr(0, .085, -.045) @ rot(x=-38)
    s.on("_dish").add(vm.tube([(0, .0, -.02), (0, .05, -.04)], .010, 6), "8D95A3m")
    bowl = [(.012, 0), (.055, .012), (.092, .038), (.112, .072), (.104, .072), (.084, .044), (.050, .022), (0, .012)]
    s.on("_dish").add(skinkit.turned(bowl, 18), WHITE, local=m)
    s.on("_dish").add(vm.tube([(0, .01, 0), (0, .085, 0)], .006, 5), GOLD + "m", local=m)
    s.on("_dish").add(vm.ellipsoid(.014, .014, .014, 8, 6), "FFD98Ag", local=m @ tr(0, .092, 0))
    # Foil over the chest and round the waist, a harness on top.
    foil(s, "torso", -72, 72, [(.555, .150, .132), (.47, .178, .150), (.38, .176, .148), (.29, .158, .134)], 3)
    s.on("torso").add(k.block(.150, .105, .030, .008), WHITE, local=tr(0, .485, .152), flat=True)
    s.on("torso").add(k.bar(.110, .060, .010), "1C2C5C", local=tr(0, .492, .168))
    s.on("torso").add(vm.merge(*[vm.moved(k.bar(.014, h, .012), tr(x, .468 + h / 2, .170)) for x, h in ((-.036, .020), (-.012, .034), (.012, .046), (.036, .028))]), "7FE3FFg")
    s.on("torso").add(o.wrap(-180, 180, [(.215, .148, .126), (.165, .150, .128)], .014, 20), WHITE)
    # Tidy shoulder caps.
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        s.on(name).add(vm.moved(o.wrap(-180, 180, [(.075, .020, .020), (.066, .060, .064), (.030, .088, .094), (-.030, .096, .102)], .014, 14), rot(z=-10 * q)), WHITE)
        s.on(name).add(vm.torus(.096, .009, 18, 5), GOLD + "m", local=rot(z=-10 * q) @ tr(0, -.032, 0) @ scl(1, 1, 1.05))
        s.on(name).add(vm.torus(.070, .012, 16, 5), "team", local=tr(0, -.095, 0))
    for name in ("leg_l", "leg_r"):
        limbs(s, name, WHITE, GOLD + "m")
    # A box of instruments on her back, a panel to each side.
    s.on("torso").add(k.block(.215, .250, .090, .012), GOLD + "m", local=tr(0, .42, -.175), flat=True)
    s.on("torso").add(k.block(.160, .060, .100, .010), WHITE, local=tr(0, .555, -.170), flat=True)
    s.light("torso", (0, .43, -.225), .13)
    for name, q in (("_panel_l", 1), ("_panel_r", -1)):
        m = rot(y=26 * q) @ tr(.175 * q, 0, 0) @ rot(z=-10 * q)
        frame, a, c = solar(m, .250, .200, 4, 3)
        p = s.on(name)
        p.add(vm.tube([(0, 0, 0), m @ Vector((-.12 * q, 0, 0))], .013, 6), "8D95A3m")
        p.add(frame, "DDE2E8m", flat=True)
        p.add(a, CELL + "m")
        p.add(c, "3560C0m")


def one_satellite(s):
    r = .56
    s.on("_ring").add(vm.torus(r, .0035, 64, 4), "8FE6FFa")
    p = s.on("_scraps[0]", like="_ring")
    m = o.on_ring(0, r, .02) @ rot(z=12)
    p.add(k.block(.082, .100, .082, .008), GOLD + "m", local=m, flat=True)
    p.add(k.block(.090, .018, .090, .004), WHITE, local=m @ tr(0, .052, 0), flat=True)
    p.add(k.block(.090, .018, .090, .004), WHITE, local=m @ tr(0, -.052, 0), flat=True)
    for q in (1, -1):
        w = m @ tr(.128 * q, 0, 0) @ rot(x=-25)
        frame, a, c = solar(w, .150, .080, 4, 2)
        p.add(vm.tube([m @ Vector((.03 * q, 0, 0)), m @ Vector((.06 * q, 0, 0))], .008, 5), "8D95A3m")
        p.add(frame, "DDE2E8m", flat=True)
        p.add(a, CELL + "m")
        p.add(c, "3560C0m")
    p.add(skinkit.turned([(.008, 0), (.030, .010), (.044, .030), (.038, .030), (.024, .014), (0, .008)], 12), WHITE, local=m @ tr(0, 0, .045) @ rot(x=90))
    p.add(vm.ellipsoid(.010, .010, .010, 8, 5), "7FE3FFg", local=m @ tr(0, .0, .085))
    p.add(vm.tube([(0, .055, 0), (0, .115, 0)], .004, 4), "DDE2E8m", local=m)
    p.add(vm.ellipsoid(.009, .009, .009, 6, 4), "7FE3FFg", local=m @ tr(0, .118, 0))


# ------------------------------------------------------------------ form 2

def torn(s, node, seed, w, h, color, local, like=None, bend=.0):
    """A torn piece of hull plate, its ribs and rivets on it."""
    r = np.random.default_rng(seed)
    n = 9
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        q = float(r.uniform(.72, 1.08))
        c, d = math.cos(a), math.sin(a)
        f = 1 / max(abs(c), abs(d))
        pts.append((c * f * w / 2 * q, d * f * h / 2 * q))
    bm = k.plate(pts, .014, .004)
    if bend:
        for v in bm.verts:
            v.co.z -= bend * (v.co.x * v.co.x + .4 * v.co.y * v.co.y)
    pen = s.on(node, like=like)
    pen.add(bm, color, local=local, flat=True)
    return pen


def scrap_suit(s):
    o.helmet(s, o.speckle("A2A9B3", "6D747F", 6, 2), ("2A1204", "7A3A0C"), rim=COPPER + "m", seal=IRON)
    o.visor_line(s, -40, 40, 3, SPARK + "g", w=.012, bow=7)
    o.visor_line(s, 8, 30, 20, SPARK + "g", w=.004, bow=-9)
    # Plates welded over the helmet.
    for i, (yaw, up, w, h, c) in enumerate(((-70, 40, .15, .12, COPPER + "m"), (62, 46, .13, .15, STEEL + "m"), (150, 25, .17, .14, IRON + "m"), (-150, 48, .15, .13, COPPER + "m"), (5, 72, .12, .15, STEEL + "m"))):
        a, e = math.radians(yaw), math.radians(up)
        d = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
        torn(s, "head", 20 + i, w, h, c, k.place(Vector((0, .015, 0)) + d * .196, d) @ rot(z=20 * i), bend=2.2)
    # A broken aerial, and light sparking off its end.
    s.on("_dish").add(vm.tube([(.07, -.01, .02), (.09, .08, .0), (.075, .13, -.02), (.11, .17, -.03)], .007, 5), STEEL + "m")
    s.on("_dish").add(vm.ellipsoid(.013, .013, .013, 8, 5), "FFD98Ag", local=tr(.11, .175, -.03))
    # Chest: overlapping plates, copper light between them.
    s.on("torso").add(o.wrap(-80, 80, [(.565, .140, .124), (.44, .170, .142), (.27, .150, .128)], .008, 10), SPARK + "g")
    spots = ((-46, .500, .14, .14, COPPER + "m", 8), (0, .525, .12, .11, STEEL + "m", -6), (44, .495, .14, .15, "7D8590", 12), (-22, .385, .14, .12, "7D8590", -14), (24, .370, .15, .13, COPPER + "m", 6), (62, .345, .12, .14, STEEL + "m", 0), (-62, .350, .12, .13, STEEL + "m", 10), (0, .270, .15, .09, IRON + "m", 4))
    for i, (d, y, w, h, c, z) in enumerate(spots):
        n = o.around(d, 1, 1, 0)
        torn(s, "torso", 50 + i, w, h, c, k.place(o.around(d, .176, .152, y), n) @ rot(z=z), bend=2.0)
    # Pauldrons: three torn plates each, the left one far bigger.
    for name, q, big in (("arm_l", 1, 1.25), ("arm_r", -1, .95)):
        s.on(name).add(vm.ellipsoid(.080 * big, .066 * big, .090 * big, 14, 8), IRON + "m", local=tr(.016 * q, .010, 0))
        for i, (dx, dy, tilt, w, h, c) in enumerate(((.045, .060, 58, .20, .19, COPPER + "m"), (.088, .018, 20, .20, .14, STEEL + "m"), (.092, -.050, 2, .18, .11, IRON + "m"))):
            m = tr(dx * q * big, dy * big, 0) @ rot(y=90 * q) @ rot(x=-tilt)
            torn(s, name, 80 + i * 3 + (q > 0), w * big, h * big, c, m, bend=2.4)
        s.on(name).add(vm.torus(.076, .013, 16, 5), "team", local=tr(0, -.115, 0))
        s.on(name).add(vm.torus(.088 * big, .009, 18, 5), SPARK + "g", local=tr(.022 * q, -.012, 0) @ rot(z=-14 * q))
        for i in range(3):      # rebar sticking out of it
            m = tr(.075 * q * big, .055 * big, -.05 + .05 * i) @ rot(z=-38 * q, x=-18 + 18 * i)
            s.on(name).add(vm.tube([(0, 0, 0), (0, .075 + .02 * (i % 2), 0)], .007, 5), "8A5A40m", local=m)
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        s.on(name).add(o.wrap(-95, 95, [(-.50, .070, .080), (-.60, .078, .088), (-.72, .066, .076)], .006, 8), SPARK + "g")
        for i, (d, y, w, h, c) in enumerate(((-30, -.55, .12, .13, STEEL + "m"), (34, -.60, .12, .17, COPPER + "m"), (-20, -.68, .13, .12, IRON + "m"))):
            torn(s, name, 110 + i, w, h, c, k.place(o.around(d * q, .084, .094, y), o.around(d * q, 1, 1, 0)), bend=3.0)
        torn(s, name, 118, .11, .10, COPPER + "m", tr(0, -.41, .100), bend=3.0)
        torn(s, name, 119, .14, .20, STEEL + "m", k.place(Vector((.086 * q, -.17, .015)), Vector((q, 0, .1))), bend=1.5)
    # On her back: an engine block out of something bigger, and a cloak of plates.
    s.on("torso").add(k.block(.230, .200, .080, .012), IRON + "m", local=tr(0, .50, -.165), flat=True)
    for name, q in (("_panel_l", 1), ("_panel_r", -1)):
        for i, (x, y, w, h, z, c) in enumerate(((.085, .07, .17, .20, -34, STEEL + "m"), (.135, -.015, .20, .13, -12, COPPER + "m"), (.10, -.10, .17, .12, 16, IRON + "m"))):
            torn(s, name, 130 + i + (q > 0) * 5, w, h, c, tr(x * q, y, -.03 - .012 * i) @ rot(y=24 * q, z=z * q))
        s.on(name).add(vm.tube([(0, 0, 0), (.10 * q, .03, -.02)], .016, 6), IRON + "m")
    plates = []
    for row in range(5):
        n = 3 + (row % 2)
        for i in range(n):
            x = (i - (n - 1) / 2) * (.112 + .010 * row)
            plates.append((x, -.055 - .125 * row, -.012 - .018 * row, row, i))
    for x, y, z, row, i in plates:
        c = (COPPER + "m", STEEL + "m", "7D8590", IRON + "m")[(row * 2 + i) % 4]
        torn(s, "_cape", 150 + row * 7 + i, .125, .150, c, tr(x, y, z - .008 * (i % 2)) @ rot(y=180, x=6))
    s.light("_cape", (0, -.235, -.062), .24, high=.032)
    s.on("_cape").add(vm.merge(*[vm.tube([(x, 0, .0), (x * 1.25, -.60, -.075)], .006, 4) for x in (-.13, 0, .13)]), IRON + "m")


def scrap(s, i, node, m, size):
    """One big piece of bright scrap: seven sorts."""
    p = s.on(node, like="_ring")
    glow = SPARK + "g"
    if i == 0:      # what is left of the satellite
        p.add(k.block(.085, .105, .085, .010), GOLD + "m", local=m, flat=True)
        frame, a, c = solar(m @ tr(.115, 0, 0) @ rot(x=-25, z=14), .110, .085, 3, 2)
        p.add(frame, STEEL + "m", flat=True)
        p.add(vm.merge(a, c), "3560C0m")
        p.add(k.block(.05, .06, .010, .003), glow, local=m @ tr(-.044, 0, 0) @ rot(y=90), flat=True)
    elif i == 1:    # a cog
        p.add(vm.moved(k.gear(.085, .045, 9, .030, .018), tr(0, 0, 0)), STEEL + "m", local=m, flat=True)
        p.add(vm.torus(.046, .010, 16, 5), glow, local=m @ rot(x=90))
    elif i == 2:    # a girder
        for x, y in ((-.022, -.022), (.022, -.022), (.022, .022), (-.022, .022)):
            p.add(k.bar(.012, .012, .200), COPPER + "m", local=m @ rot(y=70, x=20) @ tr(x, y, 0))
        p.add(vm.merge(*[vm.moved(k.bar(.008, .062, .008), rot(y=70, x=20) @ tr(0, 0, -.075 + .05 * j) @ rot(z=45 * (-1) ** j)) for j in range(4)]), glow, local=m)
    elif i == 3:    # a rocket's bell
        p.add(vm.lathe([(.030, .070), (.026, .035), (.050, -.010), (.078, -.065), (.070, -.065), (.040, -.010)], 14), IRON + "m", local=m @ rot(x=60, z=20))
        p.add(vm.torus(.074, .008, 18, 5), glow, local=m @ rot(x=60, z=20) @ tr(0, -.062, 0))
    elif i == 4:    # a tank
        p.add(vm.loft([(-.055, .045, .045, 2), (.055, .045, .045, 2)], 14, 1, 1), STEEL + "m", local=m @ rot(z=65))
        p.add(vm.torus(.047, .010, 16, 5), COPPER + "m", local=m @ rot(z=65) @ tr(0, .03, 0))
        p.add(vm.torus(.046, .008, 16, 5), glow, local=m @ rot(z=65) @ tr(0, -.02, 0))
    elif i == 5:    # a hatch
        p.add(vm.moved(vm.cylinder(.078, .078, .024, 12, .005), rot(x=80)), COPPER + "m", local=m, flat=True)
        p.add(vm.torus(.050, .008, 16, 5), glow, local=m @ rot(x=80) @ tr(0, .014, 0))
        p.add(k.block(.09, .014, .014, .003), STEEL + "m", local=m @ rot(x=-10, z=30) @ tr(0, 0, .02), flat=True)
    else:           # a piece of a window frame
        p.add(k.block(.150, .100, .016, .004), IRON + "m", local=m @ rot(x=25, z=-18), flat=True)
        p.add(vm.merge(vm.moved(k.bar(.056, .070, .022), tr(-.033, 0, 0)), vm.moved(k.bar(.056, .070, .022), tr(.033, 0, 0))), glow, local=m @ rot(x=25, z=-18))


def scrap_ring(s):
    r = .54
    for i in range(7):
        a = 360 / 7 * i
        m = o.on_ring(a, r + .02 * (-1) ** i, .05 * math.sin(math.radians(a) * 3)) @ rot(x=15 * i, z=30 * i) @ scl(1.12, 1.12, 1.12)
        scrap(s, i, "_scraps[%d]" % i, m, 1.0)
    # The swarm between: hundreds of small bright bits, more of them near the ring's middle line.
    bits = {STEEL + "m": [], COPPER + "m": [], "FFD98Ag": []}
    for i in range(150):
        a = float(s.rng.uniform(0, 360))
        q = float(s.rng.normal(0, .35))
        rr = r + .085 * q + float(s.rng.uniform(-.03, .03))
        size = float(s.rng.choice([.014, .019, .026, .036], p=[.35, .3, .22, .13]))
        c = list(bits)[int(s.rng.choice(3, p=[.42, .30, .28]))]
        m = tr(math.cos(math.radians(a)) * rr, float(s.rng.normal(0, .035)) + .03 * math.sin(math.radians(a) * 2), math.sin(math.radians(a)) * rr) @ rot(*[float(x) for x in s.rng.uniform(0, 360, 3)])
        bits[c].append(vm.moved(k.bar(size, size * .45, size * .8), m))
    for c, parts in bits.items():
        s.on("_ring").add(vm.merge(*parts), c + ("" if c.endswith("g") else "n"))


# ------------------------------------------------------------------ form 3

def tower(pen, m, w, h, d, lit, seed, tip=None, broken=False):
    """A building on +Y with lit windows on all four sides."""
    rnd = np.random.default_rng(seed)
    bm = k.block(1, 1, 1, .001)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        top = v.co.y > 0
        v.co = Vector((v.co.x * w * (.86 if top else 1), h if top else 0, v.co.z * d * (.86 if top else 1)))
        if top and broken:
            v.co.y -= h * float(rnd.uniform(.0, .45))
    pen.add(bm, (SLATE, "363F6A", "56629A")[seed % 3], local=m, flat=True)
    if tip:
        pen.add(vm.moved(o.spike(w * .16, tip, 4), tr(0, h * .98, 0)), EDGE + "m", local=m)
    for face in range(4):
        turn = rot(y=90 * face)
        wide, deep = (w, d) if face % 2 == 0 else (d, w)
        nx, ny = max(1, int(wide / .022)), max(1, int(h * (.5 if broken else .82) / .024))
        for i in range(nx):
            for j in range(ny):
                if rnd.random() < .62:
                    y = .016 + j * .024
                    lean = 1 - .14 * y / h
                    lit.append(m @ turn @ tr((i - (nx - 1) / 2) * .021 * lean, y, deep / 2 * lean + .0005))


def city_suit(s):
    o.helmet(s, NIGHT, ("0A0F22", "26335F"), rim=GOLD + "m", seal=SLATE)
    # The skyline on her visor, and the rest of the crown's lights.
    sky, x = [], -52
    for i, h in enumerate((.018, .034, .024, .050, .030, .062, .040, .070, .034, .056, .026, .044, .020)):
        a = math.radians(x + i * 8.6)
        for j in range(int(h / .012)):
            e = math.radians(-20 + j * 5.2)
            d = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
            sky.append(k.place(Vector((0, .011, -.003)) + d * .177, d))
    windows(s.on("head"), sky, LAMP + "g", (.013, .008))
    lit = []
    pen = s.on("_dish", like="head")
    for i, (yaw, up, w, h, tip) in enumerate(((0, 62, .040, .075, .10), (-34, 50, .034, .055, .06), (34, 50, .034, .060, .05), (-68, 40, .032, .040, .05), (68, 40, .032, .045, .07), (180, 60, .050, .070, .09), (-120, 45, .038, .045, .04), (120, 45, .038, .050, .05), (0, 88, .050, .075, .06))):
        a, e = math.radians(yaw), math.radians(up)
        d = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
        at = Vector((0, .015, 0)) + d * .176
        n = (d + Vector((0, 1.1, 0))).normalized()
        tower(pen, k.place(at, n) @ rot(x=90), w, h, w, lit, 3 + i, tip)
    windows(pen, lit, LAMP + "g", (.011, .012))
    s.on("head").add(o.arc(.190, 0, 360, .014, .020, 28), GOLD + "m", local=tr(0, .098, 0) @ scl(.90, 1, .90))
    # The breastplate: a gate with a clock-face of light behind it, decks on both sides.
    s.on("torso").add(o.wrap(-88, 88, [(.580, .134, .120), (.48, .176, .150), (.38, .172, .146), (.27, .150, .128)], .016, 12), SLATE)
    for y, r in ((.565, .146), (.425, .182), (.285, .160)):
        s.on("torso").add(vm.tube([o.around(lerp(-88, 88, i / 14), r, r * .85, y) for i in range(15)], .008, 5), GOLD + "m")
    rows = []
    for y, r, n in ((.535, .164, 9), (.500, .176, 11), (.465, .182, 11), (.385, .180, 11), (.350, .176, 11), (.315, .168, 9)):
        for i in range(n):
            d = lerp(-74, 74, i / (n - 1))
            if abs(d) < 26 and .33 < y < .50 or s.rng.random() < .2:
                continue
            rows.append(k.place(o.around(d, r, r * .85, y), o.around(d, 1, 1.15, 0)))
    windows(s.on("torso"), rows, LAMP + "g", (.015, .015))
    # Shoulders: two decks and a dock tower on each.
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        lit = []
        m = rot(z=-12 * q)
        s.on(name).add(vm.moved(o.wrap(-180, 180, [(.072, .030, .030), (.060, .090, .096), (.018, .112, .118), (-.030, .104, .110)], .014, 16), m), SLATE)
        s.on(name).add(vm.torus(.113, .008, 20, 5), GOLD + "m", local=m @ tr(0, .016, 0) @ scl(1, 1, 1.05))
        s.on(name).add(vm.torus(.086, .013, 18, 5), "team", local=tr(.002 * q, -.055, 0))
        lit += [m @ k.place(o.around(d, .110, .116, -.008), o.around(d, 1, 1, 0)) for d in range(0, 360, 22)]
        for i, (x, z, w, h, tip) in enumerate(((.045, .0, .050, .085, .07), (.030, .052, .036, .050, 0), (.034, -.054, .038, .060, .05), (.082, .022, .030, .035, 0))):
            tower(s.on(name), m @ tr(x * q, .052 - (x > .06) * .02, z), w, h, w, lit, 21 + i + (q > 0) * 4, tip, i == 1)
        windows(s.on(name), lit, LAMP + "g", (.011, .013))
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        limbs(s, name, SLATE, GOLD + "m")
        windows(s.on(name), [k.place(o.around(d, .087, .094, y), o.around(d, 1, 1, 0)) for y in (-.53, -.565, -.60, -.635, -.67) for d in (-56, -34, -12, 12, 34, 56) if s.rng.random() < .75], LAMP + "g", (.013, .013))
        s.on(name).add(o.wrap(lerp(20, 20, 0) * q, 150 * q, [(-.03, .092, .098), (-.16, .100, .106), (-.29, .086, .092)], .014, 7), SLATE)
        s.on(name).add(vm.tube([o.around(lerp(20, 150, i / 8) * q, .089, .095, -.292) for i in range(9)], .007, 5), GOLD + "m")
    # Behind her: a docking spine, and a cloak of night with the city's lights on it.
    s.on("torso").add(k.block(.190, .260, .080, .012), SLATE, local=tr(0, .47, -.165), flat=True)
    for name, q in (("_panel_l", 1), ("_panel_r", -1)):
        lit = []
        for i, (x, h, z, tip) in enumerate(((.045, .20, -10, .10), (.110, .15, -22, .08), (.165, .10, -36, .06))):
            tower(s.on(name), tr(x * q, -.04 - .02 * i, -.02) @ rot(z=z * q), .054, h, .050, lit, 41 + i, tip, i == 1)
        s.on(name).add(vm.tube([(0, -.03, 0), (.18 * q, -.07, -.02)], .020, 6), GOLD + "m")
        windows(s.on(name), lit, LAMP + "g", (.012, .013))
    size = (.34, .66, .92, .12)
    bm = skinkit.cloth(*size, nx=12, ny=9)
    for v in bm.verts:
        if v.co.y < -size[2] * .98:         # cut square, like a skyline
            v.co.y += .10 * (int(abs(v.co.x) * 41) % 3) / 2
    s.on("_cape").add(bm, o.upward(["3A4270", "20264A", "12152A"], -.9, .0))
    s.on("_cape").add(skinkit.cape_light(*size, t=.62), "team")
    rows = []
    for u in np.linspace(-.82, .82, 13):
        top = .72 + .10 * math.sin(u * 9) + .05 * math.sin(u * 23)
        for t in np.arange(top, .95, .036):
            if s.rng.random() < .7:
                rows.append(tr(*(skinkit.on_cape(*size, float(u), float(t)) + Vector((0, 0, -.018)))) @ rot(y=180))
    windows(s.on("_cape"), rows, LAMP + "g", (.013, .015))
    s.on("_cape").add(vm.tube([skinkit.on_cape(*size, u, .0) + Vector((0, .0, -.004)) for u in (-1, -.5, 0, .5, 1)], .016, 6), GOLD + "m")


def ring_city(s):
    """Seven pieces of a wheel: deck, rim, towers up and down, and torn ends."""
    r, n = .60, 7
    for i in range(n):
        node = "_scraps[%d]" % i
        p = s.on(node, like="_ring")
        rnd = np.random.default_rng(60 + i)
        a0, a1 = 360 / n * (i - .5) + (3 + 5 * (i % 3 == 0)), 360 / n * (i + .5) - (3 + 4 * (i % 2))
        lift = (-.012, .016, 0, -.02, .012, .02, -.008)[i]
        p.add(o.arc(r, a0, a1, .105, .022, 8, lift), SLATE, flat=False)
        p.add(o.arc(r + .056, a0 + 1, a1 - 1.5, .012, .040, 8, lift), GOLD + "m")
        p.add(o.arc(r - .056, a0 + 2, a1 - 1, .010, .030, 8, lift), EDGE + "m")
        p.add(o.arc(r, a0 + 4, a1 - 4, .040, .014, 8, lift - .018), LAMP + "g")
        lit = []
        for j in range(5):
            t = (j + .5) / 5
            a = lerp(a0 + 4, a1 - 4, t)
            tall = float(rnd.choice([.05, .075, .105, .15], p=[.2, .3, .3, .2]))
            m = o.on_ring(a, r + (.018 if j % 2 else -.016), lift + .010) @ rot(z=float(rnd.uniform(-7, 7)))
            tower(p, m, float(rnd.uniform(.034, .050)), tall, float(rnd.uniform(.034, .048)), lit, int(rnd.integers(1, 99)), tall * .6 if tall > .1 else 0, rnd.random() < .35)
            if j % 2 == 0:
                tower(p, o.on_ring(a, r, lift - .012) @ rot(z=180), .036, float(rnd.uniform(.03, .065)), .034, lit, int(rnd.integers(1, 99)), .03)
        windows(p, lit, LAMP + "g", (.011, .013))
        # Bent girders where the wheel tore.
        for end, way in ((a0, -1), (a1, 1)):
            for q in (-.03, .03):
                pts = [o.on_ring(end + way * d, r + q + float(rnd.uniform(-.01, .01)), lift + dy) @ Vector((0, 0, 0)) for d, dy in ((-1, 0), (2.0, .006), (4.2, float(rnd.uniform(-.02, .03))))]
                p.add(vm.tube(pts, .006, 4, [.007, .006, .003]), EDGE + "m")


# ------------------------------------------------------------------ the bolt

def pendant(s, form):
    size = (1.15, 1.25, 1.35)[form - 1]
    head, shaft = o.bolt(size)
    metal = ("DDE2E8m", "FFC06Am", "FFE2A0g")[form - 1]
    p = s.on("_bolt")
    p.add(head, metal, flat=True)
    p.add(shaft, metal)
    cord = [Vector((q * x, y, z)) for q, x, y, z in ((-1, .105, .235, -.075), (-1, .075, .160, -.020), (-1, .022, .075, .004), (1, .022, .075, .004), (1, .075, .160, -.020), (1, .105, .235, -.075))]
    s.on("_bolt").add(vm.tube(cord, .0055, 5), ("3C4356", IRON + "m", GOLD + "m")[form - 1])
