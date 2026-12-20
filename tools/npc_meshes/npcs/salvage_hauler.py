"""Salvage Hauler: a menacing heavy war drone. A low armored wedge of a hull
with a ridged spine and swept, riveted side plates; four ducted rotors on
tapered pylons; a heavy visor with a toothed lower jaw round one big red
sensor eye; two hydraulic clamp arms with hooked talons under the nose; and
the gold salvage crate slung under the tail.

Pivots: Body (bobs, tips and slams), Head (the visor), Eye (scales on the
wind-up), the four ducts and their spinning rotors, arm_l / arm_r and their
claws. Thruster discs (under each duct and the belly) are kept.
"""

import math

from vm import cylinder, deform, lathe, loft, moved, rbox, rot, slab, torus, tr, tube

CORNERS = ((-1, 1), (1, 1), (-1, -1), (1, -1))
DUCTS = {(-1, 1): "0/8", (1, 1): "0/10", (-1, -1): "0/12", (1, -1): "0/14"}


def _along_z(bm):
    """A loft built along +Y, turned to run along +Z (its rz becomes height,
    a positive cz goes down)."""
    return moved(bm, rot(90, 0, 0))


def _bend_z(bm, depth, width):
    """Bends a flat (XY) piece back along Z by depth * (x / width)^2."""
    def fn(co):
        co.z -= depth * (co.x / width) ** 2
        return co
    return deform(bm, fn)


def _twist(bm, k):
    """Twists a blade (radius along X, chord along Y) by k per meter."""
    def fn(co):
        co.z += co.y * k * co.x
        return co
    return deform(bm, fn)


def _talon(length, r):
    """A tapered hooked claw, hanging down (-Y) and curling forward (+Z)."""
    pts = []
    radii = []
    n = 6
    for i in range(n + 1):
        t = i / n
        a = t * 1.25
        pts.append((0.0, -length * math.sin(a) / 1.25 * 1.1, length * (1.0 - math.cos(a)) * 0.55))
        radii.append(r * (1.0 - t * 0.85))
    return tube(pts, r, segs=6, radii=radii)


