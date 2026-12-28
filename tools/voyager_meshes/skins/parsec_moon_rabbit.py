"""Moon Rabbit (Deep Space): Parsec.

The baker on the moon. A white rabbit's mask closed over his helmet with ears
that fold (`_ear_l`, `_ear_r`), a festival coat and a red sash with rice cakes
in it, the moon itself on his back where the jump pack was (it shines when he
jumps), a wooden mallet in his right hand and the mortar's round lid as a
shield.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, smoothstep, tr
from skins import _silk as si
from voyagers import o6kit as k
from voyagers import parsec as pa

FUR, SHADE, PINK = "FFFFFF", "CFD6EE", "F7A8BC"
BLUE, NAVY, WAVE = "2C52C8", "16266E", "EAF1FF"
RED, WINE = "DE3A32", "9A1E24"
GOLD, THREAD = "E8B443m", "F0C258mn"
WOOD, GRAIN, PALE = "C98B4C", "8A5426", "EBC084"
MOON, DIM, DEEP = "FFE8A8", "E9C878", "C79A4E"
C = np.array((0.0, .02, .02))


def rabbit(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .045, -.015), (.188, .178, .185))
    d = k.su(d, k.ell(q, (.075, -.060, .100), (.082, .066, .082)), .05)    # full cheeks
    d = k.su(d, k.ell(q, (0, -.035, .165), (.050, .036, .042)), .03)       # nose bridge
    d = k.su(d, k.ell(q, (0, -.118, .105), (.050, .032, .055)), .03)       # chin
    d = k.ss(d, k.ell(q, (.092, .045, .175), (.040, .046, .030)), .03)
    return k.su(d, k.ell(q, (0, -.120, -.050), (.115, .070, .105)), .05)


def on(yaw, pitch, lift=0.0):
    return k.on_field(rabbit, C, yaw, pitch, lift, reach=.45)


def head(s):
    h = s.on("head")
    fur, shade, pink = si.rgb(FUR), si.rgb(SHADE), si.rgb(PINK)

    def paint(co):
        c = si.blend(shade, fur, smoothstep(-.16, .02, co[1]))
        d = math.hypot(abs(co[0]) - .128, co[1] + .045)
        return si.blend(c, pink, .75 * smoothstep(.040, .012, d) * smoothstep(.02, .08, co[2]))
    h.add(k.sculpt(rabbit, C, k.dense_front(24, 12), [-80, -62, -48, -38, -29, -21, -13, -5, 3, 11, 20, 31, 44, 60, 78], reach=.45), paint)
    for q in (-1, 1):
        p, n = on(27 * q, 7, -.004)
        m = k.place(p, n)
        h.add(vm.ellipsoid(.034, .043, .018, 12, 7), "3A0F1An", m)
        h.add(vm.ellipsoid(.022, .024, .010, 9, 5), "C8324An", m @ tr(0, -.012, .011))
        h.add(vm.ellipsoid(.011, .012, .008, 7, 4), "FFFFFFb", m @ tr(.010, .016, .015))
        lash = [on((27 + a) * q, 7 + b, .004)[0] for a, b in ((-13, 6), (-6, 14), (3, 16), (12, 11), (17, 4))]
        h.add(vm.tube(si.smooth(lash, 2), .006, 5, [.003, .006, .007, .007, .007, .007, .006, .004, .002]), "3A0F1An")
        for b, y0 in ((4, -18), (-5, -23)):
            a, e = on(26 * q, y0, .0)[0], Vector((.225 * q, -.050 + b * .009, .115))
            h.add(vm.tube([a, a.lerp(e, .5) + Vector((0, .008, .02)), e], .0036, 4, [.0042, .0034, .0012]), "8C95B8n")
        # A gold washer and the team lamp where the default has his ear cups.
        h.add(vm.lathe([(.056, 0), (.058, .012), (.044, .022)], 14), GOLD, tr(.176 * q, .035, -.030) @ rot(z=-90 * q))
        h.add(vm.cylinder(.040, .034, .010, 12), "team", tr(.198 * q, .035, -.030) @ rot(z=-90 * q))
    h.add(vm.ellipsoid(.021, .015, .013, 9, 5), "F0708Cn", tr(*on(0, -10, .004)[0]))
    y0 = on(0, -16, .002)[0]
    h.add(vm.tube([y0, on(0, -25, .002)[0]], .0045, 5), "8C4A60n")
    for q in (-1, 1):
        h.add(vm.tube(si.smooth([on(0, -25, .003)[0], on(9 * q, -30, .003)[0], on(17 * q, -26, .003)[0]], 2), .0045, 5), "8C4A60n")
    h.add(k.block(.034, .034, .012, .004, (.9, 1)), "FFFFFF", tr(*on(0, -31, .006)[0]) @ rot(x=8), flat=True)
    # The twisted headband of a man at work, knotted over one eye.
    ring = []
    for i in range(24):
        a = 15 * i
        p, _ = on(a, 27 + 5 * math.cos(math.radians(a)), .010)
        ring.append(p)
    for t, c in ((0, WAVE), (math.pi, RED)):
        pts = [p + Vector((0, .013 * math.sin(i * 1.57 + t), 0)) + Vector((p.x, 0, p.z)).normalized() * .013 * math.cos(i * 1.57 + t) for i, p in enumerate(ring)]
        h.add(k.sweep(pts, (0, 1, 0), k.ring_pts(.017, .017, 5), close=True), c + "n")
    p, n = on(-34, 34, .024)
    m = k.place(p, n)
    h.add(vm.ellipsoid(.030, .026, .022, 8, 5), RED, m)
    for a in (-50, 40):
        h.add(si.blade([(-.012, 0), (.012, 0), (.026, .075), (-.020, .085)], .008, -.008, (0, .04, .012), w=0), (RED if a < 0 else WAVE) + "n", m @ rot(z=a), flat=True)
    h.add(vm.loft([(-.215, .080, .076, 2), (-.12, .096, .092, 2)], 14), NAVY)
    h.add(k.block(.15, .030, .022, .005), "team", tr(0, .020, -.200), flat=True)
    # The ears: broad and soft, on two joints each.
    for q, e in ((1, "l"), (-1, "r")):
        a = s.on("_ear_" + e)
        a.add(vm.loft([(-.035, .030, .022, 2), (.04, .046, .027, 2), (.13, .060, .028, 2), (.205, .063, .026, 2)], 12, cap0=.4, cap1=.35), si.fade([SHADE, FUR, FUR], -.03, .15))
        a.add(vm.loft([(.03, .020, .009, 2), (.13, .038, .010, 2), (.205, .041, .010, 2)], 10, cap0=.6, cap1=.35), PINK + "n", tr(0, 0, .022))
        t = s.on("_ear_tip_" + e)
        t.add(vm.loft([(-.015, .061, .025, 2), (.07, .056, .023, 2), (.14, .038, .018, 2), (.185, .015, .010, 2)], 12, cap0=.35, cap1=.7), FUR)
        t.add(vm.loft([(-.015, .040, .010, 2), (.07, .034, .009, 2), (.135, .014, .006, 2)], 10, cap0=.35, cap1=.7), PINK + "n", tr(0, 0, .018))


def moon(s):
    """A gold moon with craters on both faces, the team light all round it."""
    p = s.on("_pack")
    m = tr(0, .13, -.115) @ rot(x=90)
    r = .47
    hi, mid, low = si.rgb(MOON), si.rgb(DIM), si.rgb(DEEP)
    spots = ((-.20, .17, .115), (.22, .20, .080), (.26, -.10, .100), (-.27, -.13, .070), (.05, -.30, .085), (-.06, .36, .055))

    def paint(co):
        x, z = co[0], co[2]
        c = si.blend(hi, mid, smoothstep(.55, 1, math.hypot(x + .10, z + .10) / r))
        for cx, cz, cr in spots:
            c = si.blend(c, low, .75 * smoothstep(cr, cr * .72, math.hypot(x - cx, z - cz)))
        return c
    rows = [0, .10, .19, .28, .36, .43, r]
    import bmesh
    for side in (1, -1):
        bm = bmesh.new()
        grid = [[bm.verts.new((rr * math.cos(2 * math.pi * i / 30), side * (.030 + .055 * (1 - (rr / r) ** 2)), rr * math.sin(2 * math.pi * i / 30))) for i in range(30)] for rr in rows[1:]]
        top = bm.verts.new((0, side * .085, 0))
        for i in range(30):
            j = (i + 1) % 30
            f = (top, grid[0][j], grid[0][i])
            bm.faces.new(f if side > 0 else f[::-1])
            for a, b in zip(grid, grid[1:]):
                f = (a[i], a[j], b[j], b[i])
                bm.faces.new(f if side > 0 else f[::-1])
        p.add(bm, paint, m)
        for cx, cz, cr in spots[:5]:
            y = side * (.030 + .055 * (1 - (math.hypot(cx, cz) / r) ** 2))
            p.add(vm.torus(cr * .92, .011, 14, 4), DIM + "n", m @ tr(cx, y, cz))
    for y in (-.034, .034):
        p.add(vm.torus(r + .004, .017, 32, 5), GOLD, m @ tr(0, y, 0))
    p.add(vm.band(-.019, .019, r + .020, r + .020, 2.0, .012, 32), "team", m)
    p.add(vm.torus(.432, .014, 32, 4), "team", m @ tr(0, -.046, 0))
    # It lights up from behind with his jumps: a ring where the jets were.
    p.add(vm.torus(.350, .009, 28, 4), "var:_jet_mat", m @ tr(0, -.056, 0))
    # The rabbit everybody sees in it, pounding, on the far side.
    b = tr(0, .13, -.205) @ rot(y=180)
    hare = [(.02, -.17), (.14, -.17), (.17, -.08), (.13, .02), (.12, .07), (.19, .19), (.155, .205), (.075, .09), (.09, .22), (.055, .225), (.03, .09), (-.005, .055), (-.01, .015), (.03, -.01), (-.06, .0), (-.06, -.03), (.03, -.05)]
    p.add(si.badge(hare, .018), "A8742En", b, flat=True)
    p.add(si.badge([(-.17, -.17), (-.03, -.17), (-.015, -.09), (-.185, -.09)], .018), "A8742En", b, flat=True)
    p.add(k.block(.17, .055, .02, .006), "A8742En", b @ tr(-.09, .02, .010) @ rot(z=14), flat=True)
    # Straps and a wooden frame hold it to his back.
    p.add(k.block(.30, .30, .07, .012), GRAIN, tr(0, .02, .02), flat=True)


def mallet(s):
    v = s.on("_mallet")
    v.add(vm.tube([(0, 0, -.20), (0, 0, .52)], .021, 8), lambda co: si.blend(si.rgb(WOOD), si.rgb(PALE), .5 + .5 * math.sin(co[2] * 30)))
    v.add(vm.ellipsoid(.027, .027, .020, 8, 5), GOLD, tr(0, 0, -.20))
    grain = lambda co: si.blend(si.rgb(PALE), si.rgb(WOOD), .5 + .5 * math.sin(co[0] * 60 + co[2] * 45))
    m = tr(0, 0, .52)
    v.add(vm.lathe([(.095, -.185), (.104, -.17), (.106, 0), (.104, .17), (.095, .185)], 14), grain, m)
    for q in (-1, 1):
        v.add(vm.torus(.103, .012, 14, 5), RED, m @ tr(0, .115 * q, 0))
        v.add(vm.torus(.098, .008, 14, 4), THREAD, m @ tr(0, .176 * q, 0))
        v.add(vm.cylinder(.078, .074, .010, 14), PALE + "n", m @ tr(0, .186 * q, 0) @ rot(x=0 if q > 0 else 180))
    s.on("hand_r").add(k.fist(1, .022), FUR, tr(0, -.02, .02))


def lid(s):
    """The mortar's lid: planks in a hoop, a rice cake under the moon on it."""
    p = s.on("_shield")
    m = tr(.030, .0, -.02) @ rot(z=-90)
    r = .315
    stripes = lambda co: si.blend(si.rgb(WOOD), si.rgb(PALE), .5 + .5 * math.sin(math.floor((co[2] + 1) / .075) * 2.4)) if abs(((co[2] + 1) % .075) - .0375) < .033 else si.rgb(GRAIN)
    import bmesh
    bm = bmesh.new()
    n = 28
    f = [bm.verts.new((r * math.cos(2 * math.pi * i / n), .018, r * math.sin(2 * math.pi * i / n))) for i in range(n)]
    g = [bm.verts.new((r * math.cos(2 * math.pi * i / n), -.018, r * math.sin(2 * math.pi * i / n))) for i in range(n)]
    # Rows across the planks, so the paint can show them.
    bm.faces.new(f[::-1])
    bm.faces.new(g)
    for a in range(-4, 5):
        for d in (-.004, .004):
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, a * .075 - 1 % .075 + d), plane_no=(0, 0, 1))
    p.add(bm, stripes, m)
    p.add(vm.torus(r, .024, 28, 6), GOLD, m)
    p.add(vm.torus(r - .045, .011, 26, 4), "team", m @ tr(0, .020, 0))
    p.add(vm.lathe([(.150, .014), (.152, .028), (.140, .036), (0, .040)], 20), NAVY, m)
    p.add(vm.torus(.150, .010, 20, 4), THREAD, m @ tr(0, .030, 0))
    p.add(vm.lathe([(.098, .038), (.092, .050), (0, .056)], 18), MOON + "b", m @ tr(-.012, 0, 0))
    for x, z, a in ((-.050, .0, 1.0), (-.004, .0, .85)):
        p.add(vm.ellipsoid(.030 * a, .020, .072 * a, 10, 6), "FFFFFF", m @ tr(x, .058, z))
    p.add(vm.ellipsoid(.018, .016, .018, 8, 5), "FF8A3An", m @ tr(.032, .062, 0))
    p.add(vm.torus(.030, .010, 10, 5), GRAIN, tr(-.004, 0, -.02) @ rot(z=90))
    s.on("hand_l").add(k.fist(-1, .022), FUR, tr(0, -.02, .02))


