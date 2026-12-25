"""Castle Gate (Deep Space): Cordon.

A walking gatehouse. The shield is a whole gate laid in stone: two brick towers,
an arch with a crest on its keystone, a parapet, and an iron portcullis over oak
planks, hung from its own pivot so it can slam. The helmet wears a tower with a
flag, the right shoulder carries a turret, and courses of stone cover the chest,
thighs and shins. The two torches on the gate burn for real
(visuals/skins/cordon_castle_gate.gd).
"""

import math
import random

import bmesh
import vm
from skinkit import Skin, rgb, turned
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import cordon as guard
from voyagers import o6kit as k

STONES = ("B4AFA2", "A5A094", "BEB9AC", "9B968B")
MORTAR = "6A665F"
IRON = "33343Bm"
RUST = "4C4240m"
OAK = ("7A4E2C", "6B4426", "855632")
GOLD = "E0AE45m"
RED = "9C2432"
dice = random.Random(7)


def stone():
    return dice.choice(STONES)


def arc_block(r0, r1, a0, a1, y0, y1, n=2, squash=1.0):
    """A stone of a round wall: from radius r0 to r1, between two angles (from
    the front, his left positive)."""
    bm = bmesh.new()
    rows = []
    for i in range(n + 1):
        a = math.radians(lerp(a0, a1, i / n))
        rows.append([bm.verts.new((r * math.sin(a), y, r * math.cos(a) * squash)) for r, y in ((r0, y0), (r1, y0), (r1, y1), (r0, y1))])
    for a, c in zip(rows, rows[1:]):
        for j in range(4):
            bm.faces.new((a[j], a[(j + 1) % 4], c[(j + 1) % 4], c[j]))
    bm.faces.new(rows[0])
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def tower(pen, r, ys, blocks, local=None, squash=1.0, deep=.045, merlons=7, high=.075, flare=.024):
    """A round tower: courses of stone round a mortar core, a stepped-out top
    and its merlons."""
    local = local if local is not None else tr()
    top = ys[-1]
    pen.add(vm.moved(turned([(r - deep, ys[0]), (r - .008, ys[0]), (r - .008, top), (r - deep, top)], 18), vm.scl(1, 1, squash)), MORTAR, local)
    for j, (y0, y1) in enumerate(zip(ys, ys[1:])):
        step = 360 / blocks
        for i in range(blocks):
            a = (i + .5 * (j % 2)) * step
            pen.add(arc_block(r - .02, r + dice.uniform(-.002, .004), a + 1.6, a + step - 1.6, y0 + .003, y1 - .003, squash=squash), stone(), local, flat=True)
    # Corbels, the walkway they carry, and the merlons on it.
    for i in range(merlons * 2):
        a = i * 180 / merlons
        pen.add(arc_block(r - .01, r + flare, a - 4, a + 4, top - .030, top + .002, 1, squash), MORTAR, local, flat=True)
    out = r + flare + .008
    pen.add(vm.moved(turned([(out - .055, top), (out, top), (out, top + .034), (out - .055, top + .034)], 20), vm.scl(1, 1, squash)), STONES[2], local, flat=True)
    pen.add(vm.moved(vm.lathe([(.001, top - .012), (out - .05, top - .012), (out - .05, top - .002), (.001, top - .002)], 14), vm.scl(1, 1, squash)), MORTAR, local)
    for i in range(merlons):
        a = i * 360 / merlons
        w = 360 / merlons * .29
        pen.add(arc_block(out - .055, out, a - w, a + w, top + .034, top + .034 + high, 2, squash), stone(), local, flat=True)
        pen.add(arc_block(out - .062, out + .007, a - w - 2, a + w + 2, top + .030 + high, top + .048 + high, 2, squash), STONES[2], local, flat=True)


def course(pen, skin, y0, y1, a0, a1, parts, shift, lift=.014, thick=.022):
    """Stones that lie on the body: one course between two angles."""
    edges = [a0] + [lerp(a0, a1, (i + shift) / parts) for i in range(parts + 1) if a0 + 3 < lerp(a0, a1, (i + shift) / parts) < a1 - 3] + [a1]
    for p, q in zip(edges, edges[1:]):
        out, back = skin.sheet(p + 1.2, q - 1.2, [y1 - .003, (y0 + y1) / 2, y0 + .003], lift + dice.uniform(0, .004), thick, 4)
        pen.add(out, stone(), flat=True)


