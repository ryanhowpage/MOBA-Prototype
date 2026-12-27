"""Relay Leviathan (relay_beast): the Shroud creature that nests in the dormant
Prime Gate and feeds on its charge. Made by Opus 5.6 (Dec 2026).

A vast void manta. Its hide is dark violet with a manta's pale shoulder hooks
over a ribbed lilac belly, and light veins run out along its wings from the
charge it has swallowed (the Core). Pieces of the gate have grown into it: a
broken ring round the Core, three finned plates down the spine, a brow plate
and a shard stuck in one wing.

Pivots: Body, wing_l/r and wingtip_l/r (the wing folds at a hinge under the
thumb claw), Head, Eye, jaw, lobe_l/r (horn lobes), gill_l/r (slats over the
glow), plate_0..2 (spine plates, hinged at the front), tail0..6, fluke_l/r.
The Core keeps drawing: its enraged glow swaps that part's material.
"""

import math

import bmesh
import numpy as np
import vm
from vm import lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SKIN = "rgb:FFFFFF"        # matte and inked: every color comes per vertex
INKY, DARK, MID, LIGHT = "221A38", "3A2D5E", "5F4C92", "9484C6"
PALE, BELLY = "CFC6EC", "A99CD4"
BONE, BONE_D = "E6DCCB", "8D7F86"
ALLOY, ALLOY_L, ALLOY_D = "8F9BB0", "C3CDDC", "4C566B"
GAPE = 7.0                 # degrees the mouth hangs open at rest
HINGE = 1.45               # where the wing folds, out along it


# ---------------------------------------------------------------- helpers

def flat(c):
    c = tuple(k.srgb(c))
    return lambda co: c


def mix(a, b, t):
    return tuple(lerp(p, q, t) for p, q in zip(a, b))


def ramp(by, *stops):
    """Paint through (value, color) stops, `by` a function of the point."""
    stops = [(v, tuple(k.srgb(c))) for v, c in stops]

    def fn(co):
        x = by(co)
        if x <= stops[0][0]:
            return stops[0][1]
        for (a, ca), (b, cb) in zip(stops, stops[1:]):
            if x <= b:
                return mix(ca, cb, smoothstep(a, b, x))
        return stops[-1][1]
    return fn


def curve(pts):
    """A smooth function through (x, y) points (monotone cubic)."""
    xs = np.array([p[0] for p in pts], float)
    ys = np.array([p[1] for p in pts], float)
    d = np.diff(ys) / np.diff(xs)
    m = np.concatenate([[d[0]], np.where(d[:-1] * d[1:] > 0, 2 * d[:-1] * d[1:] / (d[:-1] + d[1:] + 1e-12), 0), [d[-1]]])

    def fn(x):
        x = min(max(x, xs[0]), xs[-1])
        i = min(int(np.searchsorted(xs, x, 'right')) - 1, len(xs) - 2)
        h = xs[i + 1] - xs[i]
        t = (x - xs[i]) / h
        return float((2 * t ** 3 - 3 * t ** 2 + 1) * ys[i] + (t ** 3 - 2 * t ** 2 + t) * h * m[i]
                     + (3 * t ** 2 - 2 * t ** 3) * ys[i + 1] + (t ** 3 - t ** 2) * h * m[i + 1])
    return fn


