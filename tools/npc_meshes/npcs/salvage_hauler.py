"""Salvage Hauler: a wrecking-yard war drone that hunts like a vulture. Made by
Opus 5.6 (Dec 2026).

A hunched wedge of a hull under lapped, work-worn plates, slung between four
stubby ducted rotors. A horned brow scowls over one red eye with steel
shutters, above a bucket of a jaw full of teeth. Two hydraulic wrecking arms
end in talons; its strongbox of salvage and a winch hook hang under the tail.
A captured one lights its spine, flanks, tail and rotors in the team's color.

Pivots: Body, Head, Eye (scales), the four ducts and their rotors, arm_l /
arm_r and their claws. New with this model: jaw, lid_top / lid_bottom (the
shutters), talon_l0..2 / talon_r0..2 (two in front, a thumb), vent_l / vent_r
(lids over the lit engine vents), fin_l / fin_r, pod, hook, antenna.
"""

import math

import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

from npcs._salvage import (FANG, INK, IRON, OCHRE, RUST, SAFETY, SAND, SOOT, STEEL, Stripes, arc, armor, beam, blade, disc, facing, flat, hoop,
                           tooth, worn)

DUCTS = {"duct_fl": (-1, 1), "duct_fr": (1, 1), "duct_bl": (-1, -1), "duct_br": (1, -1)}


def adder(b, name, at=None, role=INK):
    n = b.bone(name)

    def add(bm, color, local=None, role=role, **kw):
        b.add(bm, role, n, at=at or name, local=local, color=color if callable(color) else flat(color), **kw)
    return add


def build(b):
    raw = "part:%s/0" % b.path("jaw")          # plain paint, no outline (small details)
    team = "part:%s/1" % b.path("duct_fl")     # the accent: gold, or the captor's team
    loot = "part:0/18"
    hot = "part:0/6/7"                          # the eye's red, for the slits
    hull(b, raw, team)
    head(b, raw, hot)
    for key, (cx, cz) in DUCTS.items():
        duct(b, key, cx, cz, team)
        b.keep_part(b.path(key) + "/3")
    for s, key in ((-1, "l"), (1, "r")):
        arm(b, key, s)
        vent(b, key, s)
        fin(b, key, s)
    pod(b, loot)
    hook(b)
    add = adder(b, "antenna")
    add(vm.cylinder(0.05, 0.04, 0.06, 7), IRON)
    add(vm.tube([(0, 0.02, 0), (-0.02, 0.22, -0.05), (-0.05, 0.44, -0.16)], 0.018, 5, [0.022, 0.018, 0.014]), SOOT)
    add(vm.ellipsoid(0.035, 0.05, 0.035, 7, 5), SAFETY, tr(-0.05, 0.45, -0.165))
    b.keep_part("0/19")


# ---------------------------------------------------------------- hull

