"""Shared humanoid helpers for sculpted Voyager meshes (Drifter batch 1).

Most Voyagers stand on the ChampionModel.humanoid() skeleton: legs hang from
the hips along -Y to the ground (hip height `h`), arms hang from the
shoulders along -Y to the hand pivot. These helpers build the common
pieces round those joints (suit legs with boots, sleeves with gloves,
torso surface points for straps and panels) so each Voyager's file only
writes what makes it itself. Sizes are meters in the joint's local space.
"""

import math

import vm
from vm import Vector, rot, tr


# ---------------------------------------------------------------- surfaces

class Section:
    """A lofted body's cross sections by height, for placing details on its
    surface: rings (y, rx, rz, n[, cx, cz]) in any height order."""

    def __init__(self, rings):
        self.rings = sorted([tuple(r) + (0.0,) * (6 - len(r)) for r in rings], key=lambda r: r[0])

    def at(self, y):
        rs = self.rings
        if y <= rs[0][0]:
            return rs[0]
        if y >= rs[-1][0]:
            return rs[-1]
        for a, b in zip(rs, rs[1:]):
            if a[0] <= y <= b[0]:
                t = (y - a[0]) / max(b[0] - a[0], 1e-6)
                return tuple(vm.lerp(a[i], b[i], t) for i in range(6))
        return rs[-1]

    def point(self, x, y, lift=0.006, back=False):
        """Point on the front (or back) surface at (x, y) and its normal."""
        _, rx, rz, n, cx, cz = self.at(y)
        u = min(abs((x - cx) / rx), 0.999)
        z = rz * (1.0 - u ** n) ** (1.0 / n)
        if back:
            z = -z
        lx = x - cx
        nrm = Vector((math.copysign(abs(lx) ** (n - 1) / rx ** n, lx) if lx else 0.0, 0.0,
                      math.copysign(abs(z) ** (n - 1) / rz ** n, z) if z else 0.0)).normalized()
        return Vector((x, y, z + cz)) + nrm * lift, nrm

    def side_point(self, a_deg, y, lift=0.006):
        """Point at angle `a_deg` round the section (0 = front, 90 = +X)."""
        _, rx, rz, n, cx, cz = self.at(y)
        a = math.radians(a_deg)
        s, c = math.sin(a), math.cos(a)
        x = rx * math.copysign(abs(s) ** (2.0 / n), s)
        z = rz * math.copysign(abs(c) ** (2.0 / n), c)
        nrm = Vector((math.copysign(abs(x) ** (n - 1) / rx ** n, x) if x else 0.0, 0.0,
                      math.copysign(abs(z) ** (n - 1) / rz ** n, z) if z else 0.0)).normalized()
        return Vector((x + cx, y, z + cz)) + nrm * lift, nrm

    def strap(self, p0, p1, steps=10, lift=0.008, back=False):
        """Points and normals of a strap across the surface from (x0, y0)
        to (x1, y1)."""
        pts, nrm = [], []
        for k in range(steps + 1):
            t = k / steps
            p, n = self.point(vm.lerp(p0[0], p1[0], t), vm.lerp(p0[1], p1[1], t), lift, back)
            pts.append(p)
            nrm.append(n)
        return pts, nrm


