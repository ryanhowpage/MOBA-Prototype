"""Bloom, Enchanter (own palette: linen robe, terracotta work coat, walnut
leather, pink blossoms): a hooded gardener in a respirator.

A terracotta work coat with a knee-length skirt that swings with the legs,
a linen apron with a pocket, lapels and a walnut strap across the chest;
the team belt with four glowing seed cartridges; a deep pointed hood over a
linen face wrap and a walnut respirator with two glowing filter cans;
coat sleeves with rolled linen cuffs and leather gloves; linen trousers and
walnut boots. On the back, the greenhouse: a walnut planter base with brass
ribs arching over the glass dome (kept), and real plants inside, leafy
stems that grow, sway and wilt, two of them with pink blossoms.
"""

import math

import vm
from vm import Vector, rot, smoothstep, tr
from voyagers import kestrel_kit as kk

HIP = 0.85
LEAF = "var:_plant_mat"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    dome = b.bone("_dome")
    # The glass dome and the drifting spores stay as they are (see-through
    # glow, the model animates them).
    kk.keep_paths(b, "0/2/17/1", "1/0", "2/0", "3/0", "4/0")

    # --- legs: linen trousers, walnut boots.
    lg = kk.legs(b, HIP, 0.15, role="hull+ink", boot="trim+ink", bulk=1.0, boot_top=0.3)
    thigh_l, shin_l, _ = lg["leg_l"]
    thigh_r, shin_r, _ = lg["leg_r"]
    for name in ("leg_l", "leg_r"):
        b.add(vm.band(-0.6, -0.56, 0.072, 0.074, 2.4, 0.012), "trim", lg[name][2], at=name)

    # --- the coat: rides the torso above the waist; the skirt follows the
    # hips and, lower, the legs (left half the left leg).
    def coat_rule(co):
        y = co[1]
        up = smoothstep(0.1, 0.3, y)
        low = 1.0 - up
        legs = smoothstep(0.0, -0.4, y) * 0.5
        s_l = smoothstep(-0.3, 0.3, co[0])
        return {torso: up, hips: low * (1.0 - legs), thigh_l: low * legs * s_l, thigh_r: low * legs * (1.0 - s_l)}
    rings = [(0.74, 0.17, 0.12, 2.6), (0.66, 0.235, 0.16, 3.0), (0.48, 0.23, 0.16, 3.0), (0.32, 0.215, 0.15, 3.0),
             (0.2, 0.22, 0.155, 3.0), (0.0, 0.255, 0.18, 3.0), (-0.22, 0.29, 0.21, 2.8), (-0.44, 0.325, 0.235, 2.6)]
    b.add(vm.loft(rings, 32, cap0=0.25, cap1=None), "paint2+ink", coat_rule, at="torso")
    b.add(vm.band(-0.455, -0.41, 0.33, 0.24, 2.6, 0.02), "trim", coat_rule, at="torso")
    # Linen shirt front showing between the lapels.
    b.add(vm.loft([(0.72, 0.07, 0.03, 2.4, 0.0, 0.135), (0.5, 0.09, 0.035, 2.4, 0.0, 0.15), (0.32, 0.08, 0.03, 2.4, 0.0, 0.14)],
                  14, cap0=0.3, cap1=0.3), "hull", torso, at="torso")
    for sx in (-1.0, 1.0):
        kk.strap(b, rings, (0.1 * sx, 0.72), (0.06 * sx, 0.36), "trim", torso, "torso", width=0.035, thick=0.012, steps=8)
    # Linen apron from the belt down past the coat hem, a pocket on it.
    pts, nrm = [], []
    for k in range(12):
        y = vm.lerp(0.3, -0.5, k / 11.0)
        rx, rz, n = kk.section_at(rings, y)
        p, nn = kk.on_section(rx, rz, n, 0.0, y, lift=0.014)
        pts.append(p)
        nrm.append(nn)
    widths = [vm.lerp(0.22, 0.3, k / 11.0) for k in range(12)]
    b.add(vm.ribbon(pts, nrm, 0.26, 0.014, widths), "hull+ink", coat_rule, at="torso")
    p, nn = kk.on_section(*kk.section_at(rings, -0.12), 0.0, -0.12, lift=0.03)
    b.add(vm.rbox(0.14, 0.1, 0.02, 0.3), "hull", coat_rule, at="torso", local=tr(*p) @ kk.facing(nn))
    b.add(vm.rbox(0.14, 0.02, 0.024, 0.3), "trim", coat_rule, at="torso", local=tr(*(p + Vector((0, 0.05, 0)))) @ kk.facing(nn))
    # Leather strap across the chest (to the dome's harness).
    # (Lifted where it crosses the shirt front so it lies over it, not under.)
    over_shirt = (lambda x, y: 0.008 + 0.03 * smoothstep(0.14, 0.07, abs(x)))
    kk.strap(b, rings, (0.17, 0.68), (-0.16, 0.34), "trim", torso, "torso", width=0.05, thick=0.016, lift=over_shirt)
    kk.strap(b, rings, (-0.15, 0.68), (-0.15, 0.36), "trim", torso, "torso", width=0.04, thick=0.014)
    # Team belt with seed cartridges.
    b.add(vm.band(0.27, 0.33, 0.232, 0.164, 3.0, 0.03), "team", vm.split(torso, hips, 0.25, 0.1), at="torso")
    for i in range(4):
        x = -0.15 + i * 0.1
        p, nn = kk.on_section(*kk.section_at(rings, 0.22), x, 0.22, lift=0.026)
        b.add(vm.cylinder(0.024, 0.024, 0.1, 12, 0.006), "tint", torso, at="torso", local=tr(*p) @ tr(0, -0.05, 0), ao=False)
        b.add(vm.cylinder(0.028, 0.028, 0.02, 12, 0.004), "trim", torso, at="torso", local=tr(*p) @ tr(0, 0.04, 0))

    # --- arms: coat sleeves, rolled linen cuffs, leather gloves.
    def shoulder(b, name, side, upper):
        b.add(vm.sphere_patch(0.075, -180, 180, 0, 90, 18, 5, ry=0.05, rz=0.08), "paint2+ink", upper, at=name)
    arms = kk.sleeves(b, 0.58, 0.11, role="paint2+ink", bulk=1.35, shoulder=shoulder)
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        up, fore, el, side = arms[name]
        b.add(vm.torus(0.068, 0.022, 20, 8), "hull+ink", fore, at=name, local=tr(0, -0.47, 0))
        kk.glove(b, name, hand, fore, side, role="trim+ink", size=0.95)

    # --- head: linen face wrap, a deep pointed hood, the respirator.
    b.add(vm.ellipsoid(0.15, 0.16, 0.15, 22, 12), "hull+ink", head, at="head")
    hood = [(-0.13, 0.17, 0.17, 2.4, 0.0, -0.035), (-0.02, 0.2, 0.2, 2.4, 0.0, -0.03), (0.1, 0.19, 0.19, 2.4, 0.0, -0.04),
            (0.2, 0.13, 0.14, 2.4, 0.0, -0.07), (0.3, 0.05, 0.06, 2.2, 0.0, -0.12), (0.36, 0.012, 0.012, 2.0, 0.0, -0.15)]
    hb = vm.loft(hood, 26, cap0=None, cap1=0.5)
    # Open the face: push the front of the lower hood back so the face shows.
    def open_face(co):
        if co.z > 0.04 and co.y < 0.12:
            t = smoothstep(0.12, 0.02, co.y) * smoothstep(0.04, 0.12, co.z) * (1.0 - smoothstep(0.08, 0.16, abs(co.x)))
            co.z -= 0.09 * t
        return co
    b.add(vm.deform(hb, open_face), "paint2+ink", head, at="head", local=tr(0, 0.02, 0) @ rot(x=-8))
    b.add(vm.torus(0.165, 0.02, 28, 8, 0.8), "trim", head, at="head", local=tr(0, -0.1, 0.0) @ rot(x=18))
    # Respirator: a walnut muzzle, two glowing filter cans facing forward.
    b.add(vm.loft([(-0.13, 0.065, 0.05, 2.6, 0.0, 0.13), (-0.08, 0.09, 0.07, 2.8, 0.0, 0.135), (-0.01, 0.08, 0.06, 2.6, 0.0, 0.12)],
                  18, cap0=0.4, cap1=0.4), "trim+ink", head, at="head")
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.05, 0.05, 0.04, 16, 0.008), "trim", head, at="head", local=tr(0.09 * sx, -0.08, 0.17) @ rot(x=90))
        b.add(vm.cylinder(0.04, 0.04, 0.02, 16, 0.005), "var:_filter_mat", head, at="head",
              local=tr(0.09 * sx, -0.08, 0.205) @ rot(x=90), ao=False)
    # Goggles under the hood.
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.035, 0.035, 0.03, 14, 0.006), "trim", head, at="head", local=tr(0.055 * sx, 0.025, 0.125) @ rot(x=80))
        b.add(vm.cylinder(0.026, 0.026, 0.012, 14, 0.003), "rgb:BFE3C8", head, at="head",
              local=tr(0.055 * sx, 0.026, 0.152) @ rot(x=80), ao=False)

    # --- the greenhouse on the back: planter base, brass ribs, harness.
    base = [(-0.3, 0.27, 0.27, 2.0), (-0.27, 0.31, 0.31, 2.0), (-0.21, 0.31, 0.31, 2.0), (-0.19, 0.3, 0.3, 2.0)]
    b.add(vm.loft(base, 32, cap0=0.0, cap1=0.0), "trim+ink", dome, at="_dome")
    b.add(vm.band(-0.235, -0.215, 0.315, 0.315, 2.0, 0.012, segs=32), "accent", dome, at="_dome")
    b.add(vm.loft([(-0.215, 0.27, 0.27, 2.0), (-0.2, 0.27, 0.27, 2.0)], 32, cap0=0.0, cap1=0.0), "rgb:4A3424", dome, at="_dome")
    for k in range(4):
        arc = []
        for i in range(17):
            t = math.radians(vm.lerp(-90, 90, i / 16.0))
            arc.append((0.308 * math.sin(t), 0.348 * math.cos(t) - 0.0, 0.0))
        arc = [(-0.31, -0.2, 0.0)] + arc + [(0.31, -0.2, 0.0)]
        b.add(vm.tube(arc, 0.011, 6), "accent", dome, at="_dome", local=rot(y=45 * k))
    b.add(vm.ellipsoid(0.03, 0.025, 0.03, 10, 6), "accent", dome, at="_dome", local=tr(0, 0.35, 0))
    # Shoulder harness from the planter to the chest strap.
    for sx in (-1.0, 1.0):
        b.add(vm.tube([(0.14 * sx, 0.42, -0.2), (0.16 * sx, 0.68, -0.13), (0.15 * sx, 0.75, 0.02), (0.13 * sx, 0.68, 0.13)],
                      0.016, 8), "trim", torso, at="torso")

    # --- plants: leafy stems that grow and sway on their own nodes.
    for i in range(4):
        name = "_plants[%d]" % i
        pb = b.bone(name)
        h = 0.26 + i * 0.04 + 0.02
        stem = [(0.0, 0.0, 0.0), (0.01 * (-1) ** i, h * 0.5, 0.0), (0.0, h, 0.01)]
        b.add(vm.tube(stem, 0.012, 6, radii=[0.016, 0.012, 0.008]), LEAF, pb, at=name, ao=False)
        for j in range(3):
            y = h * (0.3 + j * 0.25)
            a = 120 * j + 40 * i
            leaf = vm.slab([(0.0, 0.0), (0.035, 0.03), (0.07, 0.03), (0.1, 0.0), (0.07, -0.025), (0.035, -0.025)],
                           0.008, 0.003)
            b.add(vm.deform(leaf, lambda co: co + Vector((0, 0, -1.6 * co.x * co.x))), LEAF, pb, at=name,
                  local=tr(0, y, 0) @ rot(y=a) @ rot(z=30), ao=False)
        if i % 2 == 0:
            # A pink blossom: petals round a glowing heart.
            top = tr(0, h + 0.02, 0.01)
            for k in range(5):
                petal = vm.ellipsoid(0.042, 0.012, 0.026, 10, 6)
                b.add(petal, "accent", pb, at=name, local=top @ rot(y=72 * k) @ tr(0, 0, 0.032) @ rot(x=-25), ao=False)
            b.add(vm.ellipsoid(0.022, 0.022, 0.022, 8, 6), "tint", pb, at=name, local=top @ tr(0, 0.008, 0), ao=False)
