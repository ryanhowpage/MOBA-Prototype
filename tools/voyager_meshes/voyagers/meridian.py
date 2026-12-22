"""Meridian, Warden (Halcyon): the chief cartographer who walked every safe lane.

Made by Opus 5.6 (Dec 2026): a tall surveyor in pale enamel plates over a navy
pressure suit. A sealed helmet under an explorer's brimmed crown, its opaque
visor lit with a graduated horizon line and a meridian; a brass compass dial on
the crown with the hunting needle. A roller chart on the chest shows the route
being walked. A navy star chart hangs from the shoulders as a mantle under the
leather map case, a brass sextant swings at the left hip, and canvas gaiters
and hiking boots say how the maps were made. The globe-grid turns round the
waist: a graduated brass equator and two meridian hoops. In the right hand the
survey staff, banded like a range pole, with a checkered pennant and a caged
lantern at its head.
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

HULL = "hull+ink"
PAINT = "rgb:FFFFFF+ink"  # colored per vertex, so every paint shares a surface
SMALL = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal+ink"
TRIM = "rgb:FFFFFF+metal"  # rims and rings lying on a plate: an outline there would draw black bands
LAMP = "var:_lamp_mat"

NAVY = "33415F"
DEEP = "222C44"
BRASS = "C9984A"
OLD_BRASS = "8F6A35"
CHART = "EBDCB2"
LEATHER = "7D5638"
DARK_LEATHER = "523A2A"
CANVAS = "B9A985"
RED = "E8503F"
INK = "2A3550"
PALE = "E4ECF3"
LINE = "8FB4E6"

BODY = k.Skin([(.775, .105, .088), (.725, .212, .138), (.62, .250, .164), (.50, .246, .166), (.40, .222, .154), (.28, .194, .140),
               (.16, .190, .138), (.02, .198, .142)], 2.6)
HEAD = k.Skin([(.09, .148, .156), (.04, .154, .164), (-.02, .156, .166), (-.08, .147, .158), (-.128, .120, .132)], 2.15)
SHAFT = .05  # the pole stands this far in front of the wrist


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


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


def ring(r, n=36, y=0.0):
    return [(r * math.cos(2 * math.pi * i / n), y, r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def rod(y0, y1, r, segs=10, r1=None, cuts=0):
    """A straight round bar along Y with flat ends, without vm.cylinder's many rings."""
    r1 = r if r1 is None else r1
    q = [i / (cuts + 1) for i in range(cuts + 2)]
    return k.sweep([(0, lerp(y0, y1, t), 0) for t in q], (1, 0, 0), [k.ring_pts(lerp(r, r1, t), lerp(r, r1, t), segs) for t in q])


# ------------------------------------------------------------------ head

