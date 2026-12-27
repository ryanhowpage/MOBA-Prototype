"""Silent Film (Flagship): Hush, who never needed a line.

Form 1, The Actor: gray suit, bow tie, flat cap and a painted white face.
Form 2, The Reel: black bob and long strips of film wound round the arms and
body, their ends flying.
Form 3, The Projector: a tall black shadow with a projector for a head and the
white screen for a cloak.
"""

import math

import bmesh
import vm
from skinkit import Skin, Swap
from skins import _looking_glass as g
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

WHITE, BLACK = "F6F4EE", "17161A"
LOOKS = {
    1: dict(main="A3A2A8", second="7E7D83", dark="2C2B30", metal="C9C7C2", light="C4C2BE", leg="6E6D74", stripe="8E8D94"),
    2: dict(main="85848A", second="6A696F", dark="2A292E", metal="D8D6D0", light="A9A7A3", leg="5E5D64", stripe="7A7980"),
    3: dict(main="26252B", second="1E1D22", dark=BLACK, metal="B4B2AE", light="8E8C8A", leg="1E1D22", stripe="2E2D34"),
}
OFF = list(range(1, 13)) + [19] + list(range(21, 31)) + [37, 41, 42, 43, 44, 45, 46, 47, 48, 49] + list(range(53, 78)) + [79, 85, 87, 91, 100, 106, 108, 112] + list(range(81, 85)) + list(range(102, 106)) + ["radio", "scarf", "tails", "head", "cup", "cord", "image"]


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({})
    c = LOOKS[form]
    shoes = {i: BLACK for i in (13, 15, 17, 18, 31, 33, 35, 36)} | {i: (WHITE if form < 3 else "3A393F") for i in (14, 16, 32, 34)}
    hands = {i: {1: "3A393F", 2: WHITE, 3: WHITE}[form] for i in (88, 90, 109, 111)} | {i: {1: WHITE, 2: "C4C2BE", 3: "C4C2BE"}[form] for i in (89, 110)}
    knives = {i: "2C2B30" for i in (92, 113)}
    change = g.repaint(c["main"], c["second"], c["dark"], c["metal"], c["light"], special=shoes | hands | knives | {0: c["leg"], 20: c["leg"], 40: c["dark"], 80: c["main"], 101: c["main"]})

    def suit(p):
        if change(p) is False:
            return False
        if p["i"] in (0, 20):       # trousers, wider than the leg in them, with a stripe
            p["bm"].normal_update()
            for v in p["bm"].verts:
                v.co += v.normal * .020 * smoothstep(-.70, -.60, v.co.y)
            a, z = g.rgb(c["leg"]), g.rgb(c["stripe"])
            p["color"] = lambda co: z if abs(math.sin(math.atan2(co.x, co.z - .05) * 5)) < .30 else a
        return True
    s.body(drop=OFF, change=suit)
    shirt(s, c, form)
    coat(s, c, form)
    if form < 3:
        face(s, form)
    if form == 1:
        cap(s)
    if form == 2:
        reel(s)
    if form == 3:
        projector(s)
        screen(s)
    ghost(s, form)


# ------------------------------------------------------------------ the suit

def front(u, v, w0, w1, y0, y1, lift=0.0):
    """A place on the chest: u across (-1 to 1), v down from y0 to y1."""
    x = u * lerp(w0, w1, v)
    y = lerp(y0, y1, v)
    return Vector((x, y, .118 + .030 * math.exp(-((y - .42) / .16) ** 2) - 1.9 * x * x + lift))


