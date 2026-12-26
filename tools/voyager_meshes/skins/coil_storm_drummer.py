"""Storm Drummer (Deep Space): Coil.

The thunder god of the temple gates. Seven lacquered drums ride a gold hoop
(_hoop, _drums[0..6]) behind his back, their three-comma crests lit by his own
coils; a horned storm mask with tusks sits over the sealed helmet, with hair
swept up (_hair) and a beard carved as cloud (_beard); more carved clouds and a
twisted shrine rope go round his waist (_clouds_f, _clouds_b); each fist holds
a drumstick (_stick_l, _stick_r).
"""

import math

import vm
from skinkit import Skin, curve, turned
from skins._court import blend, slim
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

GOLD, GOLD_D = "E3B04A", "A8752A"
LACQUER, LACQUER_D = "A8262C", "5E1420"
HIDE = "F4EAD2"
CLOUD, CLOUD_D = "F4F1EA", "8FA9CF"
NAVY, SKY, ICE = "14264E", "2E7FD0", "A6E6FF"
WOOD, WOOD_D = "C98A4E", "8A5428"
MASK, MASK_D = "2F62A8", "16305E"


# ------------------------------------------------------------------ the drums

def comma(r, turn, depth=.012):
    """One comma of the crest: a round head whose tail follows the rim."""
    n, pts = 7, []
    for i in range(n + 1):  # outer edge, tail to head
        a = lerp(118, 0, i / n)
        q = lerp(.93, .84, (i / n) ** 2)
        pts.append((r * q * math.cos(math.radians(a)), r * q * math.sin(math.radians(a))))
    for i in range(1, 6):  # round the head, back under the tail
        a = math.radians(-36 * i)
        pts.append((r * (.51 + .33 * math.cos(a)), r * .33 * math.sin(a)))
    for i in range(4):
        a = lerp(24, 100, i / 3)
        q = lerp(.30, .84, (i / 3) ** .55)
        pts.append((r * q * math.cos(math.radians(a)), r * q * math.sin(math.radians(a))))
    c, s_ = math.cos(math.radians(turn)), math.sin(math.radians(turn))
    return vm.slab([(x * c - y * s_, x * s_ + y * c) for x, y in pts], depth, 0)


def drum(s, i):
    pen = s.on("_drums[%d]" % i)
    a = -123 + 41 * i
    face = rot(x=90)  # a lathe's Y becomes the drum's Z
    r, h = .178, .115
    pen.add(turned([(r * .92, -h), (r * 1.08, -h * .45), (r * 1.11, 0), (r * 1.08, h * .45), (r * .92, h)], 16), lambda co: blend(LACQUER, LACQUER_D, abs(co.y) / h * .8), face)
    for q in (-1, 1):
        rim = turned([(r * .94, q * h * .74), (r * 1.10, q * h * .74), (r * 1.12, q * h * 1.02), (r * 1.02, q * h * 1.16), (r * .88, q * h * 1.10), (r * .94, q * h * .74)], 16)
        pen.add(rim, GOLD + "m", face)
        pen.add(turned([(r * .92, q * h * .9), (r * .90, q * h * 1.03), (0, q * h * 1.09)], 16), lambda co: blend(HIDE, "D8C49A", math.hypot(co.x, co.z) / r - .25), face)
    crest = vm.merge(*(comma(r * .72, 120 * j - a, .012) for j in range(3)))
    pen.add(crest, "var:_coil_mat", tr(0, 0, h * 1.10))
    # Tacks round the front rim, and the bracket onto the hoop.
    tacks = [vm.moved(vm.lathe([(.013, 0), (.009, .008)], 4, False, True), rot(z=36 * j) @ tr(0, r * 1.02, h * 1.12) @ rot(x=90)) for j in range(10)]
    pen.add(vm.merge(*tacks), "FFE7A0mn")
    pen.add(k.block(.11, .055, .07, .010), GOLD_D + "m", rot(z=-a) @ tr(0, -r * 1.05, 0), flat=True)