def head(b):
    add = Kit(b, "head", b.bone("head"))
    # Neck bellows and the sealed shell.
    add(vm.loft([(-.215, .098, .094, 2, 0, -.006), (-.185, .108, .104, 2, 0, -.006), (-.165, .096, .092, 2, 0, -.006), (-.140, .108, .106, 2, 0, -.004),
                 (-.110, .104, .104, 2)], 14, cap0=None, cap1=0), PAINT, hexa=NAVY)
    add(HEAD.mesh(24, cap0=0, cap1=.15), HULL)

    # The opaque visor in a brass frame, with the horizon scale lit across it.
    a, top, low = 64, .050, -.064
    ys = [top, .012, -.026, low]
    glass, _ = HEAD.sheet([-a, -a, -a, -a + 6], [a, a, a, a - 6], ys, .007, .014, 13)
    add(glass, TRIM, hexa="17223C")
    edge = [HEAD.around(d, low, .010)[0] for d in range(-a + 6, a - 5, 12)] + [HEAD.around(a, y, .010)[0] for y in (-.026, .012, top)] + \
           [HEAD.around(d, top, .010)[0] for d in range(a - 12, -a, -13)] + [HEAD.around(-a, y, .010)[0] for y in (top, .012, -.026)]
    add(vm.tube(edge + edge[:1], .0085, 5), TRIM, hexa=BRASS)
    line, _ = HEAD.sheet(-54, 54, [-.002, -.010, -.018], .014, .006, 13)
    add.lit(line, "core")
    for d, y0, y1, w in ((0, .028, -.048, 1.7), (-27, .008, -.028, 1.3), (27, .008, -.028, 1.3)):
        tick, _ = HEAD.sheet(d - w, d + w, [y0, y1], .015, .006, 2)
        add.lit(tick, "core")

    # Chin guard: a keeled plate with breather slots and two brass filters.
    grid = []
    for i in range(11):
        d = lerp(-74, 74, i / 10)
        keel = math.exp(-(d / 20) ** 2)
        grid.append([tuple(HEAD.around(d, y - .008 * keel * t, .012 + keel * .016 * math.sin(math.pi * min(1, .25 + t * .7)))[0])
                     for t, y in ((0, -.070), (.35, -.092), (.7, -.114), (1, -.130))])
    guard, _ = k.shell(grid, .016)
    add(guard, HULL)
    for i in range(3):
        y = -.083 - i * .016
        pts = [HEAD.around(d, y, .027 + .006 * math.cos(math.radians(d * 4)))[0] for d in (-14 + 2 * i, 0, 14 - 2 * i)]
        add(k.sweep(pts, (0, 1, 0), [(-.004, -.004), (.004, -.004), (.004, .004), (-.004, .004)]), SMALL, hexa=DEEP)
    for s in (-1, 1):
        p, n = HEAD.around(43 * s, -.100, .014)
        can = k.place(p, n + Vector((0, -.25, 0))) @ rot(x=90)
        add(vm.cylinder(.026, .023, .026, 12), METAL, can, hexa=BRASS)
        add(vm.cylinder(.015, .013, .006, 10), SMALL, can @ tr(0, .026, 0), hexa=DEEP)
        # Ear pods.
        pod = tr(.150 * s, -.012, -.012) @ rot(z=-90 * s)
        add(rod(0, .030, .050, 14, .043), PAINT, pod, hexa=NAVY)
        add(vm.torus(.034, .007, 12, 4), TRIM, pod @ tr(0, .030, 0), hexa=BRASS)
        add.lit(vm.cylinder(.022, .018, .010, 10), "tint", pod @ tr(0, .028, 0))

    # The explorer's crown: brim, hat band, ribs, and the meridian line over it.
    def droop(v):
        return Vector((v.x, v.y - (.010 if v.z > 0 else .034) * (v.z / .26) ** 2 + .010 * (v.x / .23) ** 2, v.z))
    add(vm.deform(vm.loft([(.106, .130, .138, 2.1), (.102, .160, .170, 2.05), (.084, .212, .232, 2), (.074, .232, .256, 2), (.066, .232, .256, 2),
                           (.070, .210, .230, 2), (.076, .150, .160, 2.1)], 28, cap0=0, cap1=0), droop), HULL)
    edge = [tuple(droop(Vector((.234 * math.sin(2 * math.pi * i / 28), .070, .258 * math.cos(2 * math.pi * i / 28))))) for i in range(29)]
    add(vm.tube(edge, .0080, 4), TRIM, hexa=BRASS)
    crown = k.Skin([(.080, .152, .160), (.130, .150, .158), (.172, .136, .144), (.208, .108, .116), (.232, .070, .076)], 2.05)
    add(crown.mesh(24, cap0=.42, cap1=None), HULL)
    fold = [(.098, .158), (.106, .168), (.115, .160), (.124, .167), (.133, .159), (.142, .164), (.150, .152)]  # a folded cloth band
    add(vm.loft([(y, r * .955, r, 2.05) for y, r in fold], 24, cap0=None, cap1=None), PAINT, hexa=NAVY)
    arc = [crown.around(180, y, .004)[0] for y in (.156, .178, .208, .232)] + [Vector((0, .262, -.03)), Vector((0, .266, .01)), Vector((0, .252, .052))]
    add.plate(k.sweep(arc, (1, 0, 0), k.chamfered(.036, .018, .005)), METAL, hexa=BRASS)
    up = [p + Vector((0, .010 if i > 2 else .003, -.012 if i < 3 else 0)) for i, p in enumerate(arc)]
    add.lit(k.sweep(up, (1, 0, 0), k.chamfered(.017, .010, .003)), "tint", flat=True)
    for s in (-1, 1):
        for d in (58, 122):
            rib = [crown.around(d * s, y, .002)[0] for y in (.156, .178, .208, .232)]
            add(vm.tube(rib, .005, 3), SMALL, hexa="B7C6D3")

    # Compass dial on the front of the crown; the needle turns before it.
    dial = tr(0, .17, .136) @ rot(x=90)
    add(rod(-.022, .004, .052, 18, .070), METAL, dial, hexa=OLD_BRASS)
    add(vm.torus(.070, .0095, 20, 5), TRIM, dial @ tr(0, .006, 0), hexa=BRASS)
    add.lit(rod(.003, .009, .064, 18), SMALL, dial, hexa="F3EDD8")
    for i in range(8):
        t = 45 * i
        long = i % 2 == 0
        add(k.bar(.008 if long else .005, .018 if long else .010, .004), SMALL, tr(0, .17, .146) @ rot(z=t) @ tr(0, .052, 0), hexa=INK)
    needle = Kit(b, "_needle", b.bone("_needle"), tr(0, 0, .108))
    needle.lit(vm.slab([(-.017, 0), (.017, 0), (0, .056)], .010, .002, 1), "rgb:FF5C4D")
    needle.lit(vm.slab([(-.017, 0), (0, -.056), (.017, 0)], .010, .002, 1), SMALL, hexa=NAVY)
    needle(vm.ellipsoid(.012, .012, .010, 8, 4), TRIM, tr(0, 0, .006), hexa=BRASS)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    add = Kit(b, "torso", vm.split(torso, hips, .12, .18))
    top, low = Kit(b, "torso", torso), Kit(b, "torso", hips)
    low(vm.loft([(-.150, .130, .100, 2.5), (-.08, .188, .134, 2.6), (.02, .200, .143, 2.6), (.06, .198, .142, 2.6)], 18, cap0=.3, cap1=None), PAINT, hexa=NAVY)
    add(BODY.mesh(14), PAINT, hexa=NAVY)
    for i in range(3):  # quilted waist
        y = .315 - i * .046
        rx, rz = BODY.section(y)
        add(vm.loft([(y - .021, rx, rz, 2.6), (y - .008, rx + .013, rz + .013, 2.6), (y + .008, rx + .013, rz + .013, 2.6),
                                                           (y + .021, rx, rz, 2.6)], 16, cap0=None, cap1=None), PAINT, hexa="3B4A6B")

    # Breastplate and backplate with rolled brass edges.
    ys = [.712, .66, .59, .51, .44, .385, .345]
    a = [30, 46, 58, 64, 62, 50, 30]
    plate, _ = BODY.sheet([-x for x in a], a, ys, .022, .028, 13)
    top(plate, HULL)
    rim = [BODY.around(s * x, y, .022)[0] for s, seq in ((-1, list(zip(a, ys))), (1, list(zip(a, ys))[::-1])) for x, y in seq]
    top(vm.tube(rim, .0085, 4), TRIM, hexa=BRASS)
    back, _ = BODY.sheet([180 - x for x in a], [180 + x for x in a], ys, .018, .024, 9)
    top(back, HULL)

    # Team light: a sash line all round, under the plates.
    rx, rz = BODY.section(.318)
    top(vm.band(.290, .346, rx + .028, rz + .028, 2.6, .030, 24), PAINT, hexa=DEEP)
    top.lit(vm.band(.303, .333, rx + .036, rz + .036, 2.6, .020, 24), "team")

    chart(top)
    for s in (-1, 1):  # grid lines let into the plate, and its bolts
        for y in (.635, .455):
            pts = [BODY.around(d * s, y, .025)[0] for d in (36, 45, 54)]
            top.lit(k.sweep(pts, (0, 1, 0), k.chamfered(.012, .008, .002)), "tint", flat=True)
        for d, y in ((50, .595), (54, .50)):
            p, n = BODY.around(d * s, y, .024)
            top(vm.ellipsoid(.011, .011, .007, 8, 4), "rgb:FFFFFF+metal", k.place(p, n), hexa=BRASS)

    # Gorget: a pale collar ring the helmet turns in.
    loop = []
    for i in range(20):
        t = 2 * math.pi * i / 20
        rear = .5 - .5 * math.cos(t)
        loop.append((.142 * math.sin(t), .728 + .030 * rear, -.006 + .124 * math.cos(t)))
    top(k.sweep(loop, (0, 1, 0), [(-.034, -.030), (-.024, -.030), (.018, .010), (.018, .024), (.006, .028), (-.034, -.004)], close=True), HULL)
    top(vm.tube([(x, y + .018, z) for x, y, z in loop + loop[:1]], .009, 4), TRIM, hexa=BRASS)

    # Tool belt: buckle, pouch, two chalk tubes and a reel of measuring tape.
    add(vm.band(.075, .125, .222, .166, 2.6, .024, 20), PAINT, hexa=LEATHER)
    add.plate(k.block(.090, .068, .026, .009), METAL, tr(0, .100, .170), hexa=BRASS)
    add.plate(k.block(.050, .032, .012, .004), PAINT, tr(0, .100, .184), hexa=DEEP)
    p, n = BODY.around(-66, .070, .040)
    f = k.place(p, n)
    low.plate(k.block(.105, .110, .052, .010), PAINT, f, hexa=LEATHER)
    low.plate(k.block(.112, .046, .062, .008), PAINT, f @ tr(0, .036, 0), hexa=DARK_LEATHER)
    low(vm.cylinder(.010, .010, .010, 8), METAL, f @ tr(0, .022, .030) @ rot(x=90), hexa=BRASS)
    for i, d in enumerate((-32, -22)):
        p, n = BODY.around(d, .090, .036)
        f = k.place(p, n)
        add(rod(-.036, .038, .014, 8), PAINT, f, hexa=(CHART, RED)[i])
        add(rod(.030, .050, .016, 8), TRIM, f, hexa=BRASS)
    p, n = BODY.around(152, .085, .030)
    f = k.place(p, n) @ rot(x=90)
    low(rod(0, .036, .052, 14), PAINT, f, hexa=CHART)
    low(vm.torus(.036, .007, 12, 4), TRIM, f @ tr(0, .036, 0), hexa=BRASS)


