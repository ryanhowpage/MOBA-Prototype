"""Edge Of The Map (Flagship): Meridian, who went to check.

Desk Mapmaker: shirt sleeves, a leather waistcoat, an eyeshade and a pen as tall
as they are. Ink Monsters: the ink climbs up them, a sea serpent swims round
their waist (_serpent, _jaw) and arms rise behind their shoulders (_kraken).
Map Giant: seas and continents all over, mountains on the shoulders, a cape of
land (_mantle, _mantle_low) and a compass rose behind the head (_rose).
"""

import math

import vm
from skinkit import Skin, Swap
from skins import _sea_life as sea, _signals as sig, _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import meridian as me, o6kit as k

SWAP = {
    "33415F": ("F3E8CC", "EFE0BA", "1C4F86"), "3B4A6B": ("E2D3AE", "DCC898", "17406E"), "222C44": ("3A2618", "1A2348", "0E2A50"), "C9984A": ("C08A3C", "C9984A", "F0B840"),
    "8F6A35": ("7A5426", "8F6A35", "C08A30"), "EBDCB2": ("F6EBCB", "F3E3B4", "F3E3B4"), "7D5638": ("7A4526", "5A3A2A", "8A6A2E"), "523A2A": ("4A2A18", "1A2348", "0E2A50"),
    "B9A985": ("8A6844", "B79C66", "17406E"), "E4ECF3": ("F6EBCB", "F3E3B4", "F3E3B4"), "2C3A5E": ("2C3A5E", "1A2348", "1C4F86"), "17223C": ("1A1410", "0D1330", "081A34"), "2A3550": ("3A2618", "1A2348", "0E2A50"), "E8503F": ("2F4FA8", "2F4FA8", "F0B840"),
}
HULL = ("8A5030", "E6CF98", "1C4F86")
INK, INK_LIT, FOAM = "141C44", "3C62C4", "BFD4FF"
GOLD, PAPER, LAMP = "F0B840m", "F3E3B4", "FFD27Ag"
SEA, SEA_DEEP, LAND, LAND_LOW = "2468A8", "0E2F5E", "F3DFA6", "C9A25A"


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap(sig.swaps(SWAP, form - 1))
    pole = list(range(191, 222)) + [176, 177, 178, 179]
    hat = list(range(258, 282))
    gone = pole + ["mantle"] + list(range(12, 21))
    if form == 1:
        gone += hat + list(range(224, 236)) + [225]
    elif form == 2:
        gone += ["case", "globe", "chart"] + list(range(270, 279))
    else:
        gone += ["case", "chart", "sextant"] + hat + list(range(224, 236)) + list(range(36, 48)) + list(range(26, 34)) + [6, 35]
    s.body(drop=gone, change=lambda p: paint(p, form))
    pen_staff(s, form)
    (desk, monsters, giant)[form - 1](s)
    sig.trim(b)


def paint(p, form):
    if p["role"].startswith("hull"):
        c = sig.rgb(HULL[form - 1])
        p["role"] = p["role"].replace("hull", "rgb:FFFFFF")
        p["color"] = lambda co: c
    if form == 1 or p["color"] is None or "metal" in p["role"]:
        return None
    was, place = p["color"], p["place"].copy()
    if form == 2:
        limb = p["node"][:3] in ("leg", "arm") or p["node"] in ("hand_l", "hand_r")

        def inked(co):
            # Ink climbs the legs and the arms in tongues.
            q = place @ Vector(co)
            edge = .52 + .09 * math.sin(q.x * 31 + q.z * 17) + .05 * math.sin(q.z * 41 - q.x * 11)
            if p["node"][:3] == "arm" or p["node"][:4] == "hand":
                edge += .50
            return sig.mix(was(co), sig.mix(INK, "22357A", smoothstep(.2, .9, q.y)), smoothstep(edge + .02, edge - .02, q.y) if limb else 0)
        p["color"] = inked
    elif p["node"] not in ("_staff", "_flag", "_grid", "_lamp"):
        p["color"] = lambda co: world(place @ Vector(co), was(co))
    return None


def world(q, base=None, size=4.4, seed=3):
    """The map at a standing place: sea, a pale coast, land."""
    h = sig.continent(q.x * size, q.y * size, q.z * size, seed)
    sea_ = sig.mix(SEA_DEEP, SEA, smoothstep(-1.0, 0, h))
    land = sig.mix(LAND, LAND_LOW, smoothstep(.30, 1.0, h))
    return sig.mix(sea_, land, smoothstep(.20, .24, h))