# ------------------------------------------------------------------ the gate

def gate(s):
    pen = s.on("_shield")
    # The wall behind it all, and the two towers beside the door.
    for side in (-1, 1):
        pen.add(k.block(.128, 1.36, .070, .006), MORTAR, tr(.268 * side, -.085, .020) @ rot(y=7 * side), flat=True)
        ys = [-.760 + i * .134 for i in range(11)]
        for j, (y0, y1) in enumerate(zip(ys, ys[1:])):
            m = tr(.268 * side, (y0 + y1) / 2, .040) @ rot(y=7 * side)
            if j % 2:
                pen.add(k.block(.146, .127, .076, .010), stone(), m, flat=True)
            else:
                cut = .018 * (1 if j % 4 else -1)
                pen.add(k.block(.070 + cut, .127, .076, .010), stone(), m @ tr(-.037 + cut / 2, 0, 0), flat=True)
                pen.add(k.block(.070 - cut, .127, .076, .010), stone(), m @ tr(.037 + cut / 2, 0, 0), flat=True)
    # Oak planks under the arch, strapped in iron.
    spring, r = .285, .200
    for i in range(6):
        x = -.167 + i * .0668
        top = spring + math.sqrt(max(r * r - (abs(x) - .02) ** 2, 0)) + .02
        pen.add(k.block(.063, top + .760, .034, .006), OAK[i % 3], tr(x, (top - .760) / 2, .022), flat=True)
    for y in (-.60, -.14, .235):
        pen.add(k.block(.400, .042, .010, .003), IRON, tr(0, y, .042), flat=True)
    # The arch, stone by stone, and the wall over it.
    wall = [(-.205, spring)] + [(-(r + .02) * math.cos(math.radians(a)), spring + (r + .02) * math.sin(math.radians(a))) for a in range(15, 166, 15)] + [(.205, spring), (.215, .640), (-.215, .640)]
    pen.add(vm.slab(wall, .050, .004, 1), MORTAR, tr(0, 0, .024), flat=True)
    for i in range(9):
        a0, a1 = i * 20 + 1.2, i * 20 + 18.8
        key = i == 4
        ring = [(q * math.cos(math.radians(a)), q * math.sin(math.radians(a))) for q, a in ((r - .008, a0), (r + (.105 if key else .070), a0), (r + (.105 if key else .070), a1), (r - .008, a1))]
        pen.add(vm.slab(ring, .080 + .020 * key, .007, 1), STONES[2] if key else stone(), tr(0, spring, .040), flat=True)
    crest = [(0, -.062), (.040, -.026), (.044, .040), (-.044, .040), (-.040, -.026)]
    pen.add(k.plate(crest, .016, .004), GOLD, tr(0, .535, .096), flat=True)
    pen.add(k.plate([(x * .74, y * .74) for x, y in crest], .020, .003), RED, tr(0, .535, .098), flat=True)
    # The parapet: corbels, a walkway with the team light under it, merlons.
    pen.add(k.block(.690, .064, .150, .010), STONES[0], tr(0, .688, .012), flat=True)
    for i in range(7):
        pen.add(k.block(.044, .050, .050, .008), stone(), tr(-.300 + i * .100, .636, .066), flat=True)
    pen.add(k.block(.600, .020, .014, .004), "team", tr(0, .690, .090), flat=True)
    for i in range(5):
        x = -.288 + i * .144
        pen.add(k.block(.094, .094, .118, .010), stone(), tr(x, .764, .012), flat=True)
        pen.add(k.block(.106, .022, .130, .006), STONES[2], tr(x, .818, .012), flat=True)
    pen.add(k.block(.660, .046, .110, .010), STONES[1], tr(0, -.782, .014), flat=True)
    # The back of the door: iron straps over the boards.
    for y in (.52, -.06, -.60):
        pen.add(k.block(.560, .050, .020, .004), IRON, tr(0, y, -.092), flat=True)
    # Torch brackets on the towers; the flames are real.
    for side in (-1, 1):
        m = tr(.272 * side, .165, .100)
        pen.add(k.block(.052, .090, .012, .004), IRON, m @ tr(0, -.040, -.018), flat=True)
        pen.add(vm.tube([(0, -.060, -.012), (0, -.066, .030), (0, -.030, .044)], .009, 5), IRON, m)
        pen.add(turned([(0, -.075), (.014, -.070), (.019, .010), (.034, .036), (.038, .066), (.028, .066), (.022, .040), (0, .036)], 9), OAK[1], m @ tr(0, 0, .044) @ rot(x=14))
        pen.add(vm.torus(.036, .007, 10, 4), IRON, m @ tr(0, 0, .044) @ rot(x=14) @ tr(0, .052, 0))
        pen.add(vm.ellipsoid(.026, .020, .026, 8, 5), "FFC668g", m @ tr(0, 0, .044) @ rot(x=14) @ tr(0, .064, 0))
    # The portcullis on its own pivot.
    bars = s.on("_gate", like="_shield")
    for i in range(5):
        x = -.150 + i * .075
        top = spring + math.sqrt(r * r - x * x) - .012
        bars.add(k.block(.026, top + .700, .026, .005), IRON, tr(x, (top - .700) / 2, .066), flat=True)
        bars.add(vm.moved(k.shard([(-.020, 0, -.016), (.020, 0, -.016), (.020, 0, .016), (-.020, 0, .016), (0, -.062, 0)], .003), tr(x, -.694, .066)), IRON, flat=True)
    for y in (-.560, -.375, -.190, -.005, .180, .345):
        wide = .388 if y < .3 else 2 * math.sqrt(r * r - (y - spring) ** 2) - .02
        bars.add(k.block(wide, .026, .022, .005), IRON, tr(0, y, .078), flat=True)
        for i in range(5):
            x = -.150 + i * .075
            if abs(x) < wide / 2 - .02:
                bars.add(vm.ellipsoid(.016, .016, .010, 5, 3), RUST, tr(x, y, .092))