def plate(sec, x0, x1, y0, y1, thick=0.02, lift=0.004, back=False, nx=10, ny=6):
    """A plate lying on a lofted body's front (or back) surface, from x0 to
    x1 and y0 to y1, `thick` deep: chest plates, panels, armor."""
    bm = vm.bmesh.new()
    inner, outer = [], []
    for j in range(ny + 1):
        y = vm.lerp(y0, y1, j / ny)
        ri, ro = [], []
        for i in range(nx + 1):
            x = vm.lerp(x0, x1, i / nx)
            p, n = sec.point(x, y, lift, back)
            ri.append(bm.verts.new(p))
            ro.append(bm.verts.new(p + n * thick))
        inner.append(ri)
        outer.append(ro)
    for j in range(ny):
        for i in range(nx):
            bm.faces.new((outer[j][i], outer[j][i + 1], outer[j + 1][i + 1], outer[j + 1][i]))
            bm.faces.new((inner[j][i], inner[j + 1][i], inner[j + 1][i + 1], inner[j][i + 1]))
    ring = ([(0, i) for i in range(nx + 1)] + [(j, nx) for j in range(1, ny + 1)] +
            [(ny, i) for i in range(nx - 1, -1, -1)] + [(j, 0) for j in range(ny - 1, 0, -1)])
    for k in range(len(ring)):
        a, c = ring[k], ring[(k + 1) % len(ring)]
        bm.faces.new((inner[a[0]][a[1]], inner[c[0]][c[1]], outer[c[0]][c[1]], outer[a[0]][a[1]]))
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def belt(sec, y0, y1, thick=0.026, out=0.012, segs=32):
    """A band round a lofted body between heights y0 and y1, sitting `out`
    proud of its widest section there."""
    a = sec.at(y0)
    c = sec.at(y1)
    rx = max(a[1], c[1]) + out
    rz = max(a[2], c[2]) + out
    return vm.band(y0, y1, rx, rz, (a[3] + c[3]) * 0.5, thick, segs, cx=a[4], cz=a[5])


def facing(n):
    """Rotation turning local +Z to normal `n` (Y stays up)."""
    return vm.Matrix(Vector(n).to_track_quat('Z', 'Y').to_matrix().to_4x4())


def on(sec, x, y, lift=0.006, back=False):
    """Placement matrix at a surface point, facing out."""
    p, n = sec.point(x, y, lift, back)
    return tr(*p) @ facing(n)


# ---------------------------------------------------------------- limbs

def leg(b, name, h, w, role="hull+ink", boot="trim+ink", sole="rgb:1A1C22", cuff=None, knee=0.5,
        boot_top=0.3, bulk=1.0, toe=1.0, knee_pad=None, boot_n=3.0, sole_ridges=True, straight=False):
    """A suit leg (hips to ankle) with a boot. `h` hip height, `w` the old
    leg box width; `knee` and `boot_top` as fractions of `h` (from the hip
    down / from the ground up). Returns (thigh, shin, knee rule)."""
    ky = -h * knee
    # Ankle point low in the boot, like the pilot models (0.07-0.1 m up):
    # a high ankle sinks through the floor as the leg swings and makes the
    # knee crouch pop.
    ay = -h + 0.075
    if straight:
        # No knee: for legs that carry a kept effect at the heel.
        thigh = shin = kr = b.bone(name)
    else:
        thigh, shin = b.leg(name, ky, ay)
        kr = vm.split(thigh, shin, ky, 0.14)
    r = w * 0.56 * bulk
    rings = [(0.06, r * 0.92, r * 0.95, 2.3), (-0.06, r * 1.04, r * 1.06, 2.3), (-h * 0.3, r * 0.96, r * 0.98, 2.3),
             (ky + 0.04, r * 0.84, r * 0.88, 2.3), (ky, r * 0.88, r * 0.92, 2.3, 0.0, 0.006),
             (ky - 0.06, r * 0.84, r * 0.88, 2.3), (-h * 0.72, r * 0.8, r * 0.82, 2.3),
             (-h + h * boot_top + 0.02, r * 0.76, r * 0.78, 2.3)]
    rings = [rr for rr in rings if rr[0] >= -h + h * boot_top + 0.019]
    b.add(loft(rings, 20, cap0=0.6, cap1=None), role, kr, at=name)
    if knee_pad:
        pad = vm.ellipsoid(r * 0.72, 0.075, 0.035, 14, 8)
        b.add(pad, knee_pad, kr, at=name, local=tr(0, ky + 0.005, r * 0.86))
        b.add(vm.band(ky + 0.045, ky + 0.06, r * 0.92, r * 0.96, 2.3, 0.012), knee_pad, kr, at=name)
        b.add(vm.band(ky - 0.06, ky - 0.045, r * 0.88, r * 0.92, 2.3, 0.012), knee_pad, kr, at=name)
    # Boot: shaft, ankle, foot with a toe cap pushed forward.
    flen = w * 0.95 * toe
    fz = w * 0.36 * toe
    top = -h + h * boot_top
    shaft = [(-h + 0.035, r * 0.98, flen, boot_n, 0.0, fz), (-h + 0.075, r * 1.02, flen * 1.02, boot_n, 0.0, fz),
             (-h + 0.12, r * 0.98, flen * 0.86, boot_n * 0.9, 0.0, fz * 0.7), (-h + 0.18, r * 0.9, r * 1.0, 2.4, 0.0, fz * 0.12)]
    shaft = [s for s in shaft if s[0] < top - 0.04] + [(top - 0.02, r * 0.9, r * 0.93, 2.3), (top + 0.03, r * 0.92, r * 0.95, 2.3)]
    b.add(loft(shaft, 22, cap0=0.0, cap1=0.0), boot, shin, at=name)
    b.add(loft([(-h, r * 1.02, flen * 1.03, boot_n + 1.0, 0.0, fz), (-h + 0.04, r * 1.06, flen * 1.07, boot_n + 1.0, 0.0, fz)],
                  22, cap0=0.0, cap1=0.0), sole, shin, at=name)
    if sole_ridges:
        for k in range(3):
            z = fz - flen * 0.6 + k * flen * 0.55
            b.add(vm.rbox(r * 2.0, 0.014, 0.02, 0.3), sole, shin, at=name, local=tr(0, -h + 0.02, z))
    if cuff:
        b.add(vm.band(top, top + 0.045, r * 0.96, r * 0.99, 2.3, 0.02), cuff, kr, at=name)
    return thigh, shin, kr


