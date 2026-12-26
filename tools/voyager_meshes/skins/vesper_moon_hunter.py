"""Moon Hunter (Flagship): Vesper.

A stag-horned hunter in a hood, with a bow built round the coil cannon, a quiver
of light where the radio pack was, a star-stitched cape and the moon at her
back. The moon fills with each form: a crescent, a half, a full one.

Pivots of its own (entities/models/skins/vesper_moon_hunter.gd): `_moon`,
`_nock`, which the bowstring is tied to, the bow's `_limb_l` and `_limb_r`,
`_cape`, and `_shards` round the full moon.
"""

import math

import bmesh
import vm
from skinkit import Skin, cape_light, on_cape, rgb
from vm import Matrix, Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.vesper import BODY, dome, rod

INK, METAL = "rgb:FFFFFF+ink", "rgb:FFFFFF+metal+ink"
LIGHT = "glow:E9F2FF"
# Per form: cloth and its shade, plate, trim, antler root and tip.
LOOKS = {
    1: dict(cloth="2A3A6E", dark="141C3C", plate="B9C6DE", trim="D7DEEB", root="6E6558", tip="E8E2D0"),
    2: dict(cloth="2B4290", dark="131C48", plate="D3DDF0", trim="EDF2FB", root="8F8A84", tip="F4F1E8"),
    3: dict(cloth="E3EAF9", dark="8FA4DC", plate="FFFFFF", trim="E8C872", root="C79B45", tip="FFF6DC"),
}
MOON_R = {1: .60, 2: .66, 3: .72}


def flat(h):
    c = rgb(h)
    return lambda co: c


def fade(a, c, y0, y1, axis=1):
    """From color `a` at y0 to `c` at y1, in the piece's own space."""
    a, c = rgb(a), rgb(c)

    def at(co):
        t = smoothstep(min(y0, y1), max(y0, y1), co[axis])
        t = t if y1 > y0 else 1 - t
        return tuple(lerp(p, q, t) for p, q in zip(a, c))
    return at


def spline(pts, per=4):
    pts = [Vector(p) for p in pts]
    out = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for j in range(per):
            t = j / per
            out.append(b + (c - a) * (t / 2) + (a * 2 - b * 5 + c * 4 - d) * (t * t / 2) + (b * 3 - a - c * 3 + d) * (t ** 3 / 2))
    return out + [pts[-1]]


def crescent(r, bite=.72, off=.42, n=18):
    """The outline of a waxing moon of radius r, its horns to the right."""
    # Where the two circles meet.
    x = (r * r - (bite * r) ** 2 + (off * r) ** 2) / (2 * off * r)
    a = math.acos(max(-1.0, min(1.0, x / r)))
    c = math.acos(max(-1.0, min(1.0, (x - off * r) / (bite * r))))
    outer = [(r * math.cos(t), r * math.sin(t)) for t in (lerp(a, 2 * math.pi - a, i / n) for i in range(n + 1))]
    inner = [(off * r + bite * r * math.cos(t), bite * r * math.sin(t)) for t in (lerp(2 * math.pi - c, c, i / n) for i in range(1, n))]
    return outer + inner


def emblem(s, node, m, r, color=None, weights=None):
    """A small crescent moon lying on something, in light or in metal."""
    bm = vm.slab(crescent(r, .74, .40, 7), r * .30, 0)
    if color is None:
        s.b.add(bm, LIGHT, weights or s.moves(node), at=node, local=m, ao=False, flat=True)
    else:
        s.b.add(bm, METAL, weights or s.moves(node), at=node, local=m, color=flat(color), flat=True)


# ------------------------------------------------------------------ the moon