def chart(add):
    """The roller chart: a strip of map wound between two brass rollers."""
    p, _ = BODY.on(0, .545, .030)
    base = tr(0, p.y, p.z)
    w, h = .096, .072
    add.plate(k.block(.214, .190, .030, .010), PAINT, base @ tr(0, 0, -.004), hexa=DEEP)
    paper = [[(x, h * math.cos(math.pi * j / 6), .016 + .012 * math.sin(math.pi * j / 6)) for j in range(7)] for x in (-.088, 0, .088)]
    sheet, _ = k.shell(paper, .008)
    add.lit(sheet, SMALL, base, hexa=CHART)

    def on(x, y, lift):
        return (x, y, .016 + .012 * math.sqrt(max(0, 1 - (y / h) ** 2)) + lift)
    for x in (-.052, 0, .052):
        add(vm.tube([on(x, y, .001) for y in (.058, .02, -.02, -.058)], .0024, 3), SMALL, base, hexa="8AA3B8")
    for y in (.030, -.030):
        add(vm.tube([on(x, y, .001) for x in (-.086, 0, .086)], .0024, 3), SMALL, base, hexa="8AA3B8")
    route = [(-.070, -.046), (-.044, -.022), (-.018, -.030), (.008, .002), (.034, .012), (.060, .042)]
    add(vm.tube([on(x, y, .003) for x, y in route], .0052, 4), SMALL, base, hexa=RED)
    for x, y in (route[0], route[3], route[5]):
        add(vm.ellipsoid(.011, .011, .007, 8, 4), SMALL, base @ tr(*on(x, y, .003)), hexa=INK)
    for s in (-1, 1):
        bar = base @ tr(-.116, (h + .012) * s, .018) @ rot(z=-90)
        add(rod(0, .232, .0145, 8), METAL, bar, hexa=BRASS)
        add.plate(k.block(.012, .176, .034, .004), TRIM, base @ tr(.104 * s, 0, .012), hexa=OLD_BRASS)
    add(rod(-.008, .012, .023, 10), METAL, base @ tr(.122, h + .012, .018) @ rot(z=-90), hexa=BRASS)


