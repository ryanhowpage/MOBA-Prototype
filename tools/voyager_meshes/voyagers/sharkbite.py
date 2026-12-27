"""Sharkbite, Fighter / Assassin (Corsa): the repo robot.

Made by Opus 5.6 (Dec 2026). Welded together in Oda Krell's repossession
yard from a wrecked pit droid and a racing sled: shark-gray shells over a
pale belly, a sled's nose cone for a chest with lit gills cut in it, and the
sled's power cell in his back under a dorsal fin. His head is a shark's: a
long snout over a grin of glowing serrated teeth, a scowling light either
side and a red-tipped crest. The right shoulder is the droid's old yellow
one, a weld bead runs down the ribs where the halves meet, fins stand off
his forearms and calves, and his feet and free hand end in chrome claws. The
left gauntlet carries the three red notches Krell painted there. A repo hook
on a chain and a ring of debt tags hang from his belt.

Jarvis, the javelin (in hand and slung) and the warning fin are models of
their own: tools/npc_meshes/npcs/shark_*.py.
"""

import math

import vm
from vm import Vector, lerp, rot, tr
from voyagers import _shark as s
from voyagers import o6kit as k
from voyagers._shark import BLACK, BRASS, CHROME, FRAME, IRON, RED, STEEL, WHITE, YELLOW, Pen, across, rows, side_on

HULL, BELLY = "7E8B97", "F0EEE6"  # shark gray above, pale below
VISOR, TOOTH, BLOOD = "var:_visor_mat", "var:_tooth_mat", "var:_blood_mat"
MOUTH = "2A1013"
GRIP = "5D6771"  # his fingers, lighter than the javelin in them


class Limb(Pen):
    """A Pen that builds everything on one node a little thicker or thinner."""

    def __init__(self, b, at, rule, size):
        super().__init__(b, at, rule)
        self.size = vm.scl(size, 1, size)

    def __call__(self, bm, color, local=None, *a, **kw):
        super().__call__(bm, color, self.size @ local if local is not None else self.size, *a, **kw)

    def lit(self, bm, role, local=None, flat=True):
        super().lit(bm, role, self.size @ local if local is not None else self.size, flat)


def lathe(profile, segs=14):
    return vm.lathe(profile, segs)


def snout(stations, w=.006):
    """Sections (z, half width, top, bottom), rounded over the top."""
    out = []
    for z, w_, top, bot in sorted(stations):
        h = top - bot
        half = [(w_ * .80, bot), (w_, bot + .22 * h), (w_ * .93, bot + .58 * h), (w_ * .62, bot + .90 * h), (w_ * .22, top)]
        out.append((z, half + [(-x, y) for x, y in reversed(half)]))
    bm = k.sweep([(0, 0, z) for z, _ in out], (1, 0, 0), [o for _, o in out])
    return k.bevel(bm, w) if w else bm


# ------------------------------------------------------------------ body

