"""Ghost Fleet (Flagship): Keel.

1, Deckhand: a boy on his first ship. The coat is gone for a striped jersey and
wide trousers, a white cap and a neckerchief (_hat, _scarf), a coil of rope over
one shoulder, and an old iron anchor with a wooden stock.
2, Admiral: the greatcoat in navy and gold, a bicorne (_hat), and a torn sail on
its yard for a cape (_sail, _sail_low).
3, Figurehead: the coat is a ship's side with lit gunports, a gilded crown of
carved waves (_hat), and three thin masts with ghostly sails behind him
(_masts, _canvas, _flag). The joints are in entities/models/skins/.
"""

import math

import vm
from skinkit import Skin
from skins import _harbor as hb
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import keel, o6kit as k

CREAM, NAVY, DENIM = "F3EEDD", "223A5E", "33507A"
MUSTARD, ROPE, WOOD = "F2B632", "C9A46A", "7A4E2C"
IRON, RUST = "4C5359", "A2582E"
GOLD, DARK = "E2B24A", "141C2A"
SEA, PALE, BONE = "6FF2CC", "C9FFEC", "D8E8DC"


def ring_on_body(y, lift, n=28):
    out = []
    for i in range(n + 1):
        a = 2 * math.pi * i / n
        rx, rz = keel.section(y)
        q = 2 / 2.5
        out.append(Vector((math.copysign(abs(math.sin(a)) ** q, math.sin(a)) * (rx + lift), y, math.copysign(abs(math.cos(a)) ** q, math.cos(a)) * (rz + lift))))
    return out


# ------------------------------------------------------------------ 1, the deckhand

def deckhand(s):
    jersey = hb.stripes(CREAM, NAVY, .046)

    def change(p):
        if p["i"] in (0, 95, 102):
            hb.repaint(jersey)(p)
        elif p["i"] in (69, 82):
            hb.repaint(DENIM)(p)
    s.body(drop=list(range(1, 51)) + list(range(53, 67)) + [73, 74, 75, 76, 77, 78, 79, 80, 81, 86, 87, 88, 89, 90, 91, 92, 93, 94, 96, 97, 98, 99, 103, 104, 105, 106]
           + list(range(109, 129)) + ["cap"] + [131, 135, 142, 145, 147] + list(range(172, 237)), change=change)
    t = s.on("torso")
    # The wide square collar: a flap at the back, two ends to the knot.
    g = []
    for i in range(15):
        u = i / 14 * 2 - 1
        a = u * 150
        d = Vector((math.sin(math.radians(a)), 0, -math.cos(math.radians(a))))
        back = smoothstep(.1, 1.0, -d.z)
        g.append([Vector((d.x * .118, .715, d.z * .108)), Vector((d.x * .196, .672, d.z * .152)), Vector((lerp(d.x * .238, u * .52, back * .5), lerp(.622, .520, back), d.z * .176 - .010 * back))])
    out, lining = k.shell(g, .012)
    t.add(vm.merge(out, lining), NAVY)
    for lift in (.0,):
        t.add(vm.tube([c[2] + Vector((0, .018, -.004 * (1 if c[2].z < 0 else -1))) for c in g], .006, 4), CREAM + "n")
    t.add(vm.loft([(.66, .100, .092, 2), (.72, .088, .084, 2), (.765, .082, .080, 2)], 14, cap0=None, cap1=None), CREAM)
    # Team light on the hem of the jersey (his belt's own) and round both sleeves.
    for arm in ("arm_l", "arm_r"):
        p = s.on(arm)
        p.add(vm.torus(.090, .013, 16, 5), "team", tr(0, -.115, 0))
        p.add(vm.loft([(-.500, .074, .074, 2.1), (-.495, .084, .084, 2.1), (-.420, .087, .087, 2.1), (-.413, .078, .078, 2.1)], 14, cap0=0, cap1=0), CREAM)
    s.light("torso", (0, .445, -.200), .20, (0, 0, 0), .040)
    # A clasp knife's lanyard and a wide belt buckle.
    t.add(k.plate([(-.045, -.034), (.045, -.034), (.045, .034), (-.045, .034)], .020, .005), GOLD + "m", tr(0, .248, .172), flat=True)
    # A coil of rope, over the left shoulder and across.
    for i, (r, lift) in enumerate(((.262, 0), (.272, .030), (.258, .058))):
        pts = []
        for j in range(21):
            a = 2 * math.pi * j / 20
            x, y = math.cos(a) * (r + .010) * .78, math.sin(a) * (r + .020)
            z = .172 * math.copysign(abs(math.sin(a)) ** .5, math.sin(a))
            v = rot(z=-38) @ Vector((x, 0, 0))
            pts.append(Vector((v.x + .015 + lift * .7, v.y + .470 + lift * .55, z * (1 + .1 * i))))
        t.add(hb.rope(pts, .0185, 1, 5), ROPE if i != 1 else "AE8850")
    trousers(s)
    cap(s)
    scarf(s)
    old_anchor(s)


