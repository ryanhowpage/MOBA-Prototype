"""Shared pieces for the Kestrel batch 1 sculpted models (Accretor, Bloom,
Breach, Corona, Corvid, Crucible, Drydock, Ferrite, Flashpoint, Gyre,
Kessler): humanoid legs with knees and boots, sleeves with elbows, gloves,
torso lofts with points on their surface, and keeping a whole effect
assembly of the old model drawing.

Sizes follow ChampionModel.humanoid(): a leg hangs from the hip joint down
to the sole at -hip, the torso starts at the hip joint (waist 0..0.16, chest
0.16..0.16+torso_h), an arm hangs from its shoulder to the hand at -arm_len.
"""

import math

import vm
from vm import Vector, rot, tr


def keep_under(b, name):
    """Keeps every mesh part at or under node `name` drawing (effects the
    model animates on its own: orbiting rings, flames, spores)."""
    p = b.path(name)
    for path, n in b.nodes.items():
        if "mesh" in n and (path == p or path.startswith(p + "/")) and path not in b.keep:
            b.keep.append(path)


def keep_paths(b, *paths):
    for p in paths:
        if p not in b.keep:
            b.keep.append(p)


def local_y(b, parent, child):
    """Height of node `child` in node `parent`'s space."""
    return (b.mat(parent).inverted() @ b.mat(child).translation).y


def local_pos(b, parent, child):
    return b.mat(parent).inverted() @ b.mat(child).translation


def on_section(rx, rz, n, x, y, cz=0.0, lift=0.006, back=False):
    """A point on a soft-square section's front (or back) at (x, y) and its
    outward normal."""
    x = max(-rx * 0.98, min(rx * 0.98, x))
    z = rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n)
    if back:
        z = -z
    nrm = Vector((x / (rx * rx), 0.0, z / (rz * rz))).normalized()
    return Vector((x, y, z + cz)) + nrm * lift, nrm


def facing(n):
    """Rotation turning local +Z onto normal `n` (for pieces set on a
    surface)."""
    return vm.Matrix(Vector(n).to_track_quat('Z', 'Y').to_matrix().to_4x4())


def section_at(rings, y):
    """(rx, rz, n) of a loft ring list at height y (linear between rings)."""
    rs = sorted(rings, key=lambda r: r[0])
    if y <= rs[0][0]:
        return rs[0][1], rs[0][2], rs[0][3]
    for a, c in zip(rs, rs[1:]):
        if a[0] <= y <= c[0]:
            t = (y - a[0]) / max(1e-6, c[0] - a[0])
            return vm.lerp(a[1], c[1], t), vm.lerp(a[2], c[2], t), vm.lerp(a[3], c[3], t)
    return rs[-1][1], rs[-1][2], rs[-1][3]


def strap(b, rings, p0, p1, role, weights, at, width=0.05, thick=0.014, steps=10, lift=0.008, back=False,
          ao=True):
    """A strap lying on a torso loft from (x0, y0) to (x1, y1)."""
    pts, nrm = [], []
    for k in range(steps + 1):
        t = k / steps
        x = vm.lerp(p0[0], p1[0], t)
        y = vm.lerp(p0[1], p1[1], t)
        rx, rz, n = section_at(rings, y)
        p, nn = on_section(rx, rz, n, x, y, lift=lift(x, y) if callable(lift) else lift, back=back)
        pts.append(p)
        nrm.append(nn)
    b.add(vm.ribbon(pts, nrm, width, thick), role, weights, at=at, ao=ao)
    return pts, nrm


def stud(b, rings, x, y, role, weights, at, r=0.018, back=False, lift=0.004):
    """A rivet / button on a torso loft."""
    rx, rz, n = section_at(rings, y)
    p, nn = on_section(rx, rz, n, x, y, lift=lift, back=back)
    b.add(vm.ellipsoid(r, r, r * 0.6, 10, 6), role, weights, at=at, local=tr(*p) @ facing(nn))


