"""Geyser, Engage (Drifters): a six-legged crawler from under an ice moon.

Made by Opus 5.6 (Dec 2026): his shell is the moon's own crust, a dome of
broken ice floes that ride at different heights, with the pressure below
shining through the faults that run out from his three vents. The vents are
small ice volcanoes crusted with rusty salt, each under a hinged ice lid.
Below the shell he is dark, ribbed and alive: a heavy-browed head with two
slit eyes and hooked jaws, legs plated in ice that end in lit points, a
fringe of icicles, two feelers and a short tail. The settlers' drill bit that
woke him is still stuck in his side, its survey tag hanging from a chain.
"""

import heapq
import math

import bmesh
import numpy as np
import vm
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

INKED = "rgb:FFFFFF+ink"
PLAIN = "rgb:FFFFFF"
STEEL = "rgb:4C5862+ink"
CRACK = "var:_crack_mat"
EYE = "var:_eye_mat"
SNOW, ICE, BLUE, DEEP, FLESH, FLESH_HI, NIGHT, RUST, SALT = (k.srgb(c) for c in (
    "F6FCFF", "C9E0EC", "79B9D4", "1F5F7C", "1C3A45", "3F6E7A", "0E1E28", "A8653A", "F1E2CC"))
RX, RY, RZ, MID = .55, .34, .65, .08
VENTS = [(0.0, -.28), (-.22, -.12), (.22, -.12)]


def flat(c):
    c = tuple(k.srgb(c)) if isinstance(c, str) else tuple(c)
    return lambda co: c


def aim(p, d, up=(0, 1, 0)):
    """Puts a piece built along +Z at p, pointing along d."""
    z = Vector(d).normalized()
    x = Vector(up).cross(z)
    x = x.normalized() if x.length > .05 else Vector((1, 0, 0))
    y = z.cross(x)
    return tr(*p) @ Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))


def ice(b, bone, at, p, d, ln, r, low="4FA3C4", high="F2FBFF", sides=5, w=0.0, local=None):
    """One crystal from p along d."""
    m = aim(p, d)
    b.add(k.crystal(ln, r, sides, 0, w), INKED, bone, at=at, local=m if local is None else local @ m, color=k.fade(low, high, 0, ln * .8), flat=True)


# ---------------------------------------------------------------- the shell
# The dome is drawn on a flat map first: (u, v) with u to his left, v to the
# front and the distance from the middle the angle down from the top (1 = level).

def dome(u, v, lift=0.0):
    """A point of the map on the shell, and the way out from there."""
    r = math.hypot(u, v)
    a = r * math.pi / 2
    s = math.sin(a) / r if r > 1e-6 else 0.0
    d = Vector((u * s, math.cos(a), v * s))
    n = Vector((d.x / RX, d.y / RY, d.z / RZ)).normalized()
    return Vector((d.x * RX, MID + d.y * RY, d.z * RZ)) + n * lift, n


def to_map(x, z):
    a, c = x / RX, z / RZ
    r = min(math.hypot(a, c), 1.0)
    m = math.asin(r) / (math.pi / 2) / r if r > 1e-6 else 1.0
    return Vector((a * m, c * m))


def rim(phi):
    """How far down the shell comes at an angle round it (0 his left, 90 the
    front): arches over the head and the six hips, lobes between them."""
    f = .985
    for c, depth, w in ((90, .12, 20), (39, .17, 17), (141, .17, 17), (0, .11, 16), (180, .11, 16), (-39, .13, 16), (-141, .13, 16), (-90, .05, 12)):
        d = (phi - c + 180) % 360 - 180
        f -= depth * math.exp(-(d / w) ** 2)
    return f


def _clip(poly, n, c):
    """The part of a polygon where p . n <= c; edges carry who made them."""
    out = []
    for i, (p, tag) in enumerate(poly):
        q, _ = poly[(i + 1) % len(poly)]
        a, e = p.dot(n) - c, q.dot(n) - c
        if a <= 0:
            out.append((p, tag))
        if (a <= 0) != (e <= 0):
            x = p.lerp(q, a / (a - e))
            out.append((x, tag) if a > 0 else (x, None))
    return out


