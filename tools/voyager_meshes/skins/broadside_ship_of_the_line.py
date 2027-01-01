"""Ship Of The Line (Flagship): Broadside.

1, Paper Hat: a hat folded from a newspaper, a coat patched together from old
sailcloth, and a rowboat's little swivel gun on a rope. 2, Frigate: a coat of
dark planks with a row of gun ports, furled sails on her back, a carved gold
rail on the shoulders and a bronze ship's gun. 3, First Rate: her back is a
gilded stern with rows of lit windows, two rows of open ports run along the
coat, a sea lion rides the gun, and three short masts carry full cream sails.
The joints are in entities/models/skins/.
"""

import math

import vm
from skinkit import Skin
from skins import _harbor as hb
from skins._court import blend, sheet
from skins._gunnery import SIDES, Put, each_shell, others, shell_x, wheel
from skins._spirit import flat, repaint
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import broadside as bs, o6kit as k

CLOTH, STAIN, ROPE = "EDE2C6", "BFA87C", "C9A46A"
WOOD, DARK, BLACK = "6E4527", "3A2419", "211A18"
GOLD, BRONZE, IRON = "EDB74Am", "B9803Cm", "50545Am"
SAIL, SHADE, LIT = "FFF4DA", "DCC79A", "FFD98Ag"
FWD = rot(x=90)


# ------------------------------------------------------------------ the coat

class Skirt:
    """One side of the long coat, from the front edge round to the split at
    the back, on the two joints of its tail and a little on the leg."""

    def __init__(self, s, side):
        self.s, self.side = s, side
        self.q = q = "l" if side > 0 else "r"
        b = s.b
        up, low, leg = b.bone("_tail_" + q), b.bone("_tail_low_" + q), b.bone("leg_" + q, "thigh")

        def rule(co):
            front = smoothstep(-.06, .10, co[2])
            g = smoothstep(-.08, -.60, co[1]) * lerp(.25, .60, front)
            w = smoothstep(-.28, -.40, co[1])
            return {i: v for i, v in {up: (1 - w) * (1 - g), low: w * (1 - g), leg: g}.items() if v > 0}
        self.put = Put(s, "_tail_" + q, rule, like="hips")

    def at(self, u, t, lift=0.0):
        """u 0 at the front edge to 1 at the split behind, t 0 to 1 down."""
        return Vector(bs.skirt(self.side * lerp(bs.gap(t), math.pi - .02 - .05 * t, u), t, lift))

    def frame(self, u, t, lift=0.0):
        p = self.at(u, t, lift)
        x, y = self.at(u + .02, t, lift) - self.at(u - .02, t, lift), self.at(u, t - .02, lift) - self.at(u, t + .02, lift)
        n = x.cross(y).normalized()
        if n.dot(Vector((p.x, 0, p.z))) < 0:
            n = -n
        return k.place(p, n)

    def cloth(self, paint, lining, nx=13, ny=8, thick=.014):
        g = [[self.at(i / nx, j / ny) for j in range(ny + 1)] for i in range(nx + 1)]
        out, inner = k.shell(g if self.side > 0 else g[::-1], thick)
        self.put(out, paint)
        self.put(inner, lining)

    def strip(self, t0, t1, paint, lift=.006, u0=.0, u1=1.0, n=12):
        g = [[self.at(lerp(u0, u1, i / n), t, lift) for t in (t0, t1)] for i in range(n + 1)]
        self.put(sheet(g, .008), paint)

    def cord(self, t, r, paint, lift=.004, n=11):
        self.put(vm.tube([self.at(i / n, t, lift) for i in range(n + 1)], r, 3), paint)

    def edge(self, r, paint):
        self.put(vm.tube([self.at(0, j / 7, .003) for j in range(8)], r, 4), paint)


