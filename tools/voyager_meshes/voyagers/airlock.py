"""Airlock, Assassin (Kestrel): a tall station-security android built round a door.

Made by Opus 5.6 (Dec 2026): thin gloss-white armor over dark joints and a
ribbed spine, every plate edged in frosted light. A narrow wedge head with one
sensor slit. On its back turns a real pressure door: a bolted frame, eight
wedge panels that close like an iris, a hand wheel in the middle and four red
warning lights. A long vacuum blade runs along the outside of each forearm.
"""

import math

import vm
from vm import Matrix, Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.b11kit import BLACK, IRON, IRON_I, PAINT, PAINT_I, STEEL, STEEL_I, adder, bolts, flat, rolls, stripes

SHELL, SHELL_S, DARK, DARK_S, SLATE, SLATE_S = "hull+ink", "hull", "trim+ink", "trim", "paint2+ink", "paint2"
FROST, ALARM, SLIT = "var:_frost_mat", "var:_alarm_mat", "var:_slit_mat"
RED = "B5281E"
SIDE = Matrix(((0, 0, -1, 0), (0, 1, 0, 0), (1, 0, 0, 0), (0, 0, 0, 1)))  # an outline's x becomes +Z

CHEST = k.Skin([(.752, .070, .062), (.715, .150, .096), (.650, .186, .122), (.560, .186, .130), (.470, .158, .118), (.385, .118, .096)], 2.7)
PELVIS = k.Skin([(.185, .104, .086), (.130, .142, .106), (.040, .158, .116), (-.040, .142, .108), (-.100, .096, .082)], 2.7)
HEAD = k.Skin([(.200, .040, .064), (.175, .066, .096), (.110, .082, .116), (.040, .084, .120), (-.030, .076, .110), (-.090, .054, .082), (-.115, .040, .060)], 2.9)


# ------------------------------------------------------------------ head