def cells(seeds, gap):
    """The floes: each seed's region of the map as [(corner, neighbor)], the
    neighbor being across the edge that starts there, pulled back by gap(i, j) / 2."""
    ring = [(Vector((1.25 * math.cos(a), 1.25 * math.sin(a))), -1) for a in (2 * math.pi * i / 24 for i in range(24))]
    out = []
    for i, s in enumerate(seeds):
        poly = list(ring)
        for j, o in enumerate(seeds):
            if i == j or (o - s).length > 1.6:
                continue
            n = (o - s).normalized()
            poly = [(p, j if t is None else t) for p, t in _clip(poly, n, (s + o).dot(n) / 2 - gap(i, j) / 2)]
        out.append(poly)
    return out


def _seeds():
    rng = np.random.default_rng(12)
    pts = [Vector((.88 * math.sqrt((i + .5) / 21) * math.cos(i * 2.39996 + .7), .88 * math.sqrt((i + .5) / 21) * math.sin(i * 2.39996 + .7))) for i in range(21)]
    return [p + Vector(rng.normal(0, .045, 2).tolist()) for p in pts]


SEEDS = _seeds()


def faults():
    """Where the glow shows: paths along the floes' edges from the vents out
    to the rim. Returns [corner points] per path and the pairs they part."""
    links, key = {}, lambda p: (round(p.x, 3), round(p.y, 3))
    for i, poly in enumerate(cells(SEEDS, lambda i, j: 0.0)):
        for n, (p, j) in enumerate(poly):
            q = poly[(n + 1) % len(poly)][0]
            if j >= 0 and (p - q).length > 1e-3:
                for a, e in ((p, q), (q, p)):
                    links.setdefault(key(a), {})[key(e)] = (i, j)
    near = lambda x, y: min(links, key=lambda c: (c[0] - x) ** 2 + (c[1] - y) ** 2)
    paths, pairs = [], set()
    for (x, z), goals in ((VENTS[0], [(-.30, -.95), (.42, -.9)]), (VENTS[1], [(-.25, .98), (-1, .30), (-.95, -.35)]), (VENTS[2], [(.32, .98), (1, .33), (.98, -.3), (.0, .62)])):
        v = to_map(x, z)
        start = near(v.x, v.y)
        for gx, gy in goals:
            goal = near(gx, gy)
            todo, seen = [(0.0, start, [start])], set()
            while todo:
                d, at, path = heapq.heappop(todo)
                if at == goal:
                    break
                if at in seen:
                    continue
                seen.add(at)
                for q, pair in links[at].items():
                    # Joining a path that already glows is cheap: faults branch.
                    step = math.dist(at, q) * (.35 if frozenset(pair) in pairs else 1.0)
                    heapq.heappush(todo, (d + step, q, path + [q]))
            pairs |= {frozenset(links[a][c]) for a, c in zip(path, path[1:])}
            paths.append([Vector(p) for p in path])
    return paths, pairs


def _jag(p):
    return p + Vector((math.sin(p.y * 31 + 1.3 * math.sin(p.x * 17)), math.sin(p.x * 29 + 2.0 + math.sin(p.y * 19)))) * .009


def _held(p):
    """Keeps a map point inside the rim."""
    f = rim(math.degrees(math.atan2(p.y, p.x)))
    return p * (f / p.length) if p.length > f else p


