"""What the Dust Line skins share: painted cloth in panels, broad collars,
bells, tassels, beads and small lanterns."""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

GOLD, GOLD_DK, PALE = "E2AC3C", "9C6A20", "FFE08A"
LAPIS, TEAL, CORAL, LINEN, FLAX = "2350A8", "23ABA6", "DE6A3C", "F4EADA", "CDBD9C"


def steps(*spans):
    """Values from (from, to, how many) spans, for sheet()'s us and ts."""
    out = []
    for a, b, n in spans:
        out += [a + (b - a) * i / n for i in range(n)]
    return out + [spans[-1][1]]


def sheet(pen, at, us, ts, color, lining=None, thick=.012, out=None, by_point=False):
    """A cloth through at(u, t). `color` is a color, or one for each cell:
    color(u, t) of its middle, so stripes and borders are cut clean at the
    us and ts given, or with by_point a color for each point, for fades. `out` is a rough outward direction (default: away from the
    middle)."""
    g = np.array([[tuple(at(u, t)) for t in ts] for u in us], float)
    nu, nv = g.shape[:2]
    du, dv = np.gradient(g, axis=0), np.gradient(g, axis=1)
    n = np.cross(du, dv)
    n /= np.linalg.norm(n, axis=2)[:, :, None] + 1e-9
    way = (n * np.array(out)).sum() if out is not None else ((g - g.reshape(-1, 3).mean(0)) * n)[:, :, (0, 2)].sum()
    if way < 0:
        n = -n
    back = g - n * thick
    groups = {}
    for i in range(nu - 1):
        for j in range(nv - 1):
            c = color((us[i] + us[i + 1]) / 2, (ts[j] + ts[j + 1]) / 2) if callable(color) and not by_point else color
            groups.setdefault(c, []).append((i, j))

    def face(bm, seen, pts, want):
        vs = []
        for key, p in pts:
            if key not in seen:
                seen[key] = bm.verts.new(p)
            if seen[key] not in vs:
                vs.append(seen[key])
        if len(vs) < 3:
            return
        try:
            f = bm.faces.new(vs)
        except ValueError:
            return
        f.normal_update()
        if f.normal.dot(Vector(want)) < 0:
            f.normal_flip()
    for c, cells in groups.items():
        bm, seen = bmesh.new(), {}
        for i, j in cells:
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            face(bm, seen, [((0,) + p, g[p]) for p in q], n[i, j])
            mid = sum(g[p] for p in q) / 4
            for a, b in ((q[0], q[1]), (q[1], q[2]), (q[2], q[3]), (q[3], q[0])):
                edge = (a[0] == b[0] and a[0] in (0, nu - 1)) or (a[1] == b[1] and a[1] in (0, nv - 1))
                if edge:
                    face(bm, seen, [((2,) + a, g[a]), ((2,) + b, g[b]), ((3,) + b, back[b]), ((3,) + a, back[a])], (g[a] + g[b]) / 2 - mid)
        pen.add(bm, c)
    if lining:
        bm, seen = bmesh.new(), {}
        for i in range(nu - 1):
            for j in range(nv - 1):
                face(bm, seen, [((1,) + p, back[p]) for p in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))], -n[i, j])
        pen.add(bm, lining)


def normal(at, u, t, out):
    e = .01
    n = (at(u + e, t) - at(u - e, t)).cross(at(u, min(t + e, 1)) - at(u, max(t - e, 0)))
    n = n.normalized() if n.length > 1e-9 else Vector(out)
    return n if n.dot(Vector(out)) >= 0 else -n


def braid(pen, at, path, out, width, color, lift=.006, thick=.010):
    """A flat band sewn on the cloth at(u, t), along (u, t) points."""
    ns = [normal(at, u, t, out(u) if callable(out) else out) for u, t in path]
    pen.add(vm.ribbon([at(u, t) + n * lift for (u, t), n in zip(path, ns)], ns, width, thick), color)


def line(a, b, n=12):
    return [(lerp(a[0], b[0], i / n), lerp(a[1], b[1], i / n)) for i in range(n + 1)]


