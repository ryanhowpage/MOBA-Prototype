"""Lumen, Enchanter: a small floating medical drone.

A round hull with raised panel seams and the team collar round its rear
half; the big pale-gold eye in a chunky bezel with a dark iris ring; swept
side fins with glowing leading edges; medical crosses on the shoulders; a
stubby antenna with a glowing tip; a rear thruster and the hover emitter
under the belly. The tilted light ring (kept as the model draws it, it
spins and grows) carries four bold clamps, and three nanite motes orbit it.
"""

import math

import vm
from vm import Matrix, Vector, rot, tr

R = 0.4
DARK = "rgb:1B2624"
STEEL = "rgb:8DA8A1+metal"
PALE = "rgb:C9DDD6+metal"


def facing(n):
    """Rotation turning local +Z to the normal `n`."""
    return Matrix(Vector(n).normalized().to_track_quat('Z', 'Y').to_matrix().to_4x4())


def on_hull(d, lift=0.0):
    d = Vector(d).normalized()
    return tr(*(d * (R + lift))) @ facing(d)


def arc(r, a0, a1, n, plane):
    """Points on a circle of radius r: plane 'yz' (round X) or 'xy' (round Z)."""
    out = []
    for k in range(n):
        a = math.radians(vm.lerp(a0, a1, k / (n - 1)))
        if plane == "yz":
            out.append((0.0, r * math.sin(a), r * math.cos(a)))
        elif plane == "xy":
            out.append((r * math.cos(a), r * math.sin(a), 0.0))
        else:
            out.append((r * math.sin(a), 0.0, r * math.cos(a)))
    return out