def floe(poly, high, tilt, tone):
    """One plate of crust: steep blue sides, a worn bright edge, a dull top.
    Returns the mesh and its paint."""
    line = []
    for i, (p, _) in enumerate(poly):
        q = poly[(i + 1) % len(poly)][0]
        n = max(1, round((q - p).length / .13))
        line += [_held(_jag(p.lerp(q, t / n))) for t in range(n)]
    out = [line[0]]
    for p in line[1:]:
        if (p - out[-1]).length > .035:
            out.append(p)
    if (out[0] - out[-1]).length < .035:
        out.pop()
    mid = sum(out, Vector((0, 0))) / len(out)
    size = sum((p - mid).length for p in out) / len(out)
    bm, paint = bmesh.new(), {}

    def ring(f, lift, c, dull=0.0):
        vs = []
        for p in out:
            q = mid + (p - mid) * f
            v = bm.verts.new(dome(q.x, q.y, lift + ((q - mid).dot(tilt) if lift > 0 else 0.0))[0])
            g = .5 + .5 * math.sin(q.x * 23 + 2 * math.sin(q.y * 14)) * math.sin(q.y * 19 + 1)
            paint[v] = c * (1 - dull * g) + BLUE * dull * g
            vs.append(v)
        return vs
    edge = .026 / size
    loops = [ring(1.0, -.030, DEEP), ring(1.0 - edge * .25, high - .016, BLUE * .5 + ICE * .5), ring(1.0 - edge, high, SNOW), ring(1.0 - edge * 2.3, high - .001, tone, .25), ring(.42, high + .005, tone * .97, .45)]
    for a, e in zip(loops, loops[1:]):
        for i in range(len(out)):
            j = (i + 1) % len(out)
            bm.faces.new((a[i], a[j], e[j], e[i]))
    c = bm.verts.new(dome(mid.x, mid.y, high + .007)[0])
    paint[c] = tone * .97
    for i in range(len(out)):
        bm.faces.new((loops[-1][i], loops[-1][(i + 1) % len(out)], c))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    top = [f for f in bm.faces if c in f.verts][0]
    if top.normal.dot(c.co - Vector((0, MID, 0))) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    table = {tuple(round(x, 5) for x in v.co): tuple(np.clip(col, 0, 1)) for v, col in paint.items()}
    return bm, lambda co: table[tuple(round(x, 5) for x in co)]


def shell(b, s):
    rng = np.random.default_rng(5)
    paths, lit = faults()
    # The flesh under the crust, lit where the faults run.
    bed = vm.ellipsoid(RX * .985, RY * .97, RZ * .985, 30, 14)
    b.add(bed, INKED, s, at="_body", local=tr(0, MID, 0), color=lambda co: tuple(DEEP * .75))
    for i, poly in enumerate(cells(SEEDS, lambda i, j: .115 if frozenset((i, j)) in lit else .040)):
        if len(poly) < 3:
            continue
        low = SEEDS[i].length
        high = .030 + .030 * rng.random() + .012 * (1 - low)
        tilt = Vector(rng.normal(0, .035, 2).tolist())
        tone = ICE * (.90 + .10 * rng.random()) if i % 4 else BLUE * .45 + ICE * .55
        bm, paint = floe(poly, high, tilt, tone)
        b.add(bm, INKED, s, at="_body", color=paint, flat=True)
    # The faults themselves: thick by the vents, thin at the rim.
    done = set()
    for path in paths:
        pts, rad, n = [], [], len(path)
        for i, (p, q) in enumerate(zip(path, path[1:])):
            e = tuple(sorted(((round(p.x, 3), round(p.y, 3)), (round(q.x, 3), round(q.y, 3)))))
            if e in done:
                if len(pts) > 1:
                    b.add(vm.tube(pts, .02, 5, rad), CRACK, s, at="_body", ao=False)
                pts, rad = [], []
                continue
            done.add(e)
            for t in ((0, .34, .67, 1) if not pts else (.34, .67, 1)):
                w = _held(_jag(p.lerp(q, t)))
                pts.append(dome(w.x, w.y, .024)[0])
                rad.append(lerp(.030, .015, (i + t) / max(n - 1, 1)))
        if len(pts) > 1:
            b.add(vm.tube(pts, .02, 5, rad), CRACK, s, at="_body", ao=False)
    # Shards forced up along the spine, and smaller ones at the shoulders.
    for x, z, ln, r, lean in ((.03, .44, .17, .048, -.65), (-.03, .28, .24, .060, -.55), (.03, .10, .28, .066, -.5), (.02, -.52, .17, .048, -1.3), (.38, .16, .16, .046, -.5), (.42, -.24, .17, .046, -.9), (-.42, -.22, .17, .046, -.9)):
        u = to_map(x, z)
        p, n = dome(u.x, u.y, .0)
        ice(b, s, "_body", p, n + Vector((0, .15, lean)), ln + .04, r, sides=6 if r > .035 else 5, w=.10 if r > .037 else 0)
    # Icicles under the lobes.
    for phi, ln, r in ((19, .15, .030), (24, .10, .022), (13, .09, .020), (66, .13, .026), (59, .09, .020), (71, .08, .018), (-19, .14, .028), (-25, .09, .020), (-14, .10, .021), (-60, .15, .028), (-67, .10, .022), (-54, .09, .019),
                       (-78, .10, .020)):
        for a, f in ((phi, 1.0), (180 - phi, .88 if phi % 2 else 1.12)):
            g = rim(a) - .03
            p, n = dome(g * math.cos(math.radians(a)), g * math.sin(math.radians(a)), .012)
            ice(b, s, "_body", p + Vector((0, .02, 0)), Vector((n.x * .30, -1, n.z * .30)), ln * f + .03, r, "BFE3F2", "5FB6D4")


