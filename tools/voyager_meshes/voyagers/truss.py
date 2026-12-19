"""Truss, Mage (Halcyon): a round construction drone hovering off the deck.

A dented girder-green sphere hull with welded panel seams, a riveted bumper
ring round its waist and an amber hazard stripe over the top; a teal stencil
panel; four bolted armor plates under the bumper, each with an amber strip
(they burst outward on Blast Wall); three flared thruster bells underneath
with their glow; the amber lens eye in a deep socket with a brow hood and the
team ring. On its back the folding truss frame: two I-beam rails on a hinge
clamp, the glowing teal lattice zig-zag between them and the amber top bar.
Two jointed arms on shoulder sockets: the welding claw (two curved jaws round
a torch tip) and the rivet driver (a finned barrel with a glowing muzzle).
"""

import math

import vm
from vm import Matrix, Vector, rot, smoothstep, tr

RX = 0.42
RY = 0.386
GUNMETAL = "rgb:5A5E63+metal"
DARK = "rgb:26282B"
HAZARD_BLACK = "rgb:1E1C1A"


def on_hull(d, lift=0.0):
    """Point on the hull (and its normal) in direction `d` from the center."""
    d = Vector(d).normalized()
    # Ellipsoid surface along d.
    k = 1.0 / math.sqrt((d.x / RX) ** 2 + (d.y / RY) ** 2 + (d.z / RX) ** 2)
    p = d * k
    n = Vector((p.x / (RX * RX), p.y / (RY * RY), p.z / (RX * RX))).normalized()
    return p + n * lift, n


def facing(n):
    """Rotation turning local +Z onto normal `n` (Y kept roughly up)."""
    return Matrix(n.to_track_quat('Z', 'Y').to_matrix().to_4x4())


