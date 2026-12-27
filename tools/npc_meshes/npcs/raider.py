"""Raider (the Raider pack, visuals/raider_model.gd): a hunched scavenger robot
on bird legs, built from stolen hull plate. Made by Opus 5.6 (Dec 2026).

A beaked helm with a hot slit visor and a toothed jaw, a torn cloth cowl and
cloak with scrap scales bolted on, a punch cleaver cut from a hull plate on
its right arm and a hook claw on its left. The captain (raider_leader, same
script) is broader, with horns, spiked pauldrons, a hatch-cover buckler and a
torn salvage banner.

Every painted piece uses one white paint and brings its own color, so each
node costs one surface, plus one for its ember parts.

Pivots: Body (hips; bobs), the torso under it (hunched 18 degrees), Cloak with
CloakL / CloakR, Head with Visor (RaiderAnim scales it), Jaw and Antenna,
ArmR / ArmL and their forearms, Claw, LegL / LegR with Knee and Foot, Tabard,
and the captain's Banner with its Flag. The reactor core hangs on the chest
ember mote, which pulses.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

PAINT = "rgb:FFFFFF"
IRON, SOOT, STEEL = "5C5450", "2A2523", "8C8682"
PLATE, PLATE_DARK, OCHRE = "C3AE8E", "927C62", "C08B39"
CLOTH, CLOTH_DARK, DUST = "865638", "523425", "AE8A64"
BLADE, HONED, LEATHER, BRASS = "9BA1A8", "D9DCDD", "5C4333", "A98348"


def col(hexa, wear=0.07):
    """A paint with a little uneven wear, so big plates do not look printed."""
    c = k.srgb(hexa)

    def fn(co):
        n = math.sin(co.x * 31 + co.y * 17) * math.sin(co.y * 23 - co.z * 29)
        return tuple(min(1.0, v * (1.0 + wear * n)) for v in c)
    return fn


def fade(top, low, y0, y1):
    """From `top` at y0 down to `low` at y1 (cloth that drags in the dust)."""
    a, b = k.srgb(top), k.srgb(low)

    def fn(co):
        t = smoothstep(y0, y1, co.y) if y1 > y0 else 1.0 - smoothstep(y1, y0, co.y)
        return tuple(a * (1 - t) + b * t)
    return fn


def aim(d):
    """Turns a shape built down -Y so it points along `d` in the YZ plane."""
    return rot(-math.degrees(math.atan2(d[2], -d[1])), 0, 0)


def sheet(outside, inside):
    """One closed skin from a shell's two halves, so its ink outline has no gaps."""
    bm = vm.merge(outside, inside)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def cloth(points, thick=0.014):
    return sheet(*k.shell(points, thick))


def hide(width, length, cols, rows, folds, tear, out=0.05, wrap=0.0, phase=0.0):
    """A hanging torn cloth: x across, y down from 0, folds that deepen toward
    a hem cut in uneven teeth. `wrap` pulls the outer edge forward."""
    g = []
    for i in range(cols):
        u = i / (cols - 1)
        # Teeth of uneven length: one column long, the next short.
        cut = 1.0 - tear * (0.55 + 0.45 * math.sin(i * 2.4 + phase * 3)) * (i % 2) - tear * 0.5 * (0.5 + 0.5 * math.sin(i * 1.3 + phase))
        row = []
        for j in range(rows):
            t = j / (rows - 1)
            f = math.sin((u * folds + phase) * math.pi * 2) * 0.026 * (0.25 + t)
            x = width * u * (1.0 + 0.22 * t)
            row.append((x, -length * cut * t, f - out * math.sin(t * math.pi * 0.5) + wrap * u * u))
        g.append(row)
    return g


def arc_plate(x0, x1, r0, r1, a0, a1, thick=0.022, cols=9, lip=0.012, cz=0.0):
    """A plate bent round the X axis (a pauldron lame), 0 degrees on top."""
    g = []
    for i in range(cols):
        a = math.radians(lerp(a0, a1, i / (cols - 1)))
        g.append([(lerp(x0, x1, t), (lerp(r0, r1, t) + e) * math.cos(a), cz + (lerp(r0, r1, t) + e) * math.sin(a) * 1.08)
                  for t, e in ((0, 0), (0.5, 0.008), (0.86, 0.0), (1.0, lip))])
    return sheet(*k.shell(g, thick))


def yz(outline, depth, w=0.008):
    """A flat plate standing in the YZ plane; outline points are (z, y)."""
    return vm.moved(k.plate(outline, depth, w), rot(0, -90, 0))


def bolt(r=0.016, h=0.014):
    return vm.ellipsoid(r, r, h, 6, 4)


