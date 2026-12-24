"""Solstice, Keeper of the Long Calendar (Mage, Halcyon): day and night in one robe.

Made by Opus 5.6 (Dec 2026): everything is split down the middle, warm gold on
her right (-X) and twilight blue on her left (+X). A sealed helmet in two
enamels under one dark visor, where a small sun and a crescent light up for
eyes; a half crown of sun rays on the day side and a tall crescent rising on
the night side; a long two-color veil behind. Two calendar stoles hang down
the front, the sun growing on one and the moon waning on the other, over a
split robe with real folds, its hem worked with rays and stars above the team
band. One shoulder burns, the other is cold. At the left hip hangs the brass
calendar dial. The sun rides in an armillary ring, the moon in its orbit.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

CLOTH = "rgb:FFFFFF+ink"    # painted per vertex: cloth, enamel, leather
PLAIN = "rgb:FFFFFF"        # the same without an outline: linings, small marks
METAL = "rgb:FFFFFF+metal"
METAL_INK = "rgb:FFFFFF+metal+ink"
RAY = "var:_ray_mat"
CRES = "var:_crescent_mat"

GOLD, GOLD_DK, GOLD_LT = "F2B544", "C67C22", "FFD98A"
BLUE, BLUE_DK, BLUE_LT = "4C5CA6", "222A60", "8C9FE4"
CREAM, ICE = "FFF1D2", "C9D6FF"
BRONZE, SILVER = "B4702A", "C6D0EC"
PALE_BLUE = "AFC0FA"
PLUM, PLUM_DK, GLASS = "4A3A66", "251E38", "12132A"

BODY = k.Skin([(.75, .085, .080), (.715, .150, .108), (.66, .200, .130), (.56, .206, .140), (.42, .186, .130), (.30, .162, .115), (.18, .152, .110),
               (.04, .168, .120)], 2.6)
SIDES = ((-1, GOLD, GOLD_DK, GOLD_LT, BRONZE, CREAM, RAY), (1, BLUE, BLUE_DK, BLUE_LT, SILVER, ICE, CRES))


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def disc_at(p, n):
    """Lays a piece built standing on +Y flat against a surface."""
    return k.place(p, n) @ rot(x=90)


def star(points, r, r2):
    return [((r if i % 2 == 0 else r2) * math.sin(math.pi * i / points), (r if i % 2 == 0 else r2) * math.cos(math.pi * i / points)) for i in range(2 * points)][::-1]


def phase(r, lit, n=9):
    """The moon's lit part as an outline: lit 1 full, 0 new; lit limb at +X."""
    right = [(r * math.sin(math.pi * i / n), -r * math.cos(math.pi * i / n)) for i in range(n + 1)]
    e = 1 - 2 * lit
    left = [(r * e * math.sin(math.pi * i / n), r * math.cos(math.pi * i / n)) for i in range(1, n)]
    return right + left


def side_of(bm, s):
    """The half of a closed shape on side s, cut clean down the middle."""
    half = bm.copy()
    bmesh.ops.poke(half, faces=[f for f in half.faces if len(f.verts) > 4])
    bmesh.ops.delete(half, geom=[f for f in half.faces if f.calc_center_median().x * s < 0], context='FACES')
    half.normal_update()
    return half


# ------------------------------------------------------------------ helmet

HC = (0, .005, .0)


def helm(p):
    d = k.ell(p, (0, .022, -.010), (.134, .146, .146))
    d = k.su(d, k.ell(p, (0, -.075, .040), (.080, .074, .092)), .07)
    return k.su(d, k.cap(p, (0, .06, -.06), (0, .115, -.03), .085, .05), .04)


def on(yaw, pitch, lift=0.0):
    return k.on_field(helm, HC, yaw, pitch, lift)


def visor_edge(yaw):
    """The visor's lower and upper pitch at a yaw: an almond, dipped in the middle."""
    a = abs(yaw) / 74
    return lerp(-15, 6, a ** 1.6) + 2.5 * (1 - min(1, a * 3)) * -1, lerp(17, 14, a ** 2)