def trousers(s):
    for leg in ("leg_l", "leg_r"):
        p = s.on(leg)
        p.add(vm.loft([(-.300, .086, .092, 2.2), (-.44, .088, .094, 2.2), (-.58, .102, .108, 2.2, 0, .004), (-.690, .122, .130, 2.2, 0, .008)], 16, cap0=None, cap1=None), DENIM)
        # Rolled up at the bottom.
        p.add(vm.loft([(-.655, .121, .129, 2.2, 0, .008), (-.650, .131, .139, 2.2, 0, .008), (-.712, .136, .144, 2.2, 0, .008), (-.722, .124, .132, 2.2, 0, .008)], 16, cap0=0, cap1=0), "6F93BE")
        q = 1 if leg == "leg_l" else -1
        p.add(k.block(.060, .070, .014, .004), "4C6FA0", tr(.030 * q, -.42, .098), flat=True)


def cap(s):
    h = s.on("_hat")
    # A sailor's round cap: a soft crown and a tall brim turned straight up.
    h.add(vm.lathe([(.120, -.030), (.142, .0), (.150, .040), (.135, .088), (.080, .112), (.0, .118)], 20), "FFFFFF")
    n = 22
    g = []
    for i in range(n + 1):
        a = 2 * math.pi * i / n
        w = .006 * math.sin(a * 3)
        g.append([Vector((math.sin(a) * r, y + w, math.cos(a) * r * 1.06)) for r, y in ((.146, -.036), (.166, .014), (.178, .070))])
    out, lining = k.shell(g, .010)
    h.add(out, "FFFFFF")
    h.add(lining, "D6DCE4n")
    h.add(vm.tube([c[2] for c in g], .007, 4), NAVY + "n")
    h.add(vm.tube([c[1] * 1.03 + Vector((0, .006, 0)) for c in g], .0085, 4), "team")


def scarf(s):
    p = s.on("_scarf")
    p.add(vm.ellipsoid(.036, .030, .028, 10, 6), MUSTARD, tr(0, .008, .012))
    for q, ln, turn in ((-1, .165, -14), (1, .190, 12)):
        o = [(-.020, 0), (.020, 0), (.044, -ln * .72), (.0, -ln), (-.044, -ln * .72)]
        p.add(k.plate(o[::-1], .014, .004), hb.fade("C98A16", MUSTARD, -ln, -.02), tr(.010 * q, .0, .016) @ rot(z=turn, x=-8), flat=True)