# ------------------------------------------------------------------ the pen

def pen_staff(s, form):
    """A dip pen as long as a surveying pole: the nib is at the top."""
    pen = s.on("_staff")
    z = me.SHAFT
    lac = ("2A1A12", INK, SEA_DEEP)[form - 1]
    pen.add(vm.lathe([(.024, .20), (.030, .34), (.034, .70), (.040, .98), (.046, 1.06), (.040, 1.12), (.030, 1.16)], 14, False, True), lac, tr(0, 0, z))
    for y, r in ((.34, .034), (.98, .044), (1.10, .046)):
        pen.add(vm.torus(r, .008, 14, 5), GOLD, tr(0, y, z))
    pen.add(vm.cylinder(.038, .038, .040, 14), "team", tr(0, .84, z))
    # The nib: a leaf of brass, slit down the middle, wet at the point.
    out = [(-.030, 1.12), (.030, 1.12), (.066, 1.24), (.072, 1.32), (.050, 1.44), (.010, 1.60), (-.010, 1.60), (-.050, 1.44), (-.072, 1.32), (-.066, 1.24)]
    m = tr(0, 0, z)
    nib = k.plate(out, .022, .006)
    pen.add(vm.deform(nib, lambda c: Vector((c.x, c.y, c.z - 3.2 * c.x * c.x))), "FFD98Am" if form == 3 else "E0A84Cm", m, flat=False)
    for e in (-1, 1):
        pen.add(k.bar(.006, .24, .006), "2A1A12n", m @ tr(0, 1.44, .012 * e), flat=True)
        pen.add(vm.moved(vm.cylinder(.016, .016, .006, 10), rot(x=90)), "2A1A12n", m @ tr(0, 1.32, .010 * e))
    pen.add(vm.ellipsoid(.020, .034, .020, 10, 7), "4C7CFFg" if form > 1 else "2F4FA8", m @ tr(0, 1.61, 0))


# ------------------------------------------------------------------ the desk

def desk(s):
    h = s.on("head")
    # The eyeshade: a band round the helmet and a tinted half brim.
    h.add(vm.lathe([(.158, .060), (.166, .066), (.166, .108), (.158, .114)], 24, False, False), "4A2A18", tr(0, 0, .004) @ vm.scl(1, 1, 1.05))
    grid = []
    for i in range(17):
        a = math.radians(lerp(-84, 84, i / 16))
        w = math.cos(a * .92) ** .6
        grid.append([Vector((math.sin(a) * (.160 + .020 * t), .092 - .030 * t * t, math.cos(a) * .170 + .130 * t * w)) for t in (0, .33, .66, 1)])
    a, c = k.shell(grid, .008)
    h.add(vm.merge(a, c), sig.fade("F2A640", "C06A1C", .16, .30, 2))
    h.add(vm.tube([g[-1] for g in grid], .007, 5), GOLD)
    h.add(k.block(.120, .014, .024, .004), "team", tr(0, .112, -.150) @ rot(x=-20), flat=True)
    dome = vm.lathe([(.158, .085), (.150, .140), (.120, .185), (.070, .212), (0, .220)], 24, False, False)
    h.add(dome, "F3E8CC", vm.scl(1, 1, 1.05))
    # A pencil over the ear, a sash of tape, ink on the fingers.
    m = tr(.178, .075, .0) @ rot(x=80)
    h.add(vm.cylinder(.010, .010, .17, 6), "E8B030", m @ tr(0, -.085, 0))
    h.add(vm.cylinder(.001, .010, .030, 6), "3A2618", m @ tr(0, -.113, 0))
    # The measuring tape round the waist, marked every hand.
    g = s.on("_grid")
    g.add(vm.deform(sig.flat_hoop(.50, .010, 40), lambda c: Vector((c.x, c.y * 5.5, c.z))), "F7E7A8")
    for i in range(32):
        long = i % 4 == 0
        g.add(k.bar(.008, .034 if long else .020, .006), "8A2F1Cn" if long else "3A2618n", rot(y=11.25 * i) @ tr(0, .006, .507), flat=True)
    for i in range(3):
        m = rot(y=120 * i + 60) @ tr(0, 0, .50)
        g.add(vm.cylinder(.050, .050, .050, 16), "7A4526", m @ tr(0, -.025, 0))
        g.add(vm.torus(.050, .008, 16, 5), "team", m @ tr(0, .026, 0))
        g.add(vm.cylinder(.020, .020, .062, 10), GOLD, m @ tr(0, -.031, 0))
    # Paper on the chest: a first coastline.
    p = s.on("torso")
    m = tr(0, .545, .222)
    p.add(vm.tube([(-.070, -.05, 0), (-.045, -.015, 0), (-.050, .020, 0), (-.015, .030, 0), (.005, .005, 0), (.035, .020, 0), (.045, .050, 0), (.072, .045, 0)], .0045, 4), "1E2A6A", m)
    for y in (-.035, .055):
        p.add(k.bar(.12, .003, .003), "C08A3Cn", m @ tr(0, y, 0), flat=True)
    s.light("torso", (0, .440, -.372), .16)