def head(b):
    h = b.bone("head")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, h, at="head", local=local, **kw)
    add(vm.loft([(-.165, .062, .062, 2), (-.05, .066, .066, 2)], 12), PLAIN, color=flat(PLUM_DK))
    skin = k.sculpt(helm, HC, k.dense_front(22, 14), [-78, -62, -50, -40, -30, -20, -10, 0, 10, 20, 30, 40, 52, 66, 80])
    for s, main, deep, light, metal, pale, glow in SIDES:
        add(side_of(skin, s), CLOTH, color=k.fade(deep, main, -.14, .02, 1))
        # Ear roundel: a sun wheel by day, a ringed moon by night.
        p, n = on(96 * s, -6)
        m = disc_at(p, Vector((s, 0, 0)))
        add(vm.lathe([(.044, -.02), (.046, .010), (.036, .018)], 14), METAL, m, color=flat(metal))
        if s < 0:
            add(vm.slab(star(8, .030, .015), .010, 0), RAY, m @ tr(0, .020, 0) @ rot(x=-90), ao=False, flat=True)
        else:
            add(vm.slab(phase(.029, .28), .010, 0), CRES, m @ tr(-.006, .020, 0) @ rot(x=-90), ao=False, flat=True)
        # Metal edge of the visor.
        edge = [on(s * y, visor_edge(y)[1], .007)[0] for y in (0, 12, 26, 40, 54, 66, 74)] + [on(s * y, visor_edge(y)[0], .007)[0] for y in (74, 66, 54, 40, 26, 12, 0)]
        add(vm.tube(edge, .0078, 6), METAL, color=flat(metal))
        # Cheek line and breather slots.
        for i, (y, q) in enumerate(((13, -33), (21, -31), (29, -28))):
            p, n = on(s * y, q, .003)
            add(k.bar(.009, .034 - .005 * i, .008), PLAIN, k.place(p, n) @ rot(z=-14 * s), color=flat(PLUM_DK), flat=True)
        # Circlet, half and half.
        add(vm.tube([on(s * y, 27 - 7 * math.sin(math.radians(y / 2)) ** 2, .006)[0] for y in range(0, 181, 18)], .0105, 6), METAL, color=flat(metal))
    # The visor: one dark glass, dusk on the day side and midnight on the other.
    g = []
    for i in range(25):
        yaw = -74 + 148 * i / 24
        lo, hi = visor_edge(yaw)
        g.append([tuple(on(yaw, lerp(lo, hi, j / 5), .005)[0]) for j in range(6)])
    dusk, mid, dark = k.srgb("A2561F"), k.srgb("31479B"), k.srgb(GLASS)

    def glass(co):
        w = smoothstep(.045, .135, abs(co[0])) * .75 + .25 * smoothstep(.02, .06, co[1])
        return tuple(dark * (1 - w) + (dusk if co[0] < 0 else mid) * w)
    add(k.shell(g, .006)[0], METAL, color=glass, ao=False)
    # Eyes: a small sun and a crescent.
    p, n = on(-24, 3, .010)
    e = k.place(p, n)
    add(vm.cylinder(.0165, .0165, .006, 14), RAY, e @ rot(x=90), ao=False)
    for i in range(8):
        a = 2 * math.pi * i / 8
        add(vm.slab([(-.0045, 0), (.0045, 0), (0, .013 if i % 2 else .019)], .005, 0), RAY, e @ tr(.021 * math.sin(a), .021 * math.cos(a), 0) @ rot(z=-45 * i), ao=False, flat=True)
    p, n = on(24, 3, .010)
    add(vm.slab(phase(.030, .30, 10), .007, 0), CRES, k.place(p, n) @ tr(-.012, 0, 0) @ rot(z=-18), ao=False, flat=True)
    # The seam of the year: a ridge from brow to nape.
    ridge = [on(0, q, .004)[0] for q in (19, 30, 45, 60, 75, 89)] + [on(180, q, .004)[0] for q in (75, 60, 45, 30, 12)]
    add(k.sweep(ridge, (1, 0, 0), [(.011, -.006), (.006, .012), (-.006, .012), (-.011, -.006)]), METAL, color=flat("F4E9D0"), flat=True)
    p, n = on(0, 25, .012)
    add(vm.slab([(0, -.026), (.015, 0), (0, .026), (-.015, 0)], .018, .004, 1), "core", k.place(p, n), ao=False, flat=True)

    # Half crown of rays, day side: bronze blades with a light laid in them.
    c = tr(0, .030, -.045) @ rot(x=-10)
    for i in range(6):
        deg = -(9 + 19.5 * i)
        ln = (.165, .105)[i % 2] * (1 if i < 4 else .86)
        m = c @ rot(z=-deg) @ tr(0, .160, 0)
        add(vm.slab([(-.028, -.012), (.028, -.012), (.020, ln * .35), (0, ln), (-.020, ln * .35)], .020, .004, 1), METAL, m, color=flat(GOLD_DK), flat=True)
        add(vm.slab([(-.0155, 0), (.0155, 0), (.010, ln * .36), (0, ln * .80), (-.010, ln * .36)], .032, 0), RAY, m, ao=False, flat=True)
    # The crescent, night side, thickest at the shoulder of the helmet.
    for w, dep, r0, role, col in ((.092, .022, .160, METAL_INK, SILVER), (.052, .034, .174, CRES, None)):
        ins, out = [], []
        a0, a1 = (4, 132) if col else (17, 119)
        for i in range(15):
            t = i / 14
            a = math.radians(lerp(a0, a1, t))
            q = math.sin(math.pi * t) ** .8
            r = r0 + (.012 if col else .010) * (1 - q)
            ins.append((math.sin(a) * r, math.cos(a) * r))
            out.append((math.sin(a) * (r + .004 + w * q), math.cos(a) * (r + .004 + w * q)))
        rows = [[(x, y, z) for x, y in (p0, p1)] for p0, p1 in zip(ins, out) for z in (0,)]
        front = [[(x, y, dep / 2) for (x, y, _) in r] for r in rows]
        bm = bmesh.new()
        va = [[bm.verts.new(p) for p in r] for r in front]
        vb = [[bm.verts.new((p[0], p[1], -dep / 2)) for p in r] for r in front]
        for i in range(14):
            for f in ((va[i][0], va[i + 1][0], va[i + 1][1], va[i][1]), (vb[i][0], vb[i][1], vb[i + 1][1], vb[i + 1][0]),
                      (va[i][1], va[i + 1][1], vb[i + 1][1], vb[i][1]), (va[i][0], vb[i][0], vb[i + 1][0], va[i + 1][0])):
                bm.faces.new(f)
        bm.faces.new((va[0][0], va[0][1], vb[0][1], vb[0][0]))
        bm.faces.new((va[-1][0], vb[-1][0], vb[-1][1], va[-1][1]))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        add(bm, role, c, color=flat(col) if col else None, ao=bool(col), flat=True)