def build(b):
    body = b.bone("Body")

    # -- Hull: a low wedge, widest behind the middle, nose tucked under the visor.
    hull = _along_z(loft([
        (-1.18, 0.30, 0.13, 3.0, 0.0, -0.02),
        (-0.95, 0.62, 0.24, 3.0, 0.0, -0.02),
        (-0.45, 0.88, 0.35, 3.2, 0.0, 0.0),
        (0.15, 0.93, 0.38, 3.2, 0.0, 0.0),
        (0.6, 0.8, 0.33, 3.0, 0.0, 0.03),
        (0.95, 0.52, 0.22, 2.8, 0.0, 0.05),
    ], segs=18, cap0=0.25, cap1=0.2))
    b.add(hull, "paint", body, at="Body")
    # A darker keel band round the waist (where the hull meets the belly).
    b.add(_along_z(loft([
        (-1.0, 0.6, 0.12, 3.4, 0.0, 0.2),
        (-0.4, 0.9, 0.14, 3.8, 0.0, 0.2),
        (0.3, 0.93, 0.14, 3.8, 0.0, 0.2),
        (0.85, 0.66, 0.12, 3.2, 0.0, 0.2),
    ], segs=16, cap0=0.2, cap1=0.2)), "trim", body, at="Body")

    # -- Spine: a ridged armored keel running nose to tail, with vertebra plates.
    b.add(_along_z(loft([
        (-0.98, 0.05, 0.05, 2.5, 0.0, -0.3),
        (-0.7, 0.11, 0.12, 3.0, 0.0, -0.4),
        (0.3, 0.12, 0.14, 3.0, 0.0, -0.42),
        (0.72, 0.08, 0.08, 2.6, 0.0, -0.36),
    ], segs=8, cap0=0.4, cap1=0.5)), "paint2", body, at="Body")
    for i in range(5):
        z = -0.65 + i * 0.3
        b.add(rbox(0.3, 0.07, 0.16, bevel=0.4, segs=2), "trim", body, at="Body",
              local=tr(0, 0.47 - abs(z + 0.1) * 0.05, z) @ rot(-8, 0, 0))

    # -- Side armor: swept curved plates on the shoulders, riveted, with a
    # raised panel line, and louvred flank vents under them.
    for s in (-1, 1):
        plate = slab([(-0.34, -0.58), (0.3, -0.5), (0.34, 0.42), (0.1, 0.6), (-0.3, 0.52)], 0.07, bevel=0.018)
        plate = _bend_z(plate, 0.12, 0.34)
        # Built flat in XY, lay it down (Y -> -Z) so it covers the shoulder.
        place = tr(s * 0.46, 0.37, 0.02) @ rot(0, 0, s * -16) @ rot(-90, 0, 0)
        b.add(plate, "paint2", body, at="Body", local=place)
        for (px, py) in ((-0.22, -0.4), (0.2, -0.35), (0.22, 0.32), (-0.2, 0.38)):
            b.add(cylinder(0.025, 0.02, 0.03, segs=8), "trim", body, at="Body",
                  local=place @ tr(px, py, 0.025 - 0.12 * (px / 0.34) ** 2) @ rot(90, 0, 0))
        line = [(x, -0.08 + 0.04 * (1 - abs(x) / 0.26), 0.04 - 0.12 * (x / 0.34) ** 2) for x in (-0.26, -0.13, 0.0, 0.13, 0.26)]
        b.add(tube(line, 0.012, segs=5), "trim", body, at="Body", local=place)
        # Flank vents: a dark housing with four slats.
        b.add(rbox(0.12, 0.28, 0.86, bevel=0.3), "trim", body, at="Body",
              local=tr(s * 0.86, -0.02, 0.0) @ rot(0, s * 8, 0))
        for k in range(4):
            b.add(rbox(0.05, 0.035, 0.7, bevel=0.3, segs=1), "paint2", body, at="Body",
                  local=tr(s * 0.92, 0.08 - k * 0.065, 0.0) @ rot(0, s * 8, s * -18))

    # -- Rotor pylons: tapered struts from the hull to each duct, with a
    # collar at the duct and a cable run along the top.
    for cx, cz in CORNERS:
        tip = (cx * 1.2, 0.12, cz * 0.95)
        L = math.hypot(tip[0], tip[2])
        yaw = math.degrees(math.atan2(tip[0], tip[2]))
        strut = _along_z(loft([
            (0.25, 0.13, 0.09, 3.0, 0.0, 0.0),
            (0.7, 0.1, 0.07, 3.0, 0.0, -0.02),
            (L - 0.38, 0.075, 0.055, 3.0, 0.0, -0.05),
        ], segs=8, cap0=0.3, cap1=0.3))
        b.add(strut, "paint2", body, at="Body", local=rot(0, yaw, 0) @ rot(-math.degrees(math.atan2(0.12, L)), 0, 0))
        b.add(tube([(0, 0.09, 0.35), (0, 0.08, 0.8), (0, 0.06, L - 0.42)], 0.016, segs=5), "trim", body,
              at="Body", local=rot(0, yaw, 0) @ rot(-math.degrees(math.atan2(0.12, L)), 0, 0))

        # Duct: a shrouded ring with a flared intake lip, a lit inner band,
        # a motor hub on four spokes under the blades.
        dpath = DUCTS[(cx, cz)]
        duct = b.bone(dpath)
        shroud = lathe([(0.47, -0.07), (0.49, -0.02), (0.48, 0.04), (0.44, 0.07), (0.4, 0.06),
                        (0.37, 0.02), (0.37, -0.05), (0.4, -0.07), (0.47, -0.07)],
                       segs=16, cap0=False, cap1=False)
        b.add(shroud, "paint", duct, at=dpath)
        b.add(torus(0.375, 0.012, segs=16, minor_segs=4), "part:" + dpath + "/1", duct, at=dpath,
              local=tr(0, -0.035, 0))
        b.add(cylinder(0.09, 0.07, 0.1, segs=10), "trim", duct, at=dpath, local=tr(0, -0.12, 0))
        for k in range(4):
            a = 45 + k * 90
            b.add(rbox(0.3, 0.025, 0.04, bevel=0.0), "trim", duct, at=dpath,
                  local=rot(0, a, 0) @ tr(0.23, -0.08, 0))
        # Collar where the pylon meets the duct.
        inward = math.degrees(math.atan2(-cx * 1.2, -cz * 0.95))
        b.add(cylinder(0.1, 0.1, 0.14, segs=10), "trim", duct, at=dpath,
              local=rot(0, inward, 0) @ tr(0, 0.0, 0.44) @ rot(90, 0, 0) @ tr(0, -0.07, 0))

        # Rotor: three twisted, swept blades on a capped hub.
        rpath = dpath + "/2"
        rotor = b.bone(rpath)
        for k in range(3):
            blade = slab([(0.05, -0.04), (0.33, -0.035), (0.355, 0.0), (0.33, 0.045), (0.05, 0.05)], 0.018, bevel=0.0)
            blade = _twist(blade, 1.0)
            b.add(blade, "trim", rotor, at=rpath, local=rot(0, k * 120, 0) @ rot(-90 + 14, 0, 0))
        b.add(lathe([(0.0, 0.07), (0.05, 0.06), (0.075, 0.02), (0.075, -0.03), (0.0, -0.03)], segs=14),
              "paint2", rotor, at=rpath)

    # -- Visor head: a heavy angled brow plate, cheek guards, a toothed jaw.
    head = b.bone("Head")
    brow = slab([(-0.5, -0.1), (-0.46, 0.08), (-0.2, 0.17), (0.2, 0.17), (0.46, 0.08), (0.5, -0.1),
                 (0.3, -0.16), (-0.3, -0.16)], 0.3, bevel=0.03)
    brow = _bend_z(brow, 0.18, 0.5)
    b.add(brow, "trim", head, at="Head", local=rot(-12, 0, 0))
    # A brow ridge over the eye, swept down at the sides (menacing).
    b.add(tube([(-0.5, 0.06, 0.08), (-0.24, 0.17, 0.17), (0.0, 0.13, 0.2), (0.24, 0.17, 0.17), (0.5, 0.06, 0.08)],
               0.045, segs=8, radii=[0.03, 0.05, 0.04, 0.05, 0.03]), "paint2", head, at="Head")
    for s in (-1, 1):
        b.add(rbox(0.12, 0.3, 0.34, bevel=0.3), "paint2", head, at="Head",
              local=tr(s * 0.5, -0.06, -0.02) @ rot(0, s * -14, 0))
        # The lit brow slits keep their glow (they flash on the wind-up).
        slit = slab([(-0.12, -0.02), (0.12, 0.0), (0.1, 0.025), (-0.11, 0.01)], 0.04, bevel=0.006)
        b.add(slit, "part:" + ("0/6/7" if s < 0 else "0/6/8"), head, at="Head",
              local=tr(s * 0.32, 0.1, 0.17) @ rot(0, 0, s * -18))
    # Jaw: a lower mandible plate with five tapered fangs.
    b.add(rbox(0.86, 0.09, 0.3, bevel=0.3), "paint2", head, at="Head", local=tr(0, -0.17, 0.02) @ rot(8, 0, 0))
    for i in range(5):
        fx = (i - 2) * 0.17
        ln = 0.24 - abs(i - 2) * 0.035
        fang = loft([(0.0, 0.05, 0.04, 2.5), (ln * 0.6, 0.03, 0.025, 2.2), (ln, 0.004, 0.004, 2.0)],
                    segs=8, cap0=0.0, cap1=0.0)
        b.add(fang, "paint", head, at="Head", local=tr(fx, -0.2, 0.12) @ rot(180 - 10, 0, 0))

    # -- Eye: a deep lens in a ribbed armored socket.
    eye = b.bone("Eye")
    b.add(lathe([(0.0, 0.17), (0.08, 0.15), (0.14, 0.09), (0.165, 0.0), (0.12, -0.1), (0.0, -0.12)], segs=20),
          "part:0/6/6/0", eye, at="Eye", local=rot(90, 0, 0))
    b.add(torus(0.2, 0.04, segs=24, minor_segs=7), "trim", eye, at="Eye", local=tr(0, 0, 0.03) @ rot(90, 0, 0))
    for k in range(8):
        b.add(rbox(0.05, 0.035, 0.06, bevel=0.3, segs=1), "paint2", eye, at="Eye",
              local=rot(0, 0, k * 45 + 22.5) @ tr(0.235, 0, 0.04))

    # -- Clamp arms: shoulder ball in a collar, a tapered hydraulic strut with
    # a piston, and a claw of three hooked talons.
    for key, apath in (("arm_l", "0/15"), ("arm_r", "0/16")):
        arm = b.bone(key)
        b.add(lathe([(0.0, 0.13), (0.1, 0.1), (0.14, 0.0), (0.1, -0.1), (0.0, -0.13)], segs=14), "paint2", arm,
              at=key, local=tr(0, -0.02, 0))
        b.add(cylinder(0.16, 0.16, 0.08, segs=16, bevel=0.02), "trim", arm, at=key, local=tr(0, 0.02, 0) @ rot(0, 0, 90) @ tr(0, -0.04, 0))
        strut = loft([(0.0, 0.1, 0.11, 3.2), (-0.3, 0.085, 0.1, 3.2), (-0.56, 0.07, 0.085, 3.0)],
                     segs=8, cap0=0.3, cap1=0.3)
        b.add(strut, "paint", arm, at=key, local=tr(0, -0.04, 0.0) @ rot(-17, 0, 0))
        b.add(tube([(0, -0.1, -0.12), (0, -0.5, -0.0)], 0.03, segs=8), "trim", arm, at=key, local=rot(-17, 0, 0))
        b.add(tube([(0, -0.14, -0.125), (0, -0.3, -0.07)], 0.045, segs=8), "paint2", arm, at=key, local=rot(-17, 0, 0))
        cpath = apath + "/2"
        claw = b.bone(cpath)
        b.add(lathe([(0.0, 0.09), (0.09, 0.07), (0.12, 0.0), (0.1, -0.06), (0.0, -0.08)], segs=14), "trim", claw,
              at=cpath, local=tr(0, 0.04, 0))
        b.add(rbox(0.26, 0.1, 0.22, bevel=0.35), "paint2", claw, at=cpath, local=tr(0, -0.05, 0))
        for p in (-1, 0, 1):
            b.add(_talon(0.34, 0.045), "trim", claw, at=cpath,
                  local=tr(p * 0.09, -0.08, 0.03 - abs(p) * 0.04) @ rot(0, p * 25, 0))

    # -- Salvage crate under the tail: a reinforced box with corner caps,
    # strap bands and the lit seam (its own glow bar).
    b.add(rbox(0.55, 0.32, 0.5, bevel=0.15), "trim", body, at="Body", local=tr(0, -0.37, -0.57))
    b.add(rbox(0.5, 0.05, 0.46, bevel=0.3), "paint", body, at="Body", local=tr(0, -0.2, -0.57))
    for s in (-1, 1):
        b.add(rbox(0.6, 0.36, 0.05, bevel=0.3), "paint2", body, at="Body", local=tr(0, -0.37, -0.57 + s * 0.16))
        b.add(tube([(s * 0.2, -0.22, -0.45), (s * 0.24, -0.05, -0.42)], 0.025, segs=6), "paint2", body, at="Body")
    b.add(rbox(0.42, 0.045, 0.05, bevel=0.3), "part:0/18", body, at="Body", local=tr(0, -0.37, -0.32))

    # -- Sensor fins at the back: swept blades with a lit-free trailing edge.
    for s in (-1, 1):
        fin = slab([(0.0, 0.0), (0.42, 0.02), (0.56, 0.2), (0.18, 0.12)], 0.04, bevel=0.01)
        b.add(fin, "paint2", body, at="Body",
              local=tr(s * 0.2, 0.36, -0.75) @ rot(0, 0, s * 15) @ rot(0, 90, 0) @ rot(0, 0, 18))

    # Thrusters (see-through discs) keep drawing.
    for dpath in DUCTS.values():
        b.keep_part(dpath + "/3")
    b.keep_part("0/19")