# ------------------------------------------------------------------ the ink

def ink(co, y0=-.06, y1=.08):
    return sig.mix(INK, INK_LIT, smoothstep(y0, y1, co[1]))


def serpent(s, r, wide, body, belly, eye, fins, tail=338.0, lift=0.0):
    """A sea serpent swimming round them. The neck rises in front and looks out."""
    pen = s.on("_serpent")
    pts, rad = [], []
    n = 44
    for i in range(n + 1):
        t = i / n
        a = math.radians(lerp(tail, 24, t))
        q = r + .020 * math.sin(a * 3)
        pts.append(Vector((math.sin(a) * q, -.045 + .030 * math.sin(a * 4) + lift, math.cos(a) * q)))
        rad.append(wide * smoothstep(-.02, .42, t) ** .8 * 1.0 + .004)
    for p, w in (((.105, -.020, .455), 1.0), ((.045, .035, .415), .98), ((.010, .080, .395), .92), ((0, .105, .430), .85)):
        pts.append(Vector(p))
        rad.append(wide * w)
    line, radii = pts, rad

    def skin(co):
        i = min(range(0, len(line)), key=lambda j: (line[j] - Vector(co)).length_squared)
        d = (Vector(co) - line[i]).y / max(radii[i], .001)
        c = sig.mix(belly, body[0], smoothstep(-.75, -.25, d))
        c = sig.mix(c, body[1], smoothstep(.2, .9, d))
        return sig.mix(c, body[0], .55 * (i % 3 == 0) * smoothstep(-.3, .1, d))
    pen.add(vm.tube(line, wide, 9, radii), skin)
    for i in range(6, len(line) - 2, 2):
        up = Vector((0, 1, 0))
        d = (line[i + 1] - line[i - 1]).normalized()
        o = line[i].copy()
        o.y = 0
        hgt = radii[i] * 1.35
        base = line[i] + up * radii[i] * .82
        m = k.place(base, o.normalized())
        pen.add(k.plate([(-radii[i] * .7, 0), (radii[i] * .7, 0), (radii[i] * 1.1 * (1 if d.cross(o).y < 0 else -1), hgt)], .010, .002), fins, m, flat=True)
    # The head: a long skull, whiskers, a crest and lit eyes.
    h = tr(0, .105, .420)
    skull = vm.loft([(0, wide * .84, wide * .80, 2.2), (.050, wide * 1.12, wide * .86, 2.2), (.105, wide * .92, wide * .62, 2.2), (.155, wide * .66, wide * .42, 2.2), (.180, wide * .44, wide * .28, 2.0)], 12, cap0=.2, cap1=.3)
    pen.add(vm.moved(skull, rot(x=90)), lambda c: sig.mix(body[0], body[1], smoothstep(-.01, .03, c.y)), h @ tr(0, .012, 0))
    for e in (-1, 1):
        pen.add(vm.ellipsoid(.013, .013, .013, 8, 6), eye, h @ tr(wide * .80 * e, .034, .062))
        for ln, up_, w in ((.120, 28, .030), (.095, 62, .026), (.080, 2, .022)):
            pen.add(sky.leaf(ln, w, .008, .02), fins, h @ tr(wide * .75 * e, .010, .010) @ rot(y=-24 * e) @ rot(z=-58 * e) @ rot(x=-up_), flat=True)
        pen.add(vm.tube([(wide * .4 * e, .0, .165), (wide * 1.3 * e, .012, .205), (wide * 1.7 * e, -.030, .235), (wide * 1.6 * e, -.075, .240)], .006, 4, [.007, .006, .005, .002]), fins, h)
        for j in range(3):
            pen.add(vm.cylinder(.0065, .0005, .022, 4), "FFFFFFn", h @ tr(wide * (.62 - .10 * j) * e, -.012, .085 + .034 * j) @ rot(x=180))
    jaw = s.on("_jaw")
    low = vm.loft([(0, wide * .74, wide * .34, 2.2), (.06, wide * .74, wide * .30, 2.2), (.125, wide * .44, wide * .20, 2.0)], 10, cap0=.2, cap1=.3)
    jaw.add(vm.moved(low, rot(x=90)), belly, tr(0, -.036, -.020))