def ports(sk, rows, size, frame, inside, lid, gun=None):
    """Rows of gun ports: frames on the skirt, lids on their own pivot, open."""
    lids = Put(sk.s, "_ports_" + sk.q, like="hips")
    for t, us in rows:
        for u in us:
            m = sk.frame(u, t, .004)
            sk.put(k.bar(size * 1.30, size * 1.30, .012), frame, m, flat_=True)
            sk.put(k.bar(size, size, .018), inside, m, flat_=True)
            if gun:
                sk.put(vm.moved(vm.lathe([(size * .20, 0), (size * .20, size * .75), (size * .28, size * .85), (size * .28, size), (0, size)], 7, False, True), rot(x=90)), gun, m)
            top = m @ tr(0, size * .62, .010) @ rot(x=-64)
            lids(k.bar(size * 1.16, size * 1.10, .012), lid, top @ tr(0, -size * .55, 0), flat_=True)


# ------------------------------------------------------------------ 1, the paper hat

def newsprint(co):
    """Newspaper: gray columns of print with white between them."""
    x, y = co[0] * 1.0 + .3 * co[1], co[1]
    column = abs((x / .075) % 1.0 - .5) < .40
    line = (y / .017) % 1.0 < .5
    return blend("F7F1E1", "8F8A80", .72 if column and line else .0)


def paper_hat(s):
    put = Put(s, "_hat", like="head")
    # Two folded sides that meet in a ridge from front to back, and the brim.
    for e in (-1, 1):
        g = []
        for i in range(9):
            u = i / 8 * 2 - 1
            x = u * .300
            peak = lerp(.405, .125, abs(u) ** 1.15)
            z = .172 * (1 - (abs(u) * .97) ** 2.4) + .004
            g.append([Vector((x, y, e * lerp(z, .010, v ** 1.15))) for v, y in ((v, lerp(.095, peak, v)) for v in (0, .25, .5, .75, 1))])
        put(sheet(g, .010), newsprint)
        for j, x in enumerate((-.165, -.075, .015, .105)):
            for i in range(5):
                y = .180 + .034 * i
                if y > lerp(.375, .125, abs(x + .025) / .30):
                    break
                v = (y - .095) / (lerp(.405, .125, (abs(x) / .30) ** 1.15) - .095)
                z = lerp(.172 * (1 - (abs(x) / .30 * .97) ** 2.4) + .004, .010, v ** 1.15) + .005
                put(k.bar(.062 if i % 3 else .070, .012 if i % 3 else .020, .006), "BDB6A6n" if i % 3 else "7E7668n", tr(x + .01 * (i % 2), y, e * z) @ rot(x=-e * 26))
        brim = [[Vector((c[0].x * 1.03, y, c[0].z * f + e * .010)) for y, f in ((.078, 1.04), (.118, 1.08), (.160 - .020 * abs(c[0].x) / .3, 1.03))] for c in g]
        put(sheet(brim, .008), lambda co: blend(newsprint(co), "D9CDB0", .25))
        put(vm.tube([c[-1] for c in g], .006, 4), "FFFBEF")
    # A button of light with a gull's feather stuck through the fold.
    put(vm.moved(vm.lathe([(.034, 0), (.034, .010), (.018, .020), (0, .022)], 12, False, True), rot(x=90)), "team", tr(.090, .190, .150) @ rot(x=-24, y=8))
    for i, (w, ln) in enumerate(((.022, .200),)):
        put(vm.slab([(-w * .4, 0), (w * .4, 0), (w, ln * .5), (0, ln), (-w, ln * .5)], .008, .002, 1), "FFFDF4", tr(.105, .190, .145) @ rot(z=-26, x=-10), flat_=True)
    put(k.block(.050, .026, .016, .004), "team", tr(0, .150, -.196) @ rot(x=12), flat_=True)


