"""Scrap scout (visuals/scrap_scout_model.gd): a small, skittish two-legged
scavenger drone with a bird stance. An egg-shaped chest pod tipped forward,
banded with plate seams and a lit vent; a segmented neck to a wedge head
with a beaked scanner snout and one amber sensor eye; a tilted antenna dish
with a lit feed horn; a hooked salvage claw under the chest; a strapped
crate of scrap on its back; reverse-knee legs with three splayed toes. The
lead scout (scrap_scout_leader, same script) has a whip mast with two
blinking tips, a bigger crate and shoulder plating.

Pivots: Body (bob), Torso, Satchel, Neck, Head (sways), Eye (ScrapScoutAnim
scales it), Dish (sways), Mast (captain; sways), Claw, Leg_l / Leg_r and
Shin_l / Shin_r.
"""

from vm import cylinder, ellipsoid, loft, lathe, rbox, rot, slab, tr, tube


def box(sx, sy, sz, bevel=0.3):
    return rbox(sx, sy, sz, bevel=bevel, segs=1)


def plate(outline, depth, bevel=0.01):
    return slab(outline, depth, bevel=bevel, segs=1)


def along_z(rings, segs=12, cap0=0.4, cap1=0.4):
    """A loft along +Z: rings (z, half width, half height, squareness)."""
    return loft([(z, rx, ry, n) for z, rx, ry, n in rings], segs=segs, cap0=cap0, cap1=cap1), rot(90, 0, 0)


AMBER = "part:0/0/5/3"


