"""Overclock Sentinel (buff camp, visuals/sentinel_model.gd): a stocky
derelict guard construct running far past its limits. A barrel chest of
riveted plate with an open cage round the amber overclock core and its two
spinning cooling rings, broad layered pauldrons, a squat helm with one tall
visor slit and two heat horns, long arms ending in heavy knuckled fists,
three finned heat vents on its back and short legs on wide feet.

Pivots: Body (bob), Core (SentinelAnim scales it with heat), Rings and its
two spinning ring pivots, Head, ArmL / ArmR, Vents (stretch with heat), the
two leg pivots (sway).
"""

from vm import cylinder, ellipsoid, loft, rbox, rot, slab, torus, tr, tube


def box(sx, sy, sz, bevel=0.3):
    return rbox(sx, sy, sz, bevel=bevel, segs=1)


def plate(outline, depth, bevel=0.01):
    return slab(outline, depth, bevel=bevel, segs=1)


def gr(x=0.0, y=0.0, z=0.0):
    """Godot's rotation_degrees order (Y, then X, then Z)."""
    return rot(0, y, 0) @ rot(x, 0, 0) @ rot(0, 0, z)


HOT = "part:0/8"


def build(b):
    body = b.bone("Body")

    # -- Torso: a barrel chest (wide, flat-fronted), a narrower armored waist.
    b.add(loft([
        (-0.12, 0.42, 0.3, 3.4),
        (0.05, 0.5, 0.34, 3.8),
        (0.3, 0.54, 0.35, 4.0),
        (0.5, 0.5, 0.33, 3.6),
        (0.56, 0.42, 0.28, 3.0),
    ], segs=16, cap0=0.1, cap1=0.25), "paint", body, at="Body")
    # Recess behind the cage: a dark socket the core sits in.
    b.add(cylinder(0.26, 0.24, 0.12, segs=14, bevel=0.02), "trim", body, at="Body",
          local=tr(0, 0.2, 0.22) @ rot(90, 0, 0))
    # Waist: stacked armored rings.
    for i, (y, r) in enumerate(((-0.2, 0.34), (-0.32, 0.31), (-0.44, 0.27))):
        b.add(cylinder(r, r * 0.95, 0.1, segs=14, bevel=0.02, n=3.0), "trim", body, at="Body",
              local=tr(0, y, 0))
    # Riveted chest seam lines either side of the cage.
    for s in (-1, 1):
        b.add(box(0.035, 0.5, 0.04, bevel=0.3), "trim", body, at="Body",
              local=tr(s * 0.38, 0.22, 0.33) @ rot(0, s * 20, 0))
        for k in range(4):
            b.add(cylinder(0.018, 0.015, 0.03, segs=6), "trim", body, at="Body",
                  local=tr(s * 0.44, 0.04 + k * 0.12, 0.31) @ rot(90, s * 20, 0))
    # Cage: two curved uprights and a top bar, over the core.
    for s in (-1, 1):
        b.add(tube([(s * 0.25, -0.1, 0.34), (s * 0.3, 0.2, 0.44), (s * 0.26, 0.5, 0.38)], 0.055, segs=8),
              "trim", body, at="Body")
    b.add(tube([(-0.3, 0.5, 0.38), (0.0, 0.54, 0.42), (0.3, 0.5, 0.38)], 0.06, segs=8), "trim", body, at="Body")
    b.add(tube([(-0.22, -0.1, 0.34), (0.0, -0.13, 0.38), (0.22, -0.1, 0.34)], 0.045, segs=8), "trim", body, at="Body")
    # Core: a faceted crystal heart.
    core = b.bone("Core")
    b.add(ellipsoid(0.2, 0.22, 0.2, segs=8, rings=6), "part:Core", core, at="Core")
    # Cooling rings (front ring in XY, side ring in YZ, as before).
    ra = b.bone("0/6/0")
    b.add(torus(0.32, 0.024, segs=24, minor_segs=6), "part:0/6/0/0", ra, at="0/6/0", local=rot(90, 0, 0))
    for k in range(4):
        b.add(box(0.06, 0.04, 0.07), "trim", ra, at="0/6/0", local=rot(0, 0, k * 90 + 45) @ tr(0, 0.32, 0))
    rb = b.bone("0/6/1")
    b.add(torus(0.395, 0.018, segs=24, minor_segs=6), "part:0/6/1/0", rb, at="0/6/1", local=rot(0, 0, 90))

    # -- Pauldrons: three layered plates each, with a hot seam on top.
    for s in (-1, 1):
        base = tr(s * 0.66, 0.5, 0) @ rot(0, 0, s * -14)
        b.add(loft([
            (-0.1, 0.2, 0.28, 3.0),
            (0.04, 0.23, 0.32, 3.2),
            (0.12, 0.2, 0.29, 3.0),
        ], segs=12, cap0=0.0, cap1=0.4), "paint", body, at="Body", local=base)
        for k in range(2):
            b.add(plate([(-0.2, 0.0), (0.2, 0.0), (0.18, -0.08), (-0.18, -0.08)], 0.56 - k * 0.06, bevel=0.015),
                  "trim", body, at="Body", local=base @ tr(s * (0.08 + k * 0.05), -0.1 - k * 0.08, 0) @ rot(0, 0, s * -12))
        b.add(box(0.3, 0.04, 0.46), HOT, body, at="Body", local=base @ tr(0, 0.14, 0))
        b.add(box(0.06, 0.06, 0.5), "trim", body, at="Body", local=base @ tr(s * 0.17, 0.13, 0))

    # -- Head: a squat helm with a crest, a narrow faceplate and one tall
    # visor slit; heat horns with hot tips.
    head = b.bone("Head")
    b.add(loft([
        (-0.08, 0.19, 0.18, 3.6),
        (0.08, 0.22, 0.21, 4.0),
        (0.22, 0.2, 0.2, 3.4),
        (0.28, 0.14, 0.15, 2.8),
    ], segs=14, cap0=0.1, cap1=0.4), "paint", head, at="Head")
    b.add(box(0.5, 0.07, 0.46, bevel=0.3), "trim", head, at="Head", local=tr(0, 0.25, -0.01))
    b.add(box(0.07, 0.12, 0.4, bevel=0.35), "trim", head, at="Head", local=tr(0, 0.32, -0.02))
    # Faceplate frame round the slit.
    b.add(box(0.15, 0.32, 0.06, bevel=0.3), "trim", head, at="Head", local=tr(0, 0.07, 0.19))
    b.add(box(0.06, 0.23, 0.05, bevel=0.3), "part:Eye", head, at="Head", local=tr(0, 0.08, 0.215))
    # Jaw guard.
    b.add(plate([(-0.18, 0.0), (0.18, 0.0), (0.12, -0.1), (-0.12, -0.1)], 0.12, bevel=0.012), "trim", head,
          at="Head", local=tr(0, -0.06, 0.15))
    for s in (-1, 1):
        b.add(tube([(s * 0.16, 0.28, -0.04), (s * 0.2, 0.42, -0.09), (s * 0.23, 0.56, -0.14)], 0.035, segs=6,
                   radii=[0.045, 0.032, 0.018]), "trim", head, at="Head")
        b.add(ellipsoid(0.032, 0.04, 0.032, segs=8, rings=5), HOT, head, at="Head", local=tr(s * 0.23, 0.58, -0.14))

    # -- Arms: shoulder ball, upper arm, a hot elbow, a flared forearm and a
    # heavy fist with knuckle plates and a hot knuckle band.
    for key, s in (("arm_l", -1), ("arm_r", 1)):
        p = b.path(key)
        arm = b.bone(key)
        b.add(ellipsoid(0.15, 0.15, 0.15, segs=10, rings=6), "trim", arm, at=p, local=tr(s * 0.02, -0.02, 0))
        b.add(loft([
            (-0.06, 0.12, 0.13, 3.0),
            (-0.28, 0.13, 0.14, 3.2),
            (-0.46, 0.11, 0.12, 3.0),
        ], segs=12, cap0=0.3, cap1=0.3), "trim", arm, at=p, local=tr(s * 0.06, 0, 0) @ rot(0, 0, s * 6))
        b.add(plate([(-0.13, 0.08), (0.13, 0.08), (0.12, -0.16), (-0.12, -0.16)], 0.06, bevel=0.012), "paint", arm,
              at=p, local=tr(s * 0.18, -0.2, 0) @ rot(0, s * 90, s * 6))
        b.add(ellipsoid(0.1, 0.1, 0.1, segs=10, rings=6), HOT, arm, at=p, local=tr(s * 0.06, -0.55, 0))
        b.add(loft([
            (-0.6, 0.1, 0.11, 3.0),
            (-0.8, 0.12, 0.13, 3.4),
            (-0.98, 0.14, 0.15, 3.6),
        ], segs=12, cap0=0.3, cap1=0.1), "paint", arm, at=p, local=tr(s * 0.08, 0, 0.04))
        b.add(cylinder(0.15, 0.15, 0.05, segs=12, bevel=0.015, n=3.4), "trim", arm, at=p,
              local=tr(s * 0.08, -0.99, 0.05))
        # Fist: a squared block with a knuckle ridge forward and a thumb.
        b.add(box(0.36, 0.28, 0.36, bevel=0.25), "trim", arm, at=p, local=tr(s * 0.08, -1.13, 0.06))
        for k in range(4):
            b.add(box(0.08, 0.09, 0.08, bevel=0.35), "paint", arm, at=p,
                  local=tr(s * 0.08 + (k - 1.5) * 0.085, -1.22, 0.23))
        b.add(box(0.1, 0.16, 0.1, bevel=0.35), "paint", arm, at=p,
              local=tr(s * 0.08 - s * 0.19, -1.1, 0.14) @ rot(0, 0, s * 15))
        b.add(cylinder(0.205, 0.205, 0.045, segs=12, n=3.4), HOT, arm, at=p, local=tr(s * 0.08, -1.02, 0.06))

    # -- Back vents: three heat fins in a housing, each with a lit core.
    vp = "0/14"
    vents = b.bone(vp)
    b.add(box(0.78, 0.18, 0.12, bevel=0.3), "trim", vents, at=vp, local=tr(0, -0.02, 0.0))
    for i in range(3):
        x = (i - 1) * 0.26
        tall = 0.5 + 0.12 * float(1 - abs(i - 1))
        fin = [(-0.11, 0.0), (0.11, 0.0), (0.09, tall * 0.8), (0.0, tall), (-0.11, tall * 0.85)]
        sl = plate(fin, 0.1, bevel=0.012)
        b.add(sl, "trim", vents, at=vp, local=tr(x, -0.03, -0.06) @ rot(-18, 0, 0) @ rot(0, -90, 0))
        b.add(box(0.035, tall * 0.7, 0.14), HOT, vents, at=vp,
              local=tr(x, 0.0, -0.08) @ rot(-18, 0, 0) @ tr(0, tall * 0.42, 0))

    # -- Legs: thick thigh, hot knee, armored shin, wide foot with toes.
    for path, s in (("0/15", -1), ("0/16", 1)):
        leg = b.bone(path)
        b.add(loft([
            (0.04, 0.12, 0.13, 3.0),
            (-0.14, 0.13, 0.15, 3.2),
            (-0.3, 0.11, 0.13, 3.0),
        ], segs=12, cap0=0.3, cap1=0.2), "paint", leg, at=path)
        b.add(ellipsoid(0.06, 0.06, 0.06, segs=8, rings=5), HOT, leg, at=path, local=tr(s * 0.13, -0.22, 0.1))
        b.add(box(0.2, 0.18, 0.1, bevel=0.3), "trim", leg, at=path, local=tr(0, -0.32, 0.1) @ rot(-8, 0, 0))
        b.add(loft([
            (0.0, 0.15, 0.2, 3.4, 0.0, 0.0),
            (0.08, 0.16, 0.23, 3.6, 0.0, 0.02),
            (0.12, 0.13, 0.2, 3.0, 0.0, 0.03),
        ], segs=12, cap0=0.0, cap1=0.3), "trim", leg, at=path, local=tr(0, -0.56, 0.06))
        for k in range(3):
            b.add(box(0.08, 0.07, 0.1, bevel=0.35), "paint", leg, at=path,
                  local=tr((k - 1) * 0.1, -0.53, 0.3))
