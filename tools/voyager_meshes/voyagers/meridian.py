"""Meridian, Warden (Halcyon): the chief cartographer, a tall surveyor.

Pale enameled plating over a slate undersuit: a sculpted cuirass with a
raised breastplate, etched grid lines and rivets, plated tassets over the
hips, domed pauldrons on the shoulders with glowing grid lines, plated
thighs and greaves with knee cops, and slate boots. A smooth helm with a
glowing visor slit and a glowing meridian crest running over the crown to
a compass dial on the brow, its red-and-pale needle hunting. The team belt
at the waist; a map case slung across the back with glowing end caps and a
rolled survey sheet hanging below it. The globe-grid turns round her waist
(an equator ring and two meridian hoops). In her right hand the survey
staff: a slate pole banded in glow and pale paint, a spiked foot and a
caged lantern at the head.
"""

import math

import vm
from vm import Vector, rot, smoothstep, tr

PLATE = "rgb:C9D2EA+ink"
PLATE_LIT = "rgb:DCE3F4"
UNDER = "rgb:4E5D6C"
BOOT = "rgb:3A4652+ink"
RED = "rgb:FF5C4D"


def torso_section(y):
    """(rx, rz) of the cuirass at torso height y."""
    pts = [(0.78, 0.15, 0.11), (0.72, 0.235, 0.15), (0.6, 0.258, 0.162), (0.45, 0.25, 0.158),
           (0.3, 0.215, 0.145), (0.16, 0.2, 0.14), (0.02, 0.19, 0.135)]
    for a, b in zip(pts, pts[1:]):
        if a[0] >= y >= b[0]:
            t = (a[0] - y) / (a[0] - b[0])
            return vm.lerp(a[1], b[1], t), vm.lerp(a[2], b[2], t)
    return (pts[0][1], pts[0][2]) if y > pts[0][0] else (pts[-1][1], pts[-1][2])


def on_torso(x, y, n=3.0, lift=0.006, back=False):
    """A point on the cuirass surface (front, or back) at (x, y), with its normal."""
    rx, rz = torso_section(y)
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n)
    if back:
        z = -z
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z)) + nrm * lift, nrm


