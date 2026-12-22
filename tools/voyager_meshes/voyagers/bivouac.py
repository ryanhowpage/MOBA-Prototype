"""Bivouac, Tank (Home, the Star Command): the shelter specialist.

Made by Opus 5.6 (Dec 2026): a broad, kind-faced camp builder in a cream
habitat suit blown up into quilted rolls and sealed with orange tape. A
helmet closed by a gold visor, with a face, a teal knit cap and a headset
behind the glass; a harness with the red ripcord ring; a tool belt of tent pegs,
foam cartridges, guy line and the foam gun; hex patch panels racked on the left forearm; and on
the back the folded dome itself: pleated canvas between tent poles under a
taped lid, with a camp lantern hanging off the side. The right hand carries a
rubber seam mallet. Chest and shoulders follow the model's pads, so they
breathe, sag, puff and deflate.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

SUIT = "var:_mat_suit+ao+ink"
SOFT = "var:_mat_soft+ao+ink"
SEAM = "var:_mat_seam"
SHELL = "hull+ink"
PAINT = "rgb:FFFFFF+ink"        # colored per vertex
SMALL = "rgb:FFFFFF"            # the same without an outline
METAL = "rgb:FFFFFF+metal+ink"

TAPE = "E8712A"
LEATHER = "5B4230"
DARK = "2B2724"
RUBBER = "35302D"
STEEL = "A9ADAE"
GOLD = "D79A2B"
BRASS = "C2913F"
RED = "DE2F24"
CANVAS = "B08A55"
FOAM = "43CDC4"
CREAM = "F0E4C6"
WOOD = "9A6538"

KNEE, ANKLE, ELBOW = -.47, -.80, -.36

BODY = k.Skin([(.765, .150, .125), (.70, .240, .180), (.60, .302, .220), (.48, .318, .236), (.35, .306, .228), (.23, .286, .214),
               (.12, .274, .205), (.02, .270, .202), (-.05, .260, .196)], 2.5)


def C(h):
    c = tuple(k.srgb(h))
    return lambda co: c


class Pen:
    """Adds painted pieces to one bone in one node's space. `ink` off is for
    nodes the model hides: a hidden node shrinks its piece to a point, but an
    outline keeps its width and would leave a black dot."""

    def __init__(self, b, bone, at, base=None, ink=True):
        self.b, self.bone, self.at, self.base, self.ink = b, bone, at, base, ink

    def __call__(self, bm, paint, local=None, role=None, bone=None, **kw):
        m = local if local is not None else tr()
        if self.base is not None:
            m = self.base @ m
        if role is None:
            kw["color"] = C(paint) if isinstance(paint, str) else paint
            role = PAINT
        if not self.ink:
            role = role.replace("+ink", "")
        self.b.add(bm, role, self.bone if bone is None else bone, at=self.at, local=m, **kw)

    def lit(self, bm, role, local=None, **kw):
        self(bm, None, local, role=role, ao=False, **kw)

    def suit(self, bm, role=SUIT, local=None, **kw):
        self(bm, None, local, role=role, **kw)

    def small(self, bm, paint, local=None, **kw):
        kw.setdefault("color", C(paint))
        self(bm, None, local, role=SMALL, **kw)

    def metal(self, bm, paint, local=None, **kw):
        kw.setdefault("color", C(paint))
        self(bm, None, local, role=METAL, **kw)


class NoInk:
    """Hands pieces to Build without their outline: a face this deep in a
    helmet would show its own outline through the hollows."""

    def __init__(self, b):
        self.b = b

    def add(self, bm, role, *a, **kw):
        return self.b.add(bm, role.replace("+ink", ""), *a, **kw)


def puff(keys, seams, deep=.016, n=2.3, segs=18, cap0=None, cap1=None):
    """An inflated tube: rolls that swell between stitched seams. `keys`:
    (y, rx, rz) from top to bottom; `seams`: heights from top to bottom.
    Returns the shape and a color function that darkens the stitches."""
    ys = [-q[0] for q in keys]
    at = lambda y, i: float(np.interp(-y, ys, [q[i] for q in keys]))
    rings = []
    for a, c in zip(seams, seams[1:]):
        for u, d in ((0, 0), (.10, .60), (.34, 1), (.66, 1), (.90, .60)):
            y = lerp(a, c, u)
            rings.append((y, at(y, 1) + deep * (d - .35), at(y, 2) + deep * (d - .35), n))
    y = seams[-1]
    rings.append((y, at(y, 1) - deep * .35, at(y, 2) - deep * .35, n))

    def shade(co):
        d = min(abs(co[1] - s) for s in seams)
        f = lerp(.60, 1.0, smoothstep(.0, .013, d))
        return (f, f * lerp(.93, 1, f), f * lerp(.82, 1, f))
    return vm.loft(rings, segs, cap0=cap0, cap1=cap1), shade


def tape_ring(y, half, rx, rz, n=2.3, segs=18):
    """Seal tape wrapped round a limb: a soft raised band."""
    return vm.loft([(y + half, rx - .012, rz - .012, n), (y + half * .8, rx, rz, n), (y - half * .8, rx, rz, n), (y - half, rx - .012, rz - .012, n)],
                   segs, cap0=None, cap1=None)


def hoop(y0, y1, rx, rz, n=2.0, segs=14, cz=0.0):
    """A flat band round something solid: no inside faces, unlike vm.band."""
    m = .006
    return vm.loft([(y1, rx - .018, rz - .018, n, 0, cz), (y1 - m * .3, rx, rz, n, 0, cz), (y0 + m * .3, rx, rz, n, 0, cz), (y0, rx - .018, rz - .018, n, 0, cz)],
                   segs, cap0=None, cap1=None)


def drum(r0, r1, h, segs=12, bevel=0.0):
    """vm.cylinder with plain cut rims, for a third of the triangles."""
    if not bevel:
        return vm.lathe([(r0, 0), (r1, h)], segs)
    return vm.lathe([(r0 - bevel, 0), (r0, bevel), (r1, h - bevel), (r1 - bevel, h)], segs)


def hexagon(r, turn=0.0):
    return [(r * math.cos(math.radians(60 * i + turn)), r * math.sin(math.radians(60 * i + turn))) for i in range(6)]


# ------------------------------------------------------------------ head

def _cap(q):
    """The knit cap: over the forehead and everything behind the temples."""
    return np.maximum(k.step(.040, .047, q[:, 2]), k.step(-.030, -.020, q[:, 1]))


def _cheeks(d, q):
    d = k.su(d, k.ell(q, (.041, -.064, -.040), (.024, .021, .019)), .022)
    return k.su(d, k.ell(q, (0, -.060, -.106), (.034, .028, .018)), .03)


def _tint(c, q, p):
    x, y, z = q.T
    front = y < -.04
    # Mouth corners turned up, laugh lines, freckles.
    c = k.mix(c, k.srgb("6A3A2C"), .8 * (np.abs(z + .0745 - 9.0 * x ** 2) < .0024) * (x < .027) * (y < -.07))
    spots = np.sin(p[:, 0] * 900) * np.sin(z * 1100 + p[:, 0] * 300)
    c = k.mix(c, k.srgb("8A5236"), .45 * (spots > .72) * (np.abs(z + .018) < .016) * front)
    return c


def _rim(i, n):
    """Yaw and pitch (radians) of the helmet's opening, a soft square."""
    a = 2 * math.pi * i / n
    c, s = math.cos(a), math.sin(a)
    return (math.radians(54) * math.copysign(abs(c) ** .74, c), math.radians(-7 + 32 * math.copysign(abs(s) ** .74, s)))


