"""Tardigrade's body for his higher tier skins: the same soft hide in other
colors and folds, and things laid on it (scales, straps, a blanket). Written,
like his default body, in the design's space: he faces -Y, Z up, 2 m tall;
`t.put` moves it to the game's."""

import math
import random

import bmesh
import numpy as np
import vm
from skins._sea_life import Paint, blend, ramp, rgb
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import tardigrade as t

INKED, PLAIN = t.INKED, t.PLAIN
# The line along his back from the brow to the rump, inside the body.
SPINE = [(-.60, 1.54), (-.34, 1.44), (-.10, 1.24), (.20, 1.02), (.55, .80), (.90, .58), (1.10, .50)]


def colors(**named):
    """Sets the default body's own colors (MOSS="6F8C34" ...) for this build."""
    for name, h in named.items():
        setattr(t, name, k.srgb(h))


class Hide(t.Hide):
    """The hide with folds `amp` deep, and shapes of its own added by more()."""

    def __init__(self, b, amp=.013, throat=True):
        super().__init__(b)
        self.b, self.amp, self.throat = b, amp, throat

    def more(self, node, f, color, melt=.05):
        self.parts.append((self.b.bone(node), f, k.srgb(color), melt))
        return self

    def field(self, p, trunk=False):
        d = None
        for bone, f, _, m in self.parts:
            if trunk and bone not in (self.body, self.chest, self.head):
                continue
            d = f(p) if d is None else k.su(d, f(p), m)
        g = self.folds(p)
        d = d - self.amp * (1 - np.abs(np.minimum(g, 0)) ** 1.5 * 1.7)
        if self.throat:
            d = k.ss(d, k.ell(p, (0, -1.06, 1.435), (.088, .16, .088)), .02)
        return np.maximum(d, .004 - p[:, 2])

    def mesh(self, tris=8000, step=.034, lo=(-1.0, -1.30, -.06), hi=(1.0, 1.52, 1.98)):
        return t.skin(self.field, lo, hi, step, tris)

    def add(self, tris=8000, paint=None, role=INKED, step=.034):
        t.put(self.b, self.mesh(tris, step), role, self.weights, color=paint or self.paint)

    # ------------------------------------------------------------ on its surface
    def land(self, centers, ways, trunk=False, start=.95):
        """Where rays from outside toward `centers` against `ways` meet the
        hide: (points, normals), as arrays."""
        c, d = np.array(centers, float), np.array(ways, float)
        d /= np.linalg.norm(d, axis=1)[:, None]
        r = np.full(len(c), float(start))
        for _ in range(110):
            r -= np.clip(self.field(c + d * r[:, None], trunk), -.01, .03) * .8
        p = c + d * r[:, None]
        return p, self.normal(p, trunk)

    def normal(self, p, trunk=False):
        e = .006
        n = np.stack([self.field(p + np.eye(3)[i] * e, trunk) - self.field(p - np.eye(3)[i] * e, trunk) for i in range(3)], 1)
        return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-9)

    def back(self, s, deg, trunk=True):
        """Points on his back: `s` 0 (brow) to 1 (rump), `deg` round from the
        spine (0) to his left (90). Lists of the same length. Returns (points,
        normals, the way to the tail)."""
        s = np.clip(np.array(s, float), 0, 1) * (len(SPINE) - 1)
        i = np.minimum(s.astype(int), len(SPINE) - 2)
        sp = np.array(SPINE)
        f = (s - i)[:, None]
        at = sp[i] * (1 - f) + sp[i + 1] * f
        g = np.gradient(np.array([sp[min(j, len(sp) - 1)] for j in range(len(sp))]), axis=0)
        way = g[i] * (1 - f) + g[i + 1] * f
        way /= np.linalg.norm(way, axis=1)[:, None]
        a = np.radians(np.array(deg, float))
        up = np.stack([-way[:, 1], way[:, 0]], 1)
        c = np.stack([np.zeros(len(at)), at[:, 0], at[:, 1]], 1)
        d = np.stack([np.sin(a), up[:, 0] * np.cos(a), up[:, 1] * np.cos(a)], 1)
        p, n = self.land(c, d, trunk)
        return p, n, np.stack([np.zeros(len(at)), way[:, 0], way[:, 1]], 1)

    def sheet(self, s0, s1, deg0, deg1, ns, nd, lift, thick=.02):
        """A cloth on his back between two places along it: (outside, inside)."""
        ss, dd = np.meshgrid(np.linspace(s0, s1, ns), np.linspace(deg0, deg1, nd), indexing="ij")
        p, n, _ = self.back(ss.ravel(), dd.ravel())
        q = (p + n * lift).reshape(ns, nd, 3)
        for _ in range(2):  # taut over the folds
            q[1:-1] = q[1:-1] * .5 + (q[2:] + q[:-2]) * .25
            q[:, 1:-1] = q[:, 1:-1] * .5 + (q[:, 2:] + q[:, :-2]) * .25
        return q


