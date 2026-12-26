"""Strafe, Marksman / Fighter (Drifters): the bounty hunter with twin SMGs.

Made by Opus 5.6 (Dec 2026): a lean pilot in a mauve pressure suit under a
cropped ochre bomber jacket with a shearling collar. A sealed racing helmet: a
graphite shell with twin stripes, an orange bandana knotted at the back, and an
amber visor with one dark window per gun, where the model's own ammo digits
sit. Four spare mags across the chest, a magnetic rig on each thigh, a steel
skid plate on the leg she slides on, bounty chits on the belt. The two bone
SMGs differ by color: orange for the Right gun, pale cyan for the Left, whose
frame carries her tally.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT, SUIT_S = "hull+ink", "hull"
DARK, DARK_S = "trim+ink", "trim"
PAINT, PAINT_I = "rgb:FFFFFF", "rgb:FFFFFF+ink"  # colored per vertex
STEEL = "rgb:A7A9AE+metal"
STRIPE, HEAT, VISOR = "var:_stripe_mat", "var:_heat_mat", "var:_visor_mat"
OCHRE, OCHRE_D, CREAM, BONE = "B47F1E", "7C5412", "EFE2C6", "D5CDBD"
ORANGE, CYAN, BLACK = "EA7F2A", "A6DDE8", "121016"

BODY = k.Skin([(.680, .076, .072), (.645, .122, .094), (.590, .160, .112), (.500, .166, .120), (.400, .146, .112), (.300, .128, .099),
               (.215, .128, .098), (.120, .143, .108), (.020, .154, .114)], 2.4)
JACKET = k.Skin([(.672, .092, .086), (.645, .134, .108), (.590, .178, .130), (.500, .187, .142), (.440, .182, .140), (.400, .170, .132), (.372, .160, .125)], 2.5)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


# ------------------------------------------------------------------ head

C = np.array((0.0, .005, -.005))
GLASS = k.Skin([(.110, .132, .124), (.060, .136, .131), (.020, .137, .1325), (-.020, .133, .1325), (-.060, .126, .130)], 4.4)


def helmet(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .024, -.022), (.146, .148, .152))
    d = k.su(d, k.ell(q, (0, .050, -.075), (.112, .098, .112)), .05)  # swept back
    d = k.su(d, k.cap(q, (0, -.072, .062), (.052, -.062, .030), .068, .066), .045)  # jaw
    return k.su(d, k.cap(q, (0, -.086, .108), (.030, -.080, .096), .036, .034), .030)  # chin


def on_dir(d, lift=0.0):
    d = np.array(d, float)
    d /= np.linalg.norm(d)
    t = .35
    for _ in range(110):
        t -= np.clip(helmet(np.array([C + d * t]))[0], -.01, .03) * .7
    return Vector(C + d * (t + lift)), Vector(d)


def on(yaw, pitch, lift=0.0):
    a, e = math.radians(yaw), math.radians(pitch)
    return on_dir((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)), lift)


def glass(yaw, v, lift=0.0):
    """A point on the visor: v 0 at its low edge, 1 at its brow."""
    a = min(1.0, abs(yaw) / 78)
    return GLASS.around(yaw, lerp(lerp(-.042, .004, a ** 1.5), lerp(.072, .078, math.sin(a * 2.6)), v), lift)[0]


def band_pitch(yaw):
    """The bandana's low edge: over the brow in front, low at the back."""
    return lerp(33, 10, smoothstep(40, 165, abs(yaw)))