def _aim(yaw, pitch):
    return Vector((math.sin(yaw) * math.cos(pitch), math.sin(pitch), math.cos(yaw) * math.cos(pitch)))


def bowl(r, n, steps, center, inside=False):
    """A shell from the helmet's opening round to the back of the head."""
    bm = vm.bmesh.new()
    back = Vector((0, .12, -1)).normalized()
    rows = []
    for i in range(n):
        d0 = _aim(*_rim(i, n))
        a = d0.angle(back)
        row = []
        for j in range(steps):
            t = j / steps
            d = (d0 * math.sin((1 - t) * a) + back * math.sin(t * a)) / math.sin(a)
            row.append(bm.verts.new(Vector((d.x * r[0], d.y * r[1], d.z * r[2])) + center))
        rows.append(row)
    pole = bm.verts.new(Vector((back.x * r[0], back.y * r[1], back.z * r[2])) + center)
    for i in range(n):
        a, c = rows[i], rows[(i + 1) % n]
        for j in range(steps - 1):
            bm.faces.new((a[j], c[j], c[j + 1], a[j + 1]))
        bm.faces.new((a[-1], c[-1], pole))
    bm.normal_update()
    f = list(bm.faces)[steps]
    if (f.normal.dot(f.calc_center_median() - center) < 0) != inside:
        vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def head(b):
    h = b.bone("head")
    p = Pen(b, h, "head")
    size, sit = 1.32, tr(0, .018, .016)
    face = k.Face(size=size, skin="BC8259", warm="CC7250", lip="A25A48", dark="6B4330", hair_dark="1D5F5E", hair_light="3FA39B", iris="6A4A2C",
                  jaw=1.16, nose=1.12, brow=.9, hair=_cap, hair_deep=.010, extra=_cheeks, tint=_tint, brows=False)
    face.add(NoInk(b), h, front=30, back=7, pitches=[-72, -56, -47, -42, -37, -33, -30, -27, -24, -21, -18, -14, -10, -6, -3, 0, 3, 7, 11, 16, 24], ears=False, local=sit)
    for s in (-1, 1):
        brow = [face.at(x * s, -y, z) for x, z, y in ((.0125, .0265, .1005), (.024, .0325, .0995), (.038, .0320, .0945), (.054, .0195, .0785))]
        p.small(vm.tube(brow, .007, 6, [.0058, .0088, .0080, .0035]), "2E2018", sit)
        # Heavy, easy-going upper lids.
        lid = [face.at(x * s, -y, z) for x, z, y in ((.0190, .0035, .0868), (.0265, .0068, .0915), (.0365, .0070, .0898), (.0475, .0020, .0800))]
        p.small(vm.tube(lid, .005, 5, [.003, .0058, .0056, .003]), "9A6246", sit)
    # A strip of seal tape over a cut on the nose.
    strip = [face.on(a, -5.5 + a * .10, .0035) for a in (-19, -11, -5, 0, 5, 11, 19)]
    p.small(vm.ribbon([q for q, _ in strip], [n for _, n in strip], .019, .006), "F0853A", sit)
    # The rolled edge of the cap.
    edge = []
    for i in range(9):
        q, n = face.on(lerp(-66, 66, i / 8), 23 - 4 * abs(i - 4) / 4, .003)
        edge.append(q)
    p.small(vm.tube(edge, .013, 6), "2B7F7B", sit)

    # Helmet: a hard shell with a padded lining and a thick rubber rim.
    ctr = Vector((0, .018, -.022))
    p.suit(bowl((.250, .240, .245), 30, 7, ctr), SHELL)
    p.suit(bowl((.226, .218, .224), 20, 3, ctr, True), SUIT)
    rim = [Vector((d.x * .243, d.y * .234, d.z * .243)) + ctr for d in (_aim(*_rim(i, 30)) for i in range(30))]
    p(k.sweep(rim, (0, 0, 1), k.ring_pts(.021, .017, 5), close=True), DARK)
    # Orange tape from the brow over the back.
    for s in (-1, 1):
        pts, nrm = [], []
        for i in range(9):
            a = math.radians(lerp(30, 205, i / 8))
            d = Vector((.52 * s, math.sin(a), math.cos(a))).normalized()
            pts.append(Vector((d.x * .254, d.y * .244, d.z * .249)) + ctr); nrm.append(d)
        p.small(vm.ribbon(pts, nrm, .030, .010), TAPE)
    # The gold visor, closed: tinted glass that swells out of the rim, with the
    # face behind it and two streaks of light across it.
    def glass(yaw, pitch, lift=0.0):
        d = _aim(yaw, pitch)
        t = math.cos(yaw * 1.5) * math.cos((pitch + math.radians(7)) * 2.2)
        r = .236 + .042 * max(0.0, t) + lift
        return Vector((d.x * r, d.y * r * .97, d.z * r)) + ctr
    bm, n, mid = vm.bmesh.new(), 30, math.radians(-7)
    rows = [[bm.verts.new(glass(y * f, mid + (e - mid) * f)) for y, e in (_rim(i, n) for i in range(n))] for f in (1, .8, .55, .28)]
    pole = bm.verts.new(glass(0, mid))
    for i in range(n):
        j = (i + 1) % n
        for u, w in zip(rows, rows[1:]):
            bm.faces.new((u[i], u[j], w[j], w[i]))
        bm.faces.new((rows[-1][i], rows[-1][j], pole))
    bm.normal_update()
    if list(bm.faces)[0].normal.dot(Vector((0, 0, 1))) < 0:
        vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)
    p.lit(bm, "var:_mat_visor")
    for y0, y1 in ((-37, -29), (-25, -22)):
        g = [[glass(math.radians(lerp(y0, y1, u) + e * .45), math.radians(e), .003) for e in (-22, -12, -2, 8, 17)] for u in (0, .5, 1)]
        out, _ = k.shell(g, .002)
        p.small(out, "FFF0C4", ao=False)
    # Ear pods either side.
    for s in (-1, 1):
        pod = tr(.236 * s, .012, -.020) @ rot(z=-90 * s)
        p(drum(.060, .052, .040, 12, .008), LEATHER, pod)
        p.metal(drum(.034, .030, .020, 10, .005), GOLD, pod @ tr(0, .036, 0))
    # Headlamp on the brow.
    lamp = tr(0, .150, .206) @ rot(x=-20)
    p(k.block(.128, .058, .052, .012), LEATHER, lamp, flat=True)
    p.metal(drum(.031, .036, .030, 14, .005), STEEL, lamp @ tr(0, 0, .014) @ rot(x=90))
    p.lit(vm.ellipsoid(.028, .010, .028, 12, 5), "core", lamp @ tr(0, 0, .045) @ rot(x=90))
    for s in (-1, 1):
        p.small(k.bar(.018, .066, .058), TAPE, lamp @ tr(.049 * s, 0, 0), flat=True)
    # Headset: ear cups inside the shell and a microphone on a boom.
    for s in (-1, 1):
        p(drum(.052, .046, .040, 9, .010), DARK, sit @ tr(.104 * s, -.012, -.010) @ rot(z=-90 * s))
    p.small(vm.tube([(.128, -.030, .040), (.124, -.074, .092), (.092, -.090, .132), (.050, -.090, .148)], .0065, 5), DARK)
    p.small(vm.ellipsoid(.021, .014, .014, 8, 6), RUBBER, tr(.045, -.090, .149))
    # Seal: a fat orange collar under the helmet, on a steel ring.
    p(vm.torus(.178, .036, 22, 6, .85), TAPE, tr(0, -.208, 0) @ scl(1.08, 1, .95))
    p.metal(vm.band(-.184, -.158, .186, .172, 2, .022, 20), STEEL)


