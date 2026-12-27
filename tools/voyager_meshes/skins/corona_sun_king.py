"""Sun Eater (Flagship): Corona, crowned, on her way from a sun to a black hole.

Yellow Sun: white coat, gold mantle, a neat ring of gold rays behind the hood.
Red Giant: the coat reddens and cracks, the crown doubles, both shoulders open
like craters and burn. Black Hole: the hood is empty, her head is the hole (a
shader the model draws, entities/models/skins/corona_sun_king.gd), the crown
has broken up and circles it, and a second ring turns round her waist.
Fire, on the shoulders and along the cape's hem, is in visuals/skins/corona_sun_king.gd.
"""

import math

import vm
from skinkit import Skin, Swap
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import corona as c
from voyagers import o6kit as k

INK = "rgb:FFFFFF+ink"
PLAIN = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"
flat = c.flat

# What each paint of the default body becomes, form by form.
SWAP = {
    c.WHEAT: ("FFF6E2", "D2381C", "2A1D3C"), c.WHEAT_DK: ("FFC566", "F58A24", "C4681E"),
    c.CHAR: ("FFF2DA", "4A171A", "1C1328"), c.CHAR_DK: ("F2B45C", "260B10", "0D0814"), c.SOOT: ("2A1814", "160709", "07050E"),
    c.CREAM: ("FFF0CC", "FFD9A0", "E8C9A0"), c.SAFFRON: ("F2701E", "FF9A30", "E88A2C"),
    c.BRASS: ("FFB836", "FFB23A", "F0A646"), c.COPPER: ("E89038", "D8611E", "C06A2A"), c.IRON: ("D9A548", "4A1C1C", "2E2140"),
    c.LEATHER: ("E0A24A", "3E1518", "191122"), c.LEATHER_DK: ("9A5A1C", "2A0D10", "0F0B1E"),
    c.GLOVE: ("F7DFB0", "5A1E1C", "241930"), c.WRAP: ("FFF0CC", "E8A060", "C89A60"),
}
GOLD = ("FFB836", "FFB23A", "F0A646")
GOLD_DK = ("C98420", "8E2A14", "6A3A1E")


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({a: to[form - 1] for a, to in SWAP.items()})
    s.body(drop=["filters", "logbook"], change=lambda p: not plain_mantle(p) and not covered(p))
    f = form - 1
    cape(s, f)
    crown(s, f)
    for side in (1, -1):
        shoulder(s, f, side)
    brooch(s, f)
    stole(s, f)
    if form == 2:
        cracks(s)
    if form == 3:
        hole(s)
        # Team light on both sleeves: the glow round his head outshines his belt.
        for name in ("arm_l", "arm_r"):
            s.band(name, (0, -.150, 0), .125, thick=.020)


def bounds(p):
    q = [p["local"] @ v.co for v in p["bm"].verts]
    return Vector([min(v[i] for v in q) for i in range(3)]), Vector([max(v[i] for v in q) for i in range(3)])


def plain_mantle(p):
    """The brooch, back sun and short seams of the default mantle, which this one replaces."""
    if "mantle" not in p["by"] or len(p["bm"].verts) > 130:
        return False
    lo, hi = bounds(p)
    mid = (lo + hi) / 2
    if mid.z < -.16 and abs(mid.x) < .13:
        return True
    if hi.x - lo.x < .06 and abs(mid.x) > .10:
        return True
    return mid.z > .15 and abs(mid.x) < .075 and mid.y > .59 and hi.y - lo.y < .12


def covered(p):
    """The coat's buttons, seams and hem loops: under the stole and the cape, or replaced by them."""
    if "coat" not in p["by"]:
        return False
    lo, hi = bounds(p)
    size, mid = hi - lo, (lo + hi) / 2
    if max(size) < .03 or (size.y > .2 and max(size.x, size.z) < .06):
        return True
    return p["node"] == "hips" and mid.y < -.6 and max(size.x, size.z) < .2


# ------------------------------------------------------------------ the cape
CAPE = Vector((0, .735, -.15))      # its joint, in torso space
LONG = (1.36, 1.42, 1.42)
WIDE = (.47, .52, .54)
DROP = [(.735, -.150), (.66, -.212), (.55, -.246), (.40, -.258), (.20, -.268), (.0, -.310), (-.25, -.395), (-.50, -.500), (-.75, -.600)]


