"""Cannon minion (Siege Crawler): a four-legged artillery beetle with a long
howitzer on its back. Made by Opus 5.6 (Dec 2026).

Family of the Bulwark and the Lancet: lapped pale plates over a dark hull, an
ochre nose keel, twin exhausts, a whip aerial with a pennant. Team light runs
along both flanks, over the turret, round the muzzle and in the power cells
at the tail, so its side reads from every direction.

Pivots: Body (bobs), leg_* (hip) > knee_* (shin and foot), Turret, Barrel
(elevates and kicks back through the open turret), Core (power cells, pulse),
Eye (sensor slit), Spade (recoil spade, hinged under the tail). Every node
draws one painted surface, so a wave of these stays cheap.
"""

import math

import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs._o6 import MINION, flat_tone, stripes

DARK = flat_tone("4B5160", MINION)
GUN = flat_tone("363B47", MINION)
BLACK = flat_tone("23262E", MINION)
STEEL = flat_tone("7E8798", MINION)
OCHRE = flat_tone("A9854A", MINION)
HAZARD = stripes("A9854A", "363B47", MINION, 1.0, 0.17)


def hull(sections, w=0.022):
    """A faceted body along Z: (z, half width at the belly, half width at the
    shoulder, belly y, shoulder y, deck half width, deck y) per section."""
    pts = [(0, 0, s[0]) for s in sections]
    secs = [[(-b, y0), (b, y0), (m, y1), (d, y2), (-d, y2), (-m, y1)] for _, b, m, y0, y1, d, y2 in sections]
    return k.bevel(k.sweep(pts, (1, 0, 0), secs), w)


def rod(r0, r1, h, segs=10, axis="z"):
    """A plain round bar from the origin along +Z or +Y (no hidden rings)."""
    ring = [[(r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs)) for i in range(segs)] for r in (r0, r1)]
    bm = k.sweep([(0, 0, 0), (0, 0, h)], (1, 0, 0), ring)
    return bm if axis == "z" else vm.moved(bm, rot(-90, 0, 0))


def turned(profile, segs=12):
    """A shape turned round the Z axis from (radius, z) points."""
    return k.sweep([(0, 0, z) for _, z in profile], (1, 0, 0),
                   [[(r * math.cos(2 * math.pi * i / segs), r * math.sin(2 * math.pi * i / segs)) for i in range(segs)] for r, _ in profile])