def patched(s):
    canvas = lambda co: blend(CLOTH, STAIN, .10 + .55 * smoothstep(.1, .9, hb.noise(co[0] * 9, co[1] * 7, co[2] * 9)) * .6)
    patches = [("8C6A8E", .25, .30, .15, 8), ("C98B4A", .62, .46, .17, -9), ("7E8B5C", .40, .68, .16, 12), ("B9566B", .82, .72, .15, -6), ("D9B75E", .80, .22, .13, 10)]
    for side, q in SIDES:
        sk = Skirt(s, side)
        sk.cloth(canvas, "B59F78")
        sk.cord(.985, .010, "B59F78", 0)
        sk.strip(.86, .895, "team")
        for i, (c, u, t, w, turn) in enumerate(patches):
            if (i + (side > 0)) % 2 == 0 and i != 1:
                continue
            m = sk.frame(u, t, .008) @ rot(z=turn)
            sk.put(k.plate(k.chamfered(w, w * 1.1, .012), .012, .003), c if c != "7E8B5C" else "9A8F6A", m, flat_=True)
            for j in range(4):  # big stitches
                for e in (-1, 1):
                    sk.put(k.bar(.006, .026, .006), "5A4632", m @ tr(e * w * .5, (j - 1.5) * w * .27, .008) @ rot(z=90 + 14 * e))
    put = Put(s, "torso")
    for x, y, w, c, back in ((.105, .470, .120, "C98B4A", False), (-.075, .250, .110, "8C6A8E", False), (.060, .330, .150, "D9B75E", True), (-.090, .180, .120, "B9566B", True)):
        m = k.place(*bs.COAT.on(x, y, .006, back)) @ rot(z=9)
        put(k.plate(k.chamfered(w, w * .9, .012), .012, .003), c, m, flat_=True)
        for j in range(3):
            for e in (-1, 1):
                put(k.bar(.006, .024, .006), "5A4632", m @ tr(e * w * .5, (j - 1) * w * .28, .008) @ rot(z=90 - 12 * e))
    # Wooden toggles down the front, a scarf at the neck, a rope for a belt.
    for y in (.52, .42, .32, .22, .12):
        put(vm.moved(vm.tube([(-.034, 0, 0), (0, .004, 0), (.034, 0, 0)], .015, 6, [.010, .016, .010]), k.place(*bs.COAT.on(0, y, .020))), "8A5A34n")
    put(vm.loft([(.600, .150, .118, 2.2), (.640, .152, .128, 2.2), (.690, .118, .112, 2.0), (.715, .100, .098, 2.0)], 16, cap0=None, cap1=None), "B9566B")
    put(vm.slab([(-.050, 0), (.050, 0), (.060, -.130), (0, -.175), (-.050, -.130)], .016, .004, 1), "B9566B", tr(-.060, .620, .135) @ rot(z=-14, x=8), flat_=True)
    hips = Put(s, "hips")
    for y in (.022, .050):
        ring = [Vector((math.sin(a) * .194, y + .006 * math.sin(3 * a), math.cos(a) * .154)) for a in (2 * math.pi * i / 22 for i in range(23))]
        hips(hb.rope(ring, .013, 1, 5, False), ROPE)
    hips(vm.band(.028, .044, .204, .164, 2.2, .010, 22), "team")
    for x, ln in ((.05, .20), (.085, .15)):
        hips(hb.rope([(x, .03, .160), (x + .010, -.05, .185), (x + .005, -ln, .20)], .011, 2), ROPE)


def swivel_gun(s):
    put = Put(s, "_gun")
    prof = [(0, -.330), (.024, -.326), (.030, -.310), (.022, -.295), (.052, -.280), (.074, -.250), (.076, -.080), (.064, -.060), (.060, .250), (.052, .700), (.062, .740), (.078, .800), (.078, .852), (.056, .852)]
    put(vm.lathe(prof, 14, True, False), IRON, FWD)
    for z, r in ((-.20, .080), (.06, .066), (.42, .060)):
        put(vm.moved(vm.torus(r, .010, 14, 4), FWD), "9A6B45m", tr(0, 0, z))
    # A driftwood block lashed under it, and the oarlock it used to stand in.
    put(k.block(.090, .080, .420, .014), lambda co: blend("8A6A48", "6B4E34", hb.noise(co[0] * 40, co[1] * 60, co[2] * 7)), tr(0, -.085, -.02), flat_=True)
    for z in (-.15, .10):
        put(hb.rope([Vector((math.sin(a) * .088, -.035 + math.cos(a) * .098, z + .006 * a)) for a in (2 * math.pi * i / 12 for i in range(13))], .011, 1, 5, False), ROPE)
    put(vm.tube([(-.082, .030, .230), (-.082, -.050, .230), (0, -.110, .230), (.082, -.050, .230), (.082, .030, .230)], .012, 5), "9A6B45m")
    put(vm.cylinder(.013, .011, .090, 7), "9A6B45m", tr(0, -.200, .230))


