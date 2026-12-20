"""Minor A (shardback mite): a low armored crawler with a segmented rust
carapace, a wedge head with gem eyes, six jointed legs, two crab pincers and
glowing nebula crystals breaking through its back around a lit core.
Leaders (minor_a_leader) grow more and taller crystals and carry spiked
rim plates.

Pivots: Body (bob), Eye, Core (glow), leg_*/knee_* (gait), pincer_*/finger_*
(the clack).
"""

import math

from vm import cylinder, ellipsoid, loft, merge, moved, rbox, rot, slab, torus, tr, tube, scl

from npcs._wild import arc, cluster, collar, dome_y, hook, joint, shell

RX, RY, RZ = 0.74, 0.33, 0.85   # carapace (Body space, centered on Body)
# The old mite is one body material, so "trim" would resolve to the paint:
# the seams, joints and claws take the look's trim color instead.
TRIM = "rgb:3a2c28"


def _shards(leader):
    # Same spots as the old model (NpcModels._shardback), so the idle glow
    # and the attack burst still rise from them.
    spots = [(0, 0.3, -0.1), (-0.3, 0.22, 0.1), (0.28, 0.24, -0.3), (0.05, 0.22, 0.3)]
    if leader:
        spots += [(-0.25, 0.2, -0.45), (0.35, 0.18, 0.2), (0, 0.26, -0.55)]
    out = []
    for i, (x, y, z) in enumerate(spots):
        h = 0.5 + 0.2 * (i % 3) + (0.25 if leader else 0.0)
        out.append((x, z, h, (-20 + 12 * (i % 4)) * 0.6, 18 * (1 - i % 3) * 0.8))
    return out


