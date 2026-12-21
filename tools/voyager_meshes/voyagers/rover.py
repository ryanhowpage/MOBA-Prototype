"""Rover (Q.U.I.N.N.), Tank (Home): a six-wheeled planetary rover.

A low rounded chassis with bolted side panels, the team band and a deck
with a hatch and vents; the solar deck as a framed grid of cells; rocker
bogies under curved fenders with the glowing tread armor strip; six fat
wheels with chevron grousers and hubs; a curved dozer blade on push arms
with the team edge; the mast camera with twin lens barrels; the whip antenna
and a dish on the deck; the tow winch with its drum, arm and hook; and the
drill, a fluted cone with spiral flights, stowed under the belly.
"""

import math

import vm
from vm import Vector, rot, tr
from voyagers import _kit_home as kit


def build(b: vm.Build):
    body = b.bone("_body")
    b.keep_part("0/13")  # the winch cable (stretched by the model)

    # --- chassis.
    b.add(vm.rbox(0.92, 0.34, 1.24, 0.28, 4), "hull+ink", body, at="_body")
    # Side panels with bolts.
    for sx in (-1.0, 1.0):
        for z in (-0.33, 0.33):
            b.add(vm.rbox(0.03, 0.18, 0.46, 0.35), "hull+ink", body, at="_body", local=tr(0.465 * sx, 0.03, z))
            for dz in (-0.21, 0.21):
                for dy in (-0.07, 0.09):
                    b.add(vm.ellipsoid(0.012, 0.012, 0.012, 8, 6), "accent", body, at="_body",
                          local=tr(0.482 * sx, 0.02 + dy, z + dz))
    # Front and back bumpers.
    for sz in (-1.0, 1.0):
        b.add(vm.rbox(0.8, 0.1, 0.05, 0.35), "trim+ink", body, at="_body", local=tr(0, -0.06, 0.625 * sz))
    # Team band round the chassis.
    b.add(vm.band(-0.125, -0.07, 0.485, 0.645, 8.0, 0.025, segs=48), "team", body, at="_body")
    # Deck: a raised plate with a hatch, vents and grab rails.
    b.add(vm.rbox(0.8, 0.06, 0.5, 0.35), "trim+ink", body, at="_body", local=tr(0, 0.2, 0.25))
    b.add(vm.cylinder(0.11, 0.1, 0.04, 24, 0.01), "hull", body, at="_body", local=tr(-0.16, 0.23, 0.28))
    b.add(vm.rbox(0.05, 0.03, 0.14, 0.4), "accent", body, at="_body", local=tr(-0.16, 0.28, 0.28))
    for i in range(5):
        b.add(vm.rbox(0.03, 0.02, 0.16, 0.4), "rgb:1C1F26", body, at="_body", local=tr(0.04 + i * 0.05, 0.235, 0.36))
    for sx in (-1.0, 1.0):
        b.add(vm.tube([(0.37 * sx, 0.18, 0.04), (0.38 * sx, 0.26, 0.08), (0.38 * sx, 0.26, 0.42), (0.37 * sx, 0.18, 0.46)],
                      0.014, 6), "accent", body, at="_body")
    # Whip antenna and a high-gain dish on the deck (the antenna tip light is the model's).
    b.keep_part("0/9")
    b.add(vm.cylinder(0.03, 0.025, 0.04, 12, 0.005), "trim", body, at="_body", local=tr(-0.32, 0.17, -0.48))
    b.add(vm.tube([(-0.32, 0.2, -0.48), (-0.32, 0.5, -0.48), (-0.32, 0.74, -0.48)], 0.01, 6, radii=[0.013, 0.01, 0.007]),
          "trim", body, at="_body")
    dish = vm.lathe([(0.03, -0.03), (0.09, -0.012), (0.15, 0.014), (0.17, 0.035), (0.16, 0.04), (0.135, 0.02),
                     (0.085, 0.0), (0.03, -0.012)], 28)
    b.add(dish, "trim+ink", body, at="_body", local=tr(0.32, 0.36, -0.5) @ rot(x=-30))
    b.add(vm.ellipsoid(0.14, 0.01, 0.14, 24, 6), "tint", body, at="_body", local=tr(0.32, 0.36, -0.5) @ rot(x=-30) @ tr(0, 0.01, 0))
    b.add(vm.cylinder(0.03, 0.03, 0.17, 10, 0.005), "trim", body, at="_body", local=tr(0.32, 0.17, -0.5))

    # --- solar deck: a frame with a grid of cells.
    panel = b.bone("_panel")
    b.add(vm.rbox(1.06, 0.035, 0.68, 0.3), "trim+ink", panel, at="_panel")
    for i in range(4):
        for j in range(3):
            b.add(vm.rbox(0.315, 0.014, 0.146, 0.3), "tint", panel, at="_panel",
                  local=tr(-0.34 + j * 0.34, 0.02, -0.255 + i * 0.17))
    b.add(vm.cylinder(0.04, 0.04, 0.08, 12, 0.006), "trim", panel, at="_panel", local=tr(0, -0.09, 0))

    # --- bogies, fenders, wheels.
    for k, sx in ((0, -1.0), (1, 1.0)):
        name = "_bogies[%d]" % k
        bog = b.bone(name)
        b.add(vm.rbox(0.06, 0.08, 1.12, 0.3), "trim", bog, at=name)
        for z in (-0.46, 0.0, 0.46):
            b.add(vm.cylinder(0.05, 0.05, 0.06, 14, 0.008), "trim", bog, at=name,
                  local=tr(0.03 * sx, -0.16, z) @ rot(z=90) @ tr(0, -0.03, 0))
            b.add(vm.rbox(0.05, 0.16, 0.06, 0.3), "trim", bog, at=name, local=tr(0.04 * sx, -0.08, z))
        # Curved fender over the wheels, with the glowing tread armor on top.
        fender = vm.rbox(0.19, 0.12, 1.22, 0.4, 3)
        vm.deform(fender, lambda v: Vector((v.x, v.y + 0.03 * (1.0 - (v.z / 0.61) ** 2), v.z)))
        b.add(fender, "hull+ink", bog, at=name, local=tr(0.07 * sx, 0.08, 0))
        armor = vm.rbox(0.15, 0.04, 1.16, 0.35)
        vm.deform(armor, lambda v: Vector((v.x, v.y + 0.03 * (1.0 - (v.z / 0.58) ** 2), v.z)))
        b.add(armor, "var:_armor_mat", bog, at=name, local=tr(0.07 * sx, 0.15, 0), ao=False)
        for i in range(3):
            wn = "_wheels[%d]" % (k * 3 + i)
            w = b.bone(wn)
            tire = vm.cylinder(0.25, 0.25, 0.17, 28, 0.045)
            b.add(tire, "rgb:2A2D35", w, at=wn, local=rot(z=90) @ tr(0, -0.085, 0))
            for g in range(10):
                a = 360.0 * g / 10
                chev = vm.rbox(0.19, 0.035, 0.05, 0.35)
                vm.deform(chev, lambda v: Vector((v.x, v.y, v.z + 0.03 * abs(v.x) / 0.095)))
                b.add(chev, "trim", w, at=wn, local=rot(x=a) @ tr(0, 0.255, 0))
            b.add(vm.cylinder(0.12, 0.12, 0.19, 18, 0.015), "tint", w, at=wn, local=rot(z=90) @ tr(0, -0.095, 0))
            for s in (-1.0, 1.0):
                b.add(vm.cylinder(0.06, 0.045, 0.02, 14, 0.005), "trim", w, at=wn,
                      local=tr(0.095 * s, 0, 0) @ rot(z=-90 * s))
                for g in range(5):
                    a = 2 * math.pi * g / 5
                    b.add(vm.ellipsoid(0.01, 0.01, 0.01, 6, 4), "accent", w, at=wn,
                          local=tr(0.1 * s, 0.085 * math.cos(a), 0.085 * math.sin(a)))

    # --- dozer blade: curved, with the team edge and push arms.
    blade = b.bone("_blade")
    plate = vm.rbox(1.14, 0.4, 0.06, 0.3, 3)
    vm.deform(plate, lambda v: Vector((v.x, v.y, v.z - 0.12 * (v.y / 0.2) ** 2 + 0.02 * (v.x / 0.57) ** 2)))
    b.add(plate, "hull+ink", blade, at="_blade", local=tr(0, 0, 0.08) @ rot(x=-15))
    b.add(vm.rbox(1.14, 0.045, 0.08, 0.3), "team", blade, at="_blade", local=tr(0, -0.2, 0.1))
    b.add(vm.rbox(1.18, 0.05, 0.09, 0.35), "tint", blade, at="_blade", local=tr(0, 0.19, 0.0))
    for sx in (-1.0, 1.0):
        b.add(vm.rbox(0.03, 0.3, 0.05, 0.3), "trim", blade, at="_blade", local=tr(0.3 * sx, 0, 0.05) @ rot(x=-15))
        b.add(vm.tube([(0.36 * sx, 0.02, 0.02), (0.36 * sx, 0.03, -0.28)], 0.03, 10), "trim", blade, at="_blade")
        b.add(vm.cylinder(0.04, 0.04, 0.08, 12, 0.008), "accent", blade, at="_blade",
              local=tr(0.36 * sx, 0.03, -0.29) @ rot(z=90) @ tr(0, -0.04, 0))

    # --- mast camera.
    mast = b.bone("_mast")
    b.add(vm.cylinder(0.05, 0.05, 0.05, 14, 0.008), "trim", mast, at="_mast")
    b.add(vm.tube([(0, 0.03, 0), (0, 0.4, 0), (0, 0.74, 0)], 0.04, 12, radii=[0.046, 0.04, 0.035]), "trim+ink", mast,
          at="_mast")
    for y in (0.25, 0.5):
        b.add(vm.torus(0.045, 0.012, 16, 5), "accent", mast, at="_mast", local=tr(0, y, 0))
    head = b.bone("head")
    b.add(vm.rbox(0.36, 0.18, 0.2, 0.35, 3), "hull+ink", head, at="head")
    b.add(vm.rbox(0.37, 0.035, 0.21, 0.35), "tint", head, at="head", local=tr(0, 0.09, 0))
    b.add(vm.cylinder(0.04, 0.04, 0.06, 12, 0.008), "trim", head, at="head", local=tr(0, -0.12, 0))
    for sx in (-1.0, 1.0):
        b.add(vm.cylinder(0.062, 0.058, 0.07, 20, 0.01), "trim+ink", head, at="head",
              local=tr(0.09 * sx, 0, 0.09) @ rot(x=90))
        b.add(vm.torus(0.052, 0.008, 18, 5), "accent", head, at="head", local=tr(0.09 * sx, 0, 0.16) @ rot(x=90))
        b.add(vm.rbox(0.02, 0.1, 0.12, 0.35), "trim", head, at="head", local=tr(0.19 * sx, 0, -0.01))
        b.add(vm.ellipsoid(0.046, 0.046, 0.014, 18, 8), "core", head, at="head", local=tr(0.09 * sx, 0, 0.158), ao=False)

    # --- tow winch, arm and hook.
    winch = b.bone("_winch")
    b.add(vm.cylinder(0.1, 0.1, 0.3, 20, 0.015), "trim+ink", winch, at="_winch", local=rot(z=90) @ tr(0, -0.15, 0))
    b.add(vm.cylinder(0.106, 0.106, 0.2, 20), "tint", winch, at="_winch", local=rot(z=90) @ tr(0, -0.1, 0))
    for x in (-0.06, 0.0, 0.06):
        b.add(vm.torus(0.106, 0.008, 20, 5), "rgb:3A3E48", winch, at="_winch", local=tr(x, 0, 0) @ rot(z=90))
    b.add(vm.rbox(0.07, 0.07, 0.36, 0.3), "hull+ink", winch, at="_winch", local=tr(0, 0.08, -0.16) @ rot(x=20))
    b.add(vm.cylinder(0.03, 0.03, 0.09, 12, 0.006), "accent", winch, at="_winch",
          local=tr(0, 0.02, -0.33) @ rot(z=90) @ tr(0, -0.045, 0))
    hook = b.bone("_hook")
    b.add(vm.torus(0.045, 0.014, 18, 6), "core", hook, at="_hook", local=rot(x=90))
    b.add(vm.rbox(0.03, 0.06, 0.03, 0.3), "trim", hook, at="_hook", local=tr(0, 0.07, 0))

    # --- drill: a fluted cone with spiral flights.
    bit = b.bone("_drill_bit")
    cone = kit.smooth([(0.0, 0.15, 0.15, 2.0), (-0.2, 0.11, 0.11, 2.0), (-0.42, 0.04, 0.04, 2.0), (-0.5, 0.01, 0.01, 2.0)], 0.03)
    b.add(vm.loft(cone, 18, cap0=0.0, cap1=0.3), "tint", bit, at="_drill_bit")
    flight = []
    for k in range(60):
        t = k / 59.0
        a = t * 4.0 * math.pi
        y = -0.04 - 0.42 * t
        r = vm.lerp(0.155, 0.03, t)
        flight.append((r * math.cos(a), y, r * math.sin(a)))
    b.add(vm.tube(flight, 0.014, 6), "trim", bit, at="_drill_bit")
    b.add(vm.cylinder(0.09, 0.09, 0.08, 18, 0.01), "trim+ink", bit, at="_drill_bit", local=tr(0, 0.0, 0))