def veil(b):
    """The long veil behind the helmet: cream and pale blue, each side its own tail."""
    h, v = b.bone("head"), b.bone("_veil")

    def rule(co):
        t = smoothstep(-.02, -.16, co[1])
        return {h: 1 - t, v: t}
    for s, main, deep, light, metal, pale, glow in SIDES:
        rows = []
        for i in range(10):
            u = i / 9  # 0 the middle of the back, 1 the side edge
            yaw = 180 - s * lerp(1.2, 78, u)
            col = []
            for q in (25, 12, -2, -14):
                col.append(on(yaw, q - 6 * u, .012)[0])
            x0, z0 = col[-1].x, col[-1].z
            end = lerp(-.60, -.38, u ** .8) + .10 * max(0, 1 - u * 5)
            for j in range(1, 9):
                t = j / 8
                y = lerp(col[3].y, end, t)
                w = .020 * smoothstep(.0, .6, t) * math.cos(u * 15 + .6)
                col.append(Vector((lerp(x0, s * lerp(.006, .175, u), smoothstep(0, .7, t)), y, lerp(z0, -.205 + .055 * u ** 2, smoothstep(0, .45, t)) - w)))
            rows.append(col)
        out, lining = k.shell(rows, .009)
        tint = k.fade(main if s < 0 else "6E82D8", "FFE3A6" if s < 0 else "B4C3FF", -.62, -.12, 1)
        b.add(out, CLOTH, rule, at="head", color=tint)
        b.add(lining, PLAIN, rule, at="head", color=flat(main))
        hem = [r[-1] for r in rows]
        b.add(vm.tube(hem, .008, 4), METAL, rule, at="head", color=flat(metal))
        b.add(vm.tube([rows[-1][j] for j in range(0, 12)], .0065, 4), METAL, rule, at="head", color=flat(metal))
        # A line of marks above the hem and a weight at the tail.
        for i in (2, 4, 6, 8):
            p = rows[i][-2] + Vector((0, .012, -.004))
            if s < 0:
                bm = vm.slab([(-.013, -.018), (.013, -.018), (0, .030)], .008, 0)
            else:
                bm = vm.slab(star(4, .021, .008), .008, 0)
            b.add(bm, PLAIN, rule, at="head", local=k.place(p, (p.x * 1.2, 0, -1)), color=flat(deep), flat=True)
        p = rows[1][-1]
        b.add(vm.ellipsoid(.015, .028, .015, 8, 6), METAL, rule, at="head", local=tr(p.x, p.y - .020, p.z), color=flat(metal))


# ------------------------------------------------------------------ robe

def robe_r(y):
    t = smoothstep(.04, -.82, y) ** .85
    return lerp(.176, .372, t), lerp(.130, .330, t)


def robe_pt(deg, y, lift=0.0, fold=1.0):
    """A point on the robe (robe space) at an angle from the front, + to her left."""
    rx, rz = robe_r(y)
    a = math.radians(deg)
    f = 1 + fold * .062 * smoothstep(-.02, -.70, y) * (math.cos(a * 11) + .35 * math.cos(a * 5 + 1.2))
    n = Vector((math.sin(a) / rx, 0, math.cos(a) / rz)).normalized()
    return Vector((rx * f * math.sin(a), y, rz * f * math.cos(a))) + n * lift, n