class Lifted:
    """A hide that says its surface lies `up` further out, for straps that go
    over scales or a coat."""

    def __init__(self, h, up):
        self.h, self.up = h, up
        self.body, self.chest, self.head, self.weights = h.body, h.chest, h.head, h.weights

    def on(self, center, d, lift=.0):
        return self.h.on(center, d, lift + self.up)


def cloth(q, thick, color):
    """A bmesh from a grid of points, closed at its edges. `color(i, j)` gives
    each stripe's color: rows of another color do not share their points, so
    stripes stay sharp. Returns [(bmesh, color)]."""
    ns, nd = q.shape[:2]
    n = np.cross(np.gradient(q, axis=0), np.gradient(q, axis=1))
    n /= np.linalg.norm(n, axis=2)[:, :, None] + 1e-9
    mid = q.reshape(-1, 3).mean(0) - np.array([0, 0, .5])
    if ((q - mid) * n).sum() < 0:
        n = -n
    by = {}
    for i in range(ns - 1):
        for j in range(nd - 1):
            by.setdefault(color(i, j), []).append((i, j))
    out = []
    for c, cells in by.items():
        bm, have = bmesh.new(), {}

        def v(i, j, low):
            if (i, j, low) not in have:
                have[i, j, low] = bm.verts.new(q[i, j] - (n[i, j] * thick if low else 0))
            return have[i, j, low]
        mine = set(cells)
        for i, j in cells:
            f = bm.faces.new((v(i, j, 0), v(i + 1, j, 0), v(i + 1, j + 1, 0), v(i, j + 1, 0)))
            f.normal_update()
            if f.normal.dot(Vector(n[i, j])) < 0:
                f.normal_flip()
            for a, e, o in (((i, j), (i, j + 1), (i - 1, j)), ((i + 1, j), (i + 1, j + 1), (i + 1, j)), ((i, j), (i + 1, j), (i, j - 1)), ((i, j + 1), (i + 1, j + 1), (i, j + 1))):
                if o in mine or (0 <= o[0] < ns - 1 and 0 <= o[1] < nd - 1):
                    continue
                g = bm.faces.new((v(*a, 0), v(*e, 0), v(*e, 1), v(*a, 1)))
                g.normal_update()
                way = Vector((q[a] + q[e]) / 2 - (q[i, j] + q[i + 1, j + 1]) / 2)
                if g.normal.dot(way) < 0:
                    g.normal_flip()
        out.append((bm, c))
    return out


def scale(bm, paint, p, n, down, w, ln, dark, light, lift=.30, ridge=True, blunt=.0):
    """One horny scale, `w` wide and `ln` long, its root under the scale above
    it, a keel down the middle and a thick free edge."""
    p, n, down = Vector(p), Vector(n).normalized(), Vector(down)
    down = (down - n * down.dot(n)).normalized()
    side = n.cross(down)
    h = lift * w
    at = lambda x, y, z, c: paint.vert(bm, p + side * x * w + down * y * ln + n * z, c)
    mid = blend(dark, light, .55)
    edge = blend(light, (1, 1, 1), .16)
    top = at(0, -.50, -.004, dark)
    a = [at(-.40, -.34, .001, dark), at(-.52, .06, h * .45, mid), at(-.34, .34, h * .66, light), at(-.20 * (1 if blunt else .3), .50, h * .74, edge)]
    e = [at(.40, -.34, .001, dark), at(.52, .06, h * .45, mid), at(.34, .34, h * .66, light), at(.20 * (1 if blunt else .3), .50, h * .74, edge)]
    m = [at(0, -.10, h * 1.02, mid), at(0, .26, h * 1.10, light)]
    fs = [(top, m[0], a[0]), (top, e[0], m[0]), (a[0], m[0], a[1]), (e[0], e[1], m[0]), (a[1], m[0], m[1]), (e[1], m[1], m[0]),
          (a[1], m[1], a[2]), (e[1], e[2], m[1]), (a[2], m[1], a[3]), (e[2], e[3], m[1]), (a[3], m[1], e[3])]
    low = [paint.vert(bm, q.co - n * h * .42, dark) for q in (a[1], a[2], a[3], e[3], e[2], e[1])]
    rim = [a[1], a[2], a[3], e[3], e[2], e[1]]
    for i in range(5):
        fs.append((rim[i], rim[i + 1], low[i + 1], low[i]))
    c = p + down * ln * .1 - n * h
    for f in fs:
        g = bm.faces.new(f)
        g.normal_update()
        if g.normal.dot(g.calc_center_median() - c) < 0:
            g.normal_flip()