def skin(loops):
    """A closed body through loops of points, each end closed by a fan."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in lp] for lp in loops]
    n = len(vs[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    for lp, src in ((vs[0], loops[0]), (vs[-1], loops[-1])):
        c = bm.verts.new(tuple(np.mean(np.array(src), 0)))
        for i in range(n):
            bm.faces.new((lp[i], lp[(i + 1) % n], c))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


class Hull:
    """A body along Z from rows (z, half width, top, bottom, squareness, y),
    and points on its top."""

    def __init__(self, rows):
        rows = sorted(rows)
        self.z0, self.z1 = rows[0][0], rows[-1][0]
        self.f = [curve([(r[0], r[i]) for r in rows]) for i in range(1, 6)]

    def loop(self, z, segs):
        w, top, bot, n, cy = (f(z) for f in self.f)
        out = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            c, s = math.cos(a), math.sin(a)
            out.append((w * math.copysign(abs(c) ** (2 / n), c), cy + (top if s > 0 else bot) * math.copysign(abs(s) ** (2 / n), s), z))
        return out

    def mesh(self, steps, segs, nose=0.6, tail=0.6, round_=(0.6, 1.1, 1.42)):
        """Rows evenly spaced, and a rounded end past each end row."""
        zs = [lerp(self.z0, self.z1, i / steps) for i in range(steps + 1)]
        loops = [self.loop(z, segs) for z in zs]
        for end, z, sign, b in ((0, self.z0, -1, tail), (-1, self.z1, 1, nose)):
            base = np.array(loops[end])
            c = base.mean(0)
            r = float(np.abs(base[:, 1] - c[1]).max()) * b
            extra = [((base - c) * math.cos(a) + c + np.array([0, 0, sign * r * math.sin(a)])).tolist() for a in round_]
            loops = list(reversed(extra)) + loops if end == 0 else loops + extra
        return skin(loops)

    def top(self, x, z, lift=0.0):
        w, top, _, n, cy = (f(z) for f in self.f)
        return (x, cy + top * max(0.0, 1 - abs(x / w) ** n) ** (1 / n) + lift, z)

    def low(self, x, z, lift=0.0):
        w, _, bot, n, cy = (f(z) for f in self.f)
        return (x, cy - bot * max(0.0, 1 - abs(x / w) ** n) ** (1 / n) - lift, z)


def limb(pts, radii, side=(1, 0, 0), segs=8):
    """A tapering horn or fin through points; radii are (across, thick)."""
    c = [curve([(i, p[a]) for i, p in enumerate(pts)]) for a in range(3)]
    r = [curve([(i, q[a]) for i, q in enumerate(radii)]) for a in range(2)]
    n = (len(pts) - 1) * 2
    ts = [(len(pts) - 1) * i / n for i in range(n + 1)]
    return k.sweep([[f(t) for f in c] for t in ts], side, [k.ring_pts(max(r[0](t), .003), max(r[1](t), .003), segs) for t in ts])


def tooth(length, r, segs=5):
    """A cone along +Y, for teeth and spines."""
    return vm.tube([(0, -.02, 0), (0, length * .5, length * .06), (0, length, length * .22)], r, segs, [r, r * .7, r * .06])


def sheet(fn, us, vs, thick):
    """A plate lying on a surface: fn(u, v) over a grid, `thick` deep."""
    return vm.merge(*k.shell([[fn(u, v) for v in vs] for u in us], thick))


def spread(a, b, n):
    return [lerp(a, b, i / (n - 1)) for i in range(n)]


# ---------------------------------------------------------------- the wing

class Wing:
    """The wing in its pivot's space, x out along it (mirrored by `s`)."""

    lead = staticmethod(curve([(-.3, .52), (0, .80), (.35, .86), (.8, .66), (1.2, .36), (1.45, .14), (1.9, -.30), (2.3, -.76), (2.58, -1.20), (2.72, -1.56)]))
    thick = staticmethod(curve([(-.3, .05), (-.16, .10), (.06, .19), (.5, .165), (1.0, .125), (1.45, .095), (1.9, .068), (2.3, .045), (2.6, .024), (2.72, .010)]))
    SPURS = [(-.3, -.66), (.42, -1.14), (.95, -1.10), (1.45, -1.06), (2.02, -1.27), (2.72, -1.63)]

    def trail(self, x):
        """The back edge: membrane drawn in between the finger tips."""
        for (x0, z0), (x1, z1) in zip(self.SPURS, self.SPURS[1:]):
            if x <= x1:
                t = max(0.0, (x - x0) / (x1 - x0))
                return lerp(z0, z1, t) + (.0 if x0 < 0 else .16 * (1 - .35 * (x0 > 1.9))) * math.sin(math.pi * t) ** .8
        return self.SPURS[-1][1]

    @staticmethod
    def mid(x):
        return -.22 * (max(x, 0.0) / 2.5) ** 2.2

    def half(self, x, v):
        """Half the thickness at share v of the chord, 0 the front."""
        p = math.sqrt(max(0.0, 1 - (1 - v / .24) ** 2)) if v < .24 else (1 - (v - .24) / .76) ** .85
        return self.thick(x) * max(p, .0) + .008

    def at(self, x, v, lift=0.0, up=1):
        z = lerp(self.lead(x), self.trail(x), v)
        return (x, self.mid(x) + up * (self.half(x, v) + lift), z)

    def on(self, x, z, lift=0.0, up=1):
        a, b = self.lead(x), self.trail(x)
        return self.at(x, min(max((z - a) / (b - a), 0.0), 1.0), lift, up)

    VS = [0, .02, .07, .15, .26, .40, .56, .72, .87, 1]

    def panel(self, x0, x1, n, round0=False, round1=False):
        """The wing from x0 to x1. A rounded end turns inside its neighbor's
        at the hinge, so the fold never opens."""
        loops = []
        m = [(v, 1) for v in self.VS] + [(v, -1) for v in reversed(self.VS)]

        def cap(x, sign):
            out = []
            for a in (.55, 1.0, 1.35):
                lp = []
                for v, up in m:
                    _, y, z = self.at(x, v)
                    h = y - self.mid(x)
                    lp.append((x + sign * h * math.sin(a), self.mid(x) + up * h * math.cos(a), z))
                out.append(lp)
            return out
        xs = [lerp(x0, x1, i / n) for i in range(n + 1)]
        if round0:
            loops += list(reversed(cap(x0, -1)))
        loops += [[self.at(x, v, 0, up) for v, up in m] for x in xs]
        if round1:
            loops += cap(x1, 1)
        return skin(loops)

    def color(self, co):
        x = abs(co.x)
        a, b = self.lead(x), self.trail(x)
        v = min(max((co.z - a) / (b - a), 0), 1)
        if co.y >= self.mid(x):
            c = ramp(lambda _: v, (0, DARK), (.22, DARK), (.55, MID), (.86, LIGHT), (1, PALE))(co)
            return mix(c, tuple(k.srgb(INKY)), .55 * smoothstep(1.7, 2.6, x) * (1 - .6 * v))
        return ramp(lambda _: v, (0, MID), (.15, BELLY), (.6, BELLY), (.9, MID), (1, PALE))(co)


def flip(bm, s):
    """The right side's piece, mirrored for the left."""
    return bm if s > 0 else vm.moved(bm, vm.scl(-1, 1, 1))


def wings(b, glow):
    w = Wing()
    for side, s in (("l", -1), ("r", 1)):
        key, tip = "wing_" + side, "wingtip_" + side
        wb, tb = b.bone(key), b.bone(tip)
        off = b.pos(key) - b.pos(tip)       # the outer half is drawn in the wing's space

        def put(bm, role, outer=False, color=None, ao=True, is_flat=False, s=s, key=key, tip=tip, wb=wb, tb=tb, off=off):
            bm = flip(bm, s)
            if outer:
                b.add(bm, role, tb, at=tip, local=tr(*off), color=color, ao=ao, flat=is_flat)
            else:
                b.add(bm, role, wb, at=key, color=color, ao=ao, flat=is_flat)
        # No baked shade: it would show as a stain when the root lifts out of the body.
        put(w.panel(-.16, HINGE, 12, round1=True), SKIN, color=w.color, ao=False)
        put(w.panel(HINGE, 2.72, 11, round0=True), SKIN, True, color=w.color, ao=False)

        # The front edge: a bone ridge, broken at the hinge by the thumb claw.
        bone = ramp(lambda co: abs(co.x), (.2, BONE_D), (.6, BONE), (2.2, BONE), (2.7, BONE_D))
        for outer, xs in ((False, spread(.36, HINGE - .02, 9)), (True, spread(HINGE + .04, 2.72, 9))):
            g = []
            for u in range(3):
                g.append([(x, w.mid(x) + (u - 1) * -.85 * w.half(x, .10) * f, w.lead(x) + (.034 if u == 1 else -(.035 + .02 * (1 - x / 2.8)) * f)) for x in xs
                          for f in (smoothstep(.34, .85, x),)])
            put(sheet(lambda u, v, g=g: g[u][v], range(3), range(len(xs)), .03), SKIN, outer, color=bone)
        y, z = w.mid(HINGE), w.lead(HINGE)
        put(vm.moved(vm.ellipsoid(.10, .118, .15, 10, 7), tr(HINGE, y, z - .10)), SKIN, color=flat(BONE_D))
        put(limb([(HINGE - .02, y + .07, z - .06), (HINGE + .07, y + .16, z + .07), (HINGE + .22, y + .19, z + .13), (HINGE + .36, y + .15, z + .08)],
                 [(.065, .065), (.055, .05), (.036, .034), (.004, .004)], (0, 1, 0), 7), SKIN,
            color=ramp(lambda co: abs(co.x), (HINGE, BONE_D), (HINGE + .16, BONE)))

        # Finger bones to the points of the back edge, each with a light vein.
        ribs = [(False, (.16, .42), (.42, -1.12)), (False, (.52, .52), (.95, -1.08)), (True, (1.62, -.18), (2.02, -1.25))]
        for outer, (x0, z0), (x1, z1) in ribs:
            pts = []
            for i in range(8):
                t = i / 7
                x = lerp(x0, x1, t ** 1.25)
                pts.append(w.on(x, lerp(z0, z1, t), .008))
            put(vm.tube(pts, .03, 6, [.026, .044, .042, .038, .034, .03, .026, .012]), SKIN, outer, color=flat(INKY))
            vein = [w.on(lerp(x0, x1, t ** 1.25) + .075, lerp(z0, z1, t), .004) for t in spread(.22, .84, 8)]
            put(vm.tube(vein, .015, 4, [.006, .017, .018, .017, .015, .013, .010, .004]), glow, outer, ao=False)
            # The bone point past the edge.
            put(limb([(x1 - .01, w.mid(x1), z1 + .10), (x1 + .02, w.mid(x1), z1 - .02), (x1 + .07, w.mid(x1) - .01, z1 - .13)],
                     [(.04, .03), (.03, .024), (.004, .004)], segs=6), SKIN, outer, color=flat(BONE))
        # The hinge finger is the inner half's own back point.
        x1, z1 = HINGE, -1.06
        put(limb([(x1, w.mid(x1), z1 + .12), (x1 + .01, w.mid(x1), z1 - .02), (x1 + .06, w.mid(x1) - .01, z1 - .14)],
                 [(.045, .034), (.032, .026), (.004, .004)], segs=6), SKIN, color=flat(BONE))
        x1, z1 = 2.72, -1.60
        put(limb([(x1 - .03, w.mid(x1), z1 + .16), (x1 + .0, w.mid(x1) - .01, z1 - .0), (x1 - .02, w.mid(x1) - .03, z1 - .10)],
                 [(.04, .026), (.028, .02), (.004, .004)], segs=6), SKIN, True, color=flat(BONE))

        # The rows of lights it is known by, larger toward the body.
        for i, x in enumerate((.55, .93, 1.24, 1.68, 2.12, 2.36)):
            z = lerp(w.lead(x), w.trail(x), (.56, .52, .50, .50, .52, .50)[i])
            r = lerp(.08, .036, i / 5)
            p = w.on(x, z, .0)
            put(vm.moved(vm.ellipsoid(r, .03, r * 1.25, 8, 4), tr(*p)), glow, x > HINGE, ao=False)
            put(vm.moved(vm.torus(r * 1.18, .02, 8, 3), tr(p[0], p[1] + .004, p[2]) @ vm.scl(1, 1, 1.22)), SKIN, x > HINGE, color=flat(INKY), ao=False)

        # The pale shoulder hook of a manta: a band behind the front edge that
        # turns back along the first finger.
        path = [(.30, .62), (.36, .40), (.50, .275), (.74, .235), (1.02, .26), (1.36, .33)]
        fx, fv = (curve([(i, p[a]) for i, p in enumerate(path)]) for a in (0, 1))

        def hook(u, v):
            t = 5 * u
            half = .062 * math.sin(math.pi * lerp(.04, .96, u)) ** .6 * (1.25 - .5 * u)
            dx, dv = fx(min(t + .1, 5)) - fx(max(t - .1, 0)), 1.7 * (fv(min(t + .1, 5)) - fv(max(t - .1, 0)))
            n = math.hypot(dx, dv)
            q = (2 * v - 1) * half
            return w.at(fx(t) - q * dv / n * 1.7, fv(t) + q * dx / n, .016)
        put(sheet(hook, spread(0, 1, 13), spread(0, 1, 3), .03), SKIN, color=ramp(lambda co: abs(co.x), (.3, PALE), (.9, PALE), (1.36, LIGHT)), ao=False)
        for x, v, r in ((.74, .40, .034), (1.10, .40, .028)):
            put(vm.moved(vm.ellipsoid(r, .016, r * 1.6, 6, 4), tr(*w.at(x, v, .002))), SKIN, color=flat(PALE), ao=False)

    # A shard of the gate stuck through the right wing.
    p = w.at(1.12, .74, .02)
    place = tr(*p) @ rot(24, 30, -22)
    b.add(k.shard([(-.13, -.06, .0), (.14, -.07, .02), (.12, .0, .16), (-.10, .02, .13), (-.05, .30, .05), (.09, .24, .07), (-.12, -.05, .15), (.02, .33, .10)], .012), SKIN, b.bone("wing_r"),
          at="wing_r", local=place, color=ramp(lambda co: co.y, (-.05, ALLOY_D), (.12, ALLOY), (.3, ALLOY_L)), flat=True)
    b.add(vm.tube([(-.02, .02, .165), (.0, .12, .150), (.05, .16, .145), (.045, .24, .125)], .011, 4), glow, b.bone("wing_r"), at="wing_r", local=place, ao=False)