def old_anchor(s):
    a = s.on("_anchor")
    iron = hb.rust(IRON, "6B5A4C", RUST, 1.6, .45)
    a.add(k.sweep([(0, y, 0) for y in (.64, .40, .0, -.45, -.86)], (1, 0, 0), [k.chamfered(w, w * .85, w * .24) for w in (.050, .056, .064, .074, .100)]), iron, flat=True)
    # A wooden stock, bound with rope.
    a.add(k.sweep([(x, .46, 0) for x in (-.29, -.10, 0, .10, .29)], (0, 1, 0), [k.chamfered(w, w, w * .22) for w in (.044, .066, .074, .066, .044)]), hb.planks(WOOD, "4A2E1A", 0, .13), flat=True)
    for x in (-.19, .19):
        a.add(vm.torus(.036, .008, 10, 4), IRON + "m", tr(x, .46, 0) @ rot(z=90))
    for y in (.32, .29, .26, .23, .20, .17):
        a.add(vm.torus(.036, .0155, 10, 4), ROPE if round(y * 100) % 2 else "B08A50", tr(0, y, 0))
    # The grip his hand holds at the back.
    a.add(vm.tube([(-.03, -.60, -.035), (-.100, -.606, -.048), (-.121, -.609, -.075), (-.123, -.611, -.185)], .019, 7), ROPE)
    for q in (-1, 1):
        pts = [Vector((q * .40 * math.sin(math.radians(d)), -.47 - .40 * math.cos(math.radians(d)), 0)) for d in (0, 18, 36, 54, 72, 88)]
        a.add(k.sweep(pts, (0, 0, 1), [k.chamfered(w * .9, w, w * .24) for w in (.110, .100, .090, .078, .066, .044)]), iron, flat=True)
        tip = pts[4]
        o = [(0, .150), (-.080, .010), (-.052, -.040), (.052, -.040), (.080, .010)]
        a.add(k.plate(o, .036, .008), iron, tr(tip.x - .010 * q, tip.y + .020, 0) @ rot(z=8 * q), flat=True)
    a.add(hb.rope([(.03, .40, .05), (.10, .20, .06), (.06, -.05, .055), (-.05, -.18, .05), (.045, -.32, .055), (.02, -.46, .055)], .012, 3), ROPE)
    a.add(vm.torus(.052, .009, 12, 4), "team", tr(0, -.02, 0))


# ------------------------------------------------------------------ 2, the admiral

def brim(u, v, side):
    """The bicorne's turned-up brim: u from his right tip to his left, v from the
    head to the edge, side 1 in front and -1 behind."""
    a = abs(u)
    x = .375 * math.sin(u * math.pi / 2)
    low = -.080 + .030 * a ** 2
    high = lerp(.200 if side > 0 else .235, -.035, smoothstep(.05, 1.0, a) ** .9)
    z = side * math.cos(u * math.pi / 2) ** .62 * (.160 + .026 * v)
    return Vector((x, lerp(low, high, v) - .045 * a ** 3, z + side * .006))


def bicorne(s, cloth, edge, cockade, shine="m"):
    n = 16
    h = s.on("_hat")
    for side in (1, -1):
        cols = [[brim(lerp(-1, 1, i / n) * side, j / 3, side) for j in range(4)] for i in range(n + 1)]
        out, lining = k.shell(cols, .014)
        h.add(out, cloth)
        h.add(lining, DARK + "n")
        h.add(vm.tube([c[-1] for c in cols], .014, 5), edge + shine)
        h.add(vm.tube([c[2] + Vector((0, 0, .009 * side)) for c in cols[2:-2]], .0075, 4), "team")
    h.add(vm.ellipsoid(.138, .165, .148, 14, 7), DARK, tr(0, -.055, 0))
    p = brim(.0, .52, 1)
    m = tr(p.x, p.y, p.z + .014) @ rot(x=-4)
    for r, z, c in ((.058, .004, cockade[0]), (.042, .010, cockade[1]), (.022, .016, cockade[2])):
        h.add(vm.moved(vm.lathe([(r, 0), (r, .008), (r * .8, .012)], 12), rot(x=90)), c, m @ tr(0, 0, z - .004))
    return m


def admiral(s):
    s.body(drop=["cap", 59, 60, 61, 62, 63] + list(range(33, 51)))
    m = bicorne(s, hb.fade("16294A", "2B4C80", -.05, .22), GOLD, (CREAM, NAVY, GOLD + "m"))
    h = s.on("_hat")
    # A white plume laid along the hat.
    for i in range(7):
        t = i / 6
        pts = [Vector((.02, .16, .0)), Vector((lerp(.03, .16, t), .235 - .02 * t, lerp(-.05, .03, t))), Vector((lerp(.05, .30, t), lerp(.300, .170, t), lerp(-.10, .02, t)))]
        h.add(vm.tube(sea.smooth(pts, 3), .020, 5, [.012, .020, .024, .024, .020, .014, .004]), hb.fade("BFD3E0", "FFFFFF", .15, .28))
    # Two lit eyes behind the visor.
    eyes(s, "9FF5E0")
    # Heavy gold epaulettes on both shoulders, over his own.
    for arm, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(arm)
        base = tr(.020 * q, .108, 0) @ rot(z=-14 * q)
        p.add(vm.moved(vm.lathe([(.108, 0), (.112, .012), (.092, .026), (.0, .032)], 16), vm.scl(1, 1, .86)), GOLD + "m", base)
        for i in range(13):
            a = math.radians(lerp(-112, 112, i / 12))
            d = Vector((math.cos(a) * q, 0, math.sin(a) * .86))
            c = base @ (d * .104)
            p.add(vm.tube([c, c + Vector((d.x * .016, -.045, d.z * .016)), c + Vector((d.x * .010, -.098, d.z * .010))], .012, 4, [.011, .013, .009]), "F0CC74m")
    # A sash with an order on it.
    t = s.on("torso")
    pts, nrm = [], []
    for i in range(9):
        u = i / 8
        x, y = lerp(.150, -.170, u), lerp(.640, .285, u)
        p, n = keel.on_body(x, y, .022)
        pts.append(p)
        nrm.append(n)
    t.add(vm.ribbon(pts, nrm, .062, .012), "5E8FC4")
    t.add(hb.star(.050, .024, .016, 8), GOLD + "m", k.place(*keel.on_body(-.105, .50, .036)))
    cape(s)