def plate(b, rings, x, y, sx, sy, role, weights, at, depth=0.025, back=False, bevel=0.3, tilt=0.0, lift=0.0):
    """A rounded plate set flat on a torso loft at (x, y)."""
    rx, rz, n = section_at(rings, y)
    p, nn = on_section(rx, rz, n, x, y, lift=lift + depth * 0.3, back=back)
    b.add(vm.rbox(sx, sy, depth, bevel), role, weights, at=at, local=tr(*p) @ facing(nn) @ rot(z=tilt))


def legs(b, hip, leg_w, *, role="hull+ink", boot="trim+ink", sole="rgb:17181C", knee_pad=None, cuff=None,
         bulk=1.0, boot_top=0.35, toe=1.0, n=2.4, knee_frac=0.5, thigh_taper=0.86, sole_ridges=True):
    """Sculpted legs: a loft from the hip to the boot top with a knee joint,
    a boot with a toe box and a dark sole. Returns {side: (thigh, shin, rule)}.
    `boot_top` is the boot's top as a share of the hip height (from the
    floor)."""
    out = {}
    h = hip
    r = leg_w * 0.5 * bulk
    ky = -h * knee_frac
    ay = -h * 0.9
    for name in ("leg_l", "leg_r"):
        thigh, shin = b.leg(name, ky, ay)
        knee = vm.split(thigh, shin, ky, 0.14)
        top = -h + h * boot_top
        rings = [(0.07, r * 1.08, r * 1.12, n), (-0.06, r * 1.14, r * 1.16, n), (ky * 0.55, r * 1.04, r * 1.06, n),
                 (ky + 0.06, r * thigh_taper, r * thigh_taper * 1.02, n), (ky, r * 0.9, r * 0.96, n, 0.0, 0.006),
                 (ky - 0.08, r * 0.86, r * 0.88, n), (top + 0.02, r * 0.8, r * 0.84, n)]
        b.add(vm.loft(rings, 18, cap0=0.55, cap1=None), role, knee, at=name)
        if knee_pad:
            pad = vm.ellipsoid(r * 0.82, r * 0.95, r * 0.42, 14, 8)
            b.add(pad, knee_pad, knee, at=name, local=tr(0, ky - 0.01, r * 0.82))
        # Boot: shaft, ankle, toe box (forward of the shin), dark sole.
        fz = leg_w * 0.33 * toe
        boot_rings = [(-h, r * 0.98, r * 1.75 * toe, 3.2, 0.0, fz), (-h + 0.04, r * 1.04, r * 1.82 * toe, 3.2, 0.0, fz),
                      (-h + 0.1, r * 0.98, r * 1.38 * toe, 2.8, 0.0, fz * 0.45), (-h + 0.17, r * 0.9, r * 1.0, 2.4),
                      (top, r * 0.9, r * 0.94, 2.4), (top + 0.04, r * 0.96, r * 1.0, 2.4)]
        b.add(vm.loft(boot_rings, 20, cap0=0.0, cap1=None), boot, knee if top > ky - 0.2 else shin, at=name)
        b.add(vm.loft([(-h - 0.002, r * 1.0, r * 1.78 * toe, 4.0, 0.0, fz), (-h + 0.028, r * 1.07, r * 1.86 * toe, 4.0, 0.0, fz)],
                      20, cap0=0.0, cap1=0.0), sole, shin, at=name)
        if sole_ridges:
            for k in range(3):
                b.add(vm.rbox(r * 2.0, 0.012, 0.02, 0.3), sole, shin, at=name,
                      local=tr(0, -h + 0.03, fz - r * 1.2 * toe + k * r * 1.0 * toe))
        if cuff:
            b.add(vm.band(top + 0.0, top + 0.045, r * 1.0, r * 1.04, 2.4, 0.016), cuff, knee, at=name)
        out[name] = (thigh, shin, knee)
    return out