# ---------------------------------------------------------------- the animal under it

def belly(b, s):
    def ribs(v):
        w = .5 + .5 * math.cos(v.z * 2 * math.pi / .13)
        return Vector((v.x * (1 + .035 * w), v.y * (1 + .11 * w), v.z))

    def paint(co):
        w = .5 + .5 * math.cos(co.z * 2 * math.pi / .13)
        c = FLESH + (FLESH_HI - FLESH) * (w * .8)
        return tuple(c * smoothstep(-.22, -.05, co.y) * .5 + c * .5)
    b.add(vm.deform(vm.ellipsoid(.475, .165, .575, 22, 28), ribs), INKED, s, at="_body", color=paint)
    # Team light: a lit fold of skin all the way round, dipping under each leg.
    pts = []
    for i in range(60):
        a = math.radians(6 * i)
        hip = sum(math.exp(-(((math.degrees(a) - c + 180) % 360 - 180) / 11) ** 2) for c in (0, 39, 141, 180, 219, 321))
        pts.append((.585 * math.cos(a), .040 - .045 * hip, .690 * math.sin(a)))
    b.add(k.sweep(pts, (0, 1, 0), k.ring_pts(.026, .018, 7), close=True), "team", s, at="_body", ao=False)
    for i in range(6):
        side, z = (-1.0 if i % 2 == 0 else 1.0), (.36, 0.0, -.36)[i // 2]
        b.add(vm.ellipsoid(.085, .080, .090, 12, 8), INKED, s, at="_body", local=tr(.375 * side, -.02, z), color=flat(FLESH))


def vents(b):
    for i in range(3):
        name, r = "_vents[%d]" % i, 1.0 + .12 * (i == 0)
        s = b.bone(name)
        prof = [(.150, -.10), (.132, -.05), (.118, -.01), (.108, .03), (.098, .07), (.094, .105), (.092, .128), (.080, .140), (.068, .132), (.062, .112)]

        def lump(v, i=i):
            a = math.atan2(v.z, v.x)
            f = 1 + smoothstep(.13, -.05, v.y) * .10 * math.sin(a * 5 + i + v.y * 20) + .03 * math.sin(a * 9 + i)
            return Vector((v.x * f, v.y, v.z * f))

        def paint(co):
            a = math.atan2(co.z, co.x)
            streak = .5 + .5 * math.sin(a * 7 + 2 * math.sin(co.y * 30))
            c = k.srgb("55707E") * (1 - streak * .5) + ICE * streak * .5
            t = smoothstep(.01, .11, co.y + .05 * streak)
            c = c * (1 - t) + (RUST * (1 - .45 * streak) + SALT * .45 * streak) * t
            lip = smoothstep(.122, .138, co.y)
            c = c * (1 - lip) + SALT * lip
            return tuple(c)
        b.add(vm.deform(vm.lathe([(q * r, y) for q, y in prof], 18, False, False), lump), INKED, s, at=name, color=paint)
        b.add(vm.lathe([(.066 * r, .104), (.060 * r, .124), (.03, .130)], 14), CRACK, s, at=name, ao=False)
        for j in range(6):
            a = j * 1.05 + i * .7
            d = Vector((math.cos(a), .75 + .3 * (j % 2), math.sin(a)))
            ice(b, s, name, (math.cos(a) * .115, -.06, math.sin(a) * .115), d, (.125, .095, .110)[j % 3], (.028, .022, .025)[j % 3])
        # The lid: a cracked slab of ice on a hinge, never quite shut.
        flap = "_vent_flaps[%d]" % i
        f = b.bone(flap)
        out = [(x * r, y * r) for x, y in ((-.062, -.085), (.056, -.088), (.108, -.020), (.080, .048), (.030, .122), (-.034, .090), (-.098, .062), (-.106, -.030))]
        lid = rot(x=-34) @ tr(0, .012, .085) @ rot(x=-90)
        b.add(k.shard(k.slate(out, .016, -.012, (.012, .0, .040), .80), .004), INKED, f, at=flap, local=lid, color=k.fade("3C8FB0", "E2F3FB", -.010, .038), flat=True)
        b.add(vm.tube([(-.060, 0, -.004), (.060, 0, -.004)], .018, 8), INKED, f, at=flap, color=flat(FLESH_HI))


BIG = 1.16  # the head's size


def skull(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .005, .000), (.175, .105, .165))
    d = k.su(d, k.cap(q, (0, -.012, .06), (0, -.040, .185), .088, .052), .05)
    d = k.su(d, k.ell(q, (.105, -.030, .075), (.066, .056, .095)), .035)
    d = k.su(d, k.cap(q, (.018, .066, .182), (.150, .078, .060), .024, .030), .022)
    d = k.ss(d, k.cap(q, (.040, .024, .212), (.138, .040, .118), .020, .017), .014)
    d = k.su(d, k.cap(q, (0, .040, .215), (0, -.030, .238), .014, .022), .025)
    d = k.ss(d, k.cap(q, (0, -.078, .250), (.090, -.082, .165), .011, .006), .010)
    for x, y, z in ((.150, -.012, .060), (.132, -.030, .125)):
        d = k.ss(d, k.ell(q, (x, y, z), (.012, .016, .030)), .010)
    return d - .0022 * np.sin(p[:, 2] * 95 + 3 * np.sin(q[:, 0] * 22)) * k.step(.10, -.02, p[:, 2])