def head(b, torso):
    h = b.bone("head")
    add = adder(b, h, "head")
    add(HEAD.mesh(26, cap0=.2, cap1=0), SHELL)
    # The faceplate: two long cheeks meeting in a keel, cut by the slit.
    for y0, y1, wide in ((.185, .098, 60), (.052, -.092, 62)):
        for s in (-1, 1):
            g = []
            for i in range(6):
                t = i / 5
                col = []
                for j in range(4):
                    y = lerp(y0, y1 - (.012 * t if y1 > 0 else -.030 * t), j / 3)
                    p, n = HEAD.around(s * lerp(1.5, wide, t), y, .012 + .014 * (1 - t) ** 2)
                    col.append(p)
                g.append(col)
            add(k.shell(g, .012)[0], SHELL_S if y1 > 0 else SLATE_S)
    out, _ = HEAD.sheet(-82, 82, [.100, .076, .052], .006, .008, 17)
    add(out, DARK_S)
    out, _ = HEAD.sheet(-70, 70, [.088, .076, .064], .012, .008, 17)
    add(out, SLIT, ao=False)
    # Jaw vents, side discs, and a sensor fin on the left.
    for s in (-1, 1):
        for i in range(3):
            p, n = HEAD.around(s * (22 + 11 * i), -.052 + .005 * i, .013)
            add(k.block(.008, .036, .010, .002), PAINT, k.place(p, n) @ rot(z=12 * s), flat=True, color=flat(BLACK))
        p, n = HEAD.around(92 * s, .040, -.004)
        f = k.place(p, n)
        add(vm.moved(vm.cylinder(.040, .034, .020, 14, .004), rot(x=90)), SLATE, f)
        add(vm.moved(vm.torus(.024, .004, 14, 4), rot(x=90)), FROST, f @ tr(0, 0, .020), ao=False)
    fin = [(-.030, -.010), (.030, -.010), (.012, .110), (-.010, .130)]
    add(vm.slab(fin, .012, .003, 1), PAINT_I, tr(.108, .070, -.020) @ rot(x=-14) @ SIDE, flat=True, color=flat(RED))
    # Crown seam and the team light down the back of the head.
    for d in (-32, 32):
        add(vm.tube([HEAD.around(180 + d, y, .002)[0] for y in (.180, .110, .040, -.030, -.080)], .0045, 4), DARK_S)
    g = [[HEAD.around(180 + d, y, .010)[0] for y in (.150, .095, .030, -.030)] for d in (-13, 0, 13)]
    add(k.shell(g, .010)[0], "team", ao=False)
    neck = [(-.090, .046, .046, 2)]
    for i in range(4):
        neck += [(-.105 - i * .022, .054, .054, 2), (-.116 - i * .022, .044, .044, 2)]
    b.add(vm.loft(neck, 14, cap0=None, cap1=None), DARK_S, vm.split(h, torso, -.130, .06), at="head")


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .27, .20)
    add = adder(b, torso, "torso")
    add(CHEST.mesh(28, cap0=.1, cap1=0), SHELL)
    # Two breastplates with a frosted seam between them and under them.
    for s in (-1, 1):
        g = []
        for i in range(8):
            t = i / 7
            g.append([CHEST.around(s * lerp(5.5, 68, t), lerp(.690 - .030 * t, .480 + .075 * t, j / 4), .016)[0] for j in range(5)])
        out, back = k.shell(g, .016)
        add(vm.merge(out, back), SHELL_S)
        edge = [Vector(c[-1]) for c in g]
        add(vm.tube(edge, .0055, 5), FROST, ao=False)
        for i in range(3):
            p, n = CHEST.around(s * (24 + 13 * i), .445 + .012 * i, .003)
            add(k.block(.026, .012, .012, .002), DARK_S, k.place(p, n) @ rot(z=16 * s), flat=True)
        p, n = CHEST.around(s * 50, .640, .018)
        add(k.block(.044, .016, .010, .002), PAINT, k.place(p, n), flat=True, color=flat(RED))
        # Collar bones.
        add(vm.tube([(.030 * s, .742, .070), (.090 * s, .735, .076), (.165 * s, .715, .050), (.200 * s, .690, .0)], .015, 6), SLATE)
    add(vm.tube([CHEST.on(0, y, .014)[0] for y in (.692, .620, .550, .478)], .0070, 5), FROST, ao=False)
    # A small pressure gauge on the seam.
    p, n = CHEST.on(0, .580, .016)
    f = k.place(p, n)
    add(vm.moved(vm.cylinder(.034, .034, .014, 8, .003), rot(x=90)), SLATE, f)
    add(vm.moved(vm.cylinder(.023, .023, .004, 14), rot(x=90)), SLIT, f @ tr(0, 0, .014), ao=False)
    add(k.bar(.005, .022, .004), PAINT, f @ rot(z=-40) @ tr(0, .006, .020), color=flat(RED))
    # The spine: dark bellows with two pistons, a team light at the waist.
    b.add(rolls([(.420, .088, .076, 2.2), (.300, .078, .068, 2.2), (.180, .092, .080, 2.2)], 6, .010, 18), DARK, waist, at="torso")
    for s in (-1, 1):
        b.add(vm.tube([(.082 * s, .420, .030), (.096 * s, .180, .034)], .013, 6), STEEL, waist, at="torso")
        b.add(vm.tube([(.082 * s, .420, .030), (.087 * s, .330, .031)], .019, 7), SLATE_S, waist, at="torso")
    b.add(PELVIS.mesh(24, cap0=0, cap1=.3), SLATE, hips, at="torso")
    b.add(vm.band(.140, .182, .150, .116, 2.6, .030, 26), "team", hips, at="torso", ao=False)
    b.add(vm.band(.182, .196, .146, .112, 2.6, .030, 26), DARK_S, hips, at="torso")
    b.add(k.shard(k.slate([(-.070, .070), (.070, .070), (.058, -.030), (0, -.130), (-.058, -.030)], .030, -.020), .006), SHELL, hips, at="torso", local=tr(0, .050, .112), flat=True)
    for s in (-1, 1):
        b.add(k.shard(k.slate([(-.072, .072), (.072, .072), (.060, -.060), (0, -.150), (-.060, -.060)], .028, -.018), .006), SHELL, hips, at="torso",
              local=tr(.158 * s, .040, 0) @ rot(y=90 * s) @ rot(x=-7), flat=True)
        b.add(k.bar(.060, .008, .006), FROST, hips, at="torso", local=tr(.188 * s, .070, 0) @ rot(y=90 * s), ao=False)
    # The arm that carries the door.
    add(k.block(.150, .240, .060, .010), DARK, tr(0, .520, -.112), flat=True)


# ------------------------------------------------------------------ the door

