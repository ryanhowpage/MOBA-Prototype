"""Figure helpers on top of vm.py for humanoid() Voyagers: legs with knees
and boots, arms with elbows and hands, points on soft-square torsos, and a
few small details (rivets, pouches, wraps) that most bodies reuse.

All sizes come from the model's humanoid() call (hip height, leg width,
arm width), so one helper fits short and tall bodies. Each helper returns
the bones and weight rule it used, so a Voyager script can hang more pieces
on the same joint.
"""

import math

import vm
from vm import Matrix, Vector, rot, tr


# ---------------------------------------------------------------- surfaces

def section_z(rx, rz, n, x):
    """Front z of a soft-square section (rx, rz, n) at x (0 past the edge)."""
    return rz * max(0.0, 1.0 - abs(x / rx) ** n) ** (1.0 / n)


def section_normal(rx, rz, n, x, z):
    gx = math.copysign(abs(x) ** (n - 1.0), x) / rx ** n
    gz = math.copysign(abs(z) ** (n - 1.0), z) / rz ** n
    v = Vector((gx, 0.0, gz))
    return v.normalized() if v.length > 1e-9 else Vector((0.0, 0.0, 1.0))


def on_section(rx, rz, n, x, y, lift=0.006, back=False, cz=0.0):
    """Point (and normal) on the front (or back) of a section at height y."""
    z = section_z(rx, rz, n, x)
    nrm = section_normal(rx, rz, n, x, z)
    if back:
        z, nrm = -z, Vector((nrm.x, 0.0, -nrm.z))
    p = Vector((x, y, z + cz)) + nrm * lift
    return p, nrm


def facing(nrm, up=(0.0, 1.0, 0.0)):
    """Rotation turning +Z to `nrm` (keeping +Y as near `up` as it can)."""
    z = Vector(nrm).normalized()
    x = Vector(up).cross(z)
    if x.length < 1e-6:
        x = Vector((1.0, 0.0, 0.0))
    x.normalize()
    y = z.cross(x).normalized()
    m = Matrix.Identity(4)
    for r in range(3):
        m[r][0], m[r][1], m[r][2] = x[r], y[r], z[r]
    return m


def at_surface(p, nrm):
    return tr(*p) @ facing(nrm)


class Section:
    """A torso as a list of (y, rx, rz, n[, cx, cz]) rings, with lookups of
    its size at any height (for straps, plates and buttons on its surface)."""

    def __init__(self, rings):
        self.rings = sorted(rings, key=lambda r: r[0])

    def at(self, y):
        rs = self.rings
        if y <= rs[0][0]:
            r = rs[0]
        elif y >= rs[-1][0]:
            r = rs[-1]
        else:
            for a, b in zip(rs, rs[1:]):
                if a[0] <= y <= b[0]:
                    t = (y - a[0]) / (b[0] - a[0])
                    ra = list(a) + [0.0] * (6 - len(a))
                    rb = list(b) + [0.0] * (6 - len(b))
                    r = tuple(vm.lerp(ra[i], rb[i], t) for i in range(6))
                    break
        r = list(r) + [0.0] * (6 - len(r))
        return r[1], r[2], r[3], r[5]

    def point(self, x, y, lift=0.006, back=False):
        rx, rz, n, cz = self.at(y)
        return on_section(rx, rz, n, x, y, lift, back, cz)

    def side_point(self, side, y, frac=0.98, lift=0.006):
        """Point on the left (+1) or right (-1) flank at height y."""
        rx, rz, n, cz = self.at(y)
        p = Vector((side * rx * frac, y, cz))
        return p + Vector((side, 0.0, 0.0)) * lift, Vector((side, 0.0, 0.0))

    def strap(self, pts_xy, width, lift=0.008, back=False):
        """A ribbon following (x, y) points over the surface."""
        pts, nrm = [], []
        for x, y in pts_xy:
            p, n = self.point(x, y, lift, back)
            pts.append(p)
            nrm.append(n)
        return pts, nrm

    def loft(self, segs=28, cap0=0.3, cap1=0.3):
        return vm.loft(self.rings, segs, cap0=cap0, cap1=cap1)


def polyline(a, b, k):
    return [(vm.lerp(a[0], b[0], i / (k - 1)), vm.lerp(a[1], b[1], i / (k - 1))) for i in range(k)]


# ---------------------------------------------------------------- limbs