def mantle(b):
    """The star chart worn as a mantle: navy cloth with a drawn grid and one
    route, longer on the left. In torso space, moved to its pivot."""
    o = b.mat("_mantle").translation - b.mat("torso").translation
    add = Kit(b, "_mantle", b.bone("_mantle"), tr(*(-o)))
    collar = Vector((0, 0, 0))

    def at(u, t, off=0.0):
        hem = lerp(-.10, -.34, .5 + .5 * u)
        y = lerp(.735 - .050 * u * u, hem, t)
        wide = lerp(.215, .285, smoothstep(0, .8, t))
        fold = (.016 * t + .004) * math.cos(u * 9.5 + .6)
        z = -(.180 - .055 * u * u * (1 - t) + .100 * t ** 1.3 + fold + off)
        return Vector((u * wide + .012 * t, y, z)) + collar
    us = [lerp(-1, 1, i / 14) for i in range(15)]
    out, lining = k.shell([[tuple(at(u, j / 8)) for j in range(9)] for u in us], .011)
    add(out, PAINT, hexa="2C3A5E")
    add(lining, PAINT, hexa=CHART)
    add(vm.tube([at(-1, j / 6) for j in range(7)] + [at(u, 1) for u in us[1:-1]] + [at(1, j / 6) for j in range(6, -1, -1)], .0085, 5), PAINT, hexa=CHART)
    for u in (-.62, -.05, .55):
        add(vm.tube([at(u, .06 + .90 * j / 8, .005) for j in range(9)], .0052, 3), SMALL, hexa=LINE)
    for t in (.30, .55, .80):
        add(vm.tube([at(u, t, .005) for u in us[::2]], .0052, 3), SMALL, hexa=LINE)
    # The route home: amber dashes from mark to mark.
    way = [(-.78, .90), (-.50, .70), (-.18, .76), (.20, .62), (.42, .84), (.80, .68)]
    for (u0, t0), (u1, t1) in zip(way, way[1:]):
        for q in (.18, .52):
            add(vm.tube([at(lerp(u0, u1, e), lerp(t0, t1, e), .013) for e in (q, q + .13, q + .26)], .0105, 4), SMALL, hexa="F0B54A")
    for u, t in way:
        add(vm.ellipsoid(.023, .023, .010, 8, 4), SMALL, tr(*at(u, t, .012)), hexa="FFF3D0")
    # Brass clasps at the shoulders.
    for s in (-1, 1):
        add(rod(0, .016, .030, 10, .025), METAL, k.place(at(.84 * s, .03, .004), (0, .35, -1)) @ rot(x=90), hexa=BRASS)


