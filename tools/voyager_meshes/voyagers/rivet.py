"""Rivet, Fighter (Kestrel industry): a broad, top-heavy dockworker.

A barrel chest in a steel-gray work shirt under a heavy leather apron with a
bib, shoulder straps, a tool pocket and riveted edges; the team belt over
it; huge armored forearm gauntlets (bigger than the head) with bolted
plates and hazard-yellow cuffs; work trousers, knee pads, steel-toe boots.
A square-jawed face with a stubble beard and goggles pushed up on a battered
hard hat with a brim and one lamp. The rivet driver: a ribbed pneumatic
body with a glowing piston window, a D-handle, an air hose and a long
riveting rod with a flared tip.
"""

import math

import vm
from vm import Vector, rot, tr

import voyagers.k2kit as k

SKIN = "rgb:C89878"
STUBBLE = "rgb:5A4A40"
LEATHER = "rgb:5A3E2A"
STEEL = "rgb:9A9890"
DARK = "rgb:2C2A27"
BOOT = "rgb:302822+ink"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    driver = b.bone("_driver")
    waist = vm.split(torso, hips, 0.14, 0.26)

    # --- legs: work trousers, knee pads, steel-toe boots, yellow shin guards.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = k.leg(b, name, 0.85, 0.17, pants="trim+ink", boot=BOOT, sole="rgb:18140F",
                                knee=0.5, boot_top=0.74, toe=1.6, bulk=1.15, n=2.4, boot_n=2.8,
                                pad=DARK + "+ink", cuff=LEATHER)
        b.add(vm.ellipsoid(0.085, 0.05, 0.06, 14, 8), STEEL, shin, at=name, local=tr(0, -0.81, 0.13))
        b.add(vm.slab([(-0.075, -0.1), (0.075, -0.1), (0.08, 0.08), (0.0, 0.1), (-0.08, 0.08)], 0.035, 0.01),
              "paint2", shin, at=name, local=tr(0, -0.55, 0.085))

    k.pelvis(b, hips, 0.5, 0.34, role="trim+ink", y0=-0.05, y1=0.18)

    # --- torso: a broad barrel chest, top heavy.
    tor = [(0.04, 0.24, 0.17, 2.8), (0.16, 0.26, 0.18, 3.0), (0.38, 0.32, 0.2, 3.2), (0.58, 0.34, 0.21, 3.4),
           (0.7, 0.32, 0.2, 3.2), (0.77, 0.24, 0.16, 2.6)]
    b.add(vm.loft(tor, 32, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    # Shirt seams and a breast pocket.
    p, n = k.surf(tor, 0.17, 0.58, lift=0.003)
    b.add(vm.rbox(0.11, 0.1, 0.02, 0.3), "hull", torso, at="torso", local=k.facing(p, n))
    # Apron: a bib over the chest and a skirt past the knees, riveted.
    apron = [(0.18, 0.21, 0.035, 2.6, 0.0, 0.17), (0.02, 0.23, 0.04, 2.6, 0.0, 0.19), (-0.2, 0.24, 0.04, 2.6, 0.0, 0.21),
             (-0.44, 0.25, 0.035, 2.6, 0.0, 0.23)]
    def apron_rule(co):
        y = co[1]
        up = vm.smoothstep(0.0, 0.14, y)
        legs = vm.smoothstep(-0.05, -0.4, y) * 0.6
        s_l = vm.smoothstep(-0.12, 0.12, co[0])
        return {torso: up, hips: (1 - up) * (1 - legs), b.bone("leg_l", "thigh"): (1 - up) * legs * s_l,
                b.bone("leg_r", "thigh"): (1 - up) * legs * (1 - s_l)}
    b.add(vm.loft(apron, 28, cap0=0.1, cap1=0.1), LEATHER + "+ink", apron_rule, at="torso")
    for y in (-0.06, -0.3):
        b.add(vm.rbox(0.13, 0.11, 0.02, 0.3), LEATHER, apron_rule, at="torso", local=tr(-0.1 if y < -0.1 else 0.11, y, 0.22 + (-y) * 0.06))
    for x in (-0.22, 0.22):
        for y in (0.0, -0.2, -0.4):
            b.add(k.rivet(0.012), "accent", apron_rule, at="torso", local=tr(x, y, 0.2 + (-y) * 0.06))
    pts, nrm = [], []
    for kk in range(8):
        y = vm.lerp(0.14, 0.64, kk / 7.0)
        q, m = k.surf(tor, 0.0, y, lift=0.012)
        pts.append(q)
        nrm.append(m)
    b.add(vm.ribbon(pts, nrm, 0.34, 0.02, [vm.lerp(0.4, 0.3, kk / 7.0) for kk in range(8)]), LEATHER, torso, at="torso")
    q, m = k.surf(tor, 0.0, 0.42, lift=0.03)
    b.add(vm.rbox(0.18, 0.12, 0.03, 0.3), LEATHER + "+ink", torso, at="torso", local=k.facing(q, m))
    b.add(vm.rbox(0.03, 0.14, 0.035, 0.3), STEEL, torso, at="torso", local=k.facing(q, m) @ tr(0.06, 0.05, 0.01))
    for sx in (-0.13, 0.13):
        q, m = k.surf(tor, sx, 0.62, lift=0.03)
        b.add(k.rivet(0.016), "accent", torso, at="torso", local=k.facing(q, m))
    # Shoulder straps over to the back.
    for sx in (-1.0, 1.0):
        strap = [(0.13 * sx, 0.64, 0.21), (0.16 * sx, 0.74, 0.14), (0.17 * sx, 0.785, 0.0), (0.16 * sx, 0.74, -0.15),
                 (0.13 * sx, 0.6, -0.225), (0.1 * sx, 0.4, -0.215), (0.06 * sx, 0.22, -0.2)]
        b.add(vm.tube(strap, 0.022, 6), LEATHER, torso, at="torso")
    # Team belt with a big buckle, over the apron.
    b.add(vm.band(0.12, 0.2, 0.27, 0.2, 3.0, 0.035, 32), "team", waist, at="torso")
    b.add(vm.rbox(0.1, 0.09, 0.03, 0.3), "accent", torso, at="torso", local=tr(0, 0.16, 0.205))

    # --- arms: rolled sleeves, then the huge gauntlets.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, er = k.arm(b, name, 0.56, 0.16, sleeve="hull+ink", elbow=0.42, bulk=1.15, end=0.5)
        b.add(vm.band(-0.28, -0.22, 0.1, 0.1, 2.2, 0.03), "hull", er, at=name)
        b.add(vm.rbox(0.28, 0.07, 0.27, 0.35), "paint2", upper, at=name, local=tr(0.01 * side, 0.03, 0))
        # Gauntlet: a swelling armored forearm.
        g = [(-0.26, 0.1, 0.1, 2.6), (-0.34, 0.135, 0.13, 3.0), (-0.46, 0.14, 0.135, 3.2), (-0.56, 0.12, 0.12, 3.0),
             (-0.6, 0.11, 0.11, 2.8)]
        b.add(vm.loft(g, 22, cap0=0.4, cap1=None), "hull+ink", fore, at=name)
        b.add(vm.band(-0.62, -0.55, 0.125, 0.125, 3.0, 0.03), "accent", fore, at=name)
        for y in (-0.36, -0.48):
            b.add(vm.band(y - 0.012, y + 0.012, 0.142, 0.138, 3.2, 0.012), "trim", fore, at=name)
        for a in (0, 90, 180, 270):
            ang = math.radians(a)
            b.add(k.rivet(0.017), STEEL, fore, at=name,
                  local=tr(0.14 * math.sin(ang), -0.42, 0.135 * math.cos(ang)) @ rot(y=a))
        k.glove(b, name, hand, fore, side, role="trim+ink", size=1.55)

    # --- head: square jaw, stubble, goggles, hard hat with a lamp.
    hr = [(-0.13, 0.1, 0.11, 2.6, 0.0, 0.01), (-0.06, 0.125, 0.13, 2.6), (0.04, 0.13, 0.135, 2.4), (0.1, 0.115, 0.12, 2.2)]
    b.add(vm.loft(hr, 24, cap0=0.4, cap1=0.6), SKIN + "+ink", head, at="head")
    b.add(vm.sphere_patch(0.133, -100, 100, -60, -18, 20, 6, ry=0.135, rz=0.14, center=(0, -0.03, 0.0)), STUBBLE,
          head, at="head")
    b.add(vm.ellipsoid(0.025, 0.03, 0.025, 10, 6), SKIN, head, at="head", local=tr(0, -0.005, 0.135))
    for sx in (-1.0, 1.0):
        b.add(vm.ellipsoid(0.018, 0.012, 0.01, 8, 6), "rgb:1E1A18", head, at="head", local=tr(0.045 * sx, 0.025, 0.125))
        b.add(vm.rbox(0.05, 0.012, 0.015, 0.3), STUBBLE, head, at="head", local=tr(0.045 * sx, 0.05, 0.125) @ rot(z=-8 * sx))
        b.add(vm.ellipsoid(0.02, 0.03, 0.015, 8, 6), SKIN, head, at="head", local=tr(0.128 * sx, 0.0, 0.0))
    # Goggles pushed up onto the hat.
    b.add(vm.band(0.07, 0.1, 0.138, 0.143, 2.2, 0.012), DARK, head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.035, 0.035, 0.03, 14, 0.006), STEEL, head, at="head", local=tr(0.05 * sx, 0.1, 0.13) @ rot(x=70))
        b.add(vm.cylinder(0.026, 0.026, 0.01, 14, 0.003), "rgb:7FA6B8", head, at="head", local=tr(0.05 * sx, 0.11, 0.155) @ rot(x=70), ao=False)
    # Hard hat: dome, ridge, brim, lamp.
    b.add(vm.sphere_patch(0.165, -180, 180, 0, 88, 28, 8, ry=0.13, rz=0.17, center=(0, 0.06, 0.005)), "accent+ink",
          head, at="head")
    b.add(vm.loft([(0.06, 0.165, 0.17, 2.2), (0.075, 0.165, 0.17, 2.2)], 28, cap0=0.0, cap1=0.0), "accent", head, at="head")
    b.add(vm.loft([(0.055, 0.2, 0.21, 2.2, 0.0, 0.02), (0.068, 0.2, 0.21, 2.2, 0.0, 0.02)], 28, cap0=0.0, cap1=0.0),
          "accent+ink", head, at="head")
    b.add(vm.rbox(0.04, 0.05, 0.3, 0.4), "accent", head, at="head", local=tr(0, 0.185, 0.0))
    k.lamp(b, DARK, "core", head, "head", tr(0, 0.14, 0.155) @ rot(x=-10), r=0.035, depth=0.035)

    # --- the rivet driver (its space: rod along +Y, body at -0.5).
    b.add(vm.cylinder(0.032, 0.032, 0.72, 10, 0.006), STEEL + "+ink", driver, at="_driver", local=tr(0, -0.36, 0))
    b.add(vm.cylinder(0.045, 0.06, 0.07, 12, 0.01), DARK, driver, at="_driver", local=tr(0, 0.36, 0))
    body = [(-0.66, 0.12, 0.12, 2.6), (-0.6, 0.15, 0.15, 3.0), (-0.4, 0.15, 0.15, 3.0), (-0.34, 0.11, 0.11, 2.6)]
    b.add(vm.loft(body, 22, cap0=0.2, cap1=0.3), "hull+ink", driver, at="_driver")
    for y in (-0.62, -0.38):
        b.add(vm.band(y - 0.02, y + 0.02, 0.158, 0.158, 3.0, 0.02), "trim", driver, at="_driver")
    b.add(vm.band(-0.545, -0.455, 0.153, 0.153, 3.0, 0.02), "accent", driver, at="_driver")
    b.add(vm.cylinder(0.06, 0.06, 0.34, 14, 0.01), "var:_piston_mat", driver, at="_driver",
          local=tr(0, -0.5, -0.17) @ rot(x=90), ao=False)
    # D-handle on the side and the air hose.
    handle = [(0.15, -0.6, 0.0), (0.24, -0.56, 0.0), (0.24, -0.44, 0.0), (0.15, -0.4, 0.0)]
    b.add(vm.tube(handle, 0.025, 8), DARK, driver, at="_driver")
    hose = [(0.0, -0.66, -0.06), (0.0, -0.74, -0.12), (0.04, -0.76, -0.24), (0.1, -0.7, -0.32)]
    b.add(vm.tube(hose, 0.022, 8), "rgb:1E1E1C", driver, at="_driver")
    b.add(vm.band(-0.69, -0.66, 0.04, 0.04, 2.0, 0.015, cz=-0.06), STEEL, driver, at="_driver")