def body(b):
    hips, torso = b.bone("hips"), b.bone("torso")
    waist = vm.split(torso, hips, .10, .12)
    h, w, p = Pen(b, "torso", hips), Pen(b, "torso", waist), Pen(b, "torso", torso)

    # Pelvis: a dark yoke with a pale plate in front and a tail stub behind.
    h(rows([(-.085, .150, .110), (-.045, .235, .165), (.035, .245, .170), (.060, .180, .130)], .040, .006), FRAME)
    h(k.shard([(x * a, y, z) for x in (-1, 1) for a, y, z in ((.086, .050, .078), (.078, .030, .104), (.052, -.045, .108), (.030, -.105, .082), (.030, -.105, .060), (.070, .050, .070))], .005), BELLY)
    h(side_on([(-.075, .055), (-.105, .040), (-.185, -.045), (-.215, -.120), (-.150, -.070), (-.080, -.050)], .060, .010), HULL)
    for x in (-1, 1):
        h(across(.050, .050, 12, .006), STEEL, tr(.118 * x, .0, .0), "steel", False)
        h(across(.024, .058, 8), BLACK, tr(.118 * x, .0, .0), "plain", False)

    # Waist: a ribbed column with two rams, belly plates down the front.
    for i in range(5):
        y = .060 + i * .030
        w(lathe([(.062, y - .013), (.078, y - .005), (.078, y + .005), (.062, y + .013)], 14), BLACK if i % 2 else FRAME, vm.scl(1.12, 1, .90), "plain", False)
    for x in (-1, 1):
        w(vm.tube([(.098 * x, .035, -.020), (.112 * x, .215, -.028)], .011, 7), STEEL, None, "metal", False)
        h(vm.tube([(.096 * x, .020, -.020), (.105 * x, .120, -.024)], .017, 7), FRAME, None, "ink", False)
    for i in range(3):
        y = .085 + i * .050
        a = .068 + i * .010
        plate = k.shard([(x * q, yy, zz) for x in (-1, 1) for q, yy, zz in ((a, -.030, .070), (a * .80, -.033, .096), (a * 1.08, .030, .072), (a * .86, .030, .102))], .004)
        w(plate, BELLY, tr(0, y, .004 + i * .003))

    # Team light all the way round under the ribs.
    p.lit(rows([(.214, .278, .214), (.252, .290, .224)], .052, .006), "team")
    p(rows([(.196, .250, .186), (.214, .292, .228), (.215, .22, .17)], .052), FRAME)

    # Ribs: a dark cage under the sled's nose cone.
    p(rows([(.250, .270, .205), (.300, .300, .222), (.560, .330, .220), (.640, .235, .165), (.672, .150, .120)], .058, .006), FRAME)
    # The nose cone, two halves meeting in a keel down the chest. Gray above,
    # the pale underside showing below.
    for x in (-1, 1):
        def side(pts):
            return [(q * x, y, z) for q, y, z in pts]
        top = [(.006, .612, .108), (.006, .470, .178), (.006, .418, .176), (.150, .612, .094), (.176, .520, .108), (.170, .430, .106), (.120, .404, .136),
               (.006, .600, .070), (.150, .600, .060), (.170, .430, .070), (.006, .418, .080), (.120, .404, .080)]
        p(k.shard(side(top), .008), HULL)
        low = [(.005, .404, .168), (.005, .272, .134), (.112, .394, .132), (.150, .400, .110), (.148, .300, .100), (.110, .268, .112), (.005, .404, .080), (.150, .400, .070), (.148, .300, .070), (.005, .268, .080), (.110, .268, .070)]
        p(k.shard(side(low), .006), BELLY)
        # Gills: three lit slashes cut into the gray half, dark lips round them.
        n = (Vector((.150 * x, .612, .094)) - Vector((.006 * x, .470, .178))).cross(Vector((.170 * x, .430, .106)) - Vector((.006 * x, .470, .178)))
        n = n if n.z > 0 else -n
        for i in range(3):
            c = Vector((lerp(.066, .138, i / 2) * x, .478 + .008 * i, lerp(.1475, .1200, i / 2)))
            m = k.place(c, n) @ rot(z=-16 * x)
            p(k.block(.021, .098 - i * .008, .014, .004), BLACK, m, "plain")
            p.lit(k.bar(.010, .080 - i * .008, .020), VISOR, m)
        # Collar bones and shoulder sockets.
        p(vm.tube([(.050 * x, .640, .070), (.130 * x, .628, .066), (.200 * x, .600, .030)], .014, 7), STEEL, None, "metal", False)
        p(across(.052, .070, 12, .006), IRON, tr(.178 * x, .590, .0), "steel", False)
        # Flank plates with a vent.
        f = tr(.168 * x, .440, -.010) @ rot(y=90 * x) @ rot(x=4)
        p(k.plate([(-.075, -.110), (.060, -.110), (.082, -.030), (.078, .080), (-.085, .080)], .024, .006), HULL, f)
        for i in range(3):
            p(k.bar(.070, .010, .010), BLACK, f @ tr(-.005, -.065 + i * .026, .010) @ rot(x=-20), "plain")
    # A brass weld bead where the two donors were joined, a little off true.
    bead = [Vector((.004 * math.sin(i * 1.9), y, z)) for i, (y, z) in enumerate(((.606, .113), (.572, .130), (.536, .149), (.503, .166), (.470, .183), (.440, .182), (.414, .180)))]
    fine = [bead[i].lerp(bead[i + 1], t) for i in range(len(bead) - 1) for t in (0, .5)] + [bead[-1]]
    p(vm.tube(fine, .006, 5, [.0078 if i % 2 else .0050 for i in range(len(fine))]), BRASS, None, "metal", False)
    # Yard stencil on the left of the chest: a repo stamp in yellow.
    n = (Vector((.150, .612, .094)) - Vector((.006, .470, .178))).cross(Vector((.170, .430, .106)) - Vector((.006, .470, .178)))
    n = n if n.z > 0 else -n
    m = k.place(Vector((.092, .565, .1235)), n)
    for i, wd in enumerate((.070, .046)):
        p(k.bar(wd, .010, .004), YELLOW, m @ tr((.070 - wd) / 2 * -1, -i * .017, .004), "plain", ao=False)

    # Neck: rings and two cables up into the skull.
    p(lathe([(.080, .655), (.088, .668), (.078, .690), (.060, .700)], 14), FRAME, None, "ink", False)
    p(lathe([(.050, .680), (.050, .745)], 10), BLACK, None, "plain", False)

    # Back: a spine of plates, the sled's power cell in its cradle, the fin.
    p(k.shard([(x * a, y, z) for x in (-1, 1) for a, y, z in ((.150, .600, -.090), (.165, .450, -.092), (.120, .300, -.090), (.050, .620, -.122), (.060, .450, -.136), (.045, .300, -.122), (.150, .600, -.06), (.165, .45, -.06), (.120, .30, -.06))], .008), HULL)
    cell = tr(0, .345, -.118) @ rot(z=90)
    p(vm.moved(vm.lathe([(.030, -.090), (.052, -.082), (.052, -.050), (.038, -.046)], 14), rot()), STEEL, cell, "steel", False)
    p(vm.moved(vm.lathe([(.038, .046), (.052, .050), (.052, .082), (.030, .090)], 14), rot()), STEEL, cell, "steel", False)
    p.lit(vm.cylinder(.040, .040, .100, 14), "core", cell @ tr(0, -.050, 0), False)
    for i in range(3):
        p(vm.torus(.043, .005, 14, 5), FRAME, cell @ tr(0, -.027 + i * .027, 0), "plain", False)
    for x in (-1, 1):
        p(vm.tube([(.088 * x, .345, -.120), (.125 * x, .380, -.118), (.130 * x, .470, -.105), (.095 * x, .560, -.110)], .010, 6), BLACK, None, "plain", False)
        p(k.block(.022, .110, .030, .005), IRON, tr(.066 * x, .345, -.145) @ rot(x=0), "metal")
    # Dorsal fin: gray, chrome along the front, a bite out of the back edge.
    fin = [(-.095, .650), (-.150, .668), (-.232, .690), (-.318, .752), (-.300, .672), (-.270, .640), (-.282, .612), (-.250, .598), (-.232, .560), (-.190, .512), (-.110, .490)]
    p(side_on(fin, .046, .008, (-.10, .56, -.32, .75, .35)), HULL)
    p(k.bevel(k.sweep([(0, .652, -.094), (0, .672, -.152), (0, .697, -.236), (0, .762, -.328)], (1, 0, 0), [k.chamfered(a, d, .006) for a, d in ((.052, .034), (.048, .032), (.036, .026), (.012, .012))]), .002), CHROME, None, "steel")
    p.lit(k.sweep([(0, .7385, -.311), (0, .690, -.302), (0, .664, -.291)], (1, 0, 0), [k.chamfered(a, .012, .003) for a in (.014, .024, .018)]), BLOOD)