def arm_of_ink(s, node, pts, r, seed):
    line = sea.smooth([Vector(p) for p in pts], 4)
    n = len(line)
    rad = [lerp(r, .006, (i / (n - 1)) ** .8) for i in range(n)]
    pen = s.on(node)

    def skin(co):
        i = min(range(n), key=lambda j: (line[j] - Vector(co)).length_squared)
        c = sig.mix(INK, INK_LIT, i / (n - 1))
        return sig.mix(c, FOAM, .75 * smoothstep(.35, .9, (Vector(co) - line[i]).z / rad[i]))
    pen.add(vm.tube(line, r, 8, rad), skin)
    for i in range(3, n - 2, 2):
        pen.add(vm.moved(vm.torus(rad[i] * .46, rad[i] * .18, 8, 3), rot(x=90)), "F3E3B4n", tr(*(line[i] + Vector((0, 0, rad[i] * .92)))))


def monsters(s):
    # Paper on the chest, with a sea monster's eye looking out of it.
    p = s.on("torso")
    m = tr(0, .545, .205)
    p.add(k.block(.230, .200, .020, .005), INK, m, flat=True)
    p.add(k.block(.200, .172, .024, .004), PAPER, m, flat=True)
    p.add(sig.hoop(.052, .010, .006, 20), "1E2A6A", m @ tr(0, 0, .015) @ vm.scl(1.35, .8, 1))
    p.add(vm.ellipsoid(.030, .030, .012, 12, 6), "4C7CFFg", m @ tr(0, 0, .012))
    p.add(vm.ellipsoid(.010, .024, .010, 8, 6), INK, m @ tr(0, 0, .020))
    serpent(s, .465, .052, (INK, INK_LIT), "D8E2FF", "FFE07Ag", "6F96F0")
    for e in (-1, 1):
        arm_of_ink(s, "_kraken", [(.07 * e, -.08, .03), (.20 * e, .04, -.06), (.33 * e, .22, -.05), (.37 * e, .42, .02), (.28 * e, .56, .06), (.20 * e, .50, .09), (.235 * e, .435, .10)], .058, 1)
        arm_of_ink(s, "_kraken", [(.09 * e, -.16, .02), (.27 * e, -.10, -.08), (.44 * e, .02, -.04), (.50 * e, .18, .04), (.43 * e, .27, .09), (.38 * e, .21, .11)], .046, 2)
    # Their hat keeps the last dry parchment: a wave of ink breaks over the brim.
    h = s.on("head")
    for i in range(7):
        a = math.radians(-150 + 50 * i)
        q = Vector((math.sin(a) * .185, .098, math.cos(a) * .200))
        h.add(vm.ellipsoid(.034 + .010 * (i % 2), .012, .030, 8, 5), INK, tr(*q))
    h.add(vm.tube([(.0, .150, .155), (.050, .215, .100), (.070, .262, .020), (.040, .285, -.050), (.010, .270, -.070), (.015, .245, -.050)], .02, 7, [.026, .024, .020, .015, .011, .006]), lambda c: sig.mix(INK, INK_LIT, smoothstep(.15, .28, c.y)))
    cape(s, 2)


