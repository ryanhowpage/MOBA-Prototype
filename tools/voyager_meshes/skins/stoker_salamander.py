"""Salamander (Deep Space): Stoker, a fire salamander on two legs.

A wide wet black mask with round gold eyes sits over the sealed helmet, whose
light shows along the mouth. The heat suit is glossy black hide with bright
yellow patches, and a long thick tail hangs from the belt. The furnace is a
round nest of black stones with three glowing eggs in the embers, the scuttle
a stone bowl of small eggs, and the shovel a scorched stone blade on bone.
"""

import math

import vm
from skinkit import Skin
from skins import _burning as f
from skins import _fire_rock as r
from skins import _powder as p
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.stoker import BODY, GRIP_L, GRIP_R

HIDE, DEEP, BELLY, BONE, STRAP = "1B1A20", "100F13", "3A3638", "DDCDA6", "4A3020"
SLOT, FIRE, HOT = "var:_slot_mat", "var:_fire_mat", "var:_hot_mat"
TAIL, LEGS, TRUNK, MASK = ["var:_spots[%d]" % i for i in range(4)]
STONE = r.mottled("26242B", "57525C", 13.0)
THIGH = k.Skin([(.05, .124, .129), (-.08, .126, .131), (-.22, .116, .121), (-.34, .104, .108), (-.46, .098, .102), (-.54, .102, .106), (-.62, .096, .100), (-.74, .090, .094)], 2.2)


def build(b):
    s = Skin(b, __file__)
    s.swap = lambda c: c
    table = {"hull": HIDE, "trim": HIDE, "accent": STRAP, "B4602F": HIDE, "7E4224": "2C2A31", "5E6266": "2C2A31", "2B2C2F": DEEP, "565049": HIDE, "7A4E2D": STRAP, "43291A": STRAP,
             "8A5730": HIDE, "A06C3C": BONE, "B4BABF": BONE, "C99A4A": BONE, "17171A": DEEP, "25211E": DEEP, "121110": "0C0B0E"}
    s.body(drop=[*range(0, 24), *range(30, 36), *range(39, 41), *range(42, 44), *range(45, 74), *range(78, 88), 95, *range(98, 102), 104, *range(106, 116), *range(120, 130), 137, *range(140, 144), 146, *range(148, 174),
                 *range(175, 210), 212, *range(214, 224), *range(225, 226), *range(228, 254)], change=f.repaint(table))
    mask(s)
    trunk(s)
    limbs(s)
    tail(s)
    nest(s)
    shovel(s)
    bowl(s)


# ------------------------------------------------------------------ the mask

MID = (0, .010, .030)


def face(q):
    q = k.mirror(q)
    d = k.ell(q, (0, .045, .010), (.186, .140, .200))
    d = k.su(d, k.ell(q, (0, -.070, -.020), (.158, .105, .165)), .05)
    d = k.su(d, k.ell(q, (0, .012, .165), (.172, .076, .150)), .06)          # the broad flat snout
    d = k.su(d, k.ell(q, (0, -.078, .130), (.152, .048, .150)), .020)       # the lower jaw
    d = k.su(d, k.ell(q, (.125, .118, .112), (.064, .058, .062)), .030)      # eyes stand proud
    d = k.su(d, k.ell(q, (.120, .082, -.060), (.075, .055, .100)), .040)     # glands behind them
    d = k.ss(d, k.ell(q, (0, -.034, .240), (.205, .016, .180)), .014)        # the wide mouth
    return d


