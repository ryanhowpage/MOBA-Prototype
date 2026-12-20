"""Major (the hollow warden): a hulking horned beetle-golem. Two ribbed
wing-case shells part over a glowing seam, crystal clusters grow out of
them, a segmented belly hangs below, and a helmeted head carries a great
curved horn tipped in crystal, two swept side horns, sickle mandibles and
gem eyes. A lit core shows between curved chest plates. Four column legs
on armored thighs end in clawed feet.

Pivots: Body (bob), Head (sway), Eye, Core (pulse), mandible_* (scissor),
leg_*/knee_* (gait).
"""

import math

from vm import cylinder, deform, ellipsoid, loft, moved, rot, scl, slab, torus, tr, tube

from npcs._wild import arc, cluster, collar, crystal, hook, joint, shell

# One wing case (elytron) in its own space: half widths and its placement
# on Body, as the old shell halves sat.
ER = (0.56, 0.74, 1.0)


def _elytron_place(s):
    return tr(s * 0.32, 0.12, -0.15) @ rot(0, 0, s * -10)


def _on_elytron(x, z, lift=0.0):
    rx, ry, rz = ER
    q = 1.0 - (x / rx) ** 2 - (z / rz) ** 2
    return ry * math.sqrt(max(q, 0.0)) + lift