# ---------------------------------------------------------------- the body

BODY = Hull([(-1.5, .28, .20, .16, 2.1, .0), (-1.1, .56, .31, .22, 2.0, .0), (-.6, .85, .385, .30, 1.9, 0), (0, .98, .43, .35, 1.85, 0),
             (.5, .95, .425, .35, 1.85, 0), (.9, .77, .37, .30, 1.95, 0), (1.2, .58, .31, .24, 2.1, 0), (1.4, .46, .24, .19, 2.2, 0)])


def torso(b, glow):
    body = b.bone("Body")

    def hide(co):
        w = BODY.f[0](co.z)
        if co.y < -.02:
            band = .5 + .5 * math.cos((co.z + .1) * 2 * math.pi / .28)
            return mix(tuple(k.srgb(BELLY)), tuple(k.srgb(PALE)), band * smoothstep(.0, .2, -co.y))
        c = ramp(lambda p: abs(p.x) / w, (0, INKY), (.25, DARK), (.7, MID), (1, LIGHT))(co)
        return mix(c, tuple(k.srgb(DARK)), .5 * smoothstep(-.7, -1.5, co.z))
    b.add(BODY.mesh(16, 28), SKIN, body, at="Body", color=hide)

    # Muscle folds sweeping back from the shoulders.
    for s in (-1, 1):
        for i, (x0, z0, x1, z1) in enumerate(((.40, -.02, .60, -.66), (.52, .12, .80, -.46), (.30, -.50, .42, -1.12))):
            pts = [BODY.top(s * lerp(x0, x1, t ** 1.4), lerp(z0, z1, t), .004) for t in spread(0, 1, 7)]
            b.add(vm.tube(pts, .03, 5, [.008, .030, .036, .034, .028, .020, .006]), SKIN, body, at="Body", color=flat(LIGHT if i == 1 else MID))
        # Bone studs along the flank.
        for i in range(5):
            z = -.10 - i * .25
            x = s * (.60 - i * .075)
            b.add(tooth(.17 - i * .014, .042), SKIN, body, at="Body", local=tr(*BODY.top(x, z, -.005)) @ rot(-48, 0, -s * 24),
                  color=ramp(lambda co: co.y, (0, BONE_D), (.07, BONE)))

    # Belly: broad throat grooves and a lit seam, seen when it climbs.
    for x in (-.45, -.24, .24, .45):
        b.add(vm.tube([BODY.low(x * lerp(1, .55, t), lerp(1.05, -1.1, t), -.004) for t in spread(0, 1, 8)], .02, 4, [.006, .02, .022, .022, .022, .02, .016, .005]), SKIN,
              body, at="Body", color=flat(MID), ao=False)
    b.add(vm.tube([BODY.low(0, z, .0) for z in spread(.85, -1.0, 8)], .03, 5, [.006, .03, .04, .04, .036, .03, .02, .005]), glow, body, at="Body", ao=False)

    # The lit cleft down the spine that the plates cover.
    b.add(vm.ribbon([BODY.top(0, z, .012) for z in spread(.04, -1.36, 12)], [(0, 1, 0)] * 12, .15, .03,
                    [.10, .17, .15, .17, .16, .15, .16, .14, .13, .11, .08, .03]), glow, body, at="Body", ao=False)

    # The broken gate ring it has grown round the charge: worn alloy blocks,
    # one missing and one cracked off short, held by bone claws.
    cx, cy, cz = b.pos("Core") - b.pos("Body")
    top = BODY.top(0, .5)[1]
    for i in range(8):
        a0 = 90 + 45 * i + 3
        a1 = a0 + 39
        if i == 2:
            continue
        if i == 6:
            a1 -= 17
        pts = [(cx + .445 * math.cos(math.radians(a)), 0, cz + .445 * math.sin(math.radians(a))) for a in spread(a0, a1, 5)]
        pts = [(x, BODY.top(x, z)[1] + .025, z) for x, _, z in pts]
        sec = [(-.075, -.10), (.075, -.10), (.075, .015), (.045, .055), (-.030, .055), (-.075, .02)]
        # The section's first axis points out from the middle.
        loops = []
        for x, y, z in pts:
            d = np.array([x - cx, 0, z - cz])
            d /= np.linalg.norm(d)
            loops.append([(x + d[0] * p, y + q, z + d[2] * p) for p, q in sec])
        b.add(skin(loops), SKIN, body, at="Body", color=ramp(lambda co: co.y - top, (-.10, ALLOY_D), (-.02, ALLOY), (.07, ALLOY_L)), flat=True)
        b.add(vm.tube([(cx + (x - cx) * 1.035, y + .056, cz + (z - cz) * 1.035) for x, y, z in pts[1:-1]], .014, 4), glow, body, at="Body", ao=False)
    for a in (68, 112, 180, 0, 248, 292):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        base = [(r, h) for r, h in ((.60, -.05), (.555, .075), (.45, .115), (.345, .075))]
        pts = [(cx + r * c, BODY.top(cx + r * c, cz + r * s)[1] + h, cz + r * s) for r, h in base]
        b.add(vm.tube(pts, .04, 6, [.05, .046, .032, .004]), SKIN, body, at="Body", color=flat(BONE))
    b.add(vm.moved(vm.torus(.315, .035, 24, 5), tr(cx, top - .04, cz)), SKIN, body, at="Body", color=flat(INKY))

    # Gills: a glowing slit bed on the shoulders under loose slats.
    for side, s in (("l", -1), ("r", 1)):
        g = "gill_" + side
        gb = b.bone(g)
        o = b.pos("Body") - b.pos(g)
        for i in range(4):
            z = .93 - i * .13
            # Farther out as the body widens.
            xs = spread(.50 + i * .035, .70 + i * .035, 5)
            line = [BODY.top(s * x, z - .06 * j / 4, 0) for j, x in enumerate(xs)]
            b.add(vm.tube([(x, y + .006, zz - .055) for x, y, zz in line], .02, 4, [.005, .02, .022, .02, .005]), glow, body, at="Body", ao=False)

            def slat(u, v, z=z, i=i, xs=xs, s=s):
                x = lerp(xs[0] - .03, xs[-1] + .03, u)
                zz = z + .04 - .085 * v * math.sin(math.pi * lerp(.12, .88, u)) ** .6 - .06 * u
                return BODY.top(s * x, zz, .012 + .055 * v)
            b.add(sheet(slat, spread(0, 1, 5), spread(0, 1, 3), .022), SKIN, gb, at=g, local=tr(*o), color=ramp(lambda co: abs(co.x), (.5, DARK), (.72, LIGHT)))

    # Spine plates: finned pieces of the gate hinged at the front edge.
    for i, (z0, half, length, fin) in enumerate(((-.06, .27, .50, .24), (-.50, .235, .47, .22), (-.92, .19, .44, .18))):
        key = "plate_%d" % i
        pb = b.bone(key)
        o = b.pos("Body") - b.pos(key)

        def plate(u, v, z0=z0, half=half, length=length):
            c = 2 * u - 1
            w = half * (1 - .45 * v ** 2.2) * (.82 + .18 * math.sin(math.pi * min(v * 1.6, 1)))
            z = z0 + .03 - length * v * (1 - .30 * abs(c) ** 1.5)
            return BODY.top(c * w, max(z, -1.48), .040 + .035 * (1 - abs(c)) + .02 * v)
        b.add(sheet(plate, [0, .10, .30, .5, .70, .90, 1], [0, .12, .4, .7, 1], .035), SKIN, pb, at=key, local=tr(*o), flat=True,
              color=ramp(lambda co, half=half: abs(co.x) / half, (0, ALLOY_L), (.55, ALLOY), (.95, ALLOY_D)))
        # The fin: a swept blade with a bone root.
        y = BODY.top(0, z0 - .2)[1] + .06
        out = [(.0, -.05), (.12, .02), (.30, fin * .62), (length + .02, fin), (length - .08, fin * .45), (length - .10, -.05)]
        blade = vm.moved(vm.slab([(p, q) for p, q in out], .045, .012, 1), rot(0, 90, 0))
        b.add(blade, SKIN, pb, at=key, local=tr(*o) @ tr(0, y, z0 - .02), color=ramp(lambda co: co.y, (0, ALLOY_D), (fin * .5, ALLOY), (fin, ALLOY_L)), flat=True)
        for s in (-1, 1):
            line = [plate(.5 + s * u, v) for u, v in ((.12, .16), (.30, .36), (.26, .62), (.10, .80))]
            b.add(vm.tube([(x, yy + .006, zz) for x, yy, zz in line], .012, 4), glow, pb, at=key, local=tr(*o), ao=False)


