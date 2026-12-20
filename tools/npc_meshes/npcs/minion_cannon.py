"""Cannon minion (Siege crawler): a low armored crawler on four jointed legs
with a domed turret and a long braked barrel.

Pivots: Body (bobs), leg_lf/lb/rf/rb (step in diagonal pairs), Turret,
Barrel (elevates and kicks), Core (power cells, pulses), Eye (sensor slit).
"""

from vm import loft, rbox, slab, tube, cylinder, torus, lathe, rot, tr


def build(b):
    body = b.bone("Body")
    # Hull: a bevelled tank chassis, sloped at the nose and tail.
    b.add(loft([
        (-0.82, 0.5, 0.18, 4.0, 0.0, -0.04),
        (-0.7, 0.66, 0.26, 4.4),
        (0.0, 0.7, 0.27, 4.6),
        (0.62, 0.64, 0.25, 4.4),
        (0.86, 0.46, 0.15, 4.0, 0.0, -0.05),
    ], segs=24, cap0=0.15, cap1=0.15, axis='y'), "paint", body, at="Body", local=rot(90, 0, 0))
    # Armored nose wedge with a sensor slit, side skirts and a back plate.
    b.add(slab([(-0.55, -0.16), (0.55, -0.16), (0.5, 0.14), (-0.5, 0.14)], 0.42, bevel=0.04), "trim", body,
          at="Body", local=tr(0, -0.04, 0.86) @ rot(20, 0, 0))
    eye = b.bone("Eye")
    b.add(rbox(0.46, 0.06, 0.05, bevel=0.4), "part:Eye", eye, at="Eye")
    for s in (-1, 1):
        b.add(rbox(0.06, 0.24, 1.3, bevel=0.35), "trim", body, at="Body", local=tr(s * 0.7, -0.06, 0.02))
        for i in range(4):
            b.add(cylinder(0.025, 0.025, 0.02, segs=8), "trim", body, at="Body",
                  local=tr(s * 0.735, 0.0, -0.45 + i * 0.32) @ rot(0, 0, s * -90))
    # Power cells in a cage at the back.
    core = b.bone("Core")
    b.add(rbox(0.76, 0.18, 0.18, bevel=0.45), "part:Core", core, at="Core")
    b.add(rbox(0.9, 0.06, 0.28, bevel=0.3), "trim", body, at="Body", local=tr(0, 0.25, -0.86))
    for x in (-0.44, 0.0, 0.44):
        b.add(rbox(0.05, 0.28, 0.26, bevel=0.3), "trim", body, at="Body", local=tr(x, 0.12, -0.86))
    # Legs: hip collar, armored thigh strut down to a three-toed foot.
    for key, sx, sz in (("leg_lb", -1, -1), ("leg_lf", -1, 1), ("leg_rb", 1, -1), ("leg_rf", 1, 1)):
        leg = b.bone(key)
        b.add(cylinder(0.13, 0.13, 0.16, segs=16, bevel=0.02), "trim", leg, at=key,
              local=rot(0, 0, 90) @ tr(0, -0.08, 0))
        hip = (sx * 0.06, 0.0, 0.0)
        knee = (sx * 0.34, 0.12, sz * 0.18)
        ankle = (sx * 0.42, -0.62, sz * 0.2)
        b.add(tube([hip, knee], 0.12, segs=12, radii=[0.14, 0.105]), "paint", leg, at=key)
        b.add(tube([knee, ankle], 0.1, segs=12, radii=[0.105, 0.07]), "trim", leg, at=key)
        b.add(cylinder(0.125, 0.125, 0.14, segs=14, bevel=0.02), "paint", leg, at=key,
              local=tr(*knee) @ rot(0, 0, 90) @ tr(0, -0.07, 0))
        for t in (-1, 0, 1):
            b.add(slab([(0.0, -0.04), (0.2, -0.02), (0.24, 0.0), (0.0, 0.05)], 0.06, bevel=0.012), "trim", leg, at=key,
                  local=tr(ankle[0], -0.66, ankle[2]) @ rot(0, 90 - sx * 90 + t * 35 + (0 if sz > 0 else 0), 0)
                  @ rot(0, -90, 0) @ rot(0, sz * 90 * sx, 0))
        b.add(cylinder(0.08, 0.06, 0.08, segs=12, bevel=0.015), "paint", leg, at=key,
              local=tr(ankle[0], -0.7, ankle[2]))
    # Turret: a low dome on a race ring.
    turret = b.bone("Turret")
    b.add(cylinder(0.52, 0.5, 0.08, segs=28, bevel=0.02), "trim", turret, at="Turret", local=tr(0, -0.2, 0))
    b.add(lathe([(0.48, -0.12), (0.47, 0.06), (0.4, 0.16), (0.24, 0.23), (0.0, 0.25)], segs=28, cap0=True, cap1=False),
          "paint", turret, at="Turret")
    b.add(rbox(0.36, 0.08, 0.22, bevel=0.35), "trim", turret, at="Turret", local=tr(0, 0.25, -0.18))
    # Barrel: mantlet, tapered tube with a band and a slotted muzzle brake.
    barrel = b.bone("Barrel")
    bp = b.path("Barrel")
    b.add(rbox(0.36, 0.3, 0.24, bevel=0.35), "trim", barrel, at="Barrel", local=tr(0, 0, 0.08))
    b.add(lathe([(0.15, 0.0), (0.14, 0.4), (0.11, 1.2), (0.11, 1.34)], segs=18, cap0=False, cap1=False),
          "paint", barrel, at="Barrel", local=rot(90, 0, 0))
    b.add(torus(0.13, 0.03, segs=18, minor_segs=6), "trim", barrel, at="Barrel", local=tr(0, 0, 0.5) @ rot(90, 0, 0))
    b.add(cylinder(0.16, 0.16, 0.2, segs=18, bevel=0.02), "trim", barrel, at="Barrel",
          local=tr(0, 0, 1.34) @ rot(90, 0, 0))
    b.add(torus(0.155, 0.035, segs=20, minor_segs=6), b.node(bp + "/1")["role"], barrel, at=bp + "/1",
          local=rot(-90, 0, 0) @ tr(0, 0.04, 0) @ rot(90, 0, 0))