def mask(s):
    pen = s.on("head")
    hide = r.mottled("131217", "2E2C36", 16.0, 2.0)
    yaws = [-84 + 168 * i / 26 for i in range(26)] + [84 + 192 * i / 12 for i in range(12)]
    pen.add(k.sculpt(face, MID, yaws, [-80, -62, -48, -38, -30, -24, -19, -15, -11, -7, -2, 4, 11, 19, 28, 38, 50, 66, 82], .45), hide)
    # The helmet's own light, all along the mouth, and a pale lip under it.
    line = [r.on_field(face, MID, a, -13.0 + 5.0 * (abs(a) / 62) ** 2, .003) for a in range(-62, 63, 8)]
    pen.add(vm.tube(line, .009, 5, [.003] + [.009] * (len(line) - 2) + [.003]), SLOT)
    for q in (-1, 1):
        # Round gold eyes with a dark ring and a slit.
        e = Vector((.125 * q, .125, .115))
        d = Vector((.62 * q, .22, .76)).normalized()
        m = r.aim(e, d)
        pen.add(vm.moved(vm.ellipsoid(.049, .049, .049, 14, 9), tr(.012 * q, .002, .014)), "FFC21Eg", tr(*e))
        eye = e + Vector((.012 * q, .002, .014))
        side = Vector((d.z, 0, -d.x)).normalized()
        up = side.cross(d) * -1
        slit = [eye + (d * math.cos(t) + up * math.sin(t)) * .0495 for t in (-.62, -.3, 0, .3, .62)]
        pen.add(vm.tube(slit, .010, 5, [.003, .010, .013, .010, .003]), "0A090Bn")
        ring = [eye + (d * .52 + (side * math.cos(a) + up * math.sin(a)) * .85) * .050 for a in [2 * math.pi * i / 14 for i in range(15)]]
        pen.add(vm.tube(ring, .008, 5), DEEP)
        # Lids: turned back over the brow at rest.
        lid = s.on("_lid_l" if q > 0 else "_lid_r")
        lid.add(vm.moved(vm.lathe([(.058, -.004), (.054, .018), (.040, .040), (.020, .052), (.0, .056)], 12, False, True), tr(.012 * q, .002, .014) @ rot(x=-34)), hide)
        # Nostrils, and yellow over the glands, the brow and the jaw's corners.
        n = r.on_field(face, MID, 13 * q, -1, .001)
        pen.add(vm.ellipsoid(.010, .007, .008, 6, 4), "08070A", tr(*n))
        for i, (yaw, pitch, wide, high, lean) in enumerate(((122, 26, 30, 13, 12), (24, 40, 13, 9, 30), (66, -34, 14, 8, 10), (34, 8, 8, 5, -20), (160, -22, 12, 10, 0), (98, -12, 10, 7, 0))):
            pen.add(p.field_patch(face, MID, yaw * q, pitch, wide, high, seed=i, lean=lean * q), MASK)
    pen.add(p.field_patch(face, MID, 180, 40, 13, 13, seed=9), MASK)
    # What ties it on: a strap with bone toggles round the back.
    m = tr(0, -.095, -.012)
    pen.add(vm.band(-.014, .014, .166, .176, 2.1, .010, 22), STRAP, m)
    for q in (-1, 1):
        pen.add(vm.cylinder(.012, .012, .050, 7, .004), BONE, tr(.120 * q, -.095, -.150) @ rot(z=90) @ tr(0, -.025, 0))
    # The loose skin of the throat.
    t = s.on("_throat")
    t.add(vm.ellipsoid(.118, .062, .100, 14, 8), r.mottled("4A4440", "6E655A", 22.0), tr(0, .012, -.035))


# ------------------------------------------------------------------ body and limbs

def trunk(s):
    pen, low = s.on("torso"), s.on("torso")
    # Pale belly plates, soft folds lapped downward.
    for i, y in enumerate((.60, .52, .335, .265)):
        a = (30, 34, 40, 40)[i]
        out, back = BODY.sheet(-a, a, [y - .076, y - .040, y], .010 + .002 * i, .014, 8)
        pen.add(vm.merge(out, back), r.mottled("4A4543", "6B625B", 18.0, i))
    # Straps: a wide one across for the nest, held by bone toggles.
    for q in (-1, 1):
        at, n = BODY.on(q * .120, .52, .036)
        pen.add(vm.cylinder(.014, .014, .078, 8, .005), BONE, k.place(at, n) @ rot(z=62 * q) @ tr(0, -.039, 0))
    at, n = BODY.on(0, .150, .040)
    pen.add(vm.moved(vm.torus(.040, .012, 14, 6), rot(x=90)), BONE, k.place(at, n))
    for i, (d, y, w, h, lean) in enumerate(((64, .55, .092, .058, 34), (-60, .59, .062, .046, -24), (-74, .36, .062, .094, 14), (74, .28, .056, .070, -12), (112, .43, .058, .080, 0), (-116, .50, .076, .058, 24),
                                            (134, .25, .080, .050, 16), (-138, .27, .060, .078, 0), (96, .06, .066, .044, 0), (-76, .045, .088, .050, 8), (30, .035, .052, .036, 10), (160, .665, .070, .034, 0))):
        low.add(p.patch(BODY, d, y, w, h, .004, .010, 8, lean, i), TRUNK)