def coat(s):
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .18))
    ys = [.69, .65, .59, .50, .40, .30, .20, .12, .05]
    gap = [24, 19, 13, 9, 9, 11, 15, 20, 26]
    for q in (-1, 1):
        out, lining = pa.BODY.sheet([a * q for a in gap], [181 * q] * 9, ys, .042, .016, 13)

        def dye(co):
            c = si.blend(si.rgb(NAVY), si.rgb(BLUE), smoothstep(.05, .35, co[1]))
            u = math.degrees(math.atan2(co[0], co[2])) / 30 % 1
            return si.rgb(WAVE) if co[1] < .075 + .055 * abs(u - .5) * 2 and co[1] > .062 else c
        t.add(out, dye)
        t.add(lining, NAVY + "n")
        # A broad white collar all the way down, edged in gold.
        rows = [[pa.BODY.around((g + lerp(-1, 15, i / 2)) * q, y, .050)[0] for g, y in zip(gap, ys)] for i in range(3)]
        t.add(k.shell(rows if q < 0 else rows[::-1], .012)[0], WAVE, flat=True)
        for d in (-1, 15):
            t.add(vm.tube([pa.BODY.around((g + d) * q, y, .054)[0] for g, y in zip(gap, ys)], .0065, 4), THREAD)
        hem = [pa.BODY.around(lerp(26, 181, i / 9) * q, .052, .048)[0] for i in range(10)]
        t.add(vm.tube(hem, .009, 4), THREAD)
    # Sash, knot and three rice cakes on a stick.
    w = s.on("torso", s.b.bone("hips"))
    for i in range(3):
        rx, rz = pa.BODY.section(.17 + .035 * i)
        w.add(vm.moved(vm.torus(1, .10, 22, 5), rot(z=(3, -3, 2)[i]) @ vm.scl(rx + .050, .19, rz + .050)), (RED, WINE, RED)[i], tr(0, .165 + .037 * i, 0))
    w.add(k.block(.115, .040, .022, .006), "team", tr(0, .205, .226), flat=True)
    w.add(vm.tube([(.085, .105, .235), (.205, .345, .195)], .006, 5), WOOD)
    for i, c in enumerate(("9AD88A", "FFFFFF", "FFB0C8")):
        w.add(vm.ellipsoid(.040, .036, .038, 10, 7), c, tr(lerp(.110, .185, i / 2), lerp(.170, .320, i / 2), lerp(.232, .208, i / 2)))
    b = s.on("_tail")
    fluff = [(0, 0, 0, .072)] + [(.045 * math.cos(a), .045 * math.sin(a), -.020 - .014 * (i % 2), .042) for i, a in enumerate(math.radians(60 * j) for j in range(6))] + [(0, 0, -.062, .045)]
    for x, y, z, r in fluff:
        b.add(vm.ellipsoid(r, r, r, 9, 6), FUR, tr(x, y, z))