def bottles(s):
    put = Put(s, "_rack")
    # A plank and two lengths of rope hold five corked cartridges.
    put(k.block(.640, .060, .030, .008), lambda co: blend("8A6A48", "6B4E34", hb.noise(co[0] * 9, co[1] * 60)), tr(0, -.085, .030), flat_=True)
    put(k.block(.600, .020, .080, .005), "7A5A3C", tr(0, -.170, -.020), flat_=True)
    for y in (-.060, .060):
        pts = []
        for i in range(5):
            pts += [Vector((shell_x(i) - .062, y, .012)), Vector((shell_x(i), y, -.054))]
        put(hb.rope(pts + [Vector((.312, y, .012))], .009, 2), ROPE)

    def draw(p, m):
        p(vm.lathe([(.038, -.158), (.043, -.150), (.043, .050), (.034, .078), (.024, .090)], 10), lambda co: blend("D8B98A", "B0885A", .5 + .5 * math.sin(co[1] * 90)), m)
        p(vm.lathe([(.023, .086), (.028, .120), (.026, .126)], 8), "C98B4A", m)
        p(vm.torus(.044, .006, 10, 4), "B9566B", m @ tr(0, -.02, 0))
    each_shell(s, draw)


# ------------------------------------------------------------------ 2 and 3, the ship

def bicorne(s, felt, trim, red):
    """Her admiral's hat, on its own pivot this time."""
    put = Put(s, "_hat", like="head")
    look = {bs.BLACK_I: BLACK, bs.NAVY: felt, bs.GOLD: trim, bs.GOLD_I: trim, bs.RED_S: red}

    def add(bm, role, local=None, color=None, flat=False, ao=True):
        put(bm, look.get(role, role), local, flat_=flat)
    bs.hat(add)
    return put


def hull_coat(s, form):
    base, gap = (WOOD, DARK) if form == 2 else ("4A3024", "24160F")
    band = CLOTH if form == 2 else "E3AE4E"
    rows = [(.44, [.12, .32, .52, .72, .90])] if form == 2 else [(.30, [.10, .28, .46, .64, .82]), (.60, [.10, .28, .46, .64, .82])]
    for side, q in SIDES:
        sk = Skirt(s, side)
        sk.cloth(hb.planks(base, gap, 1, .058, .16), "5A2F22" if form == 2 else "7A2F2A")
        for t, _ in rows:
            sk.strip(t - (.085 if form == 2 else .062), t + (.085 if form == 2 else .062), band, .003)
        ports(sk, rows, .062 if form == 2 else .052, DARK if form == 2 else GOLD, BLACK if form == 2 else LIT, "7A3A2A", BRONZE if form == 2 else None)
        for t in ([.985] if form == 2 else [.985, .14, .445]):
            sk.cord(t, .011, GOLD, .002)
        sk.edge(.011, GOLD)
        sk.strip(.86, .90, "team")
    put, hips = Put(s, "torso"), Put(s, "hips")
    hips(vm.band(.024, .048, .206, .166, 2.4, .012, 24), "team")
    # Ribs of the ship across the chest, brass nails, and a laced front.
    for y, lift in ((.560, .008), (.400, .008), (.240, .008)):
        line = [bs.COAT.around(a, y - .016 * math.cos(math.radians(a)), lift)[0] for a in range(0, 361, 18)]
        put(vm.tube(line, .010, 4), GOLD if form == 3 else "8A5A34")
    for y in (.500, .420, .330, .240, .150):
        for e in (-1, 1):
            put(vm.moved(vm.lathe([(.020, 0), (.018, .010), (0, .014)], 9, False, True), rot(x=90)), GOLD, k.place(*bs.COAT.on(e * .070, y, .008)))
    for e in (-1, 1):
        put(vm.tube([bs.COAT.on(e * w, y, .008)[0] for y, w in ((.60, .115), (.48, .130), (.34, .118), (.20, .100), (.10, .094))], .0075, 4), "team")