def case(b, torso):
    """The map case across the back, a chart sticking out of its open end."""
    add = Kit(b, "torso", torso, tr(-.020, .500, -.296) @ rot(z=-34))
    add(rod(-.300, .300, .066, 14, cuts=5), PAINT, hexa=LEATHER)
    for y in (-.285, .275):
        add(rod(y - .023, y + .023, .076, 14), METAL, hexa=BRASS)
    for y in (-.13, .13):
        add(vm.band(y - .018, y + .018, .073, .073, 2, .014, 14), PAINT, hexa=DARK_LEATHER)
        add.plate(k.block(.036, .046, .014, .004), METAL, tr(0, y, -.076), hexa=BRASS)
    add.lit(vm.band(-.022, .022, .073, .073, 2, .014, 14), "team")
    for x, z, r, h, c in ((.012, .010, .036, .130, CHART), (-.024, -.020, .022, .090, "D9E3EC")):
        add(rod(.290, .290 + h, r, 12), PAINT, tr(x, 0, z), hexa=c)
        add(rod(.290 + h, .294 + h, r * .55, 8), SMALL, tr(x, 0, z), hexa="8E7B55")
    add(vm.band(.355, .372, .040, .040, 2, .010, 12, .012, .010), SMALL, hexa=RED)
    # Its strap: over the left shoulder and down across the ribs.
    s = Kit(b, "torso", torso)
    pts, nrm = [], []
    for x, y, r in ((.170, .690, True), (.176, .752, None), (.186, .690, False), (.205, .60, False), (.215, .50, False), (.205, .40, False)):
        if r is None:
            q, n = Vector((x, y, 0)), Vector((.2, 1, 0))
        else:
            q, n = BODY.on(x, y, .032, r)
        pts.append(q)
        nrm.append(n)
    s(vm.ribbon(pts, nrm, .040, .012), PAINT, hexa=LEATHER)
    q, n = BODY.on(.200, .628, .036)
    s.plate(k.block(.056, .032, .012, .004), METAL, k.place(q, n), hexa=BRASS)


def sextant(b):
    """A brass sextant on a leather hanger."""
    add = Kit(b, "_sextant", b.bone("_sextant"), rot(y=72))
    add(vm.ribbon([(0, .020, .020), (0, -.02, .034), (0, -.060, .036)], [(0, .2, 1), (0, 0, 1), (0, 0, 1)], .034, .010), PAINT, hexa=LEATHER)
    z, top = .046, -.070
    arc = [(.150 * math.sin(math.radians(d)), top - .150 * math.cos(math.radians(d)), z) for d in range(-38, 39, 19)]
    add.plate(k.sweep(arc, (0, 0, 1), k.chamfered(.016, .026, .005)), METAL, hexa=BRASS)
    for d in (-38, 38):
        e = (.146 * math.sin(math.radians(d)), top - .146 * math.cos(math.radians(d)), z)
        add(vm.tube([(0, top, z), e], .0095, 6), METAL, hexa=BRASS)
    add(vm.tube([(0, top, z + .012), (.030, top - .170, z + .014)], .0075, 5), METAL, hexa="DCE5EC")
    add(vm.cylinder(.022, .022, .026, 10, .004), METAL, tr(0, top, z - .010) @ rot(x=90), hexa=OLD_BRASS)
    add(vm.cylinder(.013, .019, .100, 10), METAL, tr(-.060, top - .072, z + .018) @ rot(z=-90), hexa=OLD_BRASS)
    add.lit(vm.cylinder(.015, .015, .006, 10), "tint", tr(.036, top - .072, z + .018) @ rot(z=-90))


# ------------------------------------------------------------------ globe-grid

def globe(b):
    add = Kit(b, "_grid", b.bone("_grid"))
    r = .500
    # Equator: a brass channel, its lit track and the degree marks.
    add.plate(k.sweep(ring(r), (0, 1, 0), [(-.019, -.012), (.019, -.012), (.019, .008), (-.019, .008)], close=True), METAL, hexa=BRASS)
    add.lit(k.sweep(ring(r), (0, 1, 0), [(-.014, .004), (.014, .004), (.010, .018), (-.010, .018)], close=True), "tint")
    # Two meridian hoops: one lit, one drawn in brass.
    add.lit(vm.torus(r, .0110, 32, 4), "tint", rot(x=90))
    add(vm.torus(r - .004, .0085, 32, 4), METAL, rot(x=90, y=90), hexa=BRASS)
    for i in range(4):
        f = rot(y=90 * i) @ tr(0, 0, r)
        add.plate(k.block(.044, .066, .040, .008), PAINT, f, hexa=NAVY)
        add.lit(k.block(.020, .040, .048, .005), "tint", f, flat=True)
    for s in (-1, 1):  # poles
        add(vm.cylinder(.030, .020, .028, 10, .004), METAL, tr(0, (r - .010) * s, 0) @ rot(x=0 if s > 0 else 180), hexa=BRASS)


# ------------------------------------------------------------------ staff