def hull(b, raw, team):
    add = adder(b, "Body")

    def lit(bm, local=None):
        add(bm, "FFFFFF", local, team, ao=False, flat=True)

    # The core: a dark keel, hunched at the shoulders, tapering to a tail.
    spine = ((-1.08, 0.15, 0.13, -0.09), (-0.80, 0.40, 0.30, -0.22), (-0.30, 0.64, 0.40, -0.31), (0.25, 0.72, 0.42, -0.33),
             (0.68, 0.54, 0.35, -0.27), (0.98, 0.36, 0.20, -0.18))
    sec = [[(w * 0.6, lo), (w, lo * 0.35), (w, hi * 0.35), (w * 0.6, hi), (-w * 0.6, hi), (-w, hi * 0.35), (-w, lo * 0.35), (-w * 0.6, lo)]
           for _, w, hi, lo in spine]
    add(k.bevel(k.sweep([(0, 0, z) for z, *_ in spine], (1, 0, 0), sec), 0.02), SOOT, flat=True)

    # Lapped armor: shoulder cowls over back plates over a tail cape.
    warn = Stripes((1.0, 0, 0.9), 0.24)
    for s in (-1, 1):
        cowl = [(0.11, 0.49, 0.80), (0.36, 0.42, 0.93), (0.70, 0.31, 0.74), (0.94, 0.17, 0.42), (0.96, 0.17, 0.10), (0.62, 0.45, -0.06), (0.11, 0.56, -0.06)]
        shell = armor(cowl, 0.10, 0.018, 0.02, s)
        if s < 0:
            add(warn.cut(shell), warn, flat=True)
        else:
            add(shell, worn(OCHRE, 0.8), flat=True)
        back = [(0.11, 0.50, 0.02), (0.60, 0.40, 0.02), (0.92, 0.12, -0.02), (0.86, 0.10, -0.40), (0.55, 0.25, -0.64), (0.11, 0.42, -0.66)]
        add(armor(back, 0.09, 0.016, 0.02, s), worn(SAND if s < 0 else OCHRE, 0.7), flat=True)
        cape = [(0.10, 0.39, -0.58), (0.46, 0.25, -0.56), (0.40, 0.14, -0.86), (0.18, 0.18, -1.08), (0.08, 0.24, -1.08)]
        add(armor(cape, 0.07, 0.014, 0.015, s), worn(RUST if s < 0 else SAND, 0.5, to=SOOT if s < 0 else RUST), flat=True)
        # A bolted patch on the plain cowl, and big bolts on both.
        for x, y, z in ((0.24, 0.505, 0.72), (0.24, 0.55, 0.08), (0.80, 0.275, 0.46), (0.82, 0.265, 0.14)):
            add(vm.cylinder(0.035, 0.028, 0.035, 6), IRON if s > 0 else FANG, tr(s * x, y - 0.01, z) @ rot(0, 0, s * -20), raw)
        # The engine vent: a frame round a lit grille; its lid is a pivot.
        m = tr(s * 0.47, 0.405, -0.36) @ rot(-13, 0, s * -15)
        add(k.block(0.40, 0.07, 0.40, 0.014), IRON, m, flat=True)
        lit(k.bar(0.29, 0.03, 0.28), m @ tr(0, 0.028, 0))
        for i in range(3):
            add(k.bar(0.31, 0.035, 0.035), SOOT, m @ tr(0, 0.045, -0.09 + i * 0.09), raw)

        # Flank engines: a slatted intake in front, a lit gauge, an exhaust.
        m = tr(s * 0.83, -0.06, -0.02) @ rot(0, s * 3, 0)
        add(k.block(0.25, 0.30, 0.76, 0.03, (0.75, 0.92)), IRON, m, flat=True)
        o = [(-0.33, -0.06), (-0.25, -0.12), (0.22, -0.12), (0.31, -0.03), (0.26, 0.09), (-0.26, 0.09)]
        add(facing(o, 0.05), worn(OCHRE if s < 0 else SAND, 0.8), m @ tr(s * 0.125, -0.01, 0) @ rot(0, 0, s * 5), flat=True)
        lit(facing([(-0.20, -0.025), (0.17, -0.025), (0.21, 0.03), (-0.16, 0.03)], 0.04, 0.006), m @ tr(s * 0.155, 0.0, 0) @ rot(0, 0, s * 5))
        for i in range(3):
            add(k.bar(0.18, 0.035, 0.04), SAND, m @ tr(0, -0.08 + i * 0.075, 0.385) @ rot(30, 0, 0), raw)
        add(vm.lathe([(0.075, 0.0), (0.09, 0.10), (0.11, 0.17), (0.085, 0.175), (0.07, 0.06)], 10), k.fade(STEEL, SOOT, 0.06, 0.16, 1),
            m @ tr(0, 0.02, -0.36) @ rot(-90, 0, 0))

        # Rotor mounts: a knuckle on the shoulder, a fork and a shock absorber.
        for z in (1, -1):
            a, e = Vector((s * 0.58, 0.09, z * 0.50)), Vector((s * 0.86, 0.12, z * 0.695))
            d = (e - a).normalized()
            q = Vector((d.z, 0, -d.x))
            for o in (-0.075, 0.075):
                add(beam([a + q * o, e + q * o * 0.8], [(0.10, 0.075), (0.085, 0.06)], side=(0, 1, 0)), STEEL, flat=True)
            add(vm.tube([a + Vector((0, 0.10, 0)), a.lerp(e, 0.62) + Vector((0, 0.085, 0))], 0.045, 8), SAFETY if z > 0 else RUST)
            add(vm.tube([a.lerp(e, 0.5) + Vector((0, 0.09, 0)), e + Vector((0, 0.06, 0))], 0.024, 6), FANG, role=raw)

    # Spine: vertebrae with lit gaps between them.
    for i in range(6):
        t = i / 5
        z, y = lerp(0.70, -0.80, t), 0.555 - 0.20 * max(0.0, t - 0.45) / 0.55 - 0.06 * max(0.0, 0.2 - t) / 0.2
        add(k.block(0.17, 0.13, 0.19, 0.02, (0.55, 0.55)), STEEL, tr(0, y, z) @ rot(-8, 0, 0), flat=True)
        if i < 5:
            lit(k.bar(0.085, 0.06, 0.10), tr(0, y - 0.015 - 0.015 * (i > 2), z - 0.15))
    # Neck: a collar of hoses into the head.
    add(k.block(0.62, 0.34, 0.20, 0.03), IRON, tr(0, 0.02, 0.93), flat=True)
    for s in (-1, 1):
        for x, c in ((0.33, RUST), (0.42, SOOT)):
            add(vm.tube([(s * x, -0.20, 0.62), (s * (x + 0.05), -0.22, 0.82), (s * (x - 0.04), -0.10, 1.0)], 0.038, 6), c)

    # Belly: a tank round the lift thruster and the arms' cross shaft.
    add(vm.lathe([(0.30, 0.04), (0.38, 0.0), (0.38, -0.07), (0.33, -0.09), (0.30, -0.05)], 14, False, False), IRON, tr(0, -0.34, 0.12))
    add(disc(0.085, 0.70, 8), STEEL, tr(0, -0.25, 0.55))
    # Tail: the winch, its cable wound on, and a light each side of the boom.
    m = tr(0, 0.10, -1.06)
    add(disc(0.095, 0.30, 10), FANG, m)
    for i in range(4):
        add(vm.moved(vm.torus(0.093, 0.022, 10, 4), rot(0, 0, 90)), SOOT, m @ tr(-0.09 + i * 0.06, 0, 0), raw)
    for s in (-1, 1):
        add(disc(0.15, 0.05, 10), OCHRE, m @ tr(s * 0.17, 0, 0))
        add(disc(0.05, 0.09, 6), IRON, m @ tr(s * 0.18, 0, 0))
        add(beam([(s * 0.17, 0.02, -0.80), (s * 0.18, 0.08, -1.06)], [(0.05, 0.16), (0.05, 0.10)]), IRON, flat=True)
        lit(k.bar(0.10, 0.07, 0.04), tr(s * 0.33, 0.03, -0.905) @ rot(0, s * -24, 0))
        # Hangers for the pod.
        add(beam([(s * 0.36, -0.10, -0.52), (s * 0.33, -0.34, -0.55)], [(0.05, 0.12), (0.05, 0.09)]), STEEL, flat=True)