def rails(s, form):
    """A carved rail with posts round each shoulder, like a quarterdeck's."""
    put = Put(s, "torso")
    n = 5 if form == 2 else 4
    for side, _ in SIDES:
        base = tr(.250 * side, .628, 0) @ rot(z=-10 * side)
        spot = lambda a, y, r=.098, side=side: base @ Vector((side * math.cos(a) * r, y, math.sin(a) * r * 1.05))
        ang = [math.radians(lerp(-125, 125, i / 10)) for i in range(11)]
        put(vm.lathe([(.110, -.020), (.106, .008), (.060, .026), (0, .030)], 14, False, True), "8A5A34" if form == 2 else "5A3A28", base)
        put(vm.tube([spot(a, .072) for a in ang], .0125, 5), GOLD)
        put(vm.tube([spot(a, .006, .106) for a in ang[::2]], .0125, 4), GOLD)
        for i in range(n):
            a = math.radians(lerp(-112, 112, i / (n - 1)))
            p = spot(a, .006)
            put(vm.lathe([(.007, 0), (.014, .018), (.008, .036), (.013, .054), (.007, .068)], 6, False, False), GOLD, tr(p.x, p.y, p.z))
        put(vm.torus(.054, .011, 14, 5), "team", base @ tr(0, .036, 0))


def furled(s):
    """Sails rolled up on their yards across her back, and coils of rope."""
    put = Put(s, "torso")
    for y, z, w, r in ((.665, -.235, .300, .044), (.150, -.205, .270, .046)):
        put(vm.moved(hb.spar((-w - .05, 0, 0), (w + .05, 0, 0), .017), tr(0, y + r * .8, z)), WOOD)
        pts = [Vector((lerp(-w, w, i / 14), y - .010 * math.sin(math.pi * i / 14), z)) for i in range(15)]
        put(vm.tube(pts, r, 9, [r * (.45 if i in (0, 14) else 1.0 + .16 * math.sin(i * 2.2)) for i in range(15)]), lambda co: blend(SAIL, SHADE, .5 + .5 * math.sin(co[0] * 40 + co[1] * 60)))
        for x in (-.66, 0, .66):
            put(vm.moved(vm.torus(r * 1.12, .009, 10, 4), rot(z=90)), ROPE, tr(x * w, y - .005, z))
    for i in range(3):
        put(vm.moved(vm.torus(.060 - .008 * i, .012, 14, 4), rot(x=90)), ROPE, tr(-.150, .040, -.165 - .012 * i))


def bronze_gun(s, form):
    put = Put(s, "_gun")
    metal, ring = (BRONZE, "8A5A28m") if form == 2 else ("C98B34m", GOLD)
    prof = [(0, -.385), (.026, -.380), (.037, -.358), (.026, -.335), (.070, -.322), (.108, -.300), (.120, -.262), (.121, -.050), (.106, -.030), (.102, .060), (.092, .320), (.084, .620), (.080, .690), (.092, .715), (.112, .765), (.118, .805), (.114, .852), (.078, .852)]
    put(vm.lathe(prof, 18 if form == 2 else 15, True, False), metal, FWD)
    for z, r in ((-.230, .122), (-.045, .114), (.120, .102), (.360, .094), (.600, .086)):
        put(vm.moved(vm.torus(r, .0125, 15, 3), FWD), ring, tr(0, 0, z))
    # The carriage: two stepped cheeks of oak and four small wheels.
    oak = hb.planks(WOOD, DARK, 1, .05, .14)
    side = [(-.330, -.030), (-.330, -.130), (.330, -.130), (.330, -.030), (.180, -.030), (.180, .000), (.020, .000), (.020, -.060), (-.150, -.060), (-.150, -.030)]
    for e in (-1, 1):
        put(vm.moved(vm.slab(side, .030, .005, 1), tr(e * .098, 0, 0) @ rot(y=-90)), oak if form == 2 else "7A3A2A", flat_=True)
        put(vm.cylinder(.028, .024, .040, 9, .004), ring, tr(e * .098, .004, .110) @ rot(z=-90 * e))
        for z in (-.255, .255):
            put(vm.moved(vm.cylinder(.052, .052, .034, 10, .004), tr(e * .118, -.135, z) @ rot(z=-90 * e)), "8A5A34" if form == 2 else GOLD)
    if form == 3:
        sea_lion(put)
        for i in range(8):  # acanthus round the muzzle
            put(vm.slab([(-.020, 0), (.020, 0), (.026, .05), (0, .105), (-.026, .05)], .012, .003, 1), GOLD, rot(z=45 * i) @ tr(0, .104, .745) @ rot(x=98), flat_=True)


