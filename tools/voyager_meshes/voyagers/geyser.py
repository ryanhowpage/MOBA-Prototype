"""Geyser, Engage (Drifters): a low six-legged crawler from an ice moon.

A domed shell of pale frost plates: a lumpy dome with a ridge of spine
plates, overlapping side scales and frost crust, split by jagged glowing
cyan cracks; the dark belly with the team band round it. Three steam vents
on the back (ribbed stacks with glowing throats and hinged flaps; their
puffs keep their own steam). A small armored head low at the front: brow
plate, two cyan eye slits and hooked mandibles. Six splayed crab legs with
armored thigh plates, knuckle joints and segmented shins ending in glowing
frost points.
"""

import math

import vm
from vm import Vector, rot, tr
from voyagers import kit_humanoid as kh

UNDER = "rgb:2B3B4E+ink"
SCALE = "rgb:9DB7CF+ink"
FROST = "rgb:DCEFF8"
DARK = "rgb:1A2330"
RX, RY, RZ = 0.55, 0.55 * 0.62, 0.55 * 1.18


def dome(x, z, lift=0.008):
    k = max(0.0, 1.0 - x * x / (RX * RX) - z * z / (RZ * RZ))
    return Vector((x, 0.08 + RY * math.sqrt(k) + lift, z))


def dome_n(x, z):
    p = dome(x, z, 0.0)
    return Vector((x / (RX * RX), (p.y - 0.08) / (RY * RY), z / (RZ * RZ))).normalized()


def lumpy(rx, ry, rz, amp, seed, segs=32, rings=18):
    bm = vm.ellipsoid(rx, ry, rz, segs, rings)

    def f(v):
        d = Vector((v.x / rx, v.y / ry, v.z / rz))
        k = (math.sin(6.1 * d.x + seed) * math.cos(5.3 * d.z + seed * 0.7) * 0.6 +
             math.sin(4.3 * d.z + 2.1 * d.x + seed * 1.3) * 0.4)
        return v * (1.0 + amp * k)
    return vm.deform(bm, f)