def staff(b):
    add = Kit(b, "_staff", b.bone("_staff"), tr(0, 0, SHAFT))
    add(rod(-.620, 1.120, .0235, 8, cuts=8), PAINT, hexa=NAVY)
    # Range pole bands, with a team ring at three of the joints.
    for y0, y1 in ((-.50, -.30), (.16, .36), (.56, .76), (.94, 1.08)):
        add(rod(y0, y1, .0300, 10), PAINT, hexa=PALE)
    for y in (-.28, .46, .85):
        add.lit(rod(y - .022, y + .022, .0335, 10), "team")
    for y in (-.51, -.215, .145, .375, .545, .775):
        add(vm.torus(.0290, .0070, 10, 4), TRIM, tr(0, y, 0), hexa=BRASS)
    add(rod(-.100, .100, .0275, 8), PAINT, hexa=DARK_LEATHER)
    # Foot: a tread ring and a spike.
    add(vm.lathe([(.030, -.600), (.042, -.620), (.042, -.640), (.026, -.660), (.020, -.700), (.003, -.790)], 10), METAL, hexa=OLD_BRASS)

    # The neck steps back so the lantern sits over the wrist.
    head = Kit(b, "_staff", b.bone("_staff"))
    head(vm.tube([(0, 1.090, SHAFT), (0, 1.130, SHAFT * .9), (0, 1.170, SHAFT * .3), (0, 1.215, 0)], .022, 8, [.026, .024, .022, .024]), METAL, hexa=BRASS)
    head(vm.lathe([(.030, 1.205), (.054, 1.226), (.096, 1.244), (.100, 1.256), (.070, 1.262)], 16), PAINT, hexa=NAVY)
    head(vm.torus(.101, .009, 16, 4), TRIM, tr(0, 1.256, 0), hexa=BRASS)
    for i in range(4):
        t = math.radians(45 + 90 * i)
        head(vm.tube([(r * math.sin(t), y, r * math.cos(t)) for r, y in ((.098, 1.255), (.121, 1.300), (.123, 1.370), (.104, 1.432))], .0070, 4), TRIM, hexa=BRASS)
        head(vm.lathe([(.060, 1.424), (.134, 1.430), (.136, 1.442), (.084, 1.482), (.044, 1.500), (.040, 1.522), (.014, 1.534)], 14), HULL)
    # A north arrow on a ball finial.
    head(vm.lathe([(.013, 1.528), (.021, 1.548), (.010, 1.566), (.008, 1.590)], 8), METAL, hexa=BRASS)
    head.plate(vm.slab([(0, .078), (-.036, -.022), (0, .002), (.036, -.022)], .016, .003, 1), METAL, tr(0, 1.590, 0), hexa=BRASS)
    lamp = Kit(b, "_lamp", b.bone("_lamp"))
    lamp.lit(vm.ellipsoid(.084, .078, .084, 14, 8), LAMP)

    # The gripping hand: it stays on the pole, its wrist at the joint.
    w = Vector((-.34, 0, -.94)).normalized()
    x = w.cross(Vector((0, 1, 0)))
    grip = vm.Matrix(((x.x, w.x, 0, 0), (x.y, w.y, 1, 0), (x.z, w.z, 0, 0), (0, 0, 0, 1)))
    add(k.fist(1, .026), PAINT, grip @ vm.scl(1.12, 1.12, 1.12), hexa=LEATHER)

    pennant(b)


def pennant(b):
    """A survey pennant in two checkered rows, cut to a swallowtail."""
    add = Kit(b, "_flag", b.bone("_flag"))

    def at(u, v, off=0.0):
        """u 0 at the pole to 1 at the tail, v 0 at the top to 1."""
        notch = 1 - .24 * (1 - abs(v * 2 - 1)) * u
        return Vector((-.012 - .335 * u * notch, -.012 - .240 * v - .050 * u - .02 * u * v, -.020 * u + .026 * math.sin(u * 5.2 + .5) * u + off))
    cols, rows = 4, 2
    for c in range(cols):
        for r in range(rows):
            g = [[tuple(at((c + i / 2) / cols, (r + j / 2) / rows)) for j in range(3)] for i in range(3)]
            face, rear = k.shell(g, .008)
            h = (PALE, NAVY)[(c + r) % 2]
            add(face, SMALL, hexa=h)
            add(rear, SMALL, hexa=h)
    edge = [at(i / 6, 0) for i in range(7)] + [at(1, j / 4) for j in range(1, 4)] + [at(i / 6, 1) for i in range(6, -1, -1)]
    add(vm.tube([p + Vector((0, 0, -.004)) for p in edge], .0085, 4), PAINT, hexa=BRASS)
    for y in (-.030, -.232):
        add(vm.torus(.034, .0065, 10, 4), TRIM, tr(.026, y, 0), hexa=BRASS)


# ------------------------------------------------------------------ limbs