def cape(s, form):
    c = sig.Cape(s, "_mantle", "_mantle_low", y=.715, long=1.42, w0=.20, w1=.45, z0=-.185, z1=-.42, folds=3, deep=.018, hem=lambda u: .06 + .05 * math.sin(u * 9) if form == 2 else .10 * u * u)
    if form == 2:
        def old(co):
            # Torn, yellowed paper; the ink soaks up from the hem.
            y = co.y + .06 * math.sin(co.x * 17) + .03 * math.sin(co.x * 43)
            return sig.mix(sig.mix("DDBF7C", "F7EAC2", smoothstep(-.6, .2, co.y)), INK, smoothstep(-.48, -.60, y + 0))
        c.cloth(old, INK, None, 26, 14)
        # A coast, a route in dashes, a sea monster and a rose in the corner.
        coast = [(-.86, .16), (-.55, .20), (-.40, .15), (-.10, .23), (.05, .18), (.28, .27), (.50, .22), (.86, .30)]
        c.line(coast, "1E2A6A", .012)
        for i in range(7):
            t = i / 6
            u0 = -.5 + .75 * t
            c.line([(u0, .30 + .24 * t + .05 * math.sin(t * 7)), (u0 + .06, .315 + .24 * t + .05 * math.sin((t + .08) * 7))], "2F4FA8", .013)
        hump = [(-.62 + .30 * i + .010 * j, .62 - .085 * math.sin(math.pi * j / 8)) for i in range(0) for j in range(9)]
        for i in range(3):
            c.line([(-.60 + .34 * i + .30 * j / 8, .64 - (.10 - .02 * i) * math.sin(math.pi * j / 8)) for j in range(9)], INK, .026 - .005 * i)
        c.line([(.46, .64), (.52, .54), (.62, .50), (.74, .52)], INK, .022)
        rose(c.pen, c.spot(-.42, .42, .008), .095, "1E2A6A", "2F4FA8", 8)
        c.strip(.74, "team", .034, .90)
    else:
        c.v = c.v[:7] + (.010,)
        c.cloth(sig.fade("1B5A9C", "123C72", -.65, .10), SEA_DEEP, GOLD, 24, 14)
        for t in (.22, .42, .62):
            c.line([(u / 8, t + .02 * (u / 8) ** 2) for u in range(-7, 8)], "8FD0FF", .005)
        for u in (-.5, 0, .5):
            c.line([(u, t / 8) for t in range(1, 8)], "8FD0FF", .005)
        # The continents: parchment, with surf along the coast.
        for u, t, r, seed in ((-.05, .24, .150, 2), (-.44, .52, .150, 5), (.40, .56, .200, 9), (-.10, .79, .120, 4), (.62, .27, .060, 7), (-.66, .28, .050, 3), (.02, .47, .045, 6), (-.62, .80, .055, 8)):
            continent(c, u, t, r, seed)
        # Mountains stand up out of it.
        for u, t in ((-.05, .22), (.07, .25), (-.12, .27), (-.42, .50), (-.52, .54), (.36, .54), (.46, .57), (.42, .63)):
            m = c.spot(u, t, .010)
            peak(c.pen, m @ rot(x=90), .040, .050)
        c.strip(.905, "team", .036, .90)


def continent(c, u, t, r, seed):
    """Land on the cape: a coast that wanders round (u, t), laid on the cloth."""
    half = lerp(c.v[2], c.v[3], t ** .7)
    pts = []
    for i in range(22):
        a = 2 * math.pi * i / 22
        q = r * (.72 + .22 * math.sin(2 * a + seed * 1.9) + .14 * math.sin(3 * a + seed * 4.1) + .08 * math.sin(7 * a + seed))
        pts.append((max(-.90, min(.90, u + math.sin(a) * q / half)), max(.06, min(.86, t - math.cos(a) * q * .92 / c.v[1]))))
    bm = vm.bmesh.new()
    rings = [[bm.verts.new(c.at(lerp(u, x, f), lerp(t, y, f), .013)) for x, y in pts] for f in (1.0, .76, .52, .26)]
    top = bm.verts.new(c.at(u, t, .013))
    for i in range(22):
        j = (i + 1) % 22
        for a, d in zip(rings, rings[1:]):
            bm.faces.new((a[i], a[j], d[j], d[i]))
        bm.faces.new((rings[-1][i], rings[-1][j], top))
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(f.normal.z for f in bm.faces) > 0:
        vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)
    c.pen.add(bm, lambda co: sig.mix(LAND, LAND_LOW, .75 * (.5 + .5 * math.sin(co[0] * 31 + co[1] * 23 + seed))))
    c.s.b.pieces[-1]["keep"] = True
    c.line(pts + pts[:1], "BFE6FF", .008, .014, .005)


def peak(pen, m, r, h, n=6):
    """A mountain with snow on it."""
    pen.add(vm.lathe([(r, 0), (r * .62, h * .45), (r * .30, h * .74)], n, True, False), sig.fade("A8803C", "D8B870", 0, h * .7), m, flat=True)
    pen.add(vm.lathe([(r * .33, h * .70), (r * .14, h * .90), (.0005, h)], n, False, False), "FFFFFF", m, flat=True)