def sleeves(b, arm_len, arm_w, *, role="hull+ink", elbow_frac=0.48, bulk=1.0, n=2.2, cuff=None, cuff_at=0.86,
            shoulder=None, rigid=False):
    """Sculpted sleeves with an elbow joint. Returns {side: (upper, fore, rule, sign)}.
    rigid=True: no elbow (fore is the arm's own bone), for arms whose hands
    or forearms carry kept or hand-animated parts that must stay lined up."""
    out = {}
    r = arm_w * 0.5 * bulk
    ey = -arm_len * elbow_frac
    for side, name in ((1.0, "arm_l"), (-1.0, "arm_r")):
        if rigid:
            upper = fore = b.bone(name)
            elbow = vm.rigid(upper)
        else:
            upper, fore = b.arm(name, ey)
            elbow = vm.split(upper, fore, ey, 0.13)
        rings = [(0.07, r * 0.95, r * 0.95, n), (0.0, r * 1.2, r * 1.15, n), (ey * 0.5, r * 1.08, r * 1.04, n),
                 (ey, r * 0.98, r * 0.98, n, 0.0, -0.004), (ey - 0.08, r * 1.02, r * 1.0, n),
                 (-arm_len * cuff_at, r * 0.86, r * 0.86, n), (-arm_len * 0.93, r * 0.82, r * 0.82, n)]
        b.add(vm.loft(rings, 16, cap0=0.8, cap1=None), role, elbow, at=name)
        if cuff:
            y = -arm_len * cuff_at
            b.add(vm.band(y - 0.05, y + 0.01, r * 1.0, r * 1.0, n, 0.02), cuff, fore, at=name)
        if shoulder:
            shoulder(b, name, side, upper)
        out[name] = (upper, fore, elbow, side)
    return out


def glove(b, arm, hand, fore, side, role="trim+ink", size=1.0, ao=True, fist=True):
    """A glove: palm, fingers curled into a loose fist and a thumb, in the
    arm's space round the hand."""
    hy = local_y(b, arm, hand)
    s = size
    if fist:
        mitt = [(hy + 0.06 * s, 0.045 * s, 0.05 * s, 2.4), (hy + 0.02 * s, 0.056 * s, 0.062 * s, 2.8),
                (hy - 0.04 * s, 0.056 * s, 0.07 * s, 3.0, 0.0, 0.008 * s), (hy - 0.085 * s, 0.046 * s, 0.06 * s, 3.0, 0.0, 0.01 * s)]
        b.add(vm.loft(mitt, 14, cap0=None, cap1=0.5), role, fore, at=arm, ao=ao)
        # Knuckle ridge.
        b.add(vm.loft([(-0.05 * s, 0.014 * s, 0.014 * s, 2.0), (0.05 * s, 0.014 * s, 0.014 * s, 2.0)], 8, cap0=0.8, cap1=0.8),
              role, fore, at=arm, local=tr(0, hy - 0.05 * s, 0.05 * s) @ rot(z=90), ao=ao)
    thumb = vm.loft([(0.0, 0.019 * s, 0.019 * s, 2.0), (-0.05 * s, 0.016 * s, 0.016 * s, 2.0)], 8, cap0=0.5, cap1=0.7)
    b.add(thumb, role, fore, at=arm, local=tr(-0.04 * side * s, hy + 0.0, 0.035 * s) @ rot(z=-28 * side, x=-20), ao=ao)
    return hy


def rock(radius, seed, squash=(1.0, 0.8, 1.1), segs=10, rings=7, rough=0.22):
    """A lumpy rock (deterministic per seed)."""
    bm = vm.ellipsoid(radius * squash[0], radius * squash[1], radius * squash[2], segs, rings)
    for v in bm.verts:
        d = v.co.normalized()
        k = (math.sin(d.x * 5.1 + seed * 1.7) * math.cos(d.y * 4.3 + seed * 0.9) + math.sin(d.z * 6.7 + seed * 2.3)) * 0.5
        # Flat facets: pull toward a few cut planes.
        f = 1.0 + rough * k
        v.co = v.co * f
    return bm