# ------------------------------------------------------------------ body

def body(b, hips, torso, chest):
    waist = vm.split(torso, hips, .10, .16)

    def pads(co):
        t = smoothstep(.22, .32, co[1])
        w = waist(co)
        return {chest: t, torso: w[torso] * (1 - t), hips: w[hips] * (1 - t)}
    p = Pen(b, pads, "torso")
    trunk, shade = puff(sorted(BODY.rings, key=lambda r: -r[0]), [.765, .635, .490, .350, .215, .06], .024, 2.5, 24, cap0=.3)
    p.suit(trunk, color=shade)
    b.add(vm.loft([(.09, .262, .196, 2.5), (.0, .270, .205, 2.5), (-.08, .255, .195, 2.5), (-.15, .185, .150, 2.4)], 20, cap0=None, cap1=.45), SUIT, hips, at="torso")

    # Front closure: a storm flap, the lit pressure seam and three tape toggles.
    ys = [.700, .655, .60, .53, .46, .40, .34, .28, .235]
    line = [BODY.on(0, y, .022) for y in ys]
    p.suit(vm.ribbon([q for q, _ in line], [m for _, m in line], .092, .020), SOFT)
    line = [BODY.on(0, y, .030) for y in ys[1:]]
    p.lit(vm.ribbon([q for q, _ in line], [m for _, m in line], .026, .014), SEAM)
    for y in (.610, .345):
        q, m = BODY.on(0, y, .030)
        p.small(k.bar(.128, .034, .018), TAPE, k.place(q, m), flat=True)
    # Tape round the ribs, broken by the harness, and up each side.
    for s in (-1, 1):
        for a0, a1 in ((40, 92), (92, 146)):
            out, _ = BODY.sheet(a0 * s, a1 * s, [.302, .264], .024, .014, 6)
            p.small(out, TAPE)
        out, _ = BODY.sheet(84 * s, 98 * s, [.60, .52, .44, .37], .025, .012, 3)
        p.small(out, TAPE)

    # Harness: over the shoulders to the canister, buckled across the chest.
    for s in (-1, 1):
        pts, nrm = [], []
        for x, y in ((.172, .225), (.166, .30), (.160, .40), (.158, .50), (.162, .60), (.166, .665), (.164, .715)):
            q, m = BODY.on(x * s, y, .036)
            pts.append(q); nrm.append(m)
        for v, n in (((.160, .783, .075), (0, 1, .6)), ((.158, .797, .0), (0, 1, 0)), ((.156, .770, -.09), (0, 1, -.5)), ((.150, .700, -.19), (0, .4, -1))):
            pts.append(Vector((v[0] * s, v[1], v[2]))); nrm.append(Vector(n))
        p(vm.ribbon(pts, nrm, .074, .022), LEATHER)
        inner = [q + m.normalized() * .007 for q, m in zip(pts, nrm)]
        p.small(vm.ribbon(inner, nrm, .012, .008), "C9A06A")
        q, m = BODY.on(.159 * s, .565, .042)
        p.metal(k.block(.094, .046, .020, .006), STEEL, k.place(q, m), flat=True)
        p.small(k.bar(.060, .018, .026), DARK, k.place(q, m), flat=True)
    line = [BODY.on(lerp(-.150, .150, i / 4), .478, .044) for i in range(5)]
    p(vm.ribbon([q for q, _ in line], [m for _, m in line], .036, .014), LEATHER)
    q, m = BODY.on(0, .478, .050)
    p.metal(k.block(.076, .054, .022, .008), GOLD, k.place(q, m), flat=True)
    p.lit(k.block(.040, .022, .020, .004), "team", k.place(q + m * .006, m), flat=True)
    # Pressure gauge on the right strap.
    q, m = BODY.on(-.160, .400, .042)
    f = k.place(q, m) @ rot(x=90)
    p.metal(drum(.047, .043, .026, 16, .006), BRASS, f)
    p.lit(drum(.034, .034, .006, 14), "core", f @ tr(0, .024, 0))
    p.small(k.bar(.006, .034, .006), RED, k.place(q + m * .032, m) @ rot(z=-35) @ tr(0, .010, .006))
    # A radio pouch under it and the sleeve the ripcord comes out of.
    q, m = BODY.on(.160, .465, .038)
    p.small(k.block(.054, .052, .022, .006), TAPE, k.place(q, m), flat=True)

    # Belt: leather over a band of team light, with a gold buckle.
    w = Pen(b, waist, "torso")
    w(vm.loft([(.198, .292, .222, 2.5), (.190, .304, .234, 2.5), (.140, .304, .234, 2.5), (.132, .292, .222, 2.5)], 24, cap0=None, cap1=None), LEATHER)
    w.lit(vm.loft([(.134, .290, .220, 2.5), (.126, .302, .232, 2.5), (.102, .302, .232, 2.5), (.094, .286, .216, 2.5)], 24, cap0=None, cap1=None), "team")
    w.metal(k.block(.112, .088, .028, .010), STEEL, tr(0, .160, .238), flat=True)
    w.metal(k.plate(hexagon(.030), .024, .004), GOLD, tr(0, .160, .250), flat=True)
    belt = k.Skin([(.30, .300, .228), (-.10, .300, .228)], 2.5)
    # Tent pegs in a leather quiver (left front) and foam cartridges (right front).
    q, m = belt.around(47, .085, .034)
    f = k.place(q, m)
    w(k.block(.125, .130, .062, .012, (1.12, 1.15)), LEATHER, f, flat=True)
    w.small(k.bar(.144, .022, .076), TAPE, f @ tr(0, .040, 0), flat=True)
    for i, (x, z) in enumerate(((-.040, .004), (-.013, -.012), (.014, .008), (.041, -.006))):
        g = f @ tr(x, .055, z) @ rot(z=-x * 130)
        w.metal(vm.tube([(0, 0, 0), (0, .085 + .008 * (i % 2), 0), (.005, .102, 0), (.020, .108, 0), (.028, .096, 0)], .0085, 4), STEEL, g)
    q, m = belt.around(-46, .100, .030)
    f = k.place(q, m)
    w(k.block(.135, .066, .044, .010), LEATHER, f, flat=True)
    for i in range(3):
        g = f @ tr(-.043 + i * .043, -.056, .006)
        w.small(drum(.0185, .0185, .125, 8, .004), FOAM, g)
        w.metal(drum(.015, .012, .018, 8), BRASS, g @ tr(0, .124, 0))
        w.small(drum(.020, .020, .020, 8), CREAM, g @ tr(0, .016, 0))
    # Holster loop for the foam gun.
    w(vm.band(-.020, .020, .062, .074, 2.6, .012, 14), LEATHER, tr(-.318, .080, -.110))
    w(k.block(.030, .13, .060, .008), LEATHER, tr(-.298, .125, -.110), flat=True)