def build(b: vm.Build):
    drone = b.bone("_drone")
    eye = b.bone("_eye")
    ring = b.bone("_ring")
    fins = [b.bone("_fins[0]"), b.bone("_fins[1]")]
    motes = [b.bone("_motes[%d]" % i) for i in range(3)]
    # The glowing light ring (its material lives only in the script) and
    # the team-lit ground disc keep drawing as the model makes them.
    b.keep_part("0")
    b.keep_part("1/9/0/0")

    # --- hull: the sphere, a slightly flattened belly, raised seams.
    hull = vm.ellipsoid(R, R * 0.97, R, 40, 24)
    b.add(hull, "hull+ink", drone, at="_drone")
    # Latitude seams above and below the eye line, broken at the eye.
    for y in (0.2, -0.2):
        r = math.sqrt(R * R - y * y) + 0.004
        pts = arc(r, 30, 330, 40, "xz")
        b.add(vm.tube([(p[0], y, -p[2]) for p in pts], 0.014, 8), "trim", drone, at="_drone")
    # Meridian seam over the top, from behind the bezel round to the belly.
    pts = arc(R + 0.004, 120, 330, 44, "yz")
    b.add(vm.tube(pts, 0.014, 8), "trim", drone, at="_drone")
    # Team collar round the rear half.
    collar = [(-0.27, math.sqrt(R * R - 0.27 ** 2) + 0.014, math.sqrt(R * R - 0.27 ** 2) + 0.014, 2.0),
              (-0.18, math.sqrt(R * R - 0.18 ** 2) + 0.014, math.sqrt(R * R - 0.18 ** 2) + 0.014, 2.0)]
    b.add(vm.loft(collar, 40, cap0=None, cap1=None), "team", drone, at="_drone", local=rot(x=90), ao=False)
    # Rear thruster: a nozzle bell with a glow inside.
    b.add(vm.lathe([(0.11, 0.0), (0.12, -0.03), (0.105, -0.09), (0.085, -0.11)], 24), STEEL + "+ink", drone,
          at="_drone", local=tr(0, 0.02, -0.34) @ rot(x=-90))
    b.add(vm.ellipsoid(0.075, 0.02, 0.075, 16, 6), "tint", drone, at="_drone",
          local=tr(0, 0.02, -0.44) @ rot(x=90), ao=False)
    # Hover emitter under the belly, with four small vents round it.
    b.add(vm.cylinder(0.12, 0.09, 0.05, 24, 0.012), STEEL + "+ink", drone, at="_drone", local=tr(0, -0.41, 0))
    b.add(vm.ellipsoid(0.075, 0.02, 0.075, 16, 6), "tint", drone, at="_drone", local=tr(0, -0.415, 0), ao=False)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        d = Vector((math.sin(a) * 0.62, -0.75, math.cos(a) * 0.62))
        b.add(vm.cylinder(0.03, 0.038, 0.04, 12, 0.006), STEEL, drone, at="_drone",
              local=on_hull(d, -0.012) @ rot(x=90))

    # --- the eye: chunky bezel, dark iris ring, glowing lens (it swells).
    bez = tr(0, 0.03, 0.335) @ rot(x=90)
    b.add(vm.torus(0.2, 0.045, 36, 12, squash=0.9), PALE + "+ink", drone, at="_drone", local=bez)
    b.add(vm.torus(0.168, 0.014, 36, 6), "tint", drone, at="_drone", local=tr(0, 0.03, 0.375) @ rot(x=90), ao=False)
    b.add(vm.cylinder(0.175, 0.175, 0.05, 36, 0.0), DARK, drone, at="_drone", local=tr(0, 0.03, 0.3) @ rot(x=90))
    # Lens dome (in the eye's own space, +Y out of the face).
    b.add(vm.ellipsoid(0.14, 0.055, 0.14, 28, 10), "var:_eye_mat", eye, at="_eye", local=tr(0, 0.0, 0), ao=False)
    b.add(vm.torus(0.07, 0.012, 24, 6), DARK, eye, at="_eye", local=tr(0, 0.05, 0))

    # --- shoulders: medical crosses and side light slits.
    for sx in (-1.0, 1.0):
        d = Vector((0.62 * sx, 0.62, -0.2))
        cross = vm.slab([(-0.025, -0.075), (0.025, -0.075), (0.025, -0.025), (0.075, -0.025), (0.075, 0.025),
                         (0.025, 0.025), (0.025, 0.075), (-0.025, 0.075), (-0.025, 0.025), (-0.075, 0.025),
                         (-0.075, -0.025), (-0.025, -0.025)], 0.02, 0.005)
        b.add(vm.ellipsoid(0.1, 0.1, 0.018, 20, 6), PALE, drone, at="_drone", local=on_hull(d, -0.004))
        b.add(cross, "accent", drone, at="_drone", local=on_hull(d, 0.012))
        for k, y in enumerate((0.06, -0.04)):
            pts, nrm = [], []
            for j in range(6):
                z = vm.lerp(0.22, 0.02, j / 5.0)
                p = Vector((sx * math.sqrt(max(R * R - y * y - z * z, 0.0)), y, z))
                pts.append(p * 1.01)
                nrm.append(p.normalized())
            b.add(vm.ribbon(pts, nrm, 0.03 - 0.008 * k, 0.012), "tint", drone, at="_drone", ao=False)

    # --- antenna: a collar, a stalk and the glowing tip.
    b.add(vm.cylinder(0.06, 0.05, 0.04, 18, 0.01), STEEL + "+ink", drone, at="_drone", local=tr(0, 0.37, 0))
    b.add(vm.cylinder(0.022, 0.016, 0.17, 10, 0.004), STEEL, drone, at="_drone", local=tr(0, 0.4, 0))
    b.add(vm.ellipsoid(0.048, 0.048, 0.048, 14, 8), "tint", drone, at="_drone", local=tr(0, 0.6, 0), ao=False)

    # --- fins: swept wings lying flat, with a glowing leading edge.
    for i, sx in enumerate((-1.0, 1.0)):
        name = "_fins[%d]" % i
        # The fin node sits at the hull's side; which side comes from its x.
        side = 1.0 if b.mat(name).translation.x > 0 else -1.0
        outline = [(0.0, -0.1), (0.13, -0.06), (0.3, 0.1), (0.31, 0.17), (0.22, 0.16), (0.0, 0.14)]
        outline = [(x * side, y) for x, y in outline]
        if side < 0:
            outline.reverse()
        fin = vm.slab(outline, 0.045, 0.014)
        place = tr(0.02 * side, 0.0, 0.0) @ rot(x=-90)
        b.add(fin, "hull+ink", fins[i], at=name, local=place)
        edge = [(0.0, -0.1, 0.024), (0.13, -0.06, 0.024), (0.3, 0.1, 0.024), (0.31, 0.17, 0.0)]
        b.add(vm.tube([(x * side, y, z) for x, y, z in edge], 0.014, 8), "tint", fins[i], at=name,
              local=place, ao=False)
        b.add(vm.ellipsoid(0.06, 0.07, 0.06, 14, 8), STEEL, fins[i], at=name, local=tr(0.0, 0.0, 0.0))

    # --- ring clamps (the ring itself is kept) and the nanite motes.
    for k in range(4):
        a = 2.0 * math.pi * k / 4.0
        b.add(vm.rbox(0.1, 0.06, 0.07, 0.35), "core", ring, at="1/9/0",
              local=tr(math.cos(a) * 0.69, 0, math.sin(a) * 0.69) @ rot(y=-math.degrees(a)), ao=False)
    for i in range(3):
        name = "_motes[%d]" % i
        b.add(vm.ellipsoid(0.052, 0.052, 0.052, 14, 8), "core", motes[i], at=name, local=tr(0.6, 0, 0), ao=False)
        b.add(vm.torus(0.062, 0.01, 18, 6), STEEL, motes[i], at=name, local=tr(0.6, 0, 0) @ rot(z=60))
