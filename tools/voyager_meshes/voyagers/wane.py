"""Wane, Mage (Halcyon): a slender navigator in a long flight coat.

A fitted coat bodice with a raised plastron in the second paint, a starchart
brooch and a high collar ringed by the team band; slim sleeves with dark
cuffs and fine gloves, the raised right hand open with its fingers spread,
feeling for currents. From a belted waist the long coat skirt flares to a
banded hem, its front seam team-lit and two side panel seams, swinging with
the legs (it rides the model's robe pivot). Slim trousers and heeled flight
boots under the hem. A smooth pale head under a close navigator's cap with
ear comms, the pupil-less violet eyes glowing, and the hard-light halo above:
a flat ring with four node studs.
"""

import math

import vm
from vm import Vector, rot, smoothstep, tr

BOOT = "rgb:252433+ink"
SOLE = "rgb:15141C"
GLOVE = "rgb:4A4762"
DARK = "rgb:2A2838"


def skirt_section(y):
    pts = [(0.14, 0.158, 0.118), (0.06, 0.168, 0.128), (0.0, 0.185, 0.145), (-0.15, 0.22, 0.175),
           (-0.35, 0.27, 0.215), (-0.55, 0.32, 0.255), (-0.68, 0.35, 0.28)]
    for a, b in zip(pts, pts[1:]):
        if a[0] >= y >= b[0]:
            t = (a[0] - y) / (a[0] - b[0])
            return vm.lerp(a[1], b[1], t), vm.lerp(a[2], b[2], t)
    return (pts[0][1], pts[0][2]) if y > pts[0][0] else (pts[-1][1], pts[-1][2])


