"""Corona, Mage (Kestrel): a hooded lamplighter in a long flared coat.

A deep hood with a shadowed face and a narrow gold visor; a dark capelet
over the shoulders with a gold edge; a long coat that flares to a wide hem
(the hem glows), seams and a row of clasps down the front and a sun badge
on the chest; the team belt; bell sleeves with dark cuffs and gloves. In
the right hand the lantern: a hexagonal frame with top and bottom caps,
corner posts, a bail handle up to the hand, the tiny sun inside and its
solar arcs.
"""

import math

import vm
from vm import Vector, rot, smoothstep, tr
from voyagers import kestrel_kit as kk

HIP = 0.95
SHADOW = "rgb:15131C"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    coat = b.bone("_coat")
    lantern = b.bone("_lantern")
    sun = b.bone("_sun")
    arcs = b.bone("_arcs")

    # --- legs (mostly under the coat): dark trousers and boots.
    kk.legs(b, HIP, 0.15, role="trim+ink", boot="trim+ink", bulk=1.0, boot_top=0.3)

    # --- coat skirt: rides the coat node (it flares and swings with it).
    # In the coat's space: top at +0.475, hem at -0.475.
    skirt = [(0.5, 0.2, 0.17, 2.4), (0.36, 0.25, 0.22, 2.4), (0.1, 0.33, 0.31, 2.3), (-0.2, 0.41, 0.4, 2.2),
             (-0.45, 0.475, 0.465, 2.1), (-0.475, 0.48, 0.47, 2.1)]
    b.add(vm.loft(skirt, 40, cap0=None, cap1=None), "hull+ink", coat, at="_coat")
    # Inner lining so the open hem never shows a hole.
    lining = [(-0.47, 0.47, 0.46, 2.1), (-0.3, 0.42, 0.41, 2.2), (0.2, 0.25, 0.22, 2.3)]
    lb = vm.loft(lining, 40, cap0=None, cap1=0.0)
    vm.bmesh.ops.reverse_faces(lb, faces=lb.faces)
    b.add(lb, SHADOW, coat, at="_coat", ao=False)
    # Glowing hem and seams with clasps down the front.
    b.add(vm.torus(0.475, 0.022, 48, 8, 1.0), "tint", coat, at="_coat", local=tr(0, -0.46, 0) @ vm.scl(1.0, 1.0, 0.98),
          ao=False)
    for a in (-38, 38, 145, -145):
        pts, nrm = [], []
        for k in range(9):
            y = vm.lerp(0.44, -0.44, k / 8.0)
            rx, rz, n = kk.section_at(skirt, y)
            ang = math.radians(a)
            p = Vector((rx * math.sin(ang), y, rz * math.cos(ang)))
            nn = Vector((math.sin(ang), 0.1, math.cos(ang))).normalized()
            pts.append(p + nn * 0.004)
            nrm.append(nn)
        b.add(vm.ribbon(pts, nrm, 0.018, 0.008), "trim", coat, at="_coat")

    # --- torso: fitted coat body.
    rings = [(0.08, 0.17, 0.12, 2.8), (0.2, 0.17, 0.12, 2.8), (0.38, 0.19, 0.13, 3.0), (0.56, 0.2, 0.135, 3.0),
             (0.66, 0.18, 0.125, 2.8), (0.72, 0.12, 0.09, 2.4)]
    body = vm.split(torso, hips, 0.1, 0.14)
    b.add(vm.loft(rings, 28, cap0=0.3, cap1=0.3), "hull+ink", body, at="torso")
    kk.strap(b, rings, (0.0, 0.62), (0.0, 0.08), "trim", body, "torso", width=0.022, thick=0.008, lift=0.003)
    for y in (0.24, 0.4, 0.5):
        kk.plate(b, rings, 0.0, y, 0.05, 0.018, "accent", body, "torso", depth=0.012)
    # Sun badge on the chest.
    p, nn = kk.on_section(*kk.section_at(rings, 0.48), -0.1, 0.48, lift=0.01)
    b.add(vm.cylinder(0.032, 0.032, 0.012, 14, 0.003), "tint", torso, at="torso", local=tr(*p) @ kk.facing(nn) @ rot(x=90),
          ao=False)
    for k in range(8):
        b.add(vm.rbox(0.008, 0.024, 0.008, 0.3), "accent", torso, at="torso",
              local=tr(*p) @ kk.facing(nn) @ rot(z=45 * k) @ tr(0, 0.048, 0))
    # Team belt.
    b.add(vm.band(0.27, 0.33, 0.188, 0.135, 3.0, 0.024), "team", body, at="torso")
    # Capelet over the shoulders, gold edge.
    cape = [(0.75, 0.12, 0.1, 2.4), (0.7, 0.23, 0.165, 2.6), (0.63, 0.275, 0.185, 2.6), (0.56, 0.285, 0.19, 2.6)]
    b.add(vm.loft(cape, 32, cap0=0.2, cap1=None), "hull+ink", torso, at="torso")
    b.add(vm.band(0.545, 0.575, 0.29, 0.195, 2.6, 0.014, segs=32), "trim", torso, at="torso")
    # High collar (the old trim collar).
    b.add(vm.loft([(0.7, 0.11, 0.1, 2.2), (0.8, 0.135, 0.12, 2.2), (0.84, 0.14, 0.125, 2.2)], 24, cap0=None, cap1=None),
          "trim+ink", torso, at="torso")

    # --- arms: bell sleeves, dark cuffs, gloves.
    arms = kk.sleeves(b, 0.6, 0.11, role="hull+ink", bulk=1.25)
    for name, hand in (("arm_l", "hand_l"), ("arm_r", "hand_r")):
        up, fore, el, side = arms[name]
        bell = [(-0.36, 0.07, 0.07, 2.2), (-0.46, 0.085, 0.085, 2.2), (-0.54, 0.105, 0.1, 2.2)]
        b.add(vm.loft(bell, 18, cap0=None, cap1=None), "hull+ink", fore, at=name)
        b.add(vm.band(-0.56, -0.52, 0.108, 0.103, 2.2, 0.014), "trim", fore, at=name)
        kk.glove(b, name, hand, fore, side, role="trim+ink", size=0.92)

    # --- head: shadowed face, gold visor, deep hood with a soft point.
    b.add(vm.ellipsoid(0.12, 0.135, 0.11, 22, 12), SHADOW, head, at="head", local=tr(0, 0, -0.02), ao=False)
    b.add(vm.sphere_patch(0.12, -42, 42, -3, 4, 14, 2, rz=0.112, center=(0, 0.0, -0.02)), "core", head, at="head", ao=False)
    hood = [(-0.14, 0.16, 0.165, 2.4, 0.0, -0.02), (-0.02, 0.185, 0.19, 2.4, 0.0, -0.03), (0.1, 0.175, 0.18, 2.4, 0.0, -0.04),
            (0.2, 0.12, 0.13, 2.4, 0.0, -0.07), (0.27, 0.05, 0.06, 2.2, 0.0, -0.11), (0.3, 0.015, 0.015, 2.0, 0.0, -0.13)]
    hb = vm.loft(hood, 26, cap0=None, cap1=0.5)

    def open_face(co):
        if co.z > 0.02 and co.y < 0.13:
            t = smoothstep(0.13, 0.04, co.y) * smoothstep(0.02, 0.1, co.z) * (1.0 - smoothstep(0.07, 0.15, abs(co.x)))
            co.z -= 0.13 * t
        return co
    b.add(vm.deform(hb, open_face), "hull+ink", head, at="head", local=tr(0, 0.03, -0.01) @ rot(x=-8))
    b.add(vm.torus(0.17, 0.014, 28, 6, 1.0), "accent", head, at="head", local=tr(0, -0.1, 0.0) @ rot(x=20))

    # --- the lantern (its own space: caps at +-0.15, posts between).
    for y in (0.15, -0.15):
        b.add(vm.cylinder(0.15, 0.15, 0.035, 12, 0.008), "trim+ink", lantern, at="_lantern", local=tr(0, y - 0.0175, 0))
        b.add(vm.band(-0.01, 0.01, 0.155, 0.155, 2.0, 0.008, segs=24), "accent", lantern, at="_lantern", local=tr(0, y, 0))
    b.add(vm.cylinder(0.09, 0.03, 0.06, 14, 0.006), "trim", lantern, at="_lantern", local=tr(0, 0.165, 0))
    b.add(vm.cylinder(0.04, 0.09, 0.04, 14, 0.006), "trim", lantern, at="_lantern", local=tr(0, -0.2, 0))
    for k in range(6):
        a = math.radians(60 * k + 30)
        b.add(vm.cylinder(0.014, 0.014, 0.28, 8, 0.003), "trim", lantern, at="_lantern",
              local=tr(0.13 * math.sin(a), -0.14, 0.13 * math.cos(a)))
    # Ring handle on the top cap.
    b.add(vm.torus(0.045, 0.01, 18, 6), "accent", lantern, at="_lantern", local=tr(0, 0.245, 0) @ rot(x=90))
    # The sun and its arcs.
    b.add(vm.ellipsoid(0.08, 0.08, 0.08, 18, 10), "var:_sun_mat", sun, at="_sun", ao=False)
    for i in range(2):
        b.add(vm.torus(0.18, 0.012, 32, 6, 1.0), "tint", arcs, at="_arcs",
              local=rot(x=60 * i + 30, y=40 * i) @ vm.scl(1, 0.5, 1), ao=False)