def ripcord(b):
    p = Pen(b, b.bone("_ring_chest"), "_ring_chest", ink=False)
    p(vm.torus(.046, .0125, 14, 5), RED, tr(0, -.012, .006) @ rot(x=90))
    p(k.block(.050, .026, .028, .006), RED, tr(0, .036, .004), flat=True)
    p = Pen(b, b.bone("_ring_hand"), "_ring_hand", ink=False)
    p(vm.torus(.046, .0125, 14, 5), RED, rot(x=90))
    b.keep_part("_cord")


# ------------------------------------------------------------------ the shelter on the back

def canister(b):
    pack, lid = b.bone("_pack"), b.bone("_lid")
    p = Pen(b, pack, "_pack")
    # Pleated canvas between ten tent poles, on a steel base, under a collar.
    poles, bm = 10, vm.bmesh.new()
    segs, hs = poles * 4, (.115, .18, .40, .62, .875)
    rows = []
    for y in hs:
        pinch = max(math.exp(-((y - .18) / .035) ** 2), math.exp(-((y - .62) / .035) ** 2))
        row = []
        for i in range(segs):
            u = i % 4
            r = (.222, .231, .243, .231)[u] + (.0 if u else -.004)
            r = lerp(r, .228, .8 * pinch)
            a = 2 * math.pi * i / segs
            row.append(bm.verts.new((r * math.sin(a), y, r * math.cos(a))))
        rows.append(row)
    for a, c in zip(rows, rows[1:]):
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((a[i], a[j], c[j], c[i]))
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    def cloth(co):
        r = math.hypot(co.x, co.z)
        t = smoothstep(.218, .242, r)
        return tuple(k.srgb("7E5F38") * (1 - t) + k.srgb("C49C62") * t)
    p(bm, cloth)
    for i in range(poles):
        a = 2 * math.pi * (i + .5) / poles + math.pi / poles
        if math.cos(a) > .6:
            continue  # behind Bivouac's back
        x, z = .240 * math.sin(a), .240 * math.cos(a)
        p.metal(vm.tube([(x, .08, z), (x, .90, z)], .0115, 6), STEEL)
    p.suit(vm.loft([(.0, .170, .170, 2), (.022, .225, .225, 2), (.048, .256, .256, 2), (.112, .258, .258, 2), (.124, .246, .246, 2)], 20, cap0=.15, cap1=None), SHELL)
    p.small(hoop(.066, .088, .264, .264, 2, 20), TAPE)
    p.suit(vm.loft([(.868, .246, .246, 2), (.880, .260, .260, 2), (.925, .260, .260, 2), (.938, .246, .246, 2)], 20, cap0=None, cap1=0), SHELL)
    for y in (.18, .62):
        p(tape_ring(y, .027, .262, .262, 2, 20), TAPE)
        for s in (-1, 1):
            f = tr(.262 * s, y, -.02) @ rot(y=90 * s)
            p.metal(k.block(.070, .066, .022, .006), STEEL, f, flat=True)
    # Lit pressure seam up the back, in a cream spine.
    p.suit(k.block(.080, .700, .034, .010), SHELL, tr(0, .50, -.248), flat=True)
    p.lit(k.block(.030, .640, .030, .006), SEAM, tr(0, .50, -.256), flat=True)
    for y in (.18, .62):
        p.small(k.bar(.092, .050, .036), TAPE, tr(0, y, -.254), flat=True)
    # Home's emblem on the back: a planet with its ring.
    f = tr(0, .405, -.268) @ rot(y=180)
    p.small(drum(.068, .068, .016, 16), "2E4C74", f @ rot(x=90) @ tr(0, -.006, 0))
    p.small(vm.ellipsoid(.034, .034, .014, 10, 5), GOLD, f @ tr(0, 0, .010))
    p.small(vm.torus(.052, .0055, 14, 3), CREAM, f @ tr(0, 0, .014) @ rot(z=-20) @ rot(x=66))
    # Valve on the right side, bracket for the lantern on the left.
    p.metal(drum(.020, .020, .040, 8), BRASS, tr(-.250, .40, -.02) @ rot(z=90))
    p(vm.torus(.036, .010, 14, 5), RED, tr(-.296, .40, -.02) @ rot(z=90))
    p.metal(vm.tube([(.245, .780, .02), (.265, .860, .03), (.300, .885, .03), (.330, .868, .03), (.330, .840, .03)], .010, 6), STEEL)

    # Lid: a taped dome with the red handle on its hub.
    q = Pen(b, lid, "_lid")
    dome = [(.252, -.006), (.258, .006), (.250, .040), (.222, .082), (.176, .116), (.112, .140), (.050, .150)]
    q.suit(vm.lathe(dome, 24), SHELL)
    q.lit(vm.torus(.258, .0135, 24, 4, .9), "team", tr(0, .006, 0))
    for i in range(6):
        a = 2 * math.pi * i / 6
        pts, nrm = [], []
        for r, y in dome[2:]:
            pts.append((r * 1.012 * math.sin(a), y + .005, r * 1.012 * math.cos(a)))
            nrm.append(Vector((math.sin(a) * r, .10, math.cos(a) * r)))
        q.small(vm.ribbon(pts, nrm, .030, .010, [.036, .034, .030, .026, .022]), TAPE)
    q.metal(drum(.062, .050, .024, 14, .006), STEEL, tr(0, .142, 0))
    q(vm.tube([(-.036, .160, 0), (-.040, .196, 0), (-.022, .216, 0), (.022, .216, 0), (.040, .196, 0), (.036, .160, 0)], .013, 7), RED)

    # The canvas inside: six gores on bent poles that spring out on Inflate.
    for i in range(6):
        name = "_strips[%d]" % i
        g = []
        for c in range(3):
            u = c - 1.0
            g.append([(.020 - .030 * u * u + .030 * t * t, lerp(-.05, .25, t), u * lerp(.072, .050, t * t)) for t in (0, .4, .75, 1)])
        s = Pen(b, b.bone(name), name)
        out, back = k.shell(g, .010)
        s(vm.merge(out, back), k.fade(CANVAS, "E6C78E", -.05, .2, 1), ao=False)
        s.small(vm.tube([r[-1] for r in g], .011, 4), TAPE)
        s.metal(vm.tube([(.034 + .030 * t * t, lerp(-.05, .27, t), 0) for t in (0, .5, 1)], .008, 5), STEEL)

    # Canvas skirt hanging under the base, orange hem, brass eyelets.
    tarp = b.bone("_tarp")
    rule = lambda co: {tarp: 1.0}
    t = Pen(b, rule, "_tarp")

    def fold(u, v, off=0.0):
        a = math.radians(180 + 74 * u)
        r = .238 + .040 * v + .014 * v * math.cos(u * 13) + off
        return (r * math.sin(a), .010 - (.265 - .05 * u * u) * v, r * math.cos(a))
    g = [[fold(lerp(-1, 1, i / 18), j / 3) for j in range(4)] for i in range(19)]
    out, back = k.shell(g, .010)
    t(vm.merge(out, back), k.fade("C49C62", CANVAS, -.25, 0, 1))
    t.small(vm.tube([fold(lerp(-1, 1, i / 18), .985, .002) for i in range(19)], .010, 4), TAPE)
    for u in (-.72, -.24, .24, .72):
        v = Vector(fold(u, .84, .006))
        t.small(vm.torus(.014, .005, 7, 3), BRASS, k.place(v, (v.x, 0, v.z)) @ rot(x=90))