def back(y):
    """How far behind her the cape hangs at a height."""
    for (y0, z0), (y1, z1) in zip(DROP, DROP[1:]):
        if y >= y1:
            return lerp(z1, z0, (y - y1) / (y0 - y1))
    return DROP[-1][1]


def tongues(u, f):
    """The hem is burnt away in flame points: how far down it still reaches."""
    a = abs(math.sin(u * math.pi * 3.5 + .4)) ** .8
    b_ = .5 + .5 * math.cos(u * 17 + 1)
    return 1 - (.085 + .03 * f) * a - .035 * b_


def on_cape(u, t, f, lift=0.0):
    """A point of the cape in its own space (u -1..1 across, t 0..1 down)."""
    def at(u_, t_):
        t_ = max(t_, 0.0)
        y = CAPE.y - LONG[f] * t_
        w = lerp(.205, WIDE[f], t_ ** .75)
        # Pleats that open toward the hem, and the sides wrapping forward.
        z = back(y) + .055 * u_ * u_ * (1 + 1.4 * t_) - .030 * math.cos(u_ * 9.4) * smoothstep(.05, .75, t_)
        if t_ < .14:
            y += .035 * (1 - t_ / .14) * (1 - u_ * u_) - .030 * u_ * u_ * (1 - t_ / .14)
        return Vector((u_ * w, y, z)) - CAPE
    p = at(u, t)
    if not lift:
        return p
    t = max(t, .011)
    n = (at(u + .02, t) - at(u - .02, t)).cross(at(u, t + .01) - at(u, t - .01)).normalized()
    if n.z > 0:
        n = -n
    return p + n * lift


def cape_n(u, t, f):
    return (on_cape(u, t, f, .01) - on_cape(u, t, f)).normalized()


def cape(s, f):
    b = s.b
    w = vm.split(b.bone("_cape"), b.bone("_cape_low"), -.62, .5)
    pen = s.on("_cape", w)
    cloth = (("FFF6E2", "FFD069", "F27A1C", "3A140C"), ("8E1A1C", "C8381A", "FF9A2A", "1E080A"), ("1A1226", "2A1B38", "B4581C", "08050E"))[f]
    cols = [k.srgb(h) for h in cloth]
    start = (.66, .50, .70)[f]

    def paint(co):
        u = co[0] / max(lerp(.205, WIDE[f], min(max(-co[1] / LONG[f], 0), 1) ** .75), .01)
        t = min(max(-co[1] / LONG[f], 0), 1) / tongues(u, f)
        c_ = cols[0] + (cols[1] - cols[0]) * smoothstep(start - .12, start + .10, t)
        c_ = c_ + (cols[2] - c_) * smoothstep(start + .08, .93, t)
        return tuple(c_ + (cols[3] - c_) * smoothstep(.945, .995, t))
    nx, ny = 22, (0, .06, .15, .32, .50, .68, .82, .935, 1)
    rows = [[on_cape(i / nx * 2 - 1, t * tongues(i / nx * 2 - 1, f), f) for t in ny] for i in range(nx + 1)]
    pen(k.shell(rows, .012)[0], paint)
    lining = ("F2701E", "4A1216", "5A2A16")[f]
    pen(k.shell([[r[j] for j in (0, 2, 4, 6, 8)] for r in rows[::2]], .013)[1], k.fade(lining, cloth[3], -1.05, -.55, 1))
    # The ember line eating up the cloth, just above the char.
    line = [on_cape(i / 30 * 2 - 1, .955 * tongues(i / 30 * 2 - 1, f), f, .004) for i in range(31)]
    norm = [cape_n(i / 30 * 2 - 1, .93, f) for i in range(31)]
    pen(vm.ribbon(line, norm, .014, .008), ("FF9A2Cg", "FFB040g", "FF9A3Ag")[f])
    # A gold border down both sides and over the shoulders.
    gold = GOLD[f] + "m"
    for u in (-.955, .955):
        ts = [.02 + .80 * i / 6 for i in range(7)]
        pen(vm.ribbon([on_cape(u, t, f, .005) for t in ts], [cape_n(u, t, f) for t in ts], .026, .009, [.026] * 5 + [.018, .004]), gold)
    pen(vm.tube([on_cape(i / 12 * 2 - 1, .008, f, .004) for i in range(13)], .013, 4), gold)
    # Her team, right across the back.
    at = [-.80 + 1.6 * i / 14 for i in range(15)]
    pen(vm.ribbon([on_cape(u, .625, f, .012) for u in at], [cape_n(u, .625, f) for u in at], .036, .016), "team")
    emblem(pen, f)


