"""Coupler, Engage (Halcyon): an armored freight-tug mech.

A broad, blocky olive hull with riveted seams and rust streaks under a
tilted chest plate with a hazard stripe, the team band at the shoulders and
a fat black rubber fender ring round the waist; a squat wheelhouse cab for a
head with a roof overhang, the lime window strip, a headlamp in a steel
housing and a roof beacon; an engine box and a smokestack with its glowing
lip on the back; heavy shoulder blocks, rusted forearms with the buffer
plates, and coupling claws (knuckle, fixed upper jaw, hinged lower jaw, lime
lit edges); chains looped over both shoulders and hanging from each claw;
thick legs with knee guards on wide rubber track feet with steel cleats.
"""

import vm
from vm import Vector, rot, tr
from voyagers import h1kit as k

RUST = "rgb:6B3618"
STEEL = "rgb:787B80+metal"
RUBBER = "rgb:1A1A1A+ink"
STRIPE = "rgb:DCC738"
GLOW = "var:_glow_mat"
CLAWS = {"arm_l": "0/2/4/5", "arm_r": "0/2/3/5"}


def chain(b, bone, at, a, c, n, lit_last=False):
    """`n` alternating links from a to c in node `at`'s space."""
    a, c = Vector(a), Vector(c)
    d = (c - a)
    step = d.length / n
    q = d.normalized().to_track_quat('Y', 'Z').to_matrix().to_4x4()
    for i in range(n):
        p = a + d * ((i + 0.5) / n)
        link = vm.torus(step * 0.42, 0.016, 14, 6)
        vm.moved(link, vm.scl(0.62, 1.0, 1.0))
        role = GLOW if (lit_last and i == n - 1) or (not lit_last and i % 3 == 1) else STEEL
        spin = rot(y=90 * (i % 2))
        b.add(link, role, bone, at=at, local=tr(*p) @ vm.Matrix(q) @ spin @ rot(x=90) @ rot(z=90), ao=role != GLOW)


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")
    waist = vm.split(torso, hips, 0.12, 0.14)

    # --- legs: thick hull thighs, rust knee guards, track feet.
    for name in ("leg_l", "leg_r"):
        thigh, shin = b.leg(name, -0.42, -0.68)
        knee = vm.split(thigh, shin, -0.42, 0.14)
        b.add(vm.loft([(0.05, 0.14, 0.15, 3.2), (-0.2, 0.15, 0.155, 3.4), (-0.42, 0.125, 0.13, 3.2),
                       (-0.62, 0.115, 0.12, 3.0)], 20, cap0=0.5, cap1=None), "hull+ink", knee, at=name)
        b.add(vm.rbox(0.2, 0.17, 0.08, 0.4), RUST + "+ink", shin, at=name, local=tr(0, -0.42, 0.13) @ rot(x=-8))
        for sx in (-1.0, 1.0):
            b.add(vm.cylinder(0.022, 0.022, 0.22, 10, 0.004), STEEL, shin, at=name, local=tr(0.1 * sx, -0.7, -0.08))
        # Track foot: rubber block, steel cleats, side rollers.
        b.add(vm.rbox(0.36, 0.15, 0.48, 0.35), RUBBER, shin, at=name, local=tr(0, -0.73, 0.06))
        for j in range(4):
            b.add(vm.rbox(0.38, 0.025, 0.045, 0.35), STEEL, shin, at=name, local=tr(0, -0.65, -0.13 + 0.12 * j))
        for z in (-0.1, 0.06, 0.22):
            for sx in (-1.0, 1.0):
                b.add(vm.cylinder(0.04, 0.04, 0.02, 12, 0.004), STEEL, shin, at=name,
                      local=tr(0.185 * sx, -0.74, z) @ rot(z=-90 * sx))

    # --- hull: a broad block with rounded edges.
    hull = [(0.06, 0.36, 0.25, 4.0), (0.3, 0.4, 0.28, 4.4), (0.6, 0.42, 0.3, 4.6), (0.78, 0.41, 0.29, 4.2),
            (0.84, 0.34, 0.24, 3.4)]
    b.add(vm.loft(hull, 32, cap0=0.2, cap1=0.15), "hull+ink", waist, at="torso")
    # Chest plate with a hazard stripe, rust streaks under it.
    b.add(vm.rbox(0.66, 0.26, 0.05, 0.3), "hull+ink", torso, at="torso", local=tr(0, 0.52, 0.3) @ rot(x=-8))
    for i in range(5):
        stripe = vm.slab([(-0.03, -0.11), (0.03, -0.11), (0.08, 0.11), (0.02, 0.11)], 0.02, 0.004)
        b.add(stripe, STRIPE if i % 2 == 0 else "trim", torso, at="torso",
              local=tr(-0.2 + 0.1 * i, 0.52, 0.33) @ rot(x=-8))
    b.add(vm.rbox(0.6, 0.24, 0.03, 0.25), RUST, torso, at="torso", local=tr(0, 0.28, 0.29))
    for x in (-0.18, -0.05, 0.1, 0.22):
        b.add(vm.rbox(0.04, 0.16, 0.012, 0.3), RUST, torso, at="torso", local=tr(x, 0.18 - abs(x) * 0.2, 0.296))
    # Riveted seams.
    for sx in (-1.0, 1.0):
        for j in range(6):
            b.add(vm.ellipsoid(0.016, 0.016, 0.012, 8, 6), STEEL, torso, at="torso",
                  local=tr(0.36 * sx, 0.2 + j * 0.1, 0.27))
    b.add(vm.band(0.63, 0.69, 0.425, 0.305, 4.6, 0.03), "team", torso, at="torso")
    # Fender ring round the waist.
    fender = vm.torus(0.45, 0.055, 32, 10)
    vm.moved(fender, vm.scl(1.05, 1.4, 0.82))
    b.add(fender, RUBBER, waist, at="torso", local=tr(0, 0.12, 0))
    # Engine box and smokestack on the back.
    b.add(vm.rbox(0.5, 0.36, 0.14, 0.3), "trim+ink", torso, at="torso", local=tr(-0.05, 0.42, -0.32))
    for j in range(4):
        b.add(vm.rbox(0.36, 0.025, 0.02, 0.3), STEEL, torso, at="torso", local=tr(-0.05, 0.34 + j * 0.06, -0.395))
    b.add(vm.cylinder(0.1, 0.085, 0.5, 16, 0.01), "trim+ink", torso, at="torso", local=tr(0.18, 0.6, -0.26) @ rot(x=-8))
    b.add(vm.band(0.25, 0.29, 0.095, 0.095, 2.0, 0.012), STEEL, torso, at="torso", local=tr(0.18, 0.6, -0.26) @ rot(x=-8))
    b.add(vm.torus(0.085, 0.018, 16, 6), "var:_stack_mat", torso, at="torso", local=tr(0.18, 1.1, -0.3), ao=False)
    # Chains looped over both shoulders.
    for sx in (-1.0, 1.0):
        chain(b, torso, "torso", (0.32 * sx, 0.9, 0.3), (-0.05 * sx, 0.16, 0.41), 8)
        chain(b, torso, "torso", (0.32 * sx, 0.9, -0.3), (0.1 * sx, 0.16, -0.41), 8)

    # --- wheelhouse cab.
    b.add(vm.rbox(0.46, 0.25, 0.38, 0.25), "hull+ink", head, at="head")
    b.add(vm.rbox(0.42, 0.08, 0.03, 0.4), GLOW, head, at="head", local=tr(0, 0.035, 0.19), ao=False)
    for x in (-0.07, 0.07):
        b.add(vm.rbox(0.015, 0.085, 0.035, 0.3), "trim", head, at="head", local=tr(x, 0.035, 0.195))
    b.add(vm.rbox(0.54, 0.045, 0.46, 0.35), "trim+ink", head, at="head", local=tr(0, 0.145, 0.01))
    b.add(vm.cylinder(0.07, 0.075, 0.07, 16, 0.008), STEEL, head, at="head", local=tr(0, -0.08, 0.17) @ rot(x=90))
    b.add(vm.ellipsoid(0.055, 0.055, 0.025, 14, 8), "var:_lamp_mat", head, at="head", local=tr(0, -0.08, 0.245),
          ao=False)
    b.add(vm.cylinder(0.03, 0.03, 0.05, 10, 0.004), "trim", head, at="head", local=tr(0.16, 0.165, -0.08))
    b.add(vm.ellipsoid(0.03, 0.03, 0.03, 10, 6), GLOW, head, at="head", local=tr(0.16, 0.225, -0.08), ao=False)
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.03, 0.1, 0.2, 0.3), "trim", head, at="head", local=tr(0.235 * sx, 0.0, -0.02))

    # --- arms: shoulder blocks, sleeves, rusted forearms, buffers, claws.
    for side, name in ((1.0, "arm_l"), (-1.0, "arm_r")):
        upper, fore, elbow = k.sleeve(b, name, 0.62, 0.17, "hull+ink", wrist=0.9)
        b.add(vm.rbox(0.34, 0.24, 0.36, 0.3), "hull+ink", upper, at=name, local=tr(0.02 * side, 0.0, 0))
        b.add(vm.rbox(0.36, 0.05, 0.38, 0.3), "trim", upper, at=name, local=tr(0.02 * side, -0.1, 0))
        for z in (-0.12, 0.0, 0.12):
            b.add(vm.ellipsoid(0.015, 0.015, 0.012, 8, 6), STEEL, upper, at=name, local=tr(0.19 * side, 0.03, z) @ rot(y=90))
        b.add(vm.rbox(0.25, 0.3, 0.27, 0.3), RUST + "+ink", fore, at=name, local=tr(0, -0.42, 0))
        b.add(vm.rbox(0.27, 0.04, 0.29, 0.3), "trim", fore, at=name, local=tr(0, -0.29, 0))
        bi = 0 if name == "arm_l" else 1
        bname = "_buffers[%d]" % bi
        buf = b.bone(bname)
        b.add(vm.cylinder(0.03, 0.03, 0.14, 10, 0.004), STEEL, buf, at=bname, local=tr(0, 0, 0.07) @ rot(x=90))
        b.add(vm.cylinder(0.1, 0.1, 0.035, 18, 0.008), "trim+ink", buf, at=bname, local=tr(0, 0, 0.08) @ rot(x=90))
        b.add(vm.torus(0.085, 0.012, 18, 6), GLOW, buf, at=bname, local=tr(0, 0, 0.1) @ rot(x=90), ao=False)
        # The claw (its node is scaled 1.4 by the model).
        cp = CLAWS[name]
        claw = b.bone(cp)
        b.add(vm.rbox(0.27, 0.17, 0.25, 0.3), "trim+ink", claw, at=cp)
        b.add(vm.cylinder(0.05, 0.05, 0.3, 14, 0.006), STEEL, claw, at=cp, local=tr(-0.15, -0.06, 0.06) @ rot(z=-90))
        upj = vm.slab([(-0.1, 0.0), (0.1, 0.0), (0.12, 0.14), (0.06, 0.2), (-0.06, 0.2), (-0.12, 0.14)], 0.07, 0.015)
        b.add(upj, STEEL, claw, at=cp, local=tr(0, -0.06, 0.06) @ rot(x=90))
        b.add(vm.rbox(0.2, 0.03, 0.035, 0.4), GLOW, claw, at=cp, local=tr(0, -0.1, 0.27), ao=False)
        jname = "_jaws[%d]" % bi
        jaw = b.bone(jname)
        loj = vm.slab([(-0.1, 0.0), (0.1, 0.0), (0.12, 0.13), (0.06, 0.19), (-0.06, 0.19), (-0.12, 0.13)], 0.07, 0.015)
        b.add(loj, STEEL, jaw, at=jname, local=tr(0, -0.04, 0.0) @ rot(x=90))
        b.add(vm.rbox(0.2, 0.03, 0.035, 0.4), GLOW, jaw, at=jname, local=tr(0, -0.01, 0.2), ao=False)
        hname = "_hang[%d]" % bi
        hang = b.bone(hname)
        chain(b, hang, hname, (0, 0, 0), (0, -0.42, 0), 5, lit_last=True)