def vent(b, key, s):
    """The lid over an engine vent, hinged at its front edge (-x opens it)."""
    add = adder(b, "vent_" + key)
    m = tr(0, 0.04, 0) @ rot(-13, 0, s * -15)
    add(k.block(0.34, 0.045, 0.24, 0.014, (0.86, 0.86)), worn(OCHRE if s < 0 else RUST, 0.7), m @ tr(0, 0.015, -0.115), flat=True)
    add(disc(0.03, 0.30, 6), IRON, m)


def fin(b, key, s):
    add = adder(b, "fin_" + key)
    warn = Stripes((0, 0.35, 1.0), 0.17, SAFETY, off=0.3)
    o = [(0.10, -0.02), (0.02, 0.16), (-0.20, 0.44), (-0.36, 0.50), (-0.30, 0.22), (-0.22, 0.02)]
    add(warn.cut(facing(o, 0.085, 0.02)), warn, rot(0, s * 6, s * -24), flat=True)
    add(vm.moved(vm.cylinder(0.05, 0.05, 0.28, 7), rot(-90, 0, 0) @ tr(0, -0.05, 0)), IRON)


# ---------------------------------------------------------------- head

def head(b, raw, hot):
    add = adder(b, "Head")
    # A dark skull, plated over.
    add(k.shard([(x * s, y, z) for s in (-1, 1) for x, y, z in ((0.36, 0.17, -0.18), (0.44, 0.0, -0.16), (0.32, -0.15, -0.12), (0.34, 0.15, 0.08),
                                                             (0.40, 0.0, 0.10), (0.27, -0.17, 0.13))], 0.02), SOOT, flat=True)
    for s in (-1, 1):
        # Brow: a heavy horned hood, low in the middle, high at the horns.
        brow = [(0.015, 0.33, -0.12), (0.015, 0.29, 0.30), (0.015, 0.20, 0.33), (0.25, 0.285, 0.30), (0.25, 0.20, 0.31), (0.50, 0.35, 0.06), (0.52, 0.21, 0.09),
                (0.50, 0.34, -0.14), (0.52, 0.22, -0.16), (0.015, 0.22, -0.12)]
        add(k.shard([(x * s, y, z) for x, y, z in brow], 0.016), worn(OCHRE, 0.7), flat=True)
        horn = [Vector((s * x, y, z)) for x, y, z in ((0.46, 0.27, 0.02), (0.60, 0.33, 0.04), (0.69, 0.43, 0.10), (0.71, 0.55, 0.18))]
        add(vm.tube(horn, 0.07, 7, [0.085, 0.07, 0.045, 0.008]), k.fade(IRON, FANG, 0.30, 0.42, 1))
        # Cheeks: iron guards that frame the eye, cut by a lit slit.
        cheek = [(0.27, 0.13, 0.25), (0.50, 0.19, 0.12), (0.52, 0.0, 0.10), (0.44, -0.18, 0.12), (0.24, -0.20, 0.25), (0.23, -0.05, 0.29), (0.40, 0.0, 0.0), (0.46, 0.16, -0.05), (0.40, -0.16, -0.02)]
        add(k.shard([(x * s, y, z) for x, y, z in cheek], 0.014), worn(IRON, 0.7), flat=True)
        o = [(-0.10, -0.025), (0.09, -0.02), (0.12, 0.025), (-0.08, 0.02)]
        o = o if s > 0 else [(-x, y) for x, y in o][::-1]
        add(k.plate(o, 0.05, 0.006), "FFFFFF", tr(s * 0.375, 0.035, 0.215) @ rot(0, s * 27, s * 24), hot, ao=False, flat=True)
        # Upper teeth, and one long fang outside each corner of the mouth.
        for x, h, w in ((0.07, 0.11, 0.10), (0.18, 0.12, 0.10), (0.335, 0.24, 0.13)):
            z = 0.275 - x * 0.42
            add(tooth(h, w, 0.10, 0.02), FANG, tr(s * x, -0.19, z) @ rot(180, s * 18, 0), raw, flat=True)
    add(k.sweep([(-0.31, -0.165, 0.13), (-0.16, -0.165, 0.205), (0, -0.165, 0.235), (0.16, -0.165, 0.205), (0.31, -0.165, 0.13)], (0, 1, 0), k.chamfered(0.07, 0.09, 0.014)),
        IRON, flat=True)
    # The socket: a ribbed ring standing out of the face.
    m = tr(0, 0.04, 0.17) @ rot(90, 0, 0)
    add(vm.lathe([(0.17, -0.10), (0.235, -0.10), (0.25, 0.03), (0.215, 0.055), (0.175, 0.01)], 20, False, False), IRON, m)

    # The eye itself: a lens in rings, so it can swell inside its socket.
    eye, e = b.bone("Eye"), "Eye"
    b.add(vm.lathe([(0.165, -0.05), (0.16, 0.02), (0.125, 0.075), (0.07, 0.10), (0.0, 0.11)], 18), "part:0/6/6/0", eye, at=e, local=rot(90, 0, 0), ao=False)
    # Shutters: two curved lids round the lens, the top one low in a scowl.
    for name, p0, p1, c in (("lid_top", 24, 88, STEEL), ("lid_bottom", -88, -42, IRON)):
        lid = adder(b, name)
        grid = []
        for i in range(11):
            yaw = math.radians(-84 + 168 * i / 10)
            col = []
            for j in range(4):
                p = math.radians(lerp(p0, p1, j / 3))
                col.append((0.215 * math.sin(yaw) * math.cos(p), 0.215 * math.sin(p), 0.215 * math.cos(yaw) * math.cos(p)))
            grid.append(col)
        for sheet in k.shell(grid, 0.025):
            lid(sheet, c)

    # Jaw: an excavator bucket with a striped lip and teeth that interlock.
    jaw = adder(b, "jaw")
    warn = Stripes((1, 0.5, 0), 0.16, OCHRE)
    for s in (-1, 1):
        jaw(beam([(s * 0.37, 0.02, -0.02), (s * 0.37, -0.19, 0.08), (s * 0.25, -0.25, 0.27)], [(0.06, 0.12), (0.06, 0.13), (0.06, 0.11)]), STEEL, flat=True)
        jaw(disc(0.065, 0.07, 8, s * 0.40), IRON)
    jaw(k.shard([(s * x, y, z) for s in (-1, 1) for x, y, z in ((0.33, -0.22, 0.05), (0.22, -0.29, 0.08), (0.24, -0.24, 0.26), (0.18, -0.30, 0.23))], 0.012), SOOT, flat=True)
    lip = k.shard([(s * x, y, z) for s in (-1, 1) for x, y, z in ((0.28, -0.20, 0.255), (0.15, -0.20, 0.36), (0.23, -0.32, 0.23), (0.11, -0.33, 0.31), (0.24, -0.21, 0.20))], 0.012)
    jaw(warn.cut(lip), warn, flat=True)
    for x, h, w in ((0.0, 0.10, 0.09), (0.125, 0.11, 0.09), (0.235, 0.12, 0.09)):
        for s in ((-1, 1) if x else (1,)):
            jaw(tooth(h, w, 0.08, -0.01), FANG, tr(s * x, -0.20, 0.28 - x * 0.36) @ rot(0, s * 18, 0), raw, flat=True)


