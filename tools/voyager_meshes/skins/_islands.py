"""Shapes shared by Launchpad's and Compactor's higher tier skins: soft-cornered
rims, flippers, rounded planks, coins and marble."""

import math

import vm
from mathutils import noise
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


def mix(a, c, t):
    a, c = (rgb(x) if isinstance(x, str) else x for x in (a, c))
    t = min(max(t, 0.0), 1.0)
    return tuple(lerp(x, y, t) for x, y in zip(a, c))


def cloud(co, f=9.0, seed=0.0):
    """Soft blotches, about 0..1."""
    q = Vector((co[0] * f + seed, co[1] * f, co[2] * f))
    return min(max(.5 + .75 * (noise.noise(q) + .4 * noise.noise(q * 2.7)), 0.0), 1.0)


def patchy(low, high, f=9.0, seed=0.0, top=None, y0=0.0, y1=.1, much=.85, axis=1):
    """Clouds of two colors, with a third (moss, snow, gold dust) that settles
    on what is higher than y0 along `axis`."""
    lo, hi = rgb(low), rgb(high)

    def fn(co):
        c = mix(lo, hi, cloud(co, f, seed))
        if top:
            c = mix(c, top, much * smoothstep(.25, .75, smoothstep(y0, y1, co[axis]) + .7 * (cloud(co, f * 1.3, seed + 7) - .5)))
        return c
    return fn


def grain(low, high, f=26.0, axis=1, seed=0.0, dirt=None, y0=0.0, y1=.2):
    """Old wood, its grain along `axis`, dull toward the foot with `dirt`."""
    lo, hi = rgb(low), rgb(high)

    def fn(co):
        q = Vector([c * (f * .10 if i == axis else f) + seed for i, c in enumerate(co)])
        c = mix(lo, hi, .5 + .9 * noise.noise(q))
        return mix(dirt, c, smoothstep(y0, y1, co[1] + .05 * noise.noise(q))) if dirt else c
    return fn


def oval(rx, rz, deg, n=3.0):
    """A point on a soft-cornered oval: 0 in front (+Z), 90 on the left (+X)."""
    a = math.radians(deg)
    s, c = math.sin(a), math.cos(a)
    return Vector((math.copysign(abs(s) ** (2 / n), s) * rx, 0, math.copysign(abs(c) ** (2 / n), c) * rz))


def oval_way(rx, rz, deg, n=3.0):
    """Which way that rim faces there."""
    d = oval(rx, rz, deg + 1.5, n) - oval(rx, rz, deg - 1.5, n)
    return Vector((-d.z, 0, d.x)).normalized() * -1


def march(rx, rz, n, count, off=0.0):
    """`count` points at even steps round that rim, each with the way it faces."""
    fine = [oval(rx, rz, i * .5, n) for i in range(720)]
    run = [0.0]
    for a, c in zip(fine, fine[1:] + fine[:1]):
        run.append(run[-1] + (c - a).length)
    out, j = [], 0
    for i in range(count):
        want = run[-1] * ((i + off) % count) / count
        j = next(q for q in range(720) if run[q + 1] > want)
        out.append((fine[j].copy(), oval_way(rx, rz, j * .5, n)))
    return out


def winding(ln, r, turns, wide=.5, hands=2, thick=.0025, segs=10, r1=None):
    """Ribbons that wind up a candle or a cane along +Y: `wide` is the share of
    it they cover."""
    out, steps = [], max(6, int(abs(turns) * segs))
    r1 = r if r1 is None else r1
    for h in range(hands):
        grid = []
        for i in range(steps + 1):
            t = i / steps
            a = 2 * math.pi * (turns * t + h / hands)
            q = lerp(r, r1, t) + thick
            w = ln / abs(turns) / hands * wide / 2
            grid.append([Vector((math.sin(a) * q, min(max(ln * t + e, 0), ln), math.cos(a) * q)) for e in (-w, w)])
        a, c = k.shell(grid, thick)
        out += [a, c]
    return vm.merge(*out)


def facing(p, n):
    """A place at p, +Z along the level direction n and +Y up."""
    return tr(*p) @ rot(y=math.degrees(math.atan2(n[0], n[2])))


def around(rows, a0, a1, n=3.0, cols=4, thick=.03):
    """A curved plate on that rim from a0 to a1: `rows` of (rx, rz, y)."""
    grid = [[oval(rx, rz, lerp(a0, a1, i / cols), n) + Vector((0, y, 0)) for rx, rz, y in rows] for i in range(cols + 1)]
    return vm.merge(*k.shell(grid, thick))


def paddle(path, wide, thick, segs=10):
    """A flat limb along `path`, `wide` and `thick` (half sizes) at each point.
    Its flat side looks up."""
    import bmesh
    pts = [Vector(p) for p in path]
    n = len(pts)
    bm, rings = bmesh.new(), []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        side = Vector((0, 1, 0)).cross(d)
        side = side.normalized() if side.length > .05 else Vector((1, 0, 0))
        up = d.cross(side).normalized()
        rings.append([bm.verts.new(p + side * math.cos(2 * math.pi * j / segs) * wide[i] + up * math.sin(2 * math.pi * j / segs) * thick[i]) for j in range(segs)])
    for a, c in zip(rings, rings[1:]):
        for j in range(segs):
            q = (j + 1) % segs
            bm.faces.new((a[j], a[q], c[q], c[j]))
    bm.faces.new(rings[0])
    bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def smooth(pts, per=4):
    from skinkit import curve
    return curve([Vector(p) for p in pts], per)


def plain(pen, bm, paint, local=None, flat=False, bright=False, metal=False, ink=False, ao=True):
    """A painted piece without the dark outline."""
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    if isinstance(paint, str):
        c = rgb(paint)
        paint = lambda co: c
    pen.b.add(bm, "rgb:FFFFFF" + ("+metal" if metal else "") + ("+bright" if bright else "") + ("+ink" if ink else ""), pen.w, at=pen.at, local=local, flat=flat, ao=ao, color=paint)


def coin(r, thick=.012, segs=9):
    """A coin lying flat, with a raised rim."""
    return vm.lathe([(r * .94, 0), (r, thick * .25), (r, thick * .85), (r * .86, thick), (r * .80, thick * .72), (0, thick * .72)], segs)
