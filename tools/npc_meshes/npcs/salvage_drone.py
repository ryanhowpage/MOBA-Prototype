"""Salvage drone (and the last, payout drone: salvage_drone_last uses this
script). A banded armored pod with six vertical armor ribs, a floodlight
eye in a hooded socket, a mast up to a three-bladed rotor inside a guard
ring, and four jointed clamp arms with pincer tips. The decoys carry a
lashed bundle of scrap; the last one a gold crate and a lit beacon on a
mast.

Pivots: Body (bobs), Rotor (spins), the four arms (sway), Eye (the
floodlight; flashes on hits), Core (the last drone's beacon; pulses).
The belly thruster disc is kept.
"""

import math

from vm import cylinder, deform, lathe, loft, rbox, rot, slab, torus, tr, tube

ARMS = ("0/5", "0/6", "0/7", "0/8")


def _twist(co):
    """Pitches a blade (radius along X, chord along Y) more toward its tip."""
    co.z += co.y * 0.4 * co.x
    return co


def build(b):
    last = b.id.endswith("_last")
    body = b.bone("Body")

    # -- Pod: a rounded capsule pinched at a belt, a domed cap, a flat keel.
    pod = loft([
        (-0.62, 0.55, 0.55, 2.0),
        (-0.5, 0.86, 0.86, 2.0),
        (-0.25, 0.92, 0.92, 2.0),
        (0.1, 0.86, 0.86, 2.0),
        (0.38, 0.74, 0.74, 2.0),
        (0.56, 0.5, 0.5, 2.0),
    ], segs=18, cap0=0.05, cap1=0.25)
    b.add(pod, "trim" if not last else "paint2", body, at="Body")
    # Belt band and a lip round the cap.
    b.add(torus(0.92, 0.05, segs=20, minor_segs=5), "paint", body, at="Body", local=tr(0, -0.12, 0))
    b.add(torus(0.74, 0.04, segs=20, minor_segs=5), "paint", body, at="Body", local=tr(0, 0.38, 0))
    # Six armor ribs down the sides (curved, riveted top and bottom).
    for k in range(6):
        a = 30 + k * 60
        rib = tube([(0.0, 0.48, 0.72), (0.0, 0.2, 0.89), (0.0, -0.12, 0.96), (0.0, -0.42, 0.9), (0.0, -0.56, 0.62)],
                   0.06, segs=6, radii=[0.03, 0.055, 0.06, 0.055, 0.03])
        b.add(rib, "paint", body, at="Body", local=rot(0, a, 0))
        for y, z in ((0.3, 0.86), (-0.38, 0.94)):
            b.add(cylinder(0.025, 0.02, 0.03, segs=6), "trim", body, at="Body",
                  local=rot(0, a, 0) @ tr(0, y, z + 0.02) @ rot(90, 0, 0))
    # Keel plate underneath and a mast up to the rotor hub.
    b.add(cylinder(0.6, 0.45, 0.12, segs=16, bevel=0.03), "paint", body, at="Body", local=tr(0, -0.66, 0))
    b.add(cylinder(0.12, 0.09, 0.28, segs=10), "paint", body, at="Body", local=tr(0, 0.5, 0))

    # -- Eye: a floodlight lens inside a hooded socket (the Eye part is
    # turned to face forward: its local +Y points out of the pod).
    eye = b.bone("Eye")
    b.add(lathe([(0.0, 0.1), (0.1, 0.09), (0.16, 0.05), (0.18, 0.0), (0.18, -0.06), (0.0, -0.06)], segs=16),
          "part:Eye", eye, at="Eye")
    b.add(lathe([(0.2, 0.06), (0.21, 0.11), (0.25, 0.09), (0.26, -0.04), (0.2, -0.14)], segs=16,
                cap0=False, cap1=False), "paint", eye, at="Eye")
    # A visor hood over the lens (Eye-local +Y is forward, -Z is up).
    hood = slab([(-0.3, -0.12), (0.3, -0.12), (0.22, 0.2), (-0.22, 0.2)], 0.06, bevel=0.02, segs=1)
    b.add(hood, "paint", eye, at="Eye", local=tr(0, 0.0, -0.25) @ rot(-12, 0, 0))

    # -- Rotor: hub, three swept blades and a guard ring on three spokes.
    rotor = b.bone("Rotor")
    b.add(lathe([(0.0, 0.1), (0.1, 0.08), (0.16, 0.02), (0.16, -0.05), (0.08, -0.08)], segs=14), "paint", rotor,
          at="Rotor")
    for k in range(3):
        blade = slab([(0.12, -0.06), (0.82, -0.04), (0.9, 0.0), (0.82, 0.07), (0.12, 0.07)], 0.025, bevel=0.0)
        blade = deform(blade, _twist)
        b.add(blade, "trim", rotor, at="Rotor", local=rot(0, k * 120, 0) @ rot(-90 + 12, 0, 0))
        b.add(rbox(0.86, 0.035, 0.07, bevel=0.0), "paint", rotor, at="Rotor",
              local=rot(0, k * 120 + 60, 0) @ tr(0.53, -0.04, 0))
    b.add(torus(1.0, 0.045, segs=28, minor_segs=5, squash=1.4), "paint", rotor, at="Rotor")
    b.add(torus(0.96, 0.02, segs=28, minor_segs=4), "trim", rotor, at="Rotor", local=tr(0, -0.05, 0))

    # -- Arms (local +X points outward): a shoulder collar, an upper strut
    # down to a lit knuckle, a forearm and two pincer talons.
    for apath in ARMS:
        arm = b.bone(apath)
        b.add(cylinder(0.11, 0.11, 0.14, segs=12, bevel=0.02), "paint", arm, at=apath,
              local=rot(0, 0, 90) @ tr(0, -0.07, 0))
        up = loft([(0.0, 0.07, 0.075, 3.0), (0.3, 0.06, 0.065, 3.0), (0.5, 0.05, 0.055, 3.0)], segs=8,
                  cap0=0.3, cap1=0.3)
        ang = math.degrees(math.atan2(-0.2, 0.5))
        b.add(up, "paint" if not last else "trim", arm, at=apath, local=rot(0, 0, ang - 90))
        b.add(lathe([(0.0, 0.1), (0.07, 0.07), (0.1, 0.0), (0.07, -0.07), (0.0, -0.1)], segs=10),
              "part:" + apath + "/1", arm, at=apath, local=tr(0.5, -0.2, 0))
        fore = loft([(0.0, 0.065, 0.07, 3.0), (-0.3, 0.055, 0.06, 3.0), (-0.48, 0.045, 0.05, 3.0)], segs=8,
                    cap0=0.3, cap1=0.3)
        b.add(fore, "trim" if not last else "paint", arm, at=apath, local=tr(0.5, -0.24, 0) @ rot(0, 0, 10))
        b.add(cylinder(0.07, 0.07, 0.12, segs=8), "paint", arm, at=apath,
              local=tr(0.6, -0.72, 0) @ rot(90, 0, 0) @ tr(0, -0.06, 0))
        for s in (-1, 1):
            talon = tube([(0, 0, 0), (0, -0.12, s * 0.03), (0.02, -0.22, s * 0.0), (0.04, -0.27, -s * 0.03)], 0.03,
                         segs=5, radii=[0.03, 0.026, 0.018, 0.006])
            b.add(talon, "trim", arm, at=apath, local=tr(0.6, -0.72, s * 0.06))

    if last:
        # Gold crate: a framed box with corner caps, a lit seam, and the
        # beacon on a ribbed mast.
        b.add(rbox(0.6, 0.45, 0.6, bevel=0.12, segs=2), "trim", body, at="Body", local=tr(0, -0.9, 0))
        for sx in (-1, 1):
            for sz in (-1, 1):
                b.add(rbox(0.1, 0.49, 0.1, bevel=0.3, segs=1), "paint", body, at="Body",
                      local=tr(sx * 0.29, -0.9, sz * 0.29))
        b.add(rbox(0.63, 0.06, 0.63, bevel=0.2, segs=1), "part:0/9/0", body, at="Body", local=tr(0, -0.9, 0))
        for sx in (-1, 1):
            b.add(tube([(sx * 0.22, -0.68, 0), (sx * 0.25, -0.6, 0)], 0.03, segs=6), "paint", body, at="Body")
        b.add(cylinder(0.035, 0.025, 0.48, segs=8), "paint", body, at="Body", local=tr(0, 0.58, 0))
        for k in range(3):
            b.add(torus(0.05, 0.015, segs=10, minor_segs=4), "trim", body, at="Body", local=tr(0, 0.66 + k * 0.1, 0))
        core = b.bone("Core")
        b.add(lathe([(0.0, 0.15), (0.09, 0.11), (0.14, 0.0), (0.09, -0.11), (0.0, -0.15)], segs=14), "part:Core",
              core, at="Core")
        b.add(torus(0.17, 0.018, segs=16, minor_segs=4), "paint", core, at="Core", local=rot(90, 0, 0))
        b.add(torus(0.17, 0.018, segs=16, minor_segs=4), "paint", core, at="Core", local=rot(90, 0, 90))
        b.keep_part("0/12")
    else:
        # A lashed bundle of scrap: plates, a bent girder and a pipe.
        b.add(rbox(0.46, 0.28, 0.4, bevel=0.2, segs=1), "paint", body, at="Body",
              local=tr(0.05, -0.82, 0.05) @ rot(10, 25, -8))
        b.add(rbox(0.28, 0.24, 0.32, bevel=0.2, segs=1), "trim", body, at="Body",
              local=tr(-0.2, -0.86, -0.15) @ rot(-15, -10, 20))
        girder = slab([(-0.3, -0.04), (0.3, -0.04), (0.32, 0.04), (-0.28, 0.05)], 0.1, bevel=0.01, segs=1)
        b.add(girder, "trim", body, at="Body", local=tr(0.0, -0.7, -0.05) @ rot(0, 40, 12))
        b.add(tube([(-0.25, -0.78, 0.22), (0.0, -0.74, 0.28), (0.25, -0.8, 0.2)], 0.045, segs=8), "paint", body,
              at="Body")
        for s in (-1, 1):
            b.add(tube([(s * 0.3, -0.62, -0.25), (s * 0.32, -0.95, 0.0), (s * 0.3, -0.62, 0.25)], 0.012, segs=4),
                  "paint", body, at="Body")
        b.keep_part("0/11")