def on_skirt(x, y, n=2.4, lift=0.006, back=False):
    rx, rz = skirt_section(y)
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n)
    if back:
        z = -z
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z)) + nrm * lift, nrm


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    robe = b.bone("robe")
    halo = b.bone("_halo")
    for k in range(6):
        b.keep_part("_motes[%d]" % k)
    thigh_l, shin_l = b.leg("leg_l", -0.48, -0.88)
    thigh_r, shin_r = b.leg("leg_r", -0.48, -0.88)

    # --- legs: slim trousers and heeled flight boots.
    for name, thigh, shin in (("leg_l", thigh_l, shin_l), ("leg_r", thigh_r, shin_r)):
        knee = vm.split(thigh, shin, -0.48, 0.14)
        trousers = [(0.04, 0.07, 0.074, 2.2), (-0.2, 0.066, 0.07, 2.2), (-0.45, 0.056, 0.06, 2.2), (-0.62, 0.052, 0.056, 2.2)]
        b.add(vm.loft(trousers, 14, cap0=0.5, cap1=None), DARK, knee, at=name)
        boot = [(-0.94, 0.052, 0.11, 3.0, 0.0, 0.04), (-0.91, 0.058, 0.116, 3.0, 0.0, 0.04),
                (-0.86, 0.054, 0.08, 2.6, 0.0, 0.015), (-0.72, 0.056, 0.062, 2.2), (-0.56, 0.064, 0.068, 2.2)]
        b.add(vm.loft(boot, 16, cap0=0.0, cap1=None), BOOT, knee, at=name)
        b.add(vm.band(-0.6, -0.565, 0.066, 0.07, 2.2, 0.012), "paint2", knee, at=name)
        b.add(vm.loft([(-0.95, 0.054, 0.112, 4.0, 0.0, 0.04), (-0.935, 0.06, 0.118, 4.0, 0.0, 0.04)], 16,
                      cap0=0.0, cap1=0.0), SOLE, shin, at=name)
        b.add(vm.rbox(0.07, 0.05, 0.05, 0.3), SOLE, shin, at=name, local=tr(0, -0.925, -0.04))

    # --- the long coat skirt: waist rides the hips, the rest the robe pivot
    # (which leans and flares with the legs).
    def skirt_rule(co):
        y = co[1]
        r = smoothstep(0.02, -0.22, y)
        t = smoothstep(0.04, 0.14, y)
        return {robe: r, torso: t * (1.0 - r), hips: (1.0 - t) * (1.0 - r)}
    rings = [(0.16, 0.152, 0.114, 2.4), (0.06, 0.168, 0.128, 2.4), (0.0, 0.185, 0.145, 2.4), (-0.15, 0.22, 0.175, 2.4),
             (-0.35, 0.27, 0.215, 2.4), (-0.55, 0.32, 0.255, 2.4), (-0.68, 0.35, 0.28, 2.4)]
    b.add(vm.loft(rings, 36, cap0=None, cap1=0.0), "hull+ink", skirt_rule, at="hips")
    # Banded hem (second paint) with a thin trim line above it.
    b.add(vm.band(-0.69, -0.63, 0.356, 0.286, 2.4, 0.025, segs=40), "paint2+ink", skirt_rule, at="hips")
    b.add(vm.band(-0.615, -0.6, 0.345, 0.276, 2.4, 0.012, segs=40), "trim", skirt_rule, at="hips")
    # Team-lit front seam, a little off center, down the overlap.
    pts, nrm = [], []
    for k in range(14):
        y = vm.lerp(0.04, -0.6, k / 13.0)
        p, n = on_skirt(0.035, y, lift=0.006)
        pts.append(p)
        nrm.append(n)
    b.add(vm.ribbon(pts, nrm, 0.03, 0.012), "team", skirt_rule, at="hips", ao=False)
    # Side panel seams and a back vent seam.
    for sx, back in ((0.17, False), (-0.17, False), (0.0, True)):
        pts, nrm = [], []
        for k in range(12):
            y = vm.lerp(0.0, -0.6, k / 11.0)
            rx, rz = skirt_section(y)
            x = sx * rx / 0.185 * 0.9 if sx else 0.0
            p, n = on_skirt(x, y, lift=0.004, back=back)
            pts.append(p)
            nrm.append(n)
        b.add(vm.ribbon(pts, nrm, 0.014, 0.008), "trim", skirt_rule, at="hips")

    # --- bodice: fitted, flaring a little at the shoulders.
    tor = [(0.1, 0.15, 0.112, 2.6), (0.22, 0.152, 0.11, 2.6), (0.42, 0.178, 0.118, 2.8), (0.58, 0.19, 0.118, 2.8),
           (0.68, 0.17, 0.105, 2.6), (0.73, 0.1, 0.075, 2.2)]
    b.add(vm.loft(tor, 28, cap0=None, cap1=0.3), "hull+ink", vm.split(torso, hips, 0.1, 0.12), at="torso")
    # Belt with a buckle.
    b.add(vm.band(0.12, 0.17, 0.162, 0.124, 2.6, 0.025), "paint2+ink", vm.split(torso, hips, 0.1, 0.12), at="torso")
    b.add(vm.rbox(0.07, 0.055, 0.025, 0.3), "accent", torso, at="torso", local=tr(0.0, 0.145, 0.128))
    # Plastron: a raised plate on the chest (second paint), beveled.
    plate = vm.loft([(0.27, 0.105, 0.03, 4.0), (0.38, 0.13, 0.03, 4.0), (0.62, 0.15, 0.03, 4.0)], 20,
                    cap0=0.25, cap1=0.2)
    vm.deform(plate, lambda co: Vector((co.x, co.y, co.z + 0.115 - 0.4 * co.x * co.x)))
    b.add(plate, "paint2+ink", torso, at="torso")
    for sx in (-0.07, 0.07):
        b.add(vm.rbox(0.012, 0.22, 0.012, 0.4), "trim", torso, at="torso", local=tr(sx, 0.47, 0.15))
    # Starchart brooch: a ring with a four-point star.
    b.add(vm.torus(0.032, 0.008, 18, 6), "accent", torso, at="torso", local=tr(0.0, 0.52, 0.152) @ rot(x=90))
    star = vm.slab([(0.0, 0.04), (0.01, 0.01), (0.04, 0.0), (0.01, -0.01), (0.0, -0.04), (-0.01, -0.01),
                    (-0.04, 0.0), (-0.01, 0.01)], 0.012, 0.003)
    b.add(star, "var:_eye_mat", torso, at="torso", local=tr(0.0, 0.52, 0.155), ao=False)
    # High collar ringed by the team band.
    b.add(vm.loft([(0.66, 0.15, 0.1, 2.4), (0.72, 0.125, 0.095, 2.4), (0.8, 0.11, 0.09, 2.2)], 24,
                  cap0=None, cap1=None), "paint2+ink", torso, at="torso")
    b.add(vm.band(0.665, 0.705, 0.192, 0.122, 2.6, 0.03), "team", torso, at="torso", ao=False)

    # --- arms: shoulder pads, sleeves, cuffs, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.3)
        elbow = vm.split(upper, fore, -0.3, 0.12)
        sleeve = [(0.04, 0.058, 0.058, 2.0), (-0.05, 0.062, 0.06, 2.2), (-0.2, 0.054, 0.054, 2.2),
                  (-0.3, 0.05, 0.05, 2.2), (-0.46, 0.046, 0.046, 2.2), (-0.52, 0.05, 0.05, 2.2)]
        b.add(vm.loft(sleeve, 16, cap0=0.8, cap1=None), "hull+ink", elbow, at=name)
        pad = vm.loft([(-0.04, 0.085, 0.09, 3.0), (0.02, 0.088, 0.094, 3.0), (0.06, 0.06, 0.07, 2.6)], 20,
                      cap0=0.0, cap1=0.4)
        b.add(pad, "paint2+ink", vm.blend((vm.rigid(upper), 0.85), (vm.rigid(torso), 0.15)), at=name,
              local=tr(0.012 * side, 0.0, 0) @ rot(z=-10 * side))
        b.add(vm.band(-0.54, -0.42, 0.06, 0.06, 2.4, 0.02), "paint2+ink", fore, at=name)
        b.add(vm.band(-0.44, -0.425, 0.062, 0.062, 2.4, 0.01), "accent", fore, at=name)
        hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
        palm = [(hy + 0.05, 0.036, 0.038, 2.2), (hy + 0.0, 0.04, 0.03, 2.6), (hy - 0.05, 0.038, 0.024, 2.8)]
        b.add(vm.loft(palm, 12, cap0=None, cap1=0.3), GLOVE, fore, at=name)
        spread = 1.0 if name == "arm_r" else 0.25
        for f in range(4):
            fx = vm.lerp(-0.026, 0.026, f / 3.0)
            ang = (f - 1.5) * 9.0 * spread
            ln = (0.07, 0.08, 0.075, 0.06)[f]
            finger = vm.loft([(0.0, 0.009, 0.009, 2.0), (-ln, 0.007, 0.007, 2.0)], 8, cap0=0.4, cap1=0.8)
            curl = -10.0 if name == "arm_r" else -35.0
            b.add(finger, GLOVE, fore, at=name, local=tr(fx, hy - 0.045, 0.0) @ rot(z=-ang) @ rot(x=curl))
        thumb = vm.loft([(0.0, 0.011, 0.011, 2.0), (-0.055, 0.009, 0.009, 2.0)], 8, cap0=0.5, cap1=0.8)
        b.add(thumb, GLOVE, fore, at=name, local=tr(-0.03 * side, hy - 0.005, 0.02) @ rot(z=-35 * side, x=-20))

    # --- head: a smooth pale head, navigator's cap with ear comms.
    b.add(vm.ellipsoid(0.13, 0.155, 0.138, 26, 16), "hull+ink", head, at="head", local=tr(0, -0.005, 0))
    b.add(vm.ellipsoid(0.07, 0.05, 0.06, 14, 8), "hull", head, at="head", local=tr(0, -0.11, 0.055))
    # (a close skullcap riding high on the crown and back, the face left bare)
    capb = vm.loft([(0.055, 0.137, 0.146, 2.0), (0.1, 0.12, 0.13, 2.0), (0.14, 0.08, 0.09, 2.0),
                    (0.158, 0.03, 0.035, 2.0)], 30, cap0=None, cap1=0.6)
    b.add(capb, "paint2+ink", head, at="head", local=tr(0, 0.0, -0.02) @ rot(x=-14))
    # Cap peak brim over the brow and a trim band.
    b.add(vm.band(0.045, 0.068, 0.14, 0.15, 2.0, 0.012, segs=32), "accent", head, at="head",
          local=tr(0, 0.0, -0.02) @ rot(x=-14))
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.034, 0.03, 0.03, 16, 0.006), "paint2+ink", head, at="head",
              local=tr(0.13 * sx, -0.01, -0.005) @ rot(z=-90 * sx))
        b.add(vm.cylinder(0.016, 0.016, 0.012, 10, 0.003), "var:_eye_mat", head, at="head",
              local=tr(0.16 * sx, -0.01, -0.005) @ rot(z=-90 * sx), ao=False)
        # Almond eyes, glowing, no pupils.
        eye = vm.ellipsoid(0.032, 0.018, 0.014, 14, 8)
        b.add(eye, "var:_eye_mat", head, at="head", local=tr(0.052 * sx, 0.012, 0.125) @ rot(y=18 * sx, z=-8 * sx),
              ao=False)

    # --- the halo: a flat hard-light ring with four node studs (tilted 10).
    ring = vm.band(-0.012, 0.012, 0.232, 0.232, 2.0, 0.03, segs=48)
    b.add(ring, "var:_halo_mat", halo, at="_halo", local=rot(x=10), ao=False)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        b.add(vm.ellipsoid(0.022, 0.016, 0.022, 10, 6), "var:_halo_mat", halo, at="_halo",
              local=rot(x=10) @ tr(0.218 * math.sin(a), 0.0, 0.218 * math.cos(a)), ao=False)