def lantern(b):
    p = Pen(b, b.bone("_lantern"), "_lantern")
    p.metal(vm.tube([(-.045, -.070, 0), (-.040, -.020, 0), (0, .004, 0), (.040, -.020, 0), (.045, -.070, 0)], .0065, 5), STEEL)
    p(vm.lathe([(.022, -.036), (.034, -.050), (.062, -.074), (.062, -.088)], 9), TAPE)
    p.lit(vm.lathe([(.040, -.086), (.049, -.120), (.049, -.155), (.040, -.190)], 9), "core")
    p(vm.lathe([(.058, -.186), (.062, -.194), (.062, -.222), (.050, -.234)], 9), LEATHER)
    for i in range(4):
        a = math.pi * (i + .5) / 2
        x, z = .056 * math.cos(a), .056 * math.sin(a)
        p.small(vm.tube([(x, -.084, z), (x, -.190, z)], .0055, 4), DARK)
    p.small(vm.torus(.054, .0055, 10, 3), DARK, tr(0, -.138, 0))


def rope(b):
    p = Pen(b, b.bone("_rope"), "_rope")
    p.metal(vm.torus(.024, .006, 12, 5), STEEL, tr(0, .004, 0) @ rot(z=90))
    for i, (x, s) in enumerate(((-.020, .94), (.000, 1.04), (.020, .98))):
        loop = []
        for j in range(13):
            a = 2 * math.pi * j / 12
            loop.append((x + .006 * math.sin(3 * a + i), -.105 * s + .098 * s * math.cos(a), .070 * s * math.sin(a)))
        p.small(vm.tube(loop, .0130, 4), ("F08A3E", "E9DDBE", "D9682A")[i])
    for y in (-.024, -.040, -.056):
        p.small(vm.torus(.030, .011, 8, 4), "E9DDBE", tr(0, y, 0) @ scl(1.05, 1, .85))


# ------------------------------------------------------------------ tools

def foam_gun(b, name, m):
    """The foam gun, nozzle along +Z and grip along -Y in the space of `m`."""
    p = Pen(b, b.bone(name), name, m, ink=False)
    p(k.block(.074, .105, .175, .014), "6B6F73", tr(0, .062, .035), flat=True)
    p.small(k.block(.082, .030, .110, .005), TAPE, tr(0, .050, .040), flat=True)
    p(k.block(.044, .130, .056, .010), DARK, tr(0, -.040, 0) @ rot(x=8), flat=True)
    p.small(vm.tube([(0, -.012, .028), (0, -.040, .066), (0, -.010, .092)], .007, 5), DARK)
    p(vm.lathe([(.034, 0), (.040, .012), (.040, .050), (.030, .062), (.030, .090), (.050, .125), (.050, .140)], 10), CREAM, tr(0, .066, .115) @ rot(x=90))
    p.small(vm.torus(.046, .010, 10, 4), TAPE, tr(0, .066, .240) @ rot(x=90))
    p.small(drum(.050, .050, .135, 12), FOAM, tr(0, .158, -.045) @ rot(x=90))
    for z in (-.040, .064):
        p.metal(drum(.055, .055, .018, 12), STEEL, tr(0, .158, z - .009) @ rot(x=90))
    p.small(k.bar(.018, .012, .090), "D8FFF9", tr(-.026, .200, .020), flat=True)
    p.small(vm.tube([(0, .150, .070), (0, .150, .110), (0, .110, .135)], .011, 6), DARK)


def patch_panel(p, m, clip=False, cut=.003):
    """One hex panel in the XY plane: cream rim, lit face. The hull paint always
    carries an outline, so a panel that hides gets a painted rim instead."""
    rim = vm.slab(hexagon(.095), .012, cut, 1)
    if p.ink:
        p.suit(rim, SHELL, m, flat=True)
    else:
        p.small(rim, CREAM, m, flat=True)
    p.lit(vm.slab(hexagon(.077), .019, 0), "tint", m, flat=True)
    if clip:
        p.small(k.block(.150, .022, .032, .004), TAPE, m, flat=True)


def mallet(b):
    p = Pen(b, b.bone("_mallet"), "_mallet", ink=False)
    along = rot(x=90)
    p(vm.loft([(-.125, .020, .024, 2), (-.110, .027, .031, 2), (-.04, .022, .026, 2), (.10, .023, .027, 2), (.24, .019, .024, 2), (.43, .024, .030, 2)], 8, cap0=.3, cap1=0), WOOD, along)
    for i in range(5):
        p.small(vm.torus(.026, .0085, 8, 3), LEATHER, tr(0, 0, -.070 + i * .030) @ along @ scl(1, 1, 1.12))
    p.small(vm.tube([(0, 0, -.115), (.02, -.05, -.130), (.0, -.095, -.120), (-.02, -.05, -.112), (0, 0, -.108)], .006, 5), TAPE)
    side = tr(0, 0, .43) @ rot(z=90)
    p(vm.lathe([(.078, -.160), (.096, -.148), (.106, -.110), (.106, -.050), (.094, -.044), (.094, .044), (.106, .050), (.106, .110), (.096, .148), (.078, .160)], 14), RUBBER, side)
    for s in (-1, 1):
        p(vm.loft([(.076, .102, .102, 2), (.080, .113, .113, 2), (.106, .113, .113, 2), (.110, .102, .102, 2)], 14, cap0=None, cap1=None), TAPE, side @ scl(1, s, 1))
    p.metal(vm.loft([(-.044, .092, .092, 2), (-.038, .102, .102, 2), (.038, .102, .102, 2), (.044, .092, .092, 2)], 14, cap0=None, cap1=None), STEEL, side)
    p.metal(k.block(.062, .072, .060, .008), STEEL, tr(0, 0, .335), flat=True)
    p.metal(k.plate(hexagon(.030), .022, .004), GOLD, tr(0, .100, .43) @ rot(x=-90), flat=True)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, KNEE, ANKLE)
    p = Pen(b, vm.split(thigh, shin, KNEE, .14), name)
    keys = [(.08, .110, .115), (.0, .140, .150), (-.15, .142, .150), (-.30, .130, .138), (-.43, .110, .118), (-.51, .112, .120), (-.60, .124, .132), (-.70, .112, .122)]
    up, shade = puff(keys, [.08, -.075, -.245, -.420], .021, 2.3, 14, cap0=.5)
    p.suit(up, color=shade)
    low, shade = puff(keys, [-.420, -.560, -.710], .018, 2.3, 14)
    p.suit(low, color=shade)
    # Knee: tape under a hard hex pad.
    p(tape_ring(-.560, .018, .125, .133, segs=16), TAPE, bone=shin)
    at_knee = vm.split(thigh, shin, KNEE, .05)
    p.suit(k.shard(k.slate(hexagon(.086, 30), .046, -.020, shrink=.66), .007), SOFT, tr(0, -.470, .108) @ scl(1, .92, 1), bone=at_knee, flat=True)
    p.small(k.plate(hexagon(.034, 30), .012, .003), TAPE, tr(0, -.470, .156), bone=at_knee, flat=True)
    # Boot: fat, strapped, on a lugged sole, with a cream toe cap.
    k.boot(b, name, shin, -.90, SOFT, sole=SOFT, w=1.50, length=1.22, top=.215, shaft=1.10)
    p.suit(vm.sphere_patch(.113, -88, 88, 3, 80, 10, 5, ry=.074, rz=.112, center=(0, -.876, .110)), SHELL, bone=shin)
    p(tape_ring(-.700, .020, .124, .130, segs=16), TAPE, bone=shin)
    p.small(hoop(-.786, -.758, .112, .134, 2.5, cz=.018), TAPE, bone=shin)
    p.metal(k.block(.046, .044, .018, .005), STEEL, tr(.110 * side, -.772, .02) @ rot(y=90 * side), bone=shin, flat=True)
    # A tape stripe down the outside of the thigh.
    sk = k.Skin([(q[0], q[1], q[2]) for q in keys], 2.3)
    out, _ = sk.sheet(90 * side - 9, 90 * side + 9, [-.02, -.11, -.20, -.29, -.395], .015, .010, 3)
    p.small(out, TAPE, bone=thigh)