def rose(pen, m, r, dark, light, points=16):
    """A compass rose facing +Z: long points and short ones, half dark, half light."""
    for i in range(points):
        ln = r * (1.0 if i % 4 == 0 else (.74 if i % 2 == 0 else .52)) if points == 16 else r * (1.0 if i % 2 == 0 else .62)
        q = m @ rot(z=360 / points * i)
        w = ln * (.15 if points == 16 else .17)
        for e, c in ((-1, dark), (1, light)):
            pen.add(k.plate([(0, 0), (w * e, ln * .26), (0, ln)][::-e], .010, .002), c, q, flat=True)


# ------------------------------------------------------------------ the giant

def giant(s):
    # Mountain ranges on the shoulders, a crown of peaks.
    pen = s.on("torso")
    for e in (-1, 1):
        for x, z, r, h in ((.235, .0, .075, .150), (.190, .065, .055, .105), (.200, -.070, .058, .115), (.285, .055, .045, .080), (.290, -.050, .045, .085)):
            peak(pen, tr(x * e, .735 - .55 * (x - .19), z) @ rot(z=-16 * e), r, h)
    h = s.on("head")
    dome = vm.lathe([(.158, .070), (.152, .130), (.122, .178), (.070, .206), (0, .214)], 26, False, False)
    h.add(dome, lambda co: world(Vector((co.x, co.y + 1.75, co.z)), size=7.5, seed=8), vm.scl(1, 1, 1.05))
    h.add(vm.torus(.162, .010, 26, 5), GOLD, tr(0, .078, 0) @ vm.scl(1, 1, 1.05))
    for i in range(9):
        a = -100 + 25 * i
        big = 1.25 - .10 * abs(i - 4)
        peak(h, rot(y=a) @ tr(0, .108, .140) @ rot(x=16), .036 * big, .100 * big, 5)
    # A gold sun with a north star on the chest, a belt of light under it.
    p, n = me.BODY.around(0, .560, .030)
    m = k.place(p, n)
    pen.add(vm.moved(vm.cylinder(.090, .090, .014, 24), rot(x=90)), SEA_DEEP, m @ tr(0, 0, -.008))
    pen.add(vm.moved(vm.torus(.090, .010, 26, 5), rot(x=90)), GOLD, m)
    rose(pen, m @ tr(0, 0, .010), .082, "C08A30m", "FFF0C0", 8)
    pen.add(vm.ellipsoid(.016, .016, .012, 10, 6), LAMP, m @ tr(0, 0, .020))
    pen.add(vm.band(.075, .125, .212, .158, 2.5, .014, 28), GOLD)
    # The rose behind the head.
    r = s.on("_rose")
    rose(r, tr(0, 0, 0), .400, "C08A30m", "FFF0C0")
    r.add(sig.hoop(.235, .014, .018, 32), GOLD)
    r.add(sig.hoop(.258, .010, .020, 32), "team")
    for i in range(16):
        r.add(k.bar(.008, .030, .010), LAMP, rot(z=22.5 * i + 11.25) @ tr(0, .288, 0), flat=True)
    # Ships on the equator, and the last sea serpent, gold on the back.
    g = s.on("_grid")
    for i in range(3):
        ship(g, rot(y=120 * i + 55) @ tr(0, .016, .50) @ rot(y=90))
    serpent(s, .56, .040, ("0E4A6E", "3FB6C8"), "F3E3B4", LAMP, "F0B840", 250.0, -.02)
    cape(s, 3)


def ship(pen, m):
    """A galleon the length of a hand."""
    hull = vm.loft([(0, .010, .046, 2.0), (.018, .020, .062, 2.2), (.036, .024, .074, 2.4)], 10, cap0=.3, cap1=.2)
    pen.add(hull, sig.fade("5A3418", "A8703A", 0, .036), m)
    pen.add(k.block(.040, .024, .030, .003), "A8703A", m @ tr(0, .046, -.052), flat=True)
    for z, h in ((.028, .085), (-.014, .115), (-.050, .080)):
        pen.add(vm.cylinder(.0032, .0028, h, 5), "5A3418n", m @ tr(0, .034, z))
        a, c = k.shell([[Vector((x * .5, y, .012 * math.cos(x * 40))) for y in (.0, h * .30, h * .60)] for x in (-.062, -.031, 0, .031, .062)], .003)
        pen.add(vm.merge(a, c), "FFF6DC", m @ tr(0, .034 + h * .28, z + .004))
    pen.add(k.bar(.003, .012, .026), "team", m @ tr(0, .156, -.026), flat=True)