def moon(s, form):
    """A lens of a moon, its face toward +Z, painted by moon_hunter_moon.gdshader."""
    b, r = s.b, MOON_R[form]
    w = b.bone("_moon")

    def spot(co):
        return (max(0.0, min(1.0, co[0] / r * .5 + .5)), max(0.0, min(1.0, co[1] / r * .5 + .5)), 1.0)

    def z(x, y):
        return .13 * math.sqrt(max(0.0, 1 - (x * x + y * y) / (r * r)))
    # Rows run from the lit limb to the terminator, or to the bite of a crescent.
    rows, n, m = [], 36, {1: 5, 2: 5, 3: 6}[form]
    if form == 1:
        line, half = crescent(r, .80, .40, n), n + 1
        inner = [line[0]] + line[half:][::-1] + [line[half - 1]]
        rows = [[(lerp(p[0], q[0], i / m), lerp(p[1], q[1], i / m)) for i in range(m + 1)] for p, q in zip(line[:half], inner)]
    else:
        for j in range(n + 1):
            y, half = -r * math.cos(math.pi * j / n), r * math.sin(math.pi * j / n)
            rows.append([(lerp(-half, half if form == 3 else .055 * math.sin(math.pi * j / n), i / m), y) for i in range(m + 1)])
    bm = bmesh.new()
    for side in (1, -1):
        g = [[bm.verts.new((x, y, side * z(x, y) * (1.0 if side > 0 else .55))) for x, y in row] for row in rows]
        for a, c in zip(g, g[1:]):
            for i in range(m):
                bm.faces.new((a[i], a[i + 1], c[i + 1], c[i]) if side > 0 else (a[i], c[i], c[i + 1], a[i + 1]))
        # The cut face of a crescent or a half.
        if side > 0:
            front = [row[-1] for row in g]
        else:
            for p, q, u, v in zip(front, front[1:], [row[-1] for row in g], [row[-1] for row in g][1:]):
                bm.faces.new((p, u, v, q))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    b.add(bm, "var:_moon_mat", w, at="_moon", ao=False, color=spot)
    # The dark side: a thin ring of light shows where the rest of it is.
    ring = {1: (300, 420), 2: (268, 452), 3: None}[form]
    if ring:
        pts = [(r * .985 * math.cos(math.radians(a)), r * .985 * math.sin(math.radians(a)), 0) for a in [lerp(ring[0], ring[1], i / 18) for i in range(19)]]
        b.add(vm.tube(pts, .009, 4, [lerp(.004, .010, math.sin(math.pi * i / 18)) for i in range(19)]), LIGHT, w, at="_moon", ao=False)
        return
    # Full: a gold ring with the phases round it, and the shards of rank 3.
    look = LOOKS[3]
    b.add(k.sweep([(1.10 * r * math.cos(t), 1.10 * r * math.sin(t), -.02) for t in [2 * math.pi * i / 40 for i in range(40)]], (0, 0, 1), [(.015, -.008), (.008, .008), (-.008, .008), (-.015, -.008)], close=True),
          METAL, w, at="_moon", color=flat(look["trim"]), flat=True)
    for i in range(8):
        a = 2 * math.pi * (i + .5) / 8
        m = tr(1.10 * r * math.cos(a), 1.10 * r * math.sin(a), .004) @ rot(z=math.degrees(a))
        if i % 2:
            b.add(vm.moved(vm.cylinder(.034, .034, .034, 10), rot(x=90)), METAL, w, at="_moon", local=m @ tr(0, 0, -.017), color=flat(look["plate"]))
        else:
            b.add(vm.slab(crescent(.048, .74, .40, 7), .034, 0), METAL, w, at="_moon", local=m @ rot(z=180), color=flat(look["trim"]), flat=True)
    q = b.bone("_shards")
    for i in range(12):
        a = 2 * math.pi * i / 12
        big = (.105, .07, .085)[i % 3]
        m = tr(1.27 * r * math.cos(a), 1.27 * r * math.sin(a), 0) @ rot(z=math.degrees(a) - 90 + (18, -12, 6)[i % 3])
        b.add(vm.moved(k.crystal(big * 1.7, big * .28, 5, w=0), rot(x=-90) @ tr(0, 0, -big * .85)), LIGHT, q, at="_shards", local=m, ao=False, flat=True)


# ------------------------------------------------------------------ head

