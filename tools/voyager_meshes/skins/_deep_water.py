"""Water, wet stone, planks and rope for the Deep Water skins (Old Faithful,
Tides Of Time, Davy's Locker, Deep King, Solar Clipper).
Shapes come back as bmeshes or (bmesh, paint), in Godot's axes.
"""

import math
import random

import bmesh
import vm
from mathutils import noise
from skins._sea_life import Paint, blend, ramp, rgb, smooth
from vm import Vector, lerp, smoothstep
from voyagers import o6kit as k

FOAM = "F4FEFF"


# ------------------------------------------------------------------ paint

def mottled(stops, f=9.0, seed=0.0, tall=1.0):
    """Clouds of the colors in `stops`, f to the meter; `tall` under 1 draws them out along Y."""
    def fn(co):
        q = Vector((co[0] * f + seed, co[1] * f * tall, co[2] * f))
        return ramp(stops, .5 + .75 * (noise.noise(q) + .4 * noise.noise(q * 2.7)))
    return fn


def grown(base, moss="5E7D3A", low=0.0, high=.3, much=.8, f=8.0, seed=3.0):
    """`base` with moss (or barnacle white, or gold) creeping up from `low` and gone by `high`."""
    c = rgb(moss)

    def fn(co):
        n = noise.noise(Vector((co[0] * f + seed, co[1] * f, co[2] * f)))
        return blend(base(co), c, much * smoothstep(.0, .35, n + .9 * (1 - smoothstep(low, high, co[1])) - .45))
    return fn


def planked(stops=("2C2A22", "5C4A34", "8A7350"), f=30.0, seed=0.0, axis=2):
    """Old wood, its grain along `axis`."""
    def fn(co):
        q = Vector([co[i] * (3.0 if i == axis else f) + seed for i in range(3)])
        return ramp(stops, .5 + .8 * noise.noise(q))
    return fn


# ------------------------------------------------------------------ water

def wet(pen, bm, paint, local=None, ink=False):
    """Adds water: brighter than paint, and without an outline unless asked."""
    if isinstance(paint, str):
        c = rgb(paint)
        paint = lambda co: c
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    pen.b.add(bm, "rgb:FFFFFF+bright" + ("+ink" if ink else ""), pen.w, at=pen.at, local=local, ao=False, color=paint)


