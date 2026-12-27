"""What Infall's skins share: places on her round helmet and corselet, and
shapes that lie on or wind round her long lower body and bend with it."""

import math

import vm
from skinkit import Pen
from vm import Vector, lerp
from voyagers import infall as own
from voyagers import o6kit as k

CHEST = k.Skin([(.548, .150, .140), (.520, .200, .165), (.480, .243, .188), (.425, .262, .203), (.365, .256, .196), (.335, .250, .190)], 2.5)


def dome(yaw, pitch, lift=0.0):
    """A place on the round helmet, in the head's space, and its normal."""
    a, e = math.radians(yaw), math.radians(pitch)
    n = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
    return Vector((0, .055, -.010)) + Vector((n.x * .186, n.y * .190, n.z * .186)) + n * lift, n


def tail(s):
    """(pen, rule): the lower body as it stands, bending with its four links."""
    rule = own.on_tail([s.b.bone("_tail[%d]" % i) for i in range(4)])
    return Pen(s.b, "", rule)


def round_(t, a, off=0.0, grow=1.0):
    """A point `off` outside the lower body, t from the ribs (0) to its tip
    (1), at the angle `a`."""
    m, r = own.centre(t), own.girth(t) * grow + off
    return Vector((m.x + r * math.cos(a), m.y, m.z + r * math.sin(a) * .88))


def winding(turn, t0, t1, r0, r1, off, twist=6.6, n=20, segs=6, grow=1.10):
    """A thread wound round it."""
    pts, rad = [], []
    for j in range(n + 1):
        t = lerp(t0, t1, j / n)
        pts.append(round_(t, -t * twist + math.tau * turn, off * (1 - t), grow))
        rad.append(lerp(r0, r1, t) * min(1.0, .25 + j / 2.5))
    return vm.tube(pts, r0, segs, rad)


def outward(bm):
    """Turns the faces of a sleeve round the lower body to the outside."""
    bm.normal_update()
    way = 0.0
    for f in bm.faces:
        c = f.calc_center_median()
        m = own.centre(min(max((1.045 - c.y) / .965, 0.0), 1.0))
        way += f.normal.dot(Vector((c.x - m.x, 0, c.z - m.z)).normalized())
    if way < 0.0:
        vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)


def poured(at, nu, nv, thick=.012):
    """Something thick poured over a surface at(u, v): a rounded skin."""
    return k.shell([[at(i / nu, j / nv) for j in range(nv + 1)] for i in range(nu + 1)], thick)


def lights(s, back=-.300, hull=.247):
    """Team light all round her: chest, neck, arms and back."""
    s.band("torso", (0, .305, 0), hull, (1, .765), thick=.015)
    s.band("torso", (0, .600, .004), .152, thick=.013)
    for name in ("arm_l", "arm_r"):
        s.band(name, (0, -.050, 0), .096, (1, 1.03), thick=.012)
    s.light("torso", (0, .345, back), .17)
