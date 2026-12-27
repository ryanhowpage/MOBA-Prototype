"""A bird's plumage for a human in a sealed suit: open wings in two or three
joints, feathers laid over a body, bird masks (Hummingbird, Ugly Duckling)."""

import math

import vm
from skins import _night_wings as nw
from voyagers import o6kit as k
from vm import Matrix, Vector, lerp, rot, scl, smoothstep, tr


def lay(p, n, way):
    """Where a feather goes: rooted at `p` on a surface facing `n`, its tip
    pointing `way` along the surface."""
    z = Vector(n).normalized()
    y = -(Vector(way) - z * Vector(way).dot(z)).normalized()
    x = y.cross(z)
    m = Matrix((x, y, z)).transposed().to_4x4()
    m.translation = Vector(p)
    return m


def noise(i, seed=1):
    w = math.sin(i * 12.9898 + seed * 78.233) * 43758.5453
    return w - math.floor(w)


def coat(pen, at, rows, paint, way=(0, -1, 0), flare=9, seed=1, shape=nw.SHORT, skip=None):
    """Rows of small feathers over a surface. at(deg, y) -> (point, normal);
    rows: (y, count, first angle, last angle, length, width). paint(deg, y, r)
    -> (low, high)."""
    q = 0
    for j, (y, n, a0, a1, length, width) in enumerate(rows):
        whole = a1 - a0 >= 359
        for i in range(n):
            q += 1
            r = noise(q, seed)
            a = lerp(a0, a1, (i + (.5 if j % 2 and whole else 0)) / (n if whole else max(n - 1, 1)))
            if skip and skip(a, y):
                continue
            p, nn = at(a, y)
            ln = length * (.88 + .24 * r)
            low, high = paint(a, y, r)
            d = way(a, y) if callable(way) else way
            nw.soft(pen, nw.feather(ln, width, shape, bend=.10 * ln, cup=.16, ridge=.10), nw.plume(ln, low, high), lay(p, nn, d) @ rot(x=-flare) @ rot(z=(r - .5) * 14))


class Wings:
    """One open wing, drawn for the left side in a plane (x out, y up) and
    mirrored for the right. The plane leans: its feathers trail back."""

    def __init__(self, s, i, joints, lean=24, sweep=16, roll=0):
        self.s, self.i, self.side = s, i, -1 if i == 0 else 1
        self.m = scl(self.side, 1, 1) @ rot(y=sweep) @ rot(x=lean) @ rot(z=roll)
        # joints: node name -> how it is written in the rig ("_tips[%d]")
        root = "_wings[%d]" % i
        self.pens = [s.on(root)] + [s.on(j % i, like=root) for j in joints]

    def feather(self, joint, at, angle, length, width, paint, z=0.0, shape=nw.ROUND, tilt=0, bend=0.0, rows=None, ink=True, quill=None):
        """A feather rooted at (x, y), pointing `angle` (0 straight out, 90 up)."""
        m = self.m @ tr(at[0], at[1], z) @ rot(z=angle + 90) @ rot(x=tilt)
        bm = nw.feather(length, width, shape, bend=bend, cup=.12, ridge=.07, thick=.007, rows=rows)
        pen = self.pens[joint]
        if ink:
            pen.add(bm, paint, m)
        else:
            nw.soft(pen, bm, paint, m, (0, 0, 0))
        if quill:
            for up in (1, -1):
                bar = vm.tube([(0, -length * .10, (.07 * width if up > 0 else -.004) + .004 * up), (0, -length * .55, bend * .3 + (.045 * width if up > 0 else -.006) + .005 * up), (0, -length * .90, bend * .81 + .010 * up)], .004, 3, [.0052, .0044, .0016])
                pen.add(bar, quill, m)

    def bone(self, joint, points, radii, color, segs=7):
        self.pens[joint].add(vm.tube([Vector((x, y, z)) for x, y, z in points], radii[0], segs, radii), color, self.m)

    def bar(self, joint, points, r, color):
        self.pens[joint].add(vm.tube([Vector(p) for p in points], r, 5), color, self.m)


def mask(pen, field, center, paint, front=22, back=12, pitches=None, reach=.42):
    pen.add(k.sculpt(field, center, k.dense_front(front, back), pitches or [-72, -56, -42, -30, -19, -8, 3, 14, 26, 39, 54, 72], reach), paint)


def on(field, center, yaw, pitch, lift=0.0, reach=.42):
    p, n = k.on_field(field, center, yaw, pitch, lift, reach)
    return Vector(p), Vector(n)


def normal(field, p, e=.004):
    import numpy as np
    p = np.array(p, float)
    pts = np.array([p + d for d in (np.eye(3) * e)] + [p - d for d in (np.eye(3) * e)])
    v = field(pts)
    return Vector((v[0] - v[3], v[1] - v[4], v[2] - v[5])).normalized()


def eye(pen, p, n, r, glass="var:_visor_mat", rim="17141C", squash=.8, turn=0.0, glint=True):
    """A big dark-rimmed eye of visor glass."""
    m = k.place(p, n) @ rot(z=turn) @ scl(1, squash, 1)
    pen.add(vm.moved(vm.torus(r, r * .20, 18, 6), rot(x=90)), rim, m)
    pen.add(vm.ellipsoid(r * .97, r * .97, r * .42, 14, 8), glass, m)
    if glint:
        pen.add(vm.ellipsoid(r * .20, r * .22, r * .10, 7, 4), "FFFFFFg", m @ tr(-r * .32, r * .36, r * .36))


def petal_flower(pen, m, r, color, heart, n=5, cup=.35):
    """A small open blossom facing +Z."""
    low, high = color
    for i in range(n):
        bm = vm.moved(nw.feather(r, r * .80, nw.BROAD, bend=r * cup, cup=-.10, ridge=.05, thick=.004), rot(z=360 / n * i))
        a = 2 * math.pi * i / n
        nw.soft(pen, bm, lambda co, r=r: tuple(nw.mix(nw.hexes(low), nw.hexes(high), Vector(co).length / r)), m, (0, 0, 0))
    pen.add(vm.ellipsoid(r * .22, r * .22, r * .20, 8, 5), heart, m @ tr(0, 0, r * .08))
