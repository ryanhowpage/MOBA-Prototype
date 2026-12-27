"""Captain's Table (Deep Space): Capcom.

The mission desk went to sea. A double-breasted white greatcoat with a skirt in
three panels (_coat_l, _coat_r, _coat_b), a peaked cap (_hat) over the sealed
helmet, a mahogany ship's wheel on the back (_wheel) and, where the supply drone
was, a macaw (_parrot) that carries the supplies in a sea chest (_chest).
"""

import math

import vm
from skinkit import Skin
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

WHITE, FOLD, NAVY, INK = "FBF8F0", "C9CEDA", "1C2A58", "121A36"
GOLD, WOOD, WOOD_DARK = "F2B63C", "8A4524", "54260F"
RED, YELLOW, BLUE = ["8E1420", "E0282E", "FF5A44"], ["D88A1C", "FFC83A", "FFE88A"], ["16307E", "2C66D8", "58B4F2"]

# (height, half width, half depth) of the coat round the body, then the skirt.
BODY = k.Skin([(.700, .150, .140), (.665, .200, .160), (.60, .230, .186), (.52, .236, .194), (.42, .226, .188), (.32, .214, .178), (.22, .213, .174), (.13, .212, .170)], 2.3)
SKIRT = k.Skin([(.165, .207, .166), (.05, .232, .190), (-.10, .262, .218), (-.25, .290, .246), (-.42, .318, .276)], 2.15)


def grid(body, yaws, rows, lift=0.0):
    """Points on a coat: rows(yaw) gives the heights of that column."""
    return [[body.around(a, y, lift)[0] for y in rows(a)] for a in yaws]


def cloth(s, node, g, thick, paint=None, lining=None, weights=None, like=None):
    out, inside = k.shell(g, thick)
    pen = s.on(node, weights, like)
    pen.add(out, paint or folds)
    pen.add(inside, (lining or NAVY) + "n")


def folds(co):
    """White wool, a little blue where it folds and toward the hem."""
    a = math.atan2(co[0], co[2])
    f = .5 + .5 * math.sin(a * 9 + 1.2)
    low = smoothstep(.10, -.42, co[1])
    return sea.blend(sea.rgb(WHITE), sea.rgb(FOLD), low * (.15 + .55 * f))


def button(s, pen, p, n, r=.017):
    pen.add(vm.lathe([(r, -.004), (r, .006), (r * .82, .011), (r * .55, .007)], 8), GOLD + "m", local=k.place(p, n) @ rot(x=90))


