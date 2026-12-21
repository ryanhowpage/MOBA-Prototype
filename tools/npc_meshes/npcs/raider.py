"""Raider (the Raider pack, visuals/raider_model.gd): a lean, hunched
digitigrade scavenger robot in a ragged plate cloak, a wedge helm with a hot
ember slit visor, a notched scrap cleaver on its right arm and a hook claw on
its left. The captain (raider_leader, same script) is broader, with spiked
pauldrons, a horned helm, a round scrap buckler and a salvage banner.

Pivots: Body (hips; bob), the unnamed torso under it (hunched 18 degrees),
Cloak (sways), Head, Visor (the lit slit; RaiderAnim scales it), ArmR / ArmL
with their forearm pivots, Banner (captain), LegL / LegR. The chest ember
mote (pulses) is kept.
"""

from vm import cylinder, ellipsoid, loft, rbox, rot, slab, torus, tr, tube


def box(sx, sy, sz, bevel=0.3):
    """A small rounded box (one bevel segment keeps a camp monster light)."""
    return rbox(sx, sy, sz, bevel=bevel, segs=1)


def plate(outline, depth, bevel=0.01):
    return slab(outline, depth, bevel=bevel, segs=1)


def gr(x=0.0, y=0.0, z=0.0):
    """Godot's rotation_degrees order (Y, then X, then Z)."""
    return rot(0, y, 0) @ rot(x, 0, 0) @ rot(0, 0, z)


def _plane_yz(outline, depth, bevel=0.01):
    """A slab whose outline (u, v) lies in the YZ plane as (z=u, y=v)."""
    return plate(outline, depth, bevel=bevel), rot(0, -90, 0)