def head(b):
    h, torso = b.bone("head"), b.bone("torso")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=local, **kw)
    neck = [(-.170, .058, .056, 2)]
    for i in range(3):
        neck += [(-.152 + i * .022, .064, .062, 2), (-.141 + i * .022, .056, .054, 2)]
    b.add(vm.loft(neck, 14, cap0=None, cap1=None), DARK_S, vm.split(h, torso, -.130, .06), at="head")
    add(k.sculpt(helmet, C, k.dense_front(16, 14), [-74, -60, -48, -37, -26, -15, -4, 8, 20, 32, 45, 60, 76]), DARK)

    # The visor: one wide sheet of amber glass in a dark frame, flat in front.
    yaws = [-78, -70, -60, -52, -46, -40, -30, -15, 0, 15, 30, 40, 46, 52, 60, 70, 78]
    add(k.shell([[glass(y, j / 4) for j in range(5)] for y in yaws], .010)[0], VISOR, ao=False)
    rim = [glass(y, 0, -.002) for y in yaws] + [glass(78, .5, -.002)] + [glass(y, 1, -.002) for y in reversed(yaws)] + [glass(-78, .5, -.002)]
    add(k.sweep(rim, (0, 1, .1), k.ring_pts(.0115, .0135, 6), close=True), DARK_S)
    # One dark window per gun, behind the ammo digits.
    for s in (-1, 1):
        a = [GLASS.around(s * y, 0, 0)[0].x for y in (14, 38)]
        g = []
        for i in range(6):
            x = s * lerp(.031, .107, i / 5)
            cut = .009 * (i in (0, 5))
            g.append([GLASS.on(x, y, .0022)[0] for y in (-.013 + cut, .020, .053 - cut)])
        add(k.shell(g, .004)[0], PAINT, color=flat(BLACK), ao=False)
        # A tick in each gun's color under its window.
        c = ORANGE if s < 0 else CYAN
        g = [[GLASS.on(s * lerp(.040, .098, i / 3), y, .0026)[0] for y in (-.0265, -.0190)] for i in range(4)]
        add(k.shell(g, .003)[0], PAINT, color=flat(c), ao=False)

    # Two streaks of sky across the glass by her right temple.
    for y0, w in ((-67, 5), (-58, 2)):
        g = [[glass(y0 + w * i + 7 * v, lerp(.14, .88, v), .0025) for v in (0, .5, 1)] for i in (0, 1)]
        add(k.shell(g, .003)[0], PAINT, color=flat("FFF3CF"), ao=False)

    # Chin guard: mauve plates meeting in a hard keel, three slots each side.
    for s in (-1, 1):
        g = []
        for i in range(8):
            t = i / 7
            yaw = lerp(4, 84, t)
            top = lerp(-23, -5, t ** 1.2)
            g.append([on(s * yaw, lerp(top, lerp(-52, -34, t), j / 3), .010)[0] for j in range(4)])
        add(k.shell(g, .014)[0], SUIT_S)
        for i in range(3):
            p, n = on(s * (18 + 10 * i), -33 + 2.4 * i, .011)
            add(k.block(.008, .034, .010, .002), PAINT, k.place(p, n) @ rot(z=-24 * s), color=flat(BLACK), flat=True)
    p, n = on(0, -33, .010)
    add(k.shard(k.slate([(-.016, .024), (-.020, -.004), (0, -.034), (.020, -.004), (.016, .024)], .015, -.006), .003), STEEL, k.place(p, n), flat=True)

    # Twin racing stripes over the crown, off center.
    for x, w, c in ((.052, .030, OCHRE), (.017, .014, CREAM)):
        g = []
        for i in range(13):
            a = math.radians(lerp(38, 168, i / 12))
            g.append([on_dir((x / .15 + e * w / .30, math.sin(a), math.cos(a)), .0035)[0] for e in (-1, 1)])
        add(k.shell(g, .005)[0], PAINT, color=flat(c))
    # Air scoops on the crown's sides.
    for s in (-1, 1):
        p, n = on(s * 112, 47, .004)
        f = k.place(p, n) @ rot(z=62 * s)
        add(k.shard(k.slate([(-.018, -.040), (.018, -.040), (.012, .044), (-.012, .044)], .020, -.008), .004), DARK, f, flat=True)
        add(k.block(.022, .010, .012, .002), PAINT, f @ tr(0, -.032, .010), flat=True, color=flat(BLACK))

    # The bandana, tied round the shell over the brow.
    g = []
    n = 30
    for i in range(n + 1):
        yaw = -180 + 360 * i / n
        lo = band_pitch(yaw)
        g.append([on(yaw, lo + 17 * j / 3, .009 + .004 * math.sin(j * 2.1 + yaw * .09) + (.004 if j in (1, 2) else 0))[0] for j in range(4)])
    add(k.shell(g, .010)[0], PAINT_I, color=lambda co: tuple(k.srgb(ORANGE)))
    # Chevrons on its front.
    for s in (-1, 1):
        for j in range(2):
            y0 = s * (30 + 13 * j)
            q = [on(y0 + s * e, band_pitch(y0) + p, .0175)[0] for e, p in ((-3, 3), (4, 8.5), (-3, 14))]
            add(k.sweep(q, (0, 0, 1), k.chamfered(.009, .008, .002)), PAINT, flat=True, color=flat(CREAM))
    knot(b)

    # Ears: a steel cup on her right, the lit comms piece on her left.
    for s in (-1, 1):
        e = tr(.136 * s, -.004, -.034) @ rot(z=-90 * s)
        add(vm.lathe([(.050, -.012), (.058, -.002), (.056, .014), (.044, .022)], 14), DARK, e)
        add(vm.lathe([(.036, .018), (.034, .028), (.020, .031)], 12), STEEL, e)
        add(k.block(.030, .013, .016, .003), STRIPE if s > 0 else STEEL, e @ tr(0, .031, 0), ao=False, flat=True)
    add(k.block(.026, .070, .034, .007), DARK_S, tr(.158, .028, -.052), flat=True)
    add(k.block(.012, .050, .020, .003), STRIPE, tr(.170, .030, -.052), ao=False, flat=True)
    add(vm.tube([(.158, .05, -.056), (.162, .13, -.080), (.160, .182, -.108)], .006, 5, [.008, .006, .005]), STEEL)
    add(vm.ellipsoid(.0105, .0105, .0105, 8, 6), PAINT, tr(.160, .186, -.110), color=flat(ORANGE))
    # Team lamp on the nape.
    p, n = on(180, -7, .004)
    add(k.block(.092, .036, .022, .006), DARK_S, k.place(p, n), flat=True)
    add(k.block(.072, .019, .014, .004), "team", k.place(p, n) @ tr(0, 0, .010), ao=False, flat=True)