def front_z(x, y):
    rx, rz = robe_r(y)
    return rz * math.sqrt(max(0, 1 - (x / rx) ** 2))


def robe(b):
    hips, rb = b.bone("hips"), b.bone("robe")

    def rule(co):
        top = smoothstep(-.12, .0, co[1])
        return {rb: 1 - top, hips: top}

    def add(bm, role, local=None, **kw):
        b.add(bm, role, rule, at="robe", local=local, **kw)
    HEM = -.80
    # The plum underrobe that shows between the two halves.
    g = [[robe_pt(-40 + 80 * i / 16, lerp(.03, -.775, j / 6), -.022, .55)[0] for j in range(7)] for i in range(17)]
    add(k.shell(g, .008)[0], PLAIN, color=k.fade(PLUM_DK, PLUM, -.80, .0, 1))
    for y in (-.735, -.700):
        add(vm.tube([robe_pt(-36 + 72 * i / 16, y, -.020, .55)[0] for i in range(17)], .005, 4), METAL, color=flat("D9C6F2"))
    seam = [robe_pt(0, y, -.012, .55) for y in (.0, -.12, -.26, -.40, -.54, -.67)]
    add(vm.ribbon([p for p, _ in seam], [n for _, n in seam], .014, .012), "core", ao=False)
    for s, main, deep, light, metal, pale, glow in SIDES:
        cols, rows = 31, []

        def ang(u, t):
            return s * lerp(8 + 15 * t ** .9, 180, u)
        for i in range(cols):
            rows.append([robe_pt(ang(i / (cols - 1), j / 9), lerp(.05, HEM, j / 9))[0] for j in range(10)])
        out, _ = k.shell(rows, .012)
        add(out, CLOTH, color=k.fade(deep, main, HEM, -.38, 1))
        _, lining = k.shell([[c[j] for j in (3, 6, 9)] for c in rows[::3]], .013)
        add(lining, PLAIN, color=flat(pale if s < 0 else BLUE_LT))
        add(vm.tube([c + Vector((0, 0, .004)) for c in rows[0]], .0085, 5), METAL, color=flat(metal))
        # Piping above the hem, then rays by day and stars by night.
        for y, r in ((-.655, .0055), (HEM + .055, .0055)):
            line = [robe_pt(s * lerp(24.5 if y < -.7 else 21.5, 179.5, i / 33), y, .004)[0] for i in range(34)]
            add(vm.tube(line, r, 3), METAL, color=flat(metal if s > 0 else CREAM))
        for i in range(9):
            deg = s * (34 + 17.2 * i)
            p, n = robe_pt(deg, -.733 if s < 0 else -.700, .006)
            big = i % 2 == 0
            if s < 0:
                add(vm.slab([(-.027, 0), (.027, 0), (0, .068 if big else .040)], .010, 0), PLAIN, k.place(p, n), color=flat(CREAM), flat=True)
            else:
                add(vm.slab(star(4, .034 if big else .020, .010 if big else .007), .010, 0), PLAIN, k.place(p, n), color=flat("E9EEFF"), flat=True)
        # High on the skirt: faint stars on the night half, long rays on the day half.
        if s > 0:
            for deg, y, r in ((40, -.30, .017), (58, -.48, .022), (74, -.22, .014), (92, -.40, .019), (110, -.56, .015), (128, -.28, .021), (150, -.46, .017), (166, -.20, .014),
                              (48, -.58, .013), (138, -.60, .013)):
                p, n = robe_pt(deg, y, .004)
                add(vm.slab(star(4, r, r * .34), .008, 0), PLAIN, k.place(p, n), color=flat(ICE), flat=True)
        else:
            for i in range(7):
                deg = -(38 + 21 * i)
                y1 = -.36 if i % 2 else -.50
                pts = [robe_pt(deg, y, .003) for y in (-.05, lerp(-.05, y1, .5), y1)]
                add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .02, .008, [.022, .013, .002]), PLAIN, color=flat(GOLD_LT))
    # The team band, all the way round the hem.
    loop = [robe_pt(360 * i / 64, HEM + .024, .004)[0] for i in range(64)]
    add(k.sweep(loop, (0, 1, 0), [(.016, -.010), (.016, .006), (-.016, .006), (-.016, -.010)], close=True), "team", ao=False)
    # The two calendar stoles.
    for s, main, deep, light, metal, pale, glow in SIDES:
        st = b.bone("_stole_l" if s > 0 else "_stole_r")

        def pt(u, y, lift):
            t = (.03 - y) / .75
            x = s * lerp(.058, .112, t) + u * lerp(.040, .056, t)
            return Vector((x, y, front_z(x, y) * (1 + .04 * t) + .016 + .020 * t + lift))
        ys = [.05, -.06, -.18, -.30, -.42, -.54, -.66]
        g = [[pt(u, y - (.055 * (1 - abs(u)) if y == ys[-1] else 0), .004 * math.cos(u * 3)) for y in ys] for u in (-1, -.5, 0, .5, 1)]
        b.add(k.shell(g, .010)[0], CLOTH, st, at="robe", color=flat(CREAM if s < 0 else PALE_BLUE))
        b.add(vm.tube([g[0][j] for j in range(7)] + [g[i][-1] for i in (1, 2, 3)] + [g[4][j] for j in range(6, -1, -1)], .0065, 5), METAL, st, at="robe", color=flat(metal))
        b.add(vm.ellipsoid(.014, .024, .014, 8, 6), METAL, st, at="robe", local=tr(*(g[2][-1] - Vector((0, .024, 0)))), color=flat(metal))
        for i, y in enumerate((-.09, -.20, -.32, -.44, -.57)):
            p = pt(0, y, .010)
            n = (0, .22, 1)
            if s < 0:
                r = lerp(.018, .036, i / 4)
                b.add(vm.slab(star(8, r, r * .56), .009, 0), PLAIN, st, at="robe", local=k.place(p, n), color=flat("D9811E"), flat=True)
            else:
                b.add(vm.slab(phase(.030, (1, .75, .5, .28, .14)[i], 8), .009, 0), PLAIN, st, at="robe", local=k.place(p, n), color=flat("26317A"), flat=True)


