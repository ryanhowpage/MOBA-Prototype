"""Siege Engineer (Deep Space): Sapper of the Iron Court.

The bomb suit is studded leather and mail. A sealed iron helm wears a ram's
face with two curled horns, a planked siege shield is strapped to the left arm
(at full size it is Blast Mat), and three powder kegs ride on the back with a
fuse hanging out of them. The hammer is a short battering ram: an oak trunk
with a bronze ram's head at both ends.
"""

import math

import vm
from skinkit import Skin, curve
from skins import _burning as f
from skins import _fire_rock as r
from skins import _powder as p
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.sapper import BODY

LEATHER, DARK, IRON, STEEL, BRONZE = "7A4B2A", "2A211C", "565C65", "8E969E", "C08A3E"
WOOD, HORN = ("5E4026", "A9794A"), ("6B5236", "E0CC9E")
SLIT, BLINK, FACE = "var:_glow_mat", "var:_blink_mat", "var:_hammer_head_mat"
HELM = k.Skin([(.215, .060, .070), (.195, .100, .112), (.150, .140, .154), (.090, .160, .174), (.030, .164, .178), (-.040, .158, .172), (-.100, .138, .152), (-.150, .124, .134)], 2.2)


def build(b):
    s = Skin(b, __file__)
    s.swap = lambda c: c
    table = {"hull": LEATHER, "trim": DARK, "paint2": "3F444C", "A9ACAF": STEEL + "m", "55585C": IRON + "m", "F2C230": BRONZE, "17161A": "1E1915", "6A4024": "4A2C18", "D9CDA8": "C9B78A",
             "C9B489": "8A5E34", "4B2E1C": "5E3E22", "17191A": "15130F", "C9402C": BRONZE, "A63A22": BRONZE, "4A4335": "5E4026", "2E2A24": "4A301C"}
    kept = s.body(drop=["head", "charge", "pack", *range(5, 8), 28, 35, 36, *range(63, 66), 68, 73, 74, 75, *range(77, 80), 82, 88, 89, *range(96, 102), 104, 105, *range(147, 173), *range(177, 203)], change=f.repaint(table))
    p.thin(kept, .52)
    helm(s)
    body(s)
    skirt(s)
    kegs(s)
    arms(s)
    ram(s)
    carried(s)


# ------------------------------------------------------------------ the helm

