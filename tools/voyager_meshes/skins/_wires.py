"""Shared by Wiretap's skins: coat tails in two joints, telephones, plugs and
jacks. Shapes are in Godot's axes; what takes a pen adds itself.
"""

import math

import vm
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k


def aim(p, y, up=(0, 0, 1)):
    """Puts a piece built along +Y at p, pointing along y."""
    y = Vector(y).normalized()
    x = y.cross(Vector(up)).normalized()
    z = x.cross(y)
    return tr(*p) @ vm.Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))


def tail_rule(b, q, share=.30):
    """Weights in the space of the hips for the coat tail on side q (1 left):
    hips, `_coat_tail_*`, then `_coat_end_*`, pushed a little by the thigh."""
    n = "l" if q > 0 else "r"
    hips, up, low, leg = b.bone("hips"), b.bone("_coat_tail_" + n), b.bone("_coat_end_" + n), b.bone("leg_" + n, "thigh")

    def rule(co):
        down = smoothstep(.09, -.06, co[1])
        end = smoothstep(-.18, -.32, co[1])
        push = smoothstep(-.05, -.40, co[1]) * share * smoothstep(-.08, .14, co[2])
        return {m: v for m, v in {hips: 1 - down, up: down * (1 - end) * (1 - push), low: down * end * (1 - push), leg: down * push}.items() if v > .001}
    return rule


def arc(p, r, d0, d1, n, squash=1.0):
    """Points of an arc facing +Z round p, from d0 to d1 degrees (0 is up)."""
    return [Vector((p[0] + math.sin(math.radians(lerp(d0, d1, i / n))) * r, p[1] + math.cos(math.radians(lerp(d0, d1, i / n))) * r * squash, p[2])) for i in range(n + 1)]


def ringed(r, z, w, segs=36, sides=5, squash=1.0):
    """A thin hoop facing +Z at depth z."""
    return vm.moved(vm.torus(r, w, segs, sides, squash), tr(0, 0, z) @ rot(x=90))


def disc(r, z0, z1, segs=30):
    """A flat round plate facing +Z."""
    return vm.moved(vm.lathe([(0, z0), (r - .003, z0), (r, z0 + .003), (r, z1 - .003), (r - .003, z1), (0, z1)], segs), rot(x=90))


def tick(r, deg, long, wide, z, deep=.004):
    """A mark on a dial (bmesh, place): `long` along the radius, at angle deg."""
    return k.bar(wide, long, deep), rot(z=-deg) @ tr(0, r, z)


def plug(pen, m, cloth, metal="E8B452m", size=1.0):
    """A switchboard plug pointing along -Y: cloth sleeve, brass body, tip."""
    s = size
    pen.add(vm.lathe([(0, .050 * s), (.010 * s, .046 * s), (.0145 * s, .030 * s), (.0145 * s, -.012 * s), (.012 * s, -.018 * s)], 9), cloth, m)
    pen.add(vm.lathe([(.012 * s, -.016 * s), (.0125 * s, -.036 * s), (.007 * s, -.040 * s), (.007 * s, -.062 * s), (.0045 * s, -.066 * s), (.0075 * s, -.074 * s), (0, -.088 * s)], 9), metal, m)


def cord(pts, r, segs=6, per=4):
    """A cloth-covered cord through pts, faintly ribbed."""
    line = sea.smooth([Vector(p) for p in pts], per)
    return vm.tube(line, r, segs, [r * (1.0 if i % 2 else .88) for i in range(len(line))]), line


def handset(pen, m, body, trim="E8B452m", size=1.0):
    """An old handset lying along X, its cups looking down -Y."""
    s = size
    pts = [Vector((x * s, y * s, 0)) for x, y in ((-.175, .012), (-.12, .044), (0, .056), (.12, .044), (.175, .012))]
    pen.add(vm.tube(sea.smooth(pts, 3), .02 * s, 8, [lerp(.024, .0175, math.sin(math.pi * i / 12)) * s for i in range(13)]), body, m)
    for q in (-1, 1):
        c = m @ tr(.180 * q * s, .004 * s, 0) @ rot(z=14 * q)
        pen.add(vm.lathe([(0, .022 * s), (.030 * s, .020 * s), (.040 * s, -.004 * s), (.054 * s, -.030 * s), (.050 * s, -.040 * s), (0, -.036 * s)], 14), body, c)
        pen.add(vm.moved(vm.torus(.044 * s, .0055 * s, 16, 4), tr(0, -.016 * s, 0)), trim, c)


def phone_lines(pen, m, size, color, r=.006):
    """The outline of an old telephone, drawn in light."""
    s = size
    t = lambda pts: pen.add(vm.tube([Vector(p) * s for p in pts], r, 4), color, m)
    t([(-.13, -.12, .06), (-.075, .035, .03), (.075, .035, .03), (.13, -.12, .06), (-.13, -.12, .06)])
    t([(-.13, -.12, -.06), (-.075, .035, -.03), (.075, .035, -.03), (.13, -.12, -.06), (-.13, -.12, -.06)])
    for q in (-1, 1):
        t([(.13 * q, -.12, .06), (.13 * q, -.12, -.06)])
        t([(.045 * q, .035, 0), (.055 * q, .080, 0)])
    pen.add(vm.moved(vm.torus(.046 * s, r, 14, 4), tr(0, -.045 * s, .050 * s) @ rot(x=70)), color, m)
    line = sea.smooth([Vector(p) * s for p in ((-.150, .055, 0), (-.150, .095, 0), (-.08, .118, 0), (.08, .118, 0), (.150, .095, 0), (.150, .055, 0))], 2)
    pen.add(vm.tube(line, r * 1.5, 5), color, m)