# ------------------------------------------------------------------ body

def body(b):
    hips, torso = b.bone("hips"), b.bone("torso")
    waist = vm.split(torso, hips, .12, .14)

    def add(bm, role, w=waist, local=None, **kw):
        b.add(bm, role, w, at="torso", local=local, **kw)
    skin = BODY.mesh(30)
    for s, main, deep, light, metal, pale, glow in SIDES:
        add(side_of(skin, s), CLOTH, color=k.fade(deep, main, .05, .40, 1))
        # The stole over the shoulder, down to the belt.
        xs = [(.755, .100), (.70, .112), (.62, .108), (.52, .092), (.42, .078), (.30, .066), (.18, .060), (.08, .058)]
        g = [[BODY.on(s * x + u * .036, y, .010)[0] for y, x in xs] for u in (-1, 0, 1)]
        add(k.shell(g, .010)[0], CLOTH, color=flat(CREAM if s < 0 else PALE_BLUE))
        for u in (0, 2):
            add(vm.tube(g[u], .0062, 5), METAL, color=flat(metal))
        # Embroidery: rays along the stole by day, a small constellation by night.
        if s < 0:
            for i in range(7):
                y = .635 - .062 * i
                x = float(np.interp(y, [.18, .30, .42, .52, .62, .70], [.060, .066, .078, .092, .108, .112])) + .042
                ln = .050 if i % 2 == 0 else .032
                g = [BODY.on(-x, y + .021, .007), BODY.on(-x, y - .021, .007), BODY.on(-x - ln, y, .007), BODY.on(-x - ln / 2, y, .008)]
                q = g[3][1]
                add(k.shard([a + q * d for a, _ in g for d in (0, -.012)], 0), PLAIN, color=flat(CREAM), flat=True)
        else:
            dots = [(52, .57), (72, .61), (84, .52), (66, .44), (82, .36), (62, .29)]
            pts = [BODY.around(a, y, .007) for a, y in dots]
            add(vm.tube([p for p, _ in pts], .0032, 4), PLAIN, color=flat(BLUE_LT))
            for i, (p, n) in enumerate(pts):
                r = .022 if i % 2 == 0 else .015
                add(vm.slab(star(4, r, r * .36), .010, 0), PLAIN, local=k.place(p, n), color=flat("F0F3FF"), flat=True)
        # Back: the panel seam.
        add(vm.tube([BODY.around(s * a, y, .003)[0] for a, y in ((138, .69), (150, .56), (158, .40), (160, .28), (154, .17))], .005, 4), METAL, color=flat(metal))
        # Collar: wide of the helmet, points turned out at the throat.
        rows = []
        for i in range(11):
            a = math.radians(lerp(16, 180, i / 10))
            back = (1 - math.cos(a)) / 2
            up = lerp(.060, .035, back) + .022 * max(0, 1 - i / 2.5)
            row = []
            for q in (0, .5, 1):
                r = .138 + .050 * q ** 1.4
                row.append((s * math.sin(a) * (r + .022), .700 + .012 * back + up * q, math.cos(a) * r * .92 - .004))
            rows.append(row)
        out, lining = k.shell(rows, .010)
        add(out, CLOTH, torso, color=flat(deep))
        add(lining, PLAIN, torso, color=flat(pale))
        add(vm.tube([r[-1] for r in rows], .0085, 6), METAL, torso, color=flat(metal))
    # The seam of light, front and back.
    for back in (0, 180):
        pts = [BODY.around(back, y, .014) for y in (.70, .62, .50, .38, .26, .14)]
        add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .020 if back else .013, .016), "core", ao=False)
    # The medallion where day meets night.
    p, n = BODY.around(0, .505, .016)
    m = k.place(p, n)
    q = m @ rot(x=90)
    add(vm.lathe([(.070, -.016), (.074, .004), (.066, .014), (.056, .012), (.052, .004)], 24), METAL, torso, q, color=flat("DDAE5C"))
    for s, role in ((-1, RAY), (1, CRES)):
        half = [(s * .0035, -.047 * .99)] + [(s * max(.0035, .047 * math.sin(math.pi * i / 10)), -.047 * math.cos(math.pi * i / 10)) for i in range(1, 10)] + [(s * .0035, .047 * .99)]
        if s > 0:
            half = [(x * .9 + .004, y) for x, y in phase(.047, .34, 10)]
        add(vm.slab(half if s > 0 else half[::-1], .012, 0), role, torso, m @ tr(0, 0, .008), ao=False, flat=True)
    for i in range(7):
        a = 180 + 180 * (i + .5) / 7
        add(vm.slab([(-.011, 0), (.011, 0), (0, .034 if i % 2 else .024)], .012, 0), METAL, torso, m @ rot(z=-a) @ tr(0, .070, -.004), color=flat("DDAE5C"), flat=True)
    # Belt: the team light between metal rails, with a day and a night clasp.
    add(vm.band(.072, .108, .184, .137, 2.6, .022, 30), "team", ao=False)
    for y in (.064, .116):
        add(vm.band(y - .008, y + .008, .187, .140, 2.6, .026, 30), METAL, color=lambda co: tuple(k.srgb(BRONZE if co[0] < 0 else SILVER)))
    for s, main, deep, light, metal, pale, glow in SIDES:
        p, n = BODY.on(s * .056, .09, .024)
        add(vm.lathe([(.032, -.004), (.034, .010), (.024, .017)], 10), METAL, local=disc_at(p, n), color=flat(metal))