# ---------------------------------------------------------------- rotors

def duct(b, key, cx, cz, team):
    add = adder(b, key)
    out = math.degrees(math.atan2(cx, cz))   # away from the hull
    # Shroud: a deep ring with a lit throat, armored on the outside.
    prof = [(0.385, -0.12), (0.44, -0.11), (0.462, -0.02), (0.462, 0.05), (0.435, 0.095), (0.40, 0.095), (0.375, 0.05), (0.375, -0.08), (0.385, -0.12)]
    add(vm.lathe(prof, 24, False, False), k.fade(IRON, SAND, 0.03, 0.06, 1))
    add(hoop(0.378, 0.028, 0.05, 24, 0.008), "FFFFFF", tr(0, 0.062, 0), team, ao=False)
    front = cz > 0
    warn = Stripes((1, 0, 0.35), 0.17)
    for i, a in enumerate((-62, 0, 62)):
        guard = arc(0.468, out + a - 27, out + a + 27, 0.075, 0.17, 5, 0.018)
        if front and i == 1:
            add(warn.cut(guard), warn, tr(0, -0.01, 0), flat=True)
        else:
            add(guard, worn(OCHRE if front else RUST, 0.7), tr(0, -0.01, 0), flat=True)
    # Clamp where the mount bites the shroud.
    add(k.block(0.24, 0.20, 0.10, 0.02), IRON, rot(0, out + 180, 0) @ tr(0, -0.01, 0.455), flat=True)
    # Motor on three vanes, under the blades.
    add(vm.lathe([(0.0, -0.15), (0.06, -0.14), (0.10, -0.09), (0.09, -0.03), (0.0, -0.03)], 10), SOOT)
    for i in range(3):
        add(k.bar(0.30, 0.07, 0.035), STEEL, rot(0, out + 30 + i * 120, 0) @ tr(0.23, -0.08, 0))
    rotor = adder(b, b.path(key) + "/2")
    for i in range(4):
        m = rot(0, i * 90, 0)
        rotor(blade(0.05, 0.27, 0.085, 0.12, 0.022, 15, 0.01), IRON, m, flat=True)
        rotor(blade(0.262, 0.355, 0.12, 0.10, 0.024, 15, 0.012), SAFETY, m, flat=True)
    rotor(vm.lathe([(0.0, 0.10), (0.04, 0.085), (0.075, 0.035), (0.08, -0.02), (0.0, -0.02)], 10), k.fade(OCHRE, FANG, 0.05, 0.08, 1))