# ------------------------------------------------------------------ head

def mouth(z0, n, grow=0.0, wide=.104, reach=.152):
    """Points round the grin, from his right to his left: (x, z, yaw, rise)."""
    out = []
    for i in range(n):
        a = math.radians(lerp(-88, 88, i / (n - 1)))
        x, z = math.sin(a) * (wide + grow), z0 + math.cos(a) * (reach + grow)
        nx, nz = math.sin(a) / wide, math.cos(a) / reach
        out.append((x, z, math.degrees(math.atan2(nx, nz)), .030 * abs(math.sin(a)) ** 2.2))
    return out


def head(b):
    p = Pen(b, "head")
    # Skull and snout: gray over a grin, the nose well past the teeth.
    p(snout([(-.150, .058, .112, -.010), (-.118, .092, .152, -.028), (-.050, .112, .176, -.020), (.030, .113, .172, .044), (.105, .098, .146, .052),
                  (.165, .072, .118, .056), (.212, .046, .096, .060), (.240, .022, .084, .066)], .007), HULL)
    # Dark inside of the mouth, following the grin.
    g = mouth(.018, 11, -.040)
    p(k.sweep([(x, .004 + r, z) for x, z, _, r in g], (0, 1, 0), [k.chamfered(.104, .040, .008)] * len(g)), MOUTH, None, "plain", ao=False)
    p(k.block(.150, .080, .130, .012), BLACK, tr(0, .000, -.020), "plain")
    # Lower jaw: pale, square at the hinge, narrow at the chin.
    jaw = snout([(-.105, .078, -.022, -.100), (-.040, .094, -.028, -.118), (.040, .096, -.040, -.120), (.110, .078, -.042, -.112), (.160, .044, -.046, -.096), (.178, .024, -.050, -.084)], .006)
    p(jaw, BELLY)
    # A steel lip along each row of teeth.
    lip = mouth(.018, 13, .004)
    for y, c, d in ((.058, STEEL, .016), (-.042, IRON, .014)):
        p(k.sweep([(x, y + r * (1.0 if y > 0 else 1.2), z) for x, z, _, r in lip], (0, 1, 0), [k.chamfered(.014, d, .003)] * len(lip)), c, None, "metal")
    # The teeth: two serrated rows, meeting like a zip, and the light behind.
    for row, n in ((0, 10), (1, 9)):
        for i in range(n):
            t = (i + .5) / n if row == 0 else (i + .5) / n
            a = math.radians(lerp(-80, 80, t))
            x, z = math.sin(a) * .105, .018 + math.cos(a) * .153
            yaw = math.degrees(math.atan2(math.sin(a) / .105, math.cos(a) / .153))
            r = .030 * abs(math.sin(a)) ** 2.2
            big = 1.0 if i % 2 == row % 2 else .84
            if row == 0:
                p.lit(s.tooth(.036, .058 * big, .014), TOOTH, tr(x, .054 + r, z) @ rot(y=yaw))
            else:
                p.lit(vm.moved(s.tooth(.034, .046 * big, .012), rot(x=180)), TOOTH, tr(x * .97, -.038 + r * 1.2, z - .005) @ rot(y=yaw))
    glow = mouth(.018, 11, -.012)
    p.lit(k.sweep([(x, -.002 + r * 1.1, z) for x, z, _, r in glow], (0, 1, 0), [k.chamfered(.012, .008, .002)] * len(glow)), VISOR)
    for x in (-1, 1):
        # Eyes: a slot, a scowling light, a heavy brow.
        q, d = Vector((.0975 * x, .112, .092)), Vector((x, .45, .55))
        m = k.place(q, d)
        socket = [(-.046 * x, -.016), (.050 * x, -.024), (.056 * x, .004), (-.040 * x, .026)]
        p(k.plate(socket if x > 0 else socket[::-1], .018, .004), BLACK, m, "plain")
        eye = [(-.030 * x, -.006), (.040 * x, -.018), (.046 * x, -.008), (-.026 * x, .014)]
        p.lit(vm.slab(eye if x > 0 else eye[::-1], .024, .002, 1), VISOR, m)
        brow = [Vector((.106 * x, .146, .020)), Vector((.104 * x, .143, .082)), Vector((.081 * x, .126, .136)), Vector((.064 * x, .111, .164))]
        p(k.bevel(k.sweep(brow, (x * .8, .6, 0), [k.chamfered(a, c, .005) for a, c in ((.022, .020), (.034, .024), (.028, .020), (.012, .010))]), .002), CHROME, None, "steel")
        # Nostril, cheek gills, jaw hinge.
        p(k.bar(.010, .024, .008), BLACK, k.place(Vector((.050 * x, .102, .190)), Vector((x, .7, .3))) @ rot(z=30 * x), "plain")
        for i in range(3):
            g = k.place(Vector((.1085 * x, .082 - .002 * i, -.026 - i * .030)), Vector((x, .10, -.03 - .10 * i)))
            p(k.bar(.017, .076 - i * .010, .010), BLACK, g @ rot(z=10 * x), "plain")
            p.lit(k.bar(.008, .058 - i * .010, .016), VISOR, g @ rot(z=10 * x))
        p(across(.030, .030, 12, .004), STEEL, tr(.094 * x, -.046, -.072), "steel", False)
        p(across(.013, .036, 6), BLACK, tr(.094 * x, -.046, -.072), "plain", False)
    # Crest: a swept fin in chrome, tipped red, with a nick in it.
    crest = [(.062, .140), (.010, .196), (-.060, .262), (-.150, .335), (-.128, .272), (-.112, .252), (-.122, .236), (-.110, .205), (-.106, .150)]
    p(side_on(crest, .036, .007, (0, .16, -.15, .33, .35)), HULL)
    p(k.bevel(k.sweep([(0, .150, .066), (0, .203, .011), (0, .268, -.062), (0, .322, -.130)], (1, 0, 0), [k.chamfered(a, d, .005) for a, d in ((.044, .026), (.038, .024), (.026, .018), (.014, .012))]), .002), CHROME, None, "steel")
    p.lit(side_on([(-.096, .291), (-.156, .341), (-.134, .278)], .030, .004), BLOOD)
    # Center line down the snout, rivets either side.
    p(k.sweep([(0, .1765, .030), (0, .1510, .105), (0, .1230, .165), (0, .0995, .214)], (1, 0, 0), [k.chamfered(a, .006, .001) for a in (.022, .020, .015, .008)]), YELLOW, None, "plain")
    # Back of the skull: a cable port.
    p(vm.moved(vm.cylinder(.034, .030, .020, 12, .003), rot(x=-90)), IRON, tr(0, .050, -.146), "metal", False)