# ---------------------------------------------------------------- the head

HEAD = Hull([(-.46, .46, .22, .14, 2.2, 0), (-.2, .62, .285, .12, 2.2, 0), (.1, .71, .27, .09, 2.3, 0), (.34, .66, .20, .065, 2.4, 0),
             (.52, .50, .125, .05, 2.4, -.005), (.62, .34, .075, .04, 2.3, -.01)])
JAW = Hull([(-.02, .50, .02, .12, 2.3, 0), (.25, .60, .02, .145, 2.4, 0), (.5, .58, .02, .125, 2.4, 0), (.70, .42, .02, .085, 2.3, .0), (.80, .28, .02, .05, 2.2, 0)])


def rim(hull, z0, z1, n):
    """Points round a hull's edge from one side over the front to the other,
    as (x, z, outward x, outward z)."""
    pts = [(hull.f[0](z), z) for z in spread(z0, z1, 24)] + [(0, z1 + .06)]
    pts = pts + [(-x, z) for x, z in reversed(pts[:-1])]
    p = np.array(pts)
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
    out = []
    for t in spread(0, d[-1], n):
        x, z = np.interp(t, d, p[:, 0]), np.interp(t, d, p[:, 1])
        e = .02
        tx = np.interp(min(t + e, d[-1]), d, p[:, 0]) - np.interp(max(t - e, 0), d, p[:, 0])
        tz = np.interp(min(t + e, d[-1]), d, p[:, 1]) - np.interp(max(t - e, 0), d, p[:, 1])
        ln = math.hypot(tx, tz)
        out.append((float(x), float(z), float(tz / ln), float(-tx / ln)))
    return out


