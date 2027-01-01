"""Gemini, Fighter (Home): two pilots in one two-seat capsule suit.

Made by Opus 5.6 (Dec 2026): two white pressure hulls side by side, fused down
a dark docking seam with three latches, over one pair of heavy legs. Two round
sealed helmets: gold glass and a gold stripe for the pilot on the right who
holds the blade, blue glass, a blue stripe and a range finder for the one on
the left who holds the launcher. The lance splits into those two halves; both
carry the same locking collar. A docking hatch closes the neck ring and the
shoulder when a half leaves on Undock, so either half looks whole alone.
"""

import math

import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.b11kit import BLACK, IRON, IRON_I, PAINT, PAINT_I, STEEL, STEEL_I, YELLOW, adder, bolts, flat, rolls, stripes

SHELL, SHELL_S, DARK, DARK_S = "hull+ink", "hull", "trim+ink", "trim"
STRIPE, EDGE, BARREL = "var:_stripe_mat", "var:_blade_mat", "var:_barrel_mat"
GOLD, BLUE, GREY = "F0B93A", "2F63B8", "9BA1A8"

# One pilot's hull; both sit LOBE to the side of the middle.
LOBE = .172
HULL = k.Skin([(.735, .120, .120), (.700, .176, .165), (.620, .206, .192), (.480, .212, .204), (.340, .202, .196), (.230, .184, .176), (.160, .170, .160)], 2.5)


def tint(s):
    return BLUE if s > 0 else GOLD


# ------------------------------------------------------------------ helmets

R = .152  # shell radius, centered .04 over the pivot


def ball(yaw, pitch, lift=0.0):
    a, e = math.radians(yaw), math.radians(pitch)
    n = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
    return Vector((0, .040, 0)) + n * (R + lift), n