def hoop(s):
    pen = s.on("_hoop")
    line = []
    for i in range(33):
        a = math.radians(lerp(-150, 150, i / 32))
        line.append(Vector((math.sin(a) * .75, math.cos(a) * .75, 0)))
    pen.add(vm.tube(line, .024, 6), GOLD + "m")
    # Cloud scrolls on both ends, and two arms onto the pack.
    for q in (-1, 1):
        a = math.radians(150 * q)
        end = Vector((math.sin(a) * .75, math.cos(a) * .75, 0))
        curl = [end + Vector((-q * (.075 - .075 * math.cos(t) * (1 - t / 9)), -.065 * math.sin(t) * (1 - t / 9), 0)) for t in [j * .62 for j in range(10)]]
        pen.add(vm.tube(curl, .022, 6, [.024 - .0012 * j for j in range(10)]), GOLD + "m")
        pen.add(vm.tube(curve([Vector((q * .11, -.36, .13)), Vector((q * .26, -.44, .02)), Vector((q * .43, -.52, 0)), Vector((q * .46, -.592, 0))], 3), .021, 6), GOLD_D + "m")


# ------------------------------------------------------------------ the head

def lock(pts, r, segs=6, tip=.004, per=2):
    """A pointed lock of hair through `pts`."""
    line = curve([Vector(p) for p in pts], per)
    n = len(line) - 1
    return vm.tube(line, r, segs, [max(tip, r * (1 - .55 * abs(2 * i / n - .55) ** 1.6) * (1 - smoothstep(.50, 1, i / n))) for i in range(n + 1)])


def hair(s):
    pen = s.on("_hair")
    tip = lambda co: blend(blend(NAVY, SKY, smoothstep(.02, .22, co.length)), ICE, smoothstep(.22, .44, co.length))
    rows = ((0, 7, 80, .40, .078, -8), (1, 6, 70, .33, .072, -34), (2, 5, 56, .26, .066, -62))
    for row, n, spread, ln, r, back in rows:
        for i in range(n):
            u = (i + (.5 if row == 1 else 0) - (n - 1) / 2) / ((n - 1) / 2)
            if abs(u) > 1.05:
                continue
            a = math.radians(spread * u)
            tall = ln * (1 - .16 * u * u) * (1.10 if i % 2 else .90)
            d = Vector((math.sin(a), math.cos(a), 0))
            d = rot(x=back) @ d
            o = Vector((math.sin(a) * .13, math.cos(a) * .115 - .02, -.030 * row - .015))
            bend = Vector((.055 * (1 if u > 0 else -1) * abs(u) ** .5, .045, .020))
            pen.add(lock([o, o + d * tall * .40 - bend * .35, o + d * tall * .75 - bend * .1, o + d * tall + bend], r), tip)