# ---------------------------------------------------------------- arms

def arm(b, key, s):
    add = adder(b, "arm_" + key)
    # Shoulder drum, ram-driven upper arm, elbow, forearm.
    add(disc(0.145, 0.22, 12), IRON)
    add(disc(0.10, 0.06, 6, s * 0.13), SAFETY)
    add(beam([(0, 0.0, 0.0), (0, -0.17, -0.06), (0, -0.32, -0.07)], [(0.17, 0.21), (0.19, 0.20), (0.14, 0.15)]), worn(OCHRE, 0.8), flat=True)
    add(disc(0.09, 0.20, 10), IRON, tr(0, -0.33, -0.06))
    add(beam([(0, -0.30, -0.07), (0, -0.45, 0.05), (0, -0.585, 0.15)], [(0.12, 0.13), (0.15, 0.17), (0.11, 0.12)]), worn(SAND if s < 0 else OCHRE, 0.7), flat=True)
    add(vm.tube([(0, -0.02, 0.13), (0, -0.23, 0.12)], 0.052, 8), SOOT)
    add(vm.tube([(0, -0.20, 0.12), (0, -0.44, 0.13)], 0.028, 6), FANG)
    add(vm.tube([(s * 0.09, -0.06, -0.09), (s * 0.12, -0.30, -0.15), (s * 0.09, -0.50, 0.02)], 0.025, 5), RUST if s < 0 else SOOT)
    # Claw: a turntable and a palm the three talons hinge on.
    claw = adder(b, "claw_" + key)
    claw(vm.cylinder(0.105, 0.105, 0.06, 12), SAFETY, tr(0, -0.005, 0))
    claw(k.block(0.32, 0.11, 0.24, 0.022, (0.7, 0.8)), IRON, tr(0, -0.055, 0), flat=True)
    for i in range(3):
        t = adder(b, "talon_%s%d" % (key, i))
        m = rot(0, (-14, 14, 180)[i], 0)
        t(disc(0.055, 0.13, 8), IRON, m)
        t(beam([(0, 0.01, 0.0), (0, -0.09, 0.075), (0, -0.20, 0.085)], [(0.10, 0.09), (0.10, 0.10), (0.075, 0.075)]), STEEL, m, flat=True)
        t(beam([(0, -0.18, 0.087), (0, -0.28, 0.055), (0, -0.36, -0.02)], [(0.075, 0.07), (0.055, 0.055), (0.012, 0.012)]), FANG, m, flat=True)