def shirt(s, c, form):
    t = s.on("torso")
    out, _ = g.sheet(lambda u, v: front(1 - 2 * u, v, .085, .018, .60, .27, .010), 6, 7, .012)
    g.put(t, out, "FFFFFF" if form < 3 else "E9E7E1", "rgb:FFFFFF+ink")
    for q in (-1, 1):       # lapels, notched
        o = [(.018, .27), (.060, .33), (.118, .47), (.105, .505), (.135, .53), (.110, .60), (.075, .61)]
        pts = [front(x / .1 * q, 0, .1, .1, y, y, .026) for x, y in o]
        mid = front(.045 / .1 * q, 0, .1, .1, .45, .45, .032)
        bm = bmesh.new()
        vs, m = [bm.verts.new(p) for p in pts], bm.verts.new(mid)
        lo, ml = [bm.verts.new(p - Vector((0, 0, .022))) for p in pts], bm.verts.new(mid - Vector((0, 0, .022)))
        for i in range(len(vs)):
            j = (i + 1) % len(vs)
            bm.faces.new((vs[i], vs[j], m))
            bm.faces.new((lo[j], lo[i], ml))
            bm.faces.new((vs[j], vs[i], lo[i], lo[j]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        t.add(bm, {1: "5A595F", 2: "2C2B30", 3: "0F0E12"}[form])
        # Bow tie.
        w = tr(q * .036, .575, .152)
        t.add(vm.moved(vm.slab([(-.030 * q, -.010), (.034 * q, -.032), (.034 * q, .032), (-.030 * q, .010)][:: q], .022, .005, 1), w), BLACK if form < 3 else WHITE)
        # Sleeve caps and cuffs.
        arm = s.on("arm_l" if q > 0 else "arm_r")
        arm.add(vm.moved(vm.ellipsoid(.074, .062, .080, 14, 8), tr(.012 * q, .012, 0)), c["main"])
        arm.add(vm.moved(vm.cylinder(.057, .054, .040, 14, .006), tr(0, -.40, 0)), WHITE)
        arm.add(vm.moved(vm.cylinder(.061, .061, .10, 14, .006), tr(0, -.33, 0)), c["main"])
    t.add(vm.moved(vm.ellipsoid(.015, .017, .014, 8, 6), tr(0, .575, .160)), BLACK if form < 3 else WHITE)
    for y in (.50, .43, .36):
        t.add(vm.moved(vm.ellipsoid(.008, .008, .006, 6, 4), tr(*front(0, 0, .1, .1, y, y, .026))), BLACK + "n")
    # Collar points round the neck.
    t.add(vm.moved(vm.band(.555, .625, .092, .088, thick=.014, segs=18), tr(0, 0, .02)), WHITE)
    s.light("torso", (0, .40, -.128), .13)
    if form == 1:       # a white handkerchief and a watch chain
        t.add(vm.moved(vm.slab([(-.022, 0), (.022, 0), (.026, .030), (.008, .018), (-.004, .040), (-.018, .020)], .010, .002, 1), tr(*front(1, 0, .098, .1, .44, .44, .006)) @ rot(0, 20, 8)), WHITE)
        t.add(vm.tube([front(x, 0, .1, .1, y, y, .018) for x, y in ((-.1, .28), (-.4, .245), (-.8, .27))], .004, 4), "E4E2DCm")


def coat(s, c, form):
    """The jacket's skirts: short, then a tail coat to the ankle."""
    low = {1: -.20, 2: -.24, 3: -.66}[form]
    pen = s.on("hips", g.gown_rule(s.b, .04, low, .8, sides=("_coat_l", "_coat_r")))
    skirt = g.Gown([(.20, .158, .130), (.08, .185, .155), (lerp(.08, low, .5), .205, .185), (low, .235 if form < 3 else .270, .215 if form < 3 else .30)], folds=6, deep=.03 if form < 3 else .06)
    hem = {1: None, 2: None, 3: lambda u: 1 - .16 * abs(math.sin(u * math.pi * 7)) ** 3}[form]
    for a0, a1 in ((14, 178), (182, 346)) if form < 3 else ((34, 178), (182, 326)):
        out, lin = skirt.cloth(a0, a1, cols=16, rows=4 if form < 3 else 7, hem=hem)
        g.put(pen, out, g.fade(c["second"], c["main"], low, .1) if form < 3 else g.fade("3E3D46", "1E1D22", low, .1), "rgb:FFFFFF+ink")
        g.put(pen, lin, "3A393F" if form < 3 else "C4C2BE")
        t0 = .70 if form < 3 else .84
        pen.add(skirt.strip(t0, t0 + (.16 if form < 3 else .05), a0 + 1, a1 - 1), "team")


# ------------------------------------------------------------------ the painted face

def face(s, form):
    pen = s.on("head")
    r = (.128, .152, .142)

    def on(yaw, pitch, lift=0.0):
        a, p = math.radians(yaw), math.radians(pitch)
        chin = 1 - .26 * smoothstep(-8, -62, pitch)
        return Vector(((r[0] + lift) * math.sin(a) * math.cos(p) * chin, (r[1] + lift) * math.sin(p) - .002, (r[2] + lift) * math.cos(a) * math.cos(p)))
    # The sealed helm: dark hair, close to the head, under the white mask.
    pen.add(vm.moved(vm.ellipsoid(.130, .150, .140, 20, 12), tr(0, .004, -.012)), "2A292E")
    pen.add(vm.moved(vm.cylinder(.070, .062, .10, 14), tr(0, -.195, -.01)), "2A292E")
    out, lin = g.sheet(lambda u, v: on(lerp(76, -76, u), lerp(60, -66, v), .004), 14, 12, .014)
    g.put(pen, out, g.fade("DEDCD6", "FFFFFF", -.16, -.02), "rgb:FFFFFF+bright+ink")
    g.put(pen, lin, "1E1D22")
    for q in (-1, 1):
        # Eyes painted black, with a tear line or star points.
        eye = [on(q * (28 + 11 * math.cos(a)), 6 + 8 * math.sin(a), .008) for a in [i * math.pi / 5 for i in range(10)]]
        bm = bmesh.new()
        vs = [bm.verts.new(p) for p in eye]
        mid = bm.verts.new(on(q * 28, 6, .012))
        for i in range(10):
            bm.faces.new((vs[i], vs[(i + 1) % 10], mid) if q < 0 else (vs[(i + 1) % 10], vs[i], mid))
        bm.normal_update()
        pen.add(bm, "1B1A1Fn")
        pen.add(vm.moved(vm.ellipsoid(.012, .012, .006, 8, 4), tr(*on(q * 27, 7, .013))), "FFFFFFg")
        for y0, y1 in ((17, 30), (-4, -26)):
            pen.add(vm.tube([on(q * 28, lerp(y0, y1, i / 3), .006) for i in range(4)], .005, 4, [.007, .006, .004, .001]), "1B1A1Fn")
        pen.add(vm.tube([on(q * a, 30 + p, .006) for a, p in ((14, 5), (24, 6), (36, 1), (44, -5))], .007, 5, [.004, .008, .007, .002]), "1B1A1Fn")
        pen.add(vm.moved(vm.ellipsoid(.020, .020, .005, 10, 4), tr(*on(q * 40, -20, .001)) @ rot(0, q * 40, 0)), "C9C6C2n")
    pen.add(vm.tube([on(a, -36 + p, .006) for a, p in ((-13, 1), (-6, 3), (0, 1), (6, 3), (13, 1))], .007, 5, [.002, .008, .007, .008, .002]), "2C2B30n")
    pen.add(vm.tube([on(a, -41, .006) for a in (-8, 0, 8)], .006, 4, [.002, .007, .002]), "2C2B30n")
    if form == 2:       # the bob, and film for a headband
        hair = lambda q: (lambda u, v: Vector((q * math.sin(math.radians(lerp(38, 176, u))) * (.150 + .018 * v) * math.sin(math.radians(min(90, 14 + 100 * v))), .158 - .30 * v ** 1.15 - (.03 * (1 - u) * v), math.cos(math.radians(lerp(38, 176, u))) * (.158 + .012 * v) * math.sin(math.radians(min(90, 14 + 100 * v))) - .006)))
        for q in (-1, 1):
            o, li = g.sheet(hair(q), 10, 7, .018)
            g.put(pen, o, g.fade("1B1A1F", "3A393F", -.12, .15), "rgb:FFFFFF+ink")
            g.put(pen, li, "1B1A1F")
        band = [(math.sin(a) * .172, .070 + .022 * math.cos(a), math.cos(a) * .178 - .004) for a in [2 * math.pi * i / 24 for i in range(25)]]
        film(pen, band, [Vector((p[0], 0, p[2])).normalized() for p in band], .050)
        pen.add(vm.moved(vm.torus(.171, .008, 26, 5), tr(0, .122, -.006) @ rot(7, 0, 0) @ vm.scl(.90, 1, .90)), "team")
        pen.add(vm.moved(vm.ellipsoid(.146, .150, .152, 18, 10), tr(0, .022, -.012)), "2A292E")


def cap(s):
    pen = s.on("_cap", like="head")
    top = vm.lathe([(.150, .085), (.176, .100), (.190, .125), (.178, .150), (.120, .172), (.001, .180)], 24)
    top = vm.deform(top, lambda co: Vector((co.x, co.y - .10 * (co.z + .02) * (1 if co.y > .09 else 0) - .012, co.z * 1.10 - .012)))
    tweed = lambda co: g.mix("7E7D83", "A6A4A6", .5 + .5 * math.sin(co.x * 90) * math.sin(co.z * 90))
    g.put(pen, top, tweed, "rgb:FFFFFF+ink")
    peak = [(.145 * math.sin(math.radians(a)), .145 * math.cos(math.radians(a))) for a in range(-62, 63, 12)] + [(.165 * math.sin(math.radians(a)), .145 * math.cos(math.radians(a)) + .075 * math.cos(math.radians(a * 1.35))) for a in range(58, -59, -12)]
    pen.add(vm.moved(vm.slab(peak[::-1], .016, .004, 1), tr(0, .078, .010) @ rot(90, 0, 0) @ rot(-10, 0, 0)), "5A595F")
    pen.add(vm.moved(vm.ellipsoid(.015, .010, .015, 8, 5), tr(0, .172, -.015)), "5A595F")
    pen.add(vm.moved(vm.torus(.157, .009, 26, 5), tr(0, .083, -.010) @ vm.scl(1, 1, 1.08)), "team")


# ------------------------------------------------------------------ film

TONES = ("E9E7E1", "A8A6A2", "CFCDC8", "7C7A78", "F6F4EE", "93918E")


def quads(rows):
    bm = bmesh.new()
    for q in rows:
        bm.faces.new([bm.verts.new(p) for p in q])
    bm.normal_update()
    return bm


def film(pen, points, normals, width, per=1.15, team=None):
    """A strip of film along `points`: dark, with gray pictures and white
    sprocket holes on both faces."""
    pts, nor = [Vector(p) for p in points], [Vector(n).normalized() for n in normals]
    pen.add(vm.ribbon(pts, nor, width, .007), "222126")
    dist = [0.0]
    for a, c in zip(pts, pts[1:]):
        dist.append(dist[-1] + (c - a).length)

    def at(d, across, lift):
        d = max(0, min(d, dist[-1] - 1e-6))
        i = max(j for j in range(len(dist) - 1) if dist[j] <= d)
        f = (d - dist[i]) / max(dist[i + 1] - dist[i], 1e-6)
        p, n = pts[i].lerp(pts[i + 1], f), nor[i].lerp(nor[i + 1], f).normalized()
        run = (pts[min(i + 1, len(pts) - 1)] - pts[i]).normalized()
        return p + run.cross(n).normalized() * across + n * lift
    step = width * per * .62
    n = int(dist[-1] / step)
    for lift in (.0090, -.0090):
        frames, holes = {}, []
        for i in range(n):
            d0, d1 = (i + .10) * step, (i + .90) * step
            w = width * .31
            q = [at(d0, -w, lift), at(d1, -w, lift), at(d1, w, lift), at(d0, w, lift)]
            frames.setdefault("team" if team and i in team else TONES[(i * 5 + (lift < 0)) % 6] + "n", []).append(q if lift < 0 else q[::-1])
            for e in (-1, 1):
                for h in (.25, .75):
                    a, b, c, o = (i + h - .11) * step, (i + h + .11) * step, e * width * .36, e * width * .44
                    lo, hi = min(c, o), max(c, o)
                    q = [at(a, lo, lift), at(b, lo, lift), at(b, hi, lift), at(a, hi, lift)]
                    holes.append(q if lift < 0 else q[::-1])
        for col, rows in frames.items():
            pen.add(quads(rows), col)
        pen.add(quads(holes), "FFFFFFn")


def reel(s):
    """Form 2: the strips round the arms and the body, and their loose ends."""
    for q, node in ((1, "l"), (-1, "r")):
        arm = s.on("arm_" + node)
        turns = [i / 26 for i in range(27)]
        pts = [Vector((q * (.082 + .012 * math.sin(t * 9)) * math.sin(t * math.pi * 5), .02 - .38 * t, .086 * math.cos(t * math.pi * 5))) for t in turns]
        film(arm, pts, [Vector((p.x, 0, p.z)) for p in pts], .092, team=(6,))
        # Off the elbow and away behind her, in two lengths.
        way = g.smooth([(.05, -.24, -.06), (.13, -.27, -.15), (.10, -.37, -.22), (.05, -.46, -.20), (.09, -.58, -.30), (.17, -.66, -.38), (.12, -.78, -.42)], 4)
        cut = 11
        for node_, part in (("_film_%s" % node, way[:cut + 1]), ("_film_%s_end" % node, way[cut:])):
            pen = s.on(node_, like="arm_" + node)
            line = [Vector((q * p.x, p.y, p.z)) for p in part]
            film(pen, line, [Vector((q * .35, .9, -.5))if i < 4 and node_[-1] != "d" else Vector((q * .5, .35, -.85)) for i in range(len(line))], .098, team=(2,))
    t = s.on("torso")
    pts = []
    for i in range(41):
        f = i / 40
        a = lerp(-40, 560, f)
        y = lerp(.50, .04, f)
        rx = .188 + .012 * math.cos((y - .45) * 9)
        pts.append(Vector((math.sin(math.radians(a)) * rx, y, math.cos(math.radians(a)) * (rx - .022))))
    film(t, pts, [Vector((p.x, 0, p.z)) for p in pts], .096, team=(6, 16))
    for q, node in ((1, "leg_l"), (-1, "leg_r")):
        leg = s.on(node)
        pts = [Vector((q * .092 * math.sin(t * math.pi * 3), -.42 - .24 * t, .085 - .05 * t + .092 * math.cos(t * math.pi * 3))) for t in [i / 14 for i in range(15)]]
        film(leg, pts, [Vector((p.x, 0, p.z - .06)) for p in pts], .072)


# ------------------------------------------------------------------ form 3

def projector(s):
    h = s.on("head")
    h.add(vm.moved(vm.cylinder(.062, .055, .11, 14), tr(0, -.20, -.01)), BLACK)
    h.add(vm.moved(vm.rbox(.215, .225, .30, .16, 3), tr(0, .005, -.02)), "26252B")
    for y in (.085, -.075):
        h.add(vm.moved(vm.rbox(.228, .018, .312, .3, 2), tr(0, y, -.02)), "8E8C8Am")
    for q in (-1, 1):       # vents, a round door and a crank
        for i in range(4):
            h.add(vm.moved(k.block(.008, .100, .014, .002), tr(q * .110, .005, -.130 + .030 * i)), "0F0E12")
        h.add(vm.moved(vm.cylinder(.050, .050, .014, 18, .004), tr(q * .110, .005, .045) @ rot(0, 0, 90) @ tr(0, -.008, 0)), "B4B2AEm")
        h.add(vm.moved(vm.cylinder(.030, .030, .018, 14), tr(q * .110, .005, .045) @ rot(0, 0, 90) @ tr(0, -.008, 0)), "team")
    h.add(vm.tube([(-.12, .005, .045), (-.150, .005, .045), (-.150, .065, .030), (-.180, .065, .030)], .008, 5), "B4B2AEm")
    h.add(vm.moved(k.block(.13, .035, .012, .003), tr(0, .02, -.176)), "team")
    p = s.on("_lens", like="head")
    p.add(vm.moved(vm.cylinder(.086, .080, .075, 20, .006), tr(0, .0, .117) @ rot(90, 0, 0)), "3A393F")
    for z, r in ((.190, .088), (.150, .092)):
        p.add(vm.moved(vm.torus(r - .006, .010, 22, 6), tr(0, 0, z) @ rot(90, 0, 0)), "C9C7C2m")
    p.add(vm.moved(vm.cylinder(.068, .068, .010, 20), tr(0, 0, .194) @ rot(90, 0, 0)), "FFFDF2g")
    p.add(vm.moved(vm.torus(.034, .004, 16, 4), tr(0, 0, .201) @ rot(90, 0, 0)), "8E8C8An")
    # Two reels on arms over the case.
    h.add(vm.tube([(.02, .10, .05), (.02, .20, .05)], .013, 6), "8E8C8Am")
    h.add(vm.tube([(.02, .10, -.12), (.02, .18, -.13)], .013, 6), "8E8C8Am")
    for node, (y, z, r) in (("_reel_a", (.20, .05, .100)), ("_reel_b", (.18, -.13, .082))):
        w = s.on(node, like="head")
        m = tr(.02, y, z) @ rot(0, 0, 90)
        w.add(vm.moved(vm.cylinder(r * .74, r * .74, .036, 20), m @ tr(0, -.018, 0)), "222126")
        for off in (-.024, .024):
            w.add(vm.moved(vm.torus(r - .008, .009, 24, 5), m @ tr(0, off, 0)), "D8D6D0m")
            for i in range(3):
                w.add(vm.moved(k.block(r * 1.86, .008, .020, .002), m @ tr(0, off, 0) @ rot(0, 60 * i, 0)), "D8D6D0m")
        w.add(vm.moved(vm.cylinder(.018, .018, .070, 10), m @ tr(0, -.035, 0)), "FFFDF2g" if node[-1] == "a" else "team")
    # A loop of film from reel to reel.
    loop = g.smooth([(.02, .30, .05), (.02, .31, -.05), (.02, .265, -.13)], 4)
    film(h, loop, [(0, 1, .1)] * len(loop), .034)


def screen(s):
    """The cloak: a white screen with a leader's circle and cross on it."""
    H0, H1 = .60, -.64

    def at(q):
        def f(u, v):
            a = lerp(0, 1, u)
            w = lerp(.17, .40, v ** .8)
            x = q * a * w
            fold = .014 * math.cos(a * math.pi * 5) * v
            z = -.150 - .17 * v ** .9 - fold + .16 * a ** 3 * (1 - .35 * v)
            return Vector((x, lerp(H0, H1, v) + .04 * a * a, z))
        return f
    for q, node in ((1, "_screen_l"), (-1, "_screen_r")):
        pen = s.on(node, like="torso")
        f = at(q)
        out, lin = g.sheet(f, 12, 14, .012)
        g.put(pen, out, "FFFFFF", "rgb:FFFFFF+bright+ink")
        g.put(pen, lin, "3A393F")
        # Black edges, as a screen has.
        pen.add(g.band_on(f, 0, 1, .955, .995, 12), BLACK)
        pen.add(g.band_on(f, 0, 1, .87, .915, 12), "team")
        pen.add(vm.tube([f(1, j / 14) for j in range(15)], .013, 5), BLACK)
        # The picture: half a circle within a circle, and half a cross.
        cy, sy = .47, lerp(H0, H1, 1) - H0
        for r, w in ((.225, .0085), (.150, .0065)):
            pts = []
            for i in range(15):
                a = math.pi * i / 14
                v = cy - r * math.cos(a) / sy * -1
                x = r * math.sin(a)
                u = x / lerp(.17, .40, v ** .8)
                pts.append(f(min(u, 1), v) + Vector((0, 0, -.018)))
            pen.add(vm.tube(pts, w, 5), "2C2B30n")
        pen.add(vm.tube([f(u / 8, cy) + Vector((0, 0, -.016)) for u in range(9)], .005, 4), "55545Bn")
        if q > 0:
            pen.add(vm.tube([f(0, v / 10) + Vector((0, 0, -.016)) for v in range(1, 9)], .005, 4), "55545Bn")
        # A stiff black collar.
        t = s.on("torso")
        o, li = g.sheet(lambda u, v, q=q: Vector((q * lerp(0, .165, u) * (1 + .20 * v), .565 + (.125 + .05 * u) * v, -.140 + .19 * u * u - .035 * v)), 6, 3, .012)
        t.add(o, "26252B")
        t.add(li, WHITE)


def ghost(s, form):
    """Her afterimages, in the shape of the form."""
    for i in (0, 1):
        pen = s.on("_ghosts[%d]" % i)
        parts = [vm.lathe([(.13, .74), (.19, .95), (.18, 1.22), (.19, 1.40), (.07, 1.46)], 14)]
        parts += [vm.tube([(q * .09, .02, .03), (q * .09, .42, .16), (q * .10, .80, .02)], .055, 7) for q in (-1, 1)]
        parts += [vm.tube([(q * .19, 1.36, .02), (q * .26, 1.12, .06), (q * .28, .94, .16)], .045, 7) for q in (-1, 1)]
        if form == 3:
            parts += [vm.moved(vm.rbox(.21, .22, .30, .2, 2), tr(0, 1.535, .09)), vm.moved(vm.cylinder(.09, .09, .05, 14), tr(.045, 1.73, .16) @ rot(0, 0, 90)), vm.moved(vm.cylinder(.075, .075, .05, 14), tr(.045, 1.71, -.02) @ rot(0, 0, 90))]
        else:
            parts += [vm.moved(vm.ellipsoid(.14, .16, .15, 14, 9), tr(0, 1.53, .11))]
            if form == 1:
                parts += [vm.moved(vm.ellipsoid(.19, .05, .20, 14, 6), tr(0, 1.66, .12))]
        pen.add(vm.merge(*parts), "var:_ghost_mat")