def build(b):
    body = b.bone("Body")
    crystal_role = "part:" + b.path("Head") + "/2"
    # Wing cases: domes cut flat underneath, with a rolled lower edge and
    # two raised ribs each.
    for s in (-1, 1):
        place = _elytron_place(s)
        el = shell(ER[0], ER[1], ER[2], belly=0.15, segs=26, rings=14)
        b.add(el, "paint", body, at="Body", local=place)
        b.add(moved(torus(1.0, 0.05, segs=36, minor_segs=6), scl(ER[0] * 0.98, 1.0, ER[2] * 0.98)), "trim", body,
              at="Body", local=place @ tr(0, 0.0, 0))
        for xr in (0.25, 0.62):
            x = -s * ER[0] * 0.1 + s * ER[0] * xr * 0.9
            b.add(arc(lambda z, x=x: (x, _on_elytron(x, z, 0.012), z), -0.85, 0.85, 12, 0.03, segs=5), "trim", body,
                  at="Body", local=place)
        # Panel line across the case.
        for z in (-0.45, 0.2):
            w = ER[0] * math.sqrt(max(1.0 - (z / ER[2]) ** 2, 0.0)) * 0.92
            b.add(arc(lambda x, z=z: (x, _on_elytron(x, z, 0.008), z), -w, w, 10, 0.018, segs=5), "trim", body,
                  at="Body", local=place)
    # The glowing seam between the cases: a jagged crack blade.
    seam = []
    for i in range(13):
        z = -1.05 + 1.85 * i / 12.0
        seam.append((z, 0.0))
    top = [(z, 0.45 + 0.34 * math.sqrt(max(1.0 - ((z + 0.15) / 1.0) ** 2, 0.0)) + (0.03 if i % 2 else -0.02))
           for i, (z, _) in enumerate(seam)]
    outline = [(-z, y) for z, y in [(p[0], 0.12) for p in seam]] + [(-z, y) for z, y in reversed(top)]
    b.add(slab(outline, 0.07, bevel=0.01), "part:" + b.path("Body") + "/2", body, at="Body", local=rot(0, 90, 0))
    # Belly: segmented underside plates.
    b.add(shell(0.8, 0.4, 0.9, belly=0.8, segs=22, rings=10), "trim", body, at="Body")
    for z in (-0.55, -0.25, 0.05, 0.35):
        w = 0.8 * math.sqrt(max(1.0 - (z / 0.9) ** 2, 0.0))
        b.add(arc(lambda t, w=w, z=z: (w * 0.97 * math.cos(t), -0.02 - 0.3 * math.sin(t), z), 0.15, math.pi - 0.15,
                  12, 0.03, segs=5), "paint", body, at="Body")

    # Crystal clusters on the shells (old spots, so idle glow still fits).
    spots = [(-0.45, -0.3), (0.5, 0.0), (0.35, -0.65), (-0.3, -0.85), (-0.55, 0.25), (0.15, -0.45)]
    for i, (x, z) in enumerate(spots):
        s = 1 if x > 0 else -1
        # Surface height of that case at (x, z).
        lx = (x - s * 0.32)
        y = 0.12 + _on_elytron(lx, z + 0.15) - 0.06
        h = 0.5 + 0.17 * (i % 3)
        b.add(cluster(h, 0.11, seed=i, count=2), crystal_role, body, at="Body",
              local=tr(x, y, z) @ rot(-15 + 10 * (i % 3), 40 * i, s * -22))
        b.add(collar(0.17, 0.13, 0.09, segs=10), "trim", body, at="Body", local=tr(x, y - 0.03, z) @ rot(0, 0, s * -22))

    # Head: a helmet with a brow ridge, the great horn and side horns.
    head = b.bone("Head")
    helm = loft([(-0.32, 0.36, 0.28, 2.6, 0, 0.0), (-0.05, 0.44, 0.33, 2.8, 0, -0.02),
                 (0.2, 0.4, 0.29, 2.6, 0, -0.01), (0.36, 0.26, 0.2, 2.4, 0, 0.04)], segs=22, cap0=0.25, cap1=0.3)
    b.add(helm, "paint", head, at="Head", local=rot(90, 0, 0))
    b.add(arc(lambda x: (x, 0.2 - 0.6 * x * x, 0.3 - 0.3 * x * x), -0.36, 0.36, 10, 0.045, segs=6), "trim", head,
          at="Head")
    horn = [(0, 0.12, 0.05), (0, 0.34, 0.22), (0, 0.55, 0.45), (0, 0.7, 0.66), (0, 0.76, 0.76)]
    b.add(hook(horn, 0.15, r1=0.05, segs=10), "trim", head, at="Head")
    for t in (0.2, 0.45):
        p = horn[1] if t < 0.3 else horn[2]
        b.add(moved(torus(0.11 if t < 0.3 else 0.09, 0.025, segs=16, minor_segs=5), rot(-50, 0, 0)), "paint", head,
              at="Head", local=tr(*p))
    b.add(crystal(0.3, 0.075, sides=6), crystal_role, head, at="Head", local=tr(0, 0.73, 0.7) @ rot(55, 0, 0))
    for s in (-1, 1):
        b.add(hook([(s * 0.25, 0.12, 0.12), (s * 0.45, 0.32, 0.22), (s * 0.58, 0.5, 0.25), (s * 0.6, 0.62, 0.2)],
                   0.09, r1=0.012, segs=8), "trim", head, at="Head")
    # Eyes in hooded sockets.
    eye = b.bone("Eye")
    ep = b.path("Eye")
    for i, s in enumerate((-1, 1)):
        b.add(ellipsoid(0.075, 0.065, 0.06, segs=10, rings=6), "part:%s/%d" % (ep, i), eye, at="Eye",
              local=tr(s * 0.17, 0, 0.0))
        b.add(moved(torus(0.08, 0.022, segs=14, minor_segs=5), rot(90, 0, 0)), "trim", eye, at="Eye",
              local=tr(s * 0.17, 0.0, -0.02) @ rot(-10, s * 20, 0))
    # Mandibles: sickles with inner teeth.
    for side, s in (("l", -1), ("r", 1)):
        key = "mandible_" + side
        mb = b.bone(key)
        b.add(joint(0.07, 0.12), "trim", mb, at=key)
        b.add(hook([(0, 0, 0), (s * 0.06, -0.04, 0.16), (s * 0.04, -0.05, 0.32), (-s * 0.06, -0.04, 0.44),
                    (-s * 0.14, -0.03, 0.48)], 0.075, r1=0.01, segs=8), "paint", mb, at=key)
        for k in range(2):
            z = 0.14 + 0.13 * k
            b.add(hook([(0, 0, 0), (-s * 0.06, 0.0, 0.02)], 0.022, segs=5), "trim", mb, at=key,
                  local=tr(s * 0.02, -0.04, z))

    # Core between two curved chest plates.
    core = b.bone("Core")
    b.add(ellipsoid(0.22, 0.26, 0.2, segs=10, rings=6), "part:Core", core, at="Core")
    b.add(moved(torus(0.26, 0.035, segs=20, minor_segs=6), rot(90, 0, 0)), "trim", body, at="Body",
          local=tr(0, 0.05, 0.66))
    for s in (-1, 1):
        plate = slab([(-0.2, -0.32), (0.18, -0.28), (0.2, 0.28), (-0.16, 0.32)], 0.08, bevel=0.015)
        deform(plate, lambda co: _curve(co))
        b.add(plate, "trim", body, at="Body", local=tr(s * 0.3, 0.05, 0.72) @ rot(-10, s * 25, 0))

    # Legs: armored thigh on a hip drum, knee collar, banded column, claws.
    for key in ("fl", "fr", "bl", "br"):
        sx = 1 if key[1] == "r" else -1
        hip, knee = "leg_" + key, "knee_" + key
        hb, kb = b.bone(hip), b.bone(knee)
        b.add(moved(joint(0.17, 0.22), rot(0, 90, 0)), "trim", hb, at=hip)
        thigh = loft([(0.05, 0.15, 0.16, 3.0), (-0.15, 0.17, 0.18, 3.2), (-0.36, 0.12, 0.13, 3.0)], segs=12,
                     cap0=0.3, cap1=0.2)
        b.add(thigh, "trim", hb, at=hip, local=tr(sx * 0.02, 0, 0) @ rot(0, 0, sx * 35))
        b.add(slab([(-0.14, -0.18), (0.14, -0.18), (0.16, 0.12), (0.0, 0.2), (-0.16, 0.12)], 0.05, bevel=0.012),
              "paint", hb, at=hip, local=tr(sx * 0.17, -0.12, 0) @ rot(0, sx * 90, 0) @ rot(0, 0, 0) @ rot(-10, 0, 0))
        b.add(moved(joint(0.15, 0.3), rot(0, 90, 0)), "trim", kb, at=knee)
        col = loft([(0.0, 0.17, 0.17, 2.4), (-0.25, 0.19, 0.19, 2.4), (-0.44, 0.22, 0.22, 2.4)], segs=14,
                   cap0=0.2, cap1=0.0)
        b.add(col, "paint", kb, at=knee)
        for y in (-0.15, -0.32):
            b.add(cylinder(0.205 + (-y) * 0.06, 0.205 + (-y) * 0.06, 0.04, segs=14), "trim", kb, at=knee,
                  local=tr(0, y, 0))
        b.add(cylinder(0.25, 0.23, 0.08, segs=14), "trim", kb, at=knee, local=tr(0, -0.52, 0))
        for t in (-1, 0, 1):
            a = math.radians(t * 35)
            b.add(hook([(0, 0, 0), (0, -0.02, 0.1), (0, -0.07, 0.16)], 0.045, segs=6), "trim", kb, at=knee,
                  local=tr(math.sin(a) * 0.2, -0.47, math.cos(a) * 0.2) @ rot(0, math.degrees(a), 0))
    _ = (cluster, tube)


def _curve(co):
    co.z -= 0.18 * co.x * co.x
    return co