def build(b: vm.Build):
    body = b.bone("_body")
    head = b.bone("head")
    for n in b.rig["nodes"]:
        p = n["path"]
        parts = p.split("/")
        # Steam puffs on the vents, the steam dome, jet and death frost.
        if (len(parts) == 3 and parts[1] in ("23", "24", "25") and parts[2] in ("3", "4", "5")) or p in ("0/32", "0/33", "0/34"):
            b.keep_part(p)

    # --- belly and team band.
    b.add(vm.ellipsoid(0.5, 0.18, 0.6, 32, 14), UNDER, body, at="_body")
    b.add(vm.torus(0.545, 0.024, 48, 8, 1.0), "team", body, at="_body", local=tr(0, 0.03, 0) @ vm.scl(1.0, 1.0, 1.2),
          ao=False)
    # --- the frost dome.
    b.add(lumpy(RX, RY, RZ, 0.025, 0.4), "hull+ink", body, at="_body", local=tr(0, 0.08, 0))
    # Spine ridge plates, front to back.
    for k in range(5):
        z = 0.42 - k * 0.21
        p = dome(0.0, z, 0.0)
        n = dome_n(0.0, z)
        b.add(vm.rbox(0.13, 0.05, 0.2, 0.35), SCALE, body, at="_body",
              local=tr(*p) @ vm.Matrix(n.to_track_quat('Y', 'Z').to_matrix().to_4x4()))
    # Overlapping side scales, two rows each side.
    for side in (-1.0, 1.0):
        for row, (x, sc) in enumerate(((0.36, 1.0), (0.22, 0.8))):
            for k in range(3 if row == 0 else 4):
                z = (0.36 - 0.36 * k) if row == 0 else (0.42 - 0.28 * k)
                p = dome(side * x, z, -0.03)
                n = dome_n(side * x, z)
                m = vm.Matrix(n.to_track_quat('Y', 'Z').to_matrix().to_4x4())
                b.add(lumpy(0.17 * sc, 0.05, 0.2 * sc, 0.06, k + row * 3), SCALE, body, at="_body", local=tr(*p) @ m)
    # Frost crust patches.
    for (x, z, r) in ((0.12, 0.2, 0.12), (-0.18, -0.2, 0.1), (0.25, -0.38, 0.09), (-0.3, 0.3, 0.08)):
        p = dome(x, z, -0.01)
        b.add(lumpy(r, 0.035, r * 1.2, 0.15, x * 10), FROST, body, at="_body", local=tr(*p))
    # Glowing cracks along the dome (the old crack paths, made jagged).
    cracks = [[(0.0, 0.62), (0.18, 0.3), (0.08, 0.0), (0.3, -0.3), (0.22, -0.6)],
              [(-0.05, 0.55), (-0.28, 0.32), (-0.2, 0.05), (-0.42, -0.12)],
              [(0.18, 0.3), (0.42, 0.24)],
              [(-0.2, 0.05), (-0.02, -0.25), (-0.16, -0.55)]]
    for c in cracks:
        pts = []
        for i in range(len(c) - 1):
            a, e = Vector(c[i]), Vector(c[i + 1])
            for k in range(3):
                t = k / 3.0
                q = a.lerp(e, t)
                jit = 0.025 * math.sin(i * 3.1 + k * 2.3)
                pts.append(dome(q.x + jit, q.y - jit, 0.04))
        pts.append(dome(c[-1][0], c[-1][1], 0.04))
        b.add(vm.tube(pts, 0.018, 6), "var:_crack_mat", body, at="_body", ao=False)

    # --- head: armored wedge, brow plate, eye slits, hooked mandibles.
    b.add(vm.ellipsoid(0.22, 0.12, 0.18, 24, 12), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.23, -70, 70, 10, 70, 16, 6, ry=0.13, rz=0.19), SCALE, head, at="head")
    b.add(vm.rbox(0.3, 0.035, 0.08, 0.4), SCALE, head, at="head", local=tr(0, 0.075, 0.13) @ rot(x=20))
    for side in (-1.0, 1.0):
        b.add(vm.rbox(0.075, 0.026, 0.03, 0.4), "var:_eye_mat", head, at="head",
              local=tr(0.07 * side, 0.04, 0.172) @ rot(z=-12 * side), ao=False)
        mand = [(0.08 * side, -0.05, 0.12), (0.1 * side, -0.1, 0.2), (0.07 * side, -0.16, 0.25), (0.03 * side, -0.17, 0.25)]
        b.add(vm.tube(mand, 0.024, 8, radii=[0.03, 0.024, 0.016, 0.008]), DARK + "+ink", head, at="head")

    # --- steam vents (ribbed stacks, glowing throats, hinged flaps).
    for i in range(3):
        name = "_vents[%d]" % i
        v = b.bone(name)
        b.add(vm.cylinder(0.095, 0.075, 0.16, 16, 0.012), "trim+ink", v, at=name, local=tr(0, -0.02, 0))
        for y in (0.02, 0.07, 0.12):
            b.add(vm.torus(0.087 - y * 0.12, 0.01, 18, 6), SCALE, v, at=name, local=tr(0, y, 0))
        b.add(vm.cylinder(0.055, 0.055, 0.012, 16, 0.003), "var:_crack_mat", v, at=name, local=tr(0, 0.14, 0), ao=False)
        fname = "_vent_flaps[%d]" % i
        b.add(vm.rbox(0.15, 0.02, 0.14, 0.4), "hull+ink", b.bone(fname), at=fname, local=tr(0, 0, 0.07))
        b.add(vm.cylinder(0.014, 0.014, 0.12, 8, 0.003), DARK, b.bone(fname), at=fname, local=rot(z=90) @ tr(0, -0.06, 0))

    # --- six legs: armored thigh to the knuckle, segmented shin, frost point.
    for i in range(6):
        side = -1.0 if i % 2 == 0 else 1.0
        ln = "_legs[%d]" % i
        sn = "_shins[%d]" % i
        lg = b.bone(ln)
        sh = b.bone(sn)
        thigh = [(0.0, 0.02, 0.0), (0.12 * side, 0.1, 0.0), (0.24 * side, 0.17, 0.0), (0.33 * side, 0.2, 0.0)]
        b.add(vm.tube(thigh, 0.05, 12, radii=[0.06, 0.055, 0.048, 0.045]), UNDER, lg, at=ln)
        plate = kh.loft([(-0.13, 0.05, 0.06, 3.0), (0.0, 0.06, 0.07, 3.0), (0.13, 0.045, 0.055, 3.0)], 14,
                        cap0=0.5, cap1=0.5)
        b.add(plate, "hull+ink", lg, at=ln, local=tr(0.17 * side, 0.12, 0.0) @ rot(z=-58 * side) @ tr(0, 0, 0))
        b.add(vm.ellipsoid(0.065, 0.065, 0.065, 14, 8), SCALE, lg, at=ln, local=tr(0.33 * side, 0.2, 0))
        shin = [(0.0, 0.0, 0.0), (0.05 * side, -0.16, 0.0), (0.1 * side, -0.32, 0.0), (0.155 * side, -0.47, 0.0)]
        b.add(vm.tube(shin, 0.045, 12, radii=[0.05, 0.046, 0.04, 0.032]), "hull+ink", sh, at=sn)
        for t in (0.25, 0.55):
            p = Vector(shin[0]).lerp(Vector(shin[-1]), t)
            b.add(vm.torus(0.05 - t * 0.012, 0.012, 14, 6), SCALE, sh, at=sn,
                  local=tr(*p) @ rot(z=18 * side))
        spike = kh.loft([(0.0, 0.034, 0.034, 2.0), (0.05, 0.03, 0.03, 2.0), (0.15, 0.004, 0.004, 2.0)], 8,
                        cap0=0.0, cap1=0.0)
        b.add(spike, "var:_crack_mat", sh, at=sn, local=tr(0.155 * side, -0.46, 0.0) @ rot(z=180 + 18 * side), ao=False)