def sea_lion(put):
    """A carved sea lion, chest up, riding the barrel by the muzzle."""
    y0 = .092
    body = [Vector((0, y0 + .012, .470)), Vector((0, y0 + .030, .545)), Vector((0, y0 + .050, .615)), Vector((0, y0 + .100, .660)), Vector((0, y0 + .145, .672))]
    put(vm.tube(bs.smooth(body, 9), .040, 9, [.010, .024, .036, .042, .044, .042, .037, .032, .029, .028]), GOLD)
    put(vm.ellipsoid(.034, .032, .042, 10, 7), GOLD, tr(0, y0 + .162, .690))
    put(vm.ellipsoid(.019, .016, .024, 8, 6), GOLD, tr(0, y0 + .155, .728))
    put(vm.ellipsoid(.008, .007, .007, 6, 4), BLACK, tr(0, y0 + .164, .748))
    for e in (-1, 1):
        put(vm.ellipsoid(.007, .008, .006, 6, 4), BLACK, tr(e * .022, y0 + .173, .712))
        put(k.shard(k.slate([(-.018, 0), (.018, .004), (.034, -.070), (-.010, -.100)], .010, -.004), .003), GOLD, tr(e * .036, y0 + .048, .628) @ rot(y=70 * e, z=26 * e), flat_=True)
        put(vm.slab([(0, 0), (.016, -.020), (.030, -.066), (.004, -.056)], .010, .002, 1), GOLD, tr(e * .006, y0 + .016, .480) @ rot(x=90) @ scl(e, 1, 1), flat_=True)
        for i in range(2):
            put(vm.tube([(e * .010, y0 + .154, .738), (e * .040, y0 + .150 + .012 * i, .742)], .0022, 3), SAIL)


def shot(s, form):
    put = Put(s, "_rack")
    oak = hb.planks(WOOD, DARK, 1, .05, .14)
    put(k.block(.680, .070, .070, .010), oak if form == 2 else "5A3A28", tr(0, -.080, -.004), flat_=True)
    put(k.block(.690, .014, .080, .003), GOLD if form == 3 else "8A5A34", tr(0, -.046, -.006), flat_=True)
    put(k.block(.690, .014, .080, .003), GOLD if form == 3 else "8A5A34", tr(0, -.116, -.006), flat_=True)
    put(k.block(.600, .018, .012, .003), "team", tr(0, -.081, -.040), flat_=True)
    for i in range(5):
        put(vm.torus(.047, .010, 10, 3), "8A5A34" if form == 2 else GOLD, tr(shell_x(i), -.034, 0))

    def draw(p, m):
        if form == 2:
            p(vm.ellipsoid(.056, .056, .056, 12, 8), "62666Cm", m)
            p(vm.torus(.0565, .006, 14, 4), BRONZE, m)
        else:
            p(vm.ellipsoid(.055, .055, .055, 10, 6), "E8B74Am", m)
            p(vm.moved(vm.torus(.0560, .007, 11, 3), rot(z=90)), "FFF0C4m", m)
            p(vm.lathe([(.022, .046), (.030, .060), (.014, .076), (.020, .090), (0, .110)], 6), "FFF0C4m", m)
    each_shell(s, draw)