def pipe_x(r, x0, x1, segs=12, bevel=0.012):
    """A cylinder along X from x0 to x1, its rims cut by `bevel`."""
    return vm.moved(rings([(r - bevel, 0), (r, bevel), (r, abs(x1 - x0) - bevel), (r - bevel, abs(x1 - x0))], segs), tr(min(x0, x1), 0, 0) @ rot(0, 0, -90))


def rings(profile, segs, sx=1.0, sz=1.0, cz=None):
    """Spins (radius, y) points round Y without vm.loft's extra rings; `cz`
    gives each ring's own shift forward."""
    bm = bmesh.new()
    loops = [[bm.verts.new((r * sx * math.cos(2 * math.pi * i / segs), y, (cz[j] if cz else 0.0) + r * sz * math.sin(2 * math.pi * i / segs)))
              for i in range(segs)] for j, (r, y) in enumerate(profile)]
    for p, q in zip(loops, loops[1:]):
        for i in range(segs):
            m = (i + 1) % segs
            bm.faces.new((p[i], p[m], q[m], q[i]))
    bm.faces.new(loops[0])
    bm.faces.new(list(reversed(loops[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def build(b):
    leader = b.id.endswith("_leader")
    w = 1.18 if leader else 1.0
    ember = "part:0/1/2"
    dye, dye_dark = ("6E4230", "3E2720") if leader else (CLOTH, CLOTH_DARK)

    def add(node, bm, paint, local=None, flat=False, ao=True):
        b.add(bm, PAINT, b.bone(node), at=b.path(node), local=local, color=paint if callable(paint) else col(paint), flat=flat, ao=ao)

    def lit(node, bm, local=None, role=ember):
        b.add(bm, role, b.bone(node), at=b.path(node), local=local, ao=False, flat=True)

    hips(add, w, leader)
    torso(add, lit, w, leader, dye, dye_dark)
    cloak(add, w, leader, dye, dye_dark)
    head(add, lit, leader)
    for s, side in ((1, "r"), (-1, "l")):
        arm(add, side, s)
        leg(add, side, s)
    cleaver(add, lit, leader)
    if leader:
        buckler(add, lit)
        banner(add, lit, dye, dye_dark)
    else:
        claw(add)

    # Loose things on the belt.
    n = 9
    g = [[(x * 0.16 * (1 + 0.15 * t), -t * 0.36 * (1.0 - 0.22 * (i % 2) - 0.10 * math.sin(i * 1.7)), 0.012 * math.sin(i * 1.6) * (0.4 + t) + 0.02 * t)
          for t in (0, 0.25, 0.5, 0.75, 1.0)] for i, x in enumerate(j / (n - 1) - 0.5 for j in range(n))]
    add("Tabard", cloth(g), fade(dye, DUST, -0.12, -0.36))
    add("Tabard", k.plate([(-0.075, 0.03), (-0.06, -0.10), (0.0, -0.145), (0.06, -0.10), (0.075, 0.03)], 0.024, 0.006), PLATE, tr(0, 0, 0.022), flat=True)
    for x in (-0.045, 0.045):
        add("Tabard", bolt(), STEEL, tr(x, 0.005, 0.036))

    # Trophies chained to its edge: a gear and a spent cell.
    m = tr(-0.105 * w, 0, -0.005)
    add("Tabard", vm.tube([(0, 0.02, 0), (-0.010, -0.06, 0.005), (-0.006, -0.12, 0.01)], 0.011, 4), STEEL, m)
    add("Tabard", k.gear(0.050, 0.022, 6, 0.02, 0.013), BRASS, m @ tr(-0.010, -0.165, 0.012) @ rot(0, -30, 8), flat=True)
    add("Tabard", vm.tube([(0.100 * w * 2, 0.01, 0), (0.102 * w * 2, -0.06, 0.006)], 0.009, 4), STEEL, m)
    add("Tabard", vm.cylinder(0.025, 0.025, 0.080, 8), OCHRE, m @ tr(0.102 * w * 2, -0.135, 0.008))

    # The reactor core hangs on the chest ember mote, which pulses, so it beats.
    mote = [q["path"] for q in b.rig["nodes"]
            if q["path"].startswith("0/1/") and q["path"].count("/") == 2 and q.get("mesh") == "SphereMesh"]
    lit(mote[-1], vm.ellipsoid(0.060, 0.060, 0.040, 12, 7))


def hips(add, w, leader):
    add("Body", rings([(0.07, -0.13), (0.12, -0.06), (0.170, 0.02), (0.155, 0.09)], 14, w, 0.8), IRON, None)
    # The belt, its buckle and two pouches.
    add("Body", vm.band(0.0, 0.065, 0.195 * w, 0.158, 3.0, 0.03, 20), LEATHER)
    add("Body", k.block(0.10, 0.085, 0.035, 0.012), BRASS, tr(0, 0.034, 0.165), flat=True)
    for x, z, yaw in ((0.145, 0.135, 40), (0.10, -0.15, 165)):
        add("Body", k.block(0.095, 0.10, 0.06, 0.016, (1.0, 0.8)), LEATHER, tr(x * w, -0.005, z) @ rot(0, yaw, 0), flat=True)
        add("Body", k.block(0.10, 0.035, 0.068, 0.010), "7A5A42", tr(x * w, 0.04, z) @ rot(0, yaw, 0), flat=True)
    # Hip hubs and hanging side plates.
    for s in (-1, 1):
        add("Body", pipe_x(0.075, s * 0.11 * w, s * 0.225 * w, 14), STEEL, tr(0, -0.03, 0))
        o = [(-0.085, 0.05), (0.085, 0.05), (0.10, -0.08), (0.045, -0.19), (-0.045, -0.17), (-0.10, -0.06)]
        add("Body", yz(o, 0.028, 0.008), PLATE if s > 0 else PLATE_DARK, tr(s * 0.232 * w, 0.02, -0.01) @ rot(0, 0, s * 13), flat=True)
        for z in (-0.05, 0.05):
            add("Body", vm.ellipsoid(0.013, 0.016, 0.016, 6, 4), STEEL, tr(s * 0.247 * w, 0.03, z - 0.01))
    add("Body", k.plate([(-0.10, 0.03), (-0.075, -0.13), (0.0, -0.18), (0.075, -0.13), (0.10, 0.03)], 0.026, 0.008), PLATE_DARK,
        tr(0, 0.0, -0.165) @ rot(9, 0, 0), flat=True)
    # A ribbed waist joins hips and chest.
    prof = [(0.108 + 0.032 * (i % 2), 0.075 + 0.023 * i) for i in range(9)]
    add("Body", rings(prof, 14, 1.15 * w, 0.9, [0.006 * i for i in range(9)]), IRON)


def torso(add, lit, w, leader, dye, dye_dark):
    t = "0/1"
    body = k.Skin([(0.10, 0.125 * w, 0.105), (0.17, 0.17 * w, 0.135), (0.30, 0.235 * w, 0.165), (0.43, 0.27 * w, 0.18), (0.54, 0.245 * w, 0.16), (0.62, 0.15 * w, 0.12)], 2.8)
    add(t, rings([(q[1], q[0]) for q in body.rings[::-1]], 16, 1.0, 0.70), IRON)
    # Two breastplates that do not match, over lapped belly bands.
    for s in (-1, 1):
        lo, hi = (13, 80) if s > 0 else (-80, -13)
        out, back = body.sheet([lo + 12 * (s > 0), lo, lo, lo, lo + 4], [hi - 12 * (s < 0), hi, hi, hi, hi - 4], [0.285, 0.33, 0.40, 0.46, 0.505], 0.040, 0.034, 7)
        add(t, sheet(out, back), PLATE if s > 0 else (PLATE_DARK if leader else OCHRE))
        for deg, y in ((s * 66, 0.44), (s * 66, 0.345), (s * 30, 0.42)):
            p, n = body.around(deg, y, 0.044)
            add(t, bolt(0.017, 0.012), STEEL, k.place(p, n))
    for i in range(2):
        y = 0.165 + 0.058 * i
        out, back = body.sheet(-64, 64, [y - 0.030, y, y + 0.034], 0.026 + 0.004 * i, 0.028, 9)
        add(t, sheet(out, back), PLATE_DARK if i else STEEL)
    # The reactor's bolted ring and dark socket (build() adds the core).
    m = tr(0, 0.34, 0.205) @ rot(90, 0, 0)
    add(t, vm.lathe([(0.074, 0.040), (0.090, 0.040), (0.104, 0.015), (0.104, -0.05)], 14, False, False), STEEL, m)
    add(t, rings([(0.080, 0.0), (0.080, 0.022)], 12), SOOT, m)
    for s in (-1, 1):
        add(t, vm.tube([(s * 0.085, 0.29, 0.19), (s * 0.16 * w, 0.235, 0.185), (s * 0.235 * w, 0.24, 0.09), (s * 0.24 * w, 0.32, -0.04)], 0.021, 7), SOOT)
    # Neck bellows.
    add(t, rings([(0.066 + 0.026 * (i % 2), 0.585 + 0.020 * i) for i in range(7)], 10, cz=[0.03 + 0.011 * i for i in range(7)]), IRON)
    # The cowl: a wound cloth collar, deep in front and torn along the edge.
    g = []
    for i in range(25):
        a = 2 * math.pi * i / 24
        s, c = math.sin(a), math.cos(a)
        fold = math.sin(a * 5 + 0.6) * 0.012
        torn = 0.035 * (i % 2) + 0.02 * math.sin(a * 3)
        front = max(0.0, c)
        g.append([((r + fold * q) * s * w ** 0.7, y - drop * front, 0.02 + (r * (0.80 + 0.16 * front) + fold * q) * c)
                  for r, y, drop, q in ((0.120, 0.645, 0.05, 0), (0.165, 0.685, 0.06, 1), (0.225, 0.655, 0.07, 1.4), (0.262, 0.585, 0.08, 1.8), (0.285, 0.530 + torn, 0.07, 2.0))])
    add(t, cloth(g, 0.02), fade(dye, dye_dark, 0.60, 0.70))
    # Pauldrons: lapped hull strips bent over the shoulder.
    for s in (-1, 1):
        big = 1.18 if leader else (1.12 if s > 0 else 0.92)
        n = 3 if s > 0 or leader else 2
        m = tr(s * 0.275 * w, 0.505, 0.0) @ rot(0, 0, s * -13)
        for i in range(n):
            r = (0.150 - 0.024 * i) * big
            add(t, arc_plate(s * (0.0 + 0.062 * i) * big, s * (0.076 + 0.062 * i) * big, r, r - 0.006, -98 + 6 * i, 98 - 6 * i, 0.024, 9),
                (PLATE, PLATE_DARK, PLATE)[i] if s > 0 or leader else (PLATE_DARK, STEEL)[i], m)
        for a in (-50, 50):
            q = math.radians(a)
            r = 0.158 * big
            add(t, bolt(0.017, 0.013), STEEL, m @ k.place((s * 0.03, r * math.cos(q), r * 1.08 * math.sin(q)), (0, math.cos(q), math.sin(q))))
        if leader:
            for z, h in ((-0.075, 0.17), (0.075, 0.21)):
                p = m @ tr(s * 0.12, 0.135, z) @ rot(z * 180, 0, s * -28)
                add(t, vm.lathe([(0.046, 0), (0.046, 0.035), (0.036, 0.05)], 8, True, True), SOOT, p)
                lit(t, rings([(0.036, 0), (0.024, h * 0.45), (0.002, h)], 6), p @ tr(0, 0.04, 0))


def cloak(add, w, leader, dye, dye_dark):
    """Two halves that part down the back, each on its own pivot, with scrap
    scales bolted over the shoulders."""
    long = 0.80 if leader else 0.66
    paint = fade(dye, DUST, -long * 0.45, -long)
    for s, name in ((1, "CloakR"), (-1, "CloakL")):
        g = [[(s * (x - 0.145 * w), y, z) for x, y, z in row] for row in hide(0.33 * w, long * (0.92 if s > 0 else 1.0), 13, 6, 2.2, 0.20, 0.05, 0.13, 0.3 * s)]
        add(name, cloth(g), paint)
        for j in range(2):
            for i in range(2):
                x = s * (-0.092 + 0.105 * i + 0.045 * j) * w
                o = [(-0.054 * w, 0.03), (-0.050 * w, -0.09), (-0.012, -0.125), (0.034 * w, -0.10), (0.054 * w, 0.03)]
                c = ((PLATE, STEEL), (PLATE_DARK, OCHRE if s < 0 else PLATE))[j][i]
                z = -0.046 - 0.012 * (1 - j) - 0.010 * i
                add(name, k.plate(o, 0.022, 0.006), c, tr(x, 0.005 - 0.115 * j, z) @ rot(6, 180, s * (i * 8 - 3)), flat=True)
                add(name, bolt(0.014, 0.012), SOOT, tr(x, 0.010 - 0.115 * j, z - 0.020))


def head(add, lit, leader):
    # Skull, then a peaked helm plate over it that runs out into a brow.
    add("Head", vm.loft([(-0.15, 0.050, 0.055, 2.6, 0, -0.085), (-0.09, 0.098, 0.080, 2.8, 0, -0.080), (0.03, 0.112, 0.082, 2.8, 0, -0.075), (0.125, 0.095, 0.060, 2.8, 0, -0.070)],
                        10, cap0=0.3, cap1=0.1), IRON, rot(90, 0, 0))
    g = []
    for i in range(13):
        a = math.radians(lerp(-104, 104, i / 12))
        ridge = 0.030 * max(0.0, 1.0 - abs(i - 6) / 1.5)
        g.append([(rx * math.sin(a) * (1.0 + 0.10 * abs(math.sin(a))), y + (ry + ridge * f) * math.cos(a), z - 0.055 * abs(math.sin(a)) ** 2 * (f - 0.4))
                  for z, rx, ry, y, f in ((-0.215, 0.085, 0.075, 0.115, 1.2), (-0.13, 0.142, 0.120, 0.105, 1.2), (-0.01, 0.160, 0.135, 0.100, 1.0),
                                          (0.10, 0.152, 0.110, 0.095, 1.0), (0.185, 0.140, 0.072, 0.097, 1.3))])
    add("Head", sheet(*k.shell(g, 0.022)), PLATE)
    add("Head", yz([(0.15, 0.165), (0.05, 0.255), (-0.10, 0.285), (-0.255, 0.235), (-0.20, 0.185), (-0.05, 0.215)][::-1], 0.030, 0.008), STEEL if leader else OCHRE, flat=True)
    # The slit sits in a black recess.
    add("Head", k.block(0.265, 0.095, 0.10, 0.015), SOOT, tr(0, 0.108, 0.098), flat=True)
    eye = vm.slab([(-0.122, 0.034), (-0.116, -0.004), (-0.012, -0.034), (0.012, -0.034), (0.116, -0.004), (0.122, 0.034), (0.0, 0.000)], 0.034, 0.005, 1)
    lit("Visor", vm.deform(eye, lambda p: Vector((p.x, p.y, p.z - 1.6 * p.x ** 2 + 0.008))), role="part:Visor")
    # The beak: a hooked upper bill with nostril slots, cheek guards.
    add("Head", k.sweep([(0, 0.052, 0.10), (0, 0.040, 0.19), (0, 0.010, 0.265), (0, -0.050, 0.300)], (1, 0, 0),
                        [k.chamfered(0.215, 0.105, 0.030), k.chamfered(0.165, 0.092, 0.028), k.chamfered(0.095, 0.066, 0.022), k.chamfered(0.022, 0.020, 0.006)]), PLATE_DARK, flat=True)
    for s in (-1, 1):
        for i in range(2):
            add("Head", k.bar(0.012, 0.030, 0.030), SOOT, tr(s * (0.086 - 0.020 * i), 0.042 - 0.010 * i, 0.160 + 0.042 * i) @ rot(0, s * 20, 0))
        add("Head", pipe_x(0.052, s * 0.130, s * 0.172, 12), STEEL, tr(0, 0.075, -0.03))
        add("Head", pipe_x(0.026, s * 0.160, s * 0.186, 8, 0.006), BRASS, tr(0, 0.075, -0.03))
        add("Head", vm.tube([(s * 0.150, 0.05, -0.05), (s * 0.150, -0.03, -0.09), (s * 0.090, -0.085, -0.07)], 0.015, 6), SOOT)
    # The jaw: a scoop with scrap teeth, hinged under the ears.
    g = []
    for i in range(11):
        a = math.radians(lerp(-90, 90, i / 10))
        x, z = math.sin(a), math.cos(a)
        g.append([(0.118 * x, -0.005, 0.02 + 0.185 * z ** 0.8), (0.112 * x, -0.045, 0.015 + 0.175 * z ** 0.8), (0.070 * x, -0.078, 0.005 + 0.120 * z ** 0.8)])
    add("Jaw", sheet(*k.shell(g, 0.020)), STEEL)
    add("Jaw", k.block(0.13, 0.024, 0.13, 0.006), SOOT, tr(0, -0.060, 0.055), flat=True)
    for a in (-52, -24, 24, 52):
        q = math.radians(a)
        add("Jaw", vm.cylinder(0.017, 0.002, 0.055, 5), "E6DAC0", tr(0.106 * math.sin(q), -0.012, 0.015 + 0.180 * math.cos(q) ** 0.8) @ rot(-14 * math.cos(q), 0, 14 * math.sin(q)))
    if leader:
        for s in (-1, 1):
            path = [(s * 0.115, 0.165, -0.02), (s * 0.205, 0.225, -0.01), (s * 0.262, 0.315, -0.03), (s * 0.262, 0.415, -0.09), (s * 0.215, 0.490, -0.165)]
            add("Head", vm.tube(path, 0.05, 9, [0.056, 0.050, 0.040, 0.026, 0.004]), fade("E3D5B8", "7A6148", 0.42, 0.17))
            add("Head", vm.torus(0.052, 0.016, 12, 5), SOOT, tr(s * 0.150, 0.190, -0.016) @ rot(0, 0, s * -56))
            add("Head", vm.torus(0.046, 0.012, 12, 5), BRASS, tr(s * 0.232, 0.262, -0.018) @ rot(-8, 0, s * -36))
    else:
        add("Antenna", vm.cylinder(0.030, 0.024, 0.045, 8, 0.008), SOOT, tr(0, -0.015, 0))
        add("Antenna", vm.tube([(0, 0.02, 0), (0.012, 0.14, -0.015), (0.034, 0.265, -0.045)], 0.011, 5, [0.013, 0.011, 0.008]), STEEL)
        add("Antenna", k.plate([(0, 0.0), (-0.115, -0.018), (-0.075, 0.022), (-0.12, 0.062), (0, 0.075)][::-1], 0.012, 0.003), CLOTH, tr(0.018, 0.145, -0.022) @ rot(0, -75, -8), flat=True)
        lit("Antenna", vm.ellipsoid(0.030, 0.034, 0.030, 8, 6), tr(0.034, 0.280, -0.047))


def arm(add, side, s):
    a = "arm_" + side
    add(a, vm.ellipsoid(0.092, 0.092, 0.092, 10, 6), SOOT)
    add(a, rings([(0.056, -0.03), (0.070, -0.12), (0.058, -0.24), (0.046, -0.34)], 10), IRON, tr(s * 0.012, 0, 0))
    add(a, k.block(0.030, 0.17, 0.105, 0.010, (1.0, 1.15)), PLATE if s < 0 else PLATE_DARK, tr(s * 0.082, -0.185, 0.0) @ rot(0, 0, s * 4), flat=True)
    add(a, vm.tube([(s * 0.0, -0.08, -0.075), (s * 0.015, -0.32, -0.062)], 0.018, 6), STEEL)
    f = "fore_" + side
    # The elbow hub turns with the forearm, so any bend stays closed.
    add(f, pipe_x(0.062, -0.068, 0.068, 12), STEEL)
    add(f, pipe_x(0.028, -0.080, 0.080, 8, 0.006), BRASS)
    add(f, rings([(0.040, 0.0), (0.060, -0.10), (0.054, -0.24)], 10), IRON)
    # The gauntlet: an outer shell with a flared cuff, and wraps at the wrist.
    g = []
    for i in range(9):
        q = math.radians(lerp(-105, 105, i / 8))
        g.append([(s * r * math.cos(q), y, r * 1.08 * math.sin(q)) for y, r in ((0.015, 0.088), (-0.035, 0.078), (-0.12, 0.075), (-0.185, 0.070))])
    add(f, sheet(*k.shell(g, 0.022)), PLATE if s > 0 else PLATE_DARK)
    add(f, rings([(0.054, -0.190), (0.070, -0.200), (0.058, -0.213), (0.071, -0.226), (0.054, -0.238)], 10), LEATHER)


def cleaver(add, lit, leader):
    """A punch cleaver: the fist holds a crossbar between two rails."""
    f = "fore_r"
    tip = 0.24 + (0.62 if leader else 0.52) + 0.03
    add(f, k.fist(-1, 0.018), LEATHER, tr(0, -0.268, 0.01))
    for x in (-0.062, 0.062):
        add(f, k.block(0.018, 0.21, 0.05, 0.005), STEEL, tr(x, -0.265, 0.01), flat=True)
    add(f, k.block(0.155, 0.045, 0.16, 0.012), SOOT, tr(0, -0.365, 0.03), flat=True)
    top, n = -0.375, tip - 0.375
    y = lambda t: top - n * t
    body = [(-0.055, y(0)), (0.115, y(0)), (0.165, y(0.12)), (0.170, y(0.62)), (0.195, y(0.90)), (0.110, y(1.0)), (0.010, y(0.94)), (0.022, y(0.80)),
            (-0.030, y(0.74)), (-0.012, y(0.56)), (-0.060, y(0.50)), (-0.045, y(0.30)), (-0.085, y(0.24))]
    add(f, yz(body[::-1], 0.046, 0.010), fade(BLADE, "767C84", y(0.6), y(0.05)), flat=True)
    edge = [(0.120, y(0.02)), (0.190, y(0.10)), (0.192, y(0.60)), (0.226, y(0.92)), (0.120, y(1.02)), (0.105, y(0.95)), (0.160, y(0.86)), (0.140, y(0.60)), (0.135, y(0.14))]
    add(f, yz(edge[::-1], 0.030, 0.010), HONED, flat=True)
    lit(f, vm.tube([(0, y(0.10), 0.196), (0, y(0.35), 0.200), (0, y(0.60), 0.200), (0, y(0.91), 0.232), (0, y(1.02), 0.125)], 0.016, 5, [0.006, 0.017, 0.018, 0.016, 0.005]))
    # A riveted repair plate.
    for s in (-1, 1):
        add(f, k.plate([(-0.045, -0.055), (0.050, -0.070), (0.060, 0.050), (-0.035, 0.065)], 0.012, 0.003), OCHRE, tr(s * 0.026, y(0.34), 0.055) @ rot(0, s * 90, 0), flat=True)
        for dz, dy in ((-0.022, 0.035), (0.030, -0.040)):
            add(f, vm.ellipsoid(0.010, 0.012, 0.012, 6, 4), SOOT, tr(s * 0.034, y(0.34) + dy, 0.055 + dz))


def claw(add):
    f = "fore_l"
    add(f, vm.lathe([(0.050, -0.215), (0.072, -0.225), (0.072, -0.265), (0.050, -0.285)], 10, True, True), SOOT)
    for node, z, xs in (("Claw", 1, (-0.036, 0.036)), (f, -1, (0.0,))):
        at = tr() if z > 0 else tr(0, -0.27, -0.05)
        for x in xs:
            add(node, vm.ellipsoid(0.030, 0.030, 0.030, 8, 5), STEEL, at @ tr(x, 0, 0))
            path = [(x, 0, 0), (x * 1.25, -0.070, z * 0.050), (x * 1.35, -0.140, z * 0.046), (x * 1.1, -0.195, z * 0.004)]
            add(node, k.sweep(path, (1, 0, 0), [k.chamfered(*q) for q in ((0.040, 0.046, 0.010), (0.044, 0.054, 0.012), (0.030, 0.036, 0.009), (0.005, 0.005, 0.001))]), fade(HONED, STEEL, -0.16, -0.02), at, flat=True)


def buckler(add, lit):
    """A hatch cover: dished plate, dogged rim, hand wheel, hot boss."""
    f = "fore_l"
    m = tr(-0.085, -0.19, 0.05) @ rot(0, 0, 90)
    c1, c2, c3 = k.srgb(PLATE), k.srgb(OCHRE), k.srgb(SOOT)

    def hazard(co):
        if co.x < 0.02 or math.hypot(co.x, co.z) < 0.115:
            return tuple(c1)
        return tuple(c2 if int(math.degrees(math.atan2(co.z, co.x)) // 45) % 2 else c3)
    add(f, vm.lathe([(0.10, -0.030), (0.225, -0.020), (0.25, 0.0), (0.25, 0.022), (0.205, 0.030), (0.16, 0.044), (0.115, 0.052), (0.06, 0.056)], 16, True, True), hazard, m)
    add(f, vm.torus(0.245, 0.024, 20, 5), STEEL, m @ tr(0, 0.010, 0))
    for i in range(6):
        add(f, k.block(0.044, 0.030, 0.050, 0.008), SOOT, m @ rot(0, i * 60 + 30, 0) @ tr(0, 0.030, 0.232), flat=True)
    add(f, vm.torus(0.115, 0.016, 14, 5), SOOT, m @ tr(0, 0.085, 0))
    for i in range(3):
        add(f, k.block(0.022, 0.018, 0.23, 0.005), SOOT, m @ rot(0, i * 60, 0) @ tr(0, 0.082, 0), flat=True)
    add(f, vm.cylinder(0.050, 0.042, 0.055, 10, 0.008), STEEL, m @ tr(0, 0.045, 0))
    lit(f, vm.ellipsoid(0.036, 0.026, 0.036, 10, 6), m @ tr(0, 0.100, 0))
    # The hand behind it: a closed block with a knuckle row.
    add(f, k.block(0.085, 0.10, 0.10, 0.018, (0.9, 0.85)), LEATHER, tr(0, -0.275, 0.01), flat=True)


def banner(add, lit, dye, dye_dark):
    add("Banner", vm.tube([(0, -0.10, 0), (0, 0.45, 0), (0, 0.90, 0)], 0.022, 7, [0.026, 0.022, 0.018]), STEEL)
    add("Banner", vm.cylinder(0.042, 0.042, 0.07, 8, 0.010), SOOT)
    add("Banner", vm.tube([(0, 0.875, 0.04), (0, 0.87, -0.33)], 0.015, 6), STEEL)
    lit("Banner", vm.lathe([(0.012, 0.88), (0.036, 0.93), (0.002, 1.02)], 6, True, True))
    # Torn cloth in the YZ plane, hung from the crossbar.
    n = 11
    g = [[(0.020 * math.sin(i * 1.15 + 1.5 * t) * (0.3 + t), 0.01 - t * 0.40 * (1.0 - 0.20 * (i % 2) - 0.12 * math.sin(i * 1.4)), -0.005 - 0.29 * i / (n - 1))
          for t in (0, 0.2, 0.4, 0.6, 0.8, 1.0)] for i in range(n)]
    add("Flag", cloth(g, 0.014), fade(dye, DUST, -0.18, -0.40))
    # The pack's mark: a beaked skull with ember eyes, on both faces.
    for s in (-1, 1):
        m = tr(s * 0.030, -0.13, -0.150) @ rot(0, s * 90, 0)
        add("Flag", k.plate([(-0.075, 0.055), (-0.060, -0.015), (0.0, -0.100), (0.060, -0.015), (0.075, 0.055), (0.030, 0.030), (0.0, 0.050), (-0.030, 0.030)], 0.014, 0.003), "E6DAC0", m, flat=True)
        for x in (-0.030, 0.030):
            lit("Flag", k.plate([(-0.016, 0.0), (0.0, -0.014), (0.016, 0.006), (0.0, 0.010)], 0.012, 0.0), m @ tr(x, 0.004, 0.010) @ rot(0, 0, -20 if x > 0 else 20))


def leg(add, side, s):
    lg, kn, ft = "leg_" + side, "knee_" + side, "foot_" + side
    # Thigh: iron core, a lapped cuisse in front, a ram behind.
    d = (0, -0.32, 0.20)
    m = aim(d)
    add(lg, rings([(0.040, 0.06), (0.068, 0.02), (0.076, -0.10), (0.060, -0.24), (0.044, -0.36)], 10, 1.0, 1.12), IRON, m)
    skin = k.Skin([(0.0, 0.070, 0.082), (-0.10, 0.076, 0.092), (-0.24, 0.062, 0.072), (-0.33, 0.052, 0.060)], 2.6)
    out, back = skin.sheet([-75, -90, -80, -40], [75, 90, 80, 40], [-0.02, -0.10, -0.22, -0.31], 0.018, 0.022, 9)
    add(lg, sheet(out, back), PLATE_DARK, m)
    add(lg, vm.tube([(0, -0.05, -0.085), (0, -0.30, 0.085)], 0.018, 6), STEEL)
    # Knee hub, spiked cap, shin with a greave and a ram.
    add(kn, pipe_x(0.060, -0.070, 0.070, 12), STEEL)
    add(kn, pipe_x(0.026, -0.082, 0.082, 8, 0.006), BRASS)
    add(kn, k.sweep([(0, 0.075, 0.035), (0, 0.030, 0.078), (0, -0.045, 0.070)], (1, 0, 0),
                    [k.chamfered(0.055, 0.020, 0.005), k.chamfered(0.115, 0.034, 0.010), k.chamfered(0.075, 0.024, 0.006)]), PLATE, flat=True)
    m = aim((0, -0.30, -0.26))
    add(kn, rings([(0.046, -0.02), (0.054, -0.13), (0.040, -0.28), (0.033, -0.39)], 8), IRON, m)
    skin = k.Skin([(-0.04, 0.052, 0.058), (-0.13, 0.056, 0.066), (-0.28, 0.044, 0.050), (-0.34, 0.040, 0.044)], 2.6)
    out, back = skin.sheet([-60, -88, -80, -40], [60, 88, 80, 40], [-0.055, -0.13, -0.26, -0.335], 0.016, 0.020, 7)
    add(kn, sheet(out, back), PLATE, m)
    add(kn, vm.tube([(0, -0.06, -0.075), (0, -0.36, -0.052)], 0.015, 6), STEEL, m)
    # Hock hub, instep, two hooked toes and a heel spur, flat on the floor.
    add(ft, pipe_x(0.046, -0.056, 0.056, 10, 0.010), STEEL)
    add(ft, k.sweep([(0, 0.0, 0.0), (0, -0.12, 0.055), (0, -0.235, 0.105)], (1, 0, 0),
                    [k.chamfered(0.066, 0.070, 0.016), k.chamfered(0.080, 0.080, 0.018), k.chamfered(0.110, 0.070, 0.018)]), IRON, flat=True)
    add(ft, k.sweep([(0, -0.030, 0.062), (0, -0.115, 0.102), (0, -0.205, 0.150)], (1, 0, 0),
                    [k.chamfered(0.050, 0.020, 0.005), k.chamfered(0.090, 0.026, 0.008), k.chamfered(0.105, 0.022, 0.006)]), PLATE_DARK, flat=True)
    for x in (-1, 1):
        add(ft, k.sweep([(x * 0.036, -0.238, 0.100), (x * 0.056, -0.232, 0.175), (x * 0.064, -0.262, 0.240)], (1, 0, 0),
                        [k.chamfered(0.060, 0.062, 0.014), k.chamfered(0.056, 0.058, 0.014), k.chamfered(0.026, 0.020, 0.006)]), PLATE, flat=True)
        add(ft, k.sweep([(x * 0.064, -0.256, 0.228), (x * 0.068, -0.262, 0.262), (x * 0.070, -0.278, 0.292)], (1, 0, 0),
                        [k.chamfered(0.036, 0.030, 0.008), k.chamfered(0.026, 0.024, 0.006), k.chamfered(0.006, 0.006, 0.001)]), SOOT, flat=True)
    add(ft, vm.tube([(0, -0.225, 0.095), (0, -0.245, 0.020), (0, -0.275, -0.040)], 0.02, 6, [0.030, 0.022, 0.004]), SOOT)
