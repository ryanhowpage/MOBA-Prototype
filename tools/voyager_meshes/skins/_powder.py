"""Shared pieces of the Sapper and Stoker skins: kegs and planks, patches and
strokes that lie on a body, columns of basalt."""

import math
import random

import vm
from skinkit import rgb
from skins import _burning as f
from skins import _fire_rock as r
from skins import _myths as m
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


def grain(low, high, axis=1, size=34.0, seed=0.0):
    """Wood: streaks that run along `axis`."""
    a, c = rgb(low), rgb(high)
    u, v = [i for i in range(3) if i != axis]
    return lambda co: r.blend(a, c, .5 + .32 * math.sin(co[u] * size + seed + 1.6 * math.sin(co[v] * size * .8 + co[axis] * 7)) + .18 * math.sin(co[axis] * 23 + co[v] * 60 + seed))


def keg(pen, at, rad, long, wood=("5A3A20", "9A6A3A"), iron="4A4E55m", cap="3A2414", segs=14):
    """A powder keg along +Y, its middle at the origin."""
    h = long / 2
    pen.add(vm.lathe([(rad * .80, -h), (rad * .84, -h * .92), (rad * .97, -h * .4), (rad, 0), (rad * .97, h * .4), (rad * .84, h * .92), (rad * .80, h)], segs), grain(*wood), at)
    for y, q in ((-h * .80, .885), (-h * .34, 1.0), (h * .34, 1.0), (h * .80, .885)):
        pen.add(vm.band(y - long * .035, y + long * .035, rad * q + .006, rad * q + .006, 2, .008, segs), iron, at)
    for s in (-1, 1):
        pen.add(vm.cylinder(rad * .70, rad * .70, .008, segs), cap, at @ tr(0, h * s - .004, 0))