def stern(s):
    """A first rate's stern for a back: galleries, carvings and lit windows."""
    put = Put(s, "torso")
    lean = lambda y: -.158 - .040 * smoothstep(.0, .7, y)
    at = lambda x, y, d=0.0: Vector((x, y, lean(y) - d + .20 * x * x))
    wide = lambda y: lerp(.205, .300, smoothstep(.02, .62, y))
    ys = [.060, .150, .260, .400, .540, .640, .700]
    g = [[at(u * wide(y), y + (.034 * (1 - u * u) if y > .69 else 0)) for y in ys] for u in [i / 4 - 1 for i in range(9)]]
    put(sheet(g, .034), hb.planks("4A3024", "24160F", 1, .05, .14))
    face = lambda x, y, d: k.place(at(x, y, d), (0, .06, -1))
    # Two rows of windows: under the shot rack and above it.
    for y, n, h in ((.165, 5, .100), (.625, 6, .082)):
        w = wide(y) * 2 / n * .80
        for i in range(n):
            x = (i - (n - 1) / 2) * wide(y) * 2 / n * .96
            m = face(x, y, .006)
            put(k.bar(w * .92, h, .012), GOLD, m, flat_=True)
            put(k.bar(w * .72, h * .78, .018), LIT, m, flat_=True)
            put(k.bar(.005, h * .78, .024), GOLD, m)
            put(k.bar(w * .72, .005, .024), GOLD, m)
        for e in (-.62, .62):
            put(vm.tube([at(u * wide(y) * 1.04, y + e * h * 1.05, .014) for u in [i / 4 - 1 for i in range(9)]], .0125, 4), GOLD)
    # The carved crest over all, with a shell of rays, and scrolls at the sides.
    m = face(0, .722, .016)
    for i in range(7):
        a = (i - 3) * 24
        put(vm.slab([(-.012, .02), (.012, .02), (.020, .070), (0, .096 - .005 * abs(i - 3)), (-.020, .070)], .014, .003, 1), GOLD, m @ rot(z=a), flat_=True)
    put(vm.ellipsoid(.030, .030, .020, 10, 6), "team", m @ tr(0, .010, .010))
    for e in (-1, 1):
        curl = [at(e * wide(y) * f, y, .010) for y, f in ((.060, .92), (.110, 1.10), (.260, 1.06), (.420, 1.10), (.560, 1.06), (.690, 1.04), (.735, .90), (.715, .78), (.690, .84))]
        put(vm.tube(bs.smooth(curl, 13), .015, 6, [.008, .017, .018, .015, .014, .014, .015, .016, .016, .015, .013, .011, .009, .006]), GOLD)
        put(k.block(.016, .260, .010, .003), "team", k.place(at(e * wide(.40) * .90, .400, .006), (0, .06, -1)), flat_=True)
    # The great lantern at the small of the back, on its own pivot.
    lamp = Put(s, "_lantern", like="torso")
    lamp(vm.tube([(0, .100, -.185), (0, .092, -.265), (0, .070, -.290)], .010, 5), GOLD)
    hb.lantern(lamp.pen, tr(0, -.060, -.300), .125, "FFD98A", "EDB74A")


def masts(s):
    sails = (((.0, .46, .52, .21), (-.215, .52, .58, .235)), ((.0, .30, .36, .17), (-.175, .36, .42, .17)))
    for i in range(3):
        main = i == 0
        top = .60 if main else .48
        mast, cloth = Put(s, "_masts[%d]" % i), Put(s, "_canvas[%d]" % i)
        mast(hb.pole((0, -.06, 0), (0, top, 0), .021, .010, 6), WOOD)
        for y in (.06, .24):
            mast(vm.torus(.020, .007, 9, 4), GOLD, tr(0, y, 0))
        nest = .54 if main else .42
        mast(vm.lathe([(.020, -.030), (.040, 0), (.044, .020)], 9, True, False), GOLD, tr(0, nest + .014, 0))
        mast(vm.slab([(0, .0), (.0, .050), (.150, .034), (.105, .024), (.150, .010)], .008, 0), "team", tr(.006, top - .034, 0), flat_=True)
        for j, (y, w0, w1, h) in enumerate(sails[0 if main else 1]):
            out, lining, _ = hb.sail(w0, w1, h, .085 if main else .065, 0, 6, 4, .06, .007, i + j)
            paint = hb.canvas(SAIL, SHADE, w0, h, 4)
            cloth(out, paint, tr(0, y - .008, -.020))
            cloth(lining, paint, tr(0, y - .008, -.020))
            cloth(hb.spar((-w0 * .56, y, -.016), (w0 * .56, y, -.016), .011, .5, 5), WOOD)
        # Two stays down to her shoulders.
        for e in (-1, 1):
            mast(vm.tube([(0, top - .06, 0), (e * .060, .22, .040), (e * .085, .0, .060)], .004, 3), ROPE)


