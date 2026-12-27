"""Shared by Gemini's skins: laying things on the two round helmets, quilted
diamonds, puffed sleeves and pleated cloth. Shapes are bmeshes in Godot's axes."""

import math

import bmesh
import vm
from skins._court import sheet
from skins._spirit import Put, flat
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import gemini as gm, o6kit as k

SIDES = ((1, "l"), (-1, "r"))


def others(keep, n=210):
    """The numbers of Gemini's default pieces a skin leaves out."""
    return [i for i in range(n) if i not in keep]


def spot(yaw, pitch, lift=0.0):
    """A place on a helmet, +Z looking out."""
    return k.place(*gm.ball(yaw, pitch, lift))


def patch(low, top, lift=.01, n=12, rows=2, thick=.006):
    """A shape on a helmet between two edges: low(t) and top(t), t 0..1, each
    (yaw, pitch). `lift` a number or a function of (yaw, pitch)."""
    up = lift if callable(lift) else lambda y, p: lift
    g = []
    for i in range(n + 1):
        a, c = low(i / n), top(i / n)
        g.append([gm.ball(y, p, up(y, p))[0] for y, p in ((lerp(a[0], c[0], j / rows), lerp(a[1], c[1], j / rows)) for j in range(rows + 1))])
    return sheet(g, thick)


def diamonds(at, u0, u1, v0, v1, nu, nv, colors=3, puff=.005, pick=None):
    """A harlequin quilt over a surface at(u, v, lift): one bmesh per color."""
    out = [bmesh.new() for _ in range(colors)]
    du, dv = (u1 - u0) / nu, (v1 - v0) / nv
    for i in range(nu + 1):
        for j in range(nv + 1):
            if (i + j) % 2:
                continue
            u, v = u0 + du * i, v0 + dv * j
            bm = out[pick(i, j) if pick else ((i + j) // 2 + (i - j)) % colors]
            clamp = lambda x, y: (min(max(x, u0), u1), min(max(y, v0), v1))
            ring = []
            for x, y in ((u - du, v), (u, v - dv), (u + du, v), (u, v + dv)):
                c = clamp(x, y)
                if c not in ring:
                    ring.append(c)
            if len(ring) < 3:
                continue
            mid = bm.verts.new(at(*clamp(u, v), puff))
            vs = [bm.verts.new(at(x, y, 0.0)) for x, y in ring]
            for a, c in zip(vs, vs[1:] + vs[:1]):
                bm.faces.new((mid, a, c))
    return out


def facing(bm, center=(0, 0)):
    """Turns open sheets away from the upright line through `center`."""
    bm.normal_update()
    for f in bm.faces:
        c = f.calc_center_median()
        if f.normal.dot(Vector((c.x - center[0], 0, c.z - center[1]))) < 0:
            f.normal_flip()
    return bm


def quilt(b, bone, at, bms, colors, local=None):
    """Adds diamonds(): they lie on a body that has the outline already."""
    for bm, c in zip(bms, colors):
        if bm.faces:
            b.pieces.append({"bm": bm, "role": "rgb:FFFFFF", "weights": bone if callable(bone) else vm.rigid(bone), "place": b.mat(at) @ (local or tr()), "local": local or tr(),
                             "ao": True, "color": flat(c), "flat": True})


def puff(rings, flutes=9, deep=.10, segs=27):
    """A gathered sleeve or breeches: rings (y, r) down a limb."""
    bm = vm.lathe([(r, y) for y, r in rings], segs, cap0=False, cap1=False)

    def fn(v):
        a = math.atan2(v.z, v.x)
        t = (v.y - rings[0][0]) / (rings[-1][0] - rings[0][0])
        f = 1 + deep * math.cos(a * flutes) * math.sin(math.pi * min(max(t, 0), 1))
        return Vector((v.x * f, v.y, v.z * f))
    return vm.deform(bm, fn)


def striped(a, c, flutes=9):
    """Paint for puff(): one color on the folds, one between them."""
    from skins._court import blend
    return lambda co: blend(a, c, smoothstep(-.25, .25, math.cos(math.atan2(co[2], co[0]) * flutes)))


def ruff(r0, r1, folds=13, wave=.020, rise=.012):
    """A pleated collar lying round the neck."""
    n = folds * 3
    g = []
    for i in range(n + 1):
        a = 2 * math.pi * i / n
        w = math.sin(a * folds)
        g.append([Vector((math.sin(a) * r, rise * q + wave * w * (.25 + .75 * q), math.cos(a) * r)) for q, r in ((0, r0), (1, r1))])
    return sheet(g, .007), [c[-1] for c in g]


def curl(pts, r0, r1, segs=9, per=4):
    """A stuffed horn through `pts`, r0 thick at the root."""
    from skins._silk import smooth
    line = smooth([Vector(p) for p in pts], per)
    n = len(line) - 1
    return vm.tube(line, r0, segs, [lerp(r0, r1, (i / n) ** 1.2) for i in range(n + 1)]), line[-1]


def two_joints(b, upper, lower, y, soft=.10):
    """Weights for cloth on `upper` that bends at `lower`, y down in upper's space."""
    a, c = b.bone(upper), b.bone(lower)

    def rule(co):
        w = smoothstep(y + soft, y - soft, co[1])
        return {q: v for q, v in {a: 1 - w, c: w}.items() if v > 0}
    return rule


def hull(s, side, paint, segs=16):
    """One pilot's hull with fewer faces, to lay a costume on."""
    s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .20)).add(gm.HULL.mesh(segs, cap0=.15, cap1=0), paint, tr(gm.LOBE * side, 0, 0))


def bulb(s, q, shell, frame, glass=True):
    """The sealed helmet with fewer faces: it stays on under a mask."""
    put = Put(s, "_helm_" + q)
    put(vm.ellipsoid(gm.R, gm.R, gm.R, 16, 10), shell, tr(0, .040, 0))
    if glass:
        top, low = lambda t: (lerp(-62, 62, t), 34 - 14 * abs(2 * t - 1) ** 3), lambda t: (lerp(-62, 62, t), -30 + 16 * abs(2 * t - 1) ** 3)
        put(patch(low, top, .008, 10, 3, .006), "var:_visor_" + q)
        rim = [gm.ball(*low(i / 8), .007)[0] for i in range(9)] + [gm.ball(*top(1 - i / 8), .007)[0] for i in range(9)]
        put(vm.tube(rim + rim[:1], .011, 5), frame)
    return put


def stocking(s, q, thigh, shin, segs=14):
    """A plain leg that bends at the knee: thigh and shin are paints."""
    a, c = s.b.leg("leg_" + q, -.44, -.835)
    put = s.on("leg_" + q, vm.split(a, c, -.44, .10))
    put.add(vm.loft([(.040, .098, .106, 2.2), (-.180, .104, .112, 2.2), (-.330, .096, .104, 2.2), (-.400, .090, .098, 2.2)], segs, cap0=0, cap1=None), thigh)
    put.add(vm.loft([(-.395, .092, .100, 2.2), (-.440, .088, .096, 2.2), (-.480, .092, .098, 2.2), (-.580, .104, .110, 2.2), (-.700, .092, .100, 2.2), (-.800, .084, .092, 2.2)], segs, cap0=None, cap1=None), shin)


def bend(s, node):
    """Put() for an arm or a leg: what sits past the elbow or knee moves with it."""
    arm = node.startswith("arm")
    a, c = s.b.arm(node, -.29) if arm else s.b.leg(node, -.44, -.835)
    return Put(s, node, vm.split(a, c, -.29 if arm else -.44, .08))