# ------------------------------------------------------------------ limbs

def claw_hand(p, side, m):
    """A free mechanical hand: palm, three clawed fingers and a thumb."""
    p(k.shard([(x * w_, y, z * d) for x in (-1, 1) for z in (-1, 1) for w_, y, d in ((.017, .015, .026), (.024, -.012, .040), (.020, -.062, .043), (.012, -.078, .036))], .004), FRAME, m)
    p(k.block(.012, .050, .060, .004), IRON, m @ tr(.024 * side, -.030, 0), "metal")
    for i, z in enumerate((.031, .0, -.031)):
        pts = [(0, -.070, z), (.012 * side, -.105, z * 1.20), (-.002 * side, -.138, z * 1.32)]
        p(k.sweep(pts, (0, 0, 1), [k.chamfered(.022, d, .005) for d in (.024, .022, .018)]), FRAME, m)
        p(vm.moved(vm.cylinder(.0135, .0135, .026, 8), rot(x=90)), STEEL, m @ tr(pts[1][0], pts[1][1], pts[1][2] - .013), "metal", False)
        c = Vector(pts[2])
        p(vm.tube([c, c + Vector((-.012 * side, -.024, .001)), c + Vector((-.032 * side, -.044, .002))], .009, 6, [.0105, .008, .0015]), CHROME, m, "steel", False)
    th = [(-.004 * side, -.018, .036), (-.012 * side, -.050, .066), (-.024 * side, -.080, .068)]
    p(k.sweep(th, (1, 0, 0), [k.chamfered(.024, d, .005) for d in (.024, .022, .016)]), FRAME, m)
    p(vm.tube([th[2], (-.034 * side, -.100, .064), (-.046 * side, -.114, .056)], .008, 6, [.0095, .007, .0015]), CHROME, m, "steel", False)