def face(s):
    h = s.on("head")
    for q in (-1, 1):
        # Horns with ridges, growing out of the brow.
        pts = curve([Vector((q * .070, .130, .085)), Vector((q * .100, .200, .110)), Vector((q * .118, .270, .098)), Vector((q * .100, .345, .062))], 4)
        n = len(pts) - 1
        h.add(vm.tube(pts, .03, 9, [lerp(.036, .003, (i / n) ** 1.15) * (1.10 if i % 2 else .95) for i in range(n + 1)]), lambda co: blend(GOLD_D, "FFE08A", smoothstep(.13, .32, co.y)))
        h.add(vm.torus(.036, .010, 10, 5), GOLD + "m", tr(q * .072, .134, .087) @ rot(x=20, z=-14 * q))
        # A scowling brow over each eye slot, curled at the end like a cloud.
        brow = [Vector((q * .012, .052, .196)), Vector((q * .055, .072, .194)), Vector((q * .108, .104, .166)), Vector((q * .155, .128, .108)), Vector((q * .176, .110, .080)), Vector((q * .164, .092, .086))]
        line = curve(brow, 3)
        m = len(line) - 1
        h.add(vm.tube(line, .02, 7, [lerp(.014, .025, math.sin(math.pi * min(1, i / m * 1.15 + .12)) ** .8) for i in range(m + 1)]), lambda co: blend(CLOUD, CLOUD_D, smoothstep(.12, .05, co.y)))
        # Cheek plates of the mask, and the tusks out of them.
        h.add(k.plate([(x * q, y) for x, y in ([(.020, -.055), (.105, -.030), (.140, -.080), (.110, -.150), (.045, -.165), (.022, -.130)][::q])], .030, .009), lambda co: blend(MASK, MASK_D, smoothstep(.0, -.15, co.y)),
              tr(0, 0, .160) @ rot(y=24 * q), flat=True)
        tusk = curve([Vector((q * .062, -.128, .176)), Vector((q * .074, -.108, .204)), Vector((q * .078, -.062, .212)), Vector((q * .070, -.024, .204))], 2)
        h.add(vm.tube(tusk, .016, 7, [.017, .018, .016, .013, .009, .005, .002][:len(tusk)]), "FFF6DC")
        # Moustache rolling out to both sides.
        roll = curve([Vector((q * .010, -.066, .205)), Vector((q * .070, -.082, .206)), Vector((q * .135, -.070, .168)), Vector((q * .182, -.036, .118)), Vector((q * .176, .000, .108)), Vector((q * .152, -.010, .124))], 3)
        m = len(roll) - 1
        h.add(vm.tube(roll, .02, 7, [lerp(.024, .008, (i / m) ** 1.4) for i in range(m + 1)]), CLOUD)
    h.add(vm.ellipsoid(.030, .034, .030, 10, 7), MASK, tr(0, -.018, .196))
    h.add(k.gear(.040, .022, 8, .016), GOLD + "m", tr(0, .118, .176) @ rot(x=-24), flat=True)
    h.add(vm.ellipsoid(.021, .021, .014, 10, 6), "var:_coil_mat", tr(0, .118, .180))


def beard(s):
    pen = s.on("_beard")
    shade = lambda co: blend(CLOUD, CLOUD_D, smoothstep(-.10, -.40, co.y) * .75)
    for x, ln, way, r in ((0, .40, 1, .050), (-.052, .34, -1, .044), (.052, .34, 1, .044), (-.100, .25, -1, .038), (.100, .25, 1, .038), (-.026, .27, 1, .042), (.026, .27, -1, .042)):
        front = .030 if abs(x) in (.026,) else .012
        pts = [(x * .75, .010, front - .02), (x * 1.0, -ln * .30, front + .038), (x * 1.12 - .018 * way, -ln * .62, front + .040), (x * 1.1 + .012 * way, -ln * .90, front + .026),
               (x * 1.1 + .052 * way, -ln * .96, front + .030), (x * 1.1 + .062 * way, -ln * .82, front + .040), (x * 1.1 + .034 * way, -ln * .80, front + .044)]
        line = curve([Vector(p) for p in pts], 2)
        n = len(line) - 1
        pen.add(vm.tube(line, r, 7, [r * lerp(1, .26, smoothstep(.15, 1, i / n)) for i in range(n + 1)]), shade)


# ------------------------------------------------------------------ the belt

def spiral(r, turns=1.55, way=1, start=.0):
    out = []
    for i in range(13):
        t = i / 12
        a = start + turns * 2 * math.pi * t * way
        q = r * (1 - .82 * t)
        out.append(Vector((math.cos(a) * q, math.sin(a) * q, 0)))
    return out