def _hide(p):
    q = k.mirror(p)
    c = np.outer(1 - k.step(-.09, .08, p[:, 1]), FLESH) + np.outer(k.step(-.09, .08, p[:, 1]), FLESH_HI * .62)
    c = k.mix(c, np.tile(ICE * .82, (len(p), 1)), .75 * k.step(.048, .072, p[:, 1]) * k.step(.02, .10, p[:, 2]))
    c = k.mix(c, np.tile(BLUE * .8, (len(p), 1)), .18 * k.step(.19, .235, p[:, 2]))
    socket = k.cap(q, (.040, .024, .212), (.138, .040, .118), .024, .021)
    c = k.mix(c, np.tile(NIGHT, (len(p), 1)), k.step(.008, -.002, socket))
    mouth = k.cap(q, (0, -.078, .250), (.090, -.082, .165), .012, .007)
    return k.mix(c, np.tile(NIGHT, (len(p), 1)), k.step(.006, -.002, mouth))


def head(b):
    h, big = b.bone("head"), vm.scl(BIG, BIG, BIG)
    pitches = [-75, -60, -48, -40, -34, -29, -25, -21, -17, -13, -9, -5, -1, 3, 7, 10, 13, 16, 19, 22, 26, 31, 38, 48, 62, 76]
    b.add(k.sculpt(skull, (0, 0, .03), k.dense_front(34, 12), pitches, .34), INKED, h, at="head", local=big, color=k.paint(_hide))
    for s in (-1.0, 1.0):
        # Eyes: a long slit under the brow and a small one behind it.
        b.add(vm.tube([(.040 * s, .026, .196), (.070 * s, .031, .183), (.104 * s, .037, .152), (.132 * s, .043, .118)], .012, 7, [.006, .0145, .0140, .005]), EYE, h, at="head", local=big, ao=False)
        b.add(vm.ellipsoid(.008, .010, .012, 8, 6), EYE, h, at="head", local=big @ tr(.160 * s, .020, .070), ao=False)
        # Brow plates: ice over each eye, swept back past the neck.
        brow = [(.012, .072, .215), (.070, .078, .198), (.150, .072, .125), (.200, .078, .020), (.235, .105, -.090), (.120, .118, -.050), (.030, .118, .060)]
        pts = [(x * s, y, z) for x, y, z in brow] + [(x * .92 * s, y + .034, z * .94 - .006) for x, y, z in brow[1:-1]] + [(.085 * s, .152, .050)]
        b.add(k.shard(pts, .006), INKED, h, at="head", local=big, color=k.fade("6FB4CF", "F6FCFF", .072, .125, 1), flat=True)
        for p, d, ln, r in (((.160, .090, .06), (.75, .75, -.35), .190, .036), ((.180, .020, .03), (.95, .05, -.30), .120, .027)):
            ice(b, h, "head", (p[0] * s, p[1], p[2]), (d[0] * s, d[1], d[2]), ln, r, local=big)
        # Jaws: thick at the root, hooked inward, tipped with ice.
        jaw = [(.092 * s, -.050, .130), (.122 * s, -.082, .195), (.112 * s, -.108, .258), (.070 * s, -.118, .298)]
        b.add(vm.tube(jaw, .03, 8, [.040, .037, .029, .021]), INKED, h, at="head", local=big, color=k.fade("1C3A45", "4F8491", .12, .29))
        ice(b, h, "head", (.078 * s, -.117, .290), (-.75 * s, .02, .66), .085, .023, "8FCBE0", "F6FCFF", local=big)
        ice(b, h, "head", (.100 * s, -.100, .232), (-.95 * s, .0, .30), .052, .014, "8FCBE0", "F6FCFF", local=big)
        b.add(vm.tube([(.030 * s, -.082, .205), (.036 * s, -.118, .232), (.026 * s, -.142, .240)], .012, 6, [.015, .012, .006]), INKED, h, at="head", local=big, color=flat(FLESH_HI))
    # The middle of the brow, and icicles under the chin.
    b.add(k.shard(k.slate([(-.030, -.05), (.030, -.05), (.044, .02), (0, .115), (-.044, .02)], .026, -.012, None, .6), .005), INKED, h, at="head", local=big @ tr(0, .098, .135) @ rot(x=-52), color=k.fade("6FB4CF", "F6FCFF", -.01, .022), flat=True)
    for x, z, ln in ((0, .150, .085), (.045, .125, .070), (-.048, .120, .060), (.080, .080, .055), (-.078, .085, .065)):
        ice(b, h, "head", (x, -.070, z), (x * .8, -1, .12), ln, .015, "BFE3F2", "5FB6D4", local=big)