def pole_hand(p, m):
    """The right fist, closed round the javelin (+Y through the origin)."""
    p(k.block(.074, .086, .034, .008), FRAME, m @ tr(.006, .0, -.044))
    p(k.block(.050, .062, .016, .004), IRON, m @ tr(.006, 0, -.064), "metal")
    for i in range(4):
        y = -.034 + i * .0225
        path = [(-.036, -.036), (-.044, .004), (-.026, .034), (.008, .038), (.026, .020)]
        p(k.sweep([(x, y, z) for x, z in path], (0, 1, 0), [k.chamfered(.020, d, .005) for d in (.022, .021, .019, .017, .012)]), FRAME, m, "ink" if i in (0, 3) else "plain")
        p(k.bar(.012, .013, .012), STEEL, m @ tr(-.046, y, .004), "metal")
    p(k.sweep([(.040, .012, -.036), (.046, .016, .006), (.024, .020, .036), (-.004, .022, .046)], (0, 1, 0), [k.chamfered(.024, d, .005) for d in (.022, .021, .018, .010)]), FRAME, m)


def forearm_fin(p, x, z):
    """A swept fin standing off the outside back of a forearm."""
    fin = [(.030, -.330), (-.010, -.300), (-.075, -.262), (-.118, -.212), (-.112, -.290), (-.085, -.355), (-.010, -.440), (.030, -.440)]
    m = tr(.034 * x, 0, z - .040) @ rot(y=-38 * x)
    p(side_on(fin, .026, .005, (0, -.38, -.115, -.22, .4)), HULL, m)
    p(k.sweep([(0, -.322, .020), (0, -.292, -.012), (0, -.254, -.077), (0, -.202, -.121)], (1, 0, 0), [k.chamfered(a, d, .004) for a, d in ((.032, .016), (.030, .016), (.022, .013), (.008, .008))]), CHROME, m, "steel")