def helm(s):
    h = s.on("head")
    iron = r.mottled("474D56", "6A717B", 14)
    h.add(HELM.mesh(26, cap0=.3, cap1=0), lambda co: iron(co), flat=False)
    h.add(vm.loft([(-.100, .118, .124, 2.2), (-.180, .126, .130, 2.2)], 18, cap0=None, cap1=None), DARK)
    # Eyes: two slits the ram looks through; the nose plate runs between them.
    out, _ = HELM.sheet(-62, 62, [.082, .058, .034], .010, .010, 13)
    s.on("head").add(out, SLIT)
    # Brow and cheeks: thick plates that close round the slits.
    ys, a = [.170, .130, .088], [44, 60, 68]
    out, back = HELM.sheet([-v for v in a], a, ys, .030, .026, 13)
    h.add(vm.merge(out, back), IRON + "m")
    ys, a = [.030, -.020, -.080, -.135], [70, 66, 54, 40]
    out, back = HELM.sheet([-v for v in a], a, ys, .032, .028, 13)
    h.add(vm.merge(out, back), IRON + "m")
    # The muzzle: long, bent down, heavy at the lips.
    rows = [((0, .190, .128), .074, .046), ((0, .140, .186), .064, .066), ((0, .075, .226), .048, .080), ((0, .005, .252), .044, .088), ((0, -.052, .272), .054, .088), ((0, -.094, .270), .060, .070), ((0, -.122, .244), .040, .046)]
    sec = lambda w, d: [(w * .30, d * .5), (w * .74, d * .28), (w * .98, -d * .08), (w, -d * .5), (-w, -d * .5), (-w * .98, -d * .08), (-w * .74, d * .28), (-w * .30, d * .5)]
    h.add(k.bevel(k.sweep([q[0] for q in rows], (1, 0, 0), [sec(q[1], q[2]) for q in rows]), .006), lambda co: r.blend(r.rgb("6E757F"), r.rgb("A4ACB5"), smoothstep(.16, .28, co.z)), flat=True)
    h.add(k.sweep([(0, .205, .150), (0, .146, .216), (0, .075, .264), (0, .000, .294), (0, -.050, .312)], (1, 0, 0), k.chamfered(.026, .016, .005)), BRONZE + "m", flat=True)
    for d in (-1, 1):
        # Nostrils, breathing holes, rivets, a bronze brow over each slit.
        h.add(vm.ellipsoid(.016, .011, .010, 8, 5), "15110Dn", k.place((.036 * d, -.078, .290), (.55 * d, -.1, 1)) @ rot(z=-34 * d))
        for i in range(3):
            q, n = HELM.around(33 * d, -.040 - .026 * i, .034)
            h.add(k.block(.034, .009, .008, .002), "15110Dn", k.place(q, n), flat=True)
        line = [HELM.around(a * d, y, .040)[0] for a, y in ((16, .092), (34, .104), (52, .102), (68, .088))]
        h.add(vm.tube(line, .013, 6, [.015, .015, .012, .007]), BRONZE + "m")
        for a, y in ((24, .150), (46, .140), (60, .004), (48, -.086), (30, -.128)):
            q, n = HELM.around(a * d, y, .036)
            h.add(vm.ellipsoid(.009, .009, .007, 6, 4), BRONZE + "m", k.place(q, n))
        # An iron ear, laid back under the horn.
        out, inn = r.ear(.030, .105, .6, .5, .010, 5, 4)
        h.add(vm.merge(out, inn), IRON + "m", tr(.158 * d, .050, -.055) @ rot(z=-100 * d) @ rot(y=20 * d))
        horn(s, d)
    # Team light: a bar down the back and one round the neck guard.
    g = [[HELM.around(180 + d, y, .012)[0] for y in (.150, .100, .040, -.030)] for d in (-10, 0, 10)]
    h.add(k.shell(g, .012)[0], "team")
    g = [[HELM.around(d, y, q)[0] for y, q in ((-.060, .010), (-.110, .034), (-.165, .070))] for d in [lerp(78, 282, i / 14) for i in range(15)]]
    h.add(vm.merge(*k.shell(g, .014)), IRON + "m")
    h.add(vm.tube([c[-1] for c in g], .010, 6), BRONZE + "m")


def horn(s, d):
    pen = s.on("_horn_l" if d > 0 else "_horn_r", like="head")
    pts = []
    for i in range(15):
        t = i / 14
        a = math.radians(lerp(62, 432, t))
        q = lerp(.128, .050, t ** .9)
        pts.append((d * lerp(.120, .285, smoothstep(0, .9, t)), .022 + math.sin(a) * q * 1.04, -.040 + math.cos(a) * q * 1.12))
    line = [Vector(q) for q in pts]
    lo, hi = r.rgb(HORN[0]), r.rgb(HORN[1])

    def color(co):
        i = min(range(len(line)), key=lambda q: (line[q] - co).length_squared)
        t = i / 14
        return r.blend(lo, hi, .15 + .85 * t + .16 * math.sin(co.x * 90 + co.y * 120 + co.z * 120))
    pen.add(r.horn(pts, .062, .008, 7, 13, .15, 3, .85), color)
    pen.add(vm.torus(.060, .012, 14, 6), BRONZE + "m", k.place(pts[0], Vector(pts[1]) - Vector(pts[0])) @ rot(x=90))


# ------------------------------------------------------------------ the suit

def studs(pen, spots, rad=.010, color=BRONZE + "m"):
    pen.add(vm.merge(*[vm.moved(vm.ellipsoid(rad, rad, rad * .7, 5, 3), k.place(q, n)) for q, n in spots]), color)


