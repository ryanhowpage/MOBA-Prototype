"""Melee minion (Bulwark): a hovering armored wedge behind a curved tower
shield, with two forward scissor blades on hinged arms.

Pivots: Body (bobs, lunges), blade_l / blade_r (sweep in for the slash),
Eye (the lit slit; flashes on hits). The belly thruster disc is kept.
"""

import math

from vm import loft, rbox, slab, tube, cylinder, deform, merge, moved, rot, tr


def _shield_curve(bm, depth=0.22, width=0.78):
    """Bend a flat (XY) shield back round a vertical axis."""
    def fn(co):
        co.z -= depth * (co.x / width) ** 2
        return co
    deform(bm, fn)
    return bm


def build(b):
    body = b.bone("Body")
    # Chassis: a soft wedge, broad at the skirt, narrowing to a ridged back.
    b.add(loft([
        (-0.52, 0.50, 0.62, 3.2, 0.0, -0.08),
        (-0.30, 0.58, 0.68, 3.6, 0.0, -0.06),
        (0.05, 0.54, 0.62, 3.4, 0.0, -0.06),
        (0.38, 0.40, 0.50, 3.0, 0.0, -0.1),
        (0.52, 0.26, 0.36, 2.6, 0.0, -0.14),
    ], segs=24, cap0=0.15, cap1=0.25), "paint", body, at="Body")
    # Armor skirt plates round the hover ring, and a darker belly.
    for s in (-1, 1):
        b.add(rbox(0.08, 0.46, 0.9, bevel=0.35), "trim", body, at="Body",
              local=tr(s * 0.6, -0.2, -0.1) @ rot(0, 0, s * 9))
        # Three vent louvres down each flank.
        for i in range(3):
            b.add(rbox(0.04, 0.05, 0.42, bevel=0.4), "trim", body, at="Body",
                  local=tr(s * 0.6, 0.16 - i * 0.1, -0.16) @ rot(0, 0, s * 4))
    b.add(cylinder(0.42, 0.56, 0.12, segs=24, bevel=0.03), "trim", body, at="Body",
          local=tr(0, -0.6, -0.1))
    # Back ridge, exhaust stack and an aerial.
    b.add(rbox(0.14, 0.12, 0.9, bevel=0.45), "trim", body, at="Body", local=tr(0, 0.5, -0.22))
    b.add(cylinder(0.11, 0.09, 0.28, segs=14, bevel=0.02), "trim", body, at="Body",
          local=tr(0, 0.2, -0.72) @ rot(-70, 0, 0))
    b.add(tube([(0.26, 0.42, -0.5), (0.3, 0.75, -0.62), (0.31, 0.95, -0.7)], 0.018, segs=6), "trim", body, at="Body")

    # Tower shield: tall, curved, chamfered at the top and pointed below.
    outline = [(-0.78, 0.5), (-0.62, 0.66), (0.62, 0.66), (0.78, 0.5),
               (0.72, -0.28), (0.36, -0.58), (0.0, -0.68), (-0.36, -0.58), (-0.72, -0.28)]
    shield = _shield_curve(slab(outline, 0.14, bevel=0.03))
    b.add(shield, "trim", body, at="Body", local=tr(0, 0.05, 0.66) @ rot(-14, 0, 0))
    # A raised paint panel under the slit, and a top lip.
    panel = _shield_curve(slab([(-0.6, 0.0), (0.6, 0.0), (0.56, -0.36), (0.26, -0.5), (-0.26, -0.5), (-0.56, -0.36)],
                               0.04, bevel=0.012))
    b.add(panel, "paint", body, at="Body", local=tr(0, 0.05, 0.66) @ rot(-14, 0, 0) @ tr(0, 0.06, 0.085))
    lip = _shield_curve(slab([(-0.8, -0.07), (0.8, -0.07), (0.8, 0.07), (-0.8, 0.07)], 0.24, bevel=0.03))
    b.add(lip, "paint", body, at="Body", local=tr(0, 0.72, 0.5) @ rot(-14, 0, 0))
    # A boss in the shield's lower point.
    b.add(cylinder(0.11, 0.08, 0.06, segs=16, bevel=0.015), "paint", body, at="Body",
          local=tr(0, 0.05, 0.66) @ rot(-14, 0, 0) @ tr(0, -0.4, 0.06) @ rot(90, 0, 0))

    # The lit slit: a visor bar set into the shield.
    eye = b.bone("Eye")
    b.add(_shield_curve(slab([(-0.4, -0.045), (0.4, -0.045), (0.36, 0.045), (-0.36, 0.045)], 0.05, bevel=0.01),
                        depth=0.1, width=0.78), "part:Eye", eye, at="Eye", local=tr(0, 0, 0.01))

    # Blades: a hinge collar on a short arm, then a long hooked blade with a
    # lit cutting edge along its underside.
    for key, s in (("blade_l", -1), ("blade_r", 1)):
        bone = b.bone(key)
        glow = b.node(b.path(key) + "/1")["role"]
        yaw = rot(0, s * -8, 0)
        b.add(cylinder(0.11, 0.11, 0.22, segs=16, bevel=0.02), "trim", bone, at=key,
              local=tr(0, -0.11, 0))
        b.add(rbox(0.1, 0.16, 0.36, bevel=0.35), "paint", bone, at=key, local=yaw @ tr(0, 0, 0.16))
        blade = [(0.0, 0.1), (0.56, 0.12), (0.92, 0.16), (1.14, 0.02), (1.02, -0.08), (0.6, -0.12), (0.0, -0.12)]
        # Outline in (z, y); slab is built in XY, so turn it to run along +Z.
        bl = slab(blade, 0.07, bevel=0.012)
        b.add(bl, "trim", bone, at=key, local=yaw @ tr(0, 0, 0.12) @ rot(0, -90, 0))
        edge = tube([(0, -0.15, 0.2), (0, -0.16, 0.7), (0, -0.12, 1.04), (0, 0.0, 1.22)], 0.022, segs=6,
                    radii=[0.012, 0.022, 0.02, 0.008])
        b.add(edge, glow, bone, at=key, local=yaw)

    b.keep_part(b.path("Body") + "/6")   # belly thruster glow
    _ = (math, merge, moved)