def arm(b, name, hand, w, role="hull+ink", glove="trim+ink", cuff=None, elbow=0.5, bulk=1.0, glove_ao=True,
        thumb=True, fingers=True, pad=None, pad_size=1.0, straight=False):
    """A sleeve from the shoulder to the wrist and a glove at the hand
    pivot. `w` the old arm box width; `hand` a hand joint, or the hand's
    height along the arm (a number) for arms without one. `straight` skins
    the whole arm to its node with no elbow bend, for arms that steer a kept
    effect (an arc between the hands) or aim with reach_for. Returns
    (upper, fore, elbow rule, hand y)."""
    side = 1.0 if name.endswith("_l") else -1.0
    if isinstance(hand, (int, float)):
        hy = float(hand)
    else:
        hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
    ey = hy * elbow
    if straight:
        upper = fore = er = b.bone(name)
    else:
        upper, fore = b.arm(name, ey)
        er = vm.split(upper, fore, ey, 0.14)
    r = w * 0.6 * bulk
    sleeve = [(0.07, r * 0.86, r * 0.86, 2.0), (0.0, r * 1.06, r * 1.02, 2.2), (ey * 0.5, r * 0.96, r * 0.94, 2.2),
              (ey, r * 0.86, r * 0.86, 2.2, 0.0, -0.004), (ey + (hy - ey) * 0.45, r * 0.84, r * 0.84, 2.2),
              (hy + 0.07, r * 0.74, r * 0.74, 2.2)]
    b.add(loft(sleeve, 18, cap0=0.8, cap1=None), role, er, at=name)
    if cuff:
        b.add(vm.band(hy + 0.04, hy + 0.1, r * 0.82, r * 0.82, 2.2, 0.02), cuff, fore, at=name)
    if pad:
        ps = pad_size
        b.add(vm.sphere_patch(r * 1.35 * ps, -110, 110, -15, 88, 16, 8, ry=r * 1.1 * ps, rz=r * 1.3 * ps,
                              center=(0, 0.0, 0)), pad, upper, at=name, local=rot(y=90 * side))
        b.add(vm.torus(r * 1.18 * ps, 0.014, 20, 6), pad, upper, at=name, local=tr(0, -0.005, 0) @ rot(z=8 * side))
    gr = r * 0.95
    mitt = [(hy + 0.075, gr * 0.86, gr * 0.9, 2.4), (hy + 0.03, gr * 0.98, gr * 1.08, 2.6),
            (hy - 0.035, gr * 0.92, gr * 1.1, 2.8, 0.0, 0.008), (hy - 0.09, gr * 0.72, gr * 0.96, 2.8, 0.0, 0.012)]
    b.add(loft(mitt, 16, cap0=None, cap1=0.55), glove, fore, at=name, ao=glove_ao)
    if fingers:
        for k in range(3):
            z = (k - 1) * gr * 0.62
            b.add(vm.rbox(gr * 1.5, 0.012, gr * 0.36, 0.4), glove, fore, at=name,
                  local=tr(0.0, hy - 0.05 - abs(k - 1) * 0.01, z + 0.01), ao=glove_ao)
    if thumb:
        th = loft([(0.0, gr * 0.36, gr * 0.36, 2.0), (-0.06, gr * 0.3, gr * 0.3, 2.0)], 10, cap0=0.5, cap1=0.7)
        b.add(th, glove, fore, at=name, local=tr(-gr * 0.7 * side, hy + 0.005, gr * 0.65) @ rot(z=-28 * side, x=-20),
              ao=glove_ao)
    return upper, fore, er, hy