def knot(b):
    """The bandana's knot and its two tails, swinging from it."""
    t = b.bone("_tails")
    add = lambda bm, local=None, c=ORANGE, role=PAINT, **kw: b.add(bm, role, t, at="_tails", local=local, color=flat(c), **kw)
    add(vm.ellipsoid(.027, .024, .022, 10, 7), tr(0, 0, -.012))
    for s, ln, x1, z1 in ((-1, .25, -.150, -.105), (1, .31, -.050, -.165)):
        rows = []
        for i in range(10):
            v = i / 9
            p = Vector((lerp(.006 * s, x1, v ** .9), -ln * v + .018 * math.sin(v * 3), -.018 + z1 * v ** .8 + .016 * math.sin(v * 6.5 + s)))
            w = lerp(.017, .036, smoothstep(0, .45, v))
            a = .5 * math.sin(v * 5 + s) + .25 * s
            d = Vector((math.cos(a), .10 * s, math.sin(a))) * w
            rows.append([p - d, p + d * .02 + Vector((0, 0, .006)), p + d])
        rows[-1][1].y += .030  # a cut end
        for sheet in k.shell(rows, .007):
            b.add(sheet, PAINT, t, at="_tails", color=lambda co, y=-ln * .80: tuple(k.srgb(CREAM if co.y < y else ORANGE)), ao=False)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .13, .16)
    add = lambda bm, role, w=torso, local=None, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    b.add(vm.loft([(-.105, .106, .088, 2.4), (-.05, .148, .110, 2.5), (.03, .156, .116, 2.5), (.09, .148, .111, 2.5)], 20, cap0=.35, cap1=None), SUIT, hips, at="hips")
    add(BODY.mesh(22, cap0=.2), SUIT, waist)
    # Dark flex panels down the waist, and ribs of the suit between them.
    for s in (-1, 1):
        out, _ = BODY.sheet(s * 62, s * 100, [.40, .34, .29, .245], .004, .008, 5)
        add(out, DARK_S, waist)
    for y in (.262, .296, .330):
        for a0, a1 in ((-56, 56), (112, 248)):
            add(k.sweep([BODY.around(lerp(a0, a1, i / 8), y, .001)[0] for i in range(9)], (0, 1, 0), k.ring_pts(.010, .007, 4)), SUIT_S, waist)

    jacket(b, torso)

    # Belt: the team's light over dark webbing, a steel clasp with two slots.
    add(vm.band(.216, .258, .148, .118, 2.4, .022, 22), "team", waist, ao=False)
    add(vm.band(.172, .218, .155, .124, 2.4, .026, 22), DARK, waist)
    add(k.block(.076, .054, .022, .006), STEEL, waist, tr(0, .199, .128), flat=True)
    for x, c in ((-.014, ORANGE), (.014, CYAN)):
        add(k.block(.013, .034, .010, .002), PAINT, waist, tr(x, .199, .139) @ rot(z=-14), flat=True, color=flat(c))
    # Pouches at the back of the belt.
    for a, w in ((-140, .080), (-108, .052), (112, .060)):
        p, n = BODY.around(a, .165, .034)
        f = k.place(p, n)
        add(k.block(w, .082, .044, .009), DARK, torso, f, flat=True)
        add(k.block(w + .005, .030, .049, .006), PAINT, torso, f @ tr(0, .029, 0), flat=True, color=flat(OCHRE_D))
        add(k.bar(.014, .016, .008), STEEL, torso, f @ tr(0, .012, .026), flat=True)
    # Bounty chits on a cord: one per station that still owes her.
    c = b.bone("_chits")
    at = lambda bm, role, local=None, **kw: b.add(bm, role, c, at="_chits", local=local, **kw)
    at(vm.torus(.016, .004, 10, 4), STEEL, rot(x=90))
    for i, (x, y, hexa) in enumerate(((-.022, -.070, CREAM), (.016, -.092, ORANGE), (-.006, -.128, BONE))):
        at(vm.tube([(0, -.012, 0), (x * .7, y * .55, -.010 - .004 * i), (x, y + .018, -.010)], .0035, 4), DARK_S)
        m = tr(x, y, -.012 - .006 * i) @ rot(x=90, z=8 * (i - 1))
        at(vm.lathe([(.023, -.004), (.025, 0), (.023, .004)], 8), PAINT, m, color=flat(hexa), flat=True)
        for s in (-1, 1):
            at(vm.cylinder(.008, .008, .003, 6), DARK_S, m @ tr(0, .004 * s - (.003 if s < 0 else 0), 0))