def leg(b, name, hip, w, role="hull+ink", boot="trim+ink", sole="rgb:1A1C22", knee_pad=None,
        thigh=1.0, shin=1.0, boot_top=0.3, boot_w=1.0, toe=1.0, knee_at=0.5, ankle_at=0.96, segs=18,
        cuff=None, laces=None, knees=True):
    """A leg on joint `name` (hanging along -Y from the hip, floor at -hip):
    a tapered thigh and calf with a knee, and a boot with a sole and a toe.
    `w` is the humanoid leg width; `thigh`/`shin` scale those widths;
    `boot_top` is the boot's height as a share of the hip height. Returns
    (thigh bone, shin bone, knee weight rule). `knees=False` keeps the leg
    rigid on its node (for floating forms whose rest pose is off the floor)."""
    h = hip
    ky, ay = -h * knee_at, -h * ankle_at
    if knees:
        thigh_b, shin_b = b.leg(name, ky, ay)
        knee = vm.split(thigh_b, shin_b, ky, 0.14 * h)
    else:
        thigh_b = shin_b = knee = b.bone(name)
    r = w * 0.56
    top = -h + h * boot_top
    rings = [(0.05, r * 1.02 * thigh, r * 1.08 * thigh, 2.3), (-0.08 * h, r * 1.06 * thigh, r * 1.1 * thigh, 2.3),
             (ky + 0.12 * h, r * 0.92 * thigh, r * 0.95 * thigh, 2.3), (ky, r * 0.86, r * 0.92, 2.3, 0.0, 0.01),
             (ky - 0.1 * h, r * 0.9 * shin, r * 0.96 * shin, 2.3, 0.0, -0.005),
             (top + 0.03, r * 0.8 * shin, r * 0.82 * shin, 2.3)]
    b.add(vm.loft(rings, segs, cap0=0.6, cap1=None), role, knee, at=name)
    if knee_pad:
        pad = vm.ellipsoid(r * 0.78, 0.075 * h, r * 0.45, 14, 8)
        b.add(pad, knee_pad, knee, at=name, local=tr(0, ky + 0.005, r * 0.78))
    # Boot: shaft, instep, a toe that reaches forward, then the sole.
    bw = r * boot_w
    fz = 0.06 * toe
    boot_rings = [(-h + 0.012, bw * 1.0, bw * 1.75 * toe, 3.2, 0.0, fz), (-h + 0.05, bw * 1.06, bw * 1.8 * toe, 3.2, 0.0, fz),
                  (-h + 0.1, bw * 1.02, bw * 1.45 * toe, 2.8, 0.0, fz * 0.6),
                  (-h + 0.16, bw * 0.95, bw * 1.02, 2.4, 0.0, fz * 0.15), (top, bw * 0.98, bw * 1.0, 2.3),
                  (top + 0.025, bw * 1.04, bw * 1.06, 2.3)]
    b.add(vm.loft(boot_rings, segs + 2, cap0=0.0, cap1=None), boot, shin_b, at=name)
    b.add(vm.loft([(-h, bw * 1.04, bw * 1.82 * toe, 4.0, 0.0, fz), (-h + 0.028, bw * 1.1, bw * 1.88 * toe, 4.0, 0.0, fz)],
                  segs + 2, cap0=0.0, cap1=0.0), sole, shin_b, at=name)
    if cuff:
        b.add(vm.band(top - 0.005, top + 0.035, bw * 1.08, bw * 1.1, 2.3, 0.016), cuff, shin_b, at=name)
    if laces:
        for k in range(3):
            y = -h + 0.12 + k * 0.045
            b.add(vm.rbox(bw * 1.1, 0.014, 0.02, 0.4), laces, shin_b, at=name,
                  local=tr(0, y, bw * (1.2 - k * 0.12) + fz * (0.5 - k * 0.2)) @ rot(x=-20))
    return thigh_b, shin_b, knee


def hand_y(b, arm, hand):
    return (b.mat(arm).inverted() @ b.mat(hand).translation).y


def arm(b, name, hand, w, side, role="hull+ink", glove="trim+ink", elbow_at=0.48, upper=1.0, fore=1.0,
        cuff=None, shoulder=None, segs=16, fingers=True, glove_len=1.0, ao=True, elbows=True):
    """An arm on joint `name` (hanging along -Y) down to `hand`: a sleeve
    with an elbow, a wrist, and a gloved hand (palm, four fingers and a
    thumb). `side` is +1 for the left arm, -1 for the right. Returns
    (upper bone, fore bone, elbow rule, hand y in the arm's space).
    `elbows=False` keeps the arm rigid on its node: for an arm whose held
    weapon or kept effect hangs off the unbent arm (a child pivot or a kept
    part), so the hand stays on it."""
    hy = hand_y(b, name, hand)
    ey = hy * elbow_at
    if elbows:
        up_b, fore_b = b.arm(name, ey)
        elbow = vm.split(up_b, fore_b, ey, 0.12)
    else:
        up_b = fore_b = elbow = b.bone(name)
    r = w * 0.56
    rings = [(0.07, r * 0.9 * upper, r * 0.9 * upper, 2.0), (0.0, r * 1.05 * upper, r * 1.0 * upper, 2.2),
             (ey * 0.45, r * 0.98 * upper, r * 0.94 * upper, 2.2), (ey, r * 0.86, r * 0.86, 2.2, 0.0, -0.006),
             (ey + (hy - ey) * 0.35, r * 0.9 * fore, r * 0.86 * fore, 2.2),
             (hy + 0.05, r * 0.7 * fore, r * 0.66 * fore, 2.2)]
    b.add(vm.loft(rings, segs, cap0=0.8, cap1=None), role, elbow, at=name)
    if shoulder:
        b.add(vm.ellipsoid(r * 1.45, r * 0.75, r * 1.35, 18, 10), shoulder, up_b, at=name, local=tr(0, 0.03, 0))
    if cuff:
        b.add(vm.band(hy + 0.03, hy + 0.09, r * 0.8 * fore, r * 0.76 * fore, 2.2, 0.018), cuff, fore_b, at=name)
    hand_piece(b, fore_b, name, hy, w, side, glove, fingers, glove_len, ao)
    return up_b, fore_b, elbow, hy