def build(b):
    leader = b.id.endswith("_leader")
    tp = "0/0"
    torso = b.bone(tp)
    tilt = tr(0, 0.12, 0.05) @ rot(-18, 0, 0)

    # -- Chest pod: an egg, fuller at the breast, tapering to the tail.
    pod, turn = along_z([
        (-0.5, 0.2, 0.2, 2.4),
        (-0.3, 0.32, 0.3, 2.4),
        (0.0, 0.36, 0.34, 2.4),
        (0.28, 0.33, 0.3, 2.4),
        (0.46, 0.22, 0.2, 2.2),
    ], segs=16, cap0=0.5, cap1=0.6)
    b.add(pod, "paint", torso, at=tp, local=tilt @ turn)
    # Back saddle plate and two seam bands round the pod.
    b.add(loft([
        (-0.3, 0.26, 0.06, 2.6), (0.0, 0.29, 0.07, 2.8), (0.3, 0.24, 0.06, 2.6),
    ], segs=12, cap0=0.3, cap1=0.3), "paint2", torso, at=tp, local=tilt @ tr(0, 0.3, 0) @ rot(90, 0, 0))
    for z, r in ((-0.18, 0.345), (0.16, 0.345)):
        b.add(cylinder(r, r, 0.03, segs=16, n=2.4), "trim", torso, at=tp,
              local=tilt @ tr(0, 0, z) @ rot(90, 0, 0) @ tr(0, -0.015, 0))
    # Lit chest vent with a louvred frame.
    b.add(box(0.24, 0.09, 0.06, bevel=0.3), "paint2", torso, at=tp, local=tilt @ tr(0, -0.06, 0.56) @ rot(-20, 0, 0))
    b.add(box(0.19, 0.04, 0.04, bevel=0.3), "part:0/0/2", torso, at=tp, local=tilt @ tr(0, -0.06, 0.59) @ rot(-20, 0, 0))
    # Tail vane: a swept fin and a lit tip.
    vane = [(0.0, 0.0), (0.42, 0.06), (0.5, 0.2), (0.3, 0.2), (0.05, 0.12)]
    b.add(plate(vane, 0.045, bevel=0.01), "paint2", torso, at=tp,
          local=tr(0, 0.12, -0.38) @ rot(25, 0, 0) @ rot(0, 90, 0))
    b.add(ellipsoid(0.045, 0.045, 0.045, segs=8, rings=5), "part:0/0/4", torso, at=tp, local=tr(0, 0.36, -0.74))
    if leader:
        for s in (-1, 1):
            b.add(loft([
                (-0.12, 0.08, 0.2, 2.6), (0.0, 0.09, 0.22, 2.8), (0.12, 0.06, 0.17, 2.4),
            ], segs=10, cap0=0.3, cap1=0.4), "trim", torso, at=tp,
                local=tr(s * 0.33, 0.26, 0.1) @ rot(-18, 0, s * -22))

    # -- Satchel: a strapped crate, a loose lid plate, a pipe and a lamp.
    sp = "0/0/5"
    sat = b.bone(sp)
    c = 1.25 if leader else 1.0
    tilt_s = rot(-12, 8, 0)
    b.add(box(0.36 * c, 0.26 * c, 0.3 * c, bevel=0.15), "trim", sat, at=sp, local=tilt_s)
    for dx in (-0.1, 0.1):
        b.add(box(0.04, 0.27 * c, 0.31 * c, bevel=0.2), "paint2", sat, at=sp, local=tilt_s @ tr(dx * c, 0, 0))
    b.add(box(0.3 * c, 0.03, 0.22 * c, bevel=0.3), "paint2", sat, at=sp,
          local=tr(0.04, 0.15 * c, -0.02) @ gr(-6, -14, 10))
    b.add(cylinder(0.04, 0.04, 0.3, segs=8, bevel=0.01), "paint2", sat, at=sp,
          local=tr(-0.18, 0.08, 0.0) @ rot(0, 0, 70) @ tr(0, -0.15, 0))
    b.add(cylinder(0.05, 0.05, 0.04, segs=8, bevel=0.01), "trim", sat, at=sp,
          local=tr(-0.18, 0.08, 0.0) @ rot(0, 0, 70) @ tr(0, 0.13, 0))
    b.add(ellipsoid(0.04, 0.04, 0.04, segs=8, rings=5), AMBER, sat, at=sp, local=tr(0.12 * c, 0.12 * c, 0.14 * c))

    # -- Neck: three stacked segments.
    np_ = b.path("neck")
    neck = b.bone(np_)
    for k in range(3):
        b.add(cylinder(0.075 - k * 0.008, 0.065 - k * 0.008, 0.1, segs=10, bevel=0.015), "paint2", neck, at=np_,
              local=rot(28, 0, 0) @ tr(0, -0.04 + k * 0.11, 0))

    # -- Head: a wedge with a beaked scanner snout and the sensor eye.
    hp = b.path("head")
    head = b.bone(hp)
    hd, turn = along_z([
        (-0.12, 0.1, 0.08, 3.0),
        (0.0, 0.14, 0.11, 3.2),
        (0.14, 0.12, 0.1, 3.0),
        (0.2, 0.09, 0.08, 2.6),
    ], segs=12, cap0=0.4, cap1=0.2)
    b.add(hd, "paint", head, at=hp, local=tr(0, 0.0, 0.03) @ turn)
    beak, turn = along_z([
        (0.0, 0.08, 0.07, 2.2), (0.14, 0.05, 0.04, 2.0), (0.26, 0.01, 0.015, 2.0),
    ], segs=8, cap0=0.0, cap1=0.3)
    b.add(beak, "paint2", head, at=hp, local=tr(0, -0.04, 0.17) @ turn)
    # Eye socket ring and lens.
    b.add(cylinder(0.085, 0.08, 0.04, segs=12, bevel=0.01), "trim", head, at=hp,
          local=tr(0, 0.04, 0.16) @ rot(90, 0, 0))
    ep = b.path("eye")
    b.add(ellipsoid(0.065, 0.065, 0.045, segs=10, rings=6), "part:Eye", b.bone(ep), at=ep, local=tr(0, 0, 0.01))
    # Cheek fins.
    for s in (-1, 1):
        b.add(plate([(0.0, 0.0), (0.16, 0.02), (0.18, 0.08), (0.02, 0.06)], 0.02, bevel=0.006), "paint2", head,
              at=hp, local=tr(s * 0.13, 0.02, -0.1) @ rot(0, -90, s * 12))

    # -- Dish: a shallow bowl on a yoke, with a feed horn and a lit tip.
    dp = b.path("dish")
    dish = b.bone(dp)
    tilt_d = tr(0, 0.08, 0) @ rot(-35, 0, 0)
    b.add(lathe([(0.03, -0.04), (0.08, -0.03), (0.15, 0.0), (0.2, 0.04), (0.2, 0.05), (0.15, 0.02),
                 (0.08, -0.01), (0.02, -0.02)], segs=16), "paint2", dish, at=dp, local=tilt_d)
    b.add(cylinder(0.035, 0.035, 0.1, segs=8), "trim", dish, at=dp, local=tr(0, -0.02, 0))
    b.add(tube([(0, 0.0, 0), (0, 0.16, 0)], 0.012, segs=6, radii=[0.016, 0.01]), "trim", dish, at=dp, local=tilt_d)
    b.add(ellipsoid(0.035, 0.035, 0.035, segs=8, rings=5), "part:0/0/6/1/3/2", dish, at=dp, local=tr(0, 0.22, 0.08))

    if leader:
        mp = b.path("Mast")
        mast = b.bone(mp)
        b.add(tube([(0, 0.0, 0.0), (0, 0.3, -0.06), (0, 0.55, -0.11)], 0.015, segs=6,
                   radii=[0.022, 0.014, 0.008]), "paint2", mast, at=mp)
        b.add(cylinder(0.03, 0.03, 0.04, segs=8, bevel=0.008), "trim", mast, at=mp)
        b.add(ellipsoid(0.035, 0.035, 0.035, segs=8, rings=5), AMBER, mast, at=mp, local=tr(0, 0.56, -0.11))
        b.add(ellipsoid(0.025, 0.025, 0.025, segs=8, rings=5), AMBER, mast, at=mp, local=tr(0, 0.36, -0.08))

    # -- Claw: a jointed arm and a hooked two-finger grip round a lamp.
    cp = b.path("claw")
    claw = b.bone(cp)
    b.add(cylinder(0.05, 0.05, 0.08, segs=10, bevel=0.012), "trim", claw, at=cp, local=rot(0, 0, 90) @ tr(0, -0.04, 0))
    b.add(loft([(0.0, 0.04, 0.04, 2.6), (0.32, 0.035, 0.035, 2.4)], segs=8, cap0=0.3, cap1=0.3), "paint2", claw,
          at=cp, local=tr(0, -0.02, 0.0) @ rot(25 + 90, 0, 0))
    for s in (-1, 1):
        b.add(tube([(s * 0.04, -0.12, 0.28), (s * 0.06, -0.2, 0.32), (s * 0.05, -0.27, 0.3),
                    (s * 0.02, -0.29, 0.25)], 0.02, segs=6, radii=[0.024, 0.02, 0.012, 0.004]), "trim", claw, at=cp)
    b.add(ellipsoid(0.03, 0.03, 0.03, segs=8, rings=5), AMBER, claw, at=cp, local=tr(0, -0.12, 0.3))

    # -- Legs: thigh back from the hip, lit knee, shin forward, three toes.
    for key in ("l", "r"):
        lp = b.path("leg_" + key)
        leg = b.bone(lp)
        b.add(ellipsoid(0.07, 0.07, 0.07, segs=10, rings=6), "trim", leg, at=lp)
        b.add(loft([(0.0, 0.06, 0.07, 2.6), (-0.2, 0.065, 0.075, 2.8), (-0.38, 0.045, 0.05, 2.4)],
                   segs=10, cap0=0.3, cap1=0.3), "paint2", leg, at=lp, local=tr(0, 0, 0) @ rot(-25, 0, 0))
        kp = b.path("shin_" + key)
        shin = b.bone(kp)
        b.add(ellipsoid(0.05, 0.05, 0.05, segs=8, rings=5), "part:%s/1" % kp, shin, at=kp)
        b.add(loft([(0.0, 0.04, 0.045, 2.6), (-0.25, 0.035, 0.04, 2.4), (-0.46, 0.03, 0.03, 2.2)],
                   segs=8, cap0=0.3, cap1=0.3), "paint", shin, at=kp, local=tr(0, -0.02, 0.02) @ rot(18, 0, 0))
        b.add(box(0.05, 0.2, 0.03, bevel=0.3), "paint2", shin, at=kp, local=tr(0, -0.2, 0.1) @ rot(18, 0, 0))
        for t in (-1, 0, 1):
            b.add(tube([(0, 0, 0), (0, -0.01, 0.1), (0, -0.03, 0.17)], 0.015, segs=5, radii=[0.02, 0.014, 0.004]),
                  "trim", shin, at=kp, local=tr(t * 0.03, -0.46, 0.1) @ rot(0, t * 22, 0))
        b.add(tube([(0, 0, 0), (0, -0.02, -0.08)], 0.012, segs=5, radii=[0.016, 0.004]), "trim", shin, at=kp,
              local=tr(0, -0.46, 0.08))


def gr(x=0.0, y=0.0, z=0.0):
    """Godot's rotation_degrees order (Y, then X, then Z)."""
    return rot(0, y, 0) @ rot(x, 0, 0) @ rot(0, 0, z)