def build(b, form=1):
    s = Skin(b, __file__, form)
    keep = {0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 36, 52, 57, 93, 94, 95, 96, 101, 102, 106, 107, 108, 109, 114, 115, 100, 113, 120, 121, 138, 139, 140, 141, 142, 143, 144,
            152, 153, 154, 155, 156, 157, 159, 160, 192, 193, 194, 195, 196, 197, 202, 203, 204, 205, 207}
    if form > 1:
        keep |= {47, 48, 49, 50, 51, 147, 148, 150, 151, 158}
    else:
        keep -= {57, 4, 10}
    if form == 3:
        keep -= {159, 160, 141, 4, 10}
    metal = {1: IRON, 2: "8A5A28m", 3: GOLD}[form]
    cloth = lambda co: blend(CLOTH, STAIN, .35 * hb.noise(co[0] * 9, co[1] * 7, co[2] * 9))
    look = {1: dict(leg="8E7B5E", boot="5A4030", sole="33261E", coat=cloth, cuff="C98B4A", hand="E4D2AE", helm="8F8A7E", strap=ROPE),
            2: dict(leg="EFE7D2", boot=BLACK, sole="15110F", coat=hb.planks(WOOD, DARK, 1, .058, .16), cuff=CLOTH, hand="EFE7D2", helm="3E2A20", strap="5A3A28"),
            3: dict(leg="FFF4DA", boot="4A2A1E", sole="24160F", coat=hb.planks("4A3024", "24160F", 1, .058, .16), cuff="E3AE4E", hand="FFF4DA", helm="FFF0CC", strap="7A3A2A")}[form]
    sleeve = look["coat"] if form == 1 else hb.planks(*((WOOD, DARK) if form == 2 else ("5A3A28", "24160F")), 1, .05, .14)
    s.body(drop=others(keep, 233), change=repaint({
        0: look["leg"], 6: look["leg"], 1: look["boot"], 7: look["boot"], 2: look["sole"], 8: look["sole"], 3: metal if form > 1 else ROPE, 9: metal if form > 1 else ROPE, 4: "8A5A34", 10: "8A5A34",
        36: look["coat"], 47: "7A3A2A" if form == 2 else GOLD, 48: "E3AE4E", 49: GOLD, (50, 51): GOLD, 52: "7A5A3C" if form == 1 else "5A3A28", 57: GOLD,
        93: sleeve, 106: sleeve, 94: look["cuff"], 107: look["cuff"], (95, 96): metal if form > 1 else ROPE, (108, 109): metal if form > 1 else ROPE,
        (100, 102): look["hand"], (113, 115): look["hand"], (138, 139): metal, (142, 143): metal, 140: WOOD, 144: WOOD, 141: metal, 147: metal, 150: metal, 152: BLACK,
        (153, 155): metal, (156, 157): look["strap"], 158: GOLD, (159, 160): metal, 192: look["helm"], 194: metal if form > 1 else "9A6B45m", 197: BLACK,
        202: metal, 203: BLACK, 204: metal, 205: BLACK, 207: BLACK}))
    if form == 1:
        paper_hat(s)
        patched(s)
        swivel_gun(s)
        bottles(s)
        return
    hat = bicorne(s, "3A2A24" if form == 2 else "7A2F2A", GOLD, "C9455A" if form == 2 else SAIL)
    hull_coat(s, form)
    rails(s, form)
    bronze_gun(s, form)
    shot(s, form)
    if form == 2:
        furled(s)
        return
    # The first rate's hat: gilded scrolls and a lantern at each point.
    for e in (-1, 1):
        hb.lantern(hat.pen, tr(e * .345, -.020, .010), .070, "FFD98A", "EDB74A")
        hat(vm.tube([(e * .03, .13, .165), (e * .10, .11, .162), (e * .17, .125, .135), (e * .19, .165, .118), (e * .15, .180, .128), (e * .135, .155, .140)], .010, 5), GOLD)
    stern(s)
    masts(s)