def hood(s, form):
    """A deep hood over the back of the helmet, open round the visor."""
    b, look = s.b, LOOKS[form]
    w = b.bone("head")
    g = []
    for i in range(17):
        f = lerp(-128, 128, i / 16)
        a = math.radians(f)
        up = math.cos(a)
        col = []
        for t in (0, .10, .30, .54, .76, .92, 1):
            # From the brim, over the head, to a soft point behind it.
            brim = .088 + .050 * max(up, 0) ** 2 - .055 * max(-up, 0)
            z = lerp(brim, -.235, t)
            fat = math.sqrt(max(0.0, 1 - max(0.0, (t - .30) / .72) ** 2.2))
            rx = .186 * fat + .006 * math.sin(3 * a + 9 * t)
            ry = (.190 if up > 0 else .215) * fat
            drop = -.045 * t * t + (.028 * max(up, 0) ** 3 * (1 - t))
            col.append((math.sin(a) * rx, .034 + up * ry + drop, z))
        g.append(col)
    out, lining = k.shell(g, .013)
    b.add(out, INK, w, at="head", color=fade(look["dark"], look["cloth"], -.12, .16))
    b.add(lining, INK, w, at="head", color=flat(look["dark"]))
    b.add(k.sweep([c[0] for c in g], (0, 0, 1), [(.013, -.008), (.009, .009), (-.009, .009), (-.013, -.008)]), METAL, w, at="head", color=flat(look["trim"]), flat=True)
    # A seam over the crown, and studs along the brim.
    b.add(vm.tube([Vector(p) + Vector((0, .004, 0)) for p in g[8][1:-1]], .007, 4), METAL, w, at="head", color=flat(look["trim"]))
    # The team light on the nape.
    b.add(k.sweep([Vector(g[i][3]) + Vector((g[i][3][0] * .05, .004, 0)) for i in range(2, 15)], (0, 0, 1), [(.009, -.006), (.009, .006), (-.009, .006), (-.009, -.006)]), "team", w, at="head", ao=False, flat=True)
    # The hunter's moon on the brow.
    q, n = dome(0, 36, .034)
    emblem(s, "head", k.place(q, n) @ rot(z=90), .036 if form < 3 else .044)


def antlers(s, form):
    """One beam a side that sweeps out, back and up again, with its tines."""
    b, look = s.b, LOOKS[form]
    w = b.bone("head")
    size = {1: .86, 2: 1.12, 3: 1.36}[form]
    paint = fade(look["root"], look["tip"], .20, .20 + .24 * size)
    root = Vector((.082, .185, -.020))
    beam = spline([root + Vector(p) * size for p in ((0, 0, 0), (.070, .062, -.040), (.150, .150, -.062), (.185, .270, -.030), (.150, .385, .040))], 4)
    fat = .030 * (.85 + .15 * size)
    girth = [lerp(fat, .007, (i / (len(beam) - 1)) ** .9) for i in range(len(beam))]
    # (how far up the beam, which way it leaves, how long)
    tines = [(3, (.25, .35, 1.0), .125), (9, (.75, .85, .05), .125)]
    if form >= 2:
        tines += [(6, (.55, .55, .75), .115), (12, (.62, 1.0, -.25), .105)]
    if form == 3:
        tines += [(5, (.95, .30, -.30), .095), (10, (-.42, 1.0, -.35), .100), (14, (.35, 1.0, .65), .085)]
    for side in (1, -1):
        flip = scl(side, 1, 1)
        put = lambda bm, role, **kw: b.add(vm.moved(bm, flip), role, w, at="head", **kw)
        put(vm.tube(beam, .02, 6, girth), INK, color=paint)
        # The burr it grows out of, set in a socket on the hood.
        put(vm.moved(vm.torus(fat * 1.12, fat * .42, 8, 4), k.place(root + Vector((.006, .006, -.003)), (.72, .66, -.35)) @ rot(x=90)), METAL, color=flat(look["trim"]))
        ends = [(beam[-1], beam[-1] - beam[-2])]
        for at, way, long in tines:
            p, d = beam[at], Vector(way).normalized()
            long *= size
            pts = spline([p, p + d * long * .55 + Vector((0, .004, 0)), p + d * long + Vector((-.10 * long, .30 * long, 0))], 2)
            put(vm.tube(pts, .01, 5, [lerp(girth[at] * .78, .0045, i / (len(pts) - 1)) for i in range(len(pts))]), INK, color=paint)
            ends.append((pts[-1], pts[-1] - pts[-2]))
        if form == 3:  # moonlight on every point
            for p, d in ends:
                m = k.place(p, d) @ rot(x=90)
                put(vm.moved(vm.lathe([(.0, -.012), (.0085, .0), (.0, .034)], 4), m), LIGHT, ao=False)
    if form == 3:
        # A fine chain between the beams, with a drop of light over the brow.
        a = beam[6]
        pts = [Vector((lerp(a.x, -a.x, i / 14), a.y - .150 * math.sin(math.pi * i / 14), a.z + .075 * math.sin(math.pi * i / 14))) for i in range(15)]
        b.add(vm.tube(pts, .0045, 3), METAL, w, at="head", color=flat(look["trim"]))
        for i in (4, 7, 10):
            r = .017 if i == 7 else .011
            b.add(vm.moved(vm.lathe([(0, -r * 1.7), (r, 0), (0, r * .9)], 6), tr(pts[i].x, pts[i].y - r * 1.2, pts[i].z)), LIGHT, w, at="head", ao=False, flat=True)