# ------------------------------------------------------------------ the armor

def helmet(s):
    pen = s.on("head")
    tower(pen, .190, [.088, .148, .208], 9, squash=1.10, merlons=7, high=.060)
    pen.add(vm.moved(turned([(.150, .046), (.182, .060), (.198, .090), (.150, .096)], 18), vm.scl(1, 1, 1.10)), STONES[1])
    pen.add(vm.moved(vm.torus(.197, .0085, 24, 5), vm.scl(1, 1, 1.10)), "team", tr(0, .083, 0))
    # The flag on its pole: swallow-tailed, with a gold tower on it.
    pole = s.on("_flag", like="head")
    pole.add(vm.cylinder(.012, .009, .470, 7), OAK[1], tr(0, .190, -.05))
    pole.add(vm.ellipsoid(.022, .026, .022, 8, 6), GOLD, tr(0, .675, -.05))
    rows = []
    for i in range(10):
        u = i / 9
        sag = .040 * math.sin(u * 5.6) * (.4 + .6 * u)
        half = .098 - .012 * u
        notch = .085 * smoothstep(.72, 1, u)
        rows.append([Vector((.010 + (.335 - notch * (1 - abs(v))) * u, .548 - .035 * u + half * v, -.05 + sag)) for v in (-1, -.55, 0, .55, 1)])
    out, back = k.shell(rows, .008)
    pole.add(vm.merge(out, back), RED)
    shape = [(-.030, -.040), (.030, -.040), (.030, .020), (.038, .020), (.038, .045), (.020, .045), (.020, .032), (.009, .032), (.009, .045), (-.009, .045), (-.009, .032), (-.020, .032), (-.020, .045), (-.038, .045), (-.038, .020), (-.030, .020)]
    pole.add(vm.slab(shape, .030, .001, 1), GOLD, tr(.110, .535, -.028) @ rot(y=8), flat=True)


