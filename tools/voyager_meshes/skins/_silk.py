"""Cloth, bells, blades and other dance and festival pieces for the Sun And
Dance skins. Shapes are bmeshes in Godot's axes; `Pleats` is a turned skirt
with real folds that trims, hems and team bands can follow.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def flat(h):
    c = rgb(h)
    return lambda co: c


def blend(a, b, t):
    return tuple(lerp(x, y, t) for x, y in zip(a, b))


def ramp(stops, t):
    """The color at t (0..1) of a list of "RRGGBB"."""
    t = min(max(t, 0.0), 1.0) * (len(stops) - 1)
    i = min(int(t), len(stops) - 2)
    return blend(rgb(stops[i]), rgb(stops[i + 1]), t - i)


def fade(stops, a, b, axis=1):
    """Paint running through `stops` from a to b along an axis."""
    return lambda co: ramp(stops, (co[axis] - a) / (b - a))


class Pleats:
    """A skirt: rings [(y, rx, rz)] from the waist down, `folds` pleats that
    deepen to `deep` (share of the radius) and lean round by `swirl` degrees."""

    def __init__(self, rings, folds, deep=.05, swirl=0.0, sharp=.35, hem=0.0):
        self.rings, self.folds, self.deep, self.swirl, self.sharp, self.hem = rings, folds, deep, swirl, sharp, hem

    def at(self, deg, t, lift=0.0):
        """A point: degrees from the front (90 is her left), t 0 waist .. 1 hem."""
        x = t * (len(self.rings) - 1)
        i = min(int(x), len(self.rings) - 2)
        y, rx, rz = (lerp(p, q, x - i) for p, q in zip(self.rings[i], self.rings[i + 1]))
        a = math.radians(deg)
        w = math.cos(a * self.folds)
        w = w + self.sharp * math.cos(a * self.folds * 2)
        f = 1 + self.deep * smoothstep(0, .8, t) * w
        b = a + math.radians(self.swirl) * t ** 1.3
        n = Vector((math.sin(b) / rx, 0, math.cos(b) / rz)).normalized()
        return Vector((rx * f * math.sin(b), y - self.hem * t * w, rz * f * math.cos(b))) + n * lift

    def cloth(self, a0=0, a1=360, t0=0.0, t1=1.0, cols=None, rows=6, lift=0.0, thick=.012):
        """(outside, lining) between two angles and two heights."""
        cols = cols or int(self.folds * 4 * abs(a1 - a0) / 360)
        return k.shell([[self.at(lerp(a0, a1, i / cols), lerp(t0, t1, j / rows), lift) for j in range(rows + 1)] for i in range(cols + 1)], thick)

    def line(self, t, lift=.004, a0=0, a1=360, cols=None):
        cols = cols or int(self.folds * 4 * abs(a1 - a0) / 360)
        return [self.at(lerp(a0, a1, i / cols), t, lift) for i in range(cols + 1)]

    def cord(self, t, r=.007, lift=.004, a0=0, a1=360, sides=3):
        """A cord sewn round the skirt."""
        full = abs(a1 - a0) >= 360
        pts = self.line(t, lift, a0, a1)
        return k.sweep(pts[:-1] if full else pts, (0, 1, 0), k.ring_pts(r, r, sides), close=full)

    def thread(self, deg, t0, t1, w=.012, lift=.006, n=8, bend=0.0, widths=None):
        """A line of thread running down it."""
        pts = [self.at(deg + bend * (i / (n - 1)) ** 1.5, lerp(t0, t1, i / (n - 1)), lift) for i in range(n)]
        nr = [Vector((p.x, 0, p.z)).normalized() for p in pts]
        return vm.ribbon(pts, nr, w, .008, widths)


def streamer(points, side, widths, thick=.007, curl=None):
    """A strip of silk along `points`, wide along `side`. Two-sided, closed."""
    n = len(points)
    if not isinstance(widths, (list, tuple)):
        widths = [widths] * n
    pts = smooth(points, 3)
    m = len(pts)
    w = [widths[min(int(i / (m - 1) * (n - 1)), n - 2)] for i in range(m)]
    for i in range(m):
        x = i / (m - 1) * (n - 1)
        j = min(int(x), n - 2)
        w[i] = lerp(widths[j], widths[j + 1], x - j)
    return k.sweep(pts, side, [[(q * .5, thick * .5), (-q * .5, thick * .5), (-q * .5, -thick * .5), (q * .5, -thick * .5)] for q in w])


def smooth(pts, per=4):
    pts = [Vector(p) for p in pts]
    if len(pts) < 3:
        return pts
    out = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for j in range(per):
            t = j / per
            out.append(b + (c - a) * (t / 2) + (a * 2 - b * 5 + c * 4 - d) * (t * t / 2) + (b * 3 - a - c * 3 + d) * (t ** 3 / 2))
    return out + [pts[-1]]


def badge(outline, thick=.008):
    """A thin sewn-on shape facing +Z: a face and its edge, no back."""
    bm = bmesh.new()
    top = [bm.verts.new((x, y, thick)) for x, y in outline]
    low = [bm.verts.new((x, y, 0)) for x, y in outline]
    bm.faces.new(top)
    for i in range(len(top)):
        bm.faces.new((top[i], low[i], low[(i + 1) % len(top)], top[(i + 1) % len(top)]))
    return bm


def moon(r, cut=.42, n=6):
    """The outline of a crescent, few points."""
    a = [math.radians(65 + (230 / n) * i) for i in range(n + 1)]
    out = [(r * math.cos(t), r * math.sin(t)) for t in a]
    mid = [(r * cut * math.cos(t) * .9 + r * .22, r * .72 * math.sin(t)) for t in a[1:-1]]
    return out + mid[::-1]


def bell(pen, at, r, gold="E3B04B", dark="3A2208", n=9, small=False):
    """A round festival bell with its slot, hanging at `at` (its top)."""
    m = tr(*at) @ tr(0, -r * 1.05, 0)
    if small:
        pen.add(vm.ellipsoid(r, r * 1.05, r, 6, 4), gold + "m", m)
        return
    pen.add(vm.ellipsoid(r, r, r, n, 6), gold + "m", m)
    pen.add(vm.torus(r * .98, r * .14, n, 4), gold + "mn", m @ tr(0, r * .05, 0))
    pen.add(k.bar(r * 1.5, r * .22, r * .34), dark + "n", m @ tr(0, -r * .82, 0))


def tassel(pen, at, length, r, silk, cap="E3B04Bm", n=7):
    """A silk tassel with a gold cap, hanging from `at`."""
    m = tr(*at)
    pen.add(vm.lathe([(r * .35, 0), (r * .85, -r * .5), (r * .9, -r * 1.3)], n), cap, m)
    pen.add(vm.lathe([(r * .75, -r * 1.2), (r * .95, -length * .55), (r * 1.25, -length * .95), (r * 1.0, -length)], n), silk, m)


def blade(outline, front, back, peak=None, shrink=.72, w=.005):
    """A faceted plate standing in XY: outline [(x, y)], a ridge at `peak`."""
    return k.shard(k.slate(outline, front, back, peak, shrink), w)


def ray(length, wide, thick=.03, tip=.004, root=.6, w=.003):
    """A metal sun ray along +Y from the origin, ridged down the middle."""
    pts = [(-wide * root, 0), (wide * root, 0), (wide, length * .32), (tip, length), (-tip, length), (-wide, length * .32)]
    ridge = [(0, 0), (0, length * .32), (0, length * .9)]
    out = [Vector((x, y, z)) for x, y in pts for z in (thick * .12, -thick * .12)]
    out += [Vector((x, y, s * thick * h)) for s in (.5, -.5) for (x, y), h in zip(ridge, (.8, 1, .2))]
    return k.shard(out, w)


def field_mesh(field, center, cols, rows, reach=.4, top=84, front=None):
    yaws, pitches = k.turn(cols, rows, top)
    if front is not None:
        yaws = k.dense_front(*front)
    return k.sculpt(field, center, yaws, pitches, reach=reach)


def facets(bm_faces, center, gap=.86, thick=.02, lift=0.0, w=.003):
    """Turns polygons (lists of points round `center`) into separate cut
    plates with gaps between them, for a shell of broken glass."""
    out = []
    for f in bm_faces:
        pts = [Vector(p) for p in f]
        mid = sum(pts, Vector()) / len(pts)
        n = Vector()
        for a, b in zip(pts, pts[1:] + pts[:1]):
            n += (a - mid).cross(b - mid)
        n.normalize()
        if n.dot(mid - Vector(center)) < 0:
            n = -n
        low = [mid + (p - mid) * gap for p in pts]
        high = [mid + (p - mid) * gap * .80 + n * thick for p in pts]
        out.append(k.shard([p + n * lift for p in low + high], w))
    return out


def mirrored(bm):
    return vm.moved(bm, vm.scl(-1, 1, 1))


def outside(bm, axis=(0, 0)):
    """Turns an open tube's faces away from the upright line through `axis`."""
    bm.normal_update()
    if sum((f.normal.x * (f.calc_center_median().x - axis[0]) + f.normal.z * (f.calc_center_median().z - axis[1])) * f.calc_area() for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def inside(bm, axis=(0, 0)):
    """The same, facing in: a lining."""
    outside(bm, axis)
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm
