"""Broadside, Marksman (Castellan): a tall gunnery officer with a ship's cannon.

Made by Opus 5.6 (Dec 2026) from the approved concept: a sealed navy helmet
with one round gold visor under a two-pointed admiral's hat, a long navy
greatcoat with a double row of brass buttons, red lining and red cuffs, gold
epaulettes with a fringe, tall black boots. A short brass cannon hangs at her
right hip from a shoulder strap; its breech opens for the reload. Five brass
shells stand in a leather rack across her back, each on its own bone, because
the ones she has fired are gone.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

NAVY, NAVY_S = "hull+ink", "hull"
RED, RED_S = "paint2+ink", "paint2"
GOLD, GOLD_I = "rgb:D9A441+metal", "rgb:D9A441+metal+ink"
BRASS, BRASS_I = "rgb:C28A33+metal", "rgb:C28A33+metal+ink"
IRON, IRON_I = "rgb:596069+metal", "rgb:596069+metal+ink"
LEATHER, LEATHER_I = "rgb:63402B", "rgb:63402B+ink"
BLACK, BLACK_I = "trim", "trim+ink"
WHITE = "rgb:E4E0D4+ink"
PAINT, PAINT_I = "rgb:FFFFFF", "rgb:FFFFFF+ink"
VISOR = "rgb:D79A2A+metal+ink"

COAT = k.Skin([(.655, .070, .068), (.625, .130, .098), (.585, .188, .120), (.520, .213, .138), (.430, .211, .146), (.330, .192, .138),
               (.230, .172, .126), (.140, .164, .122), (.040, .168, .126)], 2.5)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def adder(b, bone, at):
    return lambda bm, role, local=None, w=None, **kw: b.add(bm, role, bone if w is None else w, at=at, local=local, **kw)


# ------------------------------------------------------------------ helmet

C = np.array((0.0, .020, .0))


def helmet(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .022, 0), (.140, .156, .156))
    return k.su(d, k.cap(q, (0, -.064, .055), (.022, -.070, .078), .080, .070), .055)


def on(yaw, pitch, lift=0.0):
    a, e = math.radians(yaw), math.radians(pitch)
    d = np.array((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
    t = .36
    for _ in range(110):
        t -= np.clip(helmet(np.array([C + d * t]))[0], -.01, .03) * .7
    return Vector(C + d * (t + lift)), Vector(d)


def head(b, torso):
    h = b.bone("head")
    add = adder(b, h, "head")
    add(k.sculpt(helmet, C, k.dense_front(14, 12), [-76, -62, -48, -34, -20, -6, 10, 28, 48]), NAVY)
    # One round visor of gold glass, darker toward its foot, in a gold rim.
    n = 18
    yaws = [lerp(-63, 63, i / n) for i in range(n + 1)]
    top = lambda y: 33 - 5 * (abs(y) / 63) ** 3
    low = lambda y: lerp(-24, -6, (abs(y) / 63) ** 2.2)
    bulge = lambda y, v: .010 + .012 * math.cos(math.radians(y * 1.3)) * math.sin(math.pi * v)
    grid = [[on(y, lerp(low(y), top(y), j / 6), bulge(y, j / 6))[0] for j in range(7)] for y in yaws]
    add(k.shell(grid, .010)[0], VISOR, ao=False, color=k.fade("C9A27A", "FFF6D8", -.03, .09, 1))
    rim = [on(y, low(y), .010)[0] for y in yaws] + [on(y, top(y), .010)[0] for y in reversed(yaws)]
    add(vm.tube(rim + rim[:1], .0080, 6), GOLD)
    for y0, w in ((-34, 9), (-20, 3.5)):
        g = [[on(y0 + w * i + 8 * v, lerp(6, 25, v), bulge(y0, .5 + .3 * v) + .002)[0] for v in (0, .5, 1)] for i in (0, 1)]
        add(k.shell(g, .003)[0], PAINT, color=flat("FFF8E4"), ao=False)
    # Breather: a dark plate with four upright slots under the visor.
    g = [[on(lerp(-24, 24, i / 6), lerp(-54, -31, j / 3), .010)[0] for j in range(4)] for i in range(7)]
    add(k.shell(g, .012)[0], BLACK_I)
    for x in (-15, -5, 5, 15):
        p, m = on(x, -42, .013)
        add(k.block(.0095, .046, .010, .002), IRON, k.place(p, m), flat=True)
    # Ear caps in gold.
    for s in (-1, 1):
        e = tr(.128 * s, .008, .012) @ rot(z=-90 * s)
        add(vm.cylinder(.046, .040, .030, 14, .008), GOLD_I, e)
        add(vm.cylinder(.020, .017, .012, 10, .003), IRON, e @ tr(0, .029, 0))
    # A seam down the back and the neck seal.
    add(vm.tube([on(180, p, .002)[0] for p in (24, 5, -15, -35, -52)], .0055, 5), GOLD)
    b.add(vm.loft([(-.075, .082, .082, 2), (-.110, .080, .078, 2), (-.140, .086, .082, 2), (-.170, .078, .074, 2)], 16, cap0=None, cap1=None), BLACK, vm.split(h, torso, -.12, .06), at="head")
    hat(add)


# Half the outline of the front flap: (share of half width, lower edge, upper edge), head space heights.
FLAP = ((0, .100, .385), (.10, .098, .380), (.22, .096, .356), (.36, .092, .300), (.52, .086, .222), (.68, .080, .164), (.82, .076, .128), (.93, .077, .108), (1.0, .082, .094))


def flap(s, deep, tall, x_half=.345):
    """One side of the hat as a grid from tip to tip: `deep` is how far it
    stands off the middle, `tall` stretches it upward."""
    cols = [(-u, lo, hi) for u, lo, hi in reversed(FLAP)] + [f for f in FLAP[1:]]
    g = []
    for u, lo, hi in cols:
        hi = lo + (hi - lo) * tall
        col = []
        for j in range(6):
            v = j / 5
            y = lerp(lo, hi, v)
            z = s * (deep * (1 - (abs(u) * .96) ** 2.1) * (1 + .10 * math.sin(math.pi * v)) + .016 * v * v * (1 - abs(u)))
            col.append((u * x_half, y, z))
        g.append(col)
    return g


def hat(add):
    # Crown, then the two turned-up sides, the back one a little taller.
    add(vm.loft([(.095, .128, .136, 2.0), (.150, .134, .134, 2.0), (.230, .110, .104, 2.0), (.300, .070, .066, 2.0)], 16, cap0=None, cap1=.6), BLACK_I)
    front, back = flap(1, .148, 1.0), flap(-1, .150, 1.10)
    add(vm.merge(*k.shell(front, .020)), NAVY)
    add(vm.merge(*k.shell(back, .020)), NAVY)
    # Gold braid over the top edge of both sides, a thin line inside the front.
    add(vm.tube([Vector(c[-1]) + Vector((0, .002, -.008)) for c in front], .0125, 6), GOLD_I)
    add(vm.tube([Vector(c[-1]) + Vector((0, .002, .008)) for c in back], .0095, 6), GOLD)
    add(k.sweep([Vector(c[0]) + Vector((0, .010, .004)) for c in front[2:-2]], (0, 1, 0), k.ring_pts(.007, .005, 5)), GOLD)
    # Cockade on her left front: gold rosette, team light, a braid loop.
    c = tr(.090, .258, .163) @ rot(x=-2, y=16)
    add(vm.lathe([(.047, .0), (.050, .008), (.036, .020), (.026, .020)], 16, False, False), GOLD_I, c @ rot(x=90))
    for i in range(10):
        a = 2 * math.pi * i / 10
        add(vm.ellipsoid(.0085, .0085, .006, 6, 4), RED_S, c @ tr(.040 * math.cos(a), .040 * math.sin(a), .013))
    add(vm.ellipsoid(.025, .025, .016, 12, 6), "team", c @ tr(0, 0, .018), ao=False)
    add(k.block(.022, .110, .012, .003), GOLD, c @ tr(0, -.088, .004), flat=True)
    add(vm.ellipsoid(.015, .015, .009, 8, 5), GOLD, c @ tr(0, -.138, .010))
    # Tassels at both points.
    for s in (-1, 1):
        t = tr(.340 * s, .082, .010)
        add(vm.ellipsoid(.014, .014, .014, 8, 5), GOLD, t)
        add(vm.cylinder(.015, .009, .040, 7), GOLD, t @ tr(0, -.046, 0))
    # A light on the back of the hat, for the view from behind.
    add(k.block(.050, .022, .016, .004), "team", tr(0, .215, -.182), ao=False, flat=True)


# ------------------------------------------------------------------ coat

def button(p, n, r=.0165):
    return vm.moved(vm.ellipsoid(r, r, r * .62, 8, 5), k.place(p, n))


def body(b, hips, torso):
    add = adder(b, torso, "torso")
    add(COAT.mesh(28, cap0=.2, cap1=None), NAVY)
    # Double-breasted front: a raised panel, its gold edge, two button rows.
    ys = [.075, .15, .23, .31, .39, .47, .54, .59]
    half = [.056, .062, .072, .084, .097, .108, .112, .098]
    grid = [[COAT.on(lerp(-1, 1, i / 8) * w, y, .011)[0] for y, w in zip(ys, half)] for i in range(9)]
    add(k.shell(grid, .014)[0], NAVY)
    for s in (-1, 1):
        add(vm.tube([COAT.on(s * w, y, .012)[0] for y, w in zip(ys, half)], .0048, 5), GOLD)
    add(vm.merge(*[button(*COAT.on(s * float(np.interp(y, ys, half)) * .68, y, .014)) for s in (-1, 1) for y in (.13, .225, .32, .415, .51)]), GOLD_I)
    # Pocket flaps on the hips and a medal bar on her left chest.
    p, n = COAT.on(.150, .455, .006)
    f = k.place(p, n)
    for i, c in enumerate(("8E2430", "E4E0D4", "D9A441")):
        add(k.block(.020, .018, .010, .002), PAINT, f @ tr((i - 1) * .021, 0, 0), color=flat(c), flat=True)
    # Back seams that meet at the waist, two buttons there, and the back light.
    for s in (-1, 1):
        add(vm.tube([COAT.on(s * x, y, .002, True)[0] for x, y in ((.150, .53), (.112, .40), (.074, .25), (.060, .10))], .0045, 5), GOLD)
    add(k.block(.130, .034, .016, .005), "team", tr(0, .270, -.142), ao=False, flat=True)
    # Standing collar, open at the throat, with gold tabs.
    rows, rim = [], []
    for i in range(17):
        a = lerp(.42, 2 * math.pi - .42, i / 16)
        back = (1 - math.cos(a)) / 2
        row = [(math.sin(a) * (.100 + .022 * h), .612 + .012 * back + (.060 + .020 * back) * h, math.cos(a) * (.094 + .020 * h) + .004) for h in (0, .5, 1)]
        rows.append(row)
        rim.append(row[-1])
    out, lining = k.shell(rows, .012)
    add(out, NAVY)
    add(lining, RED_S)
    add(vm.tube(rim, .0060, 5), GOLD)
    for s in (-1, 1):
        a = .66 * s
        p = Vector((math.sin(a) * .114, .646, math.cos(a) * .108 + .006))
        add(k.block(.040, .046, .012, .004), GOLD_I, k.place(p, (math.sin(a), .1, math.cos(a))), flat=True)
    # Belt and buckle on the hips, over the seam between coat and skirt.
    ha = adder(b, hips, "hips")
    ha(vm.band(.010, .062, .186, .144, 2.5, .040, 28), LEATHER_I)
    for x, z, yaw in ((.176, .030, 80), (-.176, .030, -80), (.090, -.132, 148), (-.090, -.132, -148)):
        ha(k.block(.062, .024, .020, .004), "team", tr(x, .036, z) @ rot(y=yaw), ao=False, flat=True)
    ha(k.plate([(-.042, -.034), (.042, -.034), (.050, 0), (.042, .034), (-.042, .034), (-.050, 0)], .020, .005), GOLD_I, tr(0, .036, .148), flat=True)
    anchor = vm.merge(vm.moved(vm.torus(.008, .0028, 10, 4), tr(0, .018, 0) @ rot(x=90)), vm.moved(k.bar(.005, .034, .005), tr(0, -.004, 0)),
                      vm.moved(k.bar(.022, .005, .005), tr(0, .006, 0)), vm.tube([(-.017, -.010, 0), (-.010, -.020, 0), (0, -.023, 0), (.010, -.020, 0), (.017, -.010, 0)], .003, 4))
    ha(anchor, BLACK, tr(0, .036, .161))


def epaulettes(b, torso):
    add = adder(b, torso, "torso")
    for s in (-1, 1):
        # Board from the collar to the point of the shoulder, then the crescent.
        base = tr(.214 * s, .636, 0) @ rot(z=-13 * s)
        board = [(-.082, -.046), (.050, -.064), (.062, 0), (.050, .064), (-.082, .046)]
        board = [(x * s, y) for x, y in board]
        add(k.plate(board if s > 0 else board[::-1], .024, .006), GOLD_I, base @ rot(x=-90), flat=True)
        add(k.block(.070, .008, .050, .002), RED_S, base @ tr(-.022 * s, .013, 0), flat=True)
        add(k.block(.056, .016, .034, .004), "team", base @ tr(.020 * s, .017, 0), ao=False, flat=True)
        cres = [(s * (.052 + .050 * math.cos(a)), .000, .084 * math.sin(a)) for a in [math.radians(lerp(-112, 112, i / 14)) for i in range(15)]]
        add(vm.tube(cres, .0175, 7, [.010] + [.0175] * 13 + [.010]), GOLD_I, base)
        for i in range(13):
            a = math.radians(lerp(-104, 104, i / 12))
            p = Vector((s * (.054 + .056 * math.cos(a)), -.006, .090 * math.sin(a)))
            out = Vector((s * math.cos(a), 0, math.sin(a)))
            add(vm.tube([p, p + out * .012 + Vector((0, -.045, 0)), p + out * .014 + Vector((0, -.088, 0))], .0092, 4), GOLD, base)


def skirt(phi, t, off=0.0):
    """The greatcoat's skirt: phi round from the front (0) over her left, t
    from the belt (0) to the hem (1). Hips space."""
    folds = math.sin(phi * 7 + .5) + .35 * math.sin(phi * 11 + 1.9)
    amp = .024 * t ** 1.1
    q = t ** .90
    rx, rz = .172 + .205 * q, .130 + .215 * q
    return (math.sin(phi) * (rx + folds * amp + off), .030 - .665 * t + .02 * t * math.cos(phi), math.cos(phi) * (rz + folds * amp + off) - .015 * t)


def gap(t):
    return .30 + .20 * t ** .8


def coat_tails(b, hips):
    thigh_l, thigh_r = b.bone("leg_l", "thigh"), b.bone("leg_r", "thigh")
    swing = [b.bone(n) for n in ("_coat_l", "_coat_r", "_coat_b")]

    def rule(co):
        leg = smoothstep(-.10, -.62, co[1]) * .50
        left = smoothstep(-.10, .10, co[0])
        cloth = smoothstep(.02, -.22, co[1]) * (1 - leg)
        back = smoothstep(1.7, 2.7, abs(math.atan2(co[0], co[2])))
        return {hips: (1 - leg) - cloth, swing[0]: cloth * (1 - back) * left, swing[1]: cloth * (1 - back) * (1 - left), swing[2]: cloth * back,
                thigh_l: leg * left, thigh_r: leg * (1 - left)}

    add = lambda bm, role, **kw: b.add(bm, role, rule, at="hips", **kw)
    for s in (-1, 1):
        rows, inner, hem, edge, seam = [], [], [], [], []
        for i in range(21):
            u = i / 20
            rows.append([skirt(s * lerp(gap(t), math.pi - .015 - .05 * t, u), t) for t in [j / 9 for j in range(10)]])
            hem.append(skirt(s * lerp(gap(.955), math.pi - .06, u), .955, .003))
        out, _ = k.shell(rows, .014)
        _, lining = k.shell([[c[j] for j in (0, 3, 6, 9)] for c in rows[::2]], .014)
        add(out, NAVY)
        add(lining, RED_S)
        add(k.sweep(hem, (0, 1, 0), k.ring_pts(.0065, .0055, 5)), GOLD)
        # The front edge is turned back a little: red with a gold cord.
        turn = []
        for j in range(8):
            t = lerp(.10, .985, j / 7)
            w = .03 + .15 * t
            turn.append([skirt(s * (gap(t) + w * i / 4), t, .005 + .013 * math.sin(math.pi * i / 4) * t) for i in range(5)])
            edge.append(skirt(s * (gap(t) + w), t, .008))
        add(k.shell(turn, .008)[0], RED)
        add(vm.tube(edge, .0052, 5), GOLD)
        for t in (.16, .34, .52, .70):
            p = Vector(skirt(s * (gap(t) + .05 + .15 * t + .19), t, .010))
            add(vm.moved(vm.ellipsoid(.0175, .0175, .011, 8, 5), k.place(p, (p.x, 0, p.z))), GOLD_I)
        # Hip pocket flap.
        f = [[skirt(s * lerp(1.15, 1.75, i / 5), lerp(.16, .25, j / 2), .010) for j in range(3)] for i in range(6)]
        add(k.shell(f, .012)[0], NAVY)
        p = Vector(skirt(s * 1.45, .225, .016))
        add(vm.moved(vm.ellipsoid(.013, .013, .008, 7, 4), k.place(p, (p.x, 0, p.z))), GOLD)
    # Two buttons where the tails split behind.
    for s in (-1, 1):
        p = Vector(skirt(s * 2.85, .06, .008))
        add(vm.moved(vm.ellipsoid(.0175, .0175, .011, 8, 5), k.place(p, (p.x, 0, p.z))), GOLD_I)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.49, -.905)
    knee = vm.split(thigh, shin, -.49, .13)
    add = adder(b, thigh, name)
    add(vm.loft([(.0, .060, .080, 2.2), (-.10, .080, .092, 2.2), (-.28, .076, .086, 2.2), (-.44, .064, .072, 2.2), (-.56, .060, .068, 2.2), (-.62, .060, .066, 2.2)], 12, cap0=.4, cap1=None), WHITE, w=knee)
    k.boot(b, name, shin, -1.0, BLACK_I, sole="rgb:0F1013+ink", toe=None, w=.95, length=.98, top=.435, shaft=1.04)
    # Boot top: a gold band and a small notch in front; a strap at the ankle.
    add(vm.band(-.585, -.556, .090, .094, 2.2, .020, 16), GOLD_I, w=shin)
    add(vm.band(-.862, -.842, .072, .090, 2.3, .012, 14, cz=.008), LEATHER, w=shin)
    add(k.block(.026, .030, .012, .003), GOLD, tr(.072 * side, -.852, .016) @ rot(y=90 * side), w=shin, flat=True)


def sleeve(b, side):
    """One arm along its bent rest pose in torso space: the cloth bends
    smoothly between the two bones the script turns."""
    t = "l" if side > 0 else "r"
    up, lo = b.bone("_reach_" + t), b.bone("_fore_" + t)
    inv = b.mat("torso").inverted()
    s, e = inv @ b.mat("_reach_" + t).translation, inv @ b.mat("_fore_" + t).translation
    w = e + (inv @ b.mat("_fore_" + t)).to_3x3() @ Vector((0, -.32, 0))
    du, dl = (e - s).normalized(), (w - e).normalized()

    def at(a):  # a: meters along the arm, 0 shoulder, .32 elbow, .64 wrist; the elbow is rounded
        r = .075
        if a < .32 - r:
            return s + du * a
        if a > .32 + r:
            return e + dl * (a - .32)
        q = (a - .32 + r) / (2 * r)
        p0, p2 = e - du * r, e + dl * r
        return p0 * (1 - q) ** 2 + e * 2 * q * (1 - q) + p2 * q * q

    marks = [(-.035, .045), (.0, .078), (.045, .084), (.10, .078), (.16, .073), (.205, .070), (.235, .075), (.265, .066), (.295, .073), (.325, .066), (.355, .072), (.385, .064), (.43, .064), (.50, .062)]
    pts = [at(a) for a, _ in marks]
    plane = du.cross(dl)
    plane = plane.normalized() if plane.length > .05 else Vector((1, 0, 0))
    bm = k.sweep(pts, plane, [k.ring_pts(r, r * .98, 13) for _, r in marks])

    def rule(co):
        da, db = (co - e).dot(du), (co - e).dot(dl)
        x = smoothstep(-.09, .09, (da + db) * .5)
        return {up: 1 - x, lo: x}
    b.add(bm, NAVY, rule, at="torso")
    # Deep red cuff with gold cords and three buttons, then the glove's cuff.
    fa = adder(b, lo, "_fore_" + t)
    fa(vm.loft([(-.155, .064, .064, 2), (-.158, .078, .078, 2), (-.262, .083, .083, 2), (-.267, .074, .074, 2)], 16, cap0=0, cap1=0), RED)
    fa(vm.torus(.0800, .0065, 16, 4), GOLD, tr(0, -.166, 0))
    fa(vm.torus(.0835, .0085, 16, 5), GOLD, tr(0, -.262, 0))
    for y in (-.185, -.212, -.239):
        fa(vm.ellipsoid(.0105, .0105, .0075, 7, 4), GOLD, tr(0, y, .081))
    fa(vm.loft([(-.250, .050, .050, 2), (-.300, .044, .046, 2), (-.335, .040, .042, 2)], 12, cap0=None, cap1=.5), WHITE)
    # The glove lives on its own bone: closed on the bar of the cannon.
    p = b.bone("_palm_" + t)
    pa = adder(b, p, "_palm_" + t)
    pa(k.fist(-side, .018), WHITE)
    pa(vm.ellipsoid(.038, .042, .040, 9, 6), WHITE, tr(.020 * side, .058, 0))
    for z in (-.018, 0, .018):
        pa(k.bar(.004, .040, .006), PAINT, tr(.056 * side, .010, z * 1.2), color=flat("A9A493"))


# ------------------------------------------------------------------ cannon and rack

def shell_mesh(segs=10):
    """One brass shell, upright, .33 m tall, its middle at the origin."""
    body = vm.lathe([(.040, -.158), (.046, -.152), (.046, -.140), (.038, -.132), (.041, .050), (.044, .056), (.040, .068)], segs)
    tip = vm.lathe([(.039, .066), (.037, .100), (.028, .140), (.014, .168), (.004, .176)], segs)
    return body, tip


def cannon(b, torso):
    g = b.bone("_gun")
    add = adder(b, g, "_gun")
    # Barrel along +Z: a swelling breech, a long taper, a flared muzzle.
    fwd = rot(x=90)
    prof = [(.050, -.330), (.086, -.322), (.108, -.296), (.120, -.262), (.121, -.050), (.106, -.030), (.100, .060), (.094, .300), (.084, .560), (.081, .690), (.090, .712), (.108, .758),
            (.114, .800), (.114, .842), (.106, .852), (.078, .852)]
    add(vm.lathe(prof, 24, True, False), BRASS_I, fwd)
    # The bore: dark, with the glow of the charge at the bottom.
    add(vm.lathe([(.079, .851), (.070, .835), (.064, .700)], 20, False, False), BLACK, fwd)
    add(vm.ellipsoid(.066, .066, .018, 16, 6), "var:_muzzle_mat", tr(0, 0, .775), ao=False)
    # Iron hoops, a gold name band, rivets round the breech.
    for z, r in ((-.200, .122), (-.045, .114), (.150, .100), (.400, .092), (.640, .084)):
        add(vm.moved(vm.torus(r, .0125, 20, 5), fwd), IRON_I, tr(0, 0, z))
    add(vm.moved(vm.band(-.026, .026, .101, .101, 2, .010, 22), fwd), GOLD, tr(0, 0, .040))
    for i in range(10):
        a = 2 * math.pi * (i + .5) / 10
        add(vm.ellipsoid(.010, .010, .008, 6, 4), GOLD, tr(.121 * math.cos(a), .121 * math.sin(a), -.248))
    # Rear handle: an upright bar in an iron bow, and the trigger lever.
    add(vm.tube([(0, .062, -.300), (0, .078, -.372), (0, .070, -.425), (0, .052, -.430)], .015, 7), IRON_I)
    add(vm.tube([(0, -.062, -.300), (0, -.078, -.372), (0, -.070, -.425), (0, -.052, -.430)], .015, 7), IRON_I)
    add(vm.moved(vm.cylinder(.0185, .0185, .124, 9, .004), tr(0, -.062, -.430)), LEATHER)
    add(vm.tube([(0, .030, -.330), (0, .034, -.378), (0, .010, -.392)], .007, 5), GOLD)
    # Carrying handle on top, set a little to her left for the other hand.
    y = .185
    add(vm.tube([(0, .088, .150), (0, .150, .158), (0, y - .004, .185), (0, y, .215)], .014, 7), IRON_I)
    add(vm.tube([(0, .080, .430), (0, .150, .422), (0, y - .004, .395), (0, y, .365)], .014, 7), IRON_I)
    add(vm.moved(vm.cylinder(.0185, .0185, .150, 9, .004), tr(0, y, .215) @ rot(x=90)), LEATHER)
    # Front sight, trunnion stubs, side plate with the team light.
    add(k.shard([(x, y_, z) for x in (-.006, .006) for y_, z in ((.095, .760), (.095, .815), (.136, .800), (.136, .790))], .002), GOLD, flat=True)
    for s in (-1, 1):
        add(vm.cylinder(.026, .022, .034, 10, .005), IRON_I, tr(.092 * s, 0, .230) @ rot(z=-90 * s))
        plate = tr(.118 * s, 0, -.125) @ rot(y=90 * s)
        add(k.block(.130, .062, .020, .006), IRON_I, plate, flat=True)
        add(k.block(.096, .030, .016, .004), "team", plate @ tr(0, 0, .007), ao=False, flat=True)
    # The breech door on top, hinged at its rear edge (its own pivot); the
    # well under it is dark, with the seat for a shell.
    add(k.block(.104, .020, .150, .004), BLACK, tr(0, .108, -.158), flat=True)
    d = b.bone("_breech")
    da = adder(b, d, "_breech")
    rows = []
    for i in range(9):
        a = math.radians(lerp(-34, 34, i / 8))
        rows.append([(math.sin(a) * .130, math.cos(a) * .130 - .095, z) for z in (.0, .055, .110, .165)])
    out, back = k.shell(rows, .014)
    da(vm.merge(out, back), IRON_I)
    da(k.block(.022, .024, .080, .005), GOLD, tr(0, .044, .085), flat=True)
    da(vm.moved(vm.cylinder(.013, .013, .110, 8), tr(.055, .006, 0) @ rot(z=90)), GOLD)

    # The strap: off her left shoulder, down across the chest to the front
    # ring, and round her back to the breech ring. Its lower ends ride the gun.
    inv = b.mat("torso").inverted()
    gm = inv @ b.mat("_gun")
    ring_f, ring_b = gm @ Vector((0, .112, .150)), gm @ Vector((0, .118, -.200))
    front = [ring_f, ring_f.lerp(COAT.on(-.115, .300, .022)[0], .55), COAT.on(-.085, .330, .024)[0], COAT.on(.000, .425, .026)[0], COAT.on(.078, .520, .024)[0], Vector((.120, .610, .078)), Vector((.128, .655, .010))]
    behind = [Vector((.128, .655, .010)), Vector((.112, .610, -.080)), COAT.on(.055, .500, .012, True)[0], COAT.on(-.030, .390, .010, True)[0], COAT.on(-.105, .290, .012, True)[0], ring_b.lerp(COAT.on(-.120, .270, .012, True)[0], .5), ring_b]
    for way in (front, behind):
        n = 18
        pts = smooth(way, n)
        nrm = []
        for p in pts:
            q = Vector((p.x * .55, max(0.0, p.y - .56) * 2.2, p.z)).normalized()
            nrm.append(q)
        ends = ring_f if way is front else ring_b

        def rule(co, ends=ends):
            x = smoothstep(.30, .02, (co - ends).length)
            return {torso: 1 - x, g: x}
        b.add(vm.ribbon(pts, nrm, .044, .012), LEATHER_I, rule, at="torso")
    b.add(k.block(.060, .038, .016, .004), GOLD_I, torso, at="torso", local=k.place(*COAT.on(.052, .490, .030)) @ rot(z=-48), flat=True)
    for z in (.150, -.200):
        add(vm.moved(vm.torus(.020, .0055, 10, 5), rot(x=90)), GOLD, tr(0, .122, z))


def smooth(pts, n):
    p = [Vector(q) for q in pts]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for i in range(n + 1):
        t = i / n * (len(pts) - 1)
        j = min(int(t), len(pts) - 2)
        t -= j
        a, b_, c, d = p[j:j + 4]
        out.append((b_ * 2 + (c - a) * t + (a * 2 - b_ * 5 + c * 4 - d) * t ** 2 + (b_ * 3 - a - c * 3 + d) * t ** 3) * .5)
    return out


def rack(b):
    r = b.bone("_rack")
    add = adder(b, r, "_rack")
    # Two leather rails joined by posts, a tray for the shells' feet.
    for y in (-.085, .085):
        add(k.block(.660, .050, .034, .008), LEATHER_I, tr(0, y, .020), flat=True)
    for x in (-.300, .300):
        add(k.block(.040, .250, .040, .008), LEATHER_I, tr(x, 0, .022), flat=True)
    for x in (-.110, .110):
        add(k.block(.050, .200, .050, .008), LEATHER, tr(x, 0, .046), flat=True)
    add(k.block(.600, .020, .070, .005), IRON, tr(0, -.168, -.030), flat=True)
    for x in (-.24, .24):
        add(k.block(.022, .110, .016, .003), IRON, tr(x, -.125, .012), flat=True)
    for i in range(5):
        name = f"_shells[{i}]"
        s = b.bone(name)
        place = b.mat("_rack").inverted() @ b.mat(name)
        for y in (-.085, .085):
            add(vm.torus(.0510, .0085, 10, 4), IRON_I, place @ tr(0, y, 0))
        body, tip = shell_mesh()
        b.add(body, BRASS, s, at=name)
        b.add(tip, GOLD, s, at=name)
    body, tip = shell_mesh(8)
    lo = b.bone("_loader")
    m = tr(0, -.045, 0) @ rot(x=90) @ scl(.80, .80, .80)
    b.add(body, BRASS, lo, at="_loader", local=m)
    b.add(tip, GOLD, lo, at="_loader", local=m)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    for s, side in ((1, "l"), (-1, "r")):
        leg(b, "leg_" + side, s)
    coat_tails(b, hips)
    body(b, hips, torso)
    epaulettes(b, torso)
    for s in (1, -1):
        sleeve(b, s)
    cannon(b, torso)
    rack(b)
    head(b, torso)