def eyes(s, color):
    for q in (-1, 1):
        p, n = keel.HELM.around(23 * q, -.014, .0145)
        s.on("head").add(vm.ellipsoid(.027, .0125, .005, 10, 4), color + "g", k.place(p, n) @ rot(z=16 * q))


def cape(s):
    """A torn sail on its yard, one skin over two joints."""
    b = s.b
    fold = -.52
    w = vm.blend((vm.rigid(b.bone("_sail")), lambda co: 1 - smoothstep(fold + .08, fold - .08, co.y)), (vm.rigid(b.bone("_sail_low")), lambda co: smoothstep(fold + .08, fold - .08, co.y)))
    p = s.on("_sail", w)

    def lift(q, u, t):
        # It wraps round his shoulders at the top and falls out behind.
        return Vector((q.x, q.y, q.z - .055 * t - .04 + .075 * abs(u) ** 2 * (1 - t)))
    out, lining, foot = hb.sail(.56, .92, 1.12, .10, .26, 16, 9, 0, .010, 4, lift)
    p.add(out, hb.canvas("F4EEDC", "7F97A0", .80, 1.12, 5))
    p.add(lining, "B9C3BE")
    # Team light: a band of reef tape across it, seen from behind.
    for t, half in ((.60, .84),):
        row = []
        for i in range(17):
            u = (i / 16 * 2 - 1) * half
            ww = lerp(.56, .92, t ** .8) / 2
            fill = math.sin(math.pi * min(t * .82 + .06, 1)) * (1 - .55 * u * u)
            row.append(lift(Vector((u * ww, -t * 1.12, -.10 * fill + .012 * math.sin(u * 11) * t)), u, t) + Vector((0, 0, -.018)))
        p.add(vm.ribbon(row, [Vector((0, 0, -1))] * 17, .040, .008), "team")
        p.add(vm.ribbon([q + Vector((0, 0, .008)) for q in row], [Vector((0, 0, -1))] * 17, .078, .006), "D8CFAEn")
    # A patch, a row of reef points, and the yard with its lashings.
    p.add(k.plate([(-.055, -.05), (.05, -.06), (.06, .05), (-.05, .055)], .010, .003), "5E8FC4", tr(-.17, -.40, -.170) @ rot(z=9), flat=True)
    for i in range(7):
        x = lerp(-.30, .30, i / 6)
        p.add(vm.tube([(x, -.30, -.150), (x + .008, -.35, -.168), (x, -.40, -.166)], .006, 4), ROPE + "n")
    s.on("_sail").add(hb.spar((-.335, .020, -.045), (.335, .020, -.045), .024), WOOD)
    s.on("_sail").add(vm.merge(*[vm.moved(vm.torus(.028, .0085, 9, 4), tr(lerp(-.26, .26, i / 6), .018, -.045) @ rot(z=90)) for i in range(7)]), ROPE)
    for q in (-1, 1):
        s.on("_sail").add(vm.ellipsoid(.030, .030, .030, 8, 5), GOLD + "m", tr(.345 * q, .020, -.045))
        s.on("_sail").add(hb.rope([(.24 * q, .02, -.02), (.20 * q, .075, .08), (.12 * q, .06, .20), (.05 * q, -.02, .335)], .010, 3), ROPE)


# ------------------------------------------------------------------ 3, the figurehead

def figurehead(s):
    skirt_w = {}
    hull = hb.planks("2C6A66", "0E2A2C", 1, .072, .16)

    def side(co):
        c = hull(co)
        pale = smoothstep(.05, -.50, co[1])
        return sea.blend(c, sea.rgb("8FE6CC"), pale * .45)

    def change(p):
        if p["i"] in (0, 1, 8, 64):
            skirt_w[p["i"]] = p["weights"]
            hb.repaint(side)(p)
        elif p["i"] in (95, 102):
            hb.repaint(hb.planks("2C6A66", "0E2A2C", 1, .072, .16))(p)
    s.body(drop=["cap", 59, 60, 61, 62, 63] + list(range(27, 51)) + list(range(115, 129)) + [109, 110, 111, 113, 114], change=change)
    # Lit gunports down both sides, their lids propped open.
    for i, q in ((1, -1), (8, 1)):
        pen = s.on("torso", skirt_w[i])
        for t in (.40, .68):
            for phi in ((.80, 1.50, 2.25) if t > .5 else (1.05, 2.0)):
                p = Vector(keel.skirt(q * phi, t, .010))
                n = Vector((p.x, .05, p.z))
                m = k.place(p, n)
                pen.add(k.bar(.074, .066, .014), "0A1A1C", m, flat=True)
                pen.add(k.bar(.048, .042, .020), "9CFFE0g", m)
                pen.add(k.block(.080, .012, .052, .003), GOLD + "m", m @ tr(0, .044, .022) @ rot(x=24), flat=True)
        # A gilded rail over them.
        pen.add(vm.tube([keel.skirt(q * lerp(.42, 3.10, j / 11), .54, .010) for j in range(12)], .011, 4), GOLD + "m")
        pen.add(vm.tube([keel.skirt(q * lerp(.46, 3.10, j / 11), .845, .012) for j in range(12)], .011, 4), "team")
    crown(s)
    eyes(s, "B8FFE8")
    carving(s)
    masts(s)
    glowing_anchor(s)


def crown(s):
    """Carved waves standing up round the head, gilded, higher at the front."""
    h = s.on("_hat")
    h.add(vm.moved(vm.lathe([(.128, -.050), (.146, -.040), (.150, -.012), (.138, .010), (.110, .050), (.0, .085)], 14), vm.scl(1, 1, 1.12)), "1E4C4C")
    h.add(vm.moved(vm.torus(.150, .014, 18, 5), vm.scl(1, 1, 1.12)), GOLD + "m", tr(0, -.030, 0))
    h.add(vm.moved(vm.torus(.153, .009, 18, 4), vm.scl(1, 1, 1.12)), "team", tr(0, .002, 0))
    n = 8
    for i in range(n):
        a = 360 * i / n
        front = .5 + .5 * math.cos(math.radians(a))
        z = lerp(.155, .265, front ** 1.5)
        # A curling wave: broad at the foot, its top rolled over.
        o = [(-.050, 0), (.050, 0), (.052, z * .42), (.030, z * .74), (.040, z * .92), (.012, z), (-.022, z * .90), (-.030, z * .62)]
        m = rot(y=a) @ tr(0, -.010, .150 * (1.12 if abs(math.cos(math.radians(a))) > .7 else 1.04)) @ rot(x=14)
        h.add(k.plate(o, .022, .006), hb.fade("B07A1E", "FFE08A", 0, z), m, flat=True)
        if i % 2 == 0:
            h.add(vm.ellipsoid(.015, .021, .010, 7, 4), "9CFFE0g", m @ tr(0, z * .34, .014))
    # Long carved hair streaming back, like the paint on an old figurehead.
    for q in (-1, 1):
        for j, (y, ln) in enumerate(((-.02, .36), (-.09, .40))):
            pts = [(.115 * q, y, -.05), (.150 * q, y - .02, -.14), (.125 * q, y - .10, -.215), (.150 * q, y - .20, -.225), (.120 * q, y - ln + .05, -.265), (.150 * q, y - ln, -.300)]
            s.on("head").add(vm.tube(sea.smooth([Vector(p) for p in pts], 2), .034, 5, [lerp(.036, .008, (e / 10) ** 1.4) for e in range(11)]), hb.fade("2B8478", "C9FFEC", -.40, .02), tr(0, .06, 0))