def globe(r, squash, rows, per, dark, light, seed=1, w=1.0, turn=0.0, lift=.30, tail=None):
    """A ball of shut scales rolling round X (the design's axes), `r` its
    radius and `squash` how much flatter it is at the sides: (bmesh, paint)."""
    bm, paint, rnd = bmesh.new(), Paint(), random.Random(seed)
    # Rings of scales from side to side; each points round the way he rolls.
    for i in range(rows):
        lat = math.radians(-90 + 180 * (i + .5) / rows)
        n = max(3, int(round(per * math.cos(lat))))
        width = math.pi * r / rows * 1.32 * w
        for j in range(n):
            a = 2 * math.pi * (j + (.5 if i % 2 else 0)) / n + turn
            d = Vector((math.sin(lat), math.cos(lat) * math.cos(a), math.cos(lat) * math.sin(a)))
            p = Vector((d.x * r * squash, d.y * r, d.z * r))
            nn = Vector((d.x / squash, d.y, d.z)).normalized()
            down = Vector((0, -math.sin(a), math.cos(a)))
            v = rnd.uniform(.86, 1.10)
            lt = light[(i + j) % len(light)] if isinstance(light, (list, tuple)) and isinstance(light[0], (list, tuple)) else light
            scale(bm, paint, p, nn, down, width, 2 * math.pi * r * math.cos(lat) / n * 1.55, tuple(min(c * v, 1) for c in dark), tuple(min(c * v, 1) for c in lt), lift)
    return bm, paint


BALL = vm.scl(t.S, t.S, t.S) @ rot(x=-90)


def on_ball(s, node, bm, role, color=None, m=None, **kw):
    """Adds a piece written in the design's axes to _ball or _husk."""
    s.b.add(bm, role, s.b.bone(node), at=node, local=BALL @ m if m is not None else BALL, color=color, **kw)


def team_hubs(s, node, x, r=.058, dark="20242C"):
    """A team light at either side of a ball, and a ring of them round it."""
    for q in (1, -1):
        on_ball(s, node, vm.ellipsoid(.020, r * 1.45, r * 1.45, 12, 6), PLAIN, t.flat(dark), tr(x * q - .008 * q, 0, 0))
        on_ball(s, node, vm.ellipsoid(.022, r, r, 12, 6), "team", None, tr(x * q, 0, 0), ao=False)


def tapered(points, radii, segs=10):
    return vm.tube([Vector(p) for p in points], .01, segs, radii)


def along(b, nodes, stations, width=.10):
    """Weights for a tail through design points `stations` (one for each node's
    joint, then its tip), the first node before the first joint."""
    bones = [b.bone(n) for n in nodes]
    pts = [t.G @ Vector(p) for p in stations]

    def fn(co):
        best = (9.0, 0.0)
        for i in range(len(pts) - 1):
            d = pts[i + 1] - pts[i]
            u = (co - pts[i]).dot(d) / d.dot(d)
            u = min(max(u, 0 if i else -1), 1)
            best = min(best, ((co - pts[i] - d * u).length, i + u))
        a = best[1]
        i = min(max(int(math.floor(a + .5)), 0), len(bones) - 1)
        w = smoothstep(i - .30, i + .30, a) if i else 1.0
        return {bones[i]: 1.0} if i == 0 or w >= 1 else {bones[i - 1]: 1 - w, bones[i]: w}
    return fn


def lights(b, h):
    """The team's lights on his chest and over his tail, as on the default body."""
    for x in (1, -1):
        q = h.on((0, -.05, 1.14), (.55 * x, -.80, .10), .012)
        t.put(b, t.lump(.150, .030, .046, .008), "team", h.weights, m=tr(*q) @ rot(z=38 * x) @ rot(x=-40), ao=False)
    q = h.on((0, .9, .55), (0, .75, .66), .020)
    t.put(b, t.lump(.26, .030, .050, .010), "team", h.body, m=tr(*q) @ rot(x=-42), ao=False)
    t.put(b, t.lump(.32, .024, .090, .010), INKED, h.body, m=tr(*(q + Vector((0, -.010, -.008)))) @ rot(x=-42), color=t.flat("20242C"))
