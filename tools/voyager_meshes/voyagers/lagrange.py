"""Lagrange, Engage/Tank (Castellan): the station-keeper who tends the relay buoys.

Made by Opus 5.6 (Dec 2026): a broad woman in a buoy tender's hard suit. Olive
shell plates over a khaki ribbed undersuit; a crested helmet with a lit visor
band and a closed face mask with a breather grille; a breastplate with the team
bar and the still-point core, its orbit marked with the five balance points; a
sand canvas tabard and a coil of mooring rope at the belt. On her back a line
drum sits over two folded solar wings. Two amber marker buoys with caged lamps
ride in clamps on the shoulders, and the gyroscope turns round the waist: a
hoop with a glowing track and four running lights, crossed by a steel one.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

HULL = "hull+ink"
DARK = "trim+ink"
SAND = "accent+ink"
LAMP = "var:_lamp_mat"
GYRO = "var:_gyro_mat"
PAINT = "rgb:FFFFFF+ink"  # colored per vertex, so every paint shares a surface
SMALL = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal+ink"

STEEL = "A3A79F"
IRON = "50554F"
BRASS = "B8893F"
AMBER = "E39A2C"
CREAM = "E9DFC2"
ROPE = "D98A34"
SUIT = "958A66"
CANVAS = "F2DA9C"
RUBBER = "1D201B"
GLOVE = "B0834F"
CELL = ("1F6F68", "2B8D82")

BODY = k.Skin([(.705, .160, .120), (.655, .268, .170), (.575, .322, .204), (.46, .334, .216), (.33, .312, .208), (.21, .284, .194),
               (.09, .272, .186), (-.04, .266, .184)], 2.7)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def ribs(y0, y1, count, r0, r1, deep=.012, n=2.2, depth=1.0):
    """Bellows between two heights, as loft rings."""
    out = []
    for i in range(count):
        for t, d in ((.0, 0.0), (.5, deep)):
            u = (i + t) / count
            r = lerp(r0, r1, u) + d
            out.append((lerp(y0, y1, u), r, r * depth, n))
    out.append((y1, r1, r1 * depth, n))
    return out


class Kit:
    """Adds pieces to one node with one weight rule."""

    def __init__(self, b, at, weights, base=None):
        self.b, self.at, self.w, self.base = b, at, weights, base

    def __call__(self, bm, role, local=None, weights=None, hexa=None, **kw):
        if hexa:
            kw["color"] = flat(hexa)
        if self.base:
            local = self.base @ local if local else self.base
        self.b.add(bm, role, self.w if weights is None else weights, at=self.at, local=local, **kw)

    def plate(self, bm, role, local=None, **kw):
        self(bm, role, local, flat=True, **kw)

    def lit(self, bm, role, local=None, **kw):
        self(bm, role, local, ao=False, **kw)


# ------------------------------------------------------------------ head

def helmet_point(yaw, y):
    """On the helmet shell at height y."""
    cy, ry = .014, .172
    f = math.sqrt(max(0.0, 1.0 - ((y - cy) / ry) ** 2))
    a = math.radians(yaw)
    return Vector((.162 * f * math.sin(a), y, -.006 + .176 * f * math.cos(a)))


def mask_point(yaw, t):
    """On the closed face mask: t 0 under the visor, 1 at the chin."""
    a = math.radians(yaw)
    prow = math.exp(-(yaw / 17.0) ** 2) * (.010 + .016 * math.sin(math.pi * min(1.0, t * 1.15)))
    f = 1.0 - .30 * smoothstep(.15, 1.0, t)
    return Vector((.164 * f * math.sin(a), lerp(-.024, -.146, t) + .034 * smoothstep(25, 66, abs(yaw)) * t, -.004 + (.170 * f + prow) * math.cos(a)))


def mask(add):
    """The mask that closes the helmet: a keeled chin plate with a breather
    grille and a filter on each cheek."""
    yaws = [-70, -52, -36, -23, -12, 0, 12, 23, 36, 52, 70]
    out, _ = k.shell([[tuple(mask_point(y, j / 6)) for j in range(7)] for y in yaws], .016)
    add(out, HULL)
    add(vm.tube([mask_point(y, 1.0) for y in yaws], .009, 5), SAND)
    # Breather: a dark panel over the keel with four sand slats.
    panel, _ = k.shell([[tuple(mask_point(y, t) * 1.035) for t in (.26, .42, .58, .74, .88)] for y in (-19, -10, 0, 10, 19)], .010)
    add(panel, DARK)
    for i in range(4):
        t = .34 + .145 * i
        pts = [mask_point(y, t) * 1.05 for y in (-15 + 1.5 * i, -7, 0, 7, 15 - 1.5 * i)]
        add(k.sweep(pts, (0, 1, 0), [(-.0045, -.004), (.0045, -.004), (.0045, .004), (-.0045, .004)]), SMALL, hexa=CANVAS)
    for s in (-1, 1):
        q, n = mask_point(41 * s, .56), Vector((.72 * s, -.22, .66))
        can = k.place(q - n * .008, n) @ rot(x=90)
        add(vm.cylinder(.036, .032, .034, 12), DARK, can)
        add(vm.cylinder(.024, .021, .012, 10), METAL, can @ tr(0, .032, 0), hexa=BRASS)


def head(b):
    add = Kit(b, "head", b.bone("head"), tr(0, .060, 0))
    add(vm.loft([(-.24, .118, .108, 2, 0, -.012), (-.17, .108, .102, 2, 0, -.008), (-.09, .120, .120, 2, 0, -.006)], 14, cap0=None, cap1=0), DARK)
    mask(add)

    # Dome: a smooth shell down to the visor, and a longer skirt round the back.
    rows = [.034, .066, .098, .128, .154, .172]
    dome = []
    for y in rows:
        p, s = helmet_point(90, y), helmet_point(0, y)
        dome.append((y, p.x, s.z + .006, 2.15, 0, -.006))
    add(vm.loft(dome, 24, cap0=None, cap1=.30), HULL)
    skirt = []
    for i in range(17):
        yaw = lerp(62, 298, i / 16)
        back = 1.0 - abs(i / 16 - .5) * 2.0
        col = []
        for j in range(6):
            t = j / 5
            y = lerp(.040, -.098 - .030 * smoothstep(.0, .6, back), t)
            p = helmet_point(yaw, y)
            flare = 1.0 + .16 * smoothstep(.45, 1.0, t)
            col.append((p.x * flare, y, p.z * flare))
        skirt.append(col)
    out, lining = k.shell(skirt, .012)
    add(out, HULL)
    add(lining, DARK)
    add(vm.tube([c[-1] for c in skirt], .008, 6), SAND)

    # Visor: a lit band across the eyes between two dark rails.
    band = [(.171 * math.sin(math.radians(a)), .180 * math.cos(math.radians(a))) for a in range(-84, 85, 14)]
    grid = [[(x * f, y, z * f - .004) for y, f in ((-.014, .985), (.010, 1.0), (.034, .985))] for x, z in band]
    glass, _ = k.shell(grid, .010)
    add.lit(glass, "core")
    for y, w, f in ((.043, .030, 1.03), (-.021, .015, 1.02)):
        rail = [(x * f, y - (.010 if y < 0 else 0) * math.cos(math.radians(-84 + 14 * i)) ** 6, z * f - .004) for i, (x, z) in enumerate(band)]
        add.plate(k.sweep(rail, (0, 1, 0), k.chamfered(w, .024, .006)), DARK)
    # A brow plate over the visor, riveted.
    brow = []
    for i in range(11):
        a = lerp(-58, 58, i / 10)
        brow.append([tuple(helmet_point(a, y) * 1.0 + Vector((math.sin(math.radians(a)), .15, math.cos(math.radians(a)))) * .016)
                     for y in (.056, .082, .104 + .020 * math.cos(math.radians(a * 1.5)))])
    out, _ = k.shell(brow, .018)
    add(out, SAND)
    for a in (-44, -22, 22, 44):
        d = Vector((math.sin(math.radians(a)), .25, math.cos(math.radians(a))))
        add(vm.ellipsoid(.009, .009, .006, 8, 4), SMALL, k.place(helmet_point(a, .080) + d * .018, d), hexa=STEEL)

    # Low crest with a teal light along its top.
    arc = [(0, .014 + .186 * math.sin(math.radians(a)), -.006 + .190 * math.cos(math.radians(a))) for a in range(40, 176, 15)]
    add.plate(k.sweep(arc, (1, 0, 0), k.chamfered(.058, .034, .009)), HULL)
    arc = [(0, .014 + .204 * math.sin(math.radians(a)), -.006 + .208 * math.cos(math.radians(a))) for a in range(46, 172, 14)]
    add.lit(k.sweep(arc, (1, 0, 0), k.chamfered(.022, .014, .003)), "tint", flat=True)

    for s in (-1, 1):
        # Ear pods and the cheek guards over the ends of the mask.
        pod = tr(.158 * s, .004, -.010) @ rot(z=-90 * s)
        add(vm.cylinder(.056, .048, .032, 14), DARK, pod)
        add(vm.cylinder(.034, .028, .014, 12), METAL, pod @ tr(0, .030, 0), hexa=BRASS)
        cheek = [(-.030, .040), (.030, .034), (.050, .010), (.040, -.040), (.024, -.088), (-.012, -.094), (-.038, -.040)]
        add.plate(k.plate([(x, y) for x, y in cheek], .018, .005), HULL,
                  tr(.146 * s, -.040, .030) @ rot(y=-90 - 20 * s))
    # Whip antenna on the right pod.
    add(vm.tube([(-.182, .02, -.03), (-.190, .10, -.045), (-.186, .235, -.075)], .006, 5, [.009, .006, .004]), METAL, hexa=STEEL)
    add.lit(vm.ellipsoid(.012, .012, .012, 8, 6), LAMP, tr(-.186, .243, -.077))


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .13, .20)
    add = Kit(b, "torso", waist)
    top = Kit(b, "torso", torso)
    low = Kit(b, "torso", hips)
    low(vm.loft([(-.165, .165, .120, 2.6), (-.09, .250, .172, 2.7), (.02, .264, .182, 2.7), (.08, .268, .182, 2.7)], 18, cap0=.3, cap1=None), PAINT, hexa=SUIT)
    add(BODY.mesh(20), PAINT, hexa=SUIT)
    add(vm.loft(ribs(.285, .115, 3, .296, .280, .012, 2.7, .69), 22, cap0=None, cap1=None), PAINT, hexa=SUIT)

    # Breastplate and backplate with a rolled sand edge.
    ys = [.655, .60, .53, .45, .37, .30, .262]
    a = [36, 50, 60, 64, 62, 52, 40]
    plate, _ = BODY.sheet([-x for x in a], a, ys, .026, .032, 13)
    top(plate, HULL)
    top(vm.tube([BODY.around(s * x, y, .026)[0] for s, seq in ((-1, list(zip(a, ys))), (1, list(zip(a, ys))[::-1])) for x, y in seq], .009, 5), SAND)
    back, _ = BODY.sheet([180 - x for x in a], [180 + x for x in a], ys, .022, .028, 11)
    top(back, HULL)
    # Two belly lames.
    for y, w in ((.225, 46), (.170, 42)):
        lame, _ = BODY.sheet(-w, w, [y + .030, y, y - .022], .028, .020, 9)
        add(lame, HULL)

    # Team bar across the chest, in a dark channel.
    for y0, y1, lift, w, role in ((.570, .510, .034, 50, DARK), (.557, .523, .042, 47, "team")):
        bar, _ = BODY.sheet(-w, w, [y0, (y0 + y1) / 2, y1], lift, .014, 13)
        (top if role == DARK else top.lit)(bar, role)

    # The still point: a core in a steel bezel, its orbit and five lit points.
    p, n = BODY.on(0, .405, .024)
    face = k.place(p, n)
    disc = face @ rot(x=90)
    top(vm.cylinder(.112, .104, .024, 20), DARK, disc)
    top(vm.torus(.092, .010, 20, 5), METAL, disc @ tr(0, .024, 0), hexa=STEEL)
    top(vm.lathe([(.072, .0), (.066, .036), (.052, .040), (.050, .020)], 18, cap0=False, cap1=False), METAL, disc, hexa=BRASS)
    top.lit(vm.lathe([(.051, .024), (.046, .034), (.033, .043), (.015, .048)], 18, cap0=False), "core", disc)
    for deg in (90, 270, 180, 30, 150):  # L1 to L5
        q = Vector((.092 * math.cos(math.radians(deg)), .092 * math.sin(math.radians(deg)), .034))
        top.lit(vm.ellipsoid(.013, .013, .010, 8, 4), "tint", face @ tr(*q))
    for s in (-1, 1):
        for i in range(3):
            q, m = BODY.on(s * (.185 - .008 * i), .445 - i * .034, .030)
            top.plate(k.bar(.084, .014, .014), SMALL, k.place(q, m) @ rot(z=6 * s), hexa=RUBBER)
        # Harness: sand webbing over the shoulder with a steel buckle.
        pts, nrm = [], []
        for x, y in ((.190, .590), (.186, .640)):
            q, m = BODY.on(s * x, y, .040)
            pts.append(q); nrm.append(m)
        for z, y, m in ((.075, .706, (0, 1, .5)), (.0, .722, (0, 1, 0)), (-.075, .706, (0, 1, -.5))):
            pts.append(Vector((.180 * s, y, z))); nrm.append(Vector(m))
        for x, y in ((.176, .640), (.170, .560)):
            q, m = BODY.on(s * x, y, .038, True)
            pts.append(q); nrm.append(m)
        top(vm.ribbon(pts, nrm, .056, .014), SAND)
        q, m = BODY.on(s * .190, .588, .046)
        top.plate(k.block(.072, .036, .016, .005), METAL, k.place(q, m), hexa=STEEL)

    # Gorget the helmet turns in.
    # It dips in front of the mask, and stands up behind the neck.
    ring = []
    for i in range(20):
        a = 2 * math.pi * i / 20
        back = .5 - .5 * math.cos(a)
        ring.append((.172 * math.sin(a), .668 + .074 * back, -.012 + .150 * math.cos(a) + .012 * (1 - back)))
    top(k.sweep(ring, (0, 1, 0), [(-.044, -.030), (-.034, -.030), (.022, .012), (.022, .026), (.010, .030), (-.044, -.004)], close=True), HULL)
    top(vm.tube([(x, y + .022, z) for x, y, z in ring] + [(ring[0][0], ring[0][1] + .022, ring[0][2])], .011, 5), SAND)

    # Belt with a buckle, spare marker lamps and pouches.
    add(vm.band(.076, .132, .290, .206, 2.7, .026, 28), PAINT, hexa="6A5238")
    add.plate(k.block(.112, .078, .030, .010), METAL, tr(0, .104, .212), hexa=STEEL)
    add.plate(k.block(.066, .036, .018, .005), METAL, tr(0, .104, .228), hexa=BRASS)
    for deg in (34, 52):
        q, m = BODY.around(deg, .098, .036)
        f = k.place(q, m)
        add(vm.cylinder(.022, .022, .062, 10), PAINT, f @ tr(0, -.034, 0), hexa=AMBER)
        add.lit(vm.cylinder(.015, .012, .018, 8), LAMP, f @ tr(0, .028, 0))
    pouch = Kit(b, "torso", vm.pinned(waist, .104))
    for deg in (112, 248):
        q, m = BODY.around(deg, .070, .040)
        f = k.place(q, m)
        pouch.plate(k.block(.104, .108, .058, .010), PAINT, f, hexa="6A5238")
        pouch.plate(k.block(.110, .040, .066, .008), SAND, f @ tr(0, .038, 0))


def pack(b, torso):
    """The mooring line drum in its brackets, over a hinged spine."""
    add = Kit(b, "torso", torso)
    add.plate(k.block(.300, .230, .050, .012), DARK, tr(0, .480, -.236))
    drum = tr(0, .598, -.310) @ rot(z=90)
    add(vm.cylinder(.040, .040, .290, 10), METAL, drum @ tr(0, -.145, 0), hexa=IRON)
    wound = [(.03, -.098)]
    for i in range(6):
        wound += [(.060, -.096 + i * .032), (.071, -.080 + i * .032)]
    add(vm.lathe(wound + [(.060, .096), (.03, .098)], 14), PAINT, drum, hexa=ROPE)
    for s in (-1, 1):
        add.plate(k.gear(.086, .030, 7, .016, .010), METAL, tr(.106 * s, .598, -.310) @ rot(y=90), hexa=STEEL)
        arm = [(-.030, -.075), (.050, -.060), (.055, .055), (.020, .095), (-.030, .095), (-.075, .030), (-.075, -.020)]
        add.plate(k.plate(arm, .022, .005), HULL, tr(.134 * s, .598, -.286) @ rot(y=90))
        add(vm.cylinder(.030, .026, .018, 10), METAL, tr(.146 * s, .598, -.310) @ rot(z=-90 * s), hexa=BRASS)
        # Hinge blocks the wings turn on.
        add.plate(k.block(.080, .074, .058, .010), METAL, tr(.140 * s, .425, -.246), hexa=IRON)
    # Team light over the drum, seen from behind and from above.
    add.plate(k.block(.310, .036, .062, .008), DARK, tr(0, .700, -.270))
    add.lit(k.block(.270, .026, .070, .006), "team", tr(0, .710, -.270), flat=True)
    # Spine down to the belt, with a small teal vent.
    for i in range(4):
        add.plate(k.block(.070 - .006 * i, .060, .044 - .003 * i, .010), HULL, tr(0, .345 - i * .066, -.240 + .008 * i))
    add.lit(k.block(.030, .170, .022, .004), "tint", tr(0, .270, -.258), flat=True)
    # The line runs from the drum over the right shoulder to the buoy dock.
    add(vm.tube([(-.075, .650, -.335), (-.130, .700, -.300), (-.215, .705, -.200), (-.275, .665, -.110), (-.320, .640, -.065)], .012, 6), PAINT, hexa=ROPE)


def wing(b, name, s):
    """A folded solar wing hanging from its hinge: it swings out flat to the
    side when the fins open. Built for her left, mirrored for the right."""
    add = Kit(b, name, b.bone(name))
    ys = [.080, .020, -.080, -.190, -.300, -.410, -.500]
    xl = [-.045, -.082, -.090, -.084, -.070, -.046, .000]
    xr = [.060, .115, .142, .154, .152, .134, .090]

    def hang(co):  # the node leans forward 10 degrees; hang straight behind her
        return Vector((co.x * s, co.y, co.z - .066 + .150 * min(co.y, 0.0)))

    def put(bm, role, lit=False, **kw):
        vm.deform(bm, hang)
        if s < 0:
            import bmesh
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        (add.lit if lit else add)(bm, role, **kw)

    outline = list(zip(xr, ys)) + [(.046, -.535)] + list(zip(xl, ys))[::-1]
    put(k.plate(outline, .024, .006), HULL, flat=True)
    rim = [(x, y, 0) for x, y in outline]
    put(k.sweep(rim, (0, 0, 1), [(.017, -.006), (.017, .007), (-.017, .007), (-.017, -.006)], close=True), SAND, flat=True)
    for r in range(5):
        for c in range(2):
            y0, y1 = lerp(ys[r + 1], ys[r + 2], .07), lerp(ys[r + 1], ys[r + 2], .93)

            def at(y, u):
                a, e = np.interp(-y, [-v for v in ys], xl) + .018, np.interp(-y, [-v for v in ys], xr) - .018
                return lerp(a, e, u)
            u0, u1 = (.0, .47) if c == 0 else (.53, 1.0)
            quad = [(at(y0, u1), y0), (at(y0, u0), y0), (at(y1, u0), y1), (at(y1, u1), y1)]
            put(vm.slab(quad, .034, 0), SMALL, hexa=CELL[(r + c) % 2], flat=True)
    # A live teal bus bar down the middle, the same on both faces.
    mid = [((np.interp(-y, [-v for v in ys], xl) + np.interp(-y, [-v for v in ys], xr)) / 2, y, 0) for y in (.030, -.080, -.190, -.300, -.410, -.480)]
    put(k.sweep(mid, (0, 0, 1), k.chamfered(.044, .011, .002)), "tint", lit=True, flat=True)
    put(vm.moved(vm.cylinder(.030, .030, .064, 12), tr(0, 0, -.022) @ rot(x=90)), METAL, hexa=STEEL)


# ------------------------------------------------------------------ cloth and rope

def tabard(b, name, hips, legs, front):
    """One canvas tail of the tabard, hanging from the belt on its own pivot."""
    swing = b.bone(name)
    s = 1 if front else -1
    long = .47 if front else .43

    def at(u, t, off=0.0):
        return (u * (.112 + .034 * t), .095 - long * t - .018 * t * (1 - u * u), s * (.196 + .058 * t - .020 * u * u + .013 * t * math.cos(u * 8.5) + off))

    def rule(co):
        up = smoothstep(.02, .10, co[1])
        leg = (1 - up) * smoothstep(-.06, -.40, co[1]) * .40
        left = smoothstep(-.10, .10, co[0])
        return {hips: up, swing: 1 - up - leg, legs[0]: leg * left, legs[1]: leg * (1 - left)}
    add = Kit(b, "hips", rule)
    out, back = k.shell([[at(lerp(-1, 1, i / 10), j / 6) for j in range(7)] for i in range(11)], .012)
    add(out, PAINT, hexa=CANVAS)
    add(back, PAINT, hexa=CANVAS)
    hem = [at(-1, j / 6) for j in range(7)] + [at(lerp(-1, 1, i / 10), 1.0) for i in range(1, 10)] + [at(1, j / 6) for j in reversed(range(7))]
    add(vm.tube(hem, .010, 4), HULL)
    # Her mark: a still point between two orbits, painted on the canvas.
    c = Vector(at(0, .56, .006))
    f = k.place(c, (0, .12, s))
    for r, w in ((.062, .0065), (.036, .0055)):
        add(vm.torus(r, w, 16, 3, .8), SMALL, f @ rot(x=90), hexa="35402E")
    add(vm.ellipsoid(.016, .016, .008, 8, 4), SMALL, f, hexa="1F8A7D")
    for t in (.86, .93):
        add(vm.tube([at(u, t, .005) for u in (-.92, -.6, -.3, 0, .3, .6, .92)], .006, 3), SMALL, hexa="35402E")


def coil(b):
    """A coil of mooring rope on the right hip, hung from a steel hook."""
    add = Kit(b, "_coil", b.bone("_coil"))
    turn = rot(y=-24)
    for i, (r, z, y) in enumerate(((.078, .024, -.122), (.084, .044, -.128), (.076, .062, -.120))):
        ring = [(r * math.cos(2 * math.pi * j / 14), y + r * 1.18 * math.sin(2 * math.pi * j / 14), z + .004 * math.sin(j * 1.7 + i)) for j in range(15)]
        add(vm.tube(ring, .0125, 5), PAINT, turn, hexa=(ROPE, "C47A2A", ROPE)[i])
    add(vm.band(-.075, -.015, .036, .042, 2.2, .012, 12, cz=.044), PAINT, turn, hexa=CREAM)
    add(vm.tube([(.0, .040, .010), (0, .046, .040), (0, .010, .062), (0, -.026, .050), (0, -.030, .024)], .010, 6), METAL, turn, hexa=STEEL)
    add(vm.tube([(.050, -.200, .046), (.060, -.255, .050), (.052, -.300, .046)], .011, 6), PAINT, turn, hexa=ROPE)
    hook = [(.052 + .024 * math.sin(math.radians(a)), -.330 + .030 * math.cos(math.radians(a)), .046) for a in range(-10, 291, 30)]
    add(vm.tube(hook, .0075, 5), METAL, turn, hexa=BRASS)


# ------------------------------------------------------------------ gyroscope

def gyro(b):
    add = Kit(b, "_gyro", b.bone("_gyro"))
    r = .580
    circle = [(r * math.cos(2 * math.pi * i / 40), 0, r * math.sin(2 * math.pi * i / 40)) for i in range(40)]
    # The live hoop: a steel channel with a glowing track in it.
    add.plate(k.sweep(circle, (0, 1, 0), [(-.030, -.020), (.030, -.020), (.030, .010), (.019, .010), (-.019, .010), (-.030, .010)], close=True),
              METAL, hexa=STEEL)
    add.lit(k.sweep(circle, (0, 1, 0), [(-.019, .006), (.019, .006), (.013, .018), (-.013, .018)], close=True), GYRO)
    add.lit(k.sweep(circle, (0, 1, 0), [(.028, -.014), (.036, -.011), (.036, .001), (.028, .004)], close=True), GYRO)
    for i in range(4):
        a = 90 * i
        f = rot(y=a) @ tr(r, 0, 0)
        add.plate(k.block(.056, .088, .104, .012), DARK, f)
        add.lit(k.block(.072, .050, .062, .010), LAMP, f, flat=True)
    # The crossed hoop: plain steel, with gauge marks and two bearings.
    tilt = rot(z=18)
    r2 = .612
    hoop = [(r2 * math.cos(2 * math.pi * i / 40), 0, r2 * math.sin(2 * math.pi * i / 40)) for i in range(40)]
    add.plate(k.sweep(hoop, (0, 1, 0), [(.017, -.010), (.017, .010), (-.017, .010), (-.017, -.010)], close=True), SAND, tilt)
    for i in range(12):
        a = 30 * i
        add(k.bar(.007, .024, .034 if i % 3 == 0 else .012), SMALL, tilt @ rot(y=a) @ tr(r2 + .008, 0, 0), hexa=RUBBER)
    for s in (-1, 1):
        add(vm.cylinder(.040, .040, .062, 12), METAL, tr(0, 0, (r - .020) * s) @ rot(x=90 * s), hexa=BRASS)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.43, -.785)
    knee = vm.split(thigh, shin, -.43, .14)
    add = Kit(b, name, knee)
    up, low = Kit(b, name, thigh), Kit(b, name, shin)
    add(vm.loft([(.05, .112, .118, 2.4), (-.10, .122, .128, 2.4), (-.24, .114, .120, 2.4), (-.33, .100, .106, 2.3)] +
                ribs(-.355, -.505, 2, .096, .096, .016, 2.3, 1.05) + [(-.56, .106, .110, 2.3), (-.70, .108, .110, 2.3)], 14, cap0=.4, cap1=None), PAINT, hexa=SUIT)
    sk = k.Skin([(.05, .112, .118), (-.10, .122, .128), (-.24, .114, .120), (-.36, .100, .106)], 2.4)
    # Thigh shell: round the outside and front, with a sand edge and a strap.
    a0, a1 = (-48, 128) if side > 0 else (-128, 48)
    ys = [-.040, -.12, -.20, -.28, -.325]
    out, _ = sk.sheet(a0, a1, ys, .020, .022, 11)
    up(out, HULL)
    up(vm.tube([sk.around(lerp(a0, a1, i / 10), -.325, .020)[0] for i in range(11)], .008, 5), SAND)
    up(vm.band(-.205, -.172, .142, .146, 2.4, .014, 16), SAND)
    # Knee cup: two stacked plates.
    kn = Kit(b, name, vm.split(thigh, shin, -.43, .05))
    kn(vm.ellipsoid(.086, .092, .048, 12, 8), HULL, tr(0, -.430, .096))
    kn(vm.ellipsoid(.052, .052, .030, 12, 6), METAL, tr(0, -.430, .124), hexa=STEEL)
    # Shin guard and a mag boot as wide as a hatch.
    g = k.Skin([(-.76, .108, .112), (-.64, .116, .122), (-.51, .112, .118)], 2.3)
    out, _ = g.sheet(-70, 70, [-.515, -.60, -.70], .016, .020, 9)
    low(out, HULL)
    low.lit(k.block(.018, .120, .016, .003), "tint", tr(0, -.605, .144) @ rot(x=2), flat=True)
    k.boot(b, name, shin, -.86, DARK, w=1.52, length=1.20, top=.215, shaft=1.10, segs=14)
    low(vm.sphere_patch(.116, -88, 88, 4, 82, 10, 4, ry=.078, rz=.112, center=(0, -.838, .106)), HULL)
    low(vm.band(-.720, -.684, .126, .130, 2.3, .020, 18), SAND)
    for s in (-1, 1):
        low.plate(k.block(.030, .066, .150, .010), METAL, tr(.112 * s, -.795, .010), hexa=IRON)
        low.lit(k.block(.020, .020, .120, .004), "tint", tr(.122 * s, -.795, .010), flat=True)


def arm(b, name, side, i):
    upper, fore = b.arm(name, -.25)
    elbow = vm.split(upper, fore, -.25, .12)
    add, up, low = Kit(b, name, elbow), Kit(b, name, upper), Kit(b, name, fore)
    add(vm.loft([(.03, .085, .092, 2.1), (-.03, .102, .108, 2.1), (-.10, .094, .098, 2.1)] + ribs(-.13, -.31, 3, .082, .080, .014, 2.1), 14, cap0=.3, cap1=None), PAINT, hexa=SUIT)
    # Shoulder: two lames under the buoy's dock.
    for j, (y, r, qs) in enumerate(((.022, .128, (40, 18, -6, -24)), (-.050, .132, (8, -12, -30)))):
        g = []
        for c in range(10):
            a = math.radians(lerp(-112, 112, c / 9))
            g.append([(side * (math.cos(a) * r * math.cos(math.radians(q)) - .006), y + r * .85 * math.sin(math.radians(q)), math.sin(a) * r * 1.06 * math.cos(math.radians(q))) for q in qs])
        out, _ = k.shell(g, .016)
        up(out, HULL)
        up(vm.tube([c[-1] for c in g], .010, 4), SAND)
    # Dock: a steel cup with three jaws and a teal lock ring.
    up(vm.lathe([(.060, .010), (.104, .022), (.112, .046), (.098, .050), (.060, .040)], 18), METAL, hexa=IRON)
    up.lit(vm.torus(.108, .009, 14, 4), "tint", tr(0, .040, 0))
    for deg in (90, 210, 330):
        jaw = rot(y=deg) @ tr(.128, .062, 0)
        up.plate(k.bar(.022, .070, .044), METAL, jaw, hexa=STEEL)
    # The mooring gauntlet: a flared cuff, a heavy sleeve and a steel fist.
    low(vm.loft([(-.285, .100, .102, 2.5), (-.300, .114, .116, 2.6), (-.350, .112, .114, 2.6), (-.440, .108, .110, 2.6), (-.500, .094, .096, 2.5), (-.520, .080, .084, 2.4)],
                14, cap0=0, cap1=0), HULL)
    low(vm.band(-.312, -.284, .122, .124, 2.6, .020, 14), SAND)
    low.lit(vm.band(-.474, -.440, .113, .115, 2.6, .016, 14), "team")
    low(vm.band(-.438, -.426, .117, .119, 2.6, .018, 14), METAL, hexa=STEEL)
    low(vm.band(-.488, -.476, .112, .114, 2.6, .018, 14), METAL, hexa=STEEL)
    out = tr(.114 * side, -.370, 0) @ rot(y=90 * side)
    low.plate(k.plate([(-.054, -.048), (.054, -.048), (.070, -.020), (.070, .030), (.044, .056), (-.044, .056), (-.070, .030), (-.070, -.020)], .026, .007), DARK, out)
    low.lit(k.block(.090, .016, .034, .003), "tint", out @ tr(0, .016, 0), flat=True)
    low(vm.loft([(-.515, .072, .074, 2), (-.560, .066, .070, 2)], 12, cap0=None, cap1=None), DARK)
    low(k.fist(-side, .028), PAINT, tr(0, -.598, 0) @ vm.scl(1.55, 1.50, 1.60), hexa=GLOVE)
    low.plate(k.block(.034, .110, .176, .012), METAL, tr(.078 * side, -.590, 0), hexa=IRON)
    low.plate(k.block(.046, .036, .164, .010), METAL, tr(.036 * side, -.655, 0), hexa=STEEL)
    buoy(b, "_buoys[%d]" % i)


def buoy(b, name):
    """A marker buoy: a painted float, a caged lamp and a topmark."""
    add = Kit(b, name, b.bone(name))
    add(vm.lathe([(.040, -.078), (.096, -.066), (.120, -.034), (.122, .014), (.104, .040), (.062, .054)], 16), PAINT, hexa=AMBER)
    add(vm.band(-.034, -.004, .1255, .1255, 2, .012, 16), PAINT, hexa=CREAM)
    add.lit(vm.band(.004, .024, .127, .127, 2, .014, 16), LAMP)
    add(vm.cylinder(.060, .054, .020, 12), METAL, tr(0, .050, 0), hexa=IRON)
    add.lit(vm.cylinder(.034, .034, .068, 10), LAMP, tr(0, .068, 0))
    for i in range(4):
        a = math.pi * (.25 + .5 * i)
        add(vm.tube([(.049 * math.cos(a), .064, .049 * math.sin(a)), (.053 * math.cos(a), .102, .053 * math.sin(a)), (.045 * math.cos(a), .142, .045 * math.sin(a))], .0075, 4),
            METAL, hexa=IRON)
    add(vm.lathe([(.058, .136), (.058, .148), (.030, .166), (.014, .172)], 14), PAINT, hexa=AMBER)
    add.lit(vm.ellipsoid(.021, .021, .021, 8, 5), LAMP, tr(0, .186, 0))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = (b.leg("leg_l", -.43, -.785)[0], b.leg("leg_r", -.43, -.785)[0])
    b.keep_part("_line")
    body(b, hips, torso)
    pack(b, torso)
    wing(b, "_fins[0]", -1)
    wing(b, "_fins[1]", 1)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1, 0)
    arm(b, "arm_r", -1, 1)
    tabard(b, "_tabard_f", hips, legs, True)
    tabard(b, "_tabard_b", hips, legs, False)
    coil(b)
    gyro(b)
    head(b)
