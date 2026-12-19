"""Chorus, Enchanter (The Lattice): a floating comms mast.

A teardrop hover pod with the team band at its waist, three fins, little
thruster nozzles and a soft hover glow under it; a telescoping mast in two
sections with collars, three glowing coils and cables wound round it; the
top stalk stretches as the crown shoots up. The crown: the glowing node in
a three-arc cage over a collar, and three parabolic dishes on hinge arms,
each with a glowing rim, ribs on the back and a feed horn.
"""

import math

import vm
from vm import Vector, rot, smoothstep, tr


def bowl(profile, segs=24, up=True):
    """An open dish surface spun from (radius, y) points round Y, its faces
    turned to look up (the dish's inside) or down."""
    bm = vm.loft([(y, r, r, 2.0) for r, y in profile], segs, cap0=None, cap1=None)
    want = 1.0 if up else -1.0
    score = sum(f.normal.y for f in bm.faces)
    if score * want < 0.0:
        vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)
    for f in bm.faces:
        f.normal_update()
    return bm


def build(b: vm.Build):
    mast = b.bone("_mast")
    crown = b.bone("_crown")
    for p in ("0", "_rings[0]", "_rings[1]", "_rings[2]"):
        b.keep_part(p)

    # --- hover pod (mast space: the pod's center is the mast's origin).
    pod = [(0.0, -0.215), (0.07, -0.2), (0.15, -0.145), (0.215, -0.065), (0.245, 0.01), (0.235, 0.07),
           (0.19, 0.13), (0.12, 0.175), (0.075, 0.19)]
    b.add(vm.loft([(y, r, r, 2.0) for r, y in pod], 32, cap0=0.0, cap1=0.0), "hull+ink", mast, at="_mast")
    b.add(vm.band(-0.02, 0.035, 0.25, 0.25, 2.0, 0.03, segs=40), "team", mast, at="_mast")
    b.add(vm.band(0.075, 0.095, 0.236, 0.236, 2.0, 0.015, segs=40), "accent", mast, at="_mast")
    # Hover glow under the pod and four nozzles round it.
    b.add(vm.ellipsoid(0.065, 0.02, 0.065, 16, 6), "tint", mast, at="_mast", local=tr(0, -0.21, 0), ao=False)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        p = Vector((0.15 * math.sin(a), -0.12, 0.15 * math.cos(a)))
        b.add(vm.cylinder(0.026, 0.034, 0.035, 12, 0.006), "trim", mast, at="_mast",
              local=tr(*p) @ rot(y=math.degrees(a)) @ rot(x=150))
    # Three fins between the dishes.
    for k in range(3):
        a = 60 + 120 * k
        fin = vm.slab([(0.0, 0.08), (0.07, 0.05), (0.11, -0.04), (0.08, -0.09), (0.0, -0.08)], 0.022, 0.007)
        b.add(fin, "trim+ink", mast, at="_mast", local=rot(y=a) @ tr(0.0, 0.0, 0.2) @ rot(y=-90))

    # --- mast: two sections with collars, coils and wound cables.
    lower = [(0.15, 0.08, 0.08, 2.0), (0.3, 0.07, 0.07, 2.0), (0.78, 0.062, 0.062, 2.0)]
    b.add(vm.loft(lower, 18, cap0=None, cap1=0.0), "hull+ink", mast, at="_mast")
    upper = [(0.76, 0.046, 0.046, 2.0), (1.0, 0.044, 0.044, 2.0), (1.25, 0.042, 0.042, 2.0)]
    b.add(vm.loft(upper, 16, cap0=None, cap1=None), "hull", mast, at="_mast")
    for y, r in ((0.15, 0.095), (0.3, 0.082), (0.76, 0.072), (1.25, 0.056)):
        b.add(vm.band(y - 0.02, y + 0.02, r, r, 2.0, 0.025), "trim+ink", mast, at="_mast")
    for y in (0.4, 0.7, 1.0):
        r = 0.075 if y < 0.76 else 0.06
        b.add(vm.torus(r, 0.016, 24, 8), "tint", mast, at="_mast", local=tr(0, y, 0), ao=False)
    # Top stalk: rides the crown at its top, so it stretches when the crown
    # shoots up its mast.
    stalk = [(1.24, 0.034, 0.034, 2.0), (1.32, 0.033, 0.033, 2.0), (1.4, 0.032, 0.032, 2.0), (1.46, 0.032, 0.032, 2.0)]
    stretch = (lambda co: {mast: 1.0 - smoothstep(1.26, 1.4, co[1]), crown: smoothstep(1.26, 1.4, co[1])})
    b.add(vm.loft(stalk, 12, cap0=None, cap1=None), "trim", stretch, at="_mast")
    for k, phase in enumerate((0.0, math.pi)):
        coil = []
        for i in range(40):
            t = i / 39.0
            y = vm.lerp(0.2, 0.72, t)
            a = phase + t * 2.0 * math.pi * 1.5
            coil.append((0.072 * math.sin(a), y, 0.072 * math.cos(a)))
        b.add(vm.tube(coil, 0.011, 6), "rgb:1C2523", mast, at="_mast")

    # --- crown: node in a cage over a collar.
    b.add(vm.cylinder(0.05, 0.075, 0.06, 18, 0.01), "trim+ink", crown, at="_crown", local=tr(0, -0.13, 0))
    b.add(vm.ellipsoid(0.1, 0.1, 0.1, 20, 12), "var:_node_mat", crown, at="_crown", ao=False)
    for k in range(3):
        a = 120 * k
        arc = []
        for i in range(13):
            t = math.radians(vm.lerp(-60, 75, i / 12.0))
            arc.append((0.0, 0.135 * math.sin(t), 0.135 * math.cos(t)))
        b.add(vm.tube(arc, 0.011, 6), "trim", crown, at="_crown", local=rot(y=a))
    b.add(vm.ellipsoid(0.028, 0.028, 0.028, 10, 6), "accent", crown, at="_crown", local=tr(0, 0.135, 0))

    # --- dishes on hinge arms, one per petal (they tilt open and shut).
    for k in range(3):
        name = "_petals[%d]" % k
        petal = b.bone(name)
        place = tr(0, 0.12, 0.24) @ rot(x=40)
        prof = [(0.03, 0.0), (0.09, 0.006), (0.15, 0.02), (0.21, 0.042), (0.255, 0.066)]
        # Back shell (thick, painted) and the lighter inside face.
        back = vm.loft([(y - 0.012, r + 0.004, r + 0.004, 2.0) for r, y in prof], 28, cap0=0.0, cap1=None)
        b.add(back, "hull+ink", petal, at=name, local=place)
        b.add(bowl([(r - 0.004, y + 0.002) for r, y in prof], 28, up=True), "accent", petal, at=name, local=place)
        b.add(vm.torus(0.258, 0.012, 32, 6), "tint", petal, at=name, local=place @ tr(0, 0.062, 0), ao=False)
        for j in range(3):
            rib = [(0.0, -0.014, 0.03), (0.0, -0.008, 0.12), (0.0, 0.012, 0.2), (0.0, 0.042, 0.25)]
            b.add(vm.tube(rib, 0.009, 6), "trim", petal, at=name, local=place @ rot(y=120 * j + 60))
        # Feed horn on three thin legs over the dish center.
        b.add(vm.cylinder(0.022, 0.03, 0.05, 12, 0.006), "trim", petal, at=name, local=place @ tr(0, 0.1, 0))
        b.add(vm.ellipsoid(0.02, 0.012, 0.02, 10, 6), "tint", petal, at=name, local=place @ tr(0, 0.155, 0), ao=False)
        for j in range(3):
            a = math.radians(120 * j)
            b.add(vm.tube([(0.13 * math.sin(a), 0.03, 0.13 * math.cos(a)), (0.02 * math.sin(a), 0.11, 0.02 * math.cos(a))],
                          0.006, 5), "trim", petal, at=name, local=place)
        # Hinge arm from the crown collar out to the dish back.
        b.add(vm.tube([(0.0, -0.09, 0.07), (0.0, -0.03, 0.15), (0.0, 0.05, 0.2)], 0.016, 8), "trim+ink",
              petal, at=name)