def helmet(b, s):
    name = "_helm_l" if s > 0 else "_helm_r"
    d = b.bone(name)
    add = adder(b, d, name)
    glass = "var:_visor_l" if s > 0 else "var:_visor_r"
    add(vm.moved(vm.ellipsoid(R, R, R, 22, 14), tr(0, .040, 0)), SHELL)
    # A wide pane of glass in a dark frame.
    yaws = [lerp(-64, 64, i / 14) for i in range(15)]
    top = lambda y: 34 - 14 * (abs(y) / 64) ** 3
    low = lambda y: -30 + 16 * (abs(y) / 64) ** 3
    add(k.shell([[ball(y, lerp(low(y), top(y), j / 6), .007)[0] for j in range(7)] for y in yaws], .010)[0], glass, ao=False)
    rim = [ball(y, low(y), .006)[0] for y in yaws] + [ball(y, top(y), .006)[0] for y in reversed(yaws)]
    rim = vm.tube(rim + rim[:1], .0115, 6)
    add(rim, DARK)
    # Two streaks of light on the glass.
    for y0, w in ((-46, 7), (-34, 3)):
        g = [[ball(y0 + w * i + 9 * v, lerp(-14, 26, v), .0095)[0] for v in (0, .5, 1)] for i in (0, 1)]
        add(k.shell(g, .003)[0], PAINT, color=flat("FFFFFF"), ao=False)
    # The mission stripe over the crown, in the pilot's color, with thin edges.
    for x, w, c in ((0, .046, tint(s)), (-.038, .010, "2A2F3B"), (.038, .010, "2A2F3B")):
        g = []
        for i in range(12):
            a = math.radians(lerp(42, 196, i / 11))
            g.append([Vector((0, .040, 0)) + Vector((x + e * w / 2, math.sin(a) * R, math.cos(a) * R)).normalized() * (R + .005) for e in (-1, 1)])
        add(k.shell(g, .008)[0], PAINT, color=flat(c))
    # Ear cups, a comms boom, and the neck lock.
    for e in (-1, 1):
        p, n = ball(90 * e, 0, -.010)
        f = k.place(p, n)
        add(vm.moved(vm.cylinder(.048, .040, .026, 14, .006), rot(x=90)), DARK, f)
        add(vm.moved(vm.cylinder(.024, .022, .010, 10, .002), rot(x=90)), PAINT, f @ tr(0, 0, .024), color=flat(tint(s)))
    add(vm.band(-.112, -.070, .130, .130, 2, .030, 24), STEEL_I)
    add(vm.band(-.070, -.052, .136, .136, 2, .030, 24), "team", ao=False)
    if s > 0:
        # The gunner's range finder on the outer side.
        f = tr(.150, .098, .040)
        add(k.block(.036, .046, .100, .008), DARK, f, flat=True)
        add(vm.moved(vm.cylinder(.018, .018, .014, 10, .003), rot(x=90)), BARREL, f @ tr(0, 0, .048), ao=False)
        add(vm.tube([(.160, .110, -.02), (.166, .200, -.05), (.166, .285, -.075)], .006, 5, [.008, .006, .004]), DARK_S)
        add(vm.ellipsoid(.011, .011, .011, 8, 6), BARREL, tr(.166, .290, -.076), ao=False)
    else:
        # The blade pilot's brow guard.
        g = [[ball(y, p, .016)[0] for p in (38, 47, 56)] for y in (-44, -30, -15, 0, 15, 30, 44)]
        add(k.shell(g, .014)[0], PAINT_I, color=flat(GOLD))


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .20)
    add = adder(b, waist, "torso")
    for s in (-1, 1):
        o = tr(LOBE * s, 0, 0)
        out = lambda deg, y, lift: HULL.around(deg * s, y, lift)  # 0 front, 90 his outer side
        add(HULL.mesh(26, cap0=.15, cap1=0), SHELL, o)
        # Panel seams and a vertical stripe of light down the front.
        for y in (.560, .300):
            add(vm.tube([out(d, y, .000)[0] for d in range(-36, 181, 18)], .0055, 4), DARK_S, o)
        g = [[out(d, y, .008)[0] for y in (.640, .560, .470, .380, .285)] for d in (18, 27)]
        add(k.shell(g, .010)[0], STRIPE, o, ao=False)
        for d in (13, 32):
            g = [[out(d + e, y, .005)[0] for y in (.650, .560, .470, .380, .275)] for e in (-2.5, 2.5)]
            add(k.shell(g, .008)[0], PAINT, o, color=flat(tint(s)))
        # A hatch panel and dials on the outer chest.
        q, m = out(54, .460, .004)
        f = o @ k.place(q, m)
        add(k.plate(k.chamfered(.092, .130, .018), .020, .005), DARK, f, flat=True)
        for y in (.034, -.004):
            add(vm.moved(vm.cylinder(.015, .015, .008, 10, .002), rot(x=90)), PAINT, f @ tr(-.018, y, .010), color=flat("E8E4DA"))
            add(k.bar(.024, .010, .008), PAINT, f @ tr(.022, y, .013), color=flat(tint(s)))
        add(k.bar(.066, .012, .008), STRIPE, f @ tr(0, -.042, .013), ao=False)
        # Side panel in the pilot's color.
        g = [[out(d, y, .012)[0] for y in (.545, .430, .315)] for d in (82, 95, 108, 122)]
        add(k.shell(g, .014)[0], PAINT_I, o, color=flat(tint(s)))
        # Neck ring with a docking hatch that shows when the helmet is away.
        add(vm.band(.715, .765, .152, .150, 2, .036, 26), STEEL_I, o)
        add(vm.cylinder(.122, .110, .020, 20, .005), DARK_S, o @ tr(0, .728, 0))
        add(vm.torus(.066, .009, 18, 5), STRIPE, o @ tr(0, .749, 0), ao=False)
        add(k.block(.120, .012, .024, .003), PAINT, o @ tr(0, .750, 0), flat=True, color=flat(YELLOW))
        # Shoulder socket, closed the same way.
        f = tr(.372 * s, .640, 0) @ rot(z=-90 * s)
        add(vm.cylinder(.104, .088, .030, 18, .006), DARK, f)
        add(vm.torus(.056, .008, 16, 5), STRIPE, f @ tr(0, .030, 0), ao=False)
        # Oxygen hose from the hatch round to the pack.
        add(vm.tube([out(a, y, r)[0] for a, y, r in ((50, .380, .012), (62, .300, .040), (92, .262, .050), (128, .290, .042), (150, .380, .020))], .017, 7),
            PAINT_I, o, color=flat(GREY))

    # The docking seam: a gasket between the hulls, three latches, front and back.
    prof = [(.700, .120), (.620, .152), (.480, .168), (.340, .158), (.220, .142)]
    for z in (1, -1):
        g = [[(x, y, z * (d + (.016 if abs(x) < .03 else 0))) for y, d in prof] for x in (-.052, -.026, .026, .052)]
        add(k.shell(g, .030)[0], DARK_S)
    for y, d in ((.630, .160), (.470, .180), (.310, .168)):
        add(k.block(.104, .046, .030, .007), STEEL_I, tr(0, y, d), flat=True)
        add(stripes(.080, .024, 5, .010), PAINT, tr(0, y, d + .013), color=flat(YELLOW))
    # Twin-star badge over the top latch.
    f = k.place((0, .555, .176), (0, .12, 1))
    add(vm.moved(vm.cylinder(.042, .042, .012, 18, .003), rot(x=90)), PAINT, f, color=flat("1F3A73"))
    for x, c in ((-.015, GOLD), (.015, "8FC0FF")):
        star = [(math.sin(i * math.pi / 4) * (.020 if i % 2 == 0 else .007), math.cos(i * math.pi / 4) * (.020 if i % 2 == 0 else .007)) for i in range(8)]
        add(vm.slab(list(reversed(star)), .006, 0), PAINT, f @ tr(x, 0, .014), color=flat(c))

    # Belt: a team light all round, over a dark pelvis.
    add(vm.band(.150, .205, .356, .190, 3.2, .034, 34), DARK)
    add(vm.band(.108, .150, .360, .194, 3.2, .034, 34), "team", ao=False)
    add(k.block(.150, .100, .034, .010), STEEL_I, tr(0, .150, .190), flat=True)
    for x, c in ((-.034, GOLD), (.034, BLUE)):
        add(k.block(.050, .060, .020, .005), PAINT, tr(x, .150, .204), flat=True, color=flat(c))
    b.add(vm.loft([(.150, .318, .168, 3.0), (.050, .310, .172, 3.0), (-.040, .286, .168, 2.8), (-.100, .220, .140, 2.5)], 26, cap0=None, cap1=.35), DARK, hips, at="torso")
    b.add(k.shard(k.slate([(-.085, .080), (.085, .080), (.070, -.060), (.030, -.130), (-.030, -.130), (-.070, -.060)], .030, -.020), .007), SHELL, hips, at="torso",
          local=tr(0, .010, .178), flat=True)
    for s in (-1, 1):
        b.add(k.shard(k.slate([(-.090, .070), (.090, .070), (.100, -.020), (.060, -.100), (-.060, -.100), (-.100, -.020)], .032, -.024), .007), SHELL, hips, at="torso",
              local=tr(.318 * s, .010, 0) @ rot(y=90 * s) @ rot(x=-8), flat=True)


