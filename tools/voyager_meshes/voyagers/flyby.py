"""Flyby, Engage (Halcyon): a slim probe pilot in a winged flight suit.

Made by Opus 5.6 (Dec 2026): a deep indigo pressure suit cut with silver
piping and plates, a long swept-back helmet with one wide violet visor and a
fin. Two silver swept wings hinge on a slim flight pack, each a main blade, a
split feather behind it and a glowing trailing edge. Two orbital rings circle
her waist at crossed tilts, each carrying a pair of small thrusters. Silver
flight boots with a thruster at each heel, for the kicks.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.b11kit import BLACK, IRON, IRON_I, PAINT, PAINT_I, STEEL, STEEL_I, adder, along, flat

SUIT, SUIT_S, DARK, DARK_S, SILVER, SILVER_S = "hull+ink", "hull", "trim+ink", "trim", "paint2+ink", "paint2"
GLOW, VISOR = "var:_ring_mat", "var:_visor_mat"
VIOLET, NIGHT = "8E7FE0", "15142A"
BACK = rot(x=-90)  # an outline's y runs backward, its thickness up

BODY = k.Skin([(.665, .062, .060), (.630, .126, .084), (.575, .166, .106), (.490, .158, .118), (.400, .128, .104), (.310, .112, .092), (.235, .114, .092),
               (.140, .138, .108), (.040, .150, .116)], 2.35)


# ------------------------------------------------------------------ head

C = np.array((0.0, .035, -.012))


def helmet(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .042, .000), (.122, .132, .142))
    d = k.su(d, k.ell(q, (0, .058, -.085), (.092, .092, .135)), .05)     # the long swept tail
    d = k.su(d, k.cap(q, (0, -.052, .062), (.040, -.046, .036), .056, .056), .040)
    return k.su(d, k.cap(q, (0, -.066, .092), (.020, -.062, .086), .030, .028), .030)


def on_dir(d, lift=0.0):
    d = np.array(d, float)
    d /= np.linalg.norm(d)
    t = .36
    for _ in range(110):
        t -= np.clip(helmet(np.array([C + d * t]))[0], -.01, .03) * .7
    return Vector(C + d * (t + lift)), Vector(d)


def on(yaw, pitch, lift=0.0):
    a, e = math.radians(yaw), math.radians(pitch)
    return on_dir((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)), lift)


def head(b, torso):
    h = b.bone("head")
    add = adder(b, h, "head")
    add(k.sculpt(helmet, C, k.dense_front(18, 16), [-74, -58, -46, -35, -24, -13, -2, 9, 20, 31, 43, 57, 74]), SUIT)
    # One wide pane of violet glass, coming to a point at each temple.
    yaws = [lerp(-86, 86, i / 18) for i in range(19)]
    top = lambda y: lerp(34, 13, (abs(y) / 86) ** 1.6)
    low = lambda y: lerp(-20, 7, (abs(y) / 86) ** 1.3)
    add(k.shell([[on(y, lerp(low(y), top(y), j / 5), .008)[0] for j in range(6)] for y in yaws], .010)[0], VISOR, ao=False)
    rim = [on(y, low(y), .007)[0] for y in yaws] + [on(y, top(y), .007)[0] for y in reversed(yaws)]
    add(vm.tube(rim + rim[:1], .0085, 6), SILVER_S)
    for y0, w in ((-52, 8), (-38, 3)):
        g = [[on(y0 + w * i + 10 * v, lerp(-6, 25, v), .0105)[0] for v in (0, .5, 1)] for i in (0, 1)]
        add(k.shell(g, .003)[0], PAINT, color=flat("F4F1FF"), ao=False)
    # Silver jaw guards that meet at the chin.
    for s in (-1, 1):
        g = []
        for i in range(8):
            t = i / 7
            yaw = lerp(3, 92, t)
            g.append([on(s * yaw, lerp(lerp(-29, -8, t ** 1.2), lerp(-54, -26, t), j / 3), .008)[0] for j in range(4)])
        add(k.shell(g, .012)[0], SILVER_S)
        for i in range(2):
            p, n = on(s * (16 + 9 * i), -40 + 2 * i, .009)
            add(k.block(.007, .028, .008, .002), PAINT, k.place(p, n) @ rot(z=-20 * s), color=flat(NIGHT), flat=True)
        # A silver line sweeping back over the ear, and an ear pod.
        add(vm.tube([on(s * y, p, .004)[0] for y, p in ((88, 13), (108, 17), (130, 19), (152, 20), (170, 20))], .008, 5, [.009, .008, .007, .006, .004]), SILVER_S)
        p, n = on(s * 104, -8, -.004)
        f = k.place(p, n)
        add(vm.moved(vm.cylinder(.036, .030, .020, 14, .005), rot(x=90)), DARK, f)
        add(vm.moved(vm.torus(.021, .004, 14, 4), rot(x=90)), GLOW, f @ tr(0, 0, .020), ao=False)
    # The fin, silver with a violet edge.
    fin = [(-.070, .000), (.080, .000), (.176, .048), (.186, .092), (.120, .086), (.010, .048)]
    side = vm.Matrix(((0, 0, 1, 0), (0, 1, 0, 0), (-1, 0, 0, 0), (0, 0, 0, 1)))  # x runs backward
    add(vm.slab(fin, .016, .004, 1), SILVER, tr(0, .158, -.010) @ side, flat=True)
    add(vm.tube([(0, .158 + y, -.010 - x) for x, y in ((.022, .054), (.120, .093), (.186, .099))], .0050, 5), GLOW, ao=False)
    # The team light: a chevron low on the back of the helmet.
    for s in (-1, 1):
        g = [[on(180 + s * a, p, .007)[0] for p in (q - 7, q)] for a, q in ((0, -2), (16, 4), (34, 12))]
        add(k.shell(g, .009)[0], "team", ao=False)
    neck = [(-.050, .056, .054, 2)]
    for i in range(3):
        neck += [(-.074 - i * .022, .062, .060, 2), (-.085 - i * .022, .053, .051, 2)]
    b.add(vm.loft(neck, 14, cap0=None, cap1=None), DARK_S, vm.split(h, torso, -.100, .05), at="head")


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .16, .18)
    add = adder(b, waist, "torso")
    add(BODY.mesh(28, cap0=.2, cap1=None), SUIT)
    b.add(vm.loft([(.060, .149, .115, 2.35), (-.020, .152, .118, 2.35), (-.085, .118, .100, 2.3)], 24, cap0=None, cap1=.45), SUIT, hips, at="torso")
    # Dark side panels that slim her waist, edged in silver piping.
    for s in (-1, 1):
        ys = [.560, .470, .390, .310, .240]
        a0, a1 = [66, 58, 52, 54, 62], [128, 124, 120, 122, 126]
        out, _ = BODY.sheet([s * v for v in a0], [s * v for v in a1], ys, .005, .007, 8)
        add(out, DARK_S)
        add(vm.tube([BODY.around(s * a, y, .007)[0] for a, y in zip([52] + a0, [.605] + ys)] + [BODY.around(s * 74, .175, .007)[0]], .0075, 5), SILVER_S)
        # Breastplates: two swept silver leaves over the collar.
        g = []
        for i in range(7):
            t = i / 6
            g.append([BODY.around(s * lerp(6, 54, t), lerp(lerp(.612, .600, t), lerp(.505, .560, t), j / 2), .013)[0] for j in range(3)])
        out, back = k.shell(g, .013)
        b.add(vm.merge(out, back), SILVER, torso, at="torso")
    # A gravity-assist badge: a planet, and the bent path round it.
    p, n = BODY.on(0, .452, .006)
    f = k.place(p, n)
    add(vm.moved(vm.cylinder(.034, .034, .010, 18, .003), rot(x=90)), SILVER_S, f)
    add(vm.moved(vm.cylinder(.026, .026, .004, 16), rot(x=90)), PAINT, f @ tr(0, 0, .010), color=flat(NIGHT))
    add(vm.ellipsoid(.011, .011, .008, 10, 6), GLOW, f @ tr(0, 0, .014), ao=False)
    add(vm.tube([(-.046, -.040, .014), (-.018, -.008, .018), (-.006, .018, .018), (.014, .020, .018), (.046, .002, .014)], .0038, 5), PAINT, f, color=flat("F2EEFF"))
    # Collar ring and belt; the team light runs all round the hips.
    b.add(vm.band(.640, .672, .092, .084, 2.2, .026, 22), SILVER, torso, at="torso")
    add(vm.band(.176, .206, .134, .108, 2.35, .024, 26), DARK)
    add(vm.band(.138, .174, .146, .116, 2.35, .024, 26), "team", ao=False)
    add(k.plate([(-.040, .022), (0, .034), (.040, .022), (.030, -.026), (0, -.050), (-.030, -.026)], .020, .005), SILVER, tr(0, .170, .122), flat=True)
    # Hip plates.
    for s in (-1, 1):
        b.add(k.shard(k.slate([(-.058, .064), (.046, .064), (.066, -.010), (.000, -.120), (-.044, -.050)], .022, -.018), .005), SILVER, hips, at="torso",
              local=tr(.150 * s, .050, .004) @ rot(y=90 * s) @ rot(x=-8), flat=True)


def pack(b, torso):
    """A slim flight pack with the two wing hinges and a spine light."""
    add = adder(b, torso, "torso")
    shape = [(x * w, y, z) for x in (-1, 1) for w, y, z in ((.070, .640, -.085), (.098, .600, -.085), (.092, .420, -.085), (.044, .300, -.075),
                                                          (.050, .630, -.172), (.076, .590, -.190), (.066, .430, -.178), (.026, .310, -.120))]
    add(k.shard(shape, .008), DARK, flat=True)
    spine = [(x * w, y, z) for x in (-1, 1) for w, y, z in ((.024, .625, -.180), (.030, .560, -.204), (.022, .420, -.190), (.010, .320, -.130))]
    add(k.shard(spine + [(0, .500, -.150)], .005), SILVER_S, flat=True)
    add(vm.tube([(0, .610, -.196), (0, .560, -.212), (0, .430, -.198), (0, .345, -.150)], .0085, 6), "team", ao=False)
    for s in (-1, 1):
        add(vm.cylinder(.030, .030, .080, 12, .006), STEEL_I, tr(.080 * s, .560, -.160))
        # Small nozzles under the pack.
        add(vm.lathe([(.016, .030), (.020, .010), (.030, -.030), (.024, -.030), (.0, .000)], 12, cap0=False, cap1=False), IRON, tr(.048 * s, .392, -.150))
        add(vm.cylinder(.021, .021, .004, 10), GLOW, tr(.048 * s, .374, -.150), ao=False)


def wing(b, i):
    s = -1 if i == 0 else 1
    name = f"_wings[{i}]"
    d = b.bone(name)
    add = lambda bm, role, m=None, **kw: b.add(bm, role, d, at=name, local=rot(z=13 * s) @ scl(s, 1, 1) @ BACK @ (m if m is not None else rot()), **kw)
    main = [(.010, -.055), (.090, -.070), (.300, .040), (.560, .215), (.640, .330), (.600, .320), (.380, .190), (.150, .110), (.010, .080)]
    add(vm.slab(main, .020, .005, 1), SILVER, flat=True)
    # An indigo panel and a dark rib let into the blade, top and bottom.
    panel = [(.110, -.030), (.290, .065), (.500, .205), (.390, .165), (.170, .080), (.090, .050)]
    add(vm.slab(panel, .025, .002, 1), SUIT_S, flat=True)
    add(vm.slab([(.040, -.050), (.075, -.056), (.075, .088), (.040, .082)], .030, .004, 1), DARK_S, flat=True)
    # The glowing trailing edge.
    add(vm.tube([(.160, .122, 0), (.380, .200, 0), (.590, .322, 0)], .0085, 5, [.006, .009, .004]), GLOW, ao=False)
    # The split feather behind it, set lower.
    low = tr(0, .0, -.028)
    add(vm.slab([(.020, .070), (.140, .118), (.340, .232), (.470, .360), (.410, .340), (.230, .240), (.040, .150)], .014, .004, 1), SILVER, low, flat=True)
    add(vm.tube([(.050, .160, 0), (.230, .250, 0), (.400, .345, 0)], .006, 5, [.005, .006, .003]), GLOW, low, ao=False)
    # A winglet at the tip and the hinge arm.
    tip = Vector((.640 * s, .640 * .225, -.335))
    b.add(k.shard([(tip.x + x, tip.y + y, tip.z + z) for x in (-.006, .006) for y, z in ((-.020, .060), (-.024, -.010), (.070, -.070), (.076, -.040))], .003), SILVER_S, d, at=name, flat=True)
    b.add(vm.tube([(0, -.030, .004), (.030 * s, .000, .000), (.070 * s, .014, -.010)], .017, 7), STEEL, d, at=name)


# ------------------------------------------------------------------ rings

def ring(b, i):
    name = f"_rings[{i}]"
    d = b.bone(name)
    add = adder(b, d, name)
    r = .238  # inside both forearms, clear of her hips
    add(vm.moved(vm.torus(r, .0125, 40, 6), scl(1, .75, 1)), SILVER)
    add(vm.moved(vm.torus(r + .010, .0065, 40, 4), scl(1, .9, 1)), GLOW, ao=False)
    # Two thrusters on opposite sides, firing back along its spin.
    for s in (-1, 1):
        f = tr(r * s, 0, 0) @ rot(y=0 if (s > 0) == (i == 0) else 180) @ rot(x=90)
        body = [(.012, -.075), (.022, -.066), (.031, -.030), (.032, .020), (.026, .050), (.030, .070), (.024, .070), (.016, .052)]
        add(vm.lathe(body, 14, cap0=True, cap1=False), SILVER if s > 0 else DARK, f)
        add(vm.band(-.020, .004, .035, .035, 2, .008, 14), DARK_S if s > 0 else SILVER_S, f)
        add(vm.moved(vm.ellipsoid(.021, .008, .021, 10, 5), tr(0, .056, 0)), VISOR, f, ao=False)


# ------------------------------------------------------------------ limbs

def arm(b, name, s):
    upper, fore = b.arm(name, -.290)
    elbow = vm.split(upper, fore, -.290, .10)
    limb = k.Skin([(.040, .052, .054), (-.040, .060, .062), (-.160, .050, .052), (-.290, .043, .045), (-.380, .046, .048), (-.500, .035, .037), (-.540, .034, .036)], 2.1)
    b.add(limb.mesh(14, cap0=.6, cap1=0), SUIT, elbow, at=name)
    # A swept shoulder shell with the team light on its rim.
    g = []
    for i in range(11):
        q = math.radians(lerp(-110, 110, i / 10))
        g.append([(s * (math.cos(q) * .078 * math.cos(math.radians(e)) - .002 + .018 * max(0, math.sin(math.radians(e)))), .008 + .078 * math.sin(math.radians(e)),
                   math.sin(q) * .080 * math.cos(math.radians(e))) for e in (84, 56, 28, 0, -24)])
    out, inner = k.shell(g, .011)
    b.add(vm.merge(out, inner), SILVER, upper, at=name)
    b.add(vm.tube([c[-1] for c in g], .0065, 5), "team", upper, at=name, ao=False)
    b.add(vm.tube([limb.around(90 * s, y, .002)[0] for y in (-.070, -.160, -.270, -.360)], .0065, 5), SILVER_S, elbow, at=name)
    # Flight glove: a flared cuff with a fin and a violet slot.
    b.add(vm.loft([(-.352, .055, .057, 2.2), (-.370, .063, .065, 2.2), (-.450, .052, .054, 2.2), (-.530, .040, .043, 2.2)], 16, cap0=0, cap1=0), SILVER, fore, at=name)
    b.add(k.shard([(s * (.045 + x), y, z) for x, y, z in ((0, -.372, .012), (0, -.372, -.012), (.052, -.345, 0), (.030, -.420, 0), (0, -.510, .008), (0, -.510, -.008))], .003), DARK, fore, at=name, flat=True)
    b.add(k.bar(.012, .070, .006), GLOW, fore, at=name, local=tr(.018 * s, -.440, .056) @ rot(x=-8), ao=False)
    b.add(vm.band(-.548, -.526, .043, .046, 2.1, .02, 14), DARK_S, fore, at=name)
    b.add(k.open_hand(s, .9, .98), DARK, fore, at=name, local=tr(0, -.552, 0))


def leg(b, name, s):
    thigh, shin = b.leg(name, -.465, -.860)
    knee = vm.split(thigh, shin, -.465, .12)
    limb = k.Skin([(.040, .082, .092), (-.080, .086, .096), (-.250, .072, .080), (-.420, .054, .060), (-.480, .052, .060), (-.580, .057, .068), (-.780, .042, .048)], 2.2)
    b.add(limb.mesh(16, cap0=.4, cap1=0), SUIT, knee, at=name)
    out, _ = limb.sheet([s * v for v in (60, 66, 72)], [s * v for v in (124, 118, 108)], [-.090, -.240, -.385], .005, .007, 7)
    b.add(out, DARK_S, thigh, at=name)
    b.add(vm.tube([limb.around(s * a, y, .006)[0] for a, y in ((38, -.040), (58, -.120), (66, -.240), (70, -.390))], .0070, 5), SILVER_S, thigh, at=name)
    # Knee leaf.
    b.add(k.shard(k.slate([(-.036, -.040), (.036, -.040), (.046, .016), (0, .074), (-.046, .016)], .026, -.020, (0, .010, .036)), .004), SILVER, vm.split(thigh, shin, -.465, .04),
          at=name, local=tr(0, -.462, .056), flat=True)
    # The flight boot: a tall silver greave, a dark foot with a silver toe.
    out, back = limb.sheet([-118, -128, -124, -112], [118, 128, 124, 112], [-.555, -.610, -.720, -.815], .016, .013, 15)
    b.add(vm.merge(out, back), SILVER, shin, at=name)
    keel = [(x, y, z) for y, z, w in ((-.560, .092, .002), (-.640, .112, .010), (-.810, .072, .006), (-.560, .070, .020), (-.640, .078, .028), (-.810, .052, .020)) for x in (-w, w)]
    b.add(k.shard(keel, .004), DARK_S, shin, at=name, flat=True)
    k.boot(b, name, shin, -.95, DARK, toe=SILVER, w=.86, length=.96, top=.190, shaft=.86)
    b.add(k.bar(.074, .010, .008), GLOW, shin, at=name, local=tr(0, -.838, .070) @ rot(x=-24), ao=False)
    # A heel thruster, open to the back.
    f = tr(0, -.800, -.070) @ rot(x=-118)
    b.add(vm.lathe([(.014, -.040), (.028, -.020), (.030, .020), (.036, .052), (.029, .052), (.018, .020)], 14, cap0=True, cap1=False), STEEL_I, shin, at=name, local=f)
    b.add(vm.cylinder(.024, .024, .004, 10), GLOW, shin, at=name, local=f @ tr(0, .026, 0), ao=False)
    b.add(k.shard([(x, y, z) for x in (-.007, .007) for y, z in ((-.640, -.066), (-.700, -.074), (-.660, -.150), (-.630, -.156))], .003), SILVER_S, shin, at=name, flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    pack(b, torso)
    for i in range(2):
        wing(b, i)
        ring(b, i)
    for s, side in ((1, "l"), (-1, "r")):
        leg(b, "leg_" + side, s)
        arm(b, "arm_" + side, s)
    head(b, torso)
