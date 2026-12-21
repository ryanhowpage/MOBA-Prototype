"""Photon, Marksman: a lighthouse gunner.

Slim white plate armor over a pale-blue undersuit: a shaped cuirass with a
glowing gold seam down the middle and a lamp lens at the sternum, the team
belt, faulds over the hips, rounded pauldrons with gold lamps, armored
thighs and knee cops, pale-blue boots and gauntlets. A rounded helmet with
the gold lens visor in a gold bezel, a gorget, and the lighthouse fin on
top. A short lantern-cape with a gold hem. The light rifle: pale-blue
receiver, white stock and grips, a scope, the glass barrel between gold
rings, a gold muzzle crown and the muzzle lamp. Two hand mirrors in gold
hexagon frames orbit her shoulders.
"""

import math

import vm
from vm import Matrix, Vector, rot, smoothstep, tr

CREAM = "rgb:F2EFE0"
GOLD = "rgb:D9B24C+metal"
SUIT = "rgb:7F98A6"
DARK = "rgb:2E3640"


def facing(n):
    return Matrix(Vector(n).normalized().to_track_quat('Z', 'Y').to_matrix().to_4x4())


# Cuirass cross sections (torso space): y, rx, rz, n, cx, cz.
CHEST = [(0.13, 0.15, 0.11, 2.6), (0.24, 0.142, 0.105, 2.6), (0.34, 0.152, 0.115, 2.8),
         (0.46, 0.18, 0.13, 3.0, 0.0, 0.008), (0.56, 0.195, 0.128, 3.2, 0.0, 0.004), (0.63, 0.185, 0.115, 3.0),
         (0.67, 0.13, 0.09, 2.6)]


def chest_at(y):
    for a, b in zip(CHEST, CHEST[1:]):
        if a[0] <= y <= b[0]:
            t = (y - a[0]) / (b[0] - a[0])
            return vm.lerp(a[1], b[1], t), vm.lerp(a[2], b[2], t), vm.lerp(a[3], b[3], t)
    return CHEST[-1][1], CHEST[-1][2], CHEST[-1][3]


def on_chest(x, y, lift=0.006, back=False):
    rx, rz, n = chest_at(y)
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n)
    if back:
        z = -z
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z)) + nrm * lift, nrm