def door(b):
    d = b.bone("_ring")
    add = adder(b, d, "_ring")
    pt = lambda r, a, z=0.0: Vector((math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r, z))
    # The frame: a deep square ring, slate inside, white outside.
    n = 40
    circle = lambda r, z=0.0: [tuple(pt(r, 360 * i / n, z)) for i in range(n)]

    def hoop(r0, r1, z0, z1, c=.006):
        bm_pts = [(z0, r0 + c), (z0, r1 - c), (z0 + c, r1), (z1 - c, r1), (z1, r1 - c), (z1, r0 + c), (z1 - c, r0), (z0 + c, r0)]
        import bmesh
        bm = bmesh.new()
        loops = [[bm.verts.new(pt(r, 360 * i / n, z)) for z, r in bm_pts] for i in range(n)]
        for a, c_ in zip(loops, loops[1:] + loops[:1]):
            for i in range(len(bm_pts)):
                j = (i + 1) % len(bm_pts)
                bm.faces.new((a[i], a[j], c_[j], c_[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return bm
    add(hoop(.360, .428, -.040, .036), SHELL, flat=True)
    add(hoop(.338, .366, -.030, .028), SLATE, flat=True)
    add(vm.moved(vm.torus(.432, .0085, n, 5), rot(x=90)), FROST, ao=False)
    # Eight clamps round the frame, bolts between, and the red lights.
    for i in range(8):
        f = rot(z=-45 * i - 22.5) @ tr(0, .396, 0)
        lamp = i % 2 == 0
        add(k.block(.082, .086, .096, .010), SLATE, f, flat=True)
        if lamp:
            for z in (-1, 1):
                add(vm.moved(vm.ellipsoid(.026, .026, .018, 12, 6), tr(0, .004, .050 * z)), ALARM, f, ao=False)
                add(vm.moved(vm.torus(.030, .006, 12, 5), tr(0, .004, .048 * z) @ rot(x=90)), DARK_S, f)
        else:
            for z in (-1, 1):
                add(vm.moved(stripes(.066, .030, 5, .006), rot(y=0 if z > 0 else 180)), PAINT, f @ tr(0, .004, .050 * z), color=flat(RED))
    add(bolts([rot(z=-45 * i - q) @ tr(0, .396, z) @ rot(y=0 if z > 0 else 180) for i in range(8) for q in (-7, 7) for z in (.034, -.038)], .010, .009), STEEL)
    # The hub: a hand wheel behind, a cap in front, a team ring round it.
    add(vm.moved(vm.cylinder(.094, .094, .070, 20, .008), tr(0, 0, -.038) @ rot(x=90)), DARK)
    add(vm.moved(vm.torus(.084, .010, 24, 6), tr(0, 0, -.044) @ rot(x=90)), "team", ao=False)
    add(vm.moved(vm.cylinder(.020, .020, .050, 8), tr(0, 0, -.085) @ rot(x=90)), STEEL)
    add(vm.moved(vm.torus(.120, .014, 24, 7), tr(0, 0, -.092) @ rot(x=90)), PAINT_I, color=flat(RED))
    for i in range(3):
        add(vm.tube([pt(.010, 120 * i, -.090), pt(.118, 120 * i, -.092)], .009, 6), STEEL)
    add(vm.moved(vm.cylinder(.026, .022, .014, 8, .003), tr(0, 0, -.088) @ rot(x=-90)), STEEL)
    # The panels: wedges that slide outward along their own +Y.
    for i in range(8):
        name = f"_panels[{i}]"
        p = b.bone(name)
        wedge = [(-.036, .086), (.036, .086), (.132, .330), (.068, .348), (0, .354), (-.068, .348), (-.132, .330)]
        z = -.010 if i % 2 else .004
        b.add(vm.slab(wedge, .020, .004, 1), SHELL_S, p, at=name, local=tr(0, 0, z), flat=True)
        inner = [(-.022, .150), (.022, .150), (.072, .290), (-.072, .290)]
        b.add(vm.slab(inner, .032, .004, 1), SLATE_S, p, at=name, local=tr(0, 0, z), flat=True)
        for side in (-1, 1):
            b.add(vm.tube([(.031 * side, .092, z + .011 * side), (.127 * side, .328, z + .011 * side)], .0050, 4), FROST, p, at=name, ao=False)


# ------------------------------------------------------------------ limbs

def arm(b, name, s):
    upper, fore = b.arm(name, -.350)
    # Shoulder: a dark ball under a swept white shell.
    b.add(vm.ellipsoid(.062, .062, .062, 14, 9), DARK_S, upper, at=name)
    g = []
    for i in range(11):
        q = math.radians(lerp(-112, 112, i / 10))
        g.append([(s * (math.cos(q) * .092 * math.cos(math.radians(e)) + .004 + .014 * max(0, math.sin(math.radians(e)))), .012 + .104 * math.sin(math.radians(e)),
                   math.sin(q) * .098 * math.cos(math.radians(e))) for e in (84, 58, 30, 2, -24, -44)])
    out, inner = k.shell(g, .012)
    b.add(vm.merge(out, inner), SHELL, upper, at=name)
    b.add(vm.tube([c[-1] for c in g], .0070, 5), "team", upper, at=name, ao=False)
    b.add(k.block(.012, .052, .040, .004), PAINT, upper, at=name, local=tr(.103 * s, .022, 0) @ rot(z=6 * s), flat=True, color=flat(RED))
    # Upper arm: a rod in a slim shell; the elbow a disc.
    b.add(vm.loft([(-.040, .040, .042, 2), (-.350, .034, .036, 2)], 12, cap0=0, cap1=.3), DARK_S, vm.split(upper, fore, -.350, .06), at=name)
    b.add(vm.loft([(-.095, .046, .052, 2.6), (-.120, .054, .060, 2.6), (-.220, .052, .058, 2.6), (-.285, .042, .048, 2.6)], 16, cap0=0, cap1=0), SHELL, upper, at=name)
    b.add(vm.moved(vm.cylinder(.046, .046, .098, 14, .006), tr(-.049, 0, 0) @ rot(z=-90)), SLATE, vm.split(upper, fore, -.350, .02), at=name, local=tr(0, -.350, 0))
    b.add(vm.moved(vm.torus(.028, .004, 14, 4), rot(z=90)), FROST, vm.split(upper, fore, -.350, .02), at=name, local=tr(.051 * s, -.350, 0), ao=False)
    # Forearm: a long eight-sided housing with the blade's rail outside it.
    s8 = lambda w, d: k.chamfered(w, d, min(w, d) * .28)
    b.add(k.sweep([(0, y, 0) for y in (-.395, -.420, -.520, -.625, -.645)], (1, 0, 0), [s8(.080, .090), s8(.106, .120), s8(.104, .116), s8(.076, .084), s8(.062, .070)]),
          SHELL, fore, at=name, flat=True)
    b.add(vm.loft([(-.350, .036, .038, 2), (-.410, .036, .038, 2)], 10, cap0=None, cap1=None), DARK_S, fore, at=name)
    for i in range(4):
        b.add(k.bar(.050, .008, .010), PAINT, fore, at=name, local=tr(0, -.455 - .020 * i, .058), color=flat(BLACK))
    b.add(vm.band(-.668, -.640, .036, .040, 2.4, .02, 14), SLATE_S, fore, at=name)
    b.add(k.open_hand(s, .85, 1.02), DARK, fore, at=name, local=tr(0, -.672, -.004))
    # The vacuum blade: a dark mount, a white spine and a frosted edge.
    i = 0 if s > 0 else 1
    name = f"_blades[{i}]"
    d = b.bone(name)
    add = lambda bm, role, m, **kw: b.add(bm, role, d, at=name, local=tr(.066 * s, 0, -.070) @ m, **kw)
    add(k.block(.030, .215, .072, .007), SLATE, tr(0, -.045, .004), flat=True)
    add(vm.tube([(.012 * s, .062, -.018), (.014 * s, .100, -.012), (0, .105, .010), (-.030 * s, .098, .030)], .009, 6), PAINT, rot(), color=flat(BLACK))
    for y in (-.110, .020):
        add(k.block(.040, .024, .080, .004), STEEL, tr(0, y, .004), flat=True)
    spine = [(-.026, .040), (.018, .040), (.020, -.440), (.002, -.700), (-.018, -.560), (-.026, -.300)]
    add(vm.slab(list(reversed(spine)), .014, .003, 1), PAINT_I, SIDE, flat=True, color=flat("DCE5EA"))
    edge = [(.014, -.010), (.036, -.060), (.040, -.430), (.004, -.720), (.000, -.690), (.016, -.430)]
    add(vm.slab(list(reversed(edge)), .009, .002, 1), FROST, SIDE, flat=True, ao=False)
    add(vm.slab(list(reversed([(-.014, -.120), (-.004, -.120), (-.004, -.420), (-.014, -.360)])), .020, .001, 1), DARK_S, SIDE, flat=True)


def leg(b, name, s):
    thigh, shin = b.leg(name, -.530, -.985)
    knee = vm.split(thigh, shin, -.530, .06)
    b.add(vm.ellipsoid(.066, .066, .070, 14, 9), DARK_S, thigh, at=name, local=tr(0, -.030, 0))
    b.add(vm.loft([(-.040, .052, .056, 2), (-.530, .040, .044, 2)], 12, cap0=0, cap1=.3), DARK_S, knee, at=name)
    b.add(vm.loft([(-.085, .062, .072, 2.6), (-.125, .076, .088, 2.6), (-.260, .074, .086, 2.6), (-.400, .060, .070, 2.6), (-.445, .050, .058, 2.6)], 18, cap0=0, cap1=0), SHELL, thigh, at=name)
    # A frosted seam down the outside, a red service mark.
    b.add(k.bar(.008, .230, .012), FROST, thigh, at=name, local=tr(.0755 * s, -.250, .020), ao=False)
    b.add(k.block(.010, .040, .036, .003), PAINT, thigh, at=name, local=tr(.0745 * s, -.180, -.028), flat=True, color=flat(RED))
    # Knee disc and guard.
    b.add(vm.moved(vm.cylinder(.052, .052, .112, 14, .006), tr(-.056, 0, 0) @ rot(z=-90)), SLATE, vm.split(thigh, shin, -.530, .02), at=name, local=tr(0, -.530, 0))
    b.add(k.shard(k.slate([(-.044, -.070), (.044, -.070), (.056, .010), (.030, .066), (-.030, .066), (-.056, .010)], .032, -.022, (0, 0, .042)), .005), SHELL, shin, at=name,
          local=tr(0, -.535, .058), flat=True)
    # Shin: a tall shell, sharp in front, with a vent in the calf.
    b.add(vm.loft([(-.585, .046, .052, 2.4, 0, -.004), (-.620, .062, .076, 2.4, 0, -.010), (-.720, .062, .080, 2.4, 0, -.014), (-.880, .044, .054, 2.4), (-.930, .038, .044, 2.4)], 18, cap0=0, cap1=0),
          SHELL, shin, at=name)
    b.add(k.shard([(-.012, -.590, .060), (.012, -.590, .060), (-.026, -.620, .040), (.026, -.620, .040), (0, -.720, .086), (-.024, -.880, .036), (.024, -.880, .036), (0, -.900, .060)], .004), SLATE_S, shin,
          at=name, flat=True)
    for i in range(4):
        b.add(k.bar(.056, .010, .012), PAINT, shin, at=name, local=tr(0, -.660 - .028 * i, -.092), color=flat(BLACK))
    b.add(vm.loft([(-.520, .034, .036, 2), (-.985, .032, .034, 2)], 10, cap0=None, cap1=.4), DARK_S, shin, at=name)
    # Foot: a split wedge with a heel, clean to the floor.
    y = -1.08
    toe = [(x * w, y + h, z) for x in (-1, 1) for w, h, z in ((.046, 0, -.070), (.056, 0, .080), (.030, 0, .205), (.026, .022, .205), (.042, .056, .080), (.034, .100, .010), (.034, .096, -.050))]
    b.add(k.shard(toe, .006), SHELL, shin, at=name, flat=True)
    sole = [(x * w, y + h, z) for x in (-1, 1) for w, z in ((.050, -.080), (.062, .080), (.034, .212)) for h in (0, .018)]
    b.add(k.shard(sole, .004), DARK, shin, at=name, flat=True)
    b.add(k.block(.030, .060, .050, .006), SLATE_S, shin, at=name, local=tr(0, y + .070, -.075), flat=True)
    b.add(k.bar(.050, .008, .010), FROST, shin, at=name, local=tr(0, y + .066, .086) @ rot(x=38), ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    door(b)
    for s, side in ((1, "l"), (-1, "r")):
        leg(b, "leg_" + side, s)
        arm(b, "arm_" + side, s)
    head(b, torso)