def feelers(b):
    for name, s in (("_feeler_l", 1.0), ("_feeler_r", -1.0)):
        f = b.bone(name)
        pts = [(-.02 * s, -.02, .02), (.005 * s, .055, .070), (.055 * s, .130, .115), (.125 * s, .185, .135), (.205 * s, .205, .120), (.280 * s, .185, .080), (.335 * s, .145, .030)]
        path, rad = [], []
        for i in range(19):
            t = i / 18 * (len(pts) - 1)
            j = min(int(t), len(pts) - 2)
            path.append(Vector(pts[j]).lerp(Vector(pts[j + 1]), t - j))
            rad.append(lerp(.018, .009, i / 18) * (1.22 if i % 3 == 0 else .92))
        b.add(vm.tube(path, .02, 6, rad), INKED, f, at=name, color=k.fade("2B5561", "7FB3C2", .0, .17, 1))
        b.add(vm.ellipsoid(.024, .021, .030, 8, 6), "team", f, at=name, local=tr(*pts[-1]) @ rot(y=-40 * s), ao=False)


def tail(b):
    t = b.bone("_tail")
    z = .04
    for i, (w, h, ln) in enumerate(((.150, .075, .15), (.115, .060, .13), (.080, .046, .12))):
        y = -.02 - i * .022
        b.add(vm.ellipsoid(w * .82, h * .8, ln * .60, 12, 7), INKED, t, at="_tail", local=tr(0, y - .015, z - ln * .5), color=flat(FLESH_HI * .8))
        out = [(-w * .75, 0), (w * .75, 0), (w, -ln * .55), (w * .55, -ln * 1.12), (0, -ln * 1.35), (-w * .55, -ln * 1.12), (-w, -ln * .55)]
        pts = []
        for x, d in out:
            for f, up in ((1.0, 0.0), (.72, .030)):
                pts.append((x * f, y + h * (1 - .75 * (x * f / w) ** 2) + up - (0 if f < 1 else .012), z + d * (f if d < -ln else 1.0)))
        b.add(k.shard(pts, .006), INKED, t, at="_tail", color=k.fade("5FAECB", "F4FBFF", y + h * .2, y + h * 1.25, 1), flat=True)
        for s in (-1.0, 1.0):
            ice(b, t, "_tail", (w * .80 * s, y + h * .25, z - ln * .5), (s, .05, -.9), .085 - i * .012, .018)
        z -= ln * .86
    ice(b, t, "_tail", (0, -.055, z + .05), (0, -.12, -1), .24, .036, sides=6, w=.10)