def pack(b, torso):
    add = adder(b, torso, "torso")
    add(k.block(.560, .430, .060, .014), DARK, tr(0, .480, -.215), flat=True)
    for s in (-1, 1):
        # One life-support unit per pilot.
        f = tr(.142 * s, .490, -.285)
        add(k.block(.235, .390, .130, .022), SHELL, f, flat=True)
        add(k.block(.060, .392, .012, .003), PAINT, f @ tr(.050 * s, 0, -.064), flat=True, color=flat(tint(s)))
        add(k.block(.110, .070, .016, .005), DARK_S, f @ tr(-.035 * s, .110, -.066), flat=True)
        for i in range(3):
            add(k.bar(.084, .008, .008), PAINT, f @ tr(-.035 * s, .130 - .020 * i, -.074), color=flat(GREY))
        add(k.block(.130, .034, .018, .005), "team", f @ tr(-.030 * s, -.020, -.064), flat=True, ao=False)
        # Thruster bell, open below.
        bell = [(.034, .110), (.040, .080), (.040, .050), (.052, .020), (.078, -.050), (.070, -.050), (.040, .020), (.020, .040)]
        add(vm.lathe(bell, 16, cap0=False, cap1=False), IRON_I, tr(.142 * s, .235, -.300))
        add(vm.cylinder(.050, .046, .030, 14, .005), STEEL, tr(.142 * s, .290, -.300))
        # Tank on the outer edge.
        add(vm.lathe([(.020, -.150), (.042, -.128), (.042, .110), (.020, .134), (.014, .150)], 12), PAINT_I, tr(.298 * s, .480, -.265), color=flat("D9D5CA"))
        add(vm.band(-.020, .020, .046, .046, 2, .010, 12), PAINT, tr(.298 * s, .480, -.265), color=flat(tint(s)))
    add(vm.tube([(-.142, .690, -.300), (-.070, .725, -.290), (0, .735, -.285), (.070, .725, -.290), (.142, .690, -.300)], .016, 7), STEEL)


