"""Melee minion (Bulwark): a hovering war beetle behind a plated tower
shield, with two mantis blades on hinged arms. Made by Opus 5.6 (Dec 2026).

Lapped armor plates cover its back, a lit slit looks out of the shield, and
team light runs down both shield edges, along the spine and across the tail,
so its side reads from every direction.

Pivots: Body (bobs, lunges), blade_l / blade_r (sweep in for the slash), Eye
(the lit slit; flashes on hits). The belly thruster disc is kept.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

from npcs._o6 import MINION, dark_trim, flat_tone

SHIELD = tr(0, 0.05, 0.66) @ rot(-14, 0, 0)
STEEL = flat_tone("7E8798", MINION)
OCHRE = flat_tone("A9854A", MINION)


def curved(bm, depth=0.24, width=0.78):
    """Bends a flat (XY) plate back round a vertical axis."""
    def fn(co):
        co.z -= depth * (co.x / width) ** 2
        return co
    return vm.deform(bm, fn)


def on_shield(x, y, z):
    return SHIELD @ tr(x, y, z - 0.24 * (x / 0.78) ** 2) @ rot(0, math.degrees(math.atan(2 * 0.24 * x / 0.78 ** 2)), 0)


def shield_plate(outline, depth, w=0.014, cuts=5):
    """A plate cut into upright strips first, so it bends in facets."""
    bm = vm.slab(outline, depth, w, 1)
    xs = [x for x, _ in outline]
    for i in range(1, cuts):
        x = lerp(min(xs), max(xs), i / cuts)
        bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=(x, 0, 0), plane_no=(1, 0, 0))
    return curved(bm)


def build(b):
    body, eye = b.bone("Body"), b.bone("Eye")
    dark_trim(b, "4B5160", "8992A5")
    team = b.node(b.path("blade_l") + "/1")["role"]

    # Chassis: a rounded hull, dark below the waistline.
    b.add(vm.loft([
        (-0.50, 0.40, 0.54, 2.8, 0.0, -0.12), (-0.34, 0.53, 0.66, 3.0, 0.0, -0.10), (-0.08, 0.57, 0.70, 3.0, 0.0, -0.10),
        (0.18, 0.52, 0.64, 2.8, 0.0, -0.12), (0.38, 0.38, 0.50, 2.6, 0.0, -0.16), (0.48, 0.24, 0.34, 2.4, 0.0, -0.18),
    ], 24, cap0=0.1, cap1=0.2), "trim", body, at="Body")
    # Beetle back: four lapped plates, each lipped and a size smaller.
    for i in range(4):
        z0, z1 = 0.36 - i * 0.30, 0.02 - i * 0.30
        grow = (1.0, 1.05, 0.98, 0.80)[i]
        g = []
        for j in range(15):
            a = math.radians(lerp(-112, 112, j / 14))
            row = []
            for t in (0.0, 0.45, 0.88, 1.0):
                r = grow * (1.0 + 0.06 * t - (0.02 if t == 1.0 else 0.0))
                drop = 0.10 * i + (0.05 * t if i == 3 else 0.0)
                edge = 0.05 * math.cos(a * 2) * t
                row.append((0.62 * r * math.sin(a), -0.04 + (0.60 * r - drop) * math.cos(a) if math.cos(a) > 0 else -0.04 + 0.42 * math.cos(a), lerp(z0, z1, t) - edge))
            g.append(row)
        out, back = k.shell(g, 0.045)
        b.add(vm.merge(out, back), "paint", body, at="Body")
    # A lit spine runs between two dark rails, and a bar lights the tail.
    spine = [(0, 0.59, 0.22), (0, 0.565, -0.10), (0, 0.47, -0.42), (0, 0.29, -0.70), (0, 0.06, -0.84)]
    b.add(k.sweep(spine, (1, 0, 0), [(-0.10, -0.03), (0.10, -0.03), (0.075, 0.045), (-0.075, 0.045)]), "trim", body, at="Body", flat=True)
    b.add(k.sweep([(x, y + 0.03, z - 0.02) for x, y, z in spine], (1, 0, 0), [(-0.035, -0.02), (0.035, -0.02), (0.03, 0.03), (-0.03, 0.03)]), team, body, at="Body", ao=False, flat=True)
    b.add(k.block(0.62, 0.17, 0.12, 0.03), "trim", body, at="Body", local=tr(0, -0.14, -0.80), flat=True)
    b.add(k.block(0.46, 0.06, 0.05, 0.012), team, body, at="Body", local=tr(0, -0.14, -0.865), ao=False, flat=True)
    # Twin exhausts, a whip aerial with a pennant plate, a tow hook.
    for s in (-1, 1):
        m = tr(s * 0.27, 0.20, -0.66) @ rot(-52, 0, s * -8)
        b.add(vm.lathe([(0.085, 0), (0.085, 0.20), (0.115, 0.22), (0.115, 0.31), (0.085, 0.32), (0.07, 0.24)], 12, True, True), "trim+metal", body, at="Body", local=m)
        for j in range(2):
            b.add(vm.torus(0.092, 0.014, 12, 4), "paint", body, at="Body", local=m @ tr(0, 0.07 + 0.07 * j, 0), color=OCHRE)
    b.add(vm.tube([(-0.33, 0.30, -0.30), (-0.38, 0.70, -0.42), (-0.40, 1.02, -0.56)], 0.016, 5), "trim+metal", body, at="Body")
    b.add(k.plate([(0, 0), (0, 0.17), (-0.24, 0.10), (-0.17, 0.05), (-0.24, 0.0)], 0.02, 0.005), team, body, at="Body", local=tr(-0.40, 0.84, -0.50) @ rot(0, -80, 0), ao=False, flat=True)

    # Hover skirt: a dark ring with four thruster pods.
    b.add(vm.loft([(-0.66, 0.38, 0.44, 2.6, 0, -0.1), (-0.60, 0.52, 0.60, 2.6, 0, -0.1), (-0.46, 0.55, 0.64, 2.8, 0, -0.1)], 24, cap0=0.0, cap1=0.0), "trim+metal", body, at="Body")
    for sx in (-1, 1):
        for sz in (-1, 1):
            m = tr(sx * 0.50, -0.44, -0.10 + sz * 0.42) @ rot(sz * 10, 0, sx * 14)
            b.add(vm.lathe([(0.06, 0.12), (0.13, 0.08), (0.145, -0.08), (0.11, -0.16), (0.08, -0.14)], 12, True, True), "paint", body, at="Body", local=m, color=STEEL)
            b.add(vm.cylinder(0.085, 0.085, 0.02, 10), team, body, at="Body", local=m @ tr(0, -0.165, 0), ao=False)

    # The tower shield: a dark back plate, a raised brow, two cheek plates
    # and a keel plate, bolted on with gaps between them.
    b.add(shield_plate([(-0.80, 0.44), (-0.64, 0.68), (0.64, 0.68), (0.80, 0.44), (0.74, -0.34), (0.40, -0.66), (0.0, -0.80), (-0.40, -0.66), (-0.74, -0.34)][::-1], 0.12, 0.02, 7),
          "trim", body, at="Body", local=SHIELD, flat=True)
    b.add(shield_plate([(-0.62, 0.37), (0.62, 0.37), (0.70, 0.48), (0.56, 0.74), (0.18, 0.74), (0.10, 0.80), (-0.10, 0.80), (-0.18, 0.74), (-0.56, 0.74), (-0.70, 0.48)], 0.13, 0.022, 7),
          "paint", body, at="Body", local=SHIELD @ tr(0, 0, 0.075), flat=True)
    for s in (-1, 1):
        o = [(0.05, 0.10), (0.60, 0.13), (0.62, -0.28), (0.36, -0.52), (0.05, -0.36)]
        o = o[::-1] if s > 0 else [(-x, y) for x, y in o]
        b.add(shield_plate(o, 0.11, 0.022, 4), "paint", body, at="Body", local=SHIELD @ tr(0, 0, 0.085), flat=True)
        # Team light down the shield's edge, seen from the front and the side.
        b.add(k.sweep([tuple((SHIELD @ Vector((s * x, y, 0.035 - 0.24 * (x / 0.78) ** 2)))) for x, y in ((0.735, 0.42), (0.725, 0.10), (0.70, -0.30))], (1, 0, 0),
                      [(-0.032, -0.05), (0.032, -0.05), (0.032, 0.05), (-0.032, 0.05)]), team, body, at="Body", ao=False, flat=True)
        for x, y in ((0.54, 0.05), (0.54, -0.24), (0.14, 0.03), (0.52, 0.64), (0.58, 0.46)):
            b.add(vm.ellipsoid(0.030, 0.030, 0.022, 6, 4), "trim+metal", body, at="Body", local=on_shield(s * x, y, 0.145))
        # Braces from the hull to the shield.
        b.add(vm.tube([(s * 0.40, 0.16, 0.30), (s * 0.44, 0.24, 0.50)], 0.05, 7), "trim+metal", body, at="Body")
    b.add(shield_plate([(-0.30, -0.56), (0.0, -0.40), (0.30, -0.56), (0.20, -0.72), (0.0, -0.88), (-0.20, -0.72)][::-1], 0.13, 0.022, 4),
          "paint", body, at="Body", local=SHIELD @ tr(0, 0, 0.09), color=OCHRE, flat=True)
    # Two scars across the left cheek plate.
    for i in range(2):
        b.add(k.bar(0.030, 0.24, 0.012), "trim", body, at="Body", local=on_shield(-0.30 - i * 0.09, -0.12 - i * 0.03, 0.140) @ rot(0, 0, -32))
    # The slit: a deep dark visor with the lit bar inside it.
    b.add(curved(vm.slab([(-0.52, -0.095), (0.52, -0.095), (0.46, 0.095), (-0.46, 0.095)], 0.07, 0.01, 1), 0.10), "trim", body, at="Body", local=SHIELD @ tr(0, 0.235, 0.055), color=flat_tone("23262E", "8992A5"), flat=True)
    b.add(curved(vm.slab([(-0.40, -0.05), (-0.06, -0.035), (0.06, -0.035), (0.40, -0.05), (0.44, 0.05), (-0.44, 0.05)], 0.06, 0.01, 1), 0.10), "part:Eye", eye, at="Eye", local=tr(0, 0, 0.02), ao=False, flat=True)

    # Mantis blades: hinge, piston arm, a thick spine and a thin honed edge.
    for key, s in (("blade_l", -1), ("blade_r", 1)):
        bone = b.bone(key)
        glow = b.node(b.path(key) + "/1")["role"]
        yaw = rot(0, s * -8, 0)
        b.add(vm.cylinder(0.125, 0.125, 0.24, 14, 0.025), "trim+metal", bone, at=key, local=tr(0, -0.12, 0))
        b.add(vm.cylinder(0.065, 0.055, 0.03, 10, 0.008), glow, bone, at=key, local=tr(0, 0.118, 0), ao=False)
        b.add(k.block(0.13, 0.19, 0.42, 0.03, (0.8, 0.9)), "paint", bone, at=key, local=yaw @ tr(0, 0.01, 0.24), flat=True)
        b.add(vm.tube([(s * 0.085, 0.05, 0.08), (s * 0.085, 0.07, 0.50)], 0.026, 7), "trim+metal", bone, at=key, local=yaw)
        spine = [(0.0, -0.10), (0.42, -0.07), (0.78, 0.02), (1.02, 0.05), (1.00, 0.13), (0.72, 0.17), (0.40, 0.13), (0.0, 0.11)]
        edge = [(0.10, -0.17), (0.50, -0.16), (0.86, -0.08), (1.10, -0.06), (1.34, -0.17), (1.20, 0.06), (0.98, 0.13), (0.10, 0.02)]
        b.add(vm.slab(spine, 0.085, 0.02, 1), "paint", bone, at=key, local=yaw @ tr(0, 0, 0.30) @ rot(0, -90, 0) @ vm.Matrix.Diagonal((0.86, 1, 1, 1)), flat=True)
        b.add(vm.slab(edge, 0.034, 0.012, 1), "trim+metal", bone, at=key, local=yaw @ tr(0, 0, 0.28) @ rot(0, -90, 0) @ vm.Matrix.Diagonal((0.80, 1, 1, 1)), flat=True)
        b.add(vm.tube([(0, y, z) for z, y in ((0.38, -0.175), (0.68, -0.168), (0.97, -0.088), (1.17, -0.075), (1.34, -0.165))], 0.022, 5, [0.010, 0.022, 0.022, 0.018, 0.005]), glow, bone, at=key, local=yaw, ao=False)
    b.keep_part(b.path("Body") + "/6")   # belly thruster glow