def dial(b):
    """The Long Calendar's brass dial on its chain, at the left hip."""
    d, hips = b.bone("_dial"), b.bone("hips")
    m = tr(.030, -.158, .030) @ rot(y=42)

    def add(bm, role, local, **kw):
        b.add(bm, role, d, at="_dial", local=local, **kw)
    b.add(vm.torus(.016, .0055, 10, 5), METAL, hips, at="_dial", local=tr(-.004, .006, 0) @ rot(x=90), color=flat("DDAE5C"))
    for i in range(4):
        add(vm.torus(.0125, .0038, 8, 4), METAL, tr(.004 + .002 * i, -.018 - .019 * i, .002 * i) @ rot(y=90 * (i % 2) + 30) @ rot(x=90) @ vm.scl(.75, 1, 1), color=flat("DDAE5C"))
    add(k.gear(.072, .054, 18, .016, .007), METAL, m, color=flat("DDAE5C"), flat=True)
    add(vm.cylinder(.058, .058, .008, 16), PLAIN, m @ rot(x=90) @ tr(0, -.004, 0), color=flat("1B2150"))
    add(vm.slab(phase(.032, .30, 7), .008, 0), CRES, m @ tr(.004, 0, .007), ao=False, flat=True)
    add(vm.slab([(-.004, -.010), (.004, -.010), (0, .050)], .006, 0), METAL, m @ tr(0, 0, .011) @ rot(z=48), color=flat(CREAM), flat=True)
    add(vm.ellipsoid(.010, .018, .010, 8, 5), METAL, m @ tr(0, -.088, 0), color=flat("DDAE5C"))


# ------------------------------------------------------------------ limbs