def build(b):
    body, turret, barrel = b.bone("Body"), b.bone("Turret"), b.bone("Barrel")
    team = b.node(b.path("Barrel") + "/1")["role"]

    def on(bone, at, bm, local=None, color=None, flat=True):
        b.add(bm, "paint", bone, at=at, local=local, color=color, flat=flat)

    def lit(bone, at, bm, local=None):
        b.add(bm, team, bone, at=at, local=local, ao=False, flat=True)

    # ---- hull: a dark keel, a pale faceted shell, a darker waist between.
    on(body, "Body", hull([(-0.80, 0.30, 0.42, -0.20, -0.08, 0.40, 0.10), (-0.55, 0.42, 0.60, -0.30, -0.08, 0.58, 0.12), (0.55, 0.42, 0.60, -0.30, -0.08, 0.58, 0.12),
                           (0.92, 0.28, 0.42, -0.20, -0.06, 0.40, 0.04)]), color=DARK)
    on(body, "Body", hull([(-0.50, 0.60, 0.66, 0.05, 0.13, 0.46, 0.29), (0.46, 0.60, 0.66, 0.05, 0.13, 0.46, 0.29), (0.70, 0.54, 0.58, 0.03, 0.11, 0.42, 0.25)]))
    # Nose: a sloped glacis, a dark visor recess and the striped ochre keel.
    nose = tr(0, 0.10, 0.90) @ rot(20, 0, 0)
    on(body, "Body", k.shard(k.slate([(-0.54, 0.05), (0.54, 0.05), (0.44, 0.24), (-0.44, 0.24)], 0.16, -0.24, shrink=0.88), 0.02), local=nose)
    on(body, "Body", k.block(0.66, 0.16, 0.16, 0.02), local=tr(0, 0.12, 0.955) @ rot(20, 0, 0), color=BLACK)
    on(body, "Body", k.shard([(-0.52, 0.03, 0.74), (0.52, 0.03, 0.74), (-0.40, 0.03, 1.10), (0.40, 0.03, 1.10), (-0.46, -0.08, 0.74), (0.46, -0.08, 0.74),
                              (-0.20, -0.28, 0.92), (0.20, -0.28, 0.92), (-0.26, -0.10, 1.17), (0.26, -0.10, 1.17)], 0.022), color=OCHRE)
    for s in (-1, 1):
        on(body, "Body", k.shard([(s * 0.38, 0.17, 0.86), (s * 0.56, 0.17, 0.72), (s * 0.40, 0.05, 1.10), (s * 0.60, 0.0, 0.76), (s * 0.44, -0.12, 1.04), (s * 0.56, -0.12, 0.80)], 0.02))
        on(body, "Body", vm.ellipsoid(0.030, 0.030, 0.022, 6, 4), local=nose @ tr(s * 0.40, 0.145, 0.125), color=GUN)
    eye = b.bone("Eye")
    b.add(k.plate([(-0.25, -0.035), (0.25, -0.035), (0.21, 0.035), (-0.21, 0.035)], 0.05, 0.01), "part:Eye", eye, at="Eye", ao=False, flat=True)

    # Beetle back: three lapped plates from the turret to the tail.
    for i in range(3):
        z0 = -0.36 - i * 0.12
        h, w = 0.345 - i * 0.05, (0.60, 0.57, 0.50)[i]
        on(body, "Body", hull([(z0 - 0.20, w - 0.02, w + 0.03, 0.00, 0.10, w * 0.70, h - 0.05), (z0, w - 0.04, w, 0.03, 0.11, w * 0.68, h - 0.015)], 0.016))

    # Flanks between the legs: a pale skirt over a lit strip.
    for s in (-1, 1):
        side = tr(s * 0.665, -0.04, 0) @ rot(0, s * 90, 0)
        on(body, "Body", k.plate(k.chamfered(0.62, 0.30, 0.09), 0.10, 0.02), local=side, color=GUN)
        on(body, "Body", k.plate([(-0.24, -0.15), (0.24, -0.15), (0.30, -0.06), (0.30, 0.0), (-0.30, 0.0), (-0.30, -0.06)], 0.07, 0.016), local=side @ tr(0, -0.02, 0.06))
        lit(body, "Body", k.block(0.50, 0.055, 0.05, 0.012), side @ tr(0, 0.055, 0.045))
        for x in (-0.20, 0.0, 0.20):
            on(body, "Body", vm.ellipsoid(0.024, 0.024, 0.018, 6, 4), local=side @ tr(x, -0.10, 0.098), color=GUN)
        # Exhausts at the rear corners, like the Bulwark's.
        m = tr(s * 0.52, 0.17, -0.58) @ rot(-48, 0, s * -22)
        on(body, "Body", turned([(0.075, 0), (0.075, 0.16), (0.10, 0.18), (0.10, 0.27), (0.075, 0.28), (0.06, 0.21)], 10), local=m @ rot(-90, 0, 0), color=GUN)
        on(body, "Body", rod(0.090, 0.090, 0.035, axis="y"), local=m @ tr(0, 0.07, 0), color=OCHRE)
        # Hip sockets the legs turn in.
        for z in (-0.60, 0.60):
            on(body, "Body", rod(0.17, 0.15, 0.10, axis="y"), local=tr(s * 0.53, -0.05, z) @ rot(0, 0, s * -90), color=BLACK)

    # ---- tail: four power cells in a dark cage; the lid is the Vent.
    core = b.bone("Core")
    on(body, "Body", k.block(0.94, 0.07, 0.26, 0.015), local=tr(0, -0.045, -0.85), color=GUN)
    on(body, "Body", k.block(0.86, 0.26, 0.08, 0.015), local=tr(0, 0.10, -0.75), color=BLACK)
    # The cells swell by half on the wind-up; the end caps are deep enough to hide it.
    for x in (-0.395, 0.395):
        on(body, "Body", k.block(0.15, 0.27, 0.25, 0.022), local=tr(x, 0.10, -0.865), color=STEEL)
    on(body, "Body", k.block(0.05, 0.26, 0.05, 0.012), local=tr(0, 0.10, -0.965), color=GUN)
    for x in (-0.24, -0.08, 0.08, 0.24):
        b.add(rod(0.068, 0.068, 0.20, 10, "y"), "part:Core", core, at="Core", local=tr(x, -0.10, 0), ao=False)
    lid = tr(0, 0.30, -0.66)
    on(body, "Body", k.shard([(-0.34, 0.03, 0.02), (0.34, 0.03, 0.02), (-0.50, -0.03, 0.02), (0.50, -0.03, 0.02), (-0.36, -0.01, -0.34), (0.36, -0.01, -0.34), (-0.48, -0.09, -0.32), (0.48, -0.09, -0.32)], 0.016), local=lid)
    for z in (-0.10, -0.17, -0.24):
        on(body, "Body", k.bar(0.44, 0.035, 0.032), local=lid @ tr(0, 0.030 + 0.08 * z, z) @ rot(-6, 0, 0), color=BLACK)

    # Recoil spade: two arms and a toothed blade folded under the tail.
    spade = b.bone("spade")
    for s in (-1, 1):
        on(spade, "spade", vm.tube([(s * 0.22, 0.0, 0.0), (s * 0.24, -0.06, -0.14), (s * 0.26, -0.20, -0.20)], 0.042, 6), color=GUN)
    on(spade, "spade", k.plate([(-0.40, 0.08), (-0.40, -0.12), (-0.30, -0.24), (-0.20, -0.14), (-0.10, -0.25), (0.0, -0.15), (0.10, -0.25), (0.20, -0.14), (0.30, -0.24), (0.40, -0.12), (0.40, 0.08)], 0.05, 0.012),
       local=tr(0, -0.18, -0.225) @ rot(14, 0, 0), color=stripes("A9854A", "363B47", MINION, 1.0, 0.24))

    # Whip aerial with the pennant plate the Bulwark carries.
    whip = tr(-0.46, 0.24, -0.50)
    on(body, "Body", vm.tube([(0, 0, 0), (0, 0.10, 0), (-0.02, 0.40, -0.06), (-0.04, 0.74, -0.18)], 0.016, 5, [0.036, 0.022, 0.016, 0.012]), local=whip, color=GUN)
    lit(body, "Body", k.plate([(0, 0), (0, 0.16), (-0.24, 0.10), (-0.17, 0.05), (-0.24, 0.0)], 0.02, 0.005), whip @ tr(-0.04, 0.54, -0.12) @ rot(0, -80, 0))

    # ---- turret: a toothed ring, a faceted house, two cheek shields.
    on(body, "Body", rod(0.50, 0.50, 0.05, 20, "y"), local=tr(0, 0.275, -0.10), color=GUN)
    for i in range(12):
        on(body, "Body", k.bar(0.08, 0.05, 0.05), local=tr(0, 0.30, -0.10) @ rot(0, 30 * i, 0) @ tr(0, 0, 0.51), color=GUN)
    for s in (-1, 1):
        # The house is two halves, so the gun can kick back between them.
        on(turret, "Turret", k.shard([(s * 0.17, -0.14, 0.34), (s * 0.40, -0.14, 0.30), (s * 0.50, -0.14, 0.02), (s * 0.42, -0.14, -0.36), (s * 0.17, -0.14, -0.42),
                                      (s * 0.17, 0.24, 0.18), (s * 0.30, 0.22, 0.16), (s * 0.37, 0.20, -0.04), (s * 0.32, 0.20, -0.28), (s * 0.17, 0.24, -0.32), (s * 0.54, 0.0, -0.02), (s * 0.45, 0.0, -0.38)], 0.02))
        lit(turret, "Turret", k.block(0.035, 0.05, 0.36, 0.01), tr(s * 0.475, 0.105, -0.12) @ rot(0, s * 8, s * 32))
        # Cheek shield in front, its lower corner clipped, bolted on.
        c = tr(s * 0.335, 0.05, 0.39) @ rot(-16, s * 24, 0)
        o = [(-0.17, -0.20), (0.12, -0.20), (0.22, -0.06), (0.20, 0.16), (0.08, 0.27), (-0.17, 0.27)]
        o = o if s > 0 else [(-x, y) for x, y in o][::-1]
        on(turret, "Turret", k.plate([(x * 1.08, y * 1.08) for x, y in o], 0.05, 0.012), local=c @ tr(0, 0, -0.045), color=GUN)
        on(turret, "Turret", k.plate(o, 0.075, 0.018), local=c)
        for x, y in ((0.13, -0.08), (0.11, 0.14), (-0.10, 0.20), (-0.10, -0.14)):
            on(turret, "Turret", vm.ellipsoid(0.024, 0.024, 0.018, 6, 4), local=c @ tr(s * x, y, 0.04), color=GUN)
        on(turret, "Turret", rod(0.105, 0.105, 0.08, 10, "y"), local=tr(s * 0.165, 0.08, 0.10) @ rot(0, 0, s * 90) @ tr(0, -0.04, 0), color=DARK)
    # Sight box and hatch on the roof.
    on(turret, "Turret", k.block(0.13, 0.12, 0.20, 0.018), local=tr(0.27, 0.27, 0.02), color=OCHRE)
    on(turret, "Turret", rod(0.042, 0.042, 0.02, 8), local=tr(0.27, 0.275, 0.115), color=BLACK)
    on(turret, "Turret", rod(0.10, 0.08, 0.05, 10, "y"), local=tr(-0.265, 0.205, -0.10) @ rot(0, 0, 8), color=STEEL)

    # ---- the howitzer. +Z is the bore; it slides 0.4 back when it fires.
    on(barrel, "Barrel", k.block(0.23, 0.25, 0.34, 0.03), local=tr(0, 0, -0.22), color=GUN)
    on(barrel, "Barrel", k.block(0.08, 0.10, 0.06, 0.012), local=tr(0.05, 0.02, -0.41), color=OCHRE)
    on(barrel, "Barrel", rod(0.115, 0.115, 0.30, 12), local=tr(0, 0, -0.08), color=DARK)
    # Cradle with recoil cylinders over and under the tube.
    on(barrel, "Barrel", k.sweep([(0, 0, 0.12), (0, 0, 0.28), (0, 0, 0.62), (0, 0, 0.74)], (1, 0, 0),
                                 [[(-w, -h * 0.5), (-w * 0.6, -h), (w * 0.6, -h), (w, -h * 0.5), (w, h * 0.5), (w * 0.6, h), (-w * 0.6, h), (-w, h * 0.5)] for w, h in ((0.14, 0.15), (0.165, 0.17), (0.15, 0.155), (0.115, 0.12))]))
    for y in (-0.185, 0.185):
        on(barrel, "Barrel", rod(0.048, 0.048, 0.44, 8), local=tr(0, y, 0.14), color=STEEL, flat=False)
        on(barrel, "Barrel", rod(0.026, 0.026, 0.28, 6), local=tr(0, y, 0.56), color=GUN, flat=False)
        on(barrel, "Barrel", k.block(0.08, 0.13, 0.055, 0.012), local=tr(0, y * 0.80, 0.83), color=GUN)
    for s in (-1, 1):
        lit(barrel, "Barrel", k.block(0.03, 0.05, 0.32, 0.008), tr(s * 0.153, 0, 0.45))
    on(barrel, "Barrel", turned([(0.105, 0.70), (0.098, 0.86), (0.120, 0.88), (0.120, 0.94), (0.092, 0.96), (0.084, 1.32)], 12), color=DARK, flat=False)
    on(barrel, "Barrel", rod(0.108, 0.108, 0.07, 12), local=tr(0, 0, 1.02), color=OCHRE)
    # Muzzle brake: two pale collars with the lit ring between them.
    on(barrel, "Barrel", k.sweep([(0, 0, 1.26), (0, 0, 1.31), (0, 0, 1.41)], (1, 0, 0), [k.chamfered(d, d, d * 0.28) for d in (0.20, 0.31, 0.31)]))
    on(barrel, "Barrel", k.sweep([(0, 0, 1.51), (0, 0, 1.57), (0, 0, 1.61)], (1, 0, 0), [k.chamfered(d, d, d * 0.28) for d in (0.31, 0.30, 0.25)]))
    lit(barrel, "Barrel", rod(0.142, 0.142, 0.11, 12), tr(0, 0, 1.405))
    on(barrel, "Barrel", rod(0.092, 0.092, 0.012, 12), local=tr(0, 0, 1.605), color=BLACK)
    lit(barrel, "Barrel", rod(0.060, 0.060, 0.012, 10), tr(0, 0, 1.611))

    # ---- legs: a pale armored thigh, a round knee, a greaved shin, claws.
    for key, sx, sz in (("lb", -1, -1), ("lf", -1, 1), ("rb", 1, -1), ("rf", 1, 1)):
        hip, knee = "leg_" + key, "knee_" + key
        h, n = b.bone(hip), b.bone(knee)
        yaw = math.degrees(math.atan2(0.33 * sx, 0.14 * sz))   # the way the leg points
        out = rot(0, yaw, 0)                                      # +Z out along it
        L = math.hypot(0.33, 0.14)
        on(h, hip, vm.ellipsoid(0.135, 0.135, 0.135, 8, 6), color=GUN, flat=False)
        on(h, hip, k.sweep([(0, 0.02, 0.02), (0, 0.10, L * 0.55), (0, 0.16, L)], (1, 0, 0), [k.chamfered(w, d, 0.03) for w, d in ((0.17, 0.15), (0.15, 0.14), (0.12, 0.12))]), local=out, color=DARK)
        on(h, hip, k.shard([(-0.13, 0.13, 0.02), (0.13, 0.13, 0.02), (-0.12, 0.02, 0.04), (0.12, 0.02, 0.04), (-0.115, 0.27, L * 0.80), (0.115, 0.27, L * 0.80), (-0.13, 0.12, L * 0.92), (0.13, 0.12, L * 0.92),
                            (-0.05, 0.235, L * 0.35), (0.05, 0.235, L * 0.35), (0, 0.29, L * 0.98)], 0.018), local=out)
        # Knee: a drum with pale caps, then the shin leaning out.
        ax = out @ rot(0, 0, 90)
        on(n, knee, rod(0.092, 0.092, 0.25, 12, "y"), local=ax @ tr(0, -0.125, 0), color=GUN)
        for t in (-1, 1):
            on(n, knee, rod(0.060, 0.048, 0.02, 8, "y"), local=ax @ rot(0 if t > 0 else 180, 0, 0) @ tr(0, 0.12, 0), color=OCHRE)
        r = math.hypot(0.10, 0.10)
        lean = rot(0, math.degrees(math.atan2(0.10 * sx, 0.10 * sz)), 0)
        on(n, knee, k.sweep([(0, 0.0, 0.0), (0, -0.40, r * 0.5), (0, -0.70, r)], (1, 0, 0), [k.chamfered(w, w, 0.025) for w in (0.13, 0.105, 0.085)]), local=lean, color=DARK)
        on(n, knee, k.shard([(-0.10, 0.02, 0.09), (0.10, 0.02, 0.09), (-0.12, -0.10, 0.07), (0.12, -0.10, 0.07), (0, 0.12, 0.10), (0, -0.06, 0.17), (-0.075, -0.46, 0.115), (0.075, -0.46, 0.115), (0, -0.56, 0.155),
                             (0, -0.40, 0.19)], 0.014), local=lean)
        on(n, knee, vm.tube([(0, -0.10, -0.085), (0, -0.55, 0.0)], 0.028, 6), local=lean, color=STEEL, flat=False)
        # Foot: an ankle ball, a hoof plate, three claws and a heel spur.
        foot = tr(sx * 0.10, -0.72, sz * 0.10)
        on(n, knee, vm.ellipsoid(0.076, 0.064, 0.076, 8, 6), local=foot, color=GUN, flat=False)
        on(n, knee, rod(0.135, 0.090, 0.085, 10, "y"), local=foot @ tr(0, -0.13, 0), color=DARK)
        for t in (-44, 0, 44, 180):
            z = 0.27 if t != 180 else 0.19
            on(n, knee, k.shard([(-0.06, -0.135, 0.05), (0.06, -0.135, 0.05), (-0.050, -0.025, 0.06), (0.050, -0.025, 0.06), (-0.042, -0.055, z * 0.70), (0.042, -0.055, z * 0.70), (0.012, -0.14, z), (-0.012, -0.14, z)], 0.010),
               local=foot @ lean @ rot(0, t, 0))