def body(s):
    t = s.on("torso")
    # A breastplate in three lames with a raised keel, studs in the seams.
    for y0, y1, a0, a1, lift in ((.690, .585, 44, 60, .036), (.600, .480, 58, 62, .030), (.495, .375, 60, 52, .024)):
        out, back = BODY.sheet([-a0, -(a0 + a1) / 2, -a1], [a0, (a0 + a1) / 2, a1], [y0, (y0 + y1) / 2, y1], lift, .020, 11)
        t.add(vm.merge(out, back), r.mottled("4C525B", "737B85", 12))
        t.add(vm.tube([BODY.around(lerp(-a1, a1, i / 8), y1, lift + .001)[0] for i in range(9)], .008, 5), BRONZE + "m")
        studs(t, [BODY.around(a * d, lerp(y0, y1, .72), lift + .002) for d in (-1, 1) for a in (24, 46)])
    # A strap of iron nails over the shoulder, long as fingers, points up.
    for i, (x, y) in enumerate(((.118, .640), (.088, .592), (.058, .545), (.026, .496), (-.006, .446), (-.040, .396), (-.078, .342))):
        q, n = BODY.on(x, y, .058)
        m = k.place(q, n) @ rot(z=-33)
        t.add(vm.merge(vm.moved(vm.cylinder(.0085, .0085, .070, 6), tr(0, -.040, 0)), vm.moved(vm.cylinder(.0085, .001, .026, 6), tr(0, .030, 0)), vm.moved(vm.cylinder(.015, .015, .010, 6), tr(0, -.048, 0))), STEEL + "m", m)
    # Studs all over the leather.
    spots = [BODY.around(a, y, .012) for y in (.300, .400, .500, .600) for a in (76, 100, 124, 236, 260, 284)]
    studs(t, spots, .009)
    # A bronze buckle with a ring, and a mallet head hung at the side.
    t.add(vm.moved(vm.torus(.034, .008, 16, 6), rot(x=90)), BRONZE + "m", tr(0, .180, .172))
    for name, d in (("leg_l", 1), ("leg_r", -1)):
        g = s.on(name)
        limb = k.Skin([(.060, .092, .098), (-.120, .100, .106), (-.300, .090, .096), (-.440, .080, .086), (-.520, .074, .080), (-.640, .078, .084), (-.800, .070, .076)], 2.2)
        g.add(vm.merge(*limb_strap(limb, -.300, .022)), "3E2616")
        studs(g, [limb.around(a, -.300, .026) for a in range(0, 360, 45)], .008)
        # A greave: one iron plate down the shin with a ridge.
        out, back = limb.sheet([-58, -62, -50], [58, 62, 50], [-.570, -.690, -.810], .030, .018, 9)
        g.add(vm.merge(out, back), r.mottled("4C525B", "737B85", 12))
        g.add(k.sweep([limb.around(0, y, .036)[0] for y in (-.565, -.690, -.810)], (1, 0, 0), k.chamfered(.018, .014, .004)), BRONZE + "m", flat=True)
        g.add(k.shard(k.slate([(-.060, -.050), (.060, -.050), (.076, .010), (0, .082), (-.076, .010)], .050, -.030, (0, .008, .070)), .006), IRON + "m", tr(0, -.500, .086), flat=True)


def limb_strap(limb, y, lift):
    return k.shell([[limb.around(360 * i / 16, y + d, lift)[0] for d in (.020, -.020)] for i in range(17)], .010)


def mail(top, low, a0, a1, w0, w1, rows, cols):
    """A panel of ring mail as rows of small teeth, each row lapped over the next."""
    out = []
    for j in range(rows):
        g = []
        for i in range(cols * 2 + 1):
            a = math.radians(lerp(a0, a1, i / (cols * 2)))
            col = []
            for v, up in ((j / rows, .0), ((j + (1.16 if i % 2 else .86)) / rows, .010)):
                wide = lerp(w0, w1, v)
                col.append((math.sin(a) * (.176 * wide + up), lerp(top, low, v), math.cos(a) * (.140 * wide + up)))
            g.append(col)
        out += list(k.shell(g, .008))
    return vm.merge(*out)


