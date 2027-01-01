"""Torpor's four wings for her skins: broad sheets in two joints that bend
softly between them, painted, frilled, pleated or cut out with pictures
(Ghost Orchid, Queen Of Dreams, Knitwear, Porch Light)."""

import math

import bmesh
import vm
from skins import _night_wings as nw
from vm import Vector, lerp, rot, scl, smoothstep, tr

# Outlines for her left side, from the leading edge round to the body.
FORE = [(.02, .08), (.27, .58), (.56, 1.00), (.84, 1.12), (1.05, .97), (1.10, .66), (1.02, .34), (.80, .10), (.50, -.06), (.22, -.08), (.0, -.04)]
HIND = [(.04, .03), (.34, .08), (.66, .01), (.85, -.18), (.86, -.46), (.70, -.73), (.45, -.88), (.22, -.79), (.08, -.48), (.0, -.06)]
NODES = (("_wing_f[%d]", "_tip_f[%d]", .46, .82), ("_wing_h[%d]", "_tip_h[%d]", .34, .64))


class Sail(nw.Wing):
    """A wing whose margin may be frilled: `frill` meters high, `waves` along it."""

    def __init__(self, edge, cup=.07, veins=7, pleat=.0, scallop=.04, thick=.012, frill=0.0, waves=9, per=5):
        super().__init__(edge, (0, 0), cup, veins, pleat, scallop, thick, per)
        self.frill, self.waves = frill, waves

    def at(self, u, v, lift=0.0):
        p = super().at(u, v, lift)
        if self.frill:
            p.z += self.frill * math.sin(u * 2 * math.pi * self.waves) * smoothstep(.45, 1.0, v) * smoothstep(0, .08, u) * smoothstep(1, .92, u)
        return p

    def build(self, pen, *a, **kw):
        """As every wing, but the margin's own cord does not darken it."""
        n = len(pen.b.pieces)
        super().build(pen, *a, **kw)
        for p in pen.b.pieces[n:]:
            p["ao"] = False

    def z(self, x, y):
        r = math.hypot(x, y) / self.size
        return -self.cup * r * r

    def cut(self, pts, color, lift=.004, both=True):
        """A flat picture piece on the wing, on both sides: `pts` in its plane.
        A large one is cut across where the wing bends."""
        for way in (1, -1) if both else (1,):
            bm = bmesh.new()
            f = bm.faces.new([bm.verts.new((x, y, self.z(x, y) + way * (self.thick / 2 + lift))) for x, y in pts])
            bm.normal_update()
            if f.normal.z * way < 0:
                bmesh.ops.reverse_faces(bm, faces=[f])
            xs = [p[0] for p in pts]
            for at in (.40, .55, .70) if max(xs) - min(xs) > .12 else ():
                if min(xs) + .02 < at < max(xs) - .02:
                    bmesh.ops.bisect_plane(bm, geom=[*bm.verts, *bm.edges, *bm.faces], plane_co=(at, 0, 0), plane_no=(1, 0, 0))
            for v in bm.verts:
                v.co.z = self.z(v.co.x, v.co.y) + way * (self.thick / 2 + lift)
            bmesh.ops.triangulate(bm, faces=bm.faces)
            self.pen.add(vm.moved(bm, self.place), color)

    def dot(self, x, y, r, color, lift=.004, n=10, r0=0.0, squash=1.0):
        a = [2 * math.pi * i / n for i in range(n)]
        self.cut([(x + r * math.cos(t), y + r * squash * math.sin(t)) for t in a], color, lift)

    def star(self, x, y, r, color, lift=.005, points=4, inner=.36, turn=0.0):
        t = [math.pi / 2 + turn + math.pi * i / points for i in range(points * 2)]
        self.cut([(x + (r if i % 2 == 0 else r * inner) * math.cos(a), y + (r if i % 2 == 0 else r * inner) * math.sin(a)) for i, a in enumerate(t)], color, lift)

    def rimmed(self, r, color, n=40, segs=5):
        """A cord all round the margin, which carries the outline."""
        pts = [self.at(i / n, 1.0) for i in range(n + 1)]
        self.pen.add(vm.moved(vm.tube(pts, r, segs), self.place), color)


def pens(s, i, kind):
    """The pen for one wing (0 left, 1 right; kind 0 fore, 1 hind): what it
    adds swings on the wing and bends out to the tip. Without tip pivots it
    is rigid."""
    root, tip, a, c = NODES[kind]
    if (tip % i) not in s.b.joints:
        return s.on(root % i)
    r, t = s.b.bone(root % i), s.b.bone(tip % i)

    def rule(co):
        w = smoothstep(a, c, math.hypot(co[0], co[1]))
        return {r: 1 - w, t: w} if 0 < w < 1 else {t if w else r: 1.0}
    return s.on(root % i, rule)


def each(s):
    """(index, side, kind, pen) of the four wings."""
    for i, side in ((0, 1), (1, -1)):
        for kind in (0, 1):
            yield i, side, kind, pens(s, i, kind)


def tendril(pen, pts, r, color, segs=5, tip=.3, ink=True):
    from skinkit import curve
    p = curve([Vector(q) for q in pts], 4)
    n = len(p) - 1
    bm = vm.tube(p, r, segs, [r * lerp(1, tip, i / n) for i in range(n + 1)])
    if ink:
        pen.add(bm, color)
    else:
        nw.soft(pen, bm, color, None, (0, 0, 0))
