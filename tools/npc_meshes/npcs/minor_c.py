"""Minor C (scrap hound): a feral derelict robot dog. A deep-chested
chassis of riveted scrap plates over an exposed rib frame, glowing spine
fins, a boxy muzzle with a cracked visor, a hinged jaw with fangs, piston
legs with paws and a whip aerial tail. Leaders (minor_c_leader) wear
spiked shoulder pauldrons.

Pivots: Body (bob), Head (sway), Jaw (gape and bite), Eye (visor),
leg_*/knee_* (gait), the tail (sway).
"""

import math

from vm import cylinder, loft, moved, rbox, rot, slab, tr, tube

from npcs._wild import collar, crystal, hook, joint

TILT = rot(-8, 0, 0)


def build(b):
    leader = b.id.endswith("_leader")
    body = b.bone("Body")
    # Chassis: a deep chest narrowing to the haunches (trim frame).
    chassis = loft([(-0.6, 0.24, 0.2, 3.0, 0, 0.0), (-0.35, 0.27, 0.22, 3.2, 0, 0.0),
                    (0.0, 0.26, 0.2, 3.2, 0, 0.02), (0.35, 0.3, 0.26, 3.4, 0, 0.03),
                    (0.6, 0.27, 0.24, 3.0, 0, 0.0)], segs=16, cap0=0.25, cap1=0.25)
    b.add(chassis, "trim", body, at="Body", local=TILT @ rot(90, 0, 0))
    # Exposed ribs along each flank.
    for s in (-1, 1):
        for k in range(4):
            z = 0.22 - k * 0.14
            b.add(tube([(s * 0.2, 0.18, z), (s * 0.29, 0.02, z - 0.02), (s * 0.26, -0.16, z - 0.03),
                        (s * 0.14, -0.24, z - 0.03)], 0.022, segs=5), "paint", body, at="Body", local=TILT)
        # Shoulder and hip housings.
        for z in (0.45, -0.45):
            b.add(moved(joint(0.12, 0.08), tr(0, 0, 0)), "paint", body, at="Body",
                  local=TILT @ tr(s * 0.29, -0.08, z))
    # Dorsal armor: three overlapping riveted plates (paint).
    for k, z in enumerate((0.3, 0.0, -0.3)):
        w = 0.27 - 0.02 * k
        plate = rbox(w * 2, 0.07, 0.36, bevel=0.3, segs=2)
        b.add(plate, "paint", body, at="Body", local=TILT @ tr(0, 0.27 - 0.02 * k, z) @ rot(-6, 0, 0))
        for s in (-1, 1):
            for zz in (-0.12, 0.12):
                b.add(cylinder(0.018, 0.014, 0.02, segs=5), "trim", body, at="Body",
                      local=TILT @ tr(s * (w - 0.04), 0.3 - 0.02 * k, z + zz))
    # Glowing spine fins (each its own glow part).
    for k, z in enumerate((0.25, -0.05, -0.35)):
        hgt = 0.24 - k * 0.04
        fin = slab([(-0.11, 0.0), (0.11, 0.0), (0.05, hgt * 0.6), (-0.02, hgt), (-0.08, hgt * 0.5)], 0.05, bevel=0.008)
        # One glow part for all three (same material: separate pieces
        # would only be merged again by the batcher).
        b.add(fin, "part:" + b.path("Body") + "/2", body, at="Body",
              local=TILT @ tr(0, 0.3 - 0.02 * k, z) @ rot(0, 90, 0))

    # Head: a boxy muzzle and skull plate with ears and the visor.
    head = b.bone("Head")
    skull = loft([(-0.08, 0.2, 0.15, 3.6, 0, 0.0), (0.15, 0.23, 0.17, 3.8, 0, 0.0),
                  (0.3, 0.19, 0.13, 3.4, 0, 0.02), (0.38, 0.15, 0.09, 3.0, 0, 0.03)],
                 segs=14, cap0=0.2, cap1=0.05)
    b.add(skull, "paint", head, at="Head", local=rot(90, 0, 0))
    b.add(rbox(0.36, 0.06, 0.3, bevel=0.3, segs=2), "trim", head, at="Head", local=tr(0, 0.16, 0.12) @ rot(-8, 0, 0))
    for s in (-1, 1):
        ear = slab([(-0.06, 0.0), (0.06, 0.0), (0.0, 0.3)], 0.035, bevel=0.008)
        b.add(ear, "trim", head, at="Head", local=tr(s * 0.16, 0.14, 0.0) @ rot(-30, 0, s * -15))
        b.add(cylinder(0.04, 0.04, 0.04, segs=8), "paint", head, at="Head",
              local=tr(s * 0.215, 0.0, 0.18) @ rot(0, 0, 90))
    # Visor: a slot with a crack chipped out of one corner.
    vis = slab([(-0.18, -0.04), (0.18, -0.04), (0.18, 0.02), (0.1, 0.04), (0.06, 0.015), (0.02, 0.04), (-0.18, 0.04)],
               0.04, bevel=0.006)
    b.add(vis, "part:Eye", b.bone("Eye"), at="Eye", local=tr(0, 0, 0.01))
    # Jaw: an underslung scoop with four fangs.
    jaw = b.bone("Jaw")
    lower = loft([(0.0, 0.18, 0.06, 3.0), (0.25, 0.18, 0.07, 3.2), (0.48, 0.14, 0.05, 3.0)],
                 segs=14, cap0=0.1, cap1=0.2)
    b.add(lower, "trim", jaw, at="Jaw", local=tr(0, -0.07, 0.03) @ rot(12, 0, 0) @ rot(90, 0, 0))
    jp = b.path("Jaw")
    for i, s in enumerate((-1, 1)):
        role = "part:%s/1" % jp
        b.add(hook([(0, 0, 0), (0, 0.06, 0.005), (0, 0.11, -0.01)], 0.03, segs=6), role, jaw, at="Jaw",
              local=tr(s * 0.12, -0.03, 0.43))
        b.add(hook([(0, 0, 0), (0, 0.05, 0.0)], 0.02, segs=5), role, jaw, at="Jaw", local=tr(s * 0.07, -0.02, 0.46))

    # Legs: piston thigh on a hip drum, knee collar, shin and a clawed paw.
    for key in ("fl", "fr", "bl", "br"):
        sx = 1 if key[1] == "r" else -1
        sz = 1 if key[0] == "f" else -1
        hip, knee = "leg_" + key, "knee_" + key
        hb, kb = b.bone(hip), b.bone(knee)
        b.add(loft([(0.04, 0.09, 0.11, 3.0), (-0.12, 0.1, 0.12, 3.0), (-0.3, 0.07, 0.08, 3.0)], segs=8,
                   cap0=0.3, cap1=0.2), "paint", hb, at=hip, local=rot(sz * -15, 0, 0))
        b.add(tube([(sx * 0.07, -0.02, sz * -0.04), (sx * 0.07, -0.28, sz * 0.03)], 0.025, segs=6), "trim", hb, at=hip)
        b.add(moved(joint(0.065, 0.14), tr(0, 0, 0)), "trim", kb, at=knee)
        b.add(loft([(0.0, 0.06, 0.07, 3.0), (-0.2, 0.05, 0.055, 3.0), (-0.32, 0.045, 0.05, 3.0)], segs=8,
                   cap0=0.2, cap1=0.0), "paint", kb, at=knee, local=rot(sz * 15, 0, 0))
        paw = rbox(0.13, 0.06, 0.15, bevel=0.35, segs=2)
        b.add(paw, "trim", kb, at=knee, local=tr(0, -0.35, sz * -0.06 + 0.04))
        for t in (-1, 0, 1):
            b.add(hook([(0, 0, 0), (0, -0.01, 0.06), (0, -0.04, 0.09)], 0.016, segs=5), "trim", kb, at=knee,
                  local=tr(t * 0.04, -0.35, sz * -0.06 + 0.1))

    # Tail: a segmented whip aerial with a lit bulb.
    tail = "0/10"
    tb = b.bone(tail)
    b.add(collar(0.06, 0.05, 0.08), "trim", tb, at=tail, local=rot(-60, 0, 0))
    b.add(hook([(0, 0, 0), (0, 0.18, -0.06), (0, 0.38, -0.16), (0, 0.5, -0.23)], 0.035, r1=0.015, segs=6),
          "trim", tb, at=tail)
    for t in (0.14, 0.3):
        b.add(cylinder(0.035, 0.035, 0.03, segs=8), "paint", tb, at=tail,
              local=tr(0, t + 0.02, -0.05 - (t - 0.14) * 0.6) @ rot(-25, 0, 0))
    b.add(crystal(0.16, 0.06, sides=6, tip=0.5), "part:%s/1" % tail, tb, at=tail, local=tr(0, 0.47, -0.21) @ rot(-25, 0, 0))

    if leader:
        for i, s in enumerate((-1, 1)):
            pad = loft([(-0.24, 0.13, 0.16, 3.0), (0.0, 0.16, 0.2, 3.0), (0.24, 0.12, 0.14, 3.0)], segs=10,
                       cap0=0.3, cap1=0.3)
            b.add(pad, "paint", body, at="Body", local=tr(s * 0.36, 0.25, 0.35) @ rot(-10, 0, s * -25) @ rot(90, 0, 0)
                  @ rot(0, 0, 0))
            spike = "part:%s/12" % b.path("Body")
            b.add(crystal(0.36, 0.07, sides=5), spike, body, at="Body",
                  local=tr(s * 0.42, 0.33, 0.35) @ rot(0, 0, s * -30))
            b.add(crystal(0.2, 0.05, sides=5), spike, body, at="Body",
                  local=tr(s * 0.4, 0.3, 0.2) @ rot(-20, 0, s * -40))
    _ = math