def skirt(s):
    steel = lambda co: r.blend(r.rgb("4E545C"), r.rgb("A3ABB4"), .5 + .5 * math.sin(co.y * 151 + 1.0) * math.cos(math.atan2(co.x, co.z) * 21))
    for node, a0, a1 in (("_skirt_f", -66, 66), ("_skirt_b", 104, 256)):
        soft = s.b.bone(node)
        hips = s.b.bone("hips")
        top = s.b.mat(node).inverted() @ s.b.mat("hips")

        def rule(co, soft=soft, hips=hips, back=top.inverted()):
            w = smoothstep(.13, .02, (back @ co).y)
            return {soft: w, hips: 1 - w} if 0 < w < 1 else {soft if w >= 1 else hips: 1.0}
        pen = s.on(node, weights=rule, like="hips")
        pen.add(mail(.120, -.250, a0, a1, 1.10, 1.40, 6, 8), steel, flat=False)
        pen.add(vm.tube([(math.sin(math.radians(a)) * .262, -.262, math.cos(math.radians(a)) * .212) for a in [lerp(a0, a1, i / 12) for i in range(13)]], .009, 5), BRONZE + "m")
    # A leather tongue in front with the Iron Court's plain bronze plates.
    pen = s.on("_skirt_f", like="hips")
    pen.add(k.plate([(-.050, -.215), (0, -.262), (.050, -.215), (.056, .110), (-.056, .110)], .018, .005), "4A2C18", tr(0, 0, .196) @ rot(x=-7), flat=True)
    for y in (.050, -.040, -.130):
        pen.add(k.shard(k.slate([(-.032, 0), (0, -.036), (.032, 0), (0, .036)], .012, 0, (0, 0, .020)), .003), BRONZE + "m", tr(0, y, .196 - y * .12), flat=True)


# ------------------------------------------------------------------ powder

def kegs(s):
    t = s.on("torso")
    t.add(k.block(.290, .400, .034, .010), "3E2616", tr(0, .490, -.172), flat=True)
    pen = s.on("_kegs")
    for d in (-1, 1):
        p.keg(pen, tr(.082 * d, -.030, -.108), .080, .270, WOOD)
        pen.add(vm.cylinder(.012, .010, .024, 7), DARK, tr(.082 * d, .104, -.108))
        for y in (-.105, .050):
            pen.add(vm.tube([(.02 * d, y, -.020), (.140 * d, y, -.020), (.176 * d, y, -.100), (.120 * d, y, -.192), (.0, y, -.176)], .012, 5), "3E2616")
    pen.add(k.block(.330, .026, .200, .008), IRON + "m", tr(0, -.178, -.105), flat=True)
    # The loose one lies across the top.
    top = s.on("_keg")
    p.keg(top, rot(z=90), .072, .230, WOOD)
    top.add(vm.tube(curve([Vector(q) for q in ((.0, .068, .0), (.02, .105, .010), (.06, .115, .0), (.085, .092, -.01))], 3), .007, 5), "D8C89A")
    top.add(vm.ellipsoid(.014, .014, .014, 7, 5), BLINK, tr(.088, .088, -.011))
    # Team light: a wide iron band across the pair.
    pen.add(k.block(.250, .056, .020, .005), IRON + "m", tr(0, -.030, -.196), flat=True)
    pen.add(k.block(.230, .036, .020, .004), "team", tr(0, -.030, -.203), flat=True)
    # The fuse: a coil on the right and its loose end.
    for z in (-.018, .010):
        pen.add(vm.moved(vm.torus(.066, .012, 14, 5), tr(-.182 + z, -.020, -.060) @ rot(z=90)), "D8C89A")
    u = s.on("_fuse")
    line = curve([Vector(q) for q in ((0, 0, .0), (-.030, -.070, -.010), (-.026, -.170, .012), (-.050, -.260, -.004), (-.036, -.330, .014))], 4)
    u.add(vm.tube(line, .010, 6), lambda co: r.blend(r.rgb("8E7C50"), r.rgb("E2D3A6"), .5 + .5 * math.sin(co.y * 150)))
    u.add(vm.ellipsoid(.017, .020, .017, 8, 6), BLINK, tr(-.036, -.336, .014))


# ------------------------------------------------------------------ arms and shield

def shield(pen, w, h, m, bow=.05, grip=True):
    """A siege shield facing +Z: five oak planks bowed round the arm, an iron
    rim and cross, a boss like a ram's brow."""
    n = 5
    z = lambda x: -bow * (2 * x / w) ** 2
    peak = lambda x: h / 2 + h * .10 * (1 - (2 * x / w) ** 2)
    for i in range(n):
        x0, x1 = -w / 2 + w * i / n + .003, -w / 2 + w * (i + 1) / n - .003
        pts = [(x, y, z(x) + d) for x in (x0, x1) for y in (-peak(x), peak(x)) for d in (-.014, .014)]
        pen.add(k.shard(pts, .004), p.grain(*WOOD, axis=1, size=40, seed=i * 2.1), m, flat=True)
    rim = [(x, peak(x) * d, z(x)) for d, xs in ((1, [-.5, -.25, 0, .25, .5]), (-1, [.5, .25, 0, -.25, -.5])) for x in [q * w for q in xs]]
    pen.add(vm.tube([Vector(q) for q in rim + rim[:1]], .017, 6), IRON + "m", m)
    for y in (-h * .27, h * .27):
        pen.add(k.sweep([(x, y, z(x) + .018) for x in [w * (i / 6 - .5) for i in range(7)]], (0, 1, 0), k.chamfered(.050, .014, .004)), IRON + "m", m, flat=True)
        pen.add(vm.merge(*[vm.moved(vm.ellipsoid(.012, .012, .010, 6, 4), tr(w * q, y, z(w * q) + .026)) for q in (-.40, -.20, .20, .40)]), BRONZE + "m", m)
    pen.add(k.block(.044, h * .98, .014, .004), IRON + "m", m @ tr(0, 0, .018), flat=True)
    pen.add(vm.moved(vm.lathe([(.098, 0), (.092, .020), (.062, .046), (.022, .062), (.0, .064)], 16), rot(x=90)), BRONZE + "m", m @ tr(0, 0, .014))
    # Team light over the top and across the foot.
    for d in (1, -1):
        pen.add(k.sweep([(x, peak(x) * d - .046 * d, z(x) + .020) for x in [w * (i / 6 - .5) * .82 for i in range(7)]], (0, 1, 0), k.chamfered(.026, .014, .003)), "team", m, flat=True)
    if grip:
        for y in (-h * .16, h * .16):
            pen.add(vm.tube([(-.060, y, -.014), (-.050, y, -.050), (.050, y, -.050), (.060, y, -.014)], .012, 5), "4A2C18", m)


def arms(s):
    shield(s.on("_shield"), .330, .480, rot(y=90) @ tr(0, 0, .030), .055)
    for name, d in (("arm_l", 1), ("arm_r", -1)):
        a = s.on(name)
        # A shoulder plate with a bronze edge above the team light.
        for j, (y, rad) in enumerate(((.026, .140), (-.030, .144))):
            g = [[(d * (math.cos(q) * rad * math.cos(math.radians(e)) - .008), y + rad * .84 * math.sin(math.radians(e)), math.sin(q) * rad * 1.04 * math.cos(math.radians(e))) for e in ((80, 52, 24, 2) if j == 0 else (18, 2, -14))]
                 for q in [math.radians(lerp(-100, 100, i / 10)) for i in range(11)]]
            out, back = k.shell(g, .016)
            a.add(vm.merge(out, back), r.mottled("4C525B", "737B85", 12))
            if j == 0:
                a.add(vm.tube([c[-1] for c in g], .010, 6), BRONZE + "m")
        for q in (-50, 0, 50):
            e = math.radians(q)
            a.add(vm.ellipsoid(.012, .012, .012, 6, 4), BRONZE + "m", tr(d * (math.cos(e) * .132 - .008), .070, math.sin(e) * .136))


# ------------------------------------------------------------------ the ram

def ram(s):
    pen = s.on("_hammer")
    pen.add(vm.cylinder(.024, .022, .900, 10), p.grain("4A2E1A", "8A5E36"), tr(0, -.790, 0))
    for y in (.080, -.250, -.300, -.350):
        pen.add(vm.band(y - .012, y + .012, .030, .030, 2, .008, 12), BRONZE + "m" if y > 0 else "3E2616")
    pen.add(vm.lathe([(.0, .108), (.034, .114), (.040, .134), (.030, .156), (.0, .164)], 12), BRONZE + "m")
    at = tr(0, -.860, 0)
    # The trunk: short, bound in iron.
    pen.add(vm.moved(vm.lathe([(.074, -.120), (.082, -.110), (.084, .110), (.074, .120)], 14), rot(x=90)), p.grain("5A3A20", "9A6A3A", axis=2, size=50), at)
    for z in (-.088, 0, .088):
        pen.add(vm.moved(vm.band(-.014, .014, .094, .094, 2, .014, 16), rot(x=90)), IRON + "m", at @ tr(0, 0, z))
    for z in (-1, 1):
        face(pen, at @ (rot() if z > 0 else rot(y=180)))


def face(pen, m):
    """A bronze ram's head looking along +Z from the end of the trunk."""
    m = m @ tr(0, 0, .100) @ rot(z=180)  # the haft points up while he carries it head down
    rows = [((0, .020, -.010), .082, .150), ((0, .024, .036), .080, .140), ((0, .006, .080), .058, .108), ((0, -.022, .112), .046, .082), ((0, -.034, .128), .036, .060)]
    sec = lambda w, h: [(w * .55, -h * .5), (w, -h * .10), (w * .80, h * .34), (w * .34, h * .5), (-w * .34, h * .5), (-w * .80, h * .34), (-w, -h * .10), (-w * .55, -h * .5)]
    pen.add(k.bevel(k.sweep([q[0] for q in rows], (1, 0, 0), [sec(q[1], q[2]) for q in rows]), .005), lambda co: r.blend(r.rgb("8A5A22"), r.rgb("E8B45E"), smoothstep(-.02, .11, co.z)), m, flat=True)
    for d in (-1, 1):
        pts = []
        for i in range(10):
            t = i / 9
            a = math.radians(lerp(70, 400, t))
            q = lerp(.052, .022, t)
            pts.append((d * lerp(.052, .108, smoothstep(0, .9, t)), .026 + math.sin(a) * q, .006 + math.cos(a) * q))
        pen.add(r.horn(pts, .025, .005, 6, 8, .16, 2), lambda co: r.blend(r.rgb("6E4518"), r.rgb("D9A24C"), .5 + .5 * math.sin((co.x + co.y + co.z) * 170)), m)
        pen.add(vm.ellipsoid(.013, .009, .008, 8, 5), FACE, m @ k.place((.050 * d, .030, .070), (.75 * d, .25, .8)))
        pen.add(vm.ellipsoid(.008, .006, .005, 6, 4), "2A1808n", m @ k.place((.022 * d, -.030, .130), (.4 * d, 0, 1)))


def carried(s):
    # A small round keg to toss, with a lit fuse.
    pen = s.on("_toss")
    p.keg(pen, rot(z=90), .042, .110, WOOD, segs=10)
    pen.add(vm.tube([(0, .038, 0), (.010, .062, .004), (.026, .072, 0)], .006, 5), "D8C89A")
    pen.add(vm.ellipsoid(.013, .013, .013, 7, 5), BLINK, tr(.028, .074, 0))
    # Blast Mat: the shield, grown to a wall.
    pen = s.on("_mat")
    shield(pen, .600, .690, tr(0, 0, .392), .085)
    pen.add(k.block(.420, .024, .030, .005), SLIT, tr(0, .225, .404), flat=True)
    # Controlled Demolition: one big keg with a rope of fuse round it.
    pen = s.on("_big")
    m = tr(0, .600, 0)
    p.keg(pen, m, .135, .290, WOOD, segs=14)
    for y in (-.022, .0, .022):
        pen.add(vm.torus(.141, .010, 16, 4), "D8C89A", m @ tr(0, y, 0))
    pen.add(vm.cylinder(.024, .020, .040, 9), IRON + "m", m @ tr(0, .140, 0))
    pen.add(vm.tube([(0, .175, 0), (.020, .200, .01), (.055, .205, 0)], .009, 5), "D8C89A", m)
    pen.add(vm.ellipsoid(.030, .030, .030, 10, 7), BLINK, m @ tr(.060, .206, 0))
    pen.add(vm.moved(vm.lathe([(.050, 0), (.046, .012), (.0, .016)], 14), rot(x=90)), BRONZE + "m", m @ tr(0, -.082, .122))