def collar(pen, pt, bands, n=32, seam=None):
    """A broad collar of raised rings: pt(deg, t, lift), bands (t0, t1, color,
    lift) from the neck out."""
    for t0, t1, paint, up in bands:
        bm, rows = bmesh.new(), []
        for i in range(n):
            a = 360 * i / n
            rows.append([bm.verts.new(q) for q in (pt(a, t0, -.006), pt(a, t0, up), pt(a, t1, up), pt(a, t1, -.006))])
        for i in range(n):
            for q in range(3):
                bm.faces.new((rows[i][q], rows[(i + 1) % n][q], rows[(i + 1) % n][q + 1], rows[i][q + 1]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        if sum(f.normal.y for f in bm.faces) < 0:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        pen.add(bm, paint, flat=paint != "team")
    under = [[pt(360 * i / n, q, -.006) for q in (1.0, .5, 0)] for i in range(0, n + 1, 2)]
    pen.add(k.shell(under, .006)[0], GOLD_DK)


def drops(pen, pt, t0, t1, colors, n=26, r=.0145):
    """Drop beads along a collar's edge."""
    made = {}
    for i in range(n):
        a = 360 * (i + .5) / n
        p, q = pt(a, t0, .004), pt(a, t1, .004)
        d = (q - p).normalized()
        m = k.place(p + d * r * 1.2, Vector((math.sin(math.radians(a)), .7, math.cos(math.radians(a)))))
        made.setdefault(colors[i % len(colors)], []).append(vm.moved(vm.ellipsoid(r, r * 1.7, r * .7, 5, 4), m))
    for c, parts in made.items():
        pen.add(vm.merge(*parts), c)


def beads(pen, points, r, colors, squash=1.0, segs=6):
    made = {}
    for i, p in enumerate(points):
        made.setdefault(colors[i % len(colors)], []).append(vm.moved(vm.ellipsoid(r, r * squash, r, segs, 4), tr(*p)))
    for c, parts in made.items():
        pen.add(vm.merge(*parts), c)


def bell(pen, at, r, turn=None):
    """A camel bell hanging from `at`."""
    m = tr(*at) @ (turn if turn is not None else rot())
    pen.add(vm.lathe([(r * 1.02, -r * 1.9), (r * 1.1, -r * 1.75), (r * .80, -r * 1.25), (r * .66, -r * .60), (r * .30, -r * .25), (.0, -r * .2)], 12), GOLD + "m", m)
    pen.add(vm.torus(r * .22, r * .09, 8, 5), GOLD_DK + "mn", m @ tr(0, -r * .10, 0) @ rot(x=90))
    pen.add(vm.ellipsoid(r * .30, r * .34, r * .30, 7, 5), GOLD_DK + "mn", m @ tr(0, -r * 2.0, 0))


def tassel(pen, at, ln, color, cap=GOLD + "mn", turn=None):
    m = tr(*at) @ (turn if turn is not None else rot())
    r = ln * .20
    pen.add(vm.ellipsoid(r * .72, r * .72, r * .72, 7, 5), cap, m)
    pen.add(vm.lathe([(r * 1.05, -ln), (r * .92, -ln * .55), (r * .5, -r * .5)], 8), color, m)


def fringe(pen, points, ln, color, w=.012):
    """Short strands along a line, as one piece."""
    parts = []
    for p in points:
        p = Vector(p)
        parts.append(vm.moved(k.bar(w, ln, w * .7), tr(p.x, p.y - ln / 2, p.z)))
    pen.add(vm.merge(*parts), color, flat=True)


def star(r, n=8, inner=.55, thick=.012):
    """An eight-pointed tile star facing +Z."""
    pts = [((r if i % 2 == 0 else r * inner) * math.sin(math.pi * i / n), (r if i % 2 == 0 else r * inner) * math.cos(math.pi * i / n)) for i in range(n * 2)][::-1]
    return vm.slab(pts, thick, 0)


def wrapped(at, bm, u, t, out, size=1.0, lift=.008, mid=(0, 0)):
    """Lays a flat piece (x right, y up, z out) on the cloth at (u, t)."""
    p = at(u, t)
    n = normal(at, u, t, out)
    return vm.moved(bm, k.place(p + n * lift, n) @ vm.scl(size, size, size))


def cobra(pen, base, h=.10, s=1.0, color=GOLD):
    """The cobra of the brow, rearing from `base`."""
    b = Vector(base)
    path = [b + Vector(v) * s for v in ((0, -.012, -.010), (0, h * .28, .026), (0, h * .62, .018), (0, h * .86, .020), (0, h * .98, .048))]
    pen.add(vm.tube(k_smooth(path), .012 * s, 7, taper([.011, .013, .012, .013, .005], len(k_smooth(path)), s)), color + "m")
    hood = [(0, -.036), (.024, -.012), (.027, .012), (.016, .034), (-.016, .034), (-.027, .012), (-.024, -.012)]
    pen.add(vm.moved(vm.slab([(x * s, y * s) for x, y in hood], .012 * s, .003), tr(*(b + Vector((0, h * .55, .026) ) * s)) @ rot(x=-8)), color + "m", flat=True)
    pen.add(vm.moved(vm.ellipsoid(.008 * s, .020 * s, .006 * s, 6, 5), tr(*(b + Vector((0, h * .55, .034)) * s))), TEAL + "n")


def k_smooth(pts, per=4):
    from skinkit import curve
    return curve([Vector(p) for p in pts], per)


def taper(vals, n, s=1.0):
    return [float(np.interp(i / (n - 1), [j / (len(vals) - 1) for j in range(len(vals))], vals)) * s for i in range(n)]


def lantern(pen, flame, at=(0, 0, 0), s=1.0, sides=6):
    """A pierced brass lantern hanging from `at` on its chain; about .34 s tall."""
    m = tr(*at) @ vm.scl(s, s, s)
    links = [vm.moved(vm.torus(.010, .0036, 7, 4), tr(0, -.012 - .021 * i, 0) @ rot(y=90 * (i % 2)) @ rot(x=90)) for i in range(4)]
    pen.add(vm.merge(*links), GOLD_DK + "mn", m)
    pen.add(vm.lathe([(.074, -.158), (.080, -.150), (.052, -.122), (.044, -.102), (.018, -.090), (.0, -.086)], sides), GOLD + "m", m, flat=True)
    pen.add(vm.lathe([(.020, -.300), (.060, -.284), (.068, -.272), (.060, -.262)], sides), GOLD + "m", m, flat=True)
    pen.add(vm.lathe([(.050, -.266), (.060, -.210), (.056, -.156)], sides), flame, m, flat=True)
    ribs = []
    for i in range(sides):
        a = 2 * math.pi * i / sides
        ribs.append(vm.tube([(math.cos(a) * r, y, math.sin(a) * r) for r, y in ((.055, -.268), (.066, -.210), (.062, -.154))], .0055, 4))
    pen.add(vm.merge(*ribs), GOLD_DK + "m", m)
    pen.add(vm.ellipsoid(.013, .020, .013, 6, 5), GOLD + "mn", m @ tr(0, -.312, 0))


def slim(b, most, small=90, floor=.35):
    """Brings the whole skin under `most` triangles: every piece over `small`
    gives up the same share, the least noticeable corners first."""
    import bpy
    size = lambda p: sum(len(f.verts) - 2 for f in p["bm"].faces)
    big = [p for p in b.pieces if size(p) > small and not p.get("keep")]
    total, over = sum(size(p) for p in b.pieces), sum(size(p) for p in big)
    ratio = max((most - (total - over)) / max(over, 1), floor)
    if ratio >= 1:
        return
    for p in big:
        me = bpy.data.meshes.new("slim")
        bmesh.ops.triangulate(p["bm"], faces=p["bm"].faces)
        p["bm"].to_mesh(me)
        ob = bpy.data.objects.new("slim", me)
        bpy.context.scene.collection.objects.link(ob)
        mod = ob.modifiers.new("d", "DECIMATE")
        mod.ratio = max(ratio, small / size(p))
        done = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        p["bm"].clear()
        p["bm"].from_mesh(done)
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(me)
