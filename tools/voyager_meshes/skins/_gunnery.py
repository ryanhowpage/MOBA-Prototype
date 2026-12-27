"""Shared by Broadside's skins: masks and bands laid round her square-cut head
and coat, tails with two joints, epaulettes, and her five shells by bone.
Shapes are bmeshes in Godot's axes."""

import math

import vm
from skins._court import sheet
from skins._duo import others, two_joints  # noqa: F401
from skins._spirit import Put
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import broadside as bs, o6kit as k

SIDES = ((1, "l"), (-1, "r"))
SHELLS = 5


def around(rx, rz, n=2.0):
    """A place on an upright wall round the head or the body: at(yaw, y, lift).
    `rx` and `rz` are half widths, numbers or functions of the height."""
    fx, fz = (r if callable(r) else (lambda y, r=r: r) for r in (rx, rz))

    def at(yaw, y, lift=0.0):
        a = math.radians(yaw)
        x, z = math.sin(a), math.cos(a)
        r = (abs(x / fx(y)) ** n + abs(z / fz(y)) ** n) ** (-1 / n) + lift
        return Vector((x * r, y, z * r))
    return at


def pane(at, low, top, lift=.0, n=10, rows=2, thick=.008):
    """A plate on at() between two edges, low(t) and top(t) as (yaw, y)."""
    g = []
    for i in range(n + 1):
        a, c = low(i / n), top(i / n)
        g.append([at(lerp(a[0], c[0], j / rows), lerp(a[1], c[1], j / rows), lift) for j in range(rows + 1)])
    return sheet(g, thick)


def hoop(at, y, lift, r, segs=5, n=20, a0=-180, a1=180):
    """A cord or a rim round at() at one height, open between a1 and a0."""
    pts = [at(lerp(a0, a1, i / n), y(lerp(a0, a1, i / n)) if callable(y) else y, lift) for i in range(n + 1)]
    return vm.tube(pts, r, segs)


def facing(at, yaw, y, lift=0.0):
    """A place on at() with +Z looking out."""
    p, q = at(yaw, y, lift), at(yaw, y, lift + .01)
    return k.place(p, (q - p).normalized())


def pelvis(s, paint, rx=.166, rz=.126, low=-.13):
    """What a coat without a skirt leaves open: the seat of the trousers."""
    s.on("hips").add(vm.loft([(.050, rx, rz, 2.5), (-.030, rx * 1.02, rz * 1.04, 2.5), (low * .7, rx * .95, rz, 2.4), (low, rx * .72, rz * .8, 2.2)], 18, cap0=None, cap1=.3), paint)


def tail(s, side, long, wide0, wide1, paint, lining, trim=None, light=None, flare=.10, split=.012, folds=2.0, deep=.014, nx=9, ny=8, tip=0.0, thick=.014):
    """One coat tail from the hip round to the split behind, with two joints."""
    q = "l" if side > 0 else "r"
    put = Put(s, "_tail_" + q, two_joints(s.b, "_tail_" + q, "_tail_low_" + q, -.32, .12), like="hips")

    def at(u, t, lift=0.0):
        """u 0 at the split to 1 at the outer edge, t 0 to 1 down."""
        w = lerp(wide0, wide1, t)
        x = split * (1 + 1.5 * t) + w * u
        hug = math.sqrt(max(0, 1 - min(x / .235, 1) ** 2))
        z = -.150 * hug - .012 - flare * t ** 1.2 - lift + deep * math.sin(u * math.pi * 2 * folds + .6) * t
        y = .035 - long * t * (1 - tip * u)
        return Vector((side * x, y, z))
    g = [[at(i / nx, j / ny) for j in range(ny + 1)] for i in range(nx + 1)]
    out, inner = k.shell(g if side < 0 else g[::-1], thick)
    put(out, paint)
    put(inner, lining)
    if trim:
        edge = [at(0, j / 8, .004) for j in range(9)] + [at(i / 8, 1, .004) for i in range(1, 9)] + [at(1, 1 - j / 8, .004) for j in range(1, 9)]
        put(vm.tube(edge, .0085, 4), trim)
    if light:
        put(sheet([[at(lerp(.10, .92, i / 7), t, .010) for t in light] for i in range(8)], .008), "team")
    return put, at


def epaulette(s, side, board, fringe, light=True, r=.092, n=9, drop=.095):
    """A big round epaulette on its own pivot, its fringe one wavy skirt."""
    q = "l" if side > 0 else "r"
    put = Put(s, "_epaulette_" + q, like="torso")
    base = tr(.226 * side, .640, 0) @ rot(z=-12 * side)
    put(k.block(.150, .026, .100, .008), board, base @ tr(-.030 * side, .004, 0), flat_=True)
    dome = vm.moved(vm.lathe([(r, -.020), (r * 1.06, .000), (r * .92, .022), (r * .5, .036), (0, .040)], 14, False, True), scl(1, 1, 1.02))
    put(dome, board, base @ tr(.050 * side, 0, 0))
    skirt = vm.lathe([(r * 1.00, -.012), (r * 1.10, -drop * .6), (r * 1.12, -drop)], n * 4, False, False)
    skirt = vm.deform(skirt, lambda v: Vector((v.x, v.y, v.z)) * 1.0 + Vector((v.x, 0, v.z)) * (.075 * math.cos(math.atan2(v.z, v.x) * n * 2)))
    put(skirt, fringe, base @ tr(.050 * side, 0, 0))
    if light:
        put(vm.lathe([(r * .60, .036), (r * .60, .046), (r * .36, .050), (0, .052)], 12, False, True), "team", base @ tr(.050 * side, 0, 0))
    return put, base


def each_shell(s, draw, small=.8):
    """draw(put, m) for her five shells and, smaller, the one she loads."""
    for i in range(SHELLS):
        draw(Put(s, "_shells[%d]" % i), tr())
    draw(Put(s, "_loader"), tr(0, -.045, 0) @ rot(x=90) @ scl(small, small, small))


def shell_x(i):
    """Where shell i stands along the rack."""
    return -.25 + .125 * i


def wheel(r, wide, spokes=6, hub=.022):
    """A spoked wheel turning on Z: (rim, spokes and hub)."""
    rim = vm.moved(vm.torus(r, wide / 2, 18, 5), rot(x=90))
    bits = [vm.moved(vm.cylinder(hub, hub, wide * 1.5, 9, .004), tr(0, 0, -wide * .75) @ rot(x=90))]
    for i in range(spokes):
        bits.append(vm.moved(k.bar(.014, r, .012), rot(z=360 / spokes * i) @ tr(0, r / 2, 0)))
    return rim, vm.merge(*bits)