def legs(b):
    for s, main, deep, light, metal, pale, glow in SIDES:
        name = "leg_l" if s > 0 else "leg_r"
        thigh, shin = b.leg(name, -.48, -.90)
        knee = vm.split(thigh, shin, -.48, .14)
        b.add(vm.loft([(-.50, .056, .060, 2.2), (-.66, .054, .057, 2.2)], 10, cap0=.4, cap1=None), PLAIN, knee, at=name, color=flat(PLUM_DK))
        f = -.978
        b.add(vm.loft([(f + .016, .052, .112, 2.6, 0, .040), (f + .034, .058, .118, 2.6, 0, .040), (f + .064, .056, .098, 2.4, 0, .028), (f + .11, .048, .062, 2.2, 0, .004),
                       (f + .19, .050, .054, 2.1, 0, -.004), (f + .33, .066, .070, 2.1)], 14, cap0=0, cap1=None), CLOTH, shin, at=name, color=flat(deep))
        b.add(vm.loft([(f, .055, .118, 3, 0, .041), (f + .018, .060, .124, 3, 0, .041)], 14, cap0=0, cap1=0), PLAIN, shin, at=name, color=flat(PLUM_DK))
        b.add(vm.sphere_patch(.061, -85, 85, 3, 80, 8, 4, ry=.044, rz=.072, center=(0, f + .020, .094)), METAL_INK, shin, at=name, color=flat(metal))


def arms(b):
    for s, main, deep, light, metal, pale, glow in SIDES:
        name, hand = ("arm_l", "hand_l") if s > 0 else ("arm_r", "hand_r")
        upper, fore = b.arm(name, -.31)
        elbow = vm.split(upper, fore, -.31, .12)

        def add(bm, role, w=fore, local=None, **kw):
            b.add(bm, role, w, at=name, local=local, **kw)
        add(vm.loft([(.045, .040, .040, 2), (.02, .066, .068, 2), (-.05, .072, .074, 2), (-.14, .064, .066, 2), (-.24, .056, .058, 2), (-.31, .054, .056, 2), (-.38, .054, .056, 2)],
                    14, cap0=.5, cap1=None), CLOTH, elbow, color=k.fade(deep, main, -.34, -.10, 1))
        # Bell sleeve: opens from the elbow and trails behind the wrist.
        rows, ys = [], (-.27, -.33, -.40, -.47, -.535)
        for i in range(19):
            a = 2 * math.pi * i / 18 + math.pi
            back = max(0, -math.cos(a)) ** 1.5
            row = []
            for j, y in enumerate(ys):
                t = j / 4
                r = lerp(.060, .098, t ** 1.3) * (1 + .055 * t * math.cos(a * 6))
                row.append((math.sin(a) * r, y - .085 * t * t * back, math.cos(a) * r - .050 * t ** 1.5 * back))
            rows.append(row)
        out, lining = k.shell(rows, .008)
        add(out, CLOTH, color=k.fade(deep, main, -.60, -.36, 1))
        add(lining, PLAIN, color=flat(pale if s < 0 else BLUE_LT))
        rim = [Vector(r[-1]) for r in rows[:-1]]
        add(k.sweep(rim, (0, 1, 0), [(.009, 0), (0, .009), (-.009, 0), (0, -.009)], close=True), METAL, color=flat(metal))
        add(vm.torus(.062, .0085, 14, 5), METAL, local=tr(0, -.272, 0), color=flat(metal))
        for i in range(7):
            a = 2 * math.pi * (i * 2 + 1) / 14 + .22
            back = max(0, -math.cos(a)) ** 1.5
            p = Vector((math.sin(a) * .096, -.497 - .060 * back, math.cos(a) * .096 - .038 * back))
            bm = vm.slab([(-.017, -.014), (.017, -.014), (0, .040)], .010, 0) if s < 0 else vm.slab(star(4, .022, .008), .010, 0)
            add(bm, PLAIN, local=k.place(p, (math.sin(a), .25, math.cos(a))), color=flat(CREAM if s < 0 else "F0F3FF"), flat=True)
        # Wrist and glove, a small light on the back of the hand.
        hn = b.bone(hand)
        b.add(vm.loft([(.15, .034, .036, 2), (.06, .031, .035, 2), (.015, .028, .034, 2)], 10, cap0=None, cap1=None), PLAIN, hn, at=hand, color=flat(deep))
        b.add(vm.torus(.036, .008, 12, 5), METAL, hn, at=hand, local=tr(0, .040, 0), color=flat(metal))
        b.add(k.open_hand(s, .8, 1.16), CLOTH, hn, at=hand, local=tr(0, .030, 0), color=flat(CREAM if s < 0 else "7C8CCB"))
        b.add(vm.cylinder(.017, .014, .010, 10), glow, hn, at=hand, local=tr(.022 * s, -.030, .004) @ rot(z=-90 * s), ao=False)
        # Shoulders: the longest day, burning, and the longest night, cold.
        m = tr(.012 * s, .018, 0) @ rot(z=-16 * s)
        add(vm.sphere_patch(.098, -180, 180, 4, 88, 18, 5, ry=.066, rz=.100), METAL_INK, upper, m, color=flat(GOLD_DK if s < 0 else "3A4686"))
        add(vm.torus(.099, .0085, 20, 5), METAL, upper, m @ tr(0, .004, 0), color=flat(metal if s > 0 else GOLD_LT))
        if s < 0:
            for i in range(9):
                a = 360 * i / 9
                j = m @ rot(y=a) @ tr(0, .002, .094) @ rot(x=34)
                ln = .066 if i % 2 == 0 else .046
                add(vm.slab([(-.024, 0), (.024, 0), (0, ln)], .014, .003, 1), METAL, upper, j @ rot(x=90), color=flat(GOLD), flat=True)
            add(vm.sphere_patch(.056, -180, 180, 20, 88, 14, 4, ry=.050, rz=.056, center=(0, .028, 0)), RAY, upper, m, ao=False)
        else:
            for ang, ln, lean in ((-8, .105, 16), (34, .075, 34), (-48, .078, 34), (78, .052, 50), (-92, .056, 50), (170, .070, 30)):
                j = m @ tr(0, .036, 0) @ rot(y=ang + 90) @ rot(x=-90 + lean)
                add(k.crystal(ln, .019, 5, 0, 0), PLAIN, upper, j, color=k.fade("6F86DA", "F2F6FF", 0, ln), flat=True)
            add(vm.torus(.050, .0065, 16, 4), CRES, upper, m @ tr(0, .052, 0), ao=False)