def blouse(a, y):
    """How far the jacket bags out: folds over the hem, creases at the arms."""
    low = smoothstep(.52, .40, y) * smoothstep(.372, .400, y)
    arm = math.exp(-((abs(((a + 180) % 360) - 180) - 90) / 28) ** 2)
    return .012 * low + .0045 * low * math.sin(math.radians(a) * 11 + y * 30) + .004 * arm * math.sin(y * 95)


def jacket(b, torso):
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=local, **kw)
    seam = 9  # the zip runs off center
    ys = [.668, .645, .600, .550, .500, .460, .430, .405, .385]
    cols = 36
    g = []
    for i in range(cols + 1):
        a = seam + 360 * i / cols
        g.append([JACKET.around(a, y, blouse(a, y) + (.006 if i == 0 else 0))[0] for y in ys])
    out, _ = k.shell(g, .014)
    add(out, PAINT_I, color=flat(OCHRE))
    # Yoke seam and back pleat lines.
    yoke = [JACKET.around(a, .575 + .012 * math.cos(math.radians(a) * 2), .003)[0] for a in range(100, 261, 16)]
    add(vm.tube(yoke, .0045, 4), PAINT, color=flat(OCHRE_D))
    # Zip with a pull, and a ribbed knit hem under a lit stripe.
    pts, nrm = zip(*[JACKET.around(seam, y, blouse(seam, y) + .010) for y in ys])
    add(vm.ribbon(list(pts), list(nrm), .020, .008), DARK_S)
    pts, nrm = zip(*[JACKET.around(seam, y, blouse(seam, y) + .013) for y in ys])
    add(vm.ribbon(list(pts), list(nrm), .007, .006), STEEL)
    p, n = JACKET.around(seam, .610, .018)
    add(k.block(.014, .034, .008, .003), STEEL, k.place(p, n), flat=True)
    add(vm.band(.384, .402, .183, .147, 2.5, .020, 26), STRIPE, ao=False)
    rib = []
    for i in range(52):
        a = 360 * i / 52
        rib.append([JACKET.around(a, y, (.006 if i % 2 else .001) + w)[0] for y, w in ((.388, .008), (.366, .012), (.345, .005))])
    rib.append(rib[0])
    add(k.shell(rib, .014)[0], PAINT, color=flat("33293A"))

    # Shearling collar, turned down: a thick lumpy roll, open in front.
    rng = np.random.default_rng(7)
    m, w = 34, 8
    rows = []
    for i in range(m):
        v = i / (m - 1)
        a = math.radians(lerp(27, 333, v))
        up = .5 - .5 * math.cos(a)  # 0 in front, 1 at the back
        c = np.array((math.sin(a) * .138, .648 + .036 * up, math.cos(a) * .122 - .010))
        r = (.040 + .010 * up) * (.45 + .55 * math.sin(math.pi / 2 * min(1, min(v, 1 - v) / .12)))
        o = np.array((math.sin(a), 0, math.cos(a)))
        rows.append([c + (o * math.cos(q) * 1.0 + np.array((0, 1.05, 0)) * math.sin(q)) * r * (1 + rng.uniform(-.09, .11)) for q in [2 * math.pi * j / w for j in range(w)]])
    import bmesh
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in r] for r in rows]
    for i in range(m - 1):
        for j in range(w):
            bm.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][(j + 1) % w], vs[i][(j + 1) % w]))
    bm.faces.new(vs[0])
    bm.faces.new(list(reversed(vs[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    add(bm, PAINT_I, color=lambda co: tuple(k.srgb(CREAM) * (.93 + .07 * math.sin(co.x * 170 + co.z * 130 + co.y * 90))))

    # Four spare mags on a strap across the chest, two for each gun.
    f = [JACKET.on(x, y, .020 + blouse(0, y)) for x, y in ((.126, .616), (.092, .582), (.050, .542), (.005, .500), (-.048, .458), (-.092, .424))]
    add(vm.ribbon([p for p, _ in f], [n for _, n in f], .046, .012), DARK)
    # It runs under her arm and round the small of her back.
    under = [JACKET.around(a, y, .017 + blouse(a, y)) for a, y in zip(np.linspace(-46, -272, 21), list(np.linspace(.414, .430, 14)) + list(np.linspace(.434, .50, 7)))]
    add(vm.ribbon([p for p, _ in under], [n for _, n in under], .026, .010), DARK_S)
    for i in range(4):
        t = lerp(.13, .87, i / 3)
        p, n = JACKET.on(lerp(.122, -.094, t), lerp(.612, .420, t), .036 + blouse(0, lerp(.612, .420, t)))
        m = k.place(p, n) @ rot(z=-40)
        add(k.block(.043, .088, .026, .006), PAINT, m, flat=True, color=flat(BONE), ao=False)
        add(k.block(.047, .032, .031, .005), DARK_S, m @ tr(0, -.014, 0), flat=True)
        add(k.block(.045, .015, .028, .003), PAINT, m @ tr(0, .038, 0), flat=True, color=flat(ORANGE if i % 2 == 0 else CYAN))

    # Double Tap on the back: two big chevrons, and the team's light over them.
    for j, c in ((0, CREAM), (1, ORANGE)):
        q = [JACKET.around(180 + e, .562 - .050 * j - .042 * abs(e) / 40, .0085 + blouse(180 + e, .5)) for e in (-40, -27, -13, 0, 13, 27, 40)]
        add(vm.ribbon([p for p, _ in q], [n for _, n in q], .029, .008), PAINT, color=flat(c), ao=False)
    p, n = JACKET.around(180, .610, .010)
    add(k.block(.130, .030, .016, .005), DARK_S, k.place(p, n), flat=True)
    add(k.block(.112, .016, .014, .003), "team", k.place(p, n) @ tr(0, 0, .006), ao=False, flat=True)
    # A chest pocket on her right with two round studs.
    p, n = JACKET.on(-.105, .555, .006)
    m = k.place(p, n)
    add(k.block(.078, .024, .012, .004), PAINT, m, flat=True, color=flat(OCHRE_D))
    for x in (-.026, .026):
        add(vm.cylinder(.006, .006, .008, 6), STEEL, m @ tr(x, 0, .004) @ rot(x=90))


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.41, -.80)
    knee = vm.split(thigh, shin, -.41, .12)
    b.add(vm.loft([(.05, .062, .074, 2.2), (-.05, .075, .086, 2.2), (-.16, .073, .083, 2.2), (-.28, .063, .071, 2.2), (-.37, .057, .064, 2.2), (-.41, .056, .064, 2.2),
                   (-.47, .058, .068, 2.2, 0, -.006), (-.54, .059, .070, 2.2, 0, -.010), (-.62, .050, .058, 2.2, 0, -.006), (-.70, .044, .050, 2.2)], 14, cap0=.4, cap1=None), SUIT, knee, at=name)
    up = k.Skin([(.05, .062, .074), (-.05, .075, .086), (-.16, .073, .083), (-.28, .063, .071), (-.37, .057, .064)], 2.2)
    # Knee: an ochre plate over a dark pad, creases behind it.
    b.add(vm.sphere_patch(.066, -84, 84, -52, 52, 9, 5, ry=.076, rz=.074, center=(0, -.412, .004)), DARK_S, vm.split(thigh, shin, -.41, .05), at=name)
    kn = k.slate([(-.034, .046), (-.044, .006), (0, -.064), (.044, .006), (.034, .046)], .022, -.008, (0, .004, .032))
    b.add(k.shard(kn, .005), PAINT_I, vm.split(thigh, shin, -.41, .05), at=name, local=tr(0, -.408, .073) @ rot(x=-4), flat=True, color=flat(OCHRE))
    for y in (-.335, -.360):
        b.add(k.sweep([up.around(a, y, .001)[0] for a in range(110, 251, 28)], (0, 1, 0), k.ring_pts(.008, .006, 4)), SUIT_S, thigh, at=name)

    # Flight boots with two straps.
    f = -.92
    b.add(vm.loft([(f + .022, .050, .098, 2.8, 0, .036), (f + .042, .056, .106, 2.7, 0, .034), (f + .080, .054, .092, 2.4, 0, .022), (f + .120, .049, .066, 2.2, 0, .004),
                   (f + .20, .053, .062, 2.1, 0, -.004), (f + .30, .064, .073, 2.1, 0, -.006)], 14, cap0=0, cap1=None), DARK, shin, at=name)
    b.add(vm.loft([(f, .054, .106, 2.8, 0, .036), (f + .024, .060, .114, 2.8, 0, .036)], 14, cap0=0, cap1=0), PAINT, shin, at=name, color=flat(CREAM))
    b.add(vm.band(f + .286, f + .316, .070, .080, 2.1, .014, 14, cz=-.006), PAINT, shin, at=name, color=flat(OCHRE_D))
    for y, rx, rz, z in ((f + .150, .055, .068, .000), (f + .235, .061, .070, -.005)):
        b.add(vm.band(y - .012, y + .012, rx, rz, 2.1, .010, 13, cz=z), STEEL if side > 0 else DARK_S, shin, at=name)
        b.add(k.block(.022, .032, .014, .003), STEEL, shin, at=name, local=tr(rx * side * .72, y, rz * .72) @ rot(y=45 * side), flat=True)
    # Deep magenta panels down the thighs, two chevrons on the right one.
    out, _ = up.sheet([-34, -44, -46, -36, -20], [34, 44, 46, 36, 20], [-.128, -.165, -.225, -.285, -.325], .005, .009, 7)
    b.add(out, PAINT, thigh, at=name, color=flat("7C3F68"))
    if side < 0:
        for j in range(2):
            q = [up.around(e, -.178 - .040 * j - .026 * abs(e) / 30, .0085) for e in (-30, -15, 0, 15, 30)]
            b.add(vm.ribbon([p for p, _ in q], [n for _, n in q], .017, .006), PAINT, thigh, at=name, color=flat(CREAM), ao=False)
    if side > 0:
        # The leg she slides on: a scuffed steel skid from knee to boot.
        sk = k.Skin([(-.76, .058, .068), (-.66, .062, .070), (-.60, .062, .070), (-.52, .066, .075), (-.46, .066, .076)], 2.1)
        out, _ = sk.sheet([60, 40, 30, 34, 58], [104, 118, 124, 118, 100], [-.475, -.530, -.610, -.700, -.755], .010, .012, 7)
        b.add(out, STEEL, shin, at=name)
        for i, (a, y) in enumerate(((68, -.56), (84, -.60), (74, -.665))):
            q = [sk.around(a + 7 * e, y - .034 * e, .0125) for e in (-1, 0, 1)]
            b.add(vm.ribbon([p for p, _ in q], [n for _, n in q], .005, .003), PAINT, shin, at=name, color=flat("5C5B62"))
    else:
        out, _ = k.Skin([(-.62, .052, .062), (-.52, .062, .072), (-.46, .062, .072)], 2.1).sheet([-46, -52, -30], [46, 52, 30], [-.490, -.530, -.605], .010, .012, 6)
        b.add(out, PAINT, shin, at=name, color=flat(OCHRE))

    # Magnetic rig on the outer thigh: a cradle with steel jaws and lit catches.
    b.add(vm.band(-.118, -.092, .082, .093, 2.2, .012, 14), DARK_S, thigh, at=name)
    b.add(vm.band(-.262, -.240, .073, .083, 2.2, .012, 14), DARK_S, thigh, at=name)
    m = tr(.090 * side, -.180, 0) @ rot(y=90 * side) @ rot(x=-4)
    b.add(k.block(.112, .205, .034, .010), DARK, thigh, at=name, local=m, flat=True)
    for y in (.058, -.066):
        for x in (-.050, .050):
            b.add(k.shard([(x + dx, y + dy, z) for dx in (-.011, .011) for dy, z in ((-.019, 0), (.019, 0), (-.011, .036), (.011, .036))], .003), STEEL, thigh, at=name, local=m, flat=True)
    b.add(k.block(.056, .024, .012, .004), STRIPE, thigh, at=name, local=m @ tr(0, .058, .017), ao=False, flat=True)
    b.add(k.block(.056, .010, .010, .003), STRIPE, thigh, at=name, local=m @ tr(0, -.066, .017), ao=False, flat=True)
    b.add(k.block(.040, .070, .010, .003), PAINT, thigh, at=name, local=m @ tr(0, -.004, .017), flat=True, color=flat(CYAN if side > 0 else ORANGE))


def arm(b, name, side):
    s = "l" if side > 0 else "r"
    upper, fore = b.arm(name, -.27)
    fist = b.bone("_fist_" + s)
    elbow = vm.split(upper, fore, -.27, .11)
    tone = CYAN if side > 0 else ORANGE
    b.add(vm.loft([(.040, .038, .040, 2.1), (.010, .052, .054, 2.1), (-.20, .047, .050, 2.1), (-.27, .046, .049, 2.1),
                   (-.33, .050, .053, 2.1), (-.40, .046, .049, 2.1), (-.49, .036, .039, 2.1)], 13, cap0=.5, cap1=None), SUIT, elbow, at=name)
    # Jacket sleeve, pushed up to the elbow over a turned shearling cuff.
    rows = [(.056, .044, .050), (.034, .068, .072), (-.02, .077, .079), (-.08, .073, .075), (-.115, .070, .071), (-.150, .074, .075), (-.180, .068, .070), (-.212, .073, .074), (-.235, .066, .067)]
    b.add(vm.loft([(y, x, z, 2.2) for y, x, z in rows], 16, cap0=.4, cap1=0), PAINT_I, upper, at=name, color=flat(OCHRE))
    b.add(vm.band(-.250, -.228, .073, .074, 2.1, .020, 15), STRIPE, elbow, at=name, ao=False)
    g = []
    for i in range(19):
        a = 2 * math.pi * i / 18
        r = 1 + (.05 if i % 2 else -.03)
        g.append([(math.sin(a) * x * r, y, math.cos(a) * x * r) for y, x in ((-.249, .062), (-.258, .072), (-.277, .073), (-.290, .058))])
    b.add(k.shell(g, .010)[0], PAINT, elbow, at=name, color=flat(CREAM))
    # Team light round the upper arm, a round patch on the shoulder.
    b.add(vm.band(-.104, -.078, .080, .082, 2.2, .014, 15), "team", upper, at=name, ao=False)
    m = tr(.075 * side, -.022, 0) @ rot(y=90 * side) @ rot(x=-6)
    b.add(vm.lathe([(.034, -.004), (.034, .005), (.030, .008)], 12), PAINT, upper, at=name, local=m @ rot(x=90), color=flat(OCHRE_D))
    for j in range(2):
        b.add(k.sweep([(-.018, -.016 + .017 * j, .010), (0, .002 + .017 * j, .010), (.018, -.016 + .017 * j, .010)], (0, 0, 1), k.chamfered(.006, .0085, .002)), PAINT, upper, at=name,
              local=m, flat=True, color=flat(CREAM))
    # Bracer in the gun's color, then the glove.
    sk = k.Skin([(-.33, .050, .053), (-.40, .047, .050), (-.49, .040, .043)], 2.1)
    out, _ = sk.sheet([-20 if side > 0 else -160, -14 if side > 0 else -166, -30 if side > 0 else -150], [160 if side > 0 else 20, 166 if side > 0 else 14, 150 if side > 0 else 30],
                      [-.335, -.400, -.462], .010, .012, 9)
    b.add(out, DARK, fore, at=name)
    q = [sk.around(side * a, y, .018) for a, y in ((90, -.345), (90, -.400), (90, -.452))]
    b.add(vm.ribbon([p for p, _ in q], [n for _, n in q], .030, .010), PAINT, fore, at=name, color=flat(tone))
    b.add(vm.loft([(-.455, .046, .048, 2.1), (-.470, .052, .054, 2.1), (-.495, .050, .052, 2.1), (-.515, .040, .043, 2.1), (-.545, .036, .042, 2.1)], 13, cap0=None, cap1=.5), DARK_S,
          vm.split(fore, fist, -.520, .050), at=name)
    # Mirrored: the back of the hand faces out, the fingertips close on the inside.
    b.add(k.fist(-side, .019), DARK, fist, at="_fist_" + s, local=vm.scl(.95, .95, .95))
    b.add(k.block(.014, .040, .082, .004), PAINT, fist, at="_fist_" + s, local=tr(.056 * side, .004, 0), flat=True, color=flat(tone))


def smg(b, side):
    """One SMG. Built with Y up and Z toward the muzzle, the grip at the
    origin; `side` 1 is the Left gun."""
    s = "l" if side > 0 else "r"
    tone = CYAN if side > 0 else ORANGE
    gun, mag = b.bone("_gun_" + s), b.bone("_mag_" + s)
    m = rot(x=90)
    prof = m @ rot(y=-90)  # outlines as (forward, up)
    add = lambda bm, role, local=tr(), **kw: b.add(bm, role, gun, at="_gun_" + s, local=m @ local, **kw)
    side_on = lambda outline, depth, role, x=0.0, w=.005, **kw: b.add(k.plate(outline, depth, w), role, gun, at="_gun_" + s, local=prof @ tr(0, 0, x), flat=True, **kw)
    # Frame: a bone upper with a cut nose, a dark lower with the mag well.
    side_on([(.000, .040), (.200, .036), (.232, .024), (.300, .034), (.300, .088), (.268, .106), (.050, .106), (.000, .084)], .066, PAINT_I, color=flat(BONE))
    side_on([(-.012, .012), (.046, .004), (.130, .004), (.150, .024), (.232, .018), (.232, .046), (-.012, .050)], .050, DARK)
    add(k.block(.058, .066, .062, .008), PAINT, tr(0, -.010, .080), flat=True, color=flat(BONE))
    add(k.block(.062, .016, .066, .004), PAINT, tr(0, -.036, .080), flat=True, color=flat(tone))
    # Grip and trigger guard.
    add(k.block(.036, .110, .046, .008), DARK_S, tr(0, -.034, -.004) @ rot(x=10), flat=True)
    add(k.sweep([(0, -.004, .018), (0, -.030, .024), (0, -.032, .046), (0, -.010, .052)], (1, 0, 0), k.chamfered(.012, .007, .002)), DARK_S, flat=True)
    # Lit stripes on both sides, a colored cheek plate and a chevron on it.
    for e in (-1, 1):
        x = .034 * e
        add(k.block(.008, .014, .180, .003), STRIPE, tr(x, .092, .160), ao=False, flat=True)
        side_on([(.018, .048), (.150, .046), (.176, .062), (.160, .078), (.030, .078)], .008, PAINT, x, .002, color=flat(tone))
        for j in range(2):
            z = .186 + .026 * j
            add(k.sweep([(x, .046, z), (x, .062, z + .015), (x, .078, z)], (1, 0, 0), k.chamfered(.010, .010, .002)), DARK_S, flat=True)
    if side > 0:
        # Her tally: four strokes and a slash, twice, on the outer cheek.
        for j in range(2):
            for i in range(4):
                add(k.bar(.004, .022, .0042), DARK_S, tr(.040, .062, .040 + .010 * i + .058 * j), flat=True)
            add(k.bar(.005, .044, .0042), DARK_S, tr(.0405, .062, .055 + .058 * j) @ rot(x=62), flat=True)
    # Top rail, sight with a colored lens, charging handle.
    add(k.block(.030, .014, .220, .004), DARK_S, tr(0, .110, .150), flat=True)
    add(k.block(.034, .038, .056, .007), DARK, tr(0, .132, .110), flat=True)
    for z in (.082, .138):
        add(vm.cylinder(.0115, .0115, .006, 8), PAINT, tr(0, .134, z - .003) @ rot(x=90), color=flat(tone), ao=False)
    add(k.block(.010, .030, .012, .003), STEEL, tr(0, .124, .240), flat=True)
    add(k.bar(.090, .012, .014), STEEL, tr(0, .098, .040), flat=True)
    # Barrel: the hot core shows between the shroud's rings; a steel brake.
    c = tr(0, .062, .290) @ rot(x=90)
    add(vm.cylinder(.0215, .0215, .110, 10), HEAT, c, ao=False)
    for i in range(3):
        add(vm.lathe([(.024, 0), (.034, .003), (.034, .017), (.024, .020)], 8), DARK, c @ tr(0, .004 + .031 * i, 0), flat=True)
    for a in (45, 135, 225, 315):
        add(k.bar(.010, .100, .010), DARK_S, c @ rot(y=a) @ tr(0, .050, .027), flat=True)
    add(vm.lathe([(.028, 0), (.036, .006), (.036, .036), (.031, .042), (.021, .042), (.019, .024)], 10, True, False), STEEL, c @ tr(0, .096, 0))
    add(vm.cylinder(.0205, .0205, .006, 8), PAINT, c @ tr(0, .124, 0), color=flat(BLACK), ao=False)
    add(vm.band(.108, .118, .039, .039, 2, .008, 10), PAINT, c, color=flat(tone))
    # Angled fore-grip.
    side_on([(.196, .022), (.232, .022), (.222, -.030), (.196, -.030)], .034, DARK_S)
    # The mag: long, curved a little, with a window of rounds.
    mm = m
    ma = lambda bm, role, local=tr(), **kw: b.add(bm, role, mag, at="_mag_" + s, local=mm @ local, **kw)
    pts = [(0, .020, 0), (0, -.050, .002), (0, -.110, .010), (0, -.165, .024)]
    ma(k.bevel(k.sweep(pts, (1, 0, 0), k.chamfered(.040, .048, .008)), .003), DARK, flat=True)
    ma(k.block(.046, .020, .056, .005), PAINT, tr(0, -.168, .025) @ rot(x=-12), flat=True, color=flat(tone))
    for e in (-1, 1):
        for i in range(4):
            ma(k.bar(.006, .012, .026), PAINT, tr(.0195 * e, -.056 - .024 * i, .003 + .004 * i) @ rot(x=-8), flat=True, color=flat("E9B64A"))


def build(b: vm.Build):
    b.keep_part("_flash_l")
    b.keep_part("_flash_r")
    for n in b.rig["nodes"]:
        if n.get("role", "").startswith("var:_digit_mat"):
            b.keep_part(n["path"])
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    for name, side in (("l", 1), ("r", -1)):
        leg(b, "leg_" + name, side)
        arm(b, "arm_" + name, side)
        smg(b, side)
    head(b)