def skull(b, glow):
    head, eye = b.bone("Head"), b.bone("Eye")

    def hide(co):
        if co.y < -.02:
            return tuple(k.srgb(MID))
        w = HEAD.f[0](co.z)
        c = ramp(lambda p: abs(p.x) / w, (0, DARK), (.5, DARK), (.85, MID), (1, LIGHT))(co)
        return mix(c, tuple(k.srgb(MID)), .7 * smoothstep(.38, .62, co.z))
    b.add(HEAD.mesh(9, 26), SKIN, head, at="Head", color=hide)
    # The upper lip and its teeth.
    lip = rim(HEAD, -.05, .62, 21)
    b.add(vm.tube([(x, -.035, z) for x, z, _, _ in lip], .035, 6, [.012] + [.036] * 19 + [.012]), SKIN, head, at="Head", color=flat(INKY))
    for i, (x, z, nx, nz) in enumerate(rim(HEAD, .12, .62, 12)):
        big = 1.25 if i in (3, 8) else 1.0
        b.add(tooth(.105 * big, .028 * big, 4), SKIN, head, at="Head", local=tr(x - nx * .03, -.05, z - nz * .03) @ rot(0, math.degrees(math.atan2(nx, nz)), 0) @ rot(176),
              color=flat(BONE), ao=False)
    # The throat's light between the jaws.
    maw = Hull([(-.1, .50, .05, .05, 2.4, -.075), (.3, .56, .05, .05, 2.4, -.075), (.5, .43, .04, .045, 2.4, -.07), (.58, .30, .035, .04, 2.3, -.07)])
    b.add(maw.mesh(3, 14, .3, .1, (1.0,)), glow, head, at="Head", ao=False)

    # The brow: a cracked plate of the gate over the skull, a nose ridge, and
    # two bone horns swept back.
    def crest(u, v):
        c = 2 * u - 1
        w = .40 * (1 - .55 * v) * (.75 + .25 * math.cos(c * math.pi) ** 2)
        return HEAD.top(c * w, .36 - .60 * (1 - v) + .10 * abs(c) * (1 - v) + .08 * (1 - abs(c)) * v, .028 + .03 * (1 - abs(c)))
    b.add(sheet(crest, [0, .1, .3, .5, .7, .9, 1], [0, .2, .5, .8, 1], .03), SKIN, head, at="Head", flat=True,
          color=ramp(lambda co: abs(co.x), (0, ALLOY_L), (.2, ALLOY), (.38, ALLOY_D)))
    for s in (-1, 1):
        b.add(vm.tube([(x, y + .008, z) for x, y, z in (crest(.5 + s * u, v) for u, v in ((.10, .10), (.30, .35), (.22, .65), (.04, .88)))], .013, 4), glow, head, at="Head", ao=False)
        x0, y0, z0 = HEAD.top(s * .46, -.06, -.03)
        b.add(limb([(x0, y0, z0), (s * .56, y0 + .12, z0 - .13), (s * .66, y0 + .17, z0 - .33), (s * .70, y0 + .14, z0 - .56)],
                   [(.10, .085), (.082, .07), (.052, .046), (.004, .004)], segs=8), SKIN, head, at="Head", color=ramp(lambda co: -co.z, (.06, BONE_D), (.3, BONE)))
        b.add(vm.moved(vm.torus(.098, .026, 12, 5), tr(x0 + s * .02, y0 + .035, z0 - .03) @ rot(-50, 0, -s * 40)), SKIN, head, at="Head", color=flat(INKY))
        # Cheek ridges from the brow to the lip, wrinkles between, nostrils.
        ridge = [HEAD.top(s * x, z, .004) for x, z in ((.24, .10), (.29, .28), (.27, .44), (.20, .58), (.14, .67))]
        b.add(vm.tube(ridge, .03, 6, [.008, .034, .040, .034, .010]), SKIN, head, at="Head", color=flat(LIGHT))
        for i in range(2):
            z = .41 + i * .085
            b.add(vm.tube([HEAD.top(s * x, z + dz, .002) for x, dz in ((.02, .05), (.08, .035), (.15, .0), (.19 - i * .02, -.03))], .014, 4, [.004, .016, .016, .004]),
                  SKIN, head, at="Head", color=flat(INKY), ao=False)
        b.add(vm.ellipsoid(.030, .016, .058, 7, 4), SKIN, head, at="Head", local=tr(*HEAD.top(s * .33, .50, .004)) @ rot(12, s * 24, 0), color=flat(INKY), ao=False)

    # Eyes: long lit slits in dark sockets under angry bone brows.
    e = b.pos("Eye") - b.pos("Head")
    for s in (-1, 1):
        x, y, z = HEAD.top(s * .46, .33)
        place = tr(x, y - e[1] + .005, z - e[2]) @ rot(0, s * 30, 0) @ rot(-46, 0, 0) @ rot(0, 0, s * 14)
        b.add(vm.ellipsoid(.185, .10, .05, 12, 6), SKIN, eye, at="Eye", local=place, color=flat(INKY))
        b.add(vm.ellipsoid(.14, .062, .066, 12, 6), "part:%s/0" % b.path("Eye"), eye, at="Eye", local=place @ tr(0, -.005, .016), ao=False)
        brow = [(-s * .22, .015, .05), (-s * .09, .075, .075), (s * .06, .115, .065), (s * .22, .135, .015)]
        b.add(vm.tube(brow, .04, 6, [.018, .044, .046, .012]), SKIN, eye, at="Eye", local=place, color=flat(BONE))

    # The jaw: a wide scoop with a bone rim, teeth and a hanging chin.
    jaw = b.bone("jaw")
    b.add(JAW.mesh(6, 22, .5, .5), SKIN, jaw, at="jaw", local=tr(0, -.035, 0) @ rot(GAPE), color=ramp(lambda co: co.y, (-.14, PALE), (-.05, BELLY), (0, DARK)))
    floor = Hull([(.05, .42, .02, .03, 2.4, 0), (.3, .52, .02, .03, 2.4, 0), (.55, .48, .02, .03, 2.4, 0), (.72, .32, .02, .02, 2.3, 0)])
    b.add(floor.mesh(3, 14, .3, .1, (1.0,)), glow, jaw, at="jaw", local=rot(GAPE) @ tr(0, -.022, 0), ao=False)
    edge = rim(JAW, .02, .80, 19)
    b.add(vm.tube([(x, -.028, z) for x, z, _, _ in edge], .032, 6, [.012] + [.034] * 17 + [.012]), SKIN, jaw, at="jaw", local=rot(GAPE), color=flat(INKY))
    for x, z, nx, nz in rim(JAW, .30, .80, 11):
        b.add(tooth(.09, .025, 4), SKIN, jaw, at="jaw", local=rot(GAPE) @ tr(x - nx * .01, -.02, z - nz * .01) @ rot(0, math.degrees(math.atan2(nx, nz)), 0) @ rot(14), color=flat(BONE), ao=False)
    for s in (-1, 1):
        for x, z0 in ((.16, .64), (.36, .52)):
            b.add(vm.tube([(s * x, JAW.low(x, t)[1] - .035, t) for t in spread(z0, .02, 5)], .02, 4, [.006, .02, .02, .018, .005]), SKIN, jaw, at="jaw", local=rot(GAPE), color=flat(MID), ao=False)

    # The horn lobes that funnel its food in.
    for side, s in (("l", -1), ("r", 1)):
        key = "lobe_" + side
        lb = b.bone(key)
        b.add(limb([(0, 0, -.08), (s * .10, .01, .14), (s * .15, -.01, .38), (s * .10, -.04, .58), (-s * .02, -.07, .72)],
                   [(.10, .13), (.075, .15), (.055, .135), (.036, .09), (.004, .006)], segs=10), SKIN, lb, at=key,
              color=ramp(lambda co: co.z, (0, DARK), (.25, MID), (.5, LIGHT), (.66, PALE)))
        for z, q in ((.12, .10), (.26, .145), (.40, .15)):
            b.add(vm.ellipsoid(.034 - z * .02, .016, .05 - z * .03, 6, 4), SKIN, lb, at=key, local=tr(s * q, .150 - z * .06 - .01, z), color=flat(PALE), ao=False)