# ------------------------------------------------------------------ sun and moon

def orbs(b):
    sun, moon = b.bone("_sun"), b.bone("_moon")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, sun, at="_sun", local=local, **kw)
    add(vm.ellipsoid(.116, .116, .116, 16, 11), "var:_sun_mat", ao=False)
    add(vm.torus(.134, .0095, 32, 5), METAL, rot(x=90), color=flat(GOLD_DK))
    for i in range(16):
        m = rot(z=-22.5 * i) @ tr(0, .140, 0)
        if i % 2 == 0:
            add(k.shard([(-.026, 0, 0), (.026, 0, 0), (0, .004, .015), (0, .004, -.015), (0, .150, 0)], 0), RAY, m, ao=False, flat=True)
        else:  # a flame, curling the way it turns
            pts = [(0, 0, 0), (.010, .024, 0), (.004, .050, 0), (-.012, .074, 0), (-.010, .098, 0)]
            add(vm.tube(pts, .01, 5, [.016, .015, .011, .007, .001]), RAY, m, ao=False)
    # Its armillary ring, the year marked round it.
    r = rot(x=22, z=24)
    add(k.sweep([(math.cos(2 * math.pi * i / 36) * .222, 0, math.sin(2 * math.pi * i / 36) * .222) for i in range(36)], (0, 1, 0),
                [(.012, -.004), (.012, .004), (-.012, .004), (-.012, -.004)], close=True), METAL, r, color=flat("DDAE5C"), flat=True)

    def add(bm, role, local=None, **kw):  # noqa: F811
        b.add(bm, role, moon, at="_moon", local=local, **kw)
    # A full, round crescent, its back to the night, and the dark of the moon in its arms.
    pts, secs = [], []
    for i in range(23):
        t = i / 22
        a = math.radians(lerp(-128, 128, t))
        w = max(.02, math.sin(math.pi * t) ** .8)
        rr = .160 - .046 * w
        pts.append((rr * math.cos(a) - .006, rr * math.sin(a), 0))
        secs.append([(y * .046 * w, x * .048 * w) for x, y in k.ring_pts(1, 1, 8)])
    add(k.sweep(pts, (0, 0, 1), secs), "var:_moon_mat", ao=False)
    add(vm.ellipsoid(.108, .108, .052, 16, 8), PLAIN, tr(-.016, 0, 0), color=flat("39427F"))
    for x, y, r in ((-.050, .034, .024), (.004, -.040, .018), (-.056, -.036, .013), (.010, .038, .012)):
        z = .052 * math.sqrt(max(0, 1 - ((x + .0) / .108) ** 2 - (y / .108) ** 2))
        for sg in (-1, 1):
            add(vm.torus(r, .0045, 10, 4), PLAIN, tr(x - .016, y, sg * z) @ rot(x=90), color=flat("6573BD"))
    o = rot(x=74, z=-20)
    add(vm.torus(.212, .0075, 36, 5), "tint", o, ao=False)
    for i, r in enumerate((.024, .017, .012)):
        a = math.radians(20 + 118 * i)
        add(vm.ellipsoid(r, r, r, 8, 6), METAL, o @ tr(.212 * math.cos(a), 0, .212 * math.sin(a)), color=flat(SILVER))


def build(b: vm.Build):
    body(b)
    robe(b)
    legs(b)
    arms(b)
    dial(b)
    veil(b)
    head(b)
    orbs(b)