def cloud(pen, deg, node_z, r, way):
    """A carved cloud: three swellings and a scroll cut into the big one."""
    a = math.radians(deg)
    m = tr(math.sin(a) * .285, 0, math.cos(a) * .225 - node_z) @ rot(y=deg)
    puffs = vm.merge(vm.ellipsoid(r, r * .92, r * .72, 10, 6), vm.moved(vm.ellipsoid(r * .62, r * .58, r * .55, 8, 5), tr(-way * r * .95, -r * .22, -.012)),
                     vm.moved(vm.ellipsoid(r * .50, r * .46, r * .46, 7, 4), tr(way * r * .92, -r * .34, -.012)))
    pen.add(puffs, lambda co: blend(CLOUD_D, CLOUD, smoothstep(-r, r * .35, co.y)), m)
    line = [Vector((p.x, p.y, r * .72 * math.sqrt(max(0, 1 - (p.x / r) ** 2 - (p.y / (r * .92)) ** 2)) + .002)) for p in spiral(r * .74, 1.5, way, math.pi * .5)]
    pen.add(vm.tube(line, .011, 4, [.0125 - .0005 * i for i in range(13)]), SKY + "n", m)


def belt(s):
    f, back = s.on("_clouds_f"), s.on("_clouds_b")
    for deg, r, way in ((0, .125, 1), (48, .108, 1), (-48, .108, -1), (84, .092, -1), (-84, .092, 1)):
        cloud(f, deg, .1, r, way)
    for deg, r, way in ((180, .118, 1), (132, .105, -1), (228, .105, 1)):
        cloud(back, deg, -.1, r, way)
    # The shrine rope over them, with folded paper.
    t = s.on("torso")
    for j in range(2):
        line = []
        for i in range(37):
            a = 2 * math.pi * i / 36
            w = a * 9 + math.pi * j
            q = 1 + .070 * math.cos(w)
            line.append(Vector((math.sin(a) * .290 * q, .165 + .021 * math.sin(w), math.cos(a) * .212 * q)))
        t.add(vm.tube(line, .023, 4), "E9D29A" if j else "D2B06A")
    for deg in (-62, 62, 148, 212):
        a = math.radians(deg)
        zig = [(-.024, 0), (.020, 0), (.020, -.050), (.040, -.050), (.040, -.105), (.018, -.105), (.018, -.150), (-.026, -.150), (-.026, -.092), (-.006, -.092), (-.006, -.040), (-.024, -.040)]
        t.add(k.plate(zig[::-1], .010, .002), "FFFFFF", tr(math.sin(a) * .312, .150, math.cos(a) * .236) @ rot(y=deg) @ rot(x=-8), flat=True)


def stick(s, side):
    """Held through the fist at a slant, so both heads point ahead of him."""
    pen = s.on("_stick_l" if side > 0 else "_stick_r")
    turn = Vector((0, 1, 0)).rotation_difference(Vector((-.50 * side, -.16, .85)).normalized()).to_matrix().to_4x4()
    pen.add(vm.lathe([(.020, -.27), (.026, -.25), (.024, 0), (.021, .28), (.026, .36)], 10), lambda co: blend(WOOD_D, WOOD, smoothstep(-.2, .3, co.y)), turn)
    pen.add(vm.ellipsoid(.066, .072, .066, 12, 8), WOOD, turn @ tr(0, .40, 0))
    pen.add(vm.torus(.055, .013, 12, 5), GOLD + "m", turn @ tr(0, .350, 0))
    for y in (-.19, -.215):
        pen.add(vm.torus(.027, .008, 9, 4), LACQUER, turn @ tr(0, y, 0))


def build(b):
    s = Skin(b, __file__)

    def change(p):
        if "scrap" in p["by"]:
            return False
    # Off come the scrap, the pack's coil posts and the crest the hair replaces.
    s.body(drop=list(range(40, 60)) + [294, 295, 296, 17, 18, 29, 30, 74, 75, 80, 82, 129, 195, 268, 277, 279, 284, 297, 298, 300, 301, "@_scrap_l", "@_scrap_r"], change=change)
    hoop(s)
    for i in range(7):
        drum(s, i)
    hair(s)
    face(s)
    beard(s)
    belt(s)
    stick(s, 1)
    stick(s, -1)
    slim(s.b, .60, 90, skip=("_arc_mat",))