def build(b):
    leader = b.id.endswith("_leader")
    body = b.bone("Body")
    # Carapace: a low dome with a raised spine ridge, flat belly.
    cara = shell(RX, RY, RZ, belly=0.35, segs=24, rings=14)

    def ridge(co):
        if co.y > 0.0:
            co.y += 0.05 * max(0.0, 1.0 - abs(co.x) / 0.18) * (co.y / RY)
        return co
    from vm import deform
    deform(cara, ridge)
    b.add(cara, "paint", body, at="Body")
    # Segment seams across the back and a rolled rim round the edge.
    for z in (-0.5, -0.2, 0.12, 0.42):
        w = RX * math.sqrt(max(1.0 - (z / RZ) ** 2, 0.0)) * 0.94
        b.add(arc(lambda x, z=z: (x, dome_y(x, z, RX, RY, RZ) + 0.012, z), -w, w, 8, 0.022, segs=5),
              TRIM, body, at="Body")
    b.add(moved(torus(1.0, 0.035, segs=32, minor_segs=5), scl(RX * 0.99, 1.0, RZ * 0.99)),
          TRIM, body, at="Body", local=tr(0, -0.01, 0))
    # Belly plates.
    b.add(shell(RX * 0.86, 0.14, RZ * 0.86, belly=1.0, segs=20, rings=8), TRIM, body, at="Body",
          local=tr(0, -0.08, 0))
    # Spiked rim plates on a leader.
    if leader:
        # Six a side, mirrored, each pointing straight out from the rim
        # (rot Y turns +X to the radial direction; the upward tilt is
        # applied first, in the spike's own space).
        for k in range(6):
            a = math.pi * (0.14 + 0.72 * k / 5.0)
            for s in (-1, 1):
                x, z = s * math.sin(a) * RX, -math.cos(a) * RZ
                b.add(hook([(0, 0, 0), (0.05, 0.04, 0), (0.13, 0.05, 0)], 0.05, segs=5), TRIM, body,
                      at="Body", local=tr(x * 0.97, 0.02, z * 0.97) @ rot(0, math.degrees(math.atan2(-z, x)), 0)
                      @ rot(0, 0, 12))

    # Head: a wedge plate with a brow ridge, mouth palps and gem eyes.
    head = loft([(0.48, 0.3, 0.17, 2.6, 0.0, -0.02), (0.66, 0.33, 0.19, 2.6, 0.0, -0.03),
                 (0.84, 0.27, 0.15, 2.4, 0.0, -0.01), (0.98, 0.15, 0.08, 2.2, 0.0, 0.03)],
                segs=20, cap0=0.0, cap1=0.3)
    b.add(head, "paint", body, at="Body", local=tr(0, 0.02, 0) @ rot(90, 0, 0))
    b.add(arc(lambda x: (x, 0.19 - 0.25 * x * x, 0.82 - 0.4 * x * x), -0.28, 0.28, 10, 0.03), TRIM, body,
          at="Body")
    for s in (-1, 1):
        b.add(hook([(s * 0.08, -0.06, 0.9), (s * 0.1, -0.12, 1.02), (s * 0.05, -0.17, 1.08)], 0.035, segs=6),
              TRIM, body, at="Body")
        b.add(moved(torus(0.075, 0.018, segs=14, minor_segs=5), rot(90, 0, 0)), TRIM, body, at="Body",
              local=tr(s * 0.12, 0.12, 0.885) @ rot(-20, s * 12, 0))
    eye = b.bone("Eye")
    for i, s in enumerate((-1, 1)):
        role = "part:" + b.path("Eye") + "/%d" % i
        b.add(ellipsoid(0.07, 0.06, 0.06, segs=10, rings=6), role, eye, at="Eye", local=tr(s * 0.12, 0, 0.01))

    # Back crystals in collars, round a core gem.
    crystal_role = "part:" + b.path("Body") + "/11"
    for i, (x, z, h, tx, tz) in enumerate(_shards(leader)):
        y = dome_y(x, z, RX, RY, RZ)
        place = tr(x, y - 0.04, z) @ rot(tx, 30 * i, tz)
        b.add(cluster(h * 0.9, 0.085, seed=i, count=2 if i % 2 == 0 else 1), crystal_role, body, at="Body",
              local=place)
        b.add(collar(0.13, 0.1, 0.08), TRIM, body, at="Body",
              local=tr(x, y - 0.05, z) @ rot(tx * 0.5, 0, tz * 0.5))
    core = b.bone("Core")
    b.add(ellipsoid(0.15, 0.2, 0.15, segs=8, rings=5), "part:Core", core, at="Core", local=tr(0, 0.12, 0))
    b.add(collar(0.2, 0.16, 0.08, segs=12), TRIM, body, at="Body",
          local=tr(0, dome_y(0, -0.1, RX, RY, RZ) - 0.03, -0.1))

    # Legs: an arched femur on the hip, a knee collar, a spiked shin.
    for side, s in (("l", -1), ("r", 1)):
        for i in range(3):
            hip = "leg_%s%d" % (side, i)
            knee = "knee_%s%d" % (side, i)
            hb, kb = b.bone(hip), b.bone(knee)
            b.add(moved(joint(0.07, 0.1), rot(0, 90, 0)), TRIM, hb, at=hip)
            b.add(tube([(0, 0, 0), (s * 0.16, 0.12, 0), (s * 0.32, 0.14, 0), (s * 0.44, 0.08, 0)], 0.05,
                       radii=[0.06, 0.055, 0.048, 0.042], segs=7), "paint", hb, at=hip)
            b.add(moved(joint(0.055, 0.09), rot(0, 90, 0)), TRIM, kb, at=knee)
            b.add(hook([(0, 0, 0), (s * 0.05, -0.18, 0), (s * 0.07, -0.36, 0), (s * 0.06, -0.52, 0)], 0.045,
                       r1=0.008, segs=7), "paint", kb, at=knee)
            b.add(hook([(s * 0.03, -0.1, 0), (s * 0.1, -0.02, 0), (s * 0.12, 0.05, 0)], 0.02, segs=5), TRIM, kb,
                  at=knee)

    # Pincers: a fat curved jaw with teeth and a hinged finger over it.
    for side, s in (("l", -1), ("r", 1)):
        pin, fin = "pincer_" + side, "finger_" + side
        pb, fb = b.bone(pin), b.bone(fin)
        b.add(joint(0.08, 0.12), TRIM, pb, at=pin)
        jaw = tube([(0, 0, 0), (0, 0, 0.18), (s * -0.01, 0, 0.36), (s * -0.04, 0, 0.5), (s * -0.07, 0, 0.56)], 0.1,
                   segs=9, radii=[0.08, 0.11, 0.085, 0.04, 0.008])
        b.add(moved(jaw, scl(1.0, 0.8, 1.0)), "paint", pb, at=pin)
        for k in range(3):
            z = 0.2 + k * 0.1
            b.add(hook([(-s * 0.05, 0.05, z), (-s * 0.08, 0.1, z + 0.02)], 0.02, segs=5), TRIM, pb, at=pin)
        b.add(hook([(0, 0, 0), (-s * 0.02, 0.05, 0.16), (-s * 0.06, 0.04, 0.32), (-s * 0.12, -0.01, 0.42)], 0.055,
                   r1=0.01, segs=8), "paint", fb, at=fin)
    _ = (merge, rbox, slab)