def emblem(pen, f):
    """The sun sewn on the cape, as it is now: whole, swollen, eaten."""
    gold = GOLD[f]
    mid, half = .325, (.110, .140, .125)[f]

    def around(r, a, lift=.012):
        x, t = math.cos(a) * r, mid - math.sin(a) * r / LONG[f]
        u = x / lerp(.205, WIDE[f], t ** .75)
        return on_cape(u, t, f, lift), cape_n(u, t, f)

    def ring(r, w, color, seg=20, lift=.012):
        q = [around(r, 2 * math.pi * i / seg, lift) for i in range(seg + 1)]
        pen(vm.ribbon([p for p, _ in q], [n for _, n in q], w, .010), color)
    n = (12, 12, 10)[f]
    for i in range(n):
        a = 2 * math.pi * (i + .5) / n
        ln = ((.115, .070), (.130, .080), (.065, .040))[f][i % 2]
        bend = (0, .14, .28)[f]
        q = [around(half + .020 + ln * x, a + bend * x * x) for x in ((0, 1) if f == 0 else (0, .5, 1))]
        pen(vm.ribbon([p for p, _ in q], [m for _, m in q], .02, .010, [.046, .003] if f == 0 else [.042, .030, .003]), gold if i % 2 == 0 or f == 2 else ("F2701E", "FF8A2A", "")[f])

    def disc(r, color):
        import bmesh
        bm = bmesh.new()
        rings = [[bm.verts.new(around(r * q, 2 * math.pi * i / 16, .016)[0]) for i in range(16)] for q in (.02, .5, 1)]
        for a, b_ in zip(rings, rings[1:]):
            for i in range(16):
                bm.faces.new((a[i], a[(i + 1) % 16], b_[(i + 1) % 16], b_[i]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if sum((q.normal * q.calc_area() for q in bm.faces), Vector()).z > 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        pen(bm, color)
    if f == 0:
        disc(half, "FFB836")
        ring(half, .018, "F2701E", lift=.020)
    elif f == 1:
        disc(half * .70, "FFC45Ag")
        ring(half - .014, .046, "FF8A2A", lift=.018)
    else:
        ring(half, .022, gold)
        ring(half - .018, .010, "FFC070g")


# ------------------------------------------------------------------ the crown
def leaf(ln, w, bend=0.0, thick=.020, wave=0.0):
    """One ray standing on +Y: a blade with a ridge down both faces."""
    n, rows = 4, []
    for i in range(n + 1):
        t = i / n
        half = w * (1 - t) ** .8 * (.72 + .28 * math.sin(math.pi * min(t * 1.6, 1))) if i < n else .0012
        x = bend * t * t + wave * math.sin(t * math.pi * 2)
        rows.append([(x + half, t * ln, 0), (x, t * ln, thick * (1 - .8 * t)), (x - half, t * ln, 0), (x, t * ln, -thick * (1 - .8 * t))])
    import bmesh
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in r] for r in rows]
    for p, q in zip(vs, vs[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((p[i], p[j], q[j], q[i]))
    bm.faces.new(vs[0])
    bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def dart(ln, w, high=.010):
    """A small ray lying flat: one ridge, no back."""
    import bmesh
    bm = bmesh.new()
    a, b_, tip, top = [bm.verts.new(q) for q in ((-w, 0, 0), (w, 0, 0), (0, ln, 0), (0, ln * .12, high))]
    for q in ((a, tip, top), (tip, b_, top), (b_, a, top)):
        bm.faces.new(q)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.faces[:][0].normal.z < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def crown(s, f):
    pen = s.on("_crown")
    gold, dark = GOLD[f], GOLD_DK[f]

    def ray(i, n, r, bm, color, out=0.0, tip=0.0, off=0.0):
        a = -2 * math.pi * (i + off) / n
        pen(bm, color, rot(z=math.degrees(a)) @ tr(0, r + out, 0) @ rot(z=tip), flat=True)

    def hoop(r, w, d, color, a0=0.0, a1=360.0, seg=32):
        full = a1 - a0 >= 360
        n = max(4, int(seg * (a1 - a0) / 360))
        pts = [(r * math.sin(math.radians(lerp(a0, a1, i / n))), r * math.cos(math.radians(lerp(a0, a1, i / n))), 0) for i in range(n if full else n + 1)]
        pen(k.sweep(pts, (0, 0, 1), [(-d, -w), (d, -w), (d * 1.0, w * .4), (d * .45, w), (-d * .45, w), (-d, w * .4)], close=full), color)
    if f == 0:
        # A neat ring: two hoops, long rays and short flames between them.
        hoop(.208, .015, .013, gold)
        pen(k.sweep([(.188 * math.sin(math.radians(a)), .188 * math.cos(math.radians(a)), 0) for a in range(0, 360, 12)], (0, 0, 1), [(-.007, -.006), (.007, -.006), (0, .007)], close=True), "FFD070g")
        for i in range(12):
            ray(i, 12, .218, leaf(.135 if i % 3 else .175, .028, 0, .020), gold)
            ray(i, 12, .218, leaf(.072, .016, 0, .014), "F2701E", off=.5)
    elif f == 1:
        # Twice as large, and the metal has started to run like fire.
        hoop(.262, .020, .016, gold)
        pen(k.sweep([(.300 * math.sin(math.radians(a)), .300 * math.cos(math.radians(a)), 0) for a in range(0, 360, 12)], (0, 0, 1), [(-.009, -.009), (.009, -.009), (0, .010)], close=True), "FF9A2Cg")
        for i in range(14):
            big = i % 2 == 0
            ray(i, 14, .308, leaf(.250 if big else .165, .037 if big else .028, .050 if big else .034, .024, .012), gold if big else "D2381C", )
            ray(i, 14, .312, leaf(.105, .019, .022, .020), "FFB23Ag", off=.5)
    else:
        # In pieces: the hoop is four arcs and the rays drift off it, turned every way.
        for a0, a1, r in ((8, 74, .330), (96, 150, .345), (172, 246, .325), (268, 338, .340)):
            hoop(r, .012, .012, gold, a0, a1, 44)
        for i, (out, tip, ln) in enumerate(((.05, 8, .15), (.085, -24, .10), (.035, 14, .13), (.10, 34, .09), (.055, -10, .15), (.09, 22, .10),
                                            (.04, -16, .13), (.075, 12, .15), (.11, -36, .09), (.05, 18, .12), (.08, -8, .14))):
            ray(i, 11, .345, leaf(ln, .024, .012), gold if i % 3 else dark, out, tip)
    if f < 2:
        # What holds it to her back.
        hold = s.on("torso")
        for x in (-.05, .05):
            hold(vm.tube([(x * .6, .60, -.225), (x, .72, -.225), (x * 1.5, .80, -.232), (x * 2.2, .86, -.226)], .010, 5, [.012, .011, .010, .008]), dark)


# ------------------------------------------------------------------ shoulders
def shoulder(s, f, side):
    pen = s.on("torso")
    gold, dark = GOLD[f], GOLD_DK[f]
    grow = (.92, 1.10, 1.0)[f]
    put = scl(side, 1, 1) @ tr(.262 + .010 * f, .640, 0) @ rot(z=-12) @ scl(grow, grow, grow)
    body = (("FFB62E", "F08A1E"), ("9E2A18", "5A1A1A"), ("3A2A50", "1A1226"))[f]
    trim = ("FFF6E2", gold, gold)[f]
    # Three lames, one under the other, each cut in flame points.
    for i, (r, top, low, reach) in enumerate(((.178, 40, -34, 118), (.166, 66, 2, 122), (.150, 90 if f == 0 else 74, 32, 126))):
        cols, rows, edge = 14, [], []
        for q in range(cols + 1):
            y = lerp(-reach, reach, q / cols)
            point = abs(math.sin(math.radians(y) * 2.05 + math.pi / 2)) ** 1.3
            foot = low + 15 - (24 - 3 * i) * point
            col = []
            for j in range(3):
                p = math.radians(lerp(top, foot, j / 2))
                yy = math.radians(y)
                bulge = 1 + .05 * j / 2
                col.append((math.cos(p) * math.cos(yy) * r * 1.02 * bulge, math.sin(p) * r * .92, math.cos(p) * math.sin(yy) * r * bulge))
            rows.append(col)
            edge.append(Vector(col[-1]) * 1.006)
        out, _ = k.shell(rows, .010)
        pen(out, k.fade(body[1], body[0], low / 90 * r, top / 90 * r, 1), put)
        pen(vm.tube(edge, .0085, 4), trim, put)
    # Its crest: a sun coming up over the shoulder, a crater with fire in it, a shoulder coming apart.
    if f == 0:
        # A white boss on top.
        top = put @ tr(.030, .150, 0) @ rot(z=-10)
        pen(vm.lathe([(.058, -.006), (.050, .012), (.024, .020), (.0, .022)], 14, False, False), "FFF6E2", top)
    elif f == 1:
        pen(vm.lathe([(.070, .098), (.086, .128), (.078, .142), (.060, .132), (.046, .104)], 12, False, False), dark, put, flat=True)
        pen(vm.lathe([(.0, .108), (.052, .112)], 12, False, False), "FFC45Ag", put)
        for i in range(6):
            a = 60 * i + 12
            pen(leaf(.078 if i % 2 else .055, .026, .012, .016), "9E2A18" if i % 2 else gold, put @ rot(y=a) @ tr(0, .118, .078) @ rot(x=26), flat=True)
        for a in (-50, 4, 58):
            pts, nrm = [], []
            for j, p in enumerate((62, 44, 26, 8)):
                yy, pp = math.radians(a + (9 if j % 2 else -5)), math.radians(p)
                d = Vector((math.cos(pp) * math.cos(yy) * 1.02, math.sin(pp) * .92, math.cos(pp) * math.sin(yy)))
                pts.append(d * .190)
                nrm.append(d)
            pen(vm.ribbon(pts, nrm, .01, .012, [.014, .010, .012, .002]), "FF8A24g", put)
    else:
        # Splinters lift off and lean toward the hole.
        for i, (x, y, z, ln, tip) in enumerate(((.060, .150, .050, .085, 32), (.010, .185, -.030, .105, 24), (-.050, .215, .030, .080, 38), (.085, .135, -.070, .070, 40),
                                                (-.020, .255, -.050, .055, 52))):
            pen(leaf(ln, .026, .010, .013), "4A3568" if i % 2 else gold, put @ tr(x, y, z) @ rot(z=tip, y=40 * i), flat=True)
        pen(vm.lathe([(.0, .126), (.040, .124), (.052, .112)], 10, False, False), "FF9A3Ag", put)


# ------------------------------------------------------------------ front
def brooch(s, f):
    """The sun at her throat, larger each time; in the end a hole with a rim."""
    pen = s.on("torso")
    gold = GOLD[f]
    size = (1.05, 1.28, 1.15)[f]
    p, n = c.mantle_pt(0, .56, .014)
    m = k.place(p, (0, .26, 1)) @ scl(size, size, size)
    pen(vm.lathe([(.052, -.010), (.054, .006), (.044, .016), (.034, .012)], 16, False, False), gold, m @ rot(x=90))
    if f < 2:
        pen(vm.ellipsoid(.039, .020, .039, 12, 5), "tint", m @ tr(0, 0, .010) @ rot(x=90))
    else:
        pen(vm.ellipsoid(.034, .020, .034, 14, 6), "050309n", m @ tr(0, 0, .012) @ rot(x=90))
        pen(vm.torus(.037, .005, 22, 5), "tint", m @ tr(0, 0, .014) @ rot(x=90))
    for i in range(8):
        big = i % 2 == 0
        pen(dart(.100 if big else .066, .023 if big else .019, .014), gold if big or f else "F2701E", m @ rot(z=45 * i) @ tr(0, .046, 0), flat=True)


def skirt_rule(s):
    """The weights of the coat's skirt (voyagers/corona.py)."""
    b = s.b
    hips, torso, flare = b.bone("hips"), b.bone("torso"), b.bone("_coat")
    thighs = [b.leg(q, c.KNEE, c.ANKLE)[0] for q in ("leg_l", "leg_r")]

    def rule(co):
        up = smoothstep(.0, .28, co[1])
        low = (1 - up) * smoothstep(.19, -.32, co[1])
        a = abs(math.atan2(co[0], co[2]))
        knee = .5 * low * smoothstep(.02, -.40, co[1]) * smoothstep(1.35, .55, a)
        out = {torso: up, flare: low - knee, hips: 1 - up - low, thighs[co[0] < 0]: knee}
        return {q: x for q, x in sorted(out.items(), key=lambda q: -q[1]) if x > 0}
    return rule


def stole(s, f):
    """Two long panels down the front of the coat, a sun near the end of each."""
    pen = s.on("hips", skirt_rule(s))
    gold = GOLD[f]
    face, foot = (("FFB43A", "F2701E"), ("43161A", "8E2A14"), ("150E1E", "8A4218"))[f]
    ys = (.235, .10, -.06, -.28, -.50)
    for side in (1, -1):
        def at(u, y, lift):
            base = c.edge_deg(y) + 7
            half = .064 / max(c.skirt_r(y)[0], .1)
            return c.skirt_pt(side * (base + math.degrees(half) * (1 + u)), y, lift)
        rows = [[at(u, y - (.075 * (1 - abs(u)) if j == len(ys) - 1 else 0), .010)[0] for j, y in enumerate(ys)] for u in (-1, 0, 1)]
        pen(k.shell(rows, .010)[0], k.fade(foot, face, -.52, -.10, 1))
        edge = rows[0] + [r[-1] for r in rows[1:-1]] + rows[-1][::-1]
        pen(vm.tube(edge, .0075, 4), ("FFF6E2", gold, gold)[f])
        p, n = at(0, -.40, .014)
        m = k.place(p, n)
        pen(vm.lathe([(.028, -.004), (.026, .006), (.0, .011)], 10, False, False), gold if f else "FFF6E2", m @ rot(x=90))
        for i in range(8):
            pen(dart(.040 if i % 2 else .028, .011, .007), gold if f else "FFF6E2", m @ rot(z=45 * i) @ tr(0, .025, 0), flat=True)


def cracks(s):
    """Red Giant: light shows through the coat where it has split, from the hem up."""
    pen = s.on("hips", skirt_rule(s))
    for i, (d, top) in enumerate(((62, -.22), (92, -.34), (118, -.18), (-58, -.30), (-88, -.20), (-120, -.32), (150, -.36), (-150, -.24))):
        pts, nrm, n = [], [], 7
        for j in range(n):
            t = j / (n - 1)
            p, q = c.skirt_pt(d + (4.5 if j % 2 else -3.5) * (1 - t * .6), lerp(-.60, top, t), .004)
            pts.append(p)
            nrm.append(q)
        pen(vm.ribbon(pts, nrm, .01, .007, [.004, .013, .010, .012, .008, .007, .001]), "FF9A2Cg")


def hole(s):
    """Black Hole: an empty collar standing open, and the hole over it."""
    b = s.b
    b.keep_part(b.path("_ring_a") + "/0")
    b.keep_part(b.path("_ring_b") + "/0")
    # The dark ball inside the light, for the shadow it throws.
    s.on("_ring_a")(vm.ellipsoid(.125, .125, .125, 16, 10), "020103n", ao=False)
    pen = s.on("torso")
    rows, cols = [], 22
    for i in range(cols + 1):
        d = lerp(32, 328, i / cols)
        a = math.radians(d)
        behind = (1 - math.cos(a)) / 2
        side = max(0, 1 - abs(behind - .42) / .42)
        point = abs(math.cos(math.radians(d * 4.5))) ** 1.5 * (1 - .7 * behind)
        rows.append([(lerp(.150, .232, t ** 1.3) * math.sin(a), .770 + (.055 - .025 * behind + .085 * side + .040 * point) * t, lerp(.140, .212, t ** 1.3) * math.cos(a) - .02 * t) for t in (0, .35, .7, 1)])
    out, inside = k.shell(rows, .010)
    pen(out, k.fade("0D0814", "3A2A50", .77, .93, 1))
    pen(inside, k.fade("0A0610", "C0661E", .76, .94, 1))
    pen(vm.tube([Vector(r[-1]) for r in rows], .0075, 5), GOLD[2])
    for r in (rows[0], rows[-1]):
        pen(vm.tube([Vector(q) for q in r], .0070, 5), GOLD[2])
    # Light going down the neck.
    pen(vm.lathe([(.0, .775), (.080, .780), (.122, .800)], 16, False, False), "FF9A3Ag")