# ------------------------------------------------------------------ body

def mantle(s, form):
    """A short cape over the shoulders that the long one hangs from."""
    b, look = s.b, LOOKS[form]
    w = b.bone("torso")
    g = []
    for i in range(19):
        a = math.radians(lerp(52, 308, i / 18))
        col = []
        for rx, rz, y in ((.120, .122, .722), (.176, .166, .700), (.228, .196, .655), (.262, .222, .585), (.276, .240, .520)):
            wave = 1 + (.030 * math.sin(i * 2.1) if y < .6 else 0)
            col.append((math.sin(a) * rx * wave, y - (.030 * abs(math.cos(a)) if y < .6 else 0), math.cos(a) * rz * wave - .01))
        g.append(col)
    out, lining = k.shell(g, .012)
    b.add(out, INK, w, at="torso", color=fade(look["dark"], look["cloth"], .50, .70))
    b.add(lining, INK, w, at="torso", color=flat(look["dark"]))
    b.add(vm.tube([c[-1] for c in g], .010, 4), METAL, w, at="torso", color=flat(look["trim"]))
    # Two moon clasps in front hold it, with a chain between them.
    for side, i in ((1, 0), (-1, -1)):
        p = Vector(g[i][1])
        m = k.place(p + Vector((0, -.012, .014)), (.35 * side, .35, 1))
        b.add(vm.moved(vm.cylinder(.032, .028, .014, 10), rot(x=90)), METAL, w, at="torso", local=m, color=flat(look["trim"]))
        emblem(s, "torso", m @ tr(0, 0, .017) @ rot(z=60), .020)


def cape(s, form):
    """Hangs from under the mantle on a pivot of its own. Its hem is
    trimmed, and the stars of the Hunter are stitched on its back."""
    b, look = s.b, LOOKS[form]
    size = {1: (.40, .74, .74, .22), 2: (.42, .88, .84, .26), 3: (.44, 1.02, .92, .30)}[form]
    w0, w1, long, blow = size
    torso, tail = b.bone("torso"), b.bone("_cape")

    def rule(co):
        t = smoothstep(.0, -.20, co[1])
        return {torso: 1 - t, tail: t}
    grid = [[on_cape(w0, w1, long, blow, i / 14 * 2 - 1, j / 8) for j in range(9)] for i in range(15)]
    # The hem hangs in three long points.
    for i, col in enumerate(grid):
        u = i / 14 * 2 - 1
        for j, p in enumerate(col):
            p.y += .10 * (j / 8) ** 3 * (abs(math.sin(u * math.pi * 1.5)) - .55)
    out, lining = k.shell(grid, .012)
    put = lambda bm, role, **kw: b.add(bm, role, rule, at="_cape", **kw)
    put(out, INK, color=fade(look["dark"], look["cloth"], -long, -.10))
    put(lining, INK, color=flat(look["dark"] if form < 3 else "B9C8F0"))
    put(vm.tube([c[-1] for c in grid], .011, 4), METAL, color=flat(look["trim"]))
    put(cape_light(w0, w1, long, blow, t=.70, reach=.82), "team", ao=False)

    def on(u, t, lift=.020):
        return on_cape(w0, w1, long, blow, u, t) - Vector((0, 0, lift))
    # Orion, the hunter: shoulders, belt and feet, and the bow he holds out.
    stars = [(-.34, .20, 1.3), (.24, .17, 1.0), (-.09, .38, .9), (.0, .40, .9), (.09, .42, .9), (-.26, .60, 1.0), (.30, .62, 1.35), (.52, .22, .7), (.58, .34, .7), (.52, .46, .7)]
    lines = [(0, 2), (1, 4), (2, 5), (4, 6), (2, 4), (0, 1), (1, 8), (7, 8), (8, 9)]
    if form > 1:
        for i, j in lines:
            (u0, t0, _), (u1, t1, _) = stars[i], stars[j]
            pts = [on(lerp(u0, u1, q / 2), lerp(t0, t1, q / 2), .017) for q in range(3)]
            put(vm.tube(pts, .0045, 3), "rgb:FFFFFF+metal", color=flat("C7D2E6" if form == 2 else "B98A2E"))
    for u, t, big in stars:
        r = .020 * big
        pts = [((r, r * .36)[i % 2] * math.cos(math.pi / 4 * i), (r, r * .36)[i % 2] * math.sin(math.pi / 4 * i)) for i in range(8)]
        b.add(vm.slab(pts, .010, 0), LIGHT, rule, at="_cape", local=tr(*on(u, t)), ao=False, flat=True)