def build(b: vm.Build):
    hull = b.bone("_hull")
    lens = b.bone("_lens")
    frame = b.bone("_frame")
    claw = b.bone("_claw")
    driver = b.bone("_driver")
    b.keep_part("0")  # the soft team shadow on the deck

    # --- the sphere hull, with one dent knocked into its upper left.
    shell = vm.ellipsoid(RX, RY, RX, 44, 26)
    dent = Vector((0.55, 0.62, -0.25)).normalized()

    def push(co):
        d = co.normalized()
        f = smoothstep(0.93, 0.99, d.dot(dent))
        return co - d * 0.028 * f
    vm.deform(shell, push)
    b.add(shell, "hull+ink", hull, at="_hull")
    # Welded seams: two meridians over the top and a latitude line.
    for yaw in (0.0, 90.0):
        pts = []
        for k in range(41):
            a = math.radians(vm.lerp(-80, 260, k / 40.0))
            d = Vector((math.cos(a), math.sin(a), 0.0))
            d = rot(y=yaw) @ d
            p, n = on_hull(d, lift=0.0)
            pts.append(p)
        b.add(vm.tube(pts, 0.0065, 6), "trim", hull, at="_hull")
    pts = []
    for k in range(49):
        a = 2.0 * math.pi * k / 48.0
        p, n = on_hull((math.sin(a), 0.62, math.cos(a)), lift=0.0)
        pts.append(p)
    b.add(vm.tube(pts, 0.0065, 6), "trim", hull, at="_hull")
    # Bumper ring round the waist, riveted.
    b.add(vm.torus(0.425, 0.045, 64, 10, squash=0.75), "trim+ink", hull, at="_hull", local=tr(0, 0.02, 0))
    for k in range(16):
        a = 2.0 * math.pi * (k + 0.25) / 16.0
        p = Vector((0.468 * math.sin(a), 0.02, 0.468 * math.cos(a)))
        b.add(vm.ellipsoid(0.016, 0.016, 0.012, 10, 6), "accent", hull, at="_hull",
              local=tr(*p) @ rot(y=math.degrees(a)))

    # --- amber hazard stripe over the top, black chevrons across it.
    pts, nrm = [], []
    for k in range(15):
        x = vm.lerp(-0.27, 0.27, k / 14.0)
        p, n = on_hull((x, math.sqrt(max(0.0, RY * RY - x * x * 0.8)), -0.05), lift=0.026)
        pts.append(p)
        nrm.append(n)
    b.add(vm.ribbon(pts, nrm, 0.13, 0.04), "var:_amber_mat", hull, at="_hull", ao=False)
    for k in range(4):
        x0 = vm.lerp(-0.18, 0.18, k / 3.0)
        cp, cn = [], []
        for j in range(4):
            t = j / 3.0
            x = x0 + vm.lerp(-0.035, 0.035, t)
            z = -0.05 + vm.lerp(-0.055, 0.055, t)
            p, n = on_hull((x, math.sqrt(max(0.0, RY * RY - x * x * 0.8)), z), lift=0.031)
            cp.append(p)
            cn.append(n)
        b.add(vm.ribbon(cp, cn, 0.024, 0.008), HAZARD_BLACK, hull, at="_hull", ao=False)

    # --- teal stencil panel in a dark frame, front right.
    p, n = on_hull((0.22, 0.2, 0.33), lift=0.006)
    b.add(vm.rbox(0.2, 0.16, 0.03, 0.3), "trim+ink", hull, at="_hull", local=tr(*p) @ facing(n))
    p2 = p + n * 0.014
    b.add(vm.rbox(0.15, 0.11, 0.02, 0.3), "tint", hull, at="_hull", local=tr(*p2) @ facing(n), ao=False)
    for sx in (-0.065, 0.065):
        b.add(vm.rbox(0.012, 0.08, 0.01, 0.3), DARK, hull, at="_hull",
              local=tr(*p2) @ facing(n) @ tr(sx * 0.4, 0, 0.012))

    # --- thruster bells underneath with their glow.
    for i in range(3):
        a = 2.0 * math.pi * i / 3.0
        c = Vector((math.sin(a) * 0.2, 0.0, math.cos(a) * 0.2))
        bell = vm.lathe([(0.055, -0.3), (0.06, -0.35), (0.07, -0.395), (0.092, -0.43), (0.088, -0.445)], 18,
                        cap0=False, cap1=False)
        b.add(bell, GUNMETAL + "+ink", hull, at="_hull", local=tr(c.x, 0, c.z))
        b.add(vm.torus(0.066, 0.012, 18, 6), "trim", hull, at="_hull", local=tr(c.x, -0.37, c.z))
        b.add(vm.ellipsoid(0.072, 0.014, 0.072, 18, 6), "var:_thrust_mat", hull, at="_hull",
              local=tr(c.x, -0.44, c.z), ao=False)

    # --- the lens eye (its node scans and tilts).
    hood = vm.lathe([(0.15, -0.1), (0.175, -0.04), (0.18, 0.02), (0.165, 0.05), (0.13, 0.055)], 32,
                    cap0=False, cap1=False)
    b.add(hood, "trim+ink", lens, at="_lens", local=rot(x=90))
    b.add(vm.torus(0.145, 0.03, 32, 8), GUNMETAL, lens, at="_lens", local=tr(0, 0, 0.045) @ rot(x=90))
    brow = vm.slab([(-0.13, 0.0), (0.13, 0.0), (0.09, 0.06), (-0.09, 0.06)], 0.08, 0.015)
    b.add(brow, "trim+ink", lens, at="_lens", local=tr(0, 0.15, 0.01) @ rot(x=-62))
    b.add(vm.ellipsoid(0.112, 0.112, 0.07, 24, 12), "var:_lens_mat", lens, at="_lens", local=tr(0, 0, 0.035),
          ao=False)
    b.add(vm.torus(0.125, 0.014, 32, 6), "team", lens, at="_lens", local=tr(0, 0, 0.06) @ rot(x=90), ao=False)
    # Dark iris ring inside the glass.
    b.add(vm.torus(0.058, 0.01, 24, 6), DARK, lens, at="_lens", local=tr(0, 0, 0.1) @ rot(x=90))

    # --- four bolted armor plates under the bumper.
    for i in range(4):
        name = "_plates[%d]" % i
        pb = b.bone(name)
        place = tr(0, -0.12, 0.41) @ rot(x=-18)
        plate = vm.rbox(0.27, 0.22, 0.05, 0.35)
        vm.deform(plate, lambda co: Vector((co.x, co.y, co.z - co.x * co.x / (2 * 0.44))))
        b.add(plate, "trim+ink", pb, at=name, local=place)
        b.add(vm.rbox(0.2, 0.04, 0.03, 0.3), "var:_amber_mat", pb, at=name, local=place @ tr(0, 0.055, 0.025),
              ao=False)
        for sx in (-0.1, 0.1):
            for sy in (-0.075,):
                b.add(vm.ellipsoid(0.017, 0.017, 0.012, 10, 6), "accent", pb, at=name,
                      local=place @ tr(sx, sy, 0.02 - sx * sx / 0.88))
        # Recessed vent slots under the strip.
        for k in range(3):
            b.add(vm.rbox(0.13, 0.014, 0.012, 0.4), DARK, pb, at=name,
                  local=place @ tr(0, -0.005 - 0.03 * k, 0.026))

    # --- the folding truss frame on its back.
    b.add(vm.rbox(0.4, 0.09, 0.11, 0.3), "trim+ink", frame, at="_frame", local=tr(0, 0.0, 0.02))
    b.add(vm.cylinder(0.035, 0.035, 0.44, 14, 0.008), GUNMETAL, frame, at="_frame",
          local=tr(-0.22, 0.0, 0.02) @ rot(z=-90))
    for x in (-0.14, 0.14):
        # I-beam rail: web plus two flanges.
        b.add(vm.rbox(0.022, 0.72, 0.06, 0.2), "trim+ink", frame, at="_frame", local=tr(x, 0.33, 0))
        for fz in (-0.03, 0.03):
            b.add(vm.rbox(0.06, 0.72, 0.014, 0.2), "trim", frame, at="_frame", local=tr(x, 0.33, fz))
        for y in (0.12, 0.3, 0.48):
            b.add(vm.ellipsoid(0.014, 0.014, 0.01, 8, 4), "accent", frame, at="_frame", local=tr(x, y, 0.038))
    zig = [(-0.12, 0.05), (0.12, 0.2), (-0.12, 0.35), (0.12, 0.5), (-0.12, 0.63)]
    for (x0, y0), (x1, y1) in zip(zig, zig[1:]):
        b.add(vm.tube([(x0, y0, 0.0), (x1, y1, 0.0)], 0.02, 8), "tint", frame, at="_frame", ao=False)
    b.add(vm.rbox(0.38, 0.075, 0.08, 0.3), "var:_amber_mat", frame, at="_frame", local=tr(0, 0.68, 0), ao=False)
    for x in (-0.14, 0.14):
        b.add(vm.rbox(0.08, 0.03, 0.09, 0.3), "trim", frame, at="_frame", local=tr(x, 0.73, 0))

    # --- arms: shoulder sockets on the hull, then jointed arms.
    for name, bone, sx in (("_claw", claw, -1.0), ("_driver", driver, 1.0)):
        m = b.mat(name)
        hull_m = b.mat("_hull")
        sh = hull_m.inverted() @ m.translation
        b.add(vm.cylinder(0.07, 0.06, 0.06, 18, 0.01), "trim+ink", hull, at="_hull",
              local=tr(sh.x - sx * 0.03, sh.y, sh.z) @ rot(z=-90 * sx))
        b.add(vm.ellipsoid(0.058, 0.058, 0.058, 16, 10), GUNMETAL, bone, at=name)
        upper = [(0.0, 0.0, 0.0), (0.0, -0.08, 0.07), (0.0, -0.15, 0.15)]
        b.add(vm.tube(upper, 0.04, 12, [0.042, 0.04, 0.036]), "trim+ink", bone, at=name)
        b.add(vm.tube([(sx * 0.04, -0.02, 0.0), (sx * 0.04, -0.13, 0.12)], 0.014, 8), GUNMETAL, bone, at=name)
        b.add(vm.band(-0.06, -0.02, 0.048, 0.048, 2.0, 0.012), "accent", bone, at=name,
              local=tr(0, -0.075, 0.075) @ rot(x=-45) @ tr(0, 0.04, 0))
        b.add(vm.ellipsoid(0.045, 0.045, 0.045, 14, 8), GUNMETAL, bone, at=name, local=tr(0, -0.16, 0.16))

    # Welding claw: two curved jaws round a torch tip.
    b.add(vm.rbox(0.1, 0.07, 0.07, 0.3), "trim+ink", claw, at="_claw", local=tr(0, -0.17, 0.2))
    for s in (-1.0, 1.0):
        jaw = [(s * 0.035, -0.17, 0.2), (s * 0.06, -0.19, 0.27), (s * 0.045, -0.205, 0.33), (s * 0.012, -0.205, 0.37)]
        b.add(vm.tube(jaw, 0.03, 12, [0.032, 0.03, 0.022, 0.011]), "hull+ink", claw, at="_claw")
    b.add(vm.cylinder(0.014, 0.01, 0.08, 10), GUNMETAL, claw, at="_claw", local=tr(0, -0.19, 0.23) @ rot(x=90))
    b.add(vm.ellipsoid(0.014, 0.014, 0.014, 8, 6), "core", claw, at="_claw", local=tr(0, -0.19, 0.315), ao=False)

    # Rivet driver: finned barrel, muzzle collar, glowing bolt tip.
    b.add(vm.rbox(0.09, 0.08, 0.08, 0.3), "trim+ink", driver, at="_driver", local=tr(0, -0.18, 0.18))
    b.add(vm.cylinder(0.068, 0.062, 0.2, 20, 0.012), "hull+ink", driver, at="_driver",
          local=tr(0, -0.2, 0.17) @ rot(x=90))
    for z in (0.22, 0.26, 0.3):
        b.add(vm.band(-0.012, 0.012, 0.08, 0.08, 2.0, 0.02), "trim", driver, at="_driver",
              local=tr(0, -0.2, z) @ rot(x=90))
    b.add(vm.cylinder(0.05, 0.045, 0.05, 16, 0.008), GUNMETAL, driver, at="_driver",
          local=tr(0, -0.2, 0.36) @ rot(x=90))
    b.add(vm.cylinder(0.026, 0.022, 0.06, 10, 0.005), "core", driver, at="_driver",
          local=tr(0, -0.2, 0.4) @ rot(x=90), ao=False)
    b.add(vm.rbox(0.035, 0.08, 0.05, 0.3), "trim", driver, at="_driver", local=tr(0, -0.27, 0.19) @ rot(x=15))
