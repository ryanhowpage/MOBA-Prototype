"""What Knell's skins share: how her robe bends, paint by height, checked
cloth, and the shape of her shoulders."""

import math

import numpy as np
import vm
from skins import _sea_life as sea
from vm import Vector, lerp, smoothstep


def by_height(low, top, y0, y1):
    """Paint from `low` at height y0 to `top` at y1."""
    a, b = sea.rgb(low), sea.rgb(top)
    return lambda co: sea.blend(a, b, smoothstep(y0, y1, co[1]))


def robe_rule(b):
    """Weights for what lies on the robe: the thighs push it low down."""
    thighs = [b.leg(n, -.50, -.945)[0] for n in ("leg_l", "leg_r")]
    robe = b.bone("robe")

    def rule(co):
        low = smoothstep(-.15, -.85, co[1]) * .38
        left = smoothstep(-.12, .12, co[0])
        return {q: w for q, w in {robe: 1 - low, thighs[0]: low * left, thighs[1]: low * (1 - left)}.items() if w > 0}
    return rule


def mantle_rule(b):
    """Weights for what lies on the shoulders: it lifts with the arms."""
    torso, arms = b.bone("torso"), (b.bone("arm_l", "upper"), b.bone("arm_r", "upper"))

    def rule(co):
        t = smoothstep(.15, .28, abs(co[0])) * .55 * smoothstep(.72, .55, co[1])
        return {torso: 1 - t, arms[0 if co[0] > 0 else 1]: t} if t > 0 else {torso: 1.0}
    return rule


def mantle(deg, t, off=0.0):
    """A place on the slope of her shoulders, t from the neck to the edge."""
    a = math.radians(deg)
    rx = float(np.interp(t, [0, .22, .48, .75, 1], [.104, .196, .292, .336, .346]))
    rz = float(np.interp(t, [0, .22, .48, .75, 1], [.098, .138, .172, .206, .226]))
    low = .358 + .022 * abs(math.sin(a)) - .035 * max(0, -math.cos(a)) ** 3
    y = lerp(.752 - .030 * math.cos(a), low, t) + .060 * math.sin(math.pi * min(1, t * 1.05)) * abs(math.sin(a))
    return Vector((math.sin(a) * (rx + off), y, math.cos(a) * (rz + off) - .004))


def checks(at, nu, nv, one, two):
    """Checked cloth over the surface at(u, v): (bmesh, paint). Where two
    colored threads cross the check is full, where one runs it is half."""
    bm, paint = vm.bmesh.new(), sea.Paint()
    a, b = sea.rgb(one), sea.rgb(two)
    p = [[Vector(at(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    for i in range(nu):
        for j in range(nv):
            c = sea.blend(a, b, (i % 2 + j % 2) * .5)
            bm.faces.new([paint.vert(bm, q, c) for q in (p[i][j], p[i + 1][j], p[i + 1][j + 1], p[i][j + 1])])
    # Turned so that it faces away from her.
    bm.normal_update()
    if sum(f.normal.dot(Vector((f.calc_center_median().x, 0, abs(f.calc_center_median().z) + .05))) for f in bm.faces) < 0:
        vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm, paint