def face(n):
    """Rotation turning local +Z to the normal `n`."""
    return vm.Matrix(n.to_track_quat('Z', 'Y').to_matrix().to_4x4())


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    staff = b.bone("_staff")
    lamp = b.bone("_lamp")
    grid = b.bone("_grid")
    needle = b.bone("_needle")
    waist = vm.split(torso, hips, 0.1, 0.14)

    # --- legs: slate undersuit, plated thighs, knee cops, greaves, boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.5, -0.9)
        knee = vm.split(thigh, shin, -0.5, 0.14)
        under = [(0.06, 0.088, 0.09, 2.2), (-0.2, 0.082, 0.086, 2.2), (-0.5, 0.066, 0.07, 2.2),
                 (-0.75, 0.06, 0.064, 2.2), (-0.86, 0.058, 0.06, 2.2)]
        b.add(vm.loft(under, 16, cap0=0.5, cap1=None), UNDER + "+ink", knee, at=name)
        # Thigh plate on the front and sides.
        thighp = [(-0.04, 0.1, 0.104, 2.8), (-0.2, 0.097, 0.1, 2.8), (-0.38, 0.084, 0.09, 2.8)]
        b.add(vm.loft(thighp, 18, cap0=0.25, cap1=0.25), PLATE, thigh, at=name)
        b.add(vm.band(-0.24, -0.215, 0.1, 0.103, 2.8, 0.012), "trim", thigh, at=name)
        # Knee cop: a rounded shell with a glowing grid dot.
        b.add(vm.ellipsoid(0.07, 0.075, 0.05, 16, 10), PLATE, shin, at=name, local=tr(0, -0.5, 0.06))
        b.add(vm.ellipsoid(0.02, 0.02, 0.012, 10, 6), "tint", shin, at=name, local=tr(0, -0.5, 0.108), ao=False)
        # Greave down the shin.
        greave = [(-0.58, 0.072, 0.08, 2.8, 0.0, 0.01), (-0.7, 0.074, 0.084, 2.8, 0.0, 0.012),
                  (-0.82, 0.066, 0.074, 2.8, 0.0, 0.01)]
        b.add(vm.loft(greave, 18, cap0=0.25, cap1=0.25), PLATE, shin, at=name)
        b.add(vm.ribbon([(0, -0.6, 0.096), (0, -0.7, 0.1), (0, -0.8, 0.088)],
                        [(0, 0.05, 1), (0, 0, 1), (0, -0.05, 1)], 0.018, 0.008), "tint", shin, at=name, ao=False)
        # Boot: slate, a squared toe and a dark sole, a pale cuff strap.
        boot = [(-1.015, 0.07, 0.13, 3.2, 0.0, 0.045), (-0.985, 0.076, 0.138, 3.2, 0.0, 0.045),
                (-0.93, 0.07, 0.1, 2.6, 0.0, 0.018), (-0.86, 0.066, 0.072, 2.2)]
        b.add(vm.loft(boot, 18, cap0=0.0, cap1=None), BOOT, shin, at=name)
        b.add(vm.loft([(-1.022, 0.074, 0.134, 4.0, 0.0, 0.045), (-1.0, 0.08, 0.142, 4.0, 0.0, 0.045)], 18,
                      cap0=0.0, cap1=0.0), "rgb:1C2228", shin, at=name)
        b.add(vm.band(-0.9, -0.87, 0.072, 0.09, 2.6, 0.012, cz=0.008), "trim", shin, at=name)

    # --- pelvis and plated tassets (in the hips, swinging with the thighs).
    b.add(vm.loft([(-0.14, 0.16, 0.12, 2.8, 0.0, 0.0), (-0.04, 0.2, 0.14, 3.0), (0.1, 0.19, 0.136, 3.0)], 24,
                  cap0=0.3, cap1=None), UNDER + "+ink", hips, at="hips")
    for side, leg in ((1.0, "leg_l"), (-1.0, "leg_r")):
        th = b.bone(leg, "thigh")
        rule = (lambda th=th: (lambda co: {hips: 1.0 - 0.5 * smoothstep(-0.02, -0.2, co[1]),
                                          th: 0.5 * smoothstep(-0.02, -0.2, co[1])}))()
        tasset = vm.slab([(-0.1, 0.0), (0.1, 0.0), (0.09, -0.19), (0.0, -0.22), (-0.09, -0.19)], 0.024, 0.008)
        b.add(tasset, PLATE, rule, at="hips", local=tr(0.12 * side, -0.02, 0.135) @ rot(x=-10, y=14 * side))
        b.add(vm.slab([(-0.008, 0.0), (0.008, 0.0), (0.008, -0.17), (-0.008, -0.17)], 0.03, 0.003), "tint", rule,
              at="hips", local=tr(0.12 * side, -0.035, 0.15) @ rot(x=-10, y=14 * side), ao=False)
    # Rear tasset.
    b.add(vm.slab([(-0.15, 0.0), (0.15, 0.0), (0.13, -0.17), (-0.13, -0.17)], 0.024, 0.008), PLATE, hips,
          at="hips", local=tr(0, -0.03, -0.135) @ rot(x=10))

    # --- cuirass: slate waist, pale plated chest.
    b.add(vm.loft([(-0.02, 0.19, 0.135, 3.0), (0.2, 0.2, 0.14, 3.0)], 26, cap0=None, cap1=None), UNDER,
          waist, at="torso")
    rings = [(0.2, 0.205, 0.142, 3.0), (0.3, 0.215, 0.145, 3.0), (0.45, 0.25, 0.158, 3.2), (0.6, 0.258, 0.162, 3.2),
             (0.72, 0.235, 0.15, 3.0), (0.78, 0.15, 0.11, 2.4)]
    b.add(vm.loft(rings, 28, cap0=None, cap1=0.3), PLATE, torso, at="torso")
    # Raised breastplate down the front, with a lighter face.
    pts, nrm, widths = [], [], []
    for k in range(9):
        y = vm.lerp(0.72, 0.34, k / 8.0)
        p, n = on_torso(0.0, y, lift=0.012)
        pts.append(p)
        nrm.append(n)
        widths.append(vm.lerp(0.34, 0.22, (k / 8.0) ** 1.3))
    b.add(vm.ribbon(pts, nrm, 0.3, 0.024, widths), PLATE_LIT + "+ink", torso, at="torso")
    # Etched grid on the breastplate: two glowing lines across, one down.
    for y in (0.62, 0.48):
        row, rn = [], []
        for k in range(9):
            x = vm.lerp(-0.13, 0.13, k / 8.0)
            p, n = on_torso(x, y, lift=0.036 - 0.014 * (abs(x) / 0.13) ** 2)
            row.append(p)
            rn.append(n)
        b.add(vm.ribbon(row, rn, 0.018, 0.008), "tint", torso, at="torso", ao=False)
    col = [on_torso(0.0, y, lift=0.036)[0] for y in (0.7, 0.58, 0.46, 0.36)]
    b.add(vm.ribbon(col, [on_torso(0.0, p.y)[1] for p in col], 0.018, 0.008), "tint", torso, at="torso", ao=False)
    # Rivets round the breastplate edge.
    for y in (0.68, 0.56, 0.44):
        for sx in (-1.0, 1.0):
            x = sx * vm.lerp(0.15, 0.115, (0.68 - y) / 0.24)
            p, n = on_torso(x, y, lift=0.024)
            b.add(vm.ellipsoid(0.016, 0.016, 0.01, 10, 6), "accent", torso, at="torso", local=tr(*p) @ face(n))
    # Side seams.
    for sx in (-1.0, 1.0):
        seam, sn = [], []
        for k in range(6):
            y = vm.lerp(0.7, 0.24, k / 5.0)
            rx, rz = torso_section(y)
            p = Vector((sx * rx * 0.96, y, rz * 0.3))
            seam.append(p + Vector((sx * 0.006, 0, 0)))
            sn.append(Vector((sx, 0, 0.3)).normalized())
        b.add(vm.ribbon(seam, sn, 0.022, 0.008), "trim", torso, at="torso")
    # Team belt with a pale buckle plate.
    b.add(vm.band(0.17, 0.235, 0.212, 0.148, 3.0, 0.032), "team", waist, at="torso")
    p, n = on_torso(0.0, 0.2, lift=0.02)
    b.add(vm.rbox(0.1, 0.075, 0.026, 0.3), PLATE_LIT + "+ink", torso, at="torso", local=tr(*p))
    b.add(vm.rbox(0.05, 0.03, 0.012, 0.3), "accent", torso, at="torso", local=tr(p.x, p.y, p.z + 0.016))
    # Gorget round the neck.
    b.add(vm.band(0.74, 0.8, 0.13, 0.1, 2.6, 0.03), "trim+ink", torso, at="torso")

    # --- back: the map case slung across and a rolled survey sheet.
    case_place = tr(0.04, 0.52, -0.22) @ rot(z=70)
    b.add(vm.cylinder(0.075, 0.075, 0.6, 18, 0.012), "trim+ink", torso, at="torso",
          local=case_place @ tr(0, -0.3, 0))
    for y in (-0.3, 0.3):
        b.add(vm.cylinder(0.082, 0.082, 0.05, 18, 0.01), "tint", torso, at="torso",
              local=case_place @ tr(0, y - 0.025 if y > 0 else y - 0.025, 0), ao=False)
    for y in (-0.15, 0.15):
        b.add(vm.band(y - 0.02, y + 0.02, 0.083, 0.083, 2.0, 0.012), "accent", torso, at="torso", local=case_place)
    # Strap over the chest from the case: left shoulder to the right hip.
    strap, sn = [], []
    for k in range(8):
        t = k / 7.0
        y = vm.lerp(0.72, 0.28, t)
        x = vm.lerp(0.17, -0.2, t)
        p, n = on_torso(x, y, lift=0.03 if abs(x) < 0.13 and 0.34 < y < 0.72 else 0.01)
        strap.append(p)
        sn.append(n)
    b.add(vm.ribbon(strap, sn, 0.045, 0.012), "rgb:5A4A3A", torso, at="torso")
    # Rolled survey sheet hanging down the back (the old back panel).
    sheet = [(0.0, 0.11, 0.0), (-0.11, 0.0, 0.0)]
    pts = []
    for k in range(8):
        y = vm.lerp(0.36, -0.12, k / 7.0)
        rx, rz = torso_section(max(y, 0.02))
        pts.append(Vector((0.0, y, -rz - 0.025 - 0.03 * smoothstep(0.2, -0.1, y))))
    rule = lambda co: {torso: smoothstep(0.0, 0.2, co[1]), hips: 1.0 - smoothstep(0.0, 0.2, co[1])}
    b.add(vm.ribbon(pts, [Vector((0, 0, -1))] * len(pts), 0.28, 0.016), "rgb:E8DDBF+ink", rule, at="torso")
    for y in (0.28, 0.08, -0.06):
        row = [Vector((x, y, pts[0].z - 0.004 - 0.03 * smoothstep(0.2, -0.1, y))) for x in (-0.12, 0.0, 0.12)]
        b.add(vm.ribbon(row, [Vector((0, 0, -1))] * 3, 0.01, 0.006), "rgb:7FA7B8", rule, at="torso")
    b.add(vm.cylinder(0.022, 0.022, 0.32, 12, 0.006), "trim", rule, at="torso",
          local=tr(-0.16, -0.13, pts[-1].z - 0.01) @ rot(z=-90))

    # --- arms: plated upper arm, elbow cop, bracer, slate gloves; domed pauldrons.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.33)
        elbow = vm.split(upper, fore, -0.33, 0.14)
        sleeve = [(0.05, 0.068, 0.068, 2.0), (-0.1, 0.07, 0.068, 2.2), (-0.33, 0.06, 0.06, 2.2),
                  (-0.52, 0.054, 0.054, 2.2), (-0.6, 0.056, 0.056, 2.2)]
        b.add(vm.loft(sleeve, 16, cap0=0.8, cap1=None), UNDER + "+ink", elbow, at=name)
        b.add(vm.loft([(-0.06, 0.08, 0.08, 2.6), (-0.18, 0.078, 0.077, 2.6), (-0.27, 0.07, 0.07, 2.6)], 18,
                      cap0=0.2, cap1=0.2), PLATE, upper, at=name)
        b.add(vm.ellipsoid(0.058, 0.06, 0.05, 14, 8), PLATE, fore, at=name, local=tr(0, -0.335, -0.035))
        bracer = [(-0.4, 0.066, 0.066, 2.6), (-0.5, 0.07, 0.07, 2.6), (-0.58, 0.072, 0.072, 2.6)]
        b.add(vm.loft(bracer, 18, cap0=0.15, cap1=0.15), PLATE, fore, at=name)
        b.add(vm.band(-0.5, -0.475, 0.071, 0.071, 2.6, 0.01), "tint", fore, at=name, ao=False)
        # Domed pauldron with two glowing grid lines and a slate rim.
        pl = tr(0.03 * side, 0.03, 0.0) @ rot(z=-12 * side)
        b.add(vm.ellipsoid(0.125, 0.08, 0.15, 22, 12), PLATE, upper, at=name, local=pl)
        b.add(vm.band(-0.02, 0.01, 0.128, 0.153, 2.0, 0.014), "trim", upper, at=name, local=pl)
        for zz in (-0.055, 0.055):
            arc = []
            for k in range(9):
                a = math.radians(vm.lerp(-70, 70, k / 8.0))
                rr = math.sqrt(max(0.0, 1.0 - (zz / 0.15) ** 2))
                arc.append((0.128 * rr * math.sin(a), 0.083 * rr * math.cos(a), zz))
            b.add(vm.tube(arc, 0.008, 6), "tint", upper, at=name, local=pl, ao=False)
        # Glove.
        hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
        glove = [(hy + 0.06, 0.05, 0.054, 2.2), (hy + 0.02, 0.054, 0.062, 2.6),
                 (hy - 0.05, 0.05, 0.066, 2.8, 0.0, 0.01), (hy - 0.1, 0.04, 0.056, 2.8, 0.0, 0.012)]
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), "trim+ink", fore, at=name)
        thumb = vm.loft([(0.0, 0.02, 0.02, 2.0), (-0.055, 0.018, 0.018, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, "trim", fore, at=name, local=tr(-0.042 * side, hy + 0.0, 0.035) @ rot(z=-28 * side, x=-20))

    # --- head: smooth helm, visor slit, meridian crest and the compass dial.
    b.add(vm.ellipsoid(0.15, 0.163, 0.158, 26, 16), PLATE, head, at="head", local=tr(0, 0.005, 0))
    # Face plate below the visor, a little forward and darker.
    b.add(vm.sphere_patch(0.152, -55, 55, -62, -8, 16, 6, ry=0.165, rz=0.162, center=(0, 0.0, 0.004)),
          "trim", head, at="head")
    b.add(vm.sphere_patch(0.166, -60, 60, 0, 13, 18, 3, ry=0.172, rz=0.172, center=(0, 0.0, 0.0)), "core", head,
          at="head", ao=False)
    # Ear discs.
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.05, 0.046, 0.03, 16, 0.006), "trim+ink", head, at="head",
              local=tr(0.145 * sx, 0.0, -0.005) @ rot(z=-90 * sx))
        b.add(vm.cylinder(0.022, 0.022, 0.012, 12, 0.003), "tint", head, at="head",
              local=tr(0.172 * sx, 0.0, -0.005) @ rot(z=-90 * sx), ao=False)
    # Meridian crest: a glowing hoop from the brow over the crown to the nape.
    crest = []
    for k in range(15):
        a = math.radians(vm.lerp(-20, 200, k / 14.0))
        crest.append((0.0, 0.006 + 0.17 * math.sin(a), 0.165 * math.cos(a)))
    b.add(vm.tube(crest, 0.016, 8), "tint", head, at="head", ao=False)
    # Compass dial on the brow, the needle turning in front of it.
    dial = tr(0.0, 0.17, 0.028) @ rot(x=90)
    b.add(vm.cylinder(0.078, 0.078, 0.022, 24, 0.006), "trim", head, at="head", local=dial @ tr(0, -0.011, 0))
    b.add(vm.torus(0.078, 0.01, 24, 6), "accent", head, at="head", local=tr(0, 0.17, 0.04) @ rot(x=90))
    b.add(vm.cylinder(0.066, 0.066, 0.004, 24, 0.0), "rgb:E8EEF8", head, at="head", local=dial @ tr(0, 0.011, 0))
    for k in range(4):
        a = math.radians(90 * k)
        b.add(vm.rbox(0.01, 0.022, 0.006, 0.3), "trim", head, at="head",
              local=tr(0.054 * math.sin(a), 0.17 + 0.054 * math.cos(a), 0.043) @ rot(z=-90 * k))
    north = vm.slab([(-0.022, 0.0), (0.022, 0.0), (0.0, 0.075)], 0.012, 0.003)
    south = vm.slab([(-0.022, 0.0), (0.0, -0.075), (0.022, 0.0)], 0.012, 0.003)
    b.add(north, RED, needle, at="_needle", local=tr(0, 0, 0.0), ao=False)
    b.add(south, "tint", needle, at="_needle", ao=False)
    b.add(vm.ellipsoid(0.012, 0.012, 0.01, 10, 6), "accent", needle, at="_needle", local=tr(0, 0, 0.008))

    # --- the globe-grid round the waist: equator ring and two meridian hoops.
    b.add(vm.torus(0.5, 0.016, 48, 6), "tint", grid, at="_grid", ao=False)
    b.add(vm.torus(0.5, 0.013, 48, 6), "tint", grid, at="_grid", local=rot(x=90), ao=False)
    b.add(vm.torus(0.5, 0.013, 48, 6), "trim", grid, at="_grid", local=rot(x=90, y=90))
    for k in range(6):
        a = math.radians(60 * k)
        b.add(vm.ellipsoid(0.022, 0.022, 0.022, 10, 6), "accent", grid, at="_grid",
              local=tr(0.5 * math.sin(a), 0.0, 0.5 * math.cos(a)))

    # --- survey staff (in the staff's own space, along +Y).
    b.add(vm.cylinder(0.028, 0.028, 1.86, 14, 0.006), "trim+ink", staff, at="_staff", local=tr(0, -0.63, 0))
    for i in range(6):
        y = -0.4 + i * 0.3
        role = "tint" if i % 2 == 0 else PLATE_LIT
        b.add(vm.cylinder(0.036, 0.036, 0.12, 14, 0.006), role, staff, at="_staff", local=tr(0, y - 0.06, 0),
              ao=role != "tint")
    # Grip wrap where the hand holds it.
    b.add(vm.cylinder(0.034, 0.034, 0.16, 14, 0.008), "rgb:5A4A3A", staff, at="_staff", local=tr(0, -0.08, 0))
    # Spiked foot.
    b.add(vm.cylinder(0.034, 0.03, 0.05, 12, 0.006), "accent", staff, at="_staff", local=tr(0, -0.68, 0))
    b.add(vm.loft([(-0.68, 0.028, 0.028, 2.0), (-0.79, 0.004, 0.004, 2.0)], 12, cap0=0.0, cap1=0.0), "trim",
          staff, at="_staff")
    # Lantern head: collar, cage struts, cap and finial round the lamp.
    b.add(vm.cylinder(0.05, 0.06, 0.06, 16, 0.01), "trim+ink", staff, at="_staff", local=tr(0, 1.21, 0))
    b.add(vm.torus(0.1, 0.016, 24, 8), "accent", staff, at="_staff", local=tr(0, 1.27, 0))
    for k in range(4):
        a = math.radians(45 + 90 * k)
        arc = []
        for j in range(7):
            t = j / 6.0
            r = 0.1 + 0.035 * math.sin(math.pi * t)
            arc.append((r * math.sin(a), 1.27 + 0.16 * t, r * math.cos(a)))
        b.add(vm.tube(arc, 0.011, 6), "trim", staff, at="_staff")
    b.add(vm.torus(0.1, 0.016, 24, 8), "accent", staff, at="_staff", local=tr(0, 1.43, 0))
    b.add(vm.loft([(1.43, 0.09, 0.09, 2.0), (1.47, 0.06, 0.06, 2.0), (1.52, 0.02, 0.02, 2.0)], 16,
                  cap0=0.0, cap1=0.3), "trim+ink", staff, at="_staff")
    b.add(vm.ellipsoid(0.022, 0.03, 0.022, 10, 6), "tint", staff, at="_staff", local=tr(0, 1.55, 0), ao=False)
    # The lamp itself (it pulses: it rides the lamp's own node).
    b.add(vm.ellipsoid(0.085, 0.07, 0.085, 18, 10), "var:_lamp_mat", lamp, at="_lamp", ao=False)