# ------------------------------------------------------------------ limbs

def leg(b, name, s):
    thigh, shin = b.leg(name, -.44, -.835)
    knee = vm.split(thigh, shin, -.44, .12)
    limb = k.Skin([(.040, .104, .112), (-.120, .108, .116), (-.320, .094, .102), (-.440, .084, .092), (-.560, .092, .098), (-.720, .084, .092)], 2.3)
    b.add(rolls([(y, rx, rz, 2.3) for y, rx, rz in limb.rings], 6, .012, 14, cap0=.4), DARK, knee, at=name)
    # Hard shells on thigh and shin, open behind the knee.
    out, back = limb.sheet([-112, -128, -128, -112], [112, 128, 128, 112], [-.080, -.140, -.260, -.350], .024, .020, 15)
    b.add(vm.merge(out, back), SHELL, thigh, at=name)
    out, back = limb.sheet([-120, -136, -136, -124], [120, 136, 136, 124], [-.530, -.580, -.680, -.745], .028, .020, 15)
    b.add(vm.merge(out, back), SHELL, shin, at=name)
    for y0, y1, bone in ((-.150, -.205, thigh), (-.600, -.632, shin)):
        g = [[limb.around(lerp(-110, 110, i / 12), y, .029)[0] for y in (y0, y1)] for i in range(13)]
        b.add(k.shell(g, .008)[0], PAINT, bone, at=name, color=flat(tint(s)))
    b.add(k.shard(k.slate([(-.064, -.058), (.064, -.058), (.076, .008), (.048, .070), (-.048, .070), (-.076, .008)], .036, -.030), .007), STEEL_I,
          vm.split(thigh, shin, -.44, .05), at=name, local=tr(0, -.440, .098), flat=True)
    b.add(k.bar(.074, .014, .008), STRIPE, vm.split(thigh, shin, -.44, .05), at=name, local=tr(0, -.436, .136), ao=False)
    k.boot(b, name, shin, -.92, DARK, toe=SHELL, w=1.34, length=1.16, top=.200, shaft=1.05)
    b.add(vm.band(-.766, -.736, .112, .118, 2.3, .024, 18), STEEL, shin, at=name)
    b.add(k.block(.120, .070, .050, .010), PAINT_I, shin, at=name, local=tr(0, -.870, -.100), flat=True, color=flat(tint(s)))