def leg(b, name, hips, side):
    thigh, shin = b.leg(name, -.50, -.90)
    add = Kit(b, name, vm.split(thigh, shin, -.50, .14))
    up, low = Kit(b, name, thigh), Kit(b, name, shin)
    add(vm.loft([(.05, .088, .096, 2.3), (-.08, .096, .104, 2.3), (-.24, .088, .098, 2.3), (-.40, .074, .082, 2.2), (-.455, .072, .080, 2.2), (-.475, .082, .090, 2.2),
                 (-.50, .072, .080, 2.2), (-.525, .082, .088, 2.2), (-.55, .072, .078, 2.2), (-.66, .070, .078, 2.2)], 11, cap0=.4, cap1=None), PAINT, hexa=NAVY)
    # Thigh plate, wrapped round the outside, on two straps.
    sk = k.Skin([(.05, .088, .096), (-.08, .096, .104), (-.24, .088, .098), (-.42, .074, .082)], 2.3)
    a0, a1 = (-52, 118) if side > 0 else (-118, 52)
    ys = [-.130, -.20, -.28, -.36, -.405]
    out, _ = sk.sheet(a0, a1, ys, .018, .018, 10)
    up(out, HULL)
    up(vm.tube([sk.around(lerp(a0, a1, i / 9), -.405, .017)[0] for i in range(10)], .007, 4), TRIM, hexa=BRASS)
    up(vm.band(-.262, -.234, .108, .117, 2.3, .012, 12), PAINT, hexa=LEATHER)
    # Tasset: a hip plate with a lit grid line, half with the hips.
    def hang(co):
        t = .7 * smoothstep(.06, -.10, co[1])
        return {hips: 1 - t, thigh: t}
    hp = k.Skin([(.09, .116, .128), (.0, .124, .136), (-.10, .130, .142), (-.19, .128, .140)], 2.4)
    tl, tr_ = (-26, 100) if side > 0 else (-100, 26)
    out, _ = hp.sheet([tl, tl, tl + 5, tl + 18], [tr_, tr_, tr_ - 5, tr_ - 22], [.055, -.03, -.11, -.160], .010, .018, 9)
    t = Kit(b, name, hang)
    t(out, HULL)
    mid = (tl + tr_) / 2 - 8 * side
    t(vm.tube([hp.around(d, y, .011)[0] for d, y in ((tl, .055), (tl, -.03), (tl + 5, -.11), (tl + 18, -.160), ((tl + tr_) / 2, -.163), (tr_ - 22, -.160), (tr_ - 5, -.11),
                                                     (tr_, -.03), (tr_, .055))], .0075, 4), TRIM, hexa=BRASS)
    t.lit(k.sweep([hp.around(mid, y, .012)[0] for y in (.030, -.05, -.125)], (1, 0, 0), k.chamfered(.012, .008, .002)), "tint", flat=True)
    # Knee cup.
    kn = Kit(b, name, vm.split(thigh, shin, -.50, .05))
    kn(vm.ellipsoid(.068, .076, .040, 12, 8), HULL, tr(0, -.500, .078))
    kn(vm.cylinder(.030, .024, .014, 10), TRIM, tr(0, -.500, .110) @ rot(x=90), hexa=BRASS)

    # Canvas gaiter: laced over the boot, two buckled straps and a loose cuff.
    low(vm.loft([(-.625, .080, .088, 2.2), (-.645, .098, .106, 2.2), (-.685, .092, .100, 2.2), (-.76, .088, .097, 2.2), (-.84, .080, .092, 2.2, 0, .004), (-.90, .088, .106, 2.3, 0, .014),
                 (-.935, .094, .118, 2.3, 0, .022)], 13, cap0=0, cap1=0), PAINT, hexa=CANVAS)
    for y, r in ((-.705, .096), (-.835, .088)):
        low(vm.band(y - .013, y + .013, r, r + .010, 2.2, .012, 13, 0, .003), PAINT, hexa=LEATHER)
        low.plate(k.block(.012, .036, .034, .004), METAL, tr((r + .002) * side, y, .010), hexa=BRASS)
    shinp = k.Skin([(-.60, .086, .094), (-.70, .092, .101), (-.82, .084, .096)], 2.2)
    out, _ = shinp.sheet([-34, -40, -36, -16], [34, 40, 36, 16], [-.585, -.66, -.76, -.815], .018, .016, 7)
    low(out, HULL)
    low.lit(k.sweep([shinp.around(0, y, .020)[0] for y in (-.615, -.70, -.785)], (1, 0, 0), k.chamfered(.013, .008, .002)), "tint", flat=True)
    # Hiking boot: brown leather, pale toe cap, a ridged sole.
    b.add(vm.loft([(-1.000, .070, .130, 2.8, 0, .040), (-.975, .077, .138, 2.8, 0, .040), (-.935, .074, .120, 2.5, 0, .028), (-.89, .066, .088, 2.3, 0, .010)], 14, cap0=0, cap1=None),
          PAINT, shin, at=name, color=flat(LEATHER))
    low(vm.loft([(-1.020, .078, .142, 3, 0, .040), (-.990, .084, .149, 3, 0, .040)], 14, cap0=0, cap1=0), PAINT, hexa="2A2422")
    low(vm.sphere_patch(.087, -90, 90, 0, 84, 10, 4, ry=.068, rz=.100, center=(0, -.992, .092)), HULL)
    for i in range(3):
        low(vm.tube([(-.036, -.930 - .008 * i, .118 + .022 * i), (.036, -.930 - .008 * i, .118 + .022 * i)], .006, 4), SMALL, hexa=CHART)