def arm(b, name, hand, side, pad):
    upper, fore = b.arm(name, ELBOW)
    elbow = vm.split(upper, fore, ELBOW, .11)
    p = Pen(b, elbow, name)
    # Shoulder: a fat quilted cap on the model's own pad.
    cap, shade = puff([(.135, .070, .070), (.10, .122, .122), (.03, .148, .152), (-.05, .150, .154), (-.12, .130, .134)], [.135, .015, -.125], .022, 2.1, 14, cap0=.45)
    p.suit(cap, color=shade, bone=b.bone(pad))
    p(tape_ring(-.128, .014, .134, .138, 2.1, 16), LEATHER, bone=b.bone(pad))
    keys = [(-.08, .104, .106), (-.20, .110, .112), (-.30, .102, .104), (-.36, .090, .092), (-.44, .098, .098), (-.52, .092, .092), (-.60, .076, .078)]
    up, shade = puff(keys, [-.08, -.235, -.345], .016, 2.1, 14)
    p.suit(up, color=shade)
    low, shade = puff(keys, [-.345, -.460, -.580], .017, 2.1, 14)
    p.suit(low, color=shade)
    p.lit(tape_ring(-.172, .015, .129, .131, 2.1, 16), "team", bone=upper)
    p(tape_ring(-.345, .018, .107, .109, 2.1, 16), TAPE)
    p.metal(hoop(-.598, -.566, .092, .094, 2.1), STEEL, bone=fore)
    # Work gloves with a taped cuff.
    g = Pen(b, b.bone(hand), hand)
    g.suit(vm.loft([(.052, .080, .084, 2.1), (.030, .086, .090, 2.1), (.004, .074, .080, 2.1), (-.015, .056, .064, 2.1)], 14, cap0=None, cap1=0), SOFT)
    g.small(hoop(.018, .036, .092, .096, 2.1), TAPE)
    if side < 0:
        g.suit(k.fist(-side, .024), SOFT, tr(.004 * side, -.040, .030) @ rot(x=20) @ scl(1.42, 1.42, 1.42))
        g.small(k.block(.026, .060, .128, .006), LEATHER, tr(-.080, -.024, .030) @ rot(x=20), flat=True)
    else:
        g.suit(k.open_hand(side, 1.5, 1.32), SOFT, tr(0, .008, 0))
        # Mission patch: Home's planet on the shoulder.
        f = tr(.160, .012, .030) @ rot(y=80)
        s = Pen(b, b.bone(pad), name)
        s.small(drum(.052, .052, .020, 14), "2E4C74", f @ rot(x=90) @ tr(0, -.006, 0))
        s.small(vm.ellipsoid(.026, .026, .010, 8, 5), GOLD, f @ tr(0, 0, .015))
        s.small(vm.torus(.040, .0045, 12, 3), CREAM, f @ tr(0, 0, .018) @ rot(z=-20) @ rot(x=66))
        # The rack of patch panels, fanned like cards.
        r = Pen(b, b.bone("_stack"), "_stack")
        r.suit(k.block(.040, .150, .100, .010), SOFT, tr(.012, .0, 0), flat=True)
        for i in range(4):
            patch_panel(r, tr(.044 + .022 * i, .014 * i - .020, .010 * i) @ rot(x=13 * i - 18) @ rot(y=66), cut=.003 if i == 3 else 0)
        for z in (-.045, .045):
            r.metal(vm.tube([(.020, -.076, z), (.124, -.082, z), (.124, -.030, z)], .0065, 5), STEEL)
        for y in (-.545, -.440):
            p(hoop(y - .012, y + .012, .114, .114, 2.1), LEATHER, bone=fore)


def build(b: vm.Build):
    hips, torso, chest = b.bone("hips"), b.bone("torso"), b.bone("0/2/2/0")
    body(b, hips, torso, chest)
    ripcord(b)
    canister(b)
    lantern(b)
    rope(b)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", "hand_l", 1, "0/2/7/0")
    arm(b, "arm_r", "hand_r", -1, "0/2/6/0")
    head(b)
    mallet(b)
    foam_gun(b, "_hand_gun", tr(0, .0, -.010))
    foam_gun(b, "_hip_gun", b.mat("_hip_gun").inverted() @ b.mat("torso") @ tr(-.335, .125, -.110) @ rot(x=80) @ scl(.86, .86, .86))
    p = Pen(b, b.bone("_hand_panel"), "_hand_panel", ink=False)
    patch_panel(p, tr(), True)