def arm(b, name, s):
    upper, fore = b.arm(name, -.29)
    elbow = vm.split(upper, fore, -.29, .10)
    limb = k.Skin([(.040, .078, .082), (-.060, .086, .090), (-.180, .078, .082), (-.290, .070, .074), (-.400, .076, .080), (-.520, .062, .066)], 2.1)
    b.add(rolls([(y, rx, rz, 2.1) for y, rx, rz in limb.rings], 5, .011, 12, cap0=.5), DARK, elbow, at=name)
    # Round shoulder shell with a stripe of light and a team rim.
    g = []
    for i in range(13):
        q = math.radians(lerp(-125, 125, i / 12))
        g.append([(s * (math.cos(q) * .126 * math.cos(math.radians(e)) - .006), .020 + .118 * math.sin(math.radians(e)), math.sin(q) * .128 * math.cos(math.radians(e)))
                  for e in (86, 60, 34, 8, -18, -36)])
    out, inner = k.shell(g, .016)
    b.add(vm.merge(out, inner), SHELL, upper, at=name)
    b.add(vm.tube([c[-1] for c in g], .010, 6), "team", upper, at=name, ao=False)
    c = [Vector(p) for p in g[6]]
    b.add(vm.ribbon([p + Vector((.006 * s, .004, 0)) for p in c[1:5]], [Vector((s, .35, 0)).normalized()] * 4, .060, .008), PAINT, upper, at=name, color=flat(tint(s)))
    b.add(vm.band(-.215, -.175, .098, .102, 2.1, .018, 16), STRIPE, upper, at=name, ao=False)
    # Forearm shell with a wrist lock.
    f = [(-.335, .090, .094, 2.3), (-.355, .100, .104, 2.3), (-.440, .098, .102, 2.3), (-.500, .084, .088, 2.3), (-.515, .076, .080, 2.3)]
    b.add(vm.loft(f, 18, cap0=0, cap1=0), SHELL, fore, at=name)
    b.add(vm.band(-.536, -.506, .080, .084, 2.2, .030, 16), STEEL_I, fore, at=name)
    b.add(k.block(.020, .100, .070, .006), PAINT, fore, at=name, local=tr(.096 * s, -.430, 0), flat=True, color=flat(tint(s)))
    b.add(vm.ellipsoid(.056, .050, .056, 12, 8), DARK_S, fore, at=name, local=tr(0, -.560, .010))


# ------------------------------------------------------------------ the split lance

def collar(add, m, c):
    """The locking collar both halves share, facing +Z of `m`."""
    add(vm.moved(vm.cylinder(.052, .052, .044, 8, .006), rot(x=90)), STEEL_I, m)
    add(vm.moved(vm.cylinder(.040, .040, .018, 8), rot(x=90)), PAINT, m @ tr(0, 0, .042), color=flat(c))
    for i in range(4):
        add(k.block(.020, .018, .030, .003), DARK_S, m @ rot(z=45 + 90 * i) @ tr(0, .050, .024), flat=True)


def blade(b):
    d = b.bone("_blade")
    add = adder(b, d, "_blade")
    add(vm.moved(k.fist(1, .028), scl(1.3, 1.3, 1.3)), DARK)
    add(vm.moved(vm.cylinder(.027, .027, .300, 10), rot(x=90)), PAINT_I, tr(0, 0, -.140), color=flat("3A3F4C"))
    collar(add, tr(0, 0, -.150) @ rot(y=180), GOLD)
    # The guard: a white fork that holds the blade.
    add(k.block(.060, .150, .070, .012), SHELL, tr(0, 0, .150), flat=True)
    for y in (-1, 1):
        add(k.shard([(x, y * q, z) for x in (-.020, .020) for q, z in ((.040, .120), (.096, .130), (.110, .190), (.082, .290), (.060, .290), (.050, .180))], .004), PAINT_I,
            flat=True, color=flat(GOLD))
    # A broad, flat blade: a dark spine, bright steel cheeks and glowing edges.
    def leaf(w, z0, z1, tip, back):
        return [(-w * .82, z0), (w * .82, z0), (w, lerp(z0, z1, .35)), (w * .92, z1), (0, tip), (-w * .92, z1), (-w, lerp(z0, z1, .35))]
    turn = rot(y=-90) @ rot(z=-90)  # outline x to blade Y, outline y to blade Z
    lay = vm.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    add(vm.slab(leaf(.074, .180, .660, .880, 0), .012, .003, 1), EDGE, lay, ao=False, flat=True)
    add(vm.slab(leaf(.056, .180, .640, .815, 0), .024, .006, 1), PAINT_I, lay, flat=True, color=flat("DDE2E8"))
    add(vm.slab([(-.016, .180), (.016, .180), (.012, .600), (0, .660), (-.012, .600)], .032, .003, 1), DARK_S, lay, flat=True)
    for i in range(3):
        add(k.bar(.036, .010, .040), EDGE, tr(0, 0, .300 + .095 * i), ao=False)