def build(b):
    leader = b.id.endswith("_leader")
    w = 1.18 if leader else 1.0
    ember = "part:0/1/2"
    body = b.bone("Body")
    # The torso and forearm pivots are rigid (unnamed, never posed), so their
    # pieces join the Body's and the arm's meshes: fewer draw calls, and
    # StaticBatch has nothing left to merge.
    torso_p = "0/1"
    torso = body

    # -- Hips: a pelvis shell, a belt with hanging tassets.
    b.add(loft([
        (-0.1, 0.13 * w, 0.12, 3.0),
        (0.0, 0.2 * w, 0.15, 3.2),
        (0.09, 0.19 * w, 0.14, 3.0),
    ], segs=12, cap0=0.4, cap1=0.2), "paint2", body, at="Body")
    b.add(cylinder(0.215 * w, 0.215 * w, 0.06, segs=16, bevel=0.015, n=3.0), "trim", body, at="Body",
          local=tr(0, 0.04, 0) @ rot(0, 0, 0))
    for s in (-1, 1):
        b.add(plate([(-0.07, 0.0), (0.07, 0.0), (0.06, -0.2), (0.0, -0.24), (-0.06, -0.2)], 0.025, bevel=0.008),
              "paint", body, at="Body", local=tr(s * 0.12 * w, -0.03, 0.14) @ rot(-8, s * 10, 0))
    b.add(plate([(-0.09, 0.0), (0.09, 0.0), (0.07, -0.18), (-0.07, -0.18)], 0.025, bevel=0.008),
          "paint", body, at="Body", local=tr(0, -0.03, -0.15) @ rot(8, 0, 0))

    # -- Torso: a hunched barrel chest widening into the shoulders, a waist
    # of spine segments, a raised collar and a lit reactor slot.
    b.add(loft([
        (0.02, 0.16 * w, 0.13, 3.0),
        (0.16, 0.22 * w, 0.16, 3.2),
        (0.36, 0.27 * w, 0.18, 3.6),
        (0.52, 0.29 * w, 0.17, 3.4),
        (0.6, 0.24 * w, 0.14, 3.0),
    ], segs=14, cap0=0.2, cap1=0.3), "trim", torso, at=torso_p)
    # Ribbed belly plates.
    for i in range(3):
        b.add(box(0.26 * w - i * 0.02, 0.045, 0.06, bevel=0.4), "paint2", torso, at=torso_p,
              local=tr(0, 0.08 + i * 0.065, 0.12 + i * 0.012) @ rot(-6, 0, 0))
    # Breastplate: a curved plate over the upper chest, notched for the slot.
    chest = loft([
        (0.24, 0.25 * w, 0.06, 2.6, 0.0, 0.0),
        (0.38, 0.29 * w, 0.075, 2.8, 0.0, 0.0),
        (0.5, 0.3 * w, 0.07, 2.8, 0.0, 0.0),
    ], segs=12, cap0=0.0, cap1=0.0)
    b.add(chest, "paint2", torso, at=torso_p, local=tr(0, 0, 0.12))
    # Collar ring of rust plate.
    b.add(loft([
        (0.44, 0.27 * w, 0.18, 3.2),
        (0.54, 0.3 * w, 0.2, 3.4),
        (0.6, 0.27 * w, 0.18, 3.2),
    ], segs=12, cap0=0.0, cap1=0.0), "paint", torso, at=torso_p)
    # Reactor slot: a recessed frame round the lit bar.
    b.add(box(0.22, 0.14, 0.05, bevel=0.3), "trim", torso, at=torso_p, local=tr(0, 0.3, 0.165))
    b.add(box(0.15, 0.08, 0.05, bevel=0.35), ember, torso, at=torso_p, local=tr(0, 0.3, 0.185))
    # Spine: a ridge of vertebra plates down the back.
    for i in range(4):
        b.add(box(0.08, 0.05, 0.1, bevel=0.4), "paint2", torso, at=torso_p,
              local=tr(0, 0.12 + i * 0.12, -0.17 - 0.01 * i) @ rot(20, 0, 0))
    # Pipes from the slot round under the arms.
    for s in (-1, 1):
        b.add(tube([(s * 0.08, 0.24, 0.17), (s * 0.2 * w, 0.22, 0.13), (s * 0.27 * w, 0.32, 0.02)], 0.018, segs=6),
              "paint2", torso, at=torso_p)

    # -- Shoulders: domed pauldrons; the captain's are spiked rust plates.
    for s in (-1, 1):
        b.add(ellipsoid(0.12 * w, 0.11 * w, 0.13 * w, segs=10, rings=6), "paint2", torso, at=torso_p,
              local=tr(s * 0.31 * w, 0.52, 0))
        b.add(loft([
            (0.0, 0.1 * w, 0.12 * w, 2.6),
            (0.06, 0.12 * w, 0.14 * w, 2.8),
            (0.1, 0.07 * w, 0.1 * w, 2.4),
        ], segs=14, cap0=0.0, cap1=0.5), "paint", torso, at=torso_p,
            local=tr(s * 0.33 * w, 0.56, 0) @ rot(0, 0, s * -28))
        if leader:
            b.add(plate([(-0.13, -0.04), (0.13, -0.04), (0.1, 0.04), (-0.1, 0.04)], 0.24, bevel=0.012),
                  "paint", torso, at=torso_p, local=tr(s * 0.4 * w, 0.62, 0) @ rot(0, 0, s * -20))
            for k, dz in enumerate((-0.07, 0.07)):
                b.add(cylinder(0.035, 0.0, 0.2 - 0.04 * k, segs=6), ember, torso, at=torso_p,
                      local=tr(s * 0.44 * w, 0.66, dz) @ rot(0, 0, s * -28))

    # -- Cloak: four ragged plate strips, each bent back and torn at the
    # hem, with a rivet line.
    cloak = b.bone("Cloak")
    for i in range(4):
        x = (-0.21 + i * 0.14) * w
        h = 0.62 - 0.1 * float(i % 2) + (0.12 if leader else 0.0)
        hem = [(-0.06, -h), (-0.03, -h + 0.06), (0.0, -h - 0.02), (0.035, -h + 0.05), (0.06, -h + 0.01)]
        outline = [(-0.065, 0.0)] + hem + [(0.065, 0.0)]
        strip = plate(outline, 0.022, bevel=0.006)
        b.add(strip, "paint", cloak, at="Cloak",
              local=tr(x, 0.0, -0.02 * i) @ gr(-6.0 + 4.0 * i, 0, (i - 1.5) * 4.0))
        b.add(box(0.13, 0.04, 0.035, bevel=0.3), "paint2", cloak, at="Cloak",
              local=tr(x, -0.03, -0.02 * i + 0.005) @ gr(-6.0 + 4.0 * i, 0, (i - 1.5) * 4.0))

    # -- Head: a wedge helm, a beaked faceplate and the lit slit.
    head = b.bone("Head")
    b.add(loft([
        (-0.04, 0.12, 0.13, 3.0, 0.0, -0.01),
        (0.06, 0.15, 0.16, 3.2, 0.0, 0.0),
        (0.16, 0.14, 0.15, 3.0, 0.0, -0.01),
        (0.22, 0.09, 0.11, 2.6, 0.0, -0.03),
    ], segs=12, cap0=0.3, cap1=0.5), "trim", head, at="Head")
    # Faceplate: a forward wedge (a beak) under the visor.
    b.add(loft([
        (0.0, 0.11, 0.1, 2.4),
        (0.1, 0.07, 0.06, 2.2),
        (0.17, 0.02, 0.02, 2.0),
    ], segs=8, cap0=0.0, cap1=0.3), "paint2", head, at="Head",
        local=tr(0, 0.04, 0.12) @ rot(80, 0, 0))
    # Brow ridge over the slit and cheek plates.
    b.add(box(0.3, 0.05, 0.08, bevel=0.35), "paint", head, at="Head", local=tr(0, 0.17, 0.12) @ rot(-12, 0, 0))
    for s in (-1, 1):
        b.add(plate([(0.0, 0.06), (0.14, 0.03), (0.12, -0.06), (0.0, -0.05)], 0.025, bevel=0.007), "paint", head,
              at="Head", local=tr(s * 0.145, 0.05, 0.02) @ rot(0, s * -90 + s * 12, 0))
    visor = b.bone("Visor")
    b.add(plate([(-0.12, -0.022), (0.12, -0.022), (0.1, 0.024), (-0.1, 0.024)], 0.04, bevel=0.008), "part:Visor",
          visor, at="Visor")
    if leader:
        for s in (-1, 1):
            b.add(tube([(s * 0.12, 0.18, -0.0), (s * 0.18, 0.3, -0.04), (s * 0.22, 0.4, -0.12), (s * 0.21, 0.46, -0.2)],
                       0.04, segs=8, radii=[0.045, 0.038, 0.024, 0.006]), "paint", head, at="Head")
            b.add(torus(0.045, 0.012, segs=12, minor_segs=5), "paint2", head, at="Head",
                  local=tr(s * 0.135, 0.2, -0.005) @ rot(0, 0, s * 40))
    else:
        b.add(tube([(0.1, 0.18, -0.06), (0.12, 0.32, -0.1), (0.135, 0.44, -0.12)], 0.012, segs=6,
                   radii=[0.016, 0.011, 0.008]), "paint2", head, at="Head")
        b.add(cylinder(0.03, 0.03, 0.04, segs=8, bevel=0.008), "trim", head, at="Head", local=tr(0.1, 0.16, -0.06))
        b.add(ellipsoid(0.03, 0.03, 0.03, segs=8, rings=5), ember, head, at="Head", local=tr(0.135, 0.45, -0.12))

    # -- Arms. Upper arms: a tapered limb with an elbow collar.
    for key, s in (("arm_r", 1), ("arm_l", -1)):
        arm_p = b.path(key)
        arm = b.bone(key)
        b.add(loft([
            (0.02, 0.06, 0.06, 2.6),
            (-0.18, 0.055, 0.055, 2.6),
            (-0.34, 0.048, 0.05, 2.4),
        ], segs=8, cap0=0.4, cap1=0.3), "paint2", arm, at=arm_p, local=tr(s * 0.02, 0, 0))
        b.add(cylinder(0.065, 0.065, 0.06, segs=8, bevel=0.012), "trim", arm, at=arm_p,
              local=tr(s * 0.02, -0.38, 0))
        fore_p = arm_p + "/1"
        fore = arm
        # Forearm gauntlet: thick, flared at the wrist.
        b.add(loft([
            (0.0, 0.05, 0.055, 2.6),
            (-0.14, 0.06, 0.065, 3.0),
            (-0.27, 0.065, 0.07, 3.2),
        ], segs=10, cap0=0.4, cap1=0.2), "trim", fore, at=fore_p)
        b.add(box(0.035, 0.22, 0.1, bevel=0.3), "paint2", fore, at=fore_p, local=tr(s * 0.06, -0.15, 0))
        if key == "arm_r":
            blade_len = 0.62 if leader else 0.52
            y0 = -0.24
            # The cleaver: a broad notched chopper, back spine thicker.
            L = blade_len
            outline = [
                (-0.04, y0 + 0.02), (0.12, y0 + 0.02), (0.17, y0 - 0.06),
                (0.19, y0 - L * 0.55), (0.21, y0 - L * 0.9), (0.14, y0 - L - 0.03),
                (0.06, y0 - L * 0.97), (0.07, y0 - L * 0.8), (0.03, y0 - L * 0.74),
                (0.05, y0 - L * 0.55), (0.0, y0 - L * 0.48), (0.02, y0 - L * 0.3),
                (-0.04, y0 - L * 0.2),
            ]
            sl, turn = _plane_yz(outline, 0.035, bevel=0.008)
            b.add(sl, "paint", fore, at=fore_p, local=turn)
            # Spine bar along the back of the blade.
            b.add(tube([(0, y0 - 0.02, 0.0), (0, y0 - L * 0.5, 0.025), (0, y0 - L * 0.85, 0.06)], 0.02, segs=6),
                  "paint2", fore, at=fore_p)
            # Rivets where it bolts to the gauntlet.
            for k in range(2):
                b.add(cylinder(0.018, 0.018, 0.05, segs=6), "trim", fore, at=fore_p,
                      local=tr(-0.025, y0 - 0.03 - 0.06 * k, 0.07) @ rot(0, 0, 90))
            # Lit cutting edge along the front.
            edge = tube([(0, y0 - 0.06, 0.175), (0, y0 - L * 0.55, 0.195), (0, y0 - L * 0.9, 0.215),
                         (0, y0 - L - 0.02, 0.15)], 0.016, segs=6, radii=[0.008, 0.018, 0.016, 0.006])
            b.add(edge, ember, fore, at=fore_p)
        elif leader:
            # The captain's buckler: a round scrap shield with a rim and boss.
            disc_at = tr(-0.07, -0.2, 0.05) @ rot(0, 0, 90)
            b.add(cylinder(0.25, 0.25, 0.045, segs=14, bevel=0.012), "paint", fore, at=fore_p, local=disc_at)
            b.add(torus(0.245, 0.02, segs=14, minor_segs=6), "paint2", fore, at=fore_p,
                  local=disc_at @ tr(0, 0.045, 0))
            for k in range(6):
                b.add(box(0.03, 0.02, 0.18, bevel=0.3), "trim", fore, at=fore_p,
                      local=disc_at @ tr(0, 0.05, 0) @ rot(0, k * 60, 0) @ tr(0, 0, 0.11))
            b.add(cylinder(0.08, 0.05, 0.05, segs=8, bevel=0.012), "trim", fore, at=fore_p,
                  local=disc_at @ tr(0, 0.04, 0))
            b.add(ellipsoid(0.05, 0.04, 0.05, segs=10, rings=6), ember, fore, at=fore_p,
                  local=disc_at @ tr(0, 0.085, 0))
        else:
            # Hook claw: two tapered curved talons and a thumb.
            for dz in (-0.05, 0.05):
                b.add(tube([(0, -0.24, dz), (0, -0.33, dz * 1.4 + 0.02), (0, -0.4, dz * 1.2 + 0.08),
                            (0, -0.41, dz * 0.8 + 0.13)], 0.03, segs=8, radii=[0.032, 0.026, 0.016, 0.004]),
                      "paint2", fore, at=fore_p)
            b.add(cylinder(0.05, 0.05, 0.06, segs=8, bevel=0.012), "trim", fore, at=fore_p,
                  local=tr(0, -0.27, 0) @ rot(90, 0, 0) @ tr(0, -0.03, 0))

    # -- Captain's salvage banner.
    if leader:
        ban = b.bone("Banner")
        b.add(tube([(0, 0.0, 0), (0, 0.9, 0)], 0.02, segs=8, radii=[0.024, 0.016]), "paint2", ban, at="Banner")
        b.add(cylinder(0.035, 0.035, 0.05, segs=8, bevel=0.01), "trim", ban, at="Banner", local=tr(0, 0.05, 0))
        b.add(cylinder(0.032, 0.0, 0.08, segs=6), ember, ban, at="Banner", local=tr(0, 0.9, 0))
        b.add(box(0.03, 0.03, 0.3, bevel=0.3), "trim", ban, at="Banner", local=tr(0, 0.86, -0.14))
        flag = [(0.0, 0.0), (-0.28, 0.0), (-0.27, -0.12), (-0.24, -0.2), (-0.2, -0.27), (-0.15, -0.22),
                (-0.1, -0.3), (-0.06, -0.24), (0.0, -0.3)]
        sl, turn = _plane_yz(list(reversed(flag)), 0.018, bevel=0.005)
        b.add(sl, "paint", ban, at="Banner", local=tr(0, 0.86, 0) @ turn)
        b.add(plate([(-0.05, -0.04), (0.05, -0.04), (0.0, 0.06)], 0.024, bevel=0.004), ember, ban, at="Banner",
              local=tr(0, 0.72, -0.14) @ rot(0, -90, 0))

    # -- Legs: digitigrade; thigh back, knee joint, shin forward, a hock and
    # a two-toed foot with a heel spur.
    for key in ("leg_l", "leg_r"):
        p = b.path(key)
        leg = b.bone(key)
        b.add(loft([
            (0.04, 0.07, 0.075, 2.8),
            (-0.15, 0.075, 0.08, 3.0),
            (-0.36, 0.05, 0.055, 2.6),
        ], segs=10, cap0=0.4, cap1=0.3), "paint2", leg, at=p, local=tr(0, 0, 0.06) @ rot(-15, 0, 0))
        b.add(box(0.1, 0.16, 0.05, bevel=0.3), "paint", leg, at=p, local=tr(0, -0.16, 0.13) @ rot(-15, 0, 0))
        b.add(cylinder(0.055, 0.055, 0.12, segs=8, bevel=0.015), "trim", leg, at=p,
              local=tr(-0.06, -0.4, 0.0) @ rot(0, 0, -90))
        b.add(loft([
            (0.0, 0.045, 0.05, 2.6),
            (-0.22, 0.05, 0.055, 2.8),
            (-0.42, 0.035, 0.04, 2.4),
        ], segs=8, cap0=0.3, cap1=0.3), "trim", leg, at=p, local=tr(0, -0.4, 0.0) @ rot(18, 0, 0))
        b.add(box(0.07, 0.24, 0.03, bevel=0.3), "paint2", leg, at=p,
              local=tr(0, -0.62, -0.06) @ rot(18, 0, 0))
        # Foot.
        for dx in (-0.035, 0.035):
            b.add(loft([
                (0.0, 0.03, 0.025, 2.4),
                (0.1, 0.025, 0.02, 2.2),
                (0.17, 0.008, 0.012, 2.0),
            ], segs=6, cap0=0.3, cap1=0.3), "paint", leg, at=p,
                local=tr(dx, -0.885, 0.02) @ rot(84, dx * 120, 0))
        b.add(cylinder(0.04, 0.04, 0.08, segs=8, bevel=0.012), "paint2", leg, at=p,
              local=tr(-0.04, -0.86, 0.0) @ rot(0, 0, -90))
        b.add(cylinder(0.02, 0.0, 0.1, segs=6), "trim", leg, at=p, local=tr(0, -0.86, -0.03) @ rot(-120, 0, 0))

    # The chest ember mote (a small glowing sphere that pulses) stays.
    mote = [n["path"] for n in b.rig["nodes"]
            if n["path"].startswith("0/1/") and n["path"].count("/") == 2 and n.get("mesh") == "SphereMesh"]
    b.keep_part(mote[-1])
