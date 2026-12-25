"""Plague Doctor (Deep Space): Zerus.

The same lean pilot under a wide hat and a bone beak. Shroud Form keeps the
waxed coat closed over him down to the floor, with a shoulder cape, green lamps
and a walking cane. Condensed Form throws the coat open: a rust lining, a brass
boiler where the vest was, a red-hot beak and a surgeon's blade on each arm.
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers.zerus import BODY

WAX, WAX_LIT, HEM = "3A3E4B", "59606F", "5C6644"
MOSS, RUST = "5C6B3A", "B4572A"
LEATHER, BRASS, BRASS_D = "5A3C26", "C99B4Em", "8A6630m"
BONE, BONE_D = "E4D6B0", "8F7A56"
LAMP, EMBER, HONEY = "glow:A6FF5C", "glow:FF9A2E", "glow:FFC94A"
STEEL = "C6CED6m"


def cloth(*stops):
    """Paint by height: (y, hex) from the top down."""
    ys = [-y for y, _ in stops]
    cs = np.array([k.srgb(c) for _, c in stops])
    return lambda co: tuple(float(np.interp(-co.y, ys, cs[:, i])) for i in range(3))


def coat_grid(a0, a1, n, rows, folds=9, depth=.0, seed=0.0):
    """A coat between two angles (degrees from the front): `rows` are
    (y, rx, rz[, cz]) from the shoulders down; folds deepen toward the hem."""
    g = []
    for i in range(n + 1):
        a = math.radians(lerp(a0, a1, i / n))
        col = []
        for j, r in enumerate(rows):
            t = j / (len(rows) - 1)
            f = 1 + depth * t ** 1.4 * math.sin(folds * a + seed)
            cz = r[3] if len(r) > 3 else 0.0
            col.append((math.sin(a) * r[1] * f, r[0] + (.014 * math.sin(folds * a + seed + 1.0) if t == 1 else 0), math.cos(a) * r[2] * f + cz))
        g.append(col)
    return g


def head(s):
    """A sealed leather hood, round brass goggles and the long beak."""
    p = s.on("head")
    b = s.b
    h = b.bone("head")
    b.add(vm.cylinder(.060, .056, .12, 12), "rgb:17131C", h, at="head", local=tr(0, -.20, -.008))
    hood = vm.loft([(-.150, .084, .086, 2.1, 0, -.012), (-.10, .108, .110, 2.1, 0, -.010), (-.04, .122, .126, 2.1, 0, -.010), (.03, .128, .132, 2.1, 0, -.012),
                    (.085, .116, .120, 2.1, 0, -.014), (.125, .080, .086, 2.0, 0, -.016)], 24, cap0=.3, cap1=.4)
    p.add(hood, cloth((.12, "3A2C22"), (-.02, "4A3626"), (-.15, "2C211A")))
    # Seams over the hood, so it reads as stitched hide.
    for x in (-.052, .052):
        p.add(vm.tube([(x * 1.25, .128 * math.cos(a) - .004, -.146 * math.sin(a) * .93 - .010) for a in [math.radians(d) for d in (20, 45, 70, 95, 120, 145)]], .0045, 4), "1D1511")
    # The beak: a ridge, two cheeks and a hook, painted as old bone.
    path, sec = [], []
    n = 13
    for i in range(n):
        t = i / (n - 1)
        z = .080 + .435 * math.sin(t * 1.30) / math.sin(1.30)
        y = -.010 + .030 * t - .235 * t ** 2.4
        w = lerp(.078, .0055, t ** .82)
        h_ = lerp(.082, .006, t ** .90)
        path.append((0, y, z))
        sec.append([(0, h_ * 1.06), (w * .50, h_ * .72), (w * .94, h_ * .12), (w * .86, -h_ * .36), (w * .42, -h_ * .78), (0, -h_ * .86), (-w * .42, -h_ * .78), (-w * .86, -h_ * .36),
                    (-w * .94, h_ * .12), (-w * .50, h_ * .72)])

    def bone(co):
        t = smoothstep(.10, .50, co.z)
        c = k.srgb(BONE) * (1 - t ** 2) + k.srgb(BONE_D) * t ** 2
        grain = .05 * math.sin(co.z * 95 + co.y * 40) + .03 * math.sin(co.x * 120)
        return tuple(np.clip(c * (1 + grain), 0, 1))
    beak = k.sweep(path, (1, 0, 0), sec)
    p.add(beak, bone)
    # The line of the mouth, stitches, nostrils and a brass collar at the root.
    for q in (-1, 1):
        mouth = []
        for i in range(1, n - 1):
            w, hh = sec[i][2][0], sec[i][2][1]
            mouth.append((q * w * 1.005, path[i][1] - hh * 2.2 - .004, path[i][2]))
        p.add(vm.tube(mouth, .0042, 4), "4A3826")
        for i in (2, 3, 4, 5, 6, 7):
            w = sec[i][2][0]
            p.add(k.bar(.007, .026 - .002 * i, .006), "2A1D14n", tr(q * w * .985, path[i][1] - .002 * i, path[i][2]) @ rot(x=14))
        nose = tr(q * sec[6][1][0] * 1.32, path[6][1] + sec[6][1][1] * .74, path[6][2]) @ rot(y=8 * q) @ rot(z=-38 * q)
        p.add(vm.ellipsoid(.006, .010, .026, 8, 5), "1C140Fn", nose)
    p.add(k.sweep([(math.cos(a) * .083, math.sin(a) * .079 - .008, .092 + .012 * abs(math.cos(a))) for a in [2 * math.pi * i / 16 for i in range(16)]], (0, 0, 1), k.ring_pts(.013, .009, 6), close=True), BRASS)
    for i in range(6):
        a = 2 * math.pi * (i + .5) / 6
        p.add(vm.ellipsoid(.0075, .0075, .006, 5, 3), BRASS_D, tr(math.cos(a) * .090, math.sin(a) * .086 - .008, .106))
    # Straps from the mask round the hood.
    for y, tilt in ((-.055, -.012), (.078, .012)):
        p.add(k.sweep([(math.sin(a) * .132, y + tilt * math.cos(a), math.cos(a) * .134 - .011) for a in [math.radians(28 + 304 * i / 18) for i in range(19)]], (0, 1, 0), k.ring_pts(.014, .006, 6)), LEATHER)
    # Goggles: deep brass cups; the lamps behind the glass follow the form.
    for q in (-1, 1):
        g = tr(.076 * q, .044, .100) @ rot(y=34 * q) @ rot(x=84)
        p.add(vm.lathe([(.034, -.018), (.054, -.016), (.057, .006), (.050, .026), (.041, .027), (.038, .012)], 14, False, False), BRASS, g)
        p.add(vm.lathe([(.0585, -.004), (.0615, .002), (.0585, .008)], 14, False, False), BRASS_D, g)
        for i in range(6):
            p.add(k.bar(.008, .012, .008), BRASS_D, g @ rot(y=60 * i) @ tr(0, .002, .060))
        for node, lamp in (("_s_roots[2]", LAMP), ("_c_roots[2]", EMBER)):
            s.on(node).add(vm.ellipsoid(.042, .018, .042, 14, 6), lamp, g @ tr(0, .014, 0))
    # Condensed: the bone glows from inside, along the mouth, the ridge and the tip.
    c = s.on("_c_roots[2]")
    for q in (-1, 1):
        c.add(vm.tube([(q * sec[i][2][0] * 1.02, path[i][1] - sec[i][2][1] * 2.2 - .004, path[i][2]) for i in range(1, n - 1)], .009, 5), EMBER)
        for i, ln in ((3, .040), (5, .034), (7, .026), (9, .016)):
            w = sec[i][1][0]
            c.add(vm.tube([(q * w * .55, path[i][1] + sec[i][1][1] * 1.22, path[i][2] - .01), (q * w * 1.38, path[i][1] + sec[i][1][1] * .72, path[i][2] + .004), (q * w * 1.92, path[i][1] + sec[i][1][1] * .1, path[i][2] - .006)], .0055, 5, [.002, .0060, .002]), EMBER)
    c.add(vm.tube([(0, path[i][1] + sec[i][0][1] * 1.02, path[i][2]) for i in range(5, n)] + [(0, path[-1][1] - .008, path[-1][2] + .004)], .008, 5), EMBER)


def hat(s):
    p = s.on("_hat", like="head")
    m = tr(0, .128, -.022) @ rot(x=-7) @ rot(z=-3)

    def brim(co):
        a = math.atan2(co.x, co.z)
        r = math.hypot(co.x, co.z)
        lift = .028 * math.cos(2 * a) + .010 * math.sin(3 * a + .6)
        t = smoothstep(.13, .36, r)
        return Vector((co.x, co.y - (.020 - lift) * t, co.z))
    disc = vm.deform(vm.loft([(-.006, .352, .336, 2.0), (.000, .360, .344, 2.0), (.008, .356, .340, 2.0), (.013, .300, .286, 2.0), (.017, .215, .206, 2.0), (.024, .160, .156, 2.0)], 32, cap0=0, cap1=None), brim)
    p.add(disc, lambda co: tuple(k.srgb("22232B") * (1 - smoothstep(.31, .36, math.hypot(co.x, co.z)) * .0) + .10 * smoothstep(.325, .355, math.hypot(co.x, co.z))), m)
    crown = [(.140, .010), (.146, .020), (.142, .070), (.134, .130), (.128, .176), (.120, .190), (.100, .196), (.078, .188), (.040, .184), (0.0, .184)]
    from skinkit import turned
    p.add(turned(crown, 24), cloth((.19, "30323C"), (.10, "24252D"), (.01, "1B1C22")), m)
    p.add(vm.band(.020, .062, .151, .151, 2.0, .012, 20), LEATHER, m)
    # The team's own cord round the crown shows from the game camera.
    p.add(vm.torus(.1475, .0085, 24, 5), "team", m @ tr(0, .073, 0))
    p.add(k.block(.052, .048, .014, .004), BRASS, m @ tr(0, .041, .152), flat=True)
    p.add(k.block(.030, .026, .018, .003), "2A1D14n", m @ tr(0, .041, .154), flat=True)
    # A crow's feather tucked in the band.
    q = m @ tr(-.150, .045, -.010) @ rot(z=38) @ rot(x=-22) @ rot(y=62)
    ln = .27
    out = [(0, 0), (.012, .03), (.030, .09), (.032, .15), (.020, .205), (.004, ln), (-.014, .20), (-.022, .13), (-.017, .06)]
    p.add(k.plate(out, .006, .002), lambda co: tuple(k.srgb("16171F") + smoothstep(.10, .235, co.y) * (k.srgb("4B5A86") - k.srgb("16171F")) * .8), q, flat=True)
    p.add(vm.tube([(0, -.03, 0), (.002, .10, .002), (.003, ln - .01, .001)], .0035, 4), "8D8672", q)


def flask(liquid):
    """[(shape, color)] of a round corked bottle hanging from its neck at 0."""
    return [(vm.lathe([(.012, -.028), (.013, -.050), (.032, -.064), (.041, -.086), (.040, -.108), (.028, -.126), (.008, -.131)], 10), liquid),
            (vm.lathe([(.0165, -.034), (.0165, -.002), (.0210, .001), (.0210, .008)], 8), "D9E6DA"),
            (vm.lathe([(.0135, .008), (.0150, .032)], 7), "A8794A"),
            (vm.torus(.0420, .0045, 9, 4), BRASS), ]


def bottles(s, node, like, spots, lights):
    p = s.on(node, like=like)
    for (x, y, z, yaw), light in zip(spots, lights):
        m = tr(x, y, z) @ rot(y=yaw)
        for i, (bm, c) in enumerate(flask(light)):
            p.add(bm, c, m @ (tr(0, -.093, 0) if i == 3 else tr()))
        for a in (0, 120, 240):
            p.add(vm.tube([(.018, -.030, 0), (.036, -.062, 0), (.0435, -.092, 0)], .0035, 4), BRASS, m @ rot(y=a + 45))
        p.add(vm.torus(.019, .0045, 8, 4), LEATHER, m @ tr(0, -.022, 0))
        p.add(k.block(.020, .058, .008, .002), LEATHER, m @ tr(0, .010, -.022), flat=True)


def shroud(s):
    """Shroud Form: the coat closed to the floor, a cape over the shoulders."""
    b = s.b
    top, coat = b.bone("_s_roots[1]"), b.bone("_coat")
    legs = {1: b.bone("_s_roots[5]"), -1: b.bone("_s_roots[6]")}

    def hang(co):
        """The torso above the belt; below it the back blows with the coat's own
        pivot and each front panel gives to its knee."""
        t = smoothstep(.16, -.62, co.y)
        if t <= 0:
            return {top: 1.0}
        back = smoothstep(.10, -.14, co.z)
        side = smoothstep(-.10, .10, co.x)
        out = {top: 1 - t * (.62 * back + .80 * (1 - back)), coat: t * .62 * back}
        out[legs[1]] = t * .80 * (1 - back) * side
        out[legs[-1]] = t * .80 * (1 - back) * (1 - side)
        return out

    rows = [(.700, .120, .100), (.655, .172, .122), (.560, .196, .136), (.430, .188, .140), (.300, .178, .136), (.215, .176, .136), (.130, .190, .150), (.00, .222, .182, -.004), (-.16, .250, .212, -.010),
            (-.34, .276, .240, -.018), (-.52, .300, .264, -.026), (-.68, .320, .284, -.032), (-.80, .334, .298, -.036)]
    grid = coat_grid(4, 356, 36, rows, 9, .055)
    shell, _ = k.shell(grid, .012)
    _, lining = k.shell([c[7:] for c in grid[::3]], .014)
    paint = cloth((.70, WAX_LIT), (.40, WAX), (-.30, "363A44"), (-.62, "474D45"), (-.80, HEM))
    b.add(shell, "rgb:FFFFFF+metal+ink", hang, at="torso", color=paint)
    b.add(lining, "rgb:FFFFFF", hang, at="torso", color=cloth((.70, "2A3020"), (-.80, MOSS)))
    # The front flap, buttoned over to his left, with lit buttons.
    flap = []
    for i in range(7):
        col = []
        for r in rows[1:]:
            a = math.radians(lerp(-9, 25, i / 6))
            cz = r[3] if len(r) > 3 else 0.0
            col.append((math.sin(a) * (r[1] + .012), r[0], math.cos(a) * (r[2] + .012) + cz))
        flap.append(col)
    out, back = k.shell(flap, .010)
    b.add(vm.merge(out, back), "rgb:FFFFFF+metal+ink", hang, at="torso", color=paint)
    sk = k.Skin([(r[0], r[1] + .022, r[2] + .022) for r in rows], 2.0)
    for i, y in enumerate((.575, .465, .355, .085, -.045)):
        for deg in (17, -13):
            p, n = sk.around(deg, y, .004)
            m = k.place(p, n) @ rot(x=90)
            b.add(vm.cylinder(.019, .016, .010, 12, .003), "rgb:FFFFFF+metal", top, at="torso", local=m, color=lambda co: k.srgb("C99B4E"))
            b.add(vm.ellipsoid(.0115, .007, .0115, 10, 4), LAMP, top, at="torso", local=m @ tr(0, .010, 0), ao=False)
    # Belt over the coat: the team's light, a big buckle, three bottles.
    b.add(vm.band(.190, .252, .196, .156, 2.0, .020, 22), "rgb:FFFFFF+ink", top, at="torso", color=lambda co: k.srgb(LEATHER))
    b.add(vm.band(.209, .233, .201, .161, 2.0, .012, 22), "team", top, at="torso", ao=False)
    b.add(k.block(.082, .084, .018, .005), "rgb:FFFFFF+metal+ink", top, at="torso", local=tr(0, .221, .160), color=lambda co: k.srgb("C99B4E"), flat=True)
    b.add(k.block(.046, .048, .022, .004), "rgb:FFFFFF", top, at="torso", local=tr(0, .221, .162), color=lambda co: k.srgb("2A1D14"), flat=True)
    bottles(s, "_bottles", "_s_roots[1]", ((-.112, .172, .178, -30), (.070, .172, .200, 16), (.158, .172, .148, 50)), (LAMP, HONEY, LAMP))
    # The hem's light, all the way round, for the back and the game camera.
    hem = k.Skin([(r[0], r[1] * 1.005 + .004, r[2] * 1.005 + .004) for r in rows], 2.0)
    pts, nrm = [], []
    for i in range(49):
        a = math.radians(lerp(34, 326, i / 48))
        f = 1 + .055 * (10.6 / 12) ** 1.4 * math.sin(9 * a)
        r = [lerp(rows[10][q], rows[11][q], .6) for q in range(4)]
        pts.append((math.sin(a) * (r[1] * f + .006), r[0], math.cos(a) * (r[2] * f + .006) + r[3]))
        nrm.append((math.sin(a), 0, math.cos(a)))
    b.add(vm.ribbon(pts, nrm, .024, .008), "team", hang, at="torso", ao=False)

    # The cape: scalloped, its sides lifting with the arms.
    arms = {1: b.bone("_s_roots[3]"), -1: b.bone("_s_roots[4]")}

    def drape(co):
        w = .55 * smoothstep(.12, .30, abs(co.x)) * smoothstep(.66, .46, co.y)
        return {top: 1 - w, arms[1 if co.x > 0 else -1]: w}
    g, trim = [], []
    for i in range(37):
        a = math.radians(lerp(3, 357, i / 36))
        sc = abs(math.sin(a * 6))
        col = []
        for t, r, y in ((0, .118, .738), (.12, .160, .728), (.30, .226, .690), (.52, .284, .612), (.76, .316, .510), (1, .336, .405)):
            f = 1 + .030 * t * math.cos(a * 12)
            drop = -.030 * (sc - .6) * t ** 3
            col.append((math.sin(a) * r * 1.10 * f, y + drop, math.cos(a) * r * .84 * f - .006))
        g.append(col)
        trim.append(col[-1])
    out, _ = k.shell(g, .012)
    _, back = k.shell([c[2:] for c in g[::2]], .014)
    b.add(out, "rgb:FFFFFF+metal+ink", drape, at="torso", color=cloth((.735, "646B7B"), (.60, "444A58"), (.41, "333743")))
    b.add(back, "rgb:FFFFFF", drape, at="torso", color=cloth((.735, "2A3020"), (.40, MOSS)))
    b.add(vm.tube([(x * 1.008, y, z * 1.008) for x, y, z in trim], .0085, 5), "rgb:FFFFFF+metal", drape, at="torso", color=lambda co: k.srgb("8D7B4C"))
    # High collar and the clasp.
    g = []
    for i in range(19):
        a = math.radians(lerp(64, 296, i / 18))
        bk = (1 - math.cos(a)) / 2
        g.append([(math.sin(a) * r * 1.08, y, math.cos(a) * r - .008) for r, y in ((.116, .690), (.128, .745), (.148, .795 + .035 * bk), (.168, .822 + .055 * bk))])
    out, back = k.shell(g, .010)
    b.add(out, "rgb:FFFFFF+metal+ink", top, at="torso", color=cloth((.88, "4C5160"), (.69, WAX)))
    b.add(back, "rgb:FFFFFF", top, at="torso", color=lambda co: k.srgb(MOSS))
    m = tr(0, .652, .172) @ rot(x=58)
    b.add(vm.cylinder(.036, .030, .012, 16, .004), "rgb:FFFFFF+metal", top, at="torso", local=m, color=lambda co: k.srgb("C99B4E"))
    b.add(vm.ellipsoid(.021, .010, .021, 12, 5), LAMP, top, at="torso", local=m @ tr(0, .010, 0), ao=False)


def arms(s):
    """Bell cuffs over the sleeves and fists that close on what they hold."""
    b = s.b
    for name, root, cond, side in (("arm_l", "_s_roots[3]", "_c_roots[3]", 1), ("arm_r", "_s_roots[4]", "_c_roots[4]", -1)):
        g, t = [], b.bone(root)
        for i in range(15):
            a = 2 * math.pi * i / 14
            g.append([(math.sin(a) * r, y, math.cos(a) * r - .02 * q) for q, r, y in ((0, .068, -.09), (.2, .072, -.22), (.5, .080, -.33), (.8, .096, -.42), (1, .108, -.475))])
        out, back = k.shell(g, .008)
        b.add(out, "rgb:FFFFFF+metal+ink", t, at=root, color=cloth((-.09, WAX_LIT), (-.30, WAX), (-.47, "343842")))
        b.add(back, "rgb:FFFFFF", t, at=root, color=lambda co: k.srgb(MOSS))
        b.add(vm.torus(.106, .0095, 14, 5), "rgb:FFFFFF+metal", t, at=root, local=tr(0, -.470, -.019), color=lambda co: k.srgb("8D7B4C"))
        s.on(name).add(k.fist(-side, .017), LEATHER, tr(-.004 * side, -.622, .004) @ rot(x=0))
    # The cane: a brass crow's head for a handle, a lamp under it, a long shaft.
    p = s.on("_cane", like="_s_roots[4]")
    m = tr(.004, -.622, .004)
    p.add(vm.tube([(0, .002, -.072), (0, .004, -.02), (0, .002, .040), (0, -.004, .066)], .015, 8, [.012, .016, .016, .017]), BRASS, m)
    p.add(vm.ellipsoid(.021, .023, .028, 10, 7), BRASS, m @ tr(0, .002, .082))
    p.add(vm.loft([(0, .012, .010, 2), (.030, .007, .007, 2), (.056, .002, .002, 2)], 8, cap0=0, cap1=0), BRASS_D, m @ tr(0, -.002, .102) @ rot(x=112))
    for q in (-1, 1):
        p.add(vm.ellipsoid(.006, .006, .006, 6, 4), LAMP, m @ tr(.019 * q, .009, .088))
    p.add(vm.cylinder(.020, .017, .030, 12, .004), BRASS, m @ tr(0, -.052, .062))
    p.add(vm.lathe([(.016, -.112), (.023, -.096), (.023, -.070), (.016, -.054)], 10), LAMP, m @ tr(0, 0, .062))
    for i in range(4):
        p.add(k.bar(.005, .062, .005), BRASS_D, m @ tr(0, -.083, .062) @ rot(y=90 * i + 45) @ tr(0, 0, .024))
    p.add(vm.cylinder(.017, .020, .018, 12, .004), BRASS, m @ tr(0, -.128, .062))
    p.add(vm.tube([(0, -.125, .062), (0, -.42, .062), (0, -.72, .062)], .013, 8, [.015, .013, .0105]), "5C2F1C", m)
    for y in (-.30, -.52):
        p.add(vm.cylinder(.0165, .0165, .014, 10, .003), BRASS, m @ tr(0, y, .062))
    p.add(vm.cylinder(.009, .013, .040, 10, .003), BRASS, m @ tr(0, -.755, .062))


def condensed(s):
    """Condensed Form: the coat thrown open on a brass boiler."""
    b = s.b
    T = "_c_roots[1]"
    top, hips = b.bone(T), b.bone("_c_roots[0]")
    tails = {1: b.bone("_tail_l"), -1: b.bone("_tail_r")}
    # Two long tails, split up the back and torn, flaring off the hips.
    for q in (-1, 1):
        def hang(co, tail=tails[q]):
            t = smoothstep(.20, -.02, co.y)
            u = smoothstep(.10, -.34, co.y)
            return {top: 1 - t, hips: t * (1 - u), tail: t * u}
        g = []
        for i in range(13):
            u = i / 12
            a = math.radians(lerp(52, 172, u)) * q
            tip = .20 * math.sin(u * math.pi * 1.0) + .06 * abs(math.sin(u * 9.4)) - .30 * (1 - u) ** 2
            col = []
            for t, r, y in ((0, .176, .660), (.10, .196, .560), (.24, .186, .420), (.38, .172, .290), (.48, .176, .200), (.60, .212, .060), (.74, .262, -.110), (.88, .318, -.290), (1, .372, -.470 - tip)):
                wide = 1 + .05 * t * math.sin(a * 8)
                out_ = max(0, t - .48) * .30 * (1 - u)
                col.append((math.sin(a) * r * wide * 1.06 + q * out_, y, math.cos(a) * r * .86 * wide - .10 * max(0, t - .48)))
            g.append(col)
        out, back = k.shell(g, .012)
        b.add(out, "rgb:FFFFFF+metal+ink", hang, at=T, color=cloth((.66, WAX_LIT), (.30, WAX), (-.40, "3B3E49"), (-.70, HEM)))
        b.add(back, "rgb:FFFFFF+ink", hang, at=T, color=cloth((.66, "8A3F1E"), (.0, RUST), (-.70, "C4692E")))
        edge = [c for c in g[0]]
        b.add(vm.tube([(x, y, z) for x, y, z in edge], .010, 5), "rgb:FFFFFF+metal", hang, at=T, color=lambda co: k.srgb("C99B4E"))
        # Team light along the tail, on the outside.
        pts, nrm = [], []
        for i in range(3, 13):
            x, y, z = [lerp(g[i][7][d], g[i][8][d], .30) for d in range(3)]
            a = math.radians(lerp(52, 172, i / 12)) * q
            pts.append((x + math.sin(a) * .010, y, z + math.cos(a) * .010))
            nrm.append((math.sin(a), .1, math.cos(a)))
        b.add(vm.ribbon(pts, nrm, .030, .008), "team", hang, at=T, ao=False)
        # A tall pointed lapel folded back over the shoulder.
        pen = s.on(T)
        lap = k.shard([(.050 * q, .640, .118), (.118 * q, .700, .098), (.150 * q, .870, .010), (.205 * q, .745, .030), (.176 * q, .560, .110), (.080 * q, .420, .140), (.066 * q, .420, .128), (.150 * q, .840, -.010), (.170 * q, .560, .094)], .005)
        pen.add(lap, lambda co: tuple(k.srgb(RUST) * (1 - smoothstep(.70, .87, co.y)) + k.srgb("D8813A") * smoothstep(.70, .87, co.y)), flat=True)
    # A stand-up collar behind the head.
    g = []
    for i in range(17):
        a = math.radians(lerp(78, 282, i / 16))
        bk = (1 - math.cos(a)) / 2
        g.append([(math.sin(a) * r * 1.12, y, math.cos(a) * r - .010) for r, y in ((.120, .680), (.140, .750), (.172, .820 + .04 * bk), (.205, .850 + .085 * bk))])
    out, back = k.shell(g, .010)
    b.add(out, "rgb:FFFFFF+metal+ink", top, at=T, color=cloth((.93, "4C5160"), (.68, WAX)))
    b.add(back, "rgb:FFFFFF", top, at=T, color=cloth((.93, "C4692E"), (.68, RUST)))
    # The boiler on his chest: a gauge, brass ribs that fly off, lit pipes.
    pen = s.on(T)

    def plate(i, bm, color, m=tr(), flat=False):
        n = "_plates[%d]" % i
        s.on(n).add(bm, color, b.mat(n).inverted() @ b.mat(T) @ m, flat=flat)
    d = tr(0, .455, .128) @ rot(x=90)
    pen.add(vm.lathe([(.076, -.030), (.080, .000), (.074, .018), (.060, .022), (.056, .010)], 22, False, False), BRASS, d)
    pen.add(vm.ellipsoid(.058, .022, .058, 18, 7), EMBER, d @ tr(0, .004, 0))
    for i in range(8):
        pen.add(k.bar(.007, .006, .017), "2A1D14n", d @ rot(y=45 * i) @ tr(0, .019, .050))
    pen.add(k.shard([(-.006, 0, .003), (.006, 0, .003), (0, .046, .002), (0, 0, .008), (0, -.014, .003)], 0), "2A1D14n", tr(0, .455, .150) @ rot(z=-38), flat=True)
    for i, q in ((0, 1), (1, -1)):
        for y0, y1, w in ((.600, .560, .150), (.375, .345, .150), (.310, .285, .138)):
            plate(i, vm.tube([(.040 * q, y1, .134), (.100 * q, y0 - .008, .122), (w * q, y0, .070), ((w + .018) * q, y0 + .006, .010)], .0125, 5, [.010, .0135, .0135, .010]), BRASS)
            plate(i, vm.ellipsoid(.016, .016, .014, 6, 4), BRASS_D, tr(.040 * q, y1, .136))
        pen.add(vm.tube([(.060 * q, .520, .118), (.105 * q, .490, .112), (.118 * q, .420, .102), (.085 * q, .330, .112), (.030 * q, .300, .118)], .010, 5), EMBER)
    plate(2, vm.lathe([(.020, -.045), (.030, -.038), (.030, .038), (.020, .045)], 12), HONEY, tr(0, .318, .132) @ rot(z=90))
    for q in (-1, 1):
        plate(2, vm.cylinder(.034, .034, .016, 12, .004), BRASS, tr(.052 * q + .008, .318, .132) @ rot(z=90))
    # Twin copper tanks on his back, their seams lit.
    for q in (-1, 1):
        m = tr(.062 * q, .395, -.176)
        plate(3, vm.lathe([(.020, -.022), (.044, -.004), (.050, .030), (.050, .170), (.044, .206), (.016, .222)], 11), "B0623Am", m)
        for y in (.045, .100, .155):
            plate(3, vm.torus(.0490, .0060, 11, 4), EMBER, m @ tr(0, y, 0))
        plate(3, vm.tube([(0, .215, 0), (.010 * q, .262, .010), (.030 * q, .280, .070), (.040 * q, .262, .130)], .010, 6), BRASS, m)
    # Bracers and the long surgeon's blades.
    for i, root, q, bl in ((8, "_c_roots[3]", 1, "_blade_l"), (10, "_c_roots[4]", -1, "_blade_r")):
        n = "_plates[%d]" % i
        m = b.mat(n).inverted() @ b.mat(root)
        s.on(n).add(vm.band(-.480, -.330, .070, .070, 2.1, .014, 14), LEATHER, m)
        for y in (-.345, -.465):
            s.on(n).add(vm.band(y - .010, y + .010, .076, .076, 2.1, .010, 14), BRASS, m)
        s.on(n).add(k.block(.030, .130, .055, .006), BRASS_D, m @ tr(.076 * q, -.405, 0), flat=True)
        e = s.on(bl)
        leaf = [(.030, .110), (.040, -.080), (.044, -.300), (.030, -.470), (-.010, -.590), (-.062, -.668), (-.052, -.520), (-.036, -.330), (-.030, -.080), (-.026, .110)]
        at = tr(.034 * q, 0, 0) @ rot(y=-90)
        e.add(vm.slab(leaf[::-1], .016, .006, 1), STEEL, at, flat=True)
        e.add(vm.tube([(.034 * q, y, z) for z, y in ((-.030, -.070), (-.037, -.330), (-.053, -.520), (-.063, -.664))], .0085, 5, [.004, .008, .008, .003]), EMBER)
        e.add(k.block(.030, .070, .095, .006), BRASS, tr(.034 * q, .060, .002), flat=True)
        for y in (-.02, -.10, -.18):
            e.add(k.bar(.019, .010, .034), "2A1D14n", tr(.034 * q, y, .008))
    bottles(s, T, T, ((-.150, .160, .118, -48), (.128, .160, .142, 36)), (EMBER, HONEY))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["head", "shroud", "condensed", "scarf", 100, 107] + list(range(5, 57)) + [58, 59, 60, 61, *range(70, 77), *range(86, 93)] + list(range(109, 112)))
    b.add(vm.band(.195, .232, .156, .108, 2.5, .018, 26), "team", vm.split(b.bone("torso"), b.bone("hips"), .11, .14), at="torso", ao=False)
    b.add(vm.band(.180, .247, .152, .104, 2.5, .018, 26), "rgb:FFFFFF+ink", vm.split(b.bone("torso"), b.bone("hips"), .11, .14), at="torso", color=lambda co: k.srgb(LEATHER))
    head(s)
    hat(s)
    shroud(s)
    arms(s)
    condensed(s)