# ---------------------------------------------------------------- the tail

def tail(b, glow):
    for i in range(7):
        key = "tail%d" % i
        seg = b.bone(key)
        r = .38 * (1 - i * .12)
        step = r * 1.4
        nxt = .38 * (1 - (i + 1) * .12)
        # A ball inside the last collar, a waist, and a collar for the next.
        rows = [(.34 * r, .46 * r, .34 * r, .30 * r, 2, 0), (.0, .78 * r, .56 * r, .48 * r, 2.1, 0), (-.45 * r, .80 * r, .58 * r, .48 * r, 2.2, 0),
                (-step + .30 * nxt, .92 * r, .68 * r, .54 * r, 2.3, 0), (-step + .02 * nxt, .84 * r, .60 * r, .48 * r, 2.3, 0)]
        h = Hull(rows)

        def hide(co, r=r, step=step):
            if co.y < -.12 * r:
                return tuple(k.srgb(BELLY))
            c = ramp(lambda p: -p.z / step, (.0, INKY), (.35, DARK), (.75, MID), (1.0, LIGHT))(co)
            return c
        b.add(h.mesh(4, 14 if i < 3 else 10, .5, .25, (.9,)), SKIN, seg, at=key, color=hide)
        # A bone spine leaning back off each collar, and one to each side.
        hgt = r * (.75 if i else .55)
        z = -step * .66
        b.add(limb([h.top(0, z + .30 * r, -.05 * r), h.top(0, z - .02, .30 * hgt), h.top(0, max(z - .45 * r, h.z0), .95 * hgt)],
                   [(.13 * r, .24 * r), (.08 * r, .17 * r), (.01, .01)], segs=6), SKIN, seg, at=key, color=ramp(lambda co, r=r: co.y / r, (.55, BONE_D), (.9, BONE)))
        for s in (-1, 1):
            b.add(limb([(s * .68 * r, 0, z + .35 * r), (s * 1.02 * r, .0, z - .05 * r), (s * 1.26 * r, -.02 * r, z - .55 * r)],
                       [(.24 * r, .11 * r), (.16 * r, .08 * r), (.008, .006)], side=(0, 0, 1), segs=6), SKIN, seg, at=key, color=flat(BONE))
            # The light runs down both sides of the spine.
            if i > 4:
                continue
            b.add(vm.ellipsoid(.13 * r, .08 * r, .26 * r, 6, 4), glow, seg, at=key, local=tr(*h.top(s * .36 * r, -.42 * r, 0)), ao=False)
    # The tail blades, each a finned half moon on its own hinge, and a sting.
    last = b.bone("tail6")
    b.add(limb([(0, 0, -.10), (0, .02, -.36), (0, .05, -.62), (0, .04, -.84)], [(.06, .055), (.048, .05), (.028, .03), (.003, .003)], segs=7), SKIN, last, at="tail6",
          color=ramp(lambda co: -co.z, (.2, BONE_D), (.5, BONE)))
    for side, s in (("l", -1), ("r", 1)):
        key = "fluke_" + side
        fb = b.bone(key)
        lead = curve([(-.04, .06), (.12, .10), (.30, .02), (.46, -.18), (.57, -.46)])
        back = curve([(-.04, -.10), (.08, -.24), (.22, -.24), (.40, -.32), (.57, -.50)])

        def fin(u, v, s=s, lead=lead, back=back):
            x = lerp(-.04, .57, u)
            return (s * x, .035 * math.sin(math.pi * min(v * 1.4, 1)) * (1 - u) + .01 - .05 * u * u, lerp(lead(x), back(x), v))
        b.add(sheet(fin, spread(0, 1, 9), [0, .25, .6, 1], .035), SKIN, fb, at=key,
              color=lambda co, lead=lead, back=back: ramp(lambda p: (p.z - lead(abs(p.x))) / (back(abs(p.x)) - lead(abs(p.x))), (0, DARK), (.45, MID), (1, PALE))(co))
        b.add(vm.tube([(s * x, .012 - .05 * ((x + .04) / .61) ** 2, lead(x) + .005) for x in spread(-.02, .56, 8)], .03, 6, [.034, .036, .036, .034, .03, .024, .016, .003]), SKIN, fb, at=key, color=flat(BONE))


def build(b):
    glow = "part:%s/1" % b.path("Head")     # the mouth's light: one paint for every glow
    torso(b, glow)
    wings(b, glow)
    skull(b, glow)
    tail(b, glow)
    b.keep_part("Core")