def hand_piece(b, bone, at, hy, w, side, role, fingers=True, length=1.0, ao=True):
    """A hand at y=hy in joint `at`'s space: back of the hand, four finger
    lobes curling in, and a thumb on the inner side."""
    s = w / 0.11
    palm = [(hy + 0.06 * s, 0.042 * s, 0.038 * s, 2.4), (hy + 0.02 * s, 0.05 * s, 0.045 * s, 2.6),
            (hy - 0.035 * s * length, 0.052 * s, 0.04 * s, 2.8, 0.0, 0.004)]
    b.add(vm.loft(palm, 14, cap0=None, cap1=0.25), role, bone, at=at, ao=ao)
    if fingers:
        for k in range(4):
            x = (-0.033 + k * 0.022) * s
            ln = (0.06 - abs(k - 1.5) * 0.008) * s * length
            fing = vm.loft([(0.0, 0.0115 * s, 0.013 * s, 2.0), (-ln, 0.0105 * s, 0.012 * s, 2.0)], 8, cap0=0.4, cap1=0.9)
            b.add(fing, role, bone, at=at, local=tr(x, hy - 0.03 * s * length, 0.006 * s) @ rot(x=-18), ao=ao)
    thumb = vm.loft([(0.0, 0.015 * s, 0.015 * s, 2.0), (-0.05 * s, 0.013 * s, 0.013 * s, 2.0)], 8, cap0=0.5, cap1=0.8)
    b.add(thumb, role, bone, at=at, local=tr(-0.04 * side * s, hy + 0.01 * s, 0.028 * s) @ rot(z=-30 * side, x=-25), ao=ao)


# ---------------------------------------------------------------- details

def rivets(b, role, bone, at, pts, r=0.012):
    for p, n in pts:
        b.add(vm.ellipsoid(r, r, r * 0.6, 8, 5), role, bone, at=at, local=at_surface(p, n))


def pouch(b, role, bone, at, p, n, w=0.09, h=0.08, d=0.045, flap="trim"):
    m = at_surface(p, n)
    b.add(vm.rbox(w, h, d, 0.25), role, bone, at=at, local=m @ tr(0, 0, d * 0.4))
    b.add(vm.rbox(w * 1.06, h * 0.38, d * 0.4, 0.3), flap, bone, at=at, local=m @ tr(0, h * 0.34, d * 0.85))


def wraps(b, role, bone, at, y0, y1, rx, rz, n=2.2, count=4, thick=0.012, cz=0.0):
    """Cloth wraps round a limb: slanted bands between y0 and y1."""
    step = (y1 - y0) / count
    for k in range(count):
        y = y0 + step * (k + 0.5)
        band = vm.band(-step * 0.32, step * 0.32, rx, rz, n, thick, 20, cz=cz)
        b.add(band, role, bone, at=at, local=tr(0, y, 0) @ rot(x=8 if k % 2 else -8))


def fold_loft(rings, segs=32, folds=8, depth=0.012, cap0=None, cap1=None, phase=0.0, front_flat=0.0):
    """A cloth loft (robes, skirts, hoods) with soft vertical folds: the
    radius ripples round the body, more toward the hem (later rings)."""
    bm = vm.loft(rings, segs, cap0=cap0, cap1=cap1)
    ys = [r[0] for r in rings]
    y_top, y_bot = ys[0], ys[-1]

    def fn(co):
        t = (co.y - y_top) / (y_bot - y_top) if y_bot != y_top else 1.0
        t = min(max(t, 0.0), 1.0)
        a = math.atan2(co.x, co.z)
        amt = depth * (0.25 + 0.75 * t) * math.sin(folds * a + phase)
        if front_flat > 0.0:
            amt *= 1.0 - front_flat * max(0.0, math.cos(a))
        rad = Vector((co.x, 0.0, co.z))
        if rad.length < 1e-6:
            return co
        return co + rad.normalized() * amt
    return vm.deform(bm, fn)