def carving(s):
    """Gilded scrolls over the shoulders and chest, and a stern lantern on each side."""
    for arm, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(arm)
        pts = []
        for i in range(12):
            t = i / 11
            a = math.radians(lerp(-60, 470, t))
            r = lerp(.140, .022, t)
            pts.append(Vector((.050 * q + math.cos(a) * r * .72 * q, .045 + math.sin(a) * r, .080 - .030 * t)))
        for z in (0, -.130):
            p.add(vm.tube([v + Vector((0, 0, z)) for v in pts], .022, 5, [lerp(.024, .014, i / 11) for i in range(12)]), GOLD + "m")
        p.add(vm.ellipsoid(.118, .095, .100, 14, 8), "24595A", tr(.012 * q, .035, 0))
        p.add(vm.torus(.112, .011, 18, 4), "team", tr(.010 * q, -.030, 0))
        hb.lantern(p, tr(.055 * q, .128, 0), .150, "9CFFE0", GOLD, sides=5)
    t = s.on("torso")
    for q in (-1, 1):
        pts = []
        for i in range(10):
            u = i / 9
            a = math.radians(lerp(-90, 330, u))
            r = lerp(.086, .018, u)
            v, n = keel.on_body(q * (.128 + math.cos(a) * r * .62), .520 + math.sin(a) * r, .020)
            pts.append(v)
        t.add(vm.tube(pts, .012, 5), GOLD + "m")


def masts(s):
    heights = (1.24, 1.06, 1.06)
    for i, high in enumerate(heights):
        node = "_masts[%d]" % i
        p = s.on(node)
        mid = i == 0
        p.add(hb.pole((0, -.10, 0), (0, high, 0), .021 if mid else .018, .008, 5), hb.fade("3E8078", PALE, -.1, high))
        top = 1.0 if mid else .78
        yards = ((top, .58 if mid else .34), (top - .40, .70 if mid else .42)) if mid else ((top, .34), (top - .34, .40))
        c = s.on("_canvas[%d]" % i)
        for j, (y, w) in enumerate(yards):
            c.add(hb.spar((-w / 2, y - top, -.022), (w / 2, y - top, -.022), .012, .5, 5), "BFEFDD")
            high_s = .345 if mid else .285
            out, lining, foot = hb.sail(w * .92, (w + (.12 if mid else .07)) * .94, high_s, .085, .16 if j else .06, 6, 4, .05, .004, 3 + i * 2 + j)
            bm = vm.merge(out)
            c.add(bm, "7FEFCCa", tr(0, y - top - .008, -.026))
            # The edge of the sail, drawn thin so it reads at a distance.
            c.add(vm.tube([q + Vector((0, y - top - .008, -.026)) for q in foot], .0065, 3), "D9FFF0n")
        # Rigging down to the rail.
        for q in (-1, 1):
            p.add(vm.tube([(0, high * .96, 0), (.135 * q * (1.25 if mid else .8), .02, .03)], .0045, 3), "8FD8C4n")
    p = s.on("_masts[0]")
    p.add(vm.lathe([(.034, .0), (.050, .030), (.050, .070), (.040, .070), (.036, .040)], 9), GOLD + "m", tr(0, 1.04, 0))
    f = s.on("_flag")
    o = [(0, .0), (.0, .075), (-.13, .062), (-.25, .040), (-.20, .030), (-.25, .012)]
    f.add(k.plate(o[::-1], .010, .002), "team", rot(y=90) @ tr(-.012, .0, 0), flat=True)


def glowing_anchor(s):
    """His own anchor, gone pale, with weed and a ghostly chain on it."""
    a = s.on("_anchor")
    pts = [(.055, .44, .05)]
    for i in range(11):
        t = i / 10
        g = 2 * math.pi * 2.2 * t
        pts.append((math.sin(g) * lerp(.066, .092, t), lerp(.38, -.50, t), math.cos(g) * lerp(.062, .080, t)))
    a.add(hb.chain(pts, .084, .050, .0095, 6, 3, 2), "8FF2D2")


def build(b, form=1):
    s = Skin(b, __file__, form)
    (deckhand, admiral, figurehead)[form - 1](s)