def quiver(s, form):
    """A quiver of light arrows across her back, where the pack was: the cable
    to the cannon comes out of its side."""
    b, look = s.b, LOOKS[form]
    w = b.bone("torso")
    m = tr(-.075, .235, -.195) @ rot(z=20, x=-5)
    put = lambda bm, role, at=tr(), **kw: b.add(bm, role, w, at="torso", local=m @ at, **kw)
    put(vm.lathe([(.0, -.02), (.040, -.012), (.052, .02), (.060, .46), (.066, .49), (.054, .49), (.050, .44), (.0, .44)], 10), INK, color=fade(look["dark"], look["cloth"], 0, .45))
    for y, r in ((.03, .057), (.24, .061), (.47, .069)):
        put(vm.band(y - .014, y + .014, r, r, 2.0, .012, 10), METAL, color=flat(look["trim"]))
    n = 3 + form
    for i in range(n):
        a = 2 * math.pi * i / n + .4
        x, z = .027 * math.cos(a), .027 * math.sin(a)
        tall = .62 + .045 * ((i * 2) % 3)
        lean = rot(z=-3.5 * math.cos(a), x=3.5 * math.sin(a))
        put(vm.tube([(0, .40, 0), (0, tall, 0)], .006, 3), METAL, tr(x, 0, z) @ lean, color=flat(look["trim"]))
        for f in range(3):  # three vanes of light
            fin = vm.slab([(.004, 0), (.024, .022), (.024, .085), (.004, .070)], .004, 0)
            put(fin, LIGHT, tr(x, 0, z) @ lean @ tr(0, tall - .085, 0) @ rot(y=120 * f + 40 * i), ao=False, flat=True)
    # The strap over her left shoulder.
    pts = [(-.10, .30, -.165), (.02, .47, -.172), (.115, .60, -.150), (.150, .695, -.04), (.140, .690, .06), (.085, .600, .160), (.040, .500, .176)]
    b.add(vm.ribbon(pts, [(0, 0, -1), (0, 0, -1), (0, .5, -1), (0, 1, 0), (0, .8, .6), (0, .2, 1), (0, 0, 1)], .040, .012), INK, w, at="torso", color=flat("3E4E78" if form < 3 else "6E86C8"))


def shoulder(s, name, side, form):
    """Leaf-shaped plates over the shoulder, drawn to a point down the arm."""
    b, look = s.b, LOOKS[form]
    w = s.moves(name)
    for j in range(2 if form < 3 else 3):
        r = .150 - .010 * j
        g = []
        for i in range(13):
            a = math.radians(lerp(-100, 100, i / 12))
            tip = math.cos(a) ** 3
            col = []
            for q in (0, .33, .67, 1):
                p = math.radians(lerp(70 - 26 * j, -4 - 26 * j - 22 * tip, q))
                col.append((side * (math.cos(a) * r * math.cos(p) - .020), .012 - .020 * j + r * .84 * math.sin(p), math.sin(a) * r * .98 * math.cos(p)))
            g.append(col)
        out, _ = k.shell(g, .012)
        b.add(out, INK, w, at=name, color=fade(look["cloth"] if j else look["plate"], look["plate"], -.06, .02))
        edge = [Vector(c[-1]) for c in g]
        last = j == (1 if form < 3 else 2)
        b.add(vm.tube(edge, .0085, 4), "team" if last else METAL, w, at=name, ao=not last, color=None if last else flat(look["trim"]))
    m = tr(side * .124, .050, 0) @ rot(z=side * 26) @ rot(y=90 * side)
    emblem(s, name, m @ rot(z=90), .042, look["trim"] if form == 3 else "8FB4F0", w)