def fur(s):
    for a, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(a)
        p.add(vm.moved(vm.torus(1, .36, 14, 6), vm.scl(.082, .075, .084)), FUR, tr(0, -.52, 0))
        # Wide coat sleeves over the shoulder pads.
        p.add(si.outside(vm.loft([(.095, .085, .100, 2.2), (.05, .128, .140, 2.2), (-.06, .142, .150, 2.2), (-.18, .150, .158, 2.2)], 16, cap0=.5, cap1=None), (0, 0)), si.fade([NAVY, BLUE], -.18, .02), tr(.010 * q, 0, 0))
        p.add(si.inside(vm.loft([(-.177, .146, .154, 2.2), (-.10, .110, .115, 2.2)], 16, cap0=None, cap1=None)), NAVY + "n", tr(.010 * q, 0, 0))
        p.add(vm.band(-.172, -.130, .153, .161, 2.2, .008, 16), WAVE, tr(.010 * q, 0, 0))
        p.add(vm.moved(vm.torus(1, .055, 16, 4), vm.scl(.150, .15, .158)), "team", tr(.010 * q, -.186, 0))
    for a in ("leg_l", "leg_r"):
        s.on(a).add(vm.moved(vm.torus(1, .34, 14, 6), vm.scl(.090, .085, .096)), FUR, tr(0, -.555, 0))


def build(b):
    s = Skin(b, __file__)
    dyes = {"paint2": BLUE, "trim": NAVY, "accent": "E8B443"}

    def change(p):
        i, role = p["i"], p["role"]
        if i in (0, 1, 34, 54, 74, 88):
            p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: si.rgb("F2F5FF")
        elif role.startswith("paint2") or role.startswith("trim"):
            c = si.rgb(dyes[role.split("+")[0]])
            p["role"], p["color"] = "rgb:FFFFFF" + ("+ink" if "ink" in role else ""), lambda co, c=c: c
    drop = ["helmet", "shield", "drive", "nacelle", "wing", "flap", "straps", "pad", 2, 3, 4, 5, 32, 33, 41, 61, 81, 95, 79, 93, 80, 94]
    drop += list(range(6, 34)) + ["web"] + list(range(204, 243))
    s.body(drop=drop, change=change)
    head(s)
    moon(s)
    mallet(s)
    lid(s)
    coat(s)
    fur(s)
