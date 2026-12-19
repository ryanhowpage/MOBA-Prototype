"""Spall, Marksman (Kestrel nebula miners): a lanky ore miner.

A stone-ochre hazard suit with lilac livery panels on the shoulders, thighs
and forearms, glowing hazard chevrons on the chest, padded knee and elbow
joints, a utility belt with ore pouches, a back air tank; a round miner's
helmet with a wide violet-fogged visor, a brow lamp and side vents. The
mining rifle, longer than he is tall: a fluted barrel with a heat shroud,
a boxy receiver with a scope and magazine, a padded stock, a muzzle brake
and the nebula crystal round glowing at the muzzle. Dust stays as effects.
"""

import math

import vm
from vm import Vector, rot, tr

import voyagers.k2kit as k

DARK = "rgb:2A2530"
STEEL = "rgb:8E8A92"
BOOT = "rgb:3A3238+ink"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    gun = b.bone("_gun")
    crystal = b.bone("_crystal")
    waist = vm.split(torso, hips, 0.12, 0.12)
    for i in range(5):
        b.keep_part("_dust[%d]" % i)

    # --- legs: long suit legs, lilac thigh panels, padded knees, boots.
    for name in ("leg_l", "leg_r"):
        thigh, shin, kr = k.leg(b, name, 1.02, 0.12, pants="hull+ink", boot=BOOT, sole="rgb:18151A",
                                knee=0.5, boot_top=0.78, toe=1.75, bulk=1.25, n=2.4, boot_n=2.8,
                                pad=DARK + "+ink", cuff=DARK)
        b.add(vm.loft([(-0.14, 0.08, 0.05, 2.6, 0.0, 0.04), (-0.38, 0.072, 0.045, 2.6, 0.0, 0.04)], 16, cap0=0.2,
                      cap1=0.2), "paint2+ink", thigh, at=name)
        # Thigh pocket.
        b.add(vm.rbox(0.05, 0.1, 0.08, 0.3), DARK, thigh, at=name, local=tr(0.08 if name == "leg_l" else -0.08, -0.3, 0.0))

    k.pelvis(b, hips, 0.32, 0.24, role="hull+ink", y0=-0.05, y1=0.18)

    # --- torso: a lean suit, chest chevrons, air tank on the back.
    tor = [(0.03, 0.16, 0.12, 2.6), (0.18, 0.17, 0.12, 2.8), (0.42, 0.195, 0.128, 3.0), (0.6, 0.2, 0.128, 3.0),
           (0.68, 0.18, 0.12, 2.8), (0.74, 0.11, 0.09, 2.2)]
    b.add(vm.loft(tor, 28, cap0=None, cap1=0.3), "hull+ink", waist, at="torso")
    b.add(vm.band(0.62, 0.7, 0.13, 0.11, 2.4, 0.025), DARK + "+ink", torso, at="torso")
    for i in range(3):
        p, n = k.surf(tor, -0.1 + i * 0.1, 0.6, lift=0.004)
        chev = vm.slab([(-0.045, -0.03), (0.0, 0.01), (0.045, -0.03), (0.045, 0.0), (0.0, 0.04), (-0.045, 0.0)], 0.014, 0.003)
        b.add(chev, "tint", torso, at="torso", local=k.facing(p, n), ao=False)
    # Chest plate with two clips.
    p, n = k.surf(tor, 0.0, 0.46, lift=0.006)
    b.add(vm.rbox(0.22, 0.12, 0.025, 0.3), "paint2+ink", torso, at="torso", local=k.facing(p, n))
    for x in (-0.08, 0.08):
        b.add(vm.rbox(0.03, 0.04, 0.02, 0.3), STEEL, torso, at="torso", local=k.facing(p, n) @ tr(x, 0, 0.018))
    # Team belt with ore pouches.
    b.add(vm.band(0.13, 0.19, 0.18, 0.13, 2.8, 0.03, 28), "team", waist, at="torso")
    for a in (-55, -20, 20, 140, 180):
        ang = math.radians(a)
        b.add(vm.rbox(0.07, 0.08, 0.05, 0.35), DARK + "+ink", waist, at="torso",
              local=tr(0.19 * math.sin(ang), 0.12, 0.14 * math.cos(ang)) @ rot(y=a))
    # Air tank.
    b.add(vm.cylinder(0.075, 0.075, 0.38, 16, 0.03), "paint2+ink", torso, at="torso", local=tr(0, 0.28, -0.19))
    for y in (0.36, 0.56):
        b.add(vm.band(y, y + 0.025, 0.079, 0.079, 2.0, 0.012), DARK, torso, at="torso", local=tr(0, 0, -0.19))
    hose = [(0.0, 0.66, -0.19), (-0.06, 0.74, -0.12), (-0.1, 0.8, -0.02)]
    b.add(vm.tube(hose, 0.016, 8), DARK, torso, at="torso")

    # --- arms: suit sleeves, lilac shoulder caps and forearm bands, gloves.
    for side, name, hand in ((1.0, "arm_l", "hand_l"), (-1.0, "arm_r", "hand_r")):
        upper, fore, er = k.arm(b, name, 0.62, 0.09, sleeve="hull+ink", elbow=0.48, bulk=1.35, end=0.84, rigid=True)
        b.add(vm.loft([(0.07, 0.085, 0.085, 2.4), (0.02, 0.095, 0.09, 2.4), (-0.08, 0.085, 0.082, 2.4)], 16,
                      cap0=0.5, cap1=None), "paint2+ink", upper, at=name)
        b.add(vm.ellipsoid(0.065, 0.06, 0.065, 12, 6), DARK, er, at=name, local=tr(0, -0.3, -0.01))
        b.add(vm.band(-0.52, -0.42, 0.068, 0.068, 2.4, 0.02), "paint2", fore, at=name)
        k.glove(b, name, hand, fore, side, role=DARK + "+ink", size=1.05)

    # --- head: round helmet, violet visor, brow lamp, side vents.
    b.add(vm.ellipsoid(0.175, 0.178, 0.175, 28, 16), "hull+ink", head, at="head")
    b.add(vm.sphere_patch(0.183, -68, 68, -38, 22, 22, 10, center=(0, 0.0, 0.0)), "rgb:7B5FC4", head, at="head", ao=False)
    rim = []
    for kk in range(41):
        a = 2.0 * math.pi * kk / 40
        yaw = math.radians(70 * math.cos(a))
        pitch = math.radians(-8 + 31 * math.sin(a))
        r = 0.186
        rim.append((r * math.cos(pitch) * math.sin(yaw), r * math.sin(pitch), r * math.cos(pitch) * math.cos(yaw)))
    b.add(vm.tube(rim, 0.014, 8), DARK, head, at="head")
    b.add(vm.sphere_patch(0.186, -40, -14, 4, 14, 6, 2), "rgb:E8DEFF", head, at="head", ao=False)
    b.add(vm.band(0.07, 0.1, 0.176, 0.176, 2.0, 0.012), DARK, head, at="head", local=rot(x=-10))
    k.lamp(b, DARK, "core", head, "head", tr(0, 0.13, 0.115) @ rot(x=-40), r=0.03, depth=0.035)
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.05, 0.05, 0.03, 14, 0.006), DARK + "+ink", head, at="head", local=tr(0.172 * sx, -0.02, 0) @ rot(z=90 * sx))
        for kk in range(3):
            b.add(vm.rbox(0.008, 0.06, 0.01, 0.3), STEEL, head, at="head",
                  local=tr(0.2 * sx, -0.02, -0.02 + kk * 0.02) @ rot(z=90 * sx) @ rot(z=90))
    b.add(vm.band(-0.19, -0.14, 0.12, 0.12, 2.0, 0.025), DARK + "+ink", head, at="head")

    # --- the rifle (its space: barrel along +Z).
    b.add(vm.cylinder(0.034, 0.034, 1.25, 16, 0.006), STEEL + "+ink", gun, at="_gun", local=tr(0, 0, 0.2) @ rot(x=90))
    # Heat shroud with cut slots, over the near half of the barrel.
    b.add(vm.cylinder(0.05, 0.05, 0.5, 6, 0.008, n=2.0), "hull+ink", gun, at="_gun", local=tr(0, 0.0, 0.28) @ rot(x=90))
    for i in range(4):
        b.add(vm.rbox(0.105, 0.02, 0.06, 0.3), DARK, gun, at="_gun", local=tr(0, 0.0, 0.36 + i * 0.1))
    # Team stripe down the barrel shroud.
    b.add(vm.rbox(0.018, 0.018, 0.5, 0.3), "team", gun, at="_gun", local=tr(0.045, 0.03, 0.53))
    # Receiver, scope, magazine, grip, stock.
    b.add(vm.rbox(0.12, 0.15, 0.42, 0.2), "paint2+ink", gun, at="_gun", local=tr(0, -0.02, -0.1))
    b.add(vm.rbox(0.13, 0.03, 0.3, 0.3), DARK, gun, at="_gun", local=tr(0, 0.06, -0.08))
    b.add(vm.cylinder(0.042, 0.042, 0.3, 14, 0.008), DARK + "+ink", gun, at="_gun", local=tr(0, 0.13, -0.23) @ rot(x=90))
    for z in (-0.24, 0.08):
        b.add(vm.cylinder(0.05, 0.05, 0.03, 14, 0.006), DARK, gun, at="_gun", local=tr(0, 0.13, z) @ rot(x=90))
        b.add(vm.rbox(0.03, 0.06, 0.03, 0.3), DARK, gun, at="_gun", local=tr(0, 0.09, z + 0.015))
    b.add(vm.cylinder(0.034, 0.034, 0.01, 14, 0.003), "tint", gun, at="_gun", local=tr(0, 0.13, 0.081) @ rot(x=90), ao=False)
    b.add(vm.rbox(0.07, 0.22, 0.11, 0.3), DARK + "+ink", gun, at="_gun", local=tr(0, -0.17, 0.08) @ rot(x=10))
    b.add(vm.rbox(0.055, 0.15, 0.06, 0.35), DARK, gun, at="_gun", local=tr(0, -0.14, -0.2) @ rot(x=-15))
    stock = [(-0.3, 0.1, 0.0), (-0.3, -0.06, 0.0), (-0.62, -0.14, 0.0), (-0.66, -0.14, 0.0), (-0.66, 0.08, 0.0)]
    b.add(vm.slab([(z, y) for z, y, _ in stock], 0.08, 0.02), "hull+ink", gun, at="_gun", local=rot(y=-90))
    b.add(vm.rbox(0.09, 0.24, 0.05, 0.35), DARK, gun, at="_gun", local=tr(0, -0.03, -0.66))
    # Muzzle brake and the crystal round.
    b.add(vm.rbox(0.15, 0.13, 0.16, 0.25), "hull+ink", gun, at="_gun", local=tr(0, 0, 1.45))
    for z in (1.41, 1.49):
        b.add(vm.rbox(0.16, 0.03, 0.025, 0.3), DARK, gun, at="_gun", local=tr(0, 0, z))
    gem = vm.merge(vm.cylinder(0.065, 0.0, 0.1, 6), vm.moved(vm.cylinder(0.065, 0.0, 0.06, 6), rot(x=180)))
    b.add(gem, "var:_crystal_mat", crystal, at="_gun", local=tr(0, 0, 1.6) @ rot(x=90) @ rot(y=30), ao=False)
