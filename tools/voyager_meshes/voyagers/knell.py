"""Knell, The Bell Keeper (Enchanter, Aylum).

Made by Opus 5.6 (Dec 2026) after the approved concept: a tall figure in two
layers of sage robe over a sealed suit, a deep hood round a smooth bronze mask
with one thin line of warm light, a cream stole stitched with three bells,
small bells and knotted cords on the belt, a candle lantern on her left
shoulder and a crooked staff with a large bronze bell, taller than she is.
The candle's flame is not sculpted: visuals/model_fx_rows.gd burns it.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers.b11kit import flat

ROBE = "hull+ink"               # sage, with the linen weave
OVER = "paint2+ink"             # moss: over-robe, mantle
CLOTH, PLAIN = "rgb:FFFFFF+ink", "rgb:FFFFFF"      # painted per vertex
METAL_I, METAL = "rgb:FFFFFF+metal+ink", "rgb:FFFFFF+metal"
LINE, GLOW = "var:_visor_mat", "var:_ring_mat"

BRONZE, BRONZE_DK, BRASS = "B5763A", "7C4C26", "CFA653"
CREAM, CREAM_DK, CORD = "E4DBC2", "B9AC8C", "F1EBDB"
WOOD, WOOD_DK, IRON = "6B4A30", "3E2A1B", "4B4A45"
GLOVE, SOLE, WAX, LINING = "3F4A32", "1C1A16", "F0E6CC", "36402B"

BODY = k.Skin([(.700, .088, .084), (.645, .140, .104), (.570, .196, .132), (.440, .202, .142), (.300, .184, .136), (.160, .176, .130), (.060, .184, .136), (-.03, .190, .142)], 2.4)
BELL = [(.0, -.036), (.048, -.038), (.084, -.062), (.106, -.118), (.119, -.225), (.139, -.325), (.172, -.405), (.203, -.448), (.204, -.468), (.186, -.470)]


def metal(b, bone, at, bm, color=BRASS, local=None, ink=False, **kw):
    b.add(bm, METAL_I if ink else METAL, bone, at=at, local=local, color=flat(color), **kw)


# ------------------------------------------------------------------ head

HC = Vector((0, .112, .030))
HR = (.112, .152, .134)


def on_mask(yaw, pitch, lift=0.0):
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
    q = Vector((d.x * (HR[0] + lift), d.y * (HR[1] + lift), d.z * (HR[2] + lift)))
    return HC + jaw(q)


def jaw(q):
    """Narrows the mask to a chin."""
    t = smoothstep(-.02, -.15, q.y)
    return Vector((q.x * (1 - .26 * t), q.y, q.z * (1 - .06 * t)))


# The hood from its opening back: center y, z, lean, half width, half height.
HOOD = [(.098, .152, 10, .152, .204), (.102, .118, 10, .180, .230), (.108, .050, 11, .196, .242), (.112, -.025, 14, .192, .234), (.114, -.095, 22, .166, .204),
        (.116, -.146, 34, .118, .150), (.116, -.176, 46, .062, .080), (.116, -.187, 50, .013, .016)]


def hood_pt(i, a, off=0.0):
    y, z, lean, rx, ry = HOOD[i]
    r = math.radians(lean)
    fold = (0, .002, .004, .006, .007, .006, .002, 0)[i]
    s = fold * (math.cos(a * 6 + i * .6) + .5 * math.sin(a * 3 - i))
    u = (math.cos(a) * (rx + off + s), math.sin(a) * (ry + off + s))
    drop = -.012 * max(0, -math.sin(a)) * (i > 0)
    return (u[0], y + u[1] * math.cos(r) + drop, z + u[1] * math.sin(r))


def head(b, torso):
    h, back = b.bone("head"), b.bone("_hood_back")
    n = 30
    ang = [2 * math.pi * q / n - math.pi / 2 for q in range(n)]

    def soft(co):
        t = smoothstep(-.06, -.17, co[2]) * .8
        return {h: 1 - t, back: t}
    from voyagers.mirage import grid_mesh
    loops = [[hood_pt(i, a) for a in ang] for i in range(len(HOOD))]
    b.add(grid_mesh(loops, cap1=True), ROBE, soft, at="head", color=k.fade("DDE2CE", "FFFFFF", -.10, .16, 1))
    import bmesh
    lin = grid_mesh([[hood_pt(i, a, -.013) for a in ang] for i in range(4)])
    bmesh.ops.reverse_faces(lin, faces=lin.faces)
    b.add(lin, PLAIN, h, at="head", color=flat(LINING))
    # Rolled hem in bronze braid, and a seam over the crown.
    b.add(k.sweep(loops[0], (0, 0, 1), k.ring_pts(.0155, .013, 6), close=True), METAL_I, h, at="head", color=flat(BRONZE))
    top = n // 2
    b.add(vm.tube([Vector(hood_pt(i, ang[top], .003)) for i in range(len(HOOD) - 1)], .0058, 5), OVER, soft, at="head")
    # The mask: no face, a ridge down its middle, one line of light.
    mask = vm.deform(vm.ellipsoid(*HR, 24, 16), lambda q: jaw(Vector((q.x, q.y, q.z if q.z > 0 else q.z * .5))))
    b.add(mask, METAL, h, at="head", local=tr(*HC), color=lambda co: tuple(k.srgb(BRONZE_DK) + (k.srgb(BRONZE) - k.srgb(BRONZE_DK)) * smoothstep(-.14, .06, co[1])))
    g = [[on_mask(lerp(-56, 56, i / 18), 4.5 + s * 3.0 * (1 - .72 * abs(i / 9 - 1) ** 2.2), .0035) for s in (-1, 1)] for i in range(19)]
    line, _ = k.shell(g, .004)
    b.add(line, LINE, h, at="head", ao=False)
    for p0, p1 in ((14, 82), (-68, -4)):
        metal(b, h, "head", vm.tube([on_mask(0, lerp(p0, p1, i / 7), .002) for i in range(8)], .0052, 5))
    # Breathing slots low on each cheek, and the sealed collar.
    for s in (-1, 1):
        for j in range(3):
            b.add(vm.tube([on_mask(s * (24 + 5 * j), -34, .001), on_mask(s * (22 + 5 * j), -48, .001)], .0042, 4), PLAIN, h, at="head", color=flat(WOOD_DK))
    b.add(vm.loft([(-.16, .098, .094, 2, 0, -.005), (-.10, .086, .086, 2), (-.04, .080, .086, 2)], 14, cap0=None, cap1=None), PLAIN, h, at="head", color=flat(WOOD_DK))


# ------------------------------------------------------------------ robes

def robe_pt(deg, t, off=0.0):
    """The lower robe: deg round her (0 front, 90 her left), t belt to hem."""
    a = math.radians(deg)
    q = t ** .95
    f = (math.cos(a * 12 + .5) + .4 * math.cos(a * 5 + 1.7)) * .0150 * t ** 1.3
    rx, rz = .186 + .178 * q + f + off, .142 + .196 * q + f + off
    return Vector((math.sin(a) * rx, .10 - 1.015 * t + .010 * math.cos(a * 4) * t, math.cos(a) * rz))


def over_pt(deg, t, off=0.0):
    """The moss over-robe: shorter, open in front, longest at the back."""
    a = math.radians(deg)
    f = (math.cos(a * 9 + 1.1) + .4 * math.cos(a * 4)) * .0130 * t ** 1.2
    rx, rz = .200 + .150 * t ** .9 + f + off, .156 + .162 * t ** .9 + f + off
    return Vector((math.sin(a) * rx, .115 - (.655 - .075 * math.cos(a)) * t, math.cos(a) * rz))


def robes(b, thighs):
    robe = b.bone("robe")

    def rule(co):
        low = smoothstep(-.15, -.85, co[1]) * .38
        left = smoothstep(-.12, .12, co[0])
        return {q: w for q, w in {robe: 1 - low, thighs[0]: low * left, thighs[1]: low * (1 - left)}.items() if w > 0}
    ts = [0, .14, .28, .42, .56, .70, .84, 1]
    n = 48
    g = [[robe_pt(360 * i / n, t) for t in ts] for i in range(n + 1)]
    out, _ = k.shell(g, .012)
    _, lin = k.shell([[c[j] for j in (3, 5, 7)] for c in g[::2]], .012)
    b.add(out, ROBE, rule, at="robe", color=k.fade("C6CDB4", "FFFFFF", -.86, -.35, 1))
    b.add(lin, PLAIN, rule, at="robe", color=flat(LINING))
    ring = [robe_pt(360 * i / n, .955, .003) for i in range(n)]
    b.add(k.sweep(ring, (0, 1, 0), k.ring_pts(.0125, .006, 5), close=True), METAL, rule, at="robe", color=flat(BRASS))
    # The over-robe, its edges rolled.
    m, ts2 = 38, [0, .16, .33, .5, .67, .84, 1]
    e0, e1 = lambda t: 24 + 9 * t, lambda t: 336 - 9 * t
    g = [[over_pt(lerp(e0(t), e1(t), i / m), t) for t in ts2] for i in range(m + 1)]
    out, lin = k.shell(g, .013)
    b.add(out, OVER, rule, at="robe", color=k.fade("D6DCC8", "FFFFFF", -.5, .05, 1))
    b.add(lin, PLAIN, rule, at="robe", color=flat(LINING))
    b.add(vm.tube([over_pt(lerp(e0(1), e1(1), i / m), .985, .003) for i in range(m + 1)], .0082, 5), OVER, rule, at="robe")
    for e in (e0, e1):
        b.add(vm.tube([over_pt(e(j / 8), j / 8, .003) for j in range(9)], .0082, 5), OVER, rule, at="robe")
    # A team thread woven round the over-robe, above its hem.
    b.add(k.sweep([over_pt(lerp(e0(.86) + 1, e1(.86) - 1, i / m), .86, .004) for i in range(m + 1)], (0, 1, 0), k.ring_pts(.0095, .0055, 4)), "team", rule, at="robe", ao=False)


def stole(b):
    """The cream panel down her front with three stitched bells."""
    q = b.bone("_panel")

    def pt(u, v, off=0.0):
        z = .006 + (.158 + .02 * v) * v ** .92 + off
        w = lerp(.074, .106, v)
        return Vector((u * w, -.90 * v + .008 * (1 - abs(u)) * v, z - .030 * u * u * (.3 + v) + .005 * math.cos(u * 5 + 2) * v))
    g = [[pt(i / 4 - 1, j / 11) for j in range(12)] for i in range(9)]
    out, lin = k.shell(g, .010)
    b.add(out, CLOTH, q, at="_panel", color=k.fade(CREAM_DK, CREAM, -.90, -.35, 1))
    b.add(lin, PLAIN, q, at="_panel", color=flat(CREAM_DK))
    for u in (-.90, .90):
        b.add(vm.tube([pt(u, j / 11, .004) for j in range(12)], .0050, 4), METAL, q, at="_panel", color=flat(BRASS))
    b.add(vm.tube([pt(i / 4 - 1, .965, .004) for i in range(9)], .0070, 4), METAL, q, at="_panel", color=flat(BRASS))
    shape = [(-.034, -.026), (.034, -.026), (.030, -.014), (.020, .004), (.015, .030), (.006, .040), (-.006, .040), (-.015, .030), (-.020, .004), (-.030, -.014)]
    for v in (.27, .50, .73):
        p = pt(0, v, .003)
        d = pt(0, v + .02) - pt(0, v - .02)
        m = k.place(p, Vector((0, d.z, -d.y)))
        metal(b, q, "_panel", k.plate([(x * 1.12, y * 1.12) for x, y in shape], .012, .003), BRONZE, m, flat=True)
        metal(b, q, "_panel", vm.ellipsoid(.008, .008, .006, 6, 4), BRONZE, m @ tr(0, -.037, .002))


def belt(b, hips, waist):
    b.add(BODY.mesh(24, cap0=.2), ROBE, waist, at="torso", color=flat("EEF1E4"))
    ys = [.155, .120, .085, .050]
    wrap, _ = k.shell([[BODY.around(360 * i / 28, y, .030 + .008 * math.sin(math.pi * j / 3))[0] for j, y in enumerate(ys)] for i in range(29)], .012)
    b.add(wrap, CLOTH, waist, at="torso", color=flat(WOOD))
    p, nn = BODY.around(0, .102, .042)
    m = k.place(p, nn)
    metal(b, hips, "torso", k.gear(.045, .028, 8, .012, .006, .5), BRASS, m, flat=True)
    metal(b, hips, "torso", vm.ellipsoid(.024, .024, .014, 10, 6), BRONZE, m)


def small_bell(s=1.0, segs=10):
    prof = [(.0, .0), (.012, -.002), (.019, -.014), (.022, -.034), (.030, -.056), (.037, -.066), (.030, -.068), (.0, -.050)]
    return vm.lathe([(r * s, y * s) for r, y in prof], segs)


def cords(b):
    """Small bells and knotted cords, on a pivot each side of the stole."""
    for name, s in (("_cords_l", 1), ("_cords_r", -1)):
        q = b.bone(name)
        c = Vector((.16 * s, .10, .15))
        for deg, drop, z in ((40, .050, 1.25), (58, .020, 1.05), (100, .045, 1.15), (128, .025, 1.0)):
            p = BODY.around(deg * s, .055, .062)[0] - c
            b.add(vm.tube([p + Vector((0, .02, -.02)), p + Vector((0, .008, .004)), p + Vector((0, -drop, .010))], .0042, 4), PLAIN, q, at=name, color=flat(CORD))
            metal(b, q, name, small_bell(z), BRONZE, tr(*(p + Vector((0, -drop, .010)))), ink=True)
        for deg, ln in ((31, .34), (49, .43), (70, .30)):
            p = BODY.around(deg * s, .060, .064)[0] - c
            out = Vector((math.sin(math.radians(deg * s)) * .075, 0, math.cos(math.radians(deg)) * .085))
            path = [p + out * (t ** .9) + Vector((0, -ln * t, 0)) for t in (0, .25, .5, .75, 1)]
            b.add(vm.tube(path, .0070, 5), CLOTH, q, at=name, color=flat(CORD))
            for t in (.42, .62, .80, 1.0):
                b.add(vm.ellipsoid(.0145, .0125, .0145, 7, 5), PLAIN, q, at=name, local=tr(*(p + out * t ** .9 + Vector((0, -ln * t, 0)))), color=flat(CORD))


def mantle(b, torso, uppers):
    def rule(co):
        t = smoothstep(.15, .28, abs(co[0])) * .55 * smoothstep(.72, .55, co[1])
        return {torso: 1 - t, uppers[0 if co[0] > 0 else 1]: t} if t > 0 else {torso: 1.0}

    def pt(deg, t, off=0.0):
        a = math.radians(deg)
        rx = float(np.interp(t, [0, .22, .48, .75, 1], [.104, .196, .292, .336, .346]))
        rz = float(np.interp(t, [0, .22, .48, .75, 1], [.098, .138, .172, .206, .226]))
        low = .358 + .022 * abs(math.sin(a)) - .035 * max(0, -math.cos(a)) ** 3
        y = lerp(.752 - .030 * math.cos(a), low, t) + .060 * math.sin(math.pi * min(1, t * 1.05)) * abs(math.sin(a))
        f = (math.cos(a * 10 + .4) + .5 * math.cos(a * 4)) * .0080 * t ** 1.3 + off
        return Vector((math.sin(a) * (rx + f), y, math.cos(a) * (rz + f) - .004))
    n, ts = 40, [0, .16, .32, .48, .64, .82, 1]
    g = [[pt(360 * i / n, t) for t in ts] for i in range(n + 1)]
    out, _ = k.shell(g, .013)
    _, lin = k.shell([[c[j] for j in (2, 4, 6)] for c in g[::2]], .013)
    b.add(out, OVER, rule, at="torso", color=k.fade("D9DFCB", "FFFFFF", .36, .66, 1))
    b.add(lin, PLAIN, rule, at="torso", color=flat(LINING))
    b.add(k.sweep([pt(360 * i / n, .975, .003) for i in range(n)], (0, 1, 0), k.ring_pts(.0125, .0065, 5), close=True), METAL, rule, at="torso", color=flat(BRASS))
    b.add(k.sweep([pt(360 * i / n, .87, .004) for i in range(n)], (0, 1, 0), k.ring_pts(.0080, .0050, 4), close=True), "team", rule, at="torso", ao=False)
    # The clasp: a lit roundel in a bronze rim, front and back.
    for deg, t, s in ((0, .52, 1.0), (180, .50, .92)):
        p, u, v = pt(deg, t, .006), pt(deg + 3, t) - pt(deg - 3, t), pt(deg, t - .05) - pt(deg, t + .05)
        m = k.place(p, u.cross(v) if u.cross(v).dot(p - Vector((0, p.y, 0))) > 0 else v.cross(u))
        metal(b, torso, "torso", vm.lathe([(.0, -.010), (.050 * s, -.010), (.054 * s, .004), (.047 * s, .012), (.040 * s, .006), (0, .004)], 20), BRONZE, m @ rot(x=90), ink=True)
        b.add(vm.ellipsoid(.038 * s, .038 * s, .013, 14, 6), "team", torso, at="torso", local=m @ tr(0, 0, .006), ao=False)


# ------------------------------------------------------------------ limbs

def leg(b, name):
    thigh, shin = b.leg(name, -.50, -.945)
    knee = vm.split(thigh, shin, -.50, .13)
    b.add(vm.loft([(.02, .076, .080, 2.2), (-.46, .060, .064, 2.2), (-.54, .060, .064, 2.2), (-.72, .054, .058, 2.2)], 9, cap0=0, cap1=None), PLAIN, knee, at=name, color=flat(LINING))
    b.add(vm.loft([(-.982, .056, .118, 2.7, 0, .036), (-.955, .061, .120, 2.6, 0, .036), (-.915, .057, .096, 2.4, 0, .022), (-.860, .053, .066, 2.2, 0, .004),
                   (-.78, .057, .062, 2.1), (-.70, .064, .068, 2.1)], 14, cap0=0, cap1=None), CLOTH, shin, at=name, color=flat(WOOD_DK))
    b.add(vm.loft([(-1.0, .058, .124, 3, 0, .038), (-.972, .063, .126, 3, 0, .038)], 14, cap0=0, cap1=0), CLOTH, shin, at=name, color=flat(SOLE))


def arm(b, name, hand, side):
    from voyagers.mirage import grid_mesh
    upper, fore = b.arm(name, -.32)
    elbow = vm.split(upper, fore, -.32, .12)
    b.add(vm.loft([(.045, .070, .074, 2), (-.02, .078, .084, 2), (-.12, .074, .080, 2), (-.25, .070, .074, 2)], 14, cap0=.5, cap1=None), ROBE, upper, at=name)
    b.add(vm.loft([(-.28, .050, .051, 2), (-.42, .044, .045, 2), (-.575, .037, .038, 2)], 10, cap0=None, cap1=None), PLAIN, elbow, at=name, color=flat(CREAM))

    def bell(deg, t, off=0.0):
        a = math.radians(deg)
        dn = max(0.0, -math.cos(a))
        r = .071 + .066 * t ** 1.3 + math.cos(a * 6) * .0065 * t + off
        return Vector((math.sin(a) * r, -.225 - .300 * t - .070 * dn ** 1.5 * t ** 1.6, math.cos(a) * r - .016 * t * t))
    n, ts = 22, [0, .16, .34, .52, .70, .86, 1]
    g = [[bell(360 * i / n, t) for t in ts] for i in range(n + 1)]
    out, _ = k.shell(g, .010)
    _, lin = k.shell([[c[j] for j in (1, 3, 6)] for c in g[::2]], .010)
    b.add(out, ROBE, elbow, at=name, color=k.fade("DDE2CE", "FFFFFF", -.55, -.25, 1))
    b.add(lin, PLAIN, elbow, at=name, color=flat(LINING))
    b.add(k.sweep([bell(360 * i / n, .965, .002) for i in range(n)], (0, 1, 0), k.ring_pts(.0150, .008, 5), close=True), METAL_I, elbow, at=name, color=flat(BRONZE))
    b.add(k.sweep([bell(360 * i / n, .80, .003) for i in range(n)], (0, 1, 0), k.ring_pts(.0060, .0045, 4), close=True), "team", elbow, at=name, ao=False)
    h = b.bone(hand)
    # Glove cuff and the ball of the wrist, which cover the turn of the fist.
    b.add(vm.loft([(.050, .044, .045, 2), (.012, .040, .041, 2), (-.012, .036, .038, 2)], 12, cap0=0, cap1=.7), CLOTH, h, at=hand, color=flat(GLOVE))
    b.add(vm.band(.030, .050, .048, .049, 2, .010, 12), METAL, h, at=hand, color=flat(BRONZE))
    if side > 0:
        b.add(k.open_hand(side, .75, 1.06), CLOTH, h, at=hand, local=tr(0, -.004, 0), color=flat(GLOVE))


def staff(b):
    q, bell, clap, grip = b.bone("_staff"), b.bone("_bell"), b.bone("_clapper"), b.bone("_grip")
    # The fist round the shaft: thumb up, the wrist behind and a little above.
    b.add(k.fist(1, .021), CLOTH, grip, at="_grip", local=rot(x=-62), color=flat(GLOVE))
    b.add(vm.ellipsoid(.034, .040, .036, 10, 7), PLAIN, grip, at="_grip", local=tr(-.024, .024, -.040), color=flat(GLOVE))
    pts = [(-1.16, 0, .019), (-.80, .003, .021), (-.40, -.003, .022), (0, 0, .0215), (.40, .004, .022), (.80, -.002, .022), (1.05, -.012, .022), (1.22, -.012, .0215),
           (1.33, .022, .021), (1.395, .090, .0205), (1.415, .175, .020), (1.385, .262, .0185), (1.320, .320, .017), (1.262, .342, .0155)]
    knots = lambda co: tuple(k.srgb(WOOD_DK) + (k.srgb(WOOD) - k.srgb(WOOD_DK)) * (.72 + .28 * math.sin(co[1] * 23 + 2 * math.sin(co[1] * 9))))
    b.add(vm.tube([(0, y, z) for y, z, _ in pts], .02, 10, [r for _, _, r in pts]), CLOTH, q, at="_staff", color=knots)
    metal(b, q, "_staff", vm.lathe([(.0, -1.200), (.018, -1.200), (.030, -1.180), (.031, -1.120), (.025, -1.085), (.0, -1.085)], 12), BRASS, ink=True)
    for y, r in ((-.16, .027), (.16, .027), (.62, .027), (.98, .027)):
        metal(b, q, "_staff", vm.torus(r, .0068, 14, 5), BRASS, tr(0, y, 0))
    # A binding of cord where the crook starts, one end left hanging.
    for j in range(5):
        b.add(vm.torus(.0265, .0062, 10, 4), PLAIN, q, at="_staff", local=tr(0, 1.015 + .0115 * j, -.012) @ rot(x=5), color=flat(CORD))
    b.add(vm.tube([(.024, 1.015, -.006), (.040, .95, .012), (.030, .84, .022), (.036, .74, .016)], .0068, 5), PLAIN, q, at="_staff", color=flat(CORD))
    b.add(vm.ellipsoid(.013, .018, .013, 7, 5), PLAIN, q, at="_staff", local=tr(.036, .735, .016), color=flat(CORD))
    metal(b, q, "_staff", vm.torus(.0205, .0062, 12, 5), IRON, tr(0, 1.245, .345) @ rot(z=90))

    # The bell of Low Grove. Ring, crown, shoulder bands, a lit ring inside.
    metal(b, bell, "_bell", vm.torus(.022, .0072, 12, 5), IRON, tr(0, -.014, 0) @ rot(x=90))
    shine = lambda co: tuple(k.srgb(BRONZE_DK) + (k.srgb(BRONZE) - k.srgb(BRONZE_DK)) * (.45 + .55 * smoothstep(-.47, -.12, co[1])))
    b.add(vm.lathe(BELL, 32, cap1=False), METAL_I, bell, at="_bell", color=shine)
    inner = [(.186, -.470), (.162, -.420), (.128, -.330), (.106, -.220), (.092, -.120), (.0, -.080)]
    import bmesh
    inside = vm.lathe(inner, 24, cap0=False)
    b.add(inside, PLAIN, bell, at="_bell", color=flat(WOOD_DK))
    for y, r, w in ((-.128, .1085, .0058), (-.238, .1215, .0062), (-.332, .1425, .0066), (-.418, .1800, .0058)):
        metal(b, bell, "_bell", vm.torus(r, w, 32, 5), BRASS, tr(0, y, 0))
    # A garland of low-relief leaves between the bands.
    leaf = [(0, -.022), (.010, -.006), (.008, .010), (0, .024), (-.008, .010), (-.010, -.006)]
    for i in range(12):
        a = 30 * i
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        metal(b, bell, "_bell", k.plate(leaf, .006, .002), BRASS, k.place((s * .1305, -.285, c * .1305), (s, -.18, c)) @ rot(z=24 if i % 2 else -24), flat=True)
    b.add(vm.torus(.168, .0075, 28, 5), GLOW, bell, at="_bell", local=tr(0, -.452, 0), ao=False)
    metal(b, clap, "_clapper", vm.tube([(0, .02, 0), (0, -.20, 0), (0, -.345, 0)], .0085, 6), IRON)
    metal(b, clap, "_clapper", vm.lathe([(.0, -.405), (.026, -.396), (.036, -.372), (.030, -.345), (.0, -.330)], 12), IRON)


def lantern(b, torso):
    q = b.bone("_lantern")
    metal(b, torso, "torso", vm.merge(vm.moved(vm.cylinder(.046, .040, .040, 12, .006), tr(.235, .655, -.02)), vm.moved(k.block(.050, .016, .150, .004), tr(.215, .650, -.02) @ rot(z=-24))), IRON, ink=True)
    metal(b, q, "_lantern", vm.lathe([(.0, .0), (.070, .0), (.076, .008), (.074, .022), (.058, .028), (.0, .028)], 8), IRON, ink=True, flat=True)
    for i in range(4):
        a = math.radians(90 * i + 45)
        metal(b, q, "_lantern", vm.tube([(.062 * math.sin(a), .024, .062 * math.cos(a)), (.064 * math.sin(a), .10, .064 * math.cos(a)), (.060 * math.sin(a), .182, .060 * math.cos(a))], .0062, 5), IRON)
    metal(b, q, "_lantern", vm.torus(.066, .0050, 16, 4), IRON, tr(0, .072, 0))
    metal(b, q, "_lantern", vm.lathe([(.0, .176), (.086, .178), (.090, .186), (.072, .204), (.036, .232), (.020, .250), (.0, .254)], 8), IRON, ink=True, flat=True)
    metal(b, q, "_lantern", vm.torus(.020, .0056, 12, 5), IRON, tr(0, .272, 0) @ rot(x=90))
    b.add(vm.lathe([(.0, .026), (.034, .026), (.035, .078), (.030, .090), (.016, .086), (.0, .085)], 12), PLAIN, q, at="_lantern", color=k.fade("D9C9A0", WAX, .03, .08, 1))
    b.add(vm.tube([(0, .082, 0), (.002, .102, 0)], .0030, 4), PLAIN, q, at="_lantern", color=flat("17130E"))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    thighs = [b.leg(n, -.50, -.945)[0] for n in ("leg_l", "leg_r")]
    leg(b, "leg_l")
    leg(b, "leg_r")
    belt(b, hips, vm.split(torso, hips, .08, .12))
    robes(b, thighs)
    stole(b)
    cords(b)
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    mantle(b, torso, [b.arm(n, -.32)[0] for n in ("arm_l", "arm_r")])
    head(b, torso)
    lantern(b, torso)
    staff(b)