def body(s, b):
    pen = s.on("torso")
    # Courses of stone over the chest and back.
    ys = [.705, .640, .568, .496, .424, .360]
    wide = [40, 56, 64, 64, 58]
    for turn in (0, 180):
        for j in range(5):
            course(pen, guard.BODY, ys[j + 1], ys[j], turn - wide[j], turn + wide[j], 4 if j else 2, .5 * (j % 2), .020, .026)
    # A turret on the right shoulder.
    tower(pen, .158, [.655, .728, .801, .874], 8, tr(-.352, 0, 0), merlons=6, high=.060, flare=.022)
    pen.add(turned([(.100, .600), (.140, .626), (.166, .660), (.110, .668)], 18), STONES[1], tr(-.352, 0, 0))
    pen.add(vm.torus(.165, .0085, 22, 5), "team", tr(-.352, .652, 0))
    slot = [(-.007, -.040), (.007, -.040), (.007, .040), (-.007, .040)]
    for a in (0, -70, 70, 180):
        q = tr(-.352, .775, 0) @ rot(y=a) @ tr(0, 0, .160)
        pen.add(vm.slab(slot, .010, .001, 1), "tint", q, flat=True, ao=False)
        pen.add(k.bar(.040, .013, .010), "tint", q, flat=True, ao=False)
    # The gate's chain, worn from the turret to the left hip.
    n = 15
    for i in range(n):
        t = i / (n - 1)
        p, d = guard.BODY.around(lerp(-34, 80, t), lerp(.672, .200, t), .050)
        pen.add(vm.moved(vm.torus(.030, .0085, 9, 4), vm.scl(1.25, 1, .85)), IRON, k.place(p, d) @ rot(z=-48) @ rot(x=90 if i % 2 else 25))
    # A stone keep on the back in place of the generator's plain case.
    for i, y in enumerate((.44, .515, .59)):
        for x in ((-.055, .055) if i % 2 else (-.088, 0, .088)):
            if i == 1 or abs(x) > .06:
                pen.add(k.block(.080 if i % 2 == 0 else .070, .066, .050, .008), stone(), tr(x * (1.6 if i == 1 else 1.0), y, -.236), flat=True)


def limbs(s):
    thigh = k.Skin([(-.02, .102, .112), (-.20, .100, .108), (-.42, .086, .094)], 2.2)
    shin = k.Skin([(-.55, .086, .092), (-.68, .092, .098), (-.90, .086, .092)], 2.2)
    for name in ("leg_l", "leg_r"):
        pen = s.on(name)
        for j, (y0, y1) in enumerate(((-.175, -.100), (-.250, -.175), (-.325, -.250), (-.400, -.325))):
            course(pen, thigh, y0, y1, -72, 72, 2, .5 * (j % 2), .010, .020)
        for j, (y0, y1) in enumerate(((-.660, -.590), (-.730, -.660), (-.800, -.730), (-.865, -.800))):
            course(pen, shin, y0, y1, -78, 78, 2, .5 * (j % 2), .012, .022)
        # A little battlement over the knee.
        pen.add(k.block(.150, .050, .050, .008), STONES[0], tr(0, -.545, .105), flat=True)
        for x in (-.052, 0, .052):
            pen.add(k.block(.034, .036, .044, .006), STONES[2], tr(x, -.505, .107), flat=True)
    cuff = k.Skin([(-.36, .080, .084), (-.55, .068, .072)], 2.2)
    pen = s.on("arm_r")
    for j, (y0, y1) in enumerate(((-.430, -.375), (-.488, -.432), (-.545, -.490))):
        course(pen, cuff, y0, y1, -178, 178, 4, .5 * (j % 2), .010, .018)
    pen = s.on("_fore_l")
    cuff = k.Skin([(-.07, .080, .084), (-.26, .068, .072)], 2.2)
    for j, (y0, y1) in enumerate(((-.140, -.085), (-.198, -.142), (-.255, -.200))):
        course(pen, cuff, y0, y1, -178, 178, 4, .5 * (j % 2), .010, .018)


def build(b):
    s = Skin(b, __file__)
    # Off: the cordon tape, plates that stone replaces, the crest fin, the
    # door panels of the shield, and the small lines nobody sees under them.
    off = [2, 3, 4, 19, 20, 21] + list(range(22, 74)) + [74] + list(range(100, 111)) + [111, 112, 113, 114]
    off += list(range(118, 123)) + list(range(126, 131)) + [143, 144, 145, 148, 149, 150, 157, 158, 159, 162, 163, 164]
    off += list(range(171, 189)) + list(range(198, 202)) + list(range(206, 213)) + [218, 219, 235, 236]
    off += list(range(242, 292)) + list(range(293, 298))
    red, oak = rgb(RED), rgb("6B4426")

    def change(p):
        if p["i"] in (115, 123):
            p["color"] = lambda co: red
        elif p["i"] in (117, 125):
            p["color"] = lambda co: rgb("E0AE45")
        elif p["i"] == 240:
            p["color"] = lambda co: oak
    s.body(drop=off, change=change)
    gate(s)
    helmet(s)
    body(s, b)
    limbs(s)