def arm(b, name, x):
    left = x > 0
    if left:
        up, fo = b.arm(name, -.285)
        u, f = Pen(b, name, up), Pen(b, name, fo)
        z = .0
    else:  # the javelin follows the straight arm, so this one has no elbow
        u = f = Pen(b, name, b.bone(name))
        z = -.034  # the forearm runs behind the javelin's pole
    # Shoulder.
    u(vm.ellipsoid(.062, .062, .062, 14, 10), FRAME, None, "ink", False)
    if left:
        # The sled's: a gray fin-backed cowl with a pale rim.
        cowl = [(q * x, y, zz) for zz in (-1, 1) for q, y, zz in ((-.030, .078, .050 * zz), (.045, .072, .056 * zz), (.098, .012, .066 * zz), (.100, -.070, .060 * zz), (.070, -.092, .064 * zz), (-.035, .030, .082 * zz), (.040, .020, .092 * zz), (.062, -.082, .078 * zz))]
        u(k.shard(cowl, .008), HULL)
        u(k.bevel(k.sweep([(.066 * x, -.094, -.074), (.100 * x, -.080, -.050), (.106 * x, -.078, .0), (.100 * x, -.080, .050), (.066 * x, -.094, .074)], (0, 1, 0), k.chamfered(.030, .020, .005)), .002), BELLY)
        u.lit(k.sweep([(.030 * x, .034, .0905), (.074 * x, -.022, .0815), (.080 * x, -.055, .076)], (.55, .83, 0), k.chamfered(.012, .008, .002)), "team")
        u.lit(k.sweep([(.030 * x, .034, -.0905), (.074 * x, -.022, -.0815), (.080 * x, -.055, -.076)], (.55, .83, 0), k.chamfered(.012, .008, .002)), "team")
        for i in range(3):  # tooth marks from the day he met Jarvis
            u(k.bar(.009, .040 - i * .007, .008), BLACK, k.place(Vector((.0745 * x, .044, -.022 + i * .022)), Vector((.66 * x, .75, 0))) @ rot(z=16), "plain")
    else:
        # The pit droid's: a square yellow pad with a black stripe and a dent.
        u(rows([(-.075, .115, .170), (-.045, .150, .190), (.050, .140, .180), (.078, .090, .130)], .034, .007), YELLOW, tr(.036 * x, 0, 0) @ rot(z=-10 * x))
        g = tr(.036 * x, 0, 0) @ rot(z=-10 * x)
        for zz in (-.030, .030):
            u(rows([(-.046, .153, .024), (.050, .143, .024), (.080, .093, .022)], .006), BLACK, g @ tr(0, 0, zz), "plain")
        u(rows([(-.094, .118, .168), (-.074, .128, .178)], .034), FRAME, g)
        u.lit(k.bar(.008, .012, .150), "team", g @ tr(.071 * x, -.064, 0))
        u.bolts([(zz, .030, .0) for zz in (-.066, .066)], g @ tr(.073 * x, 0, 0) @ rot(y=90 * x), .009)
    # Upper arm: a strut and a ram.
    u(lathe([(.030, -.050), (.040, -.075), (.036, -.200), (.030, -.245)], 12), FRAME, tr(0, 0, z * .5), "ink", False)
    u(k.shard([(q * x, y, zz) for zz in (-.030, .030) for q, y in ((.026, -.100), (.050, -.110), (.050, -.200), (.030, -.225))], .005), BELLY, tr(0, 0, z * .5))
    u(vm.tube([(-.034 * x, -.080, z * .5), (-.032 * x, -.260, z)], .010, 7), STEEL, None, "metal", False)
    # Elbow.
    e = tr(0, -.285, z)
    f(across(.043, .088, 14, .006), STEEL, e, "steel", False)
    f(across(.020, .100, 8), BLACK, e, "plain", False)
    # Forearm: gray shell outside, pale inside, a chrome cuff.
    f(lathe([(.030, -.300), (.036, -.330), (.034, -.480)], 10), BLACK, tr(0, 0, z), "plain", False)
    r = 1.0 if left else .84
    shell = rows([(-.312, .070, .078), (-.345, .106 * r, .112 * r), (-.430, .104 * r, .110 * r), (-.490, .082 * r, .088 * r)], .030, .006)
    f(shell, HULL, tr(0, 0, z))
    f(k.shard([(q * -x, y, zz * r) for zz in (-.034, .034) for q, y in ((.040 * r, -.340), (.060 * r, -.350), (.060 * r, -.425), (.042 * r, -.470))], .005), BELLY, tr(0, 0, z))
    f(rows([(-.486, .076 * r, .080 * r), (-.496, .090 * r, .094 * r), (-.522, .090 * r, .094 * r), (-.532, .070 * r, .074 * r)], .026, .004), CHROME, tr(0, 0, z), "steel")
    forearm_fin(f, x, z)
    if left:
        # The tally: three red notches on a pale panel, seen from the front.
        t = tr(0, -.392, .056) @ rot(x=1)
        f(k.plate(k.chamfered(.084, .100, .014), .012, .003), BLACK, t, "plain")
        for i in range(3):
            f.lit(k.bar(.066, .013, .012), BLOOD, t @ tr(0, .030 - i * .030, .004) @ rot(z=18))
        f(vm.ellipsoid(.028, .028, .028, 10, 8), IRON, tr(0, -.545, 0), "plain", False)
        claw_hand(f, x, tr(0, -.560, 0))
    else:
        f(vm.tube([(0, -.520, z), (0, -.575, z - .012), (.004, -.612, z + .004)], .026, 8), IRON, None, "plain", False)
        pole_hand(f, tr(0, -.620, .030))