def coat(s):
    t = s.on("torso")

    def rows(a):
        a = (a + 180) % 360 - 180
        top = lerp(.455, .700, smoothstep(2, 27, abs(a)))
        return [lerp(.13, top, j / 7) for j in range(8)]
    cloth(s, "torso", grid(BODY, [18 * i for i in range(21)], rows), .012, lining="D8DCE6")
    # The front closes left over right.
    seam = [BODY.around(17, y, .004) for y in (.13, .22, .31, .40, .47, .53)]
    t.add(vm.ribbon([p for p, _ in seam], [n for _, n in seam], .010, .006), "AEB6C8n")
    for q in (-1, 1):
        # Lapels fold back from the V, navy silk with a gold edge.
        ys = (.440, .495, .545, .590, .635, .685)
        inner = [q * a for a in (2, 9, 14, 18, 22, 30)]
        outer = [q * a for a in (8, 24, 33, 36, 36, 40)]
        out, inside = BODY.sheet(inner, outer, ys, .018, .012, 4)
        t.add(vm.merge(out, inside), NAVY)
        edge = [BODY.around(a, y, .020) for a, y in zip(outer, ys)]
        t.add(vm.tube([p for p, _ in edge], .0055, 5), GOLD + "mn")
        for y in (.215, .375, .425 if q < 0 else .425):
            button(s, t, *BODY.around(q * 21, y, .002))
        # Shoulder boards: gold, a lit team bar on top and bullion hanging round the edge.
        c = Vector((q * .232, .728, 0))
        board = vm.lathe([(.078, -.012), (.086, -.004), (.086, .006), (.074, .012)], 18)
        t.add(board, GOLD + "m", local=tr(*c) @ rot(z=-9 * q) @ vm.scl(.98, 1, 1.12))
        t.add(k.block(.105, .010, .052, .003), "team", local=tr(*c) @ rot(z=-9 * q) @ tr(-.012 * q, .014, 0), flat=True)
        for i in range(10):
            a = math.radians(-96 + 21.3 * i)
            p = c + Vector((q * math.cos(a) * .080, -.010 - .012 * math.cos(a), math.sin(a) * .090))
            t.add(vm.tube([p, p + Vector((q * .006 * math.cos(a), -.030, .003 * math.sin(a))), p + Vector((q * .004 * math.cos(a), -.060, 0))], .0095, 4, [.008, .013, .011]), "FFCF5E" + "m")
    # High collar, shut behind and open in front.
    col = []
    for i in range(15):
        a = lerp(34, 326, i / 14)
        p = [BODY.around(a, .680, -.004)[0]]
        d = Vector((math.sin(math.radians(a)), 0, math.cos(math.radians(a))))
        p += [Vector((d.x * .148, .715, d.z * .140)), Vector((d.x * .158, .752, d.z * .150))]
        col.append(p)
    cloth(s, "torso", col, .012, lambda co: sea.rgb(WHITE))
    t.add(vm.tube([c[-1] for c in col], .006, 5), GOLD + "mn")
    # Belt: navy, with a lit team line all the way round and a gold buckle.
    t.add(vm.band(.268, .322, .221, .182, 2.3, .012, 28), NAVY)
    t.add(vm.band(.287, .303, .2235, .1845, 2.3, .010, 28), "team")
    p, n = BODY.around(0, .295, .012)
    t.add(vm.torus(.030, .0065, 16, 5), GOLD + "m", local=k.place(p, n) @ rot(x=90) @ vm.scl(1.15, 1, 1))
    t.add(vm.cylinder(.020, .020, .012, 12), NAVY, local=k.place(p, n) @ rot(x=90))
    star(t, k.place(p, n) @ tr(0, 0, .008), .016)
    # Two rows of ribbons and a cord from his right shoulder.
    for i, c in enumerate(("2C66D8", "E0282E", "F2B63C", "3FA86A", "FBF8F0", "2C66D8")):
        p, n = BODY.around(42 + 6.5 * (i % 3), .520 - .024 * (i // 3), .010)
        t.add(k.bar(.026, .017, .006), c + "n", local=k.place(p, n), flat=True)
    for dy in (0, .035):
        pts = [Vector((-.170, .722, .085)), Vector((-.190, .640 - dy, .150)), Vector((-.150, .545 - dy, .188)), Vector((-.085, .530 - dy * .6, .200)), Vector((-.060, .560, .192))]
        t.add(vm.tube(sea.smooth(pts, 3), .0065, 5), GOLD + "m")
    # The bracket that holds the wheel.
    t.add(k.block(.20, .26, .030, .008), NAVY, local=tr(0, .60, -.190), flat=True)
    t.add(vm.cylinder(.030, .030, .150, 12), "9A7430m", local=tr(0, .74, -.265) @ rot(x=90))
    t.add(vm.tube([Vector((0, .50, -.20)), Vector((0, .56, -.27)), Vector((0, .70, -.29))], .016, 6), "9A7430m")


def star(pen, m, r, color="FFE08A"):
    o = [(math.sin(math.pi * i / 5) * r * (1 if i % 2 == 0 else .42), math.cos(math.pi * i / 5) * r * (1 if i % 2 == 0 else .42)) for i in range(10)]
    pen.add(vm.slab(o[::-1], .006, .001, 1), color + "mn", local=m, flat=True)


def skirt(s):
    b = s.b
    ys = (.165, .04, -.12, -.27, -.42)
    for node, a0, a1, legs in (("_coat_l", 3, 101, ("leg_l",)), ("_coat_r", 357, 259, ("leg_r",)), ("_coat_b", 94, 266, ("leg_l", "leg_r"))):
        shins = [vm.rigid(b.bone(leg, "thigh")) for leg in legs]
        top = b.mat(node).inverted() @ b.mat("hips")
        dy = (top @ Vector((0, 0, 0))).y

        def share(co, dy=dy):
            return .55 * smoothstep(-.02, -.40, co.y - dy)
        rules = [(vm.rigid(b.bone(node)), lambda co, f=share: 1 - f(co))]
        if len(legs) == 1:
            rules.append((shins[0], share))
        else:
            rules.append((shins[0], lambda co, f=share: f(co) * smoothstep(-.10, .10, co.x)))
            rules.append((shins[1], lambda co, f=share: f(co) * (1 - smoothstep(-.10, .10, co.x))))
        w = vm.blend(*rules)
        n = 7 if len(legs) == 1 else 11
        yaws = [lerp(a0, a1, i / (n - 1)) for i in range(n)]
        lift = 0.0 if len(legs) == 1 else -.010
        g = [[SKIRT.around(a, y, lift + .008 * math.sin(math.radians(a) * 9 + 1.2) * smoothstep(0, -.4, y))[0] for y in ys] for a in yaws]
        cloth(s, node, g, .012, weights=w, like="hips")
        pen = s.on(node, w, "hips")
        hem = [SKIRT.around(a, -.385, lift + .010 * (1 if True else 0)) for a in yaws]
        pen.add(vm.ribbon([p for p, _ in hem], [q for _, q in hem], .030, .008), NAVY + "n")
        hem = [SKIRT.around(a, -.358, lift + .010) for a in yaws]
        pen.add(vm.ribbon([p for p, _ in hem], [q for _, q in hem], .008, .008), GOLD + "mn")
        if len(legs) == 1:
            q = 1 if node == "_coat_l" else -1
            button(s, pen, *SKIRT.around(a0 + 21 * q, .105, .004))
            button(s, pen, *SKIRT.around(a0 + 21 * q, -.005, .004))
            out, inside = SKIRT.sheet([(a0 + (40 + 3 * j) * q) for j in range(2)], [(a0 + (74 + 3 * j) * q) for j in range(2)], (.02, -.035), .012, .010, 4)
            pen.add(vm.merge(out, inside), WHITE)
        else:
            for q in (-1, 1):
                button(s, pen, *SKIRT.around(180 + 14 * q, .10, lift + .004))


def sleeves(s):
    for arm in ("arm_l", "arm_r"):
        p = s.on(arm)
        p.add(vm.loft([(-.250, .078, .078, 2), (-.33, .078, .080, 2), (-.42, .083, .086, 2), (-.505, .089, .092, 2)], 16, cap0=0, cap1=0), WHITE)
        p.add(vm.loft([(-.405, .090, .093, 2), (-.50, .096, .099, 2), (-.512, .094, .097, 2)], 16, cap0=0, cap1=0), NAVY)
        for i in range(4):
            y = -.420 - .022 * i
            p.add(vm.torus(.0925 + .0015 * i, .0058, 16, 3), GOLD + "mn", local=tr(0, y, 0) @ vm.scl(1, 1, 1.03))


def anchor_badge(pen, m, r):
    """A little gold anchor in front of a navy shield."""
    pen.add(vm.cylinder(r * 1.05, r * 1.05, .010, 16), NAVY, local=m @ rot(x=90))
    pen.add(vm.torus(r * 1.05, r * .12, 18, 5), GOLD + "mn", local=m @ rot(x=90))
    f = lambda pts, w: pen.add(vm.tube([Vector((x * r, y * r, .010)) for x, y in pts], w * r, 5), "FFD466mn", local=m)
    f([(0, .55), (0, -.62)], .12)
    f([(-.36, .34), (.36, .34)], .09)
    f([(-.58, -.10), (-.44, -.46), (0, -.66), (.44, -.46), (.58, -.10)], .10)
    pen.add(vm.torus(.14 * r, .06 * r, 10, 4), "FFD466mn", local=m @ tr(0, .72 * r, .010) @ rot(x=90))


def cap(s):
    h = s.on("_hat")
    h.place = tr(0, .022, 0) @ rot(x=-5)
    z = -.012

    def tilt(bm):
        return vm.deform(bm, lambda co: Vector((co.x, co.y + smoothstep(.03, .15, co.y) * (co.z * .20 + .010), co.z)))
    h.add(vm.loft([(-.020, .150, .172, 2.2, 0, z), (-.012, .160, .182, 2.2, 0, z), (.045, .160, .182, 2.2, 0, z), (.052, .154, .176, 2.2, 0, z)], 24, cap0=0, cap1=0), NAVY)
    crown = vm.loft([(.044, .158, .180, 2.2, 0, z), (.078, .192, .216, 2.2, 0, z), (.108, .216, .242, 2.2, 0, z), (.126, .220, .246, 2.2, 0, z), (.143, .200, .226, 2.2, 0, z), (.152, .120, .140, 2.2, 0, z)], 28, cap0=0, cap1=.10)
    h.add(tilt(crown) or crown, lambda co: sea.blend(sea.rgb(WHITE), sea.rgb(FOLD), smoothstep(.105, .045, co[1]) * .55))
    ring = vm.tube([Vector((math.sin(a) * .221, .118, z + math.cos(a) * .247)) for a in [2 * math.pi * i / 28 for i in range(29)]], .0055, 5)
    h.add(tilt(ring) or ring, NAVY + "n")
    # Braid across the front of the band, a button at each end.
    for y in (-.002, .010):
        pts = [Vector((math.sin(math.radians(a)) * .163, y, z + math.cos(math.radians(a)) * .186)) for a in range(-80, 81, 16)]
        h.add(vm.tube(pts, .0052, 5), GOLD + "mn")
    for q in (-1, 1):
        h.add(vm.ellipsoid(.010, .012, .012, 8, 5), GOLD + "m", local=tr(.162 * q, .004, .022))
    # The visor: black patent leather with gold leaves.
    g = []
    for i in range(13):
        a = math.radians(lerp(-74, 74, i / 12))
        d, reach = Vector((math.sin(a), 0, math.cos(a))), .078 * math.cos(a * .92) ** .8
        g.append([Vector((d.x * (.158 + reach * v * .75), -.006 - .022 * v ** 1.4, z + d.z * (.180 + reach * v))) for v in (0, .5, 1)])
    out, inside = k.shell(g, .009)
    h.add(vm.merge(out, inside), "10131F")
    h.add(vm.tube([c[-1] for c in g], .0055, 5), GOLD + "mn")
    for q in (-1, 1):
        for i, a in enumerate((14, 27, 40)):
            for up in (0, 1):
                r = math.radians(a * q + (5 if up else -2) * q)
                v = .62 if up else .32
                reach = .078 * math.cos(r * .92) ** .8
                p = Vector((math.sin(r) * (.158 + reach * v * .75), -.006 - .022 * v ** 1.4 + .003, z + math.cos(r) * (.180 + reach * v)))
                h.add(vm.ellipsoid(.015, .003, .007, 6, 4), "FFD466mn", local=tr(*p) @ rot(y=a * q * 1.0 + (35 if up else -25) * q))
    anchor_badge(h, tr(0, .062, z + .208) @ rot(x=-14), .036)


def wheel(s):
    w = s.on("_wheel")
    grain = lambda co: sea.blend(sea.rgb(WOOD), sea.rgb(WOOD_DARK), .45 + .45 * math.sin(co[0] * 60 + co[1] * 47))
    w.add(vm.torus(.295, .030, 32, 7, .85), grain, local=rot(x=90))
    for z in (-.024, .024):
        w.add(vm.torus(.295, .0105, 32, 3), GOLD + "mn", local=tr(0, 0, z) @ rot(x=90))
    spoke = [(.012, .050), (.017, .075), (.012, .110), (.021, .160), (.012, .215), (.017, .250), (.017, .330), (.010, .345), (.022, .390), (.017, .436)]
    for i in range(8):
        w.add(vm.lathe(spoke, 6), grain, local=rot(z=45 * i))
        w.add(k.bar(.034, .070, .056), GOLD + "mn", local=rot(z=45 * i) @ tr(0, .295, 0), flat=True)
    w.add(vm.cylinder(.078, .078, .070, 20, .008), WOOD, local=rot(x=90))
    for z, r in ((-.038, .062), (.038, .062)):
        w.add(vm.cylinder(r, r, .014, 18), GOLD + "m", local=tr(0, 0, z) @ rot(x=90))
        w.add(vm.torus(.074, .0065, 22, 5), "team", local=tr(0, 0, z * .97) @ rot(x=90))
    star(w, tr(0, 0, -.047), .046)


# ------------------------------------------------------------------ the parrot

def feather(pen, at, out, up, length, wide, stops, ink=True):
    """One flat feather from `at` toward `out`."""
    out, up = Vector(out).normalized(), Vector(up)
    at = Vector(at)
    n = 3
    pts = [at + out * length * i / n - up * .035 * length * (i / n) ** 2 * 3 for i in range(n + 1)]
    bm = vm.ribbon(pts, [up] * (n + 1), wide, .006, [wide * w for w in (.55, .95, .95, .34)])
    sea.put(pen.skin, pen.at, bm, lambda co: sea.ramp(stops, (co - at).length / length), ink=ink)


def parrot(s):
    body = s.on("_parrot")
    lean = rot(x=22)
    prof = [(-.135, .020), (-.105, .046), (-.055, .078), (.005, .092), (.065, .086), (.115, .068), (.160, .050)]

    def coat_of(co):
        c = sea.ramp(RED, .45 + .35 * smoothstep(-.09, .09, co[2]) - .25 * smoothstep(-.02, -.13, co[1]))
        return c
    body.add(vm.loft([(y, r, r * 1.02, 2.0) for y, r in prof], 14, cap0=.4, cap1=.3), coat_of, local=lean)
    spots = []
    for j, (y, r) in enumerate(((.085, .079), (.045, .090), (.005, .0935), (-.040, .084))):
        for i in range(8):
            a = 2 * math.pi * (i + .5 * (j % 2)) / 8
            d = Vector((math.sin(a), 0, math.cos(a)))
            if abs(d.x) > .80 and j < 3:
                continue
            spots.append((d * r + Vector((0, y, 0)), d, (0, -1, 0)))
    bm, paint = sea.scales(spots, .062, RED[1], RED[2], .24, 5)
    sea.put(s, "_parrot", bm, paint, local=lean, ink=False)
    # A lit collar, so the bird is on the team too.
    body.add(vm.torus(.058, .009, 18, 5), "team", local=lean @ tr(0, .128, 0))
    head = s.on("_parrot_head")
    head.add(vm.ellipsoid(.062, .062, .072, 14, 10), lambda co: sea.ramp(RED, .5 + co[1] * 5), local=tr(0, .034, .012))
    for q in (-1, 1):
        head.add(vm.ellipsoid(.012, .032, .036, 10, 6), "FFF6E8n", local=tr(.050 * q, .030, .036) @ rot(y=20 * q))
        head.add(vm.ellipsoid(.008, .0135, .0135, 9, 6), "FFD23An", local=tr(.0605 * q, .043, .043) @ rot(y=24 * q))
        head.add(vm.ellipsoid(.006, .0075, .0075, 8, 5), "0A0A12b", local=tr(.0655 * q, .044, .046) @ rot(y=24 * q))
        head.add(vm.tube([Vector((.052 * q, .062, .020)), Vector((.056 * q, .063, .045)), Vector((.044 * q, .058, .066))], .005, 4), "B01822n")
    beak = [Vector(p) for p in ((0, .046, .066), (0, .046, .098), (0, .026, .122), (0, -.004, .124), (0, -.022, .112))]
    line = sea.smooth(beak, 2)
    head.add(vm.tube(line, .03, 9, [lerp(.030, .004, (i / (len(line) - 1)) ** 1.3) for i in range(len(line))]), lambda co: sea.blend(sea.rgb("F7EAD0"), sea.rgb("20202A"), smoothstep(.030, -.008, co[1])))
    head.add(vm.tube([Vector((0, .010, .070)), Vector((0, .000, .090)), Vector((0, .004, .102))], .017, 7, [.019, .015, .006]), "20202A")
    for i, (x, ln) in enumerate(((-.018, .060), (.018, .060), (0, .080))):
        feather(Bird(s, "_parrot_head"), (x, .080, -.010), (x * 4, .55, -1), (0, 1, .5), ln, .030, RED)
    for q, name in ((1, "_wing_l"), (-1, "_wing_r")):
        w = Bird(s, name)
        for i in range(7):
            a = math.radians(4 + 12 * i)
            feather(w, (.050 * q, 0, -.012 * i + .028), (math.cos(a) * q, .10, -math.sin(a)), (0, 1, 0), lerp(.315, .185, i / 6), .064, BLUE)
        for i in range(5):
            a = math.radians(2 + 15 * i)
            feather(w, (.030 * q, .011, -.014 * i + .032), (math.cos(a) * q, .10, -math.sin(a)), (0, 1, 0), lerp(.205, .135, i / 4), .062, YELLOW)
        for i in range(4):
            a = math.radians(-4 + 18 * i)
            feather(w, (.004 * q, .022, -.014 * i + .034), (math.cos(a) * q, .10, -math.sin(a)), (0, 1, 0), lerp(.125, .095, i / 3), .062, RED)
        s.on(name).add(vm.tube([Vector((-.035 * q, .004, .010)), Vector((.05 * q, .012, .036)), Vector((.15 * q, .022, .036)), Vector((.22 * q, .030, .018))], .02, 7, [.034, .028, .020, .006]), RED[1])
    tail = Bird(s, "_tail")
    for i, (x, ln, c) in enumerate(((-.034, .22, BLUE), (.034, .22, BLUE), (-.018, .30, YELLOW), (.018, .30, YELLOW), (0, .38, RED))):
        feather(tail, (x * .6, .010 + .005 * i, .010), (x * 2.2, -.80, -.62), (0, .62, -.80), ln, .050, c)
    # Its feet round the handle, and the chest below.
    for q in (-1, 1):
        body.add(vm.tube([Vector((.030 * q, -.085, -.020)), Vector((.034 * q, -.125, .012)), Vector((.030 * q, -.158, .020))], .012, 6, [.020, .012, .010]), "5A5E6E")
        for a in (-1, 0, 1):
            body.add(vm.tube([Vector((.030 * q, -.155, .020)), Vector((.030 * q + .012 * a, -.156, .040)), Vector((.030 * q + .014 * a, -.178, .042))], .007, 5, [.008, .008, .003]), "5A5E6En")
    chest(s.on("_chest"))


class Bird:
    """Where a feather goes."""

    def __init__(self, skin, at):
        self.skin, self.at = skin, at


def chest(c):
    plank = lambda co: sea.blend(sea.rgb("A8622E"), sea.rgb("6E3A18"), .5 + .5 * math.sin(co[1] * 210) * (abs(co[2]) > .01))
    c.add(vm.tube([Vector((-.060, -.040, 0)), Vector((-.052, -.004, 0)), Vector((0, .004, 0)), Vector((.052, -.004, 0)), Vector((.060, -.040, 0))], .0085, 6), GOLD + "m")
    c.add(k.block(.230, .090, .150, .006), plank, local=tr(0, -.145, 0), flat=True)
    lid = vm.slab([(math.cos(a) * .078, math.sin(a) * .056) for a in [math.pi * i / 8 for i in range(9)]], .232, .004, 1)
    c.add(lid, plank, local=tr(0, -.092, 0) @ rot(y=90), flat=True)
    c.add(k.bar(.222, .012, .144), "team", local=tr(0, -.096, 0), flat=True)
    for x in (-.085, .085):
        c.add(k.bar(.022, .094, .156), GOLD + "m", local=tr(x, -.145, 0), flat=True)
        c.add(vm.slab([(math.cos(a) * .082, math.sin(a) * .060) for a in [math.pi * i / 8 for i in range(9)]], .022, .001, 1), GOLD + "m", local=tr(x, -.090, 0) @ rot(y=90), flat=True)
    for z in (-1, 1):
        c.add(k.block(.040, .046, .012, .003), GOLD + "m", local=tr(0, -.108, .080 * z), flat=True)
        c.add(k.bar(.008, .018, .004), "20140An", local=tr(0, -.112, .087 * z), flat=True)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=[9, 10, 11, 12, 13, 14] + list(range(15, 38)) + list(range(55, 104)) + [164, 165, 176, 177] + list(range(166, 170)) + list(range(178, 182))
           + list(range(191, 203)) + [219, 220, 235] + list(range(251, 316)))
    coat(s)
    skirt(s)
    sleeves(s)
    cap(s)
    wheel(s)
    parrot(s)