def greaves(s, form):
    b, look = s.b, LOOKS[form]
    shin = k.Skin([(-.52, .092, .098), (-.60, .092, .096), (-.70, .086, .090), (-.79, .086, .096)], 2.2)
    for name, knee, side in (("leg_l", "_knee_l", 1), ("leg_r", "_knee_r", -1)):
        w = b.bone(knee)
        g, _ = shin.sheet([-20, -52, -58, -50, -24], [20, 52, 58, 50, 24], [-.535, -.575, -.645, -.715, -.785], .012, .014, 9)
        b.add(g, INK, w, at=name, color=fade(look["plate"], look["cloth"], -.62, -.80))
        spine = [shin.around(0, y, .020)[0] for y in (-.55, -.62, -.70, -.775)]
        b.add(vm.tube(spine, .010, 5, [.004, .010, .010, .004]), METAL, w, at=name, color=flat(look["trim"]))
        # A crescent on the knee cap, its horns up.
        m = tr(0, -.452, .117)
        emblem(s, name, m @ rot(z=90), .030, look["trim"], vm.split(b.bone(name, "thigh"), w, -.45, .05))


# ------------------------------------------------------------------ the bow

def bow(s, form):
    """Two blades that spring from a clamp on the barrel, and a string of light
    tied to the slide on the receiver (`_nock`), so it draws."""
    b, look = s.b, LOOKS[form]
    gun, nock = b.bone("_gun"), b.bone("_nock")
    limbs = {1: b.bone("_limb_l"), -1: b.bone("_limb_r")}
    put = lambda bm, role, local=None, bone=gun, **kw: b.add(bm, role, bone, at="_gun", local=local, **kw)
    wide = {1: .50, 2: .60, 3: .70}[form]
    gold = flat(look["trim"])
    # The clamp round the third coil collar.
    put(k.block(.196, .136, .060, .016), METAL, tr(0, 0, 1.169), color=gold, flat=True)
    put(k.block(.150, .160, .040, .012), INK, tr(0, 0, 1.169), color=flat(look["cloth"]), flat=True)
    tips = []
    for side in (1, -1):
        pts = spline([(side * x * wide, y, z) for x, y, z in ((.13, .010, 1.170), (.34, .040, 1.215), (.62, .078, 1.120), (.86, .110, .930), (.985, .128, .770), (1.045, .140, .800), (1.075, .146, .845))], 3)
        n = len(pts) - 1
        secs = []
        for i in range(n + 1):
            t = i / n
            tall = lerp(.074, .020, t ** .8) * (1 + .25 * math.sin(math.pi * min(t * 2.2, 1)))
            deep = lerp(.040, .012, t)
            secs.append([(tall * x, deep * y) for x, y in ((-.5, 0), (-.18, .5), (.18, .5), (.5, 0), (.18, -.5), (-.18, -.5))])
        put(k.sweep(pts, (0, 1, 0), secs), METAL, color=fade(look["plate"], look["trim"], .02, .12), bone=limbs[side], flat=True)
        # Light runs in its front face.
        lit = [p + Vector((0, 0, lerp(.021, .009, i / n))) for i, p in enumerate(pts)][2:-3]
        put(vm.tube(lit, .006, 4), LIGHT, bone=limbs[side], ao=False)
        # Leaves of silver along the outside: more of them with each form.
        for i in range(form):
            at = (4, 8, 10)[i]
            d = (pts[at + 1] - pts[at]).normalized()
            out = Vector((side * .55, .18, .82)).normalized()
            long = (.150, .125, .10)[i] * (.8 + .1 * form)
            leaf = [pts[at] - d * .045, pts[at] + out * long * .55 + d * .004, pts[at] + out * long + d * .050, pts[at] + out * long * .45 + d * .050, pts[at] + d * .050]
            put(petal_plate(leaf, .010), METAL, color=gold, bone=limbs[side], flat=True)
        tips.append(pts[-7])
    # The string, from the crook of each limb to the slide.
    into = b.mat("_gun").inverted() @ b.mat("_nock")
    for side, tip in zip((1, -1), tips):
        end = into @ Vector((side * .086, .012, 0))
        line = [tip.lerp(end, i / 4) for i in range(5)]

        def rule(co, a=tip, c=end, limb=limbs[side]):
            t = max(0.0, min(1.0, (Vector(co) - a).dot(c - a) / (c - a).length_squared))
            return {limb: 1 - t, nock: t}
        put(vm.tube(line, .0055, 4), LIGHT, bone=rule, ao=False)
        put(vm.ellipsoid(.016, .016, .016, 6, 4), METAL, tr(*tip), bone=limbs[side], color=gold)
        b.add(k.block(.022, .040, .060, .005), METAL, nock, at="_nock", local=tr(side * .082, .006, 0), color=gold, flat=True)
    # The slide spans the receiver under the scope.
    b.add(k.block(.170, .012, .036, .003), METAL, nock, at="_nock", local=tr(0, .014, 0), color=flat(look["plate"]), flat=True)