def legs(b):
    for i in range(6):
        s, front = (-1.0 if i % 2 == 0 else 1.0), i < 2
        name, shin = "_legs[%d]" % i, "_shins[%d]" % i
        g, f = 1.14 if front else 1.0, b.bone(name)
        knee = Vector((.33 * s, .20, 0))
        # Thigh: ringed dark hide under two plates of ice.
        path = [Vector((0, 0, 0)).lerp(knee, t) + Vector((0, .022 * math.sin(math.pi * t), 0)) for t in (n / 9 for n in range(10))]
        rad = [(.058, .066, .062, .068, .061, .064, .055, .057, .048, .044)[n] * g for n in range(10)]
        b.add(vm.tube(path, .05, 10, rad), INKED, f, at=name, color=k.fade("1C3A45", "3F6E7A", -.05, .22, 1))
        x = knee.normalized()
        n = Vector((-x.y * s, abs(x.x), 0))
        y = n.cross(x)
        for at, ln, w, up in ((.085, .15, .066, .056), (.235, .21, .074, .050)):
            out = [(-ln * .5, -w * .55), (-ln * .1, -w), (ln * .34, -w * .72), (ln * .56, 0), (ln * .34, w * .72), (-ln * .1, w), (-ln * .5, w * .55)]
            p = x * at + n * up * g
            m = Matrix(((x.x, y.x, n.x, p.x), (x.y, y.y, n.y, p.y), (x.z, y.z, n.z, p.z), (0, 0, 0, 1)))
            b.add(k.shard(k.slate([(q, r * g) for q, r in out], .030, -.020, (ln * .12, 0, .044), .70), .006), INKED, f, at=name, local=m, color=k.fade("5FAECB", "F6FCFF", -.02, .030), flat=True)
        # Knee: a dark joint, a spur of ice and a spot of team light.
        b.add(vm.ellipsoid(.062 * g, .062 * g, .066 * g, 12, 8), INKED, f, at=name, local=tr(*knee), color=flat(FLESH_HI))
        ice(b, f, name, knee + Vector((.02 * s, .03, 0)), (.75 * s, .80, -.15), .17 if front else .13, .032 * g, sides=6, w=.10)
        for z in (-1, 1):
            b.add(vm.ellipsoid(.018, .018, .012, 6, 4), "team", f, at=name, local=tr(knee.x - .004 * s, knee.y, .062 * g * z), ao=False)
        # Shin: a blade of ice, thick at the knee, bowed out a little.
        c = b.bone(shin)
        bow = [(.000, .015), (.040, -.060), (.075, -.150), (.106, -.250), (.132, -.350), (.152, -.450)]
        wide, deep = (.034, .060, .062, .054, .044, .030), (.030, .046, .046, .041, .034, .024)
        secs = [[(w * g * a, d * g * e) for a, e in ((1, 0), (.45, .85), (-.45, .85), (-1, 0), (-.45, -.85), (.45, -.85))] for w, d in zip(wide, deep)]
        b.add(k.bevel(k.sweep([(p * s, q, 0) for p, q in bow], (0, 0, 1), secs), .007), INKED, c, at=shin, color=k.fade("6DB9D5", "F2FAFF", -.44, -.10, 1), flat=True)
        b.add(vm.tube([(.0, .0, 0), (.020 * s, -.045, 0), (.044 * s, -.100, 0)], .05, 9, [.050 * g, .057 * g, .020 * g]), INKED, c, at=shin, color=flat(FLESH))
        for n, (p, q) in enumerate(((.085, -.140), (.118, -.240), (.140, -.330)) if front else ((.100, -.200), (.130, -.310))):
            ice(b, c, shin, (p * s, q, 0), (s, .45, 0), (.125, .105, .085)[n] * g, .027 * g, local=vm.scl(1, 1, .42))
        d = Vector((.32 * s, -1, 0))
        b.add(k.crystal(.155, .034 * g, 6, 0, .08), CRACK, c, at=shin, local=aim((.147 * s, -.435, 0), d), flat=True, ao=False)


# ---------------------------------------------------------------- what woke him

