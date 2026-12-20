"""Minor B (drift jelly): a see-through scalloped bell with glowing radial
canals, a faceted nucleus, a rolled lappet margin, frilled oral arms and
beaded, tapering tendrils. Leaders (minor_b_leader) carry eight tendrils
and a spiked crystal crown (the Halo spins).

Pivots: Body (bob), Core (pulse), Eye, tendril*/tip* (drift, trail, lash),
Halo (spin, leader).
"""

import math

from vm import cylinder, deform, ellipsoid, loft, moved, rot, scl, torus, tr, tube

from npcs._wild import crystal, hook

R, H = 0.74, 0.64          # bell radius and height over Body
LOBES = 8


def _bell_r(y):
    """Bell radius at height y (0 margin .. H crown)."""
    t = min(max(y / H, 0.0), 1.0)
    return R * math.sqrt(max(1.0 - t * t, 0.0)) * (1.0 + 0.04 * (1.0 - t))


def build(b):
    leader = b.id.endswith("_leader")
    body = b.bone("Body")
    # Bell: a dome whose margin flares into scallops between the lobes.
    rings = [(0.0, R * 1.02, R * 1.02, 2.0)]
    for k in range(1, 9):
        y = H * k / 9.0
        rr = _bell_r(y)
        rings.append((y, rr, rr, 2.0))
    bell = loft(rings, segs=32, cap0=0.0, cap1=0.25)

    def scallop(co):
        if co.y < H * 0.35:
            a = math.atan2(co.z, co.x)
            w = 1.0 - co.y / (H * 0.35)
            k = 1.0 + 0.05 * w * math.cos(LOBES * a)
            co.x *= k
            co.z *= k
            co.y -= 0.05 * w * max(math.cos(LOBES * a), 0.0)
        return co
    deform(bell, scallop)
    b.add(bell, "paint", body, at="Body")
    # Rolled margin and a lappet between each canal.
    rim = moved(torus(R * 0.98, 0.045, segs=40, minor_segs=6), scl(1.0, 0.7, 1.0))
    deform(rim, lambda co: _wave(co))
    b.add(rim, "trim", body, at="Body", local=tr(0, 0.01, 0))
    for k in range(LOBES):
        a = 2.0 * math.pi * (k + 0.5) / LOBES
        b.add(moved(ellipsoid(0.11, 0.035, 0.07, segs=8, rings=4), rot(0, -math.degrees(a), 0)), "trim", body,
              at="Body", local=tr(math.cos(a) * R * 0.97, -0.05, math.sin(a) * R * 0.97))
    # Glowing radial canals up the bell to the crown.
    canal = "part:" + b.path("tendril0") + "/0"
    for k in range(LOBES):
        a = 2.0 * math.pi * k / LOBES
        pts = []
        for i in range(8):
            y = H * (0.06 + 0.86 * i / 7.0)
            rr = _bell_r(y) + 0.012
            pts.append((math.cos(a) * rr, y, math.sin(a) * rr))
        b.add(tube(pts, 0.016, segs=5), canal, body, at="Body")
    b.add(moved(torus(0.16, 0.02, segs=20, minor_segs=5), tr(0, 0, 0)), canal, body, at="Body",
          local=tr(0, H * 0.93, 0))
    # Inner umbrella floor, darker, under the nucleus.
    b.add(moved(ellipsoid(R * 0.8, 0.06, R * 0.8, segs=24, rings=6), tr(0, 0, 0)), "trim", body, at="Body",
          local=tr(0, 0.04, 0))
    # Nucleus: a faceted gem with a ring round it (pulses with Core).
    core = b.bone("Core")
    b.add(ellipsoid(0.24, 0.28, 0.24, segs=10, rings=6), "part:Core", core, at="Core")
    b.add(moved(torus(0.3, 0.018, segs=24, minor_segs=5), rot(18, 0, 12)), "part:Core", core, at="Core")
    # Eyes: two lenses in rimmed sockets on the bell front.
    eye = b.bone("Eye")
    for i, s in enumerate((-1, 1)):
        b.add(ellipsoid(0.065, 0.065, 0.05, segs=10, rings=6), "part:" + b.path("Eye") + "/%d" % i, eye, at="Eye",
              local=tr(s * 0.16, 0, 0.015))
        b.add(moved(torus(0.07, 0.016, segs=14, minor_segs=5), rot(90, 0, 0)), "trim", eye, at="Eye",
              local=tr(s * 0.16, 0, -0.005) @ rot(-20, s * 14, 0))
    # Oral arms: four frilled ribbons hanging from the center.
    for k in range(4):
        a = 2.0 * math.pi * (k + 0.25) / 4
        pts = [(math.cos(a) * (0.05 + 0.04 * i), -0.02 - 0.12 * i, math.sin(a) * (0.05 + 0.04 * i)) for i in range(5)]
        b.add(tube(pts, 0.06, segs=6, radii=[0.07, 0.08, 0.065, 0.045, 0.02]), "trim", body, at="Body")

    # Tendrils: beaded root segment with a collar, tapering curled tip.
    n = 8 if leader else 6
    for i in range(n):
        root, tip = "tendril%d" % i, "tip%d" % i
        rb, tb = b.bone(root), b.bone(tip)
        b.add(cylinder(0.075, 0.065, 0.07, segs=10), "trim", rb, at=root, local=tr(0, -0.03, 0))
        b.add(tube([(0, 0, 0), (0, -0.2, 0.01), (0, -0.4, 0), (0, -0.56, 0)], 0.045, segs=6,
                   radii=[0.05, 0.045, 0.04, 0.036]), canal, rb, at=root)
        for y in (-0.18, -0.38):
            b.add(ellipsoid(0.06, 0.035, 0.06, segs=8, rings=4), canal, rb, at=root, local=tr(0, y, 0))
        b.add(hook([(0, 0, 0), (0, -0.16, 0.0), (0.02, -0.32, 0.0), (0.06, -0.44, 0.0), (0.1, -0.48, 0.0)], 0.036,
                   r1=0.004, segs=6), canal, tb, at=tip)

    if leader:
        halo = b.bone("Halo")
        hp = b.path("Halo")
        ring = moved(torus(0.485, 0.03, segs=36, minor_segs=6), scl(1.0, 1.0, 1.0))
        deform(ring, lambda co: _crown(co))
        b.add(ring, "part:%s/0" % hp, halo, at="Halo")
        for k in range(4):
            a = 2.0 * math.pi * k / 4.0
            b.add(crystal(0.3, 0.055, sides=5), "part:%s/0" % hp, halo, at="Halo",
                  local=tr(math.cos(a) * 0.48, 0.0, math.sin(a) * 0.48) @ rot(math.sin(a) * 18, 0, math.cos(a) * -18))
            b2 = 2.0 * math.pi * (k + 0.5) / 4.0
            b.add(crystal(0.14, 0.04, sides=4), "part:%s/0" % hp, halo, at="Halo",
                  local=tr(math.cos(b2) * 0.48, 0.0, math.sin(b2) * 0.48))


def _wave(co):
    a = math.atan2(co.z, co.x)
    co.y -= 0.05 * max(math.cos(LOBES * a), 0.0)
    return co


def _crown(co):
    a = math.atan2(co.z, co.x)
    co.y += 0.03 * math.cos(8 * a)
    return co