# ---------------------------------------------------------------- load

def pod(b, loot):
    """The strongbox: what everyone is fighting it for."""
    add = adder(b, "pod")
    m = tr(0, -0.20, 0)
    add(k.block(0.52, 0.32, 0.52, 0.03), worn("D2A23E", 0.25), m, flat=True)
    for x in (-1, 1):
        for z in (-1, 1):
            add(k.block(0.09, 0.35, 0.09, 0.015), IRON, m @ tr(x * 0.24, 0, z * 0.24), flat=True)
    add(k.block(0.56, 0.05, 0.56, 0.012), IRON, m @ tr(0, -0.16, 0), flat=True)
    for a in range(4):
        add(k.block(0.24, 0.065, 0.035, 0.01), "FFFFFF", m @ rot(0, a * 90, 0) @ tr(0, 0.05, 0.262), loot, ao=False, flat=True)


def hook(b):
    add = adder(b, "hook")
    add(vm.tube([(0, 0.08, 0), (0, -0.22, 0)], 0.02, 5), SOOT)
    add(k.block(0.11, 0.13, 0.11, 0.02, (0.6, 0.6)), SAFETY, tr(0, -0.26, 0), flat=True)
    add(vm.tube([(0, -0.31, 0), (0, -0.38, 0.03), (0, -0.46, 0.005), (0, -0.47, -0.08), (0, -0.40, -0.125)], 0.03, 6, [0.032, 0.036, 0.036, 0.028, 0.008]), STEEL)