BIT = Vector((-.335, .235, .175))  # where the drill bit goes in, and which way it stands
BIT_UP = Vector((-.46, .86, .19)).normalized()


def drill(b, s):
    m = aim(BIT, BIT_UP) @ vm.scl(1.5, 1.5, 1.5)

    def at(z):
        return m @ tr(0, 0, z)
    b.add(vm.moved(vm.cylinder(.030, .030, .235, 10, .004), rot(x=90)), STEEL, s, at="_body", local=at(.0))
    def edge(co):
        w = smoothstep(.03, .07, math.hypot(co.x, co.y))
        return tuple(k.srgb("2E3840") * (1 - w) + k.srgb("8795A0") * w)
    turns = [(math.cos(a), math.sin(a), z) for a, z in ((t * .46, .010 + t * .0068) for t in range(24))]
    rows = []
    for c, q, z in turns:
        rows.append([(c * r, q * r, z + dz) for r, dz in ((.026, .012), (.074, .005), (.074, -.005), (.026, -.012))])
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in row] for row in rows]
    for a, e in zip(vs, vs[1:]):
        for j in range(4):
            bm.faces.new((a[j], a[(j + 1) % 4], e[(j + 1) % 4], e[j]))
    bm.faces.new(vs[0])
    bm.faces.new(list(reversed(vs[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    b.add(bm, INKED, s, at="_body", local=m, color=edge, flat=True)

    def stripes(co):
        return tuple(k.srgb("1D2226" if .023 < co.y < .037 else "F08A34"))
    b.add(vm.moved(vm.lathe([(.040, 0), (.054, .008), (.054, .022), (.054, .024), (.054, .036), (.054, .038), (.054, .052), (.040, .060)], 16), vm.tr()), INKED, s, at="_body", local=at(.185) @ rot(x=90), color=stripes)
    # The sheared-off end.
    for j, ln in enumerate((.070, .045, .085, .035, .060)):
        a = j * 1.257
        b.add(k.crystal(ln, .017, 4), STEEL, s, at="_body", local=at(.235) @ tr(.017 * math.cos(a), .017 * math.sin(a), -.01), flat=True)
    # New ice has grown round it.
    for j in range(4):
        a = j * 1.57 + .3
        d = m.to_3x3() @ Vector((math.cos(a), math.sin(a), .85))
        ice(b, s, "_body", m @ Vector((math.cos(a) * .055, math.sin(a) * .055, -.03)), d, (.12, .09, .105)[j % 3], .030)
    # The tag, on its own pivot, hangs from an eye on the collar.
    p = Vector((-.575, .52, .262))
    q = m @ Vector((0, 0, .215))
    b.add(vm.tube([q, q.lerp(p, .55), p + Vector((0, .012, 0))], .010, 6), STEEL, s, at="_body")
    t = b.bone("_tag")
    y = -.008
    for j in range(3):
        b.add(vm.moved(vm.torus(.021, .0075, 9, 5), vm.scl(.72, 1, 1.25)), PLAIN, t, at="_tag", local=tr(0, y, 0) @ rot(y=90 * (j % 2)) @ rot(x=90), color=flat("A9B4BB"))
        y -= .036

    def sign(co):
        return tuple(k.srgb("1D2226" if abs(co.y + .012) < .010 or abs(co.y + .038) < .007 else "F08A34"))
    w, h = .054, .070
    card = k.plate([(-w, -h), (w, -h), (w, h * .5), (w * .4, h), (-w * .4, h), (-w, h * .5)], .014, .004)
    bmesh.ops.subdivide_edges(card, edges=[e for e in card.edges if abs(e.verts[0].co.y - e.verts[1].co.y) > .05], cuts=6)
    b.add(card, INKED, t, at="_tag", local=tr(0, y - h + .016, 0) @ rot(y=-55), color=sign, flat=True)


def build(b: vm.Build):
    for i in range(3):
        for n in (3, 4, 5):
            b.keep_part("%s/%d" % (b.path("_vents[%d]" % i), n))
    for n in ("_mantle", "_jet", "_frost"):
        b.keep_part(n)
    s = b.bone("_body")
    belly(b, s)
    shell(b, s)
    vents(b)
    head(b)
    feelers(b)
    tail(b)
    legs(b)
    drill(b, s)