def petal_plate(pts, thick):
    """A thin leaf through a closed line of points that lie about flat."""
    n = Vector((0, 0, 0))
    for i in range(1, len(pts) - 1):
        n += (pts[i] - pts[0]).cross(pts[i + 1] - pts[0])
    n = n.normalized() * thick / 2
    bm = bmesh.new()
    a, c = [bm.verts.new(p + n) for p in pts], [bm.verts.new(p - n) for p in pts]
    bm.faces.new(a)
    bm.faces.new(c[::-1])
    for i in range(len(pts)):
        j = (i + 1) % len(pts)
        bm.faces.new((a[i], c[i], c[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def flower(s, form):
    """The mine: a moonflower, shut, its light showing through the tip."""
    b, look = s.b, LOOKS[form]
    w = b.bone("_mine")

    def leaf(deg, out, tall, wide, close, twist=0.0):
        g = []
        for i in range(5):
            u = i / 4 * 2 - 1
            col = []
            for j in range(6):
                t = j / 5
                r = out * math.sin(math.pi * lerp(.16, 1 - close, t)) + .004
                span = wide * math.sin(math.pi * lerp(.20, .985, t ** .9))
                a = math.radians(deg + twist * t) + u * span
                col.append((math.sin(a) * r, -.030 + tall * t, math.cos(a) * r))
            g.append(col)
        return k.shell(g, .006)[0]
    for i in range(5):
        b.add(leaf(72 * i, .074, .185, .72, .03, 34), INK, w, at="_mine", color=fade("AFC3EE", "FFFFFF", -.02, .10))
    # Four dark leaves lie open on the deck.
    for i in range(4):
        a = math.radians(45 + 90 * i)
        pts = [Vector((math.sin(a + d) * r, y, math.cos(a + d) * r)) for d, r, y in ((0, .03, -.026), (.42, .095, -.018), (0, .165, -.030), (-.42, .095, -.018))]
        b.add(petal_plate(pts, .010), INK, w, at="_mine", color=flat("35508F"), flat=True)
    b.add(vm.moved(vm.lathe([(.0, 0), (.055, .004), (.060, .016), (.030, .034), (.0, .034)], 10), tr(0, -.036, 0)), METAL, w, at="_mine", color=flat(look["trim"]))
    b.add(vm.ellipsoid(.024, .030, .024, 10, 6), "var:_mine_mat", w, at="_mine", local=tr(0, .150, 0), ao=False)


def build(b, form):
    s = Skin(b, __file__, form)
    look = LOOKS[form]

    def change(p):
        # Her tallies and the buoy's number, and the hose to the pack.
        if p["role"] == "rgb:B8487C" or (p["role"] == "trim" and "head" in p["by"]):
            return False
        if "scarf" in p["by"]:
            p["role"], p["color"] = INK, flat(look["cloth"])
        return True
    s.body(drop=["scarf@_scarf", "pack", "mine_shape", 173 + 4, 178, 179, 180, 182, 140, 141, 142, 143, 153, 154, 155, 156], change=change)
    # The moon on her breastplate.
    q, n = BODY.around(34, .555, .030)
    emblem(s, "torso", k.place(q, n) @ rot(z=60), .046, look["trim"] if form == 3 else "8FB4F0")
    moon(s, form)
    hood(s, form)
    antlers(s, form)
    mantle(s, form)
    cape(s, form)
    quiver(s, form)
    shoulder(s, "arm_l", 1, form)
    shoulder(s, "arm_r", -1, form)
    greaves(s, form)
    bow(s, form)
    if form == 3:
        # Team light on both arms and shins: white armor and a white moon hide the rest.
        for name, y, r in (("arm_l", -.190, .112), ("arm_r", -.190, .112), ("leg_l", -.560, .125), ("leg_r", -.560, .125)):
            s.band(name, (0, y, 0), r, thick=.020)
    flower(s, form)