def arm(b, name, side):
    upper, fore = b.arm(name, -.33)
    add, up, low = Kit(b, name, vm.split(upper, fore, -.33, .13)), Kit(b, name, upper), Kit(b, name, fore)
    add(vm.loft([(.045, .062, .066, 2.1), (-.02, .076, .080, 2.1), (-.14, .070, .074, 2.1), (-.27, .062, .066, 2.1), (-.295, .072, .076, 2.1), (-.32, .062, .066, 2.1),
                 (-.345, .072, .075, 2.1), (-.37, .062, .064, 2.1), (-.50, .054, .057, 2.1), (-.62, .044, .047, 2.1)], 11, cap0=.4, cap1=.5), PAINT, hexa=NAVY)
    # Pauldron: two lames with brass rims; grid lines and the team bar on top.
    lames = ((.024, .128, (62, 38, 12, -12)), (-.050, .118, (6, -16, -38)))

    def pt(c, q, y, r, lift=0.0):
        a, e, r = math.radians(c), math.radians(q), r + lift
        return (side * (math.cos(a) * r * math.cos(e) - .012), y + r * .80 * math.sin(e), math.sin(a) * r * 1.14 * math.cos(e))
    for j, (y, r, qs) in enumerate(lames):
        cs = [lerp(-108, 108, i / 10) for i in range(11)]
        out, _ = k.shell([[pt(c, q, y, r) for q in qs] for c in cs], .014)
        up(out, HULL)
        up(vm.tube([pt(c, qs[-1], y, r) for c in cs], .0085, 4), TRIM, hexa=BRASS)
    y, r = lames[0][0], lames[0][1]
    up(vm.ellipsoid(.066, .030, .078, 14, 6), HULL, tr(-.004 * side, .122, 0))
    for c in (-62, 62):
        up.lit(k.sweep([pt(c, q, y, r, .004) for q in (50, 24, -4)], (0, 0, 1), k.chamfered(.012, .010, .002)), "tint", flat=True)
    bar = [pt(c, 34, y, r, .006) for c in (-40, -20, 0, 20, 40)]
    up.lit(k.sweep(bar, (0, 1, 0), k.chamfered(.034, .014, .004)), "team", flat=True)
    # Elbow cup and a plated bracer with a leather cuff.
    low(vm.ellipsoid(.050, .056, .034, 10, 6), HULL, tr(0, -.335, -.058))
    low(vm.loft([(-.400, .062, .065, 2.4), (-.412, .074, .077, 2.4), (-.50, .068, .071, 2.4), (-.575, .062, .065, 2.4), (-.590, .052, .055, 2.4)], 14, cap0=0, cap1=0), HULL)
    for y, r in ((-.420, .078), (-.568, .067)):
        low(vm.band(y - .009, y + .009, r, r + .003, 2.4, .012, 12), TRIM, hexa=BRASS)
    if side < 0:
        low(vm.ellipsoid(.043, .046, .043, 10, 7), PAINT, tr(0, -.680, 0), hexa=DARK_LEATHER)
        low(vm.loft([(-.585, .050, .052, 2), (-.66, .043, .045, 2)], 12, cap0=None, cap1=None), PAINT, hexa=DARK_LEATHER)
        return
    # Left: a protractor dial on the bracer, and a bare working hand.
    f = tr(.068, -.495, .006) @ rot(z=-90)
    low(rod(0, .018, .046, 14, .042), METAL, f, hexa=OLD_BRASS)
    low.lit(rod(.017, .022, .034, 12), "tint", f)
    low.plate(k.bar(.008, .006, .060), SMALL, f @ tr(0, .023, 0) @ rot(y=30), hexa=INK)
    low(vm.loft([(-.585, .050, .052, 2), (-.66, .034, .042, 2)], 12, cap0=None, cap1=None), PAINT, hexa=DARK_LEATHER)
    low(k.open_hand(1, 1.0, 1.16), PAINT, tr(0, -.640, 0), hexa=LEATHER)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    leg(b, "leg_l", hips, 1)
    leg(b, "leg_r", hips, -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    mantle(b)
    case(b, torso)
    sextant(b)
    staff(b)
    globe(b)
    head(b)