def limbs(s):
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        pen = s.on(name)
        for i, (d, y, w, h) in enumerate(((34, -.13, .058, .092), (-64, -.27, .042, .066), (128, -.16, .072, .076), (-150, -.30, .050, .074), (72, -.50, .050, .052),
                                          (-20, -.58, .046, .070), (160, -.62, .052, .064))):
            pen.add(p.patch(THIGH, d * q, y, w, h, .004, .009, 8, 0, i + 20 * q), LEGS)
        # Three round toes, yellow at the tips.
        for x in (-.058, 0, .058):
            pen.add(vm.ellipsoid(.034, .032, .052, 9, 6), HIDE, tr(x, -.845, .185 - abs(x) * .4))
            pen.add(vm.ellipsoid(.024, .024, .030, 8, 5), LEGS, tr(x, -.842, .215 - abs(x) * .4))
    for w, q in (("l", 1), ("r", -1)):
        up, fore, sh, grip = s.on("_reach_" + w), s.on("_fore_" + w), s.on("arm_" + w), s.on("_grip_" + w)
        U = k.Skin([(.02, .100, .100), (-.18, .092, .094), (-.33, .078, .080)], 2)
        F = k.Skin([(-.03, .086, .088), (-.105, .108, .110), (-.19, .086, .088), (-.262, .070, .072)], 2)
        for i, (d, y, a, h) in enumerate(((60 * q, -.13, .060, .046), (190, -.17, .044, .040))):
            up.add(p.patch(U, d, y, a, h, .003, .009, 8, 0, i), TRUNK)
        for i, (d, y, a, h) in enumerate(((50, -.14, .058, .048), (-90, -.16, .040, .050), (175, -.13, .050, .038))):
            fore.add(p.patch(F, d, y, a, h, .003, .009, 8, 0, i + 5), TRUNK)
        # The shoulder: one smooth hood of hide over the team's rim.
        g = [[(q * (math.cos(a) * .158 * math.cos(math.radians(e)) - .006), .012 + .150 * math.sin(math.radians(e)), math.sin(a) * .166 * math.cos(math.radians(e))) for e in (84, 62, 42, 22, 6)]
             for a in [math.radians(lerp(-112, 112, i / 14)) for i in range(15)]]
        out, back = k.shell(g, .014)
        sh.add(vm.merge(out, back), HIDE)
        for i, (a, e, z) in enumerate(((14, 46, .070), (-62, 36, .046))):
            d = Vector((q * math.cos(math.radians(a)) * math.cos(math.radians(e)), math.sin(math.radians(e)), math.sin(math.radians(a)) * math.cos(math.radians(e))))
            sh.add(vm.ellipsoid(z, z * .74, .014, 10, 5), TRUNK, k.place(Vector((d.x * .158 - q * .006, .012 + d.y * .150, d.z * .166)), d))
        # Yellow finger pads over the shaft.
        grip.add(vm.ellipsoid(.030, .034, .016, 8, 5), TRUNK, tr(.020 * -q, 0, .112))


def tail(s):
    line = r.spline([(0, .010, -.10), (0, -.090, -.230), (.0, -.20, -.31), (.050, -.42, -.42), (.20, -.58, -.47), (.35, -.63, -.43), (.46, -.57, -.36)], 4)
    n = len(line) - 1
    radii = [lerp(.118, .022, (i / n) ** .85) for i in range(n + 1)]
    radii[-1] = .008
    pen = r.chain(s, ["_tail_a", "_tail_b", "_tail_c", "_tail_d"], "hips", line)
    pen.add(vm.tube(line, .1, 12, radii), r.mottled("131217", "2E2C36", 12.0))
    for i in range(3, n):
        d = (line[i + 1] - line[i - 1]).normalized()
        side = d.cross(Vector((0, 1, .2))).normalized()
        up = side.cross(d)
        for a in ((i * 137.5) % 360,):
            o = side * math.cos(math.radians(a)) + up * math.sin(math.radians(a))
            z = radii[i]
            m = k.place(line[i] + o * (z - .004), o)
            pen.add(vm.ellipsoid(max(z * .72, .013), max(z * .50, .011), .014, 9, 4), TAIL, m)


# ------------------------------------------------------------------ the nest

def egg_paint(q):
    """A shell lit from inside, darker in spots."""
    return lambda co: r.blend((1.0, .40, .02), (1.0, .74, .20), .5 + .45 * math.sin(co.x * 70 + q) * math.sin(co.y * 60 - q) + .3 * smoothstep(-.03, .05, co.y))