def stream(pts, r0, r1, stops=("3FB4D8", "A8ECF6", FOAM), segs=7, flat=.55, side=(1, 0, 0), per=4, streak=1.0):
    """Falling water through `pts`: a ribbed rope of it that breaks up white at
    its end. Returns (bmesh, paint)."""
    line = smooth([Vector(p) for p in pts], per)
    n = len(line) - 1
    bm, paint, loops = bmesh.new(), Paint(), []
    for i, p in enumerate(line):
        d = (line[min(i + 1, n)] - line[max(i - 1, 0)]).normalized()
        s = Vector(side)
        s = (s - d * s.dot(d)).normalized()
        u = d.cross(s)
        t = i / n
        r = lerp(r0, r1, t)
        loop = []
        for j in range(segs):
            a = 2 * math.pi * j / segs
            q = r * (1 + .22 * math.cos(a * 3 + t * 5) + .10 * math.sin(i * 2.1 + j * 1.7))
            c = blend(ramp(stops, t), rgb(FOAM), streak * (.55 if (j + i // 3) % 3 == 0 else 0))
            loop.append(paint.vert(bm, p + s * math.cos(a) * q + u * math.sin(a) * q * flat, c))
        loops.append(loop)
    for a, b in zip(loops, loops[1:]):
        for j in range(segs):
            h = (j + 1) % segs
            bm.faces.new((a[j], a[h], b[h], b[j]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, paint


def drops(points, seed=1, n=6):
    """Beads of water: (point, radius), a little long."""
    rnd = random.Random(seed)
    return vm.merge(*[vm.moved(vm.ellipsoid(r, r * rnd.uniform(1.1, 1.7), r, n, 4), vm.tr(*p) @ vm.rot(z=rnd.uniform(-30, 30))) for p, r in points])


# A breaking wave from the side: (out, up, where on the colors).
BREAKER = [(-.62, 0, .10), (-.40, .34, .28), (-.16, .70, .50), (.10, .94, .85), (.36, 1.0, 1), (.58, .91, 1), (.70, .70, 1), (.57, .76, .95), (.40, .75, .70),
           (.24, .56, .45), (.20, .30, .28), (.34, .08, .12), (.55, 0, .04)]


def wave(line, outs, heights, stops=("0E3A66", "1F78A8", "56C4D8", FOAM), close=False, up=(0, 1, 0), wide=1.0, ragged=.12, seed=2, light=False):
    """A wave breaking along `line` toward `outs` (one per point), `heights` tall
    there. `ragged` tears its lip into fingers. Returns (bmesh, paint)."""
    rnd = random.Random(seed)
    bm, paint, loops = bmesh.new(), Paint(), []
    prof = [q for i, q in enumerate(BREAKER) if not light or i in (0, 2, 4, 6, 8, 10, 12)]
    for p, o, h in zip(line, outs, heights):
        p, o, u = Vector(p), Vector(o).normalized(), Vector(up)
        f = rnd.uniform(-ragged, ragged) * 2
        loop = []
        for x, y, c in prof:
            lip = smoothstep(.2, .7, x) * smoothstep(.5, .7, y)
            loop.append(paint.vert(bm, p + o * h * wide * (x + f * lip) + u * h * (y - .8 * abs(f) * lip), ramp(stops, c)))
        loops.append(loop)
    m = len(prof)
    pairs = list(zip(loops, loops[1:])) + ([(loops[-1], loops[0])] if close else [])
    for a, b in pairs:
        for j in range(m):
            h = (j + 1) % m
            bm.faces.new((a[j], a[h], b[h], b[j]))
    if not close:
        bm.faces.new(loops[0])
        bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm, paint


def ring(rx, rz, y, n, a0=0.0, a1=360.0, rise=None):
    """(points, outward) round an oval, for wave(). Without a1 it closes."""
    whole = abs(a1 - a0) >= 360
    pts, outs = [], []
    for i in range(n):
        a = math.radians(a0 + (a1 - a0) * i / (n if whole else n - 1))
        pts.append(Vector((math.sin(a) * rx, y + (rise(i) if rise else 0), math.cos(a) * rz)))
        outs.append(Vector((math.sin(a) / rx, 0, math.cos(a) / rz)))
    return pts, outs


def pool(rx, rz, deep="1C7FA8", pale="A6F0F4", rings=(.30, .52, .74), n=28, high=.007):
    """Still water in a round bowl, with rings on it."""
    rows = [(0, high)]
    for r in rings:
        rows += [(r - .07, 0), (r, high), (r + .07, 0)]
    rows.append((1.0, 0))
    bm = vm.moved(vm.lathe([(max(r, .001) * rx, y) for r, y in sorted(rows)], n, False, False), vm.scl(1, 1, rz / rx))
    bm.normal_update()
    if sum(f.normal.y for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    c = [rgb(deep), rgb(pale)]
    return bm, lambda co: blend(blend(c[1], c[0], smoothstep(.2, 1.0, math.hypot(co[0] / rx, co[2] / rz))), rgb(FOAM), .8 * smoothstep(high * .45, high, co[1]))


# ------------------------------------------------------------------ faces of rivers

def river(size, light, mid, dark, awake=True, flow=1.0):
    """A bearded river god, as fountains wear him: k.Face with his beard and
    hair in waves, and a mouth for the water when he is awake."""
    st = k.step

    def beard(q):
        x, y, z = q.T
        jaw = st(-.030, -.062, z - x * .55)
        lip = st(-.020, -.008, -abs(z + .058) * 1.0) * 0
        mouth = st(.020, .030, k.np.sqrt(x ** 2 + ((z + .078) * 1.35) ** 2))
        return k.np.clip((jaw + lip) * mouth, 0, 1) * st(.03, -.01, y)

    def hair(q):
        x, y, z = q.T
        return k.np.clip(st(.050, .072, z + .35 * x) + st(.058, .074, x) * st(-.03, .02, z), 0, 1)

    def extra(d, q):
        x, y, z = q.T
        b = beard(q) * flow
        d = d - b * (.018 + .010 * k.np.sin(x * 190 + 2.4 * k.np.sin(z * 55)) + .030 * st(-.09, -.15, z))
        d = d - hair(q) * (.014 + .008 * k.np.sin(z * 170 + 2.0 * k.np.sin(x * 60)))
        d = k.su(d, k.ell(q, (0, -.045, -.150), (.050, .050, .055)) + (1 - flow) * .2, .05)
        if awake:
            d = k.ss(d, k.ell(q, (0, -.100, -.078), (.023, .040, .015)), .010)
        return d
    return k.Face(size, skin=light, warm=light, lip=mid, dark=dark, hair_dark=dark, hair_light=light, nose=1.15, brow=1.25, jaw=1.08,
                  beard=beard, hair=hair, extra=extra, beard_deep=.002, hair_deep=.002)


def add_face(pen, face, local, front=24, back=6, over=None):
    """`over(color, point)` repaints it (moss, wet)."""
    pitches = [-76, -62, -53, -46, -40, -35, -30, -25, -20, -15, -10, -5, 0, 5, 11, 20, 34, 55]
    bm = k.sculpt(face.field, face.center, k.dense_front(front, back), pitches, .34 * face.size)
    base = k.paint(lambda p: face.paint(face.to_sculpt(p)))
    pen.add(bm, (lambda co: over(base(co), co)) if over else base, local)


def shut_eyes(pen, face, local, color, dark):
    for s in (-1, 1):
        at = face.at(.0325 * s, -.079, .000)
        z = face.size
        pen.add(vm.ellipsoid(.0165 * z, .012 * z, .010 * z, 9, 5), color + "n", local @ vm.tr(*at))
        lash = [face.at((.0325 + u * .017) * s, -.0905 + .010 * u * u, -.004 - .004 * (1 - u * u)) for u in (-1, -.4, .4, 1)]
        pen.add(vm.tube(lash, .0026 * z, 4), dark + "n", local)


def open_eyes(pen, face, local, color):
    """Lit from inside. `local` puts the face in the pen's space."""
    z = face.size
    for s in (-1, 1):
        pen.add(vm.ellipsoid(.0175 * z, .0115 * z, .010 * z, 9, 5), color, local @ vm.tr(*face.at(.0325 * s, -.081, .000)) @ vm.rot(z=-10 * s))


def bow(points, r, segs=6, per=4):
    """A rope or cable through points."""
    line = smooth([Vector(p) for p in points], per)
    return vm.tube(line, r, segs)


class Lit:
    """A pen that takes the same colors but paints them all bright on one
    surface, for a sail or a coat in many shades of light. A color of "team"
    or a glowing white stays what it is."""

    def __init__(self, pen, ink=True):
        self.pen, self.ink = pen, ink

    def add(self, bm, color, local=None, flat=False):
        if callable(color) or (color[:6] != "FFFFFF" and color.split(":")[0] not in ("team", "var")):
            wet(self.pen, bm, color if callable(color) else color[:6], local, self.ink)
        else:
            self.pen.add(bm, color, local, flat)
        return self