def leg(b, name, x):
    knee_y, ankle_y = -.440, -.820
    thigh, shin = b.leg(name, knee_y, ankle_y)
    t, sh = Limb(b, name, thigh, 1.20), Limb(b, name, shin, 1.16)
    # Thigh: a strut, a pale shell in front, a gray one outside.
    t(vm.ellipsoid(.054, .054, .054, 12, 8), FRAME, tr(0, -.010, 0), "ink", False)
    t(lathe([(.034, -.030), (.044, -.080), (.036, -.330), (.030, -.400)], 12), FRAME, None, "ink", False)
    t(k.shard([(q * w_, y, zz) for q in (-1, 1) for w_, y, zz in ((.048, -.070, .030), (.030, -.066, .066), (.056, -.170, .034), (.034, -.170, .080), (.040, -.335, .030), (.022, -.345, .062))], .006), BELLY)
    t(k.shard([(q * x, y, zz) for q, y, zz in ((.034, -.060, -.048), (.034, -.060, .034), (.062, -.110, -.040), (.066, -.110, .030), (.070, -.210, -.036), (.070, -.210, .026), (.046, -.320, -.030), (.046, -.320, .018), (.030, -.340, -.02), (.030, -.340, .01), (.03, -.2, -.055), (.03, -.2, .045))], .006), HULL)
    t(vm.tube([(-.010 * x, -.090, -.056), (-.006 * x, -.370, -.052)], .012, 7), STEEL, None, "metal", False)
    t(vm.tube([(-.010 * x, -.080, -.056), (-.008 * x, -.230, -.054)], .019, 7), BLACK, None, "plain", False)
    # Knee.
    kn = tr(0, knee_y, 0)
    sh(across(.050, .100, 14, .007), STEEL, kn, "steel", False)
    sh(across(.024, .114, 8), BLACK, kn, "plain", False)
    sh(k.shard([(q * w_, y, zz) for q in (-1, 1) for w_, y, zz in ((.026, .040, .050), (.036, .000, .058), (.022, .006, .080), (.024, -.052, .058), (.012, -.050, .072))], .005), HULL, kn)
    # Shin: a gray greave with a pale edge, and a fin off the calf.
    sh(lathe([(.030, -.470), (.034, -.560), (.026, -.800)], 10), FRAME, None, "plain", False)
    sh(rows([(-.480, .060, .066, .008), (-.515, .096, .104, .008), (-.610, .092, .106, .006), (-.745, .064, .074, .008), (-.775, .050, .060, .010)], .028, .006), HULL)
    sh(k.shard([(q * w_, y, zz) for q in (-1, 1) for w_, y, zz in ((.026, -.520, .054), (.016, -.518, .070), (.030, -.600, .056), (.016, -.600, .076), (.016, -.740, .040), (.010, -.735, .054))], .004), BELLY)
    fin = [(-.030, -.500), (-.085, -.520), (-.150, -.500), (-.182, -.462), (-.180, -.540), (-.135, -.620), (-.050, -.690), (-.028, -.660)]
    m = rot(y=-22 * x)
    sh(side_on(fin, .028, .005, (-.03, -.6, -.18, -.47, .4)), HULL, m)
    sh(k.sweep([(0, -.494, -.040), (0, -.512, -.086), (0, -.491, -.152), (0, -.452, -.187)], (1, 0, 0), [k.chamfered(a, d, .004) for a, d in ((.034, .016), (.032, .016), (.022, .013), (.008, .008))]), CHROME, m, "steel")
    # Ankle and foot: a splayed paddle, three chrome claws and a spur.
    sh(across(.034, .078, 12, .005), STEEL, tr(0, ankle_y, .0), "steel", False)
    foot = k.shard([(q * w_, y, zz) for q in (-1, 1) for w_, y, zz in ((.030, -.835, -.055), (.036, -.905, -.070), (.034, -.838, .030), (.046, -.905, .020), (.056, -.876, .110), (.064, -.905, .125), (.030, -.835, .000))], .007)
    sh(foot, FRAME)
    sh(k.shard([(q * w_, y, zz) for q in (-1, 1) for w_, y, zz in ((.026, -.826, -.010), (.032, -.838, .040), (.050, -.866, .118), (.034, -.848, .118), (.040, -.862, .010), (.018, -.820, .030))], .005), HULL)
    sh(k.plate([(-.040, -.075), (.040, -.075), (.050, .020), (.068, .130), (-.068, .130), (-.050, .020)], .016, .003), BLACK, tr(0, -.912, 0) @ rot(x=90) @ vm.scl(1, 1, 1), "plain")
    for i, a in enumerate((-20, 0, 20)):
        c = tr((i - 1) * .043, -.885, .105 + (.012 if i == 1 else 0)) @ rot(y=a)
        sh(k.block(.034, .036, .050, .006), IRON, c, "metal")
        sh(vm.tube([(0, .002, .016), (0, .002, .046), (0, -.016, .082)], .012, 6, [.0165, .013, .002]), CHROME, c, "steel", False)
    sh(vm.tube([(0, -.880, -.055), (0, -.876, -.085), (0, -.900, -.116)], .012, 6, [.017, .013, .002]), CHROME, None, "steel", False)


# ------------------------------------------------------------------ belt

def belt(b):
    # The repo chain and its tow hook, off his left hip.
    p = Pen(b, "_chain")
    p(k.block(.080, .030, .034, .005), IRON, tr(-.030, .006, .006), "ink")
    links = []
    for i in range(5):
        link = vm.deform(vm.torus(.0135, .0046, 10, 5), lambda co: Vector((co.x, co.y, co.z * 1.45)))
        links.append(vm.moved(link, tr(0, -.022 - i * .029, .010) @ rot(y=90 * (i % 2)) @ rot(x=90)))
    p(vm.merge(*links), STEEL, None, "metal", False)
    p(k.block(.026, .024, .022, .004), IRON, tr(0, -.172, .010), "ink")
    hook = [(0, -.180), (0, -.204), (.022, -.218), (.030, -.242), (.016, -.264), (-.012, -.265), (-.028, -.245), (-.026, -.230)]
    p(vm.tube([(q, y, .010) for q, y in hook], .009, 7, [.009, .009, .010, .011, .011, .009, .007, .003]), YELLOW, None, "ink", False)
    # Debt tags on a ring, off his right.
    p = Pen(b, "_tags")
    p(k.block(.080, .026, .030, .005), IRON, tr(.036, .014, .0), "ink")
    p(vm.moved(vm.torus(.020, .0042, 12, 5), tr(0, -.010, 0) @ rot(z=90)), STEEL, None, "metal", False)
    for i, (c, a, ln) in enumerate(((WHITE, -16, .085), (RED, 4, .100), (YELLOW, 22, .078))):
        m = tr(-.004 - i * .007, -.026, 0) @ rot(x=a) @ rot(y=90)
        card = [(-.021, -ln), (.021, -ln), (.021, -.014), (.010, .0), (-.010, .0), (-.021, -.014)]
        p(k.plate(card, .005, .001), c, m, "ink" if i == 1 else "plain")
        for j in range(2):
            p(k.bar(.026, .005, .008), BLACK, m @ tr(0, -.034 - j * .016, 0), "plain")


def build(b: vm.Build):
    for n in b.rig["nodes"]:  # the splash ring, the warning ring, Jarvis's wake
        if n["class"].startswith("Mesh") and n.get("role") in ("var:_splash_mat", "var:_wake_mat"):
            b.keep_part(n["path"])
    ring = b.joints["_fin_ring"]
    b.keep_part(ring + "/1")
    body(b)
    head(b)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    belt(b)