def nest(s):
    pen = s.on("_pack")
    pen.add(vm.moved(vm.lathe([(.150, .115), (.235, .080), (.275, .020), (.285, -.060), (.262, -.130), (.205, -.150)], 20, True, False), rot(x=90)), STONE)
    for ring, (n, rad, z, size) in enumerate(((11, .252, -.120, .076), (12, .272, -.020, .080), (10, .205, .066, .076))):
        for i in range(n):
            a = 2 * math.pi * (i + .5 * ring) / n
            pen.add(f.chunk(size * (1 + .16 * math.sin(i * 2.7 + ring)), i + ring * 20, (1.0, .95, .80), 9), r.mottled("201E25", "4C4751", 15.0, i), tr(math.sin(a) * rad, math.cos(a) * rad, z), flat=True)
    # Team light: a cord of it between the two rows of stones, all the way round.
    pen.add(vm.moved(vm.torus(.318, .012, 32, 5), rot(x=90)), "team", tr(0, 0, -.072))
    # Embers under the eggs, and charred twigs of bone over the stones.
    for i in range(15):
        a = i * 2.4
        q = .045 * math.sqrt(i + .6)
        pen.add(f.chunk(.044, i + 70, (1, .7, 1), 8), DEEP, tr(math.sin(a) * q, math.cos(a) * q, -.168), flat=True)
    for name, turn, z in (("_egg_a", -24, 1.0), ("_egg_b", 20, .94), ("_egg_c", 86, .98)):
        pen = s.on(name)
        m = tr(0, 0, -.034) @ rot(z=turn) @ scl(z, z, z)
        f.lit(pen, p.egg(.066, .176, 14), egg_paint(turn), m)
        for i, (a, y) in enumerate(((150, .03), (205, -.02), (180, .055), (232, .045), (120, -.03))):
            e = math.radians(a)
            pen.add(vm.ellipsoid(.013, .010, .006, 7, 3), "6E2C08", m @ k.place((math.sin(e) * .063, y, math.cos(e) * .063), (math.sin(e), .1, math.cos(e))))


# ------------------------------------------------------------------ the shovel and the bowl

def shovel(s):
    pen = s.on("_shovel")
    # One long bone: knuckles at both ends, worn thin where he holds it.
    rows = [(-.760, .012), (-.750, .030), (-.715, .036), (-.670, .028), (-.60, .0215), (-.42, .0205), (.14, .0205), (.42, .023), (.56, .030), (.64, .040), (.70, .034), (.74, .010)]
    pen.add(vm.lathe([(q, y) for y, q in rows], 10), r.mottled("C9B78C", "EFE3C4", 24.0))
    for q in (-1, 1):
        pen.add(vm.ellipsoid(.034, .036, .032, 9, 6), "E2D3AC", tr(.026 * q, -.750, 0))
    # A flat blade of scorched stone, chipped round its edge.
    out = [(-.085, .600), (-.150, .650), (-.162, .760), (-.156, .880), (-.160, .985), (-.128, 1.070), (-.060, 1.118), (.0, 1.130), (.066, 1.112), (.126, 1.066), (.160, .990), (.152, .870), (.164, .770), (.146, .652), (.080, .598)]
    pen.add(k.shard(k.slate(out, .026, .018, (0, .86, .044)), .005), r.mottled("35313A", "6C6570", 11.0), flat=True)
    for i, (y, z) in enumerate(((.615, 0), (.650, 0), (.685, 0))):
        pen.add(vm.torus(.042, .010, 12, 5), STRAP, tr(0, y, .004) @ scl(1.0, 1, 1.0))
    for q in (-1, 1):
        pen.add(vm.tube([(.040 * q, .620, .030), (-.030 * q, .690, .036), (.044 * q, .745, .036)], .009, 5), STRAP)
    lip = [(x * 1.01, y + .002, 0) for x, y in out[3:12]]
    s.on("_shovel_edge", like="_shovel").add(vm.tube(lip, .013, 6, [.004] + [.013] * (len(lip) - 2) + [.004]), HOT)
    # Cracks of heat that run in from the edge.
    for pts in (((-.075, 1.095), (-.060, 1.03), (-.082, .97)), ((.090, 1.08), (.066, 1.02), (.078, .95), (.050, .90)), ((.150, .93), (.108, .905))):
        s.on("_shovel_edge", like="_shovel").add(r.crack([(x, y, .030) for x, y in pts], .006), HOT)
    # The load: small eggs on a bed of cinders.
    load = s.on("_load")
    for i, (x, y) in enumerate(((-.070, -.09), (.010, -.12), (.078, -.07), (-.084, .02), (.074, .05), (-.030, .09), (.030, .11))):
        load.add(f.chunk(.036, i + 40, (1, 1, .7), 8), DEEP, tr(x, y, -.012), flat=True)
    for i, (x, y, a) in enumerate(((-.040, -.040, 20), (.040, -.030, -30), (.0, .046, 80))):
        f.lit(load, p.egg(.040, .104, 10), egg_paint(i), tr(x, y, .012) @ rot(z=a))


def bowl(s):
    pen = s.on("_scuttle")
    for i, (x, z, a) in enumerate(((-.040, .030, 30), (.042, .022, -40), (.0, -.044, 10))):
        f.lit(pen, p.egg(.034, .088, 10), egg_paint(i + 4), tr(x, -.012, z) @ rot(x=60, y=a * 3))
    pen.add(vm.tube([(0, -.02, -.108), (.0, .055, -.080), (0, .085, 0), (0, .055, .080), (0, -.02, .108)], .012, 6), BONE)