def hexagon(r, phase=0.0):
    return [(r * math.cos(math.radians(phase + 60 * k)), r * math.sin(math.radians(phase + 60 * k))) for k in range(6)]


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    cape = b.bone("_cape")
    rifle = b.bone("_rifle")
    waist = vm.split(torso, hips, 0.16, 0.12)

    # --- legs: slim undersuit, armored thighs, knee cops, boots.
    for side, name in ((1.0, "leg_l"), (-1.0, "leg_r")):
        thigh, shin = b.leg(name, -0.5, -0.9)
        knee = vm.split(thigh, shin, -0.5, 0.14)
        suit = [(0.04, 0.075, 0.08, 2.2), (-0.2, 0.07, 0.074, 2.2), (-0.45, 0.056, 0.062, 2.2),
                (-0.6, 0.056, 0.06, 2.2), (-0.78, 0.048, 0.052, 2.2), (-0.84, 0.05, 0.054, 2.2)]
        b.add(vm.loft(suit, 16, cap0=0.4, cap1=None), SUIT, knee, at=name)
        # Thigh plate: wraps the front and outside of the thigh.
        plate = [(-0.04, 0.084, 0.088, 2.6, 0.0, 0.004), (-0.18, 0.08, 0.085, 2.6, 0.0, 0.006),
                 (-0.36, 0.068, 0.074, 2.6, 0.0, 0.006), (-0.42, 0.064, 0.07, 2.6, 0.0, 0.006)]
        b.add(vm.loft(plate, 18, cap0=0.25, cap1=0.25), "hull+ink", thigh, at=name)
        b.add(vm.band(-0.4, -0.375, 0.067, 0.073, 2.6, 0.01, cz=0.006), GOLD, thigh, at=name)
        # Knee cop with a gold stud.
        b.add(vm.ellipsoid(0.058, 0.07, 0.04, 16, 10), "hull+ink", knee, at=name, local=tr(0, -0.5, 0.05))
        b.add(vm.ellipsoid(0.02, 0.02, 0.012, 10, 6), GOLD, shin, at=name, local=tr(0, -0.5, 0.09))
        # Shin guard.
        guard = [(-0.56, 0.06, 0.066, 2.6, 0.0, 0.006), (-0.66, 0.062, 0.068, 2.6, 0.0, 0.006),
                 (-0.74, 0.056, 0.06, 2.6, 0.0, 0.004)]
        b.add(vm.loft(guard, 18, cap0=0.3, cap1=None), "hull+ink", shin, at=name)
        # Boot: pale blue, pointed toe, gold cuff, dark sole.
        boot = [(-0.985, 0.058, 0.11, 3.0, 0.0, 0.05), (-0.95, 0.064, 0.118, 3.0, 0.0, 0.05),
                (-0.9, 0.06, 0.09, 2.6, 0.0, 0.025), (-0.82, 0.058, 0.064, 2.4, 0.0, 0.004), (-0.74, 0.064, 0.068, 2.4)]
        b.add(vm.loft(boot, 18, cap0=0.0, cap1=None), "trim+ink", shin, at=name)
        b.add(vm.loft([(-1.0, 0.06, 0.112, 4.0, 0.0, 0.05), (-0.982, 0.064, 0.12, 4.0, 0.0, 0.05)], 18,
                      cap0=0.0, cap1=0.0), DARK, shin, at=name)
        b.add(vm.band(-0.77, -0.74, 0.068, 0.072, 2.4, 0.014), GOLD, shin, at=name)

    # --- hips: undersuit trunks and faulds.
    b.add(vm.loft([(-0.1, 0.13, 0.095, 2.6), (0.02, 0.16, 0.11, 2.8), (0.16, 0.152, 0.11, 2.8)], 22,
                  cap0=0.4, cap1=None), SUIT, waist, at="torso")
    for k, x in enumerate((-0.1, 0.0, 0.1)):
        fauld = vm.slab([(-0.05, 0.0), (0.05, 0.0), (0.045, -0.12), (0.0, -0.145), (-0.045, -0.12)], 0.02, 0.006)
        p = Vector((x, 0.12, 0.122 - abs(x) * 0.18))
        b.add(fauld, "hull+ink", waist, at="torso", local=tr(*p) @ rot(y=math.degrees(x * 2.6), x=-8))
    for sx in (-1.0, 1.0):
        tasset = vm.slab([(-0.055, 0.0), (0.055, 0.0), (0.05, -0.15), (-0.05, -0.13)], 0.02, 0.006)
        b.add(tasset, "hull+ink", waist, at="torso", local=tr(0.155 * sx, 0.12, 0.0) @ rot(y=90 * sx) @ rot(x=-10))

    # --- cuirass.
    b.add(vm.loft(CHEST, 30, cap0=None, cap1=0.2), "hull+ink", waist, at="torso")
    # Team belt with a gold buckle.
    b.add(vm.band(0.19, 0.24, 0.152, 0.112, 2.6, 0.03), "team", waist, at="torso")
    p, n = on_chest(0.0, 0.215, 0.02)
    b.add(vm.rbox(0.07, 0.06, 0.025, 0.3), GOLD, torso, at="torso", local=tr(*p))
    # Gold seam down the middle (glowing), and plate seams across the ribs.
    pts, nrm = [], []
    for k in range(10):
        p, n = on_chest(0.0, vm.lerp(0.255, 0.6, k / 9.0), 0.008)
        pts.append(p)
        nrm.append(n)
    b.add(vm.ribbon(pts, nrm, 0.03, 0.012), "tint", torso, at="torso", ao=False)
    for y in (0.34, 0.42):
        pts, nrm = [], []
        for k in range(13):
            x = vm.lerp(-0.13, 0.13, k / 12.0)
            p, n = on_chest(x, y, 0.004)
            pts.append(p)
            nrm.append(n)
        b.add(vm.tube(pts, 0.009, 6), "trim", torso, at="torso")
    # Lamp lens at the sternum: gold bezel, glowing glass.
    p, n = on_chest(0.0, 0.52, 0.0)
    b.add(vm.torus(0.045, 0.014, 22, 8), GOLD, torso, at="torso", local=tr(*p) @ facing(n) @ rot(x=90))
    b.add(vm.ellipsoid(0.038, 0.038, 0.02, 16, 8), "tint", torso, at="torso", local=tr(*p) @ facing(n), ao=False)
    # Back plate ridge.
    pts, nrm = [], []
    for k in range(8):
        p, n = on_chest(0.0, vm.lerp(0.3, 0.6, k / 7.0), 0.004, back=True)
        pts.append(p)
        nrm.append(n)
    b.add(vm.ribbon(pts, nrm, 0.05, 0.014), CREAM, torso, at="torso")
    # Gorget round the neck.
    b.add(vm.loft([(0.62, 0.135, 0.11, 2.4), (0.68, 0.11, 0.095, 2.2), (0.73, 0.095, 0.085, 2.2)], 24,
                  cap0=None, cap1=None), CREAM + "+ink", torso, at="torso")
    b.add(vm.band(0.64, 0.66, 0.13, 0.108, 2.4, 0.012), GOLD, torso, at="torso")

    # --- pauldrons with gold lamps (ride the torso, like the old parts).
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.11, 0.08, 0.1, 22, 12), "hull+ink", torso, at="torso", local=tr(0.245 * sx, 0.68, 0.0) @ rot(z=-18 * sx))
        b.add(vm.torus(0.1, 0.012, 22, 6), GOLD, torso, at="torso", local=tr(0.255 * sx, 0.655, 0.0) @ rot(z=-18 * sx))
        b.add(vm.cylinder(0.04, 0.034, 0.03, 14, 0.006), GOLD, torso, at="torso",
              local=tr(0.29 * sx, 0.74, 0.045) @ rot(z=-30 * sx))
        b.add(vm.ellipsoid(0.03, 0.03, 0.03, 12, 8), "tint", torso, at="torso", local=tr(0.305 * sx, 0.775, 0.045), ao=False)

    # --- arms: undersuit sleeves, vambraces, gauntlets.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore = b.arm(name, -0.32)
        elbow = vm.split(upper, fore, -0.32, 0.12)
        sleeve = [(0.04, 0.055, 0.055, 2.0), (-0.1, 0.056, 0.054, 2.2), (-0.3, 0.048, 0.047, 2.2),
                  (-0.5, 0.042, 0.042, 2.2), (-0.56, 0.044, 0.044, 2.2)]
        b.add(vm.loft(sleeve, 16, cap0=0.6, cap1=None), SUIT, elbow, at=name)
        # Upper-arm plate and elbow cop.
        b.add(vm.loft([(-0.08, 0.062, 0.06, 2.6), (-0.24, 0.056, 0.055, 2.6)], 16, cap0=0.3, cap1=0.3),
              "hull+ink", upper, at=name)
        b.add(vm.ellipsoid(0.05, 0.055, 0.045, 14, 8), "hull+ink", fore, at=name, local=tr(0, -0.32, -0.03))
        # Vambrace with a gold edge.
        b.add(vm.loft([(-0.38, 0.052, 0.052, 2.6), (-0.46, 0.055, 0.056, 2.6), (-0.54, 0.05, 0.05, 2.6)], 16,
                      cap0=0.2, cap1=0.2), "hull+ink", fore, at=name)
        b.add(vm.band(-0.4, -0.385, 0.054, 0.054, 2.6, 0.01), GOLD, fore, at=name)
        hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
        glove = [(hy + 0.08, 0.046, 0.048, 2.4), (hy + 0.02, 0.05, 0.058, 2.6),
                 (hy - 0.05, 0.044, 0.06, 2.8, 0.0, 0.01), (hy - 0.095, 0.036, 0.05, 2.8, 0.0, 0.012)]
        b.add(vm.loft(glove, 14, cap0=None, cap1=0.5), "trim+ink", fore, at=name)
        thumb = vm.loft([(0.0, 0.018, 0.018, 2.0), (-0.05, 0.016, 0.016, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(thumb, "trim", fore, at=name, local=tr(-0.04 * side, hy + 0.0, 0.03) @ rot(z=-28 * side, x=-20))

    # --- helmet: white shell, gold lens visor and bezel, lighthouse fin.
    b.add(vm.ellipsoid(0.155, 0.165, 0.165, 28, 18), "hull+ink", head, at="head", local=tr(0, 0.02, 0))
    b.add(vm.sphere_patch(0.168, -50, 50, -26, 22, 18, 8, ry=0.176, rz=0.172, center=(0, 0.02, 0.0)),
          "var:_visor_mat", head, at="head", ao=False)
    rim = []
    for k in range(41):
        a = 2.0 * math.pi * k / 40
        yaw = math.radians(52 * math.cos(a))
        pitch = math.radians(-2 + 26 * math.sin(a))
        rim.append((0.168 * math.cos(pitch) * math.sin(yaw), 0.02 + 0.176 * math.sin(pitch),
                    0.172 * math.cos(pitch) * math.cos(yaw)))
    b.add(vm.tube(rim, 0.015, 8), GOLD, head, at="head")
    # Cheek guards and a chin piece below the visor.
    b.add(vm.sphere_patch(0.165, -70, 70, -62, -30, 20, 5, ry=0.17, rz=0.17, center=(0, 0.02, 0.008)),
          CREAM, head, at="head")
    # Lighthouse fin: a gold ridge front to back, with a little lamp house.
    fin = vm.slab([(-0.13, 0.0), (0.1, 0.0), (0.07, 0.06), (-0.02, 0.1), (-0.13, 0.08)], 0.03, 0.008)
    b.add(fin, GOLD, head, at="head", local=tr(0, 0.155, 0.0) @ rot(y=-90))
    b.add(vm.cylinder(0.03, 0.026, 0.045, 12, 0.006), "tint", head, at="head", local=tr(0, 0.255, -0.01), ao=False)
    b.add(vm.cylinder(0.036, 0.012, 0.03, 12, 0.004), GOLD, head, at="head", local=tr(0, 0.3, -0.01))
    # Ear lamps.
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.04, 0.036, 0.03, 16, 0.006), CREAM + "+ink", head, at="head",
              local=tr(0.15 * sx, 0.0, -0.01) @ rot(z=-90 * sx))
        b.add(vm.ellipsoid(0.02, 0.02, 0.02, 10, 6), "tint", head, at="head", local=tr(0.183 * sx, 0.0, -0.01), ao=False)

    # --- the lantern-cape (it sways on its own pivot).
    outline = [(-0.17, 0.02), (0.17, 0.02), (0.2, -0.3), (0.21, -0.5), (0.1, -0.54), (0.0, -0.51), (-0.1, -0.54),
               (-0.21, -0.5), (-0.2, -0.3)]
    sheet = vm.slab(outline, 0.022, 0.006)
    # Wrapped round the back, with soft vertical folds deepening downward.
    vm.deform(sheet, lambda co: Vector((co.x, co.y, co.z + 0.9 * co.x * co.x - 0.03
                                        - 0.018 * min(1.0, -co.y / 0.25) * math.cos(co.x * 2 * math.pi / 0.14))))
    b.add(sheet, "trim+ink", cape, at="_cape", local=tr(0, 0, -0.01))
    # Gold lighthouse beam on the cape's back: a lamp and two rays.
    def cape_z(x, y):
        return 0.9 * x * x - 0.03 - 0.018 * min(1.0, -y / 0.25) * math.cos(x * 2 * math.pi / 0.14) - 0.01 - 0.014
    b.add(vm.ellipsoid(0.035, 0.035, 0.012, 14, 6), "tint", cape, at="_cape", local=tr(0, -0.14, cape_z(0, -0.14)), ao=False)
    for sx in (-1.0, 1.0):
        ray = vm.slab([(0.0, 0.0), (0.15, 0.03), (0.15, -0.03)], 0.01, 0.003)
        b.add(ray, GOLD, cape, at="_cape", local=tr(0.04 * sx, -0.14, cape_z(0.04, -0.14) - 0.002) @ rot(y=0 if sx > 0 else 180))
    # The lighthouse tower under the lamp.
    b.add(vm.slab([(-0.022, 0.0), (0.022, 0.0), (0.04, -0.2), (-0.04, -0.2)], 0.01, 0.003), GOLD, cape, at="_cape",
          local=tr(0, -0.175, cape_z(0, -0.175) - 0.004))
    for y in (-0.23, -0.3):
        b.add(vm.rbox(0.07 + (y + 0.2) * -0.2, 0.012, 0.012, 0.3), "trim", cape, at="_cape",
              local=tr(0, y, cape_z(0, y) - 0.012))
    # Clasp bar across the shoulders.
    b.add(vm.rbox(0.36, 0.05, 0.04, 0.3), GOLD, cape, at="_cape", local=tr(0, 0.0, 0.0))

    # --- the light rifle (rifle space: muzzle along +Z).
    recv = [(-0.12, 0.05, 0.068, 3.2), (0.0, 0.052, 0.072, 3.2), (0.25, 0.05, 0.066, 3.2), (0.38, 0.042, 0.05, 3.0)]
    b.add(vm.loft(recv, 18, cap0=0.2, cap1=0.2), "trim+ink", rifle, at="_rifle", local=rot(x=90))
    # Stock: white, shaped, with a cheek rest.
    stock = vm.slab([(-0.08, 0.05), (0.08, 0.05), (0.1, -0.1), (0.08, -0.2), (-0.02, -0.2), (-0.06, -0.08)], 0.085, 0.02)
    b.add(stock, CREAM + "+ink", rifle, at="_rifle", local=tr(0, -0.02, -0.2) @ rot(y=90))
    # Pistol grip and foregrip.
    b.add(vm.rbox(0.05, 0.13, 0.06, 0.35), CREAM, rifle, at="_rifle", local=tr(0, -0.09, -0.06) @ rot(x=-15))
    b.add(vm.rbox(0.05, 0.12, 0.055, 0.35), CREAM, rifle, at="_rifle", local=tr(0, -0.1, 0.32) @ rot(x=10))
    # Scope with a gold lens.
    b.add(vm.cylinder(0.032, 0.032, 0.26, 16, 0.008), CREAM + "+ink", rifle, at="_rifle", local=tr(0, 0.1, 0.05) @ rot(x=90))
    b.add(vm.cylinder(0.044, 0.044, 0.04, 16, 0.006), GOLD, rifle, at="_rifle", local=tr(0, 0.1, 0.28) @ rot(x=90))
    b.add(vm.cylinder(0.04, 0.04, 0.03, 16, 0.006), GOLD, rifle, at="_rifle", local=tr(0, 0.1, 0.03) @ rot(x=90))
    b.add(vm.ellipsoid(0.04, 0.04, 0.01, 12, 6), "tint", rifle, at="_rifle", local=tr(0, 0.1, 0.32), ao=False)
    for z in (0.08, 0.2):
        b.add(vm.rbox(0.03, 0.06, 0.03, 0.3), "trim", rifle, at="_rifle", local=tr(0, 0.06, z))
    # Glass barrel between gold rings, the muzzle crown and lamp.
    b.add(vm.cylinder(0.062, 0.062, 0.46, 20, 0.0), "var:_barrel_mat", rifle, at="_rifle",
          local=tr(0, 0.02, 0.37) @ rot(x=90), ao=False)
    for z, r in ((0.4, 0.085), (0.6, 0.078)):
        b.add(vm.cylinder(r, r, 0.04, 20, 0.008), GOLD + "+ink", rifle, at="_rifle", local=tr(0, 0.02, z - 0.02) @ rot(x=90))
    b.add(vm.lathe([(0.075, 0.0), (0.09, 0.02), (0.1, 0.05), (0.085, 0.065)], 20), GOLD + "+ink", rifle,
          at="_rifle", local=tr(0, 0.02, 0.8) @ rot(x=90))
    for k in range(6):
        a = math.radians(60 * k)
        b.add(vm.rbox(0.025, 0.03, 0.04, 0.3), GOLD, rifle, at="_rifle",
              local=tr(0.095 * math.cos(a), 0.02 + 0.095 * math.sin(a), 0.875) @ rot(z=math.degrees(a)))
    b.add(vm.ellipsoid(0.058, 0.058, 0.058, 16, 10), "var:_lamp_mat", rifle, at="_rifle", local=tr(0, 0.02, 0.87), ao=False)

    # --- hand mirrors: hex panes in gold frames with a handle.
    for i in range(2):
        name = "_mirrors[%d]" % i
        m = b.bone(name)
        pane = vm.slab(hexagon(0.13, 90), 0.016, 0.0)
        b.add(pane, "var:_mirror_mat", m, at=name, ao=False)
        ring = [(x, y, 0.0) for x, y in hexagon(0.14, 90)]
        for k in range(6):
            a, c = Vector(ring[k]), Vector(ring[(k + 1) % 6])
            d = c - a
            ang = math.degrees(math.atan2(d.y, d.x))
            b.add(vm.rbox(d.length + 0.03, 0.03, 0.036, 0.3), GOLD + "+ink", m, at=name,
                  local=tr(*((a + c) * 0.5)) @ rot(z=ang))
        b.add(vm.cylinder(0.018, 0.022, 0.12, 10, 0.006), GOLD, m, at=name, local=tr(0, -0.27, 0))
        b.add(vm.ellipsoid(0.026, 0.026, 0.026, 10, 6), "tint", m, at=name, local=tr(0, -0.28, 0), ao=False)