def patch(body, deg, y, wide, high, lift=.004, thick=.010, n=9, lean=0.0, seed=0, wob=.12):
    """A rounded spot lying on a k.Skin body: middle at (deg, y), half sizes in
    meters. Its edge waves a little."""
    rnd = random.Random(seed * 7 + 3)
    ph = rnd.uniform(0, 6.28)
    rx, rz = body.section(y)
    around = 57.3 / max((rx + rz) / 2, .02)
    import bmesh
    bm = bmesh.new()

    def spot(a, q, up):
        w = 1 + wob * math.sin(3 * a + ph) + wob * .6 * math.sin(2 * a - ph)
        u, v = math.cos(a) * wide * q * w, math.sin(a) * high * q * w
        c, s = math.cos(math.radians(lean)), math.sin(math.radians(lean))
        u, v = u * c - v * s, u * s + v * c
        return bm.verts.new(body.around(deg + u * around, y + v, up)[0])
    m_ = n + 3
    rings = [[spot(2 * math.pi * i / m_, q, up) for i in range(m_)] for q, up in ((1.0, lift - .006), (.94, lift + thick * .7), (.5, lift + thick))]
    top = bm.verts.new(body.around(deg, y, lift + thick * 1.05)[0])
    for a, c in zip(rings, rings[1:]):
        for i in range(m_):
            j = (i + 1) % m_
            bm.faces.new((a[i], a[j], c[j], c[i]))
    for i in range(m_):
        bm.faces.new((rings[-1][i], rings[-1][(i + 1) % m_], top))
    bm.faces.new(rings[0][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def field_patch(field, center, yaw, pitch, wide, high, lift=.003, thick=.007, n=11, seed=0, wob=.12, lean=0.0):
    """patch() for a sculpted head: a spot on a distance field, seen from
    `center` along (yaw, pitch), its half sizes in degrees."""
    import bmesh
    ph = random.Random(seed * 5 + 1).uniform(0, 6.28)
    c, s = math.cos(math.radians(lean)), math.sin(math.radians(lean))
    bm = bmesh.new()

    def spot(a, q, up):
        w = 1 + wob * math.sin(3 * a + ph) + wob * .6 * math.sin(2 * a - ph)
        u, v = math.cos(a) * wide * q * w, math.sin(a) * high * q * w
        return bm.verts.new(r.on_field(field, center, yaw + u * c - v * s, pitch + u * s + v * c, up))
    rings = [[spot(2 * math.pi * i / n, q, up) for i in range(n)] for q, up in ((1.0, -.006), (.94, lift + thick * .7), (.55, lift + thick))]
    top = spot(0, 0, lift + thick)
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    for i in range(n):
        bm.faces.new((rings[-1][i], rings[-1][(i + 1) % n], top))
    bm.faces.new(rings[0][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def egg(rad, high, segs=12):
    """An egg along +Y, its middle at the origin."""
    return vm.lathe([(rad * a, high * b) for a, b in ((.0, -.5), (.52, -.45), (.88, -.27), (1.0, -.05), (.92, .17), (.66, .37), (.34, .47), (.0, .5))], segs)


def stroke(body, pts, w, lift=.004, thick=.005):
    """A drawn line on a k.Skin body through (deg, y) points, thin at its ends."""
    p = [body.around(d, y, lift) for d, y in pts]
    n = len(p) - 1
    return vm.ribbon([q for q, _ in p], [q for _, q in p], w, thick, [max(w * math.sin(math.pi * (.16 + .70 * i / n)), w * .3) for i in range(n + 1)])


def hatch(body, deg0, deg1, y0, y1, n, w=.007, lean=14.0, lift=.004, seed=0):
    """Pencil shading: n slanted strokes between two angles and heights."""
    rnd = random.Random(seed + 11)
    out = []
    for i in range(n):
        d = lerp(deg0, deg1, (i + .5) / n) + rnd.uniform(-1.5, 1.5)
        a, c = lerp(y0, y1, rnd.uniform(0, .22)), lerp(y1, y0, rnd.uniform(0, .22))
        out.append(stroke(body, [(d, a), (d + lean * .33, lerp(a, c, .33)), (d + lean * .66, lerp(a, c, .66)), (d + lean, c)], w * rnd.uniform(.8, 1.25), lift))
    return vm.merge(*out)


def prism(rad, high, sides=6, top=.92, tilt=0.0, spin=0.0, low=0.0):
    """A column of basalt along +Y from `low`: flat sides, a flat worn top."""
    import bmesh
    bm = bmesh.new()
    ring = lambda q, y, lean=0.0: [bm.verts.new((math.cos(a) * q, y + math.cos(a) * q * lean, math.sin(a) * q)) for a in [2 * math.pi * i / sides + spin for i in range(sides)]]
    rows = [ring(rad, low), ring(rad, high - rad * .14, tilt), ring(rad * top * .94, high, tilt)]
    for a, c in zip(rows, rows[1:]):
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[i], a[j], c[j], c[i]))
    bm.faces.new(rows[0][::-1])
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def burst(points, outer, inner, thick, dome=.0, uneven=0.0, seed=0):
    """A comic starburst facing +Z: a flat back and a raised middle."""
    import bmesh
    rnd = random.Random(seed)
    bm = bmesh.new()
    ring = []
    for i in range(points * 2):
        a = math.pi * i / points
        q = (outer * (1 - uneven * rnd.random()) if i % 2 == 0 else inner)
        ring.append((math.sin(a) * q, math.cos(a) * q))
    back = [bm.verts.new((x, y, -thick / 2)) for x, y in ring]
    front = [bm.verts.new((x, y, thick / 2)) for x, y in ring]
    mid = bm.verts.new((0, 0, thick / 2 + dome))
    n = len(ring)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((back[i], back[j], front[j], front[i]))
        bm.faces.new((front[i], front[j], mid))
    bm.faces.new(back[::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def thin(pieces, ratio, least=100):
    """Takes corners out of round pieces (never out of plates, whose edges tear)."""
    import bmesh
    import bpy
    for q in pieces:
        n = sum(len(e.verts) - 2 for e in q["bm"].faces)
        if q["flat"] or n * ratio < least:
            continue
        me = bpy.data.meshes.new("thin")
        bmesh.ops.triangulate(q["bm"], faces=q["bm"].faces)
        q["bm"].to_mesh(me)
        ob = bpy.data.objects.new("thin", me)
        bpy.context.scene.collection.objects.link(ob)
        ob.modifiers.new("d", "DECIMATE").ratio = ratio
        done = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        q["bm"].clear()
        q["bm"].from_mesh(done)
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(me)


__all__ = [n for n in dir() if not n.startswith("__")]