def launcher(b):
    d = b.bone("_launcher")
    add = adder(b, d, "_launcher")
    # The grip hangs under the tube; his forearm runs back along -Z.
    add(vm.moved(k.fist(-1, .026), scl(1.3, 1.3, 1.3)), DARK, rot(x=-90))
    add(k.block(.044, .180, .052, .010), PAINT, tr(0, .012, 0), flat=True, color=flat("3A3F4C"))
    add(k.block(.016, .050, .016, .003), STEEL, tr(0, .060, .046), flat=True)
    m = tr(0, .172, 0)
    s8 = lambda w: k.chamfered(w, w, w * .29)
    z8 = lambda *zw: k.sweep([(0, 0, z) for z, _ in zw], (1, 0, 0), [s8(w) for _, w in zw])
    add(z8((-.190, .120), (-.165, .150), (.150, .150), (.175, .130)), SHELL, m, flat=True)
    add(z8((-.100, .160), (-.045, .160)), PAINT, m, flat=True, color=flat(BLUE))
    add(z8((.020, .158), (.034, .158)), DARK_S, m, flat=True)
    add(k.block(.080, .050, .200, .008), DARK, m @ tr(0, -.075, .010), flat=True)
    # A coil cage, open between its hoops, then a fat barrel with a blue ring
    # at the mouth. The light of a shot runs through the cage (GunShots).
    bore = [(.050, .284), (.066, .284), (.080, .310), (.080, .400), (.072, .412), (.052, .412), (.046, .400), (.046, .284)]
    add(vm.lathe(bore, 18, cap0=False, cap1=False), IRON_I, m @ rot(x=90))
    add(vm.moved(vm.torus(.062, .012, 18, 6), rot(x=90)), BARREL, m @ tr(0, 0, .412), ao=False)
    add(vm.moved(vm.cylinder(.040, .040, .004, 14), rot(x=90)), BARREL, m @ tr(0, 0, .178), ao=False)
    for a in range(0, 360, 90):
        add(k.block(.012, .012, .130, .002), STEEL, m @ rot(z=a + 45) @ tr(0, .064, .228), flat=True)
    for i in range(3):
        add(vm.moved(vm.torus(.064, .007, 16, 5), rot(x=90)), BARREL if i == 1 else STEEL, m @ tr(0, 0, .200 + .034 * i), ao=i != 1)
    for a in range(0, 360, 90):
        add(k.block(.022, .014, .100, .003), PAINT, m @ rot(z=a + 45) @ tr(0, .080, .355), flat=True, color=flat("E2DFD6"))
    # Sight rail, side cell and the collar at the back.
    add(k.block(.030, .030, .190, .006), DARK_S, m @ tr(0, .086, -.020), flat=True)
    add(k.block(.036, .044, .050, .006), DARK_S, m @ tr(0, .112, .030), flat=True)
    add(vm.moved(vm.cylinder(.012, .012, .004, 8), rot(x=90)), BARREL, m @ tr(0, .114, .056), ao=False)
    add(k.block(.034, .070, .130, .008), STEEL_I, m @ tr(.082, 0, -.060), flat=True)
    for i in range(3):
        add(k.bar(.008, .050, .016), BARREL, m @ tr(.101, 0, -.100 + .040 * i), ao=False)
    collar(add, m @ tr(0, 0, -.180) @ rot(y=180), BLUE)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    pack(b, torso)
    for s, side in ((1, "l"), (-1, "r")):
        leg(b, "leg_" + side, s)
        arm(b, "arm_" + side, s)
        helmet(b, s)
    blade(b)
    launcher(b)