def visor_band(r, yaw=58, p0=-8, p1=10, ry=None, rz=None, center=(0.0, 0.0, 0.0)):
    return vm.sphere_patch(r, -yaw, yaw, p0, p1, 18, 3, ry=ry, rz=rz, center=center)


def rim_loop(r, yaw, pitch, cy=0.0, ry=None, rz=None, steps=40):
    """A loop of points round a visor opening on a sphere-ish head."""
    ry = ry or r
    rz = rz or r
    pts = []
    for k in range(steps + 1):
        a = 2.0 * math.pi * k / steps
        yw = math.radians(yaw * math.cos(a))
        pt = math.radians(pitch * math.sin(a))
        pts.append((r * math.cos(pt) * math.sin(yw), cy + ry * math.sin(pt), rz * math.cos(pt) * math.cos(yw)))
    return pts


def faceted(bm):
    """Splits every edge so each face shades flat (cut gems, crystals).
    Turns a closed shape outward first (split faces can't be checked)."""
    vm.outward(bm)
    vm.bmesh.ops.split_edges(bm, edges=bm.edges[:])
    return bm


def knife(length, width, thick=0.018, guard=True, grip=0.07):
    """A faceted knife blade pointing down -Y from y=0 (blade only)."""
    out = [(0.0, 0.0), (width * 0.5, -0.02), (width * 0.42, -length * 0.6), (0.0, -length), (-width * 0.3, -length * 0.55),
           (-width * 0.5, -0.02)]
    return vm.slab(out, thick, 0.003, 1)


def loft(rings, segs=20, cap0=0.5, cap1=0.5, axis='y'):
    """vm.loft, with open tubes (an end left open) turned to face outward.
    Blender can't tell inside from outside on a tube that isn't closed and
    may leave it inside-out, so it draws as a black ink shell."""
    bm = vm.loft(rings, segs, cap0, cap1, axis)
    if all(e.is_manifold for e in bm.edges):
        return bm
    xs = [v.co.x for v in bm.verts]
    zs = [v.co.z for v in bm.verts]
    cx = (min(xs) + max(xs)) * 0.5
    cz = (min(zs) + max(zs)) * 0.5
    score = 0.0
    for f in bm.faces:
        c = f.calc_center_median()
        score += (f.normal.x * (c.x - cx) + f.normal.z * (c.z - cz)) * f.calc_area()
    if score < 0.0:
        vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm
