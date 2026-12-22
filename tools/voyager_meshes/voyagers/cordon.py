"""Cordon, Warden (Halcyon): the station security officer behind a door-size shield.

Made by Opus 5.6 (Dec 2026): tall and very upright, in white security plate
over a navy pressure suit. A sealed helmet whose only opening is one lit
visor line, under a heavy brow, with a keeled face plate and a team light
along the crest; a sash of teal and white cordon tape from the shoulder to the
hip; a gold officer's badge; the Evacuation Charter as a small bound book on
the belt; two coat tails and a hard-light generator behind. The riot shield is
folded like a corridor door: a white frame round navy panels, a long viewport,
the teal bar, Halcyon's wings, a striped foot, and a tether reel on its rim
with the hook hanging under it. The hard-light outline is its own node, so it
grows on a cast. The left arm bends at a real elbow to the shield's handle.
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

HULL = "hull+ink"
PAINT = "rgb:FFFFFF+ink"  # colored per vertex, so every paint shares a surface
SMALL = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal+ink"

NAVY = "33465E"
DEEP = "22303F"
PANEL = "44678A"
SLATE = "5C7C90"
WHITE = "E8EEF0"
TEAL = "42BFAE"
GOLD = "D2A04A"
STEEL = "9AA7B0"
IRON = "4B5661"
BLACK = "161C24"

BODY = k.Skin([(.765, .110, .100), (.725, .190, .135), (.665, .238, .160), (.58, .248, .176), (.47, .236, .172), (.35, .204, .154),
               (.23, .184, .142), (.11, .190, .142), (.0, .198, .146)], 2.6)
HELM = k.Skin([(.168, .080, .096), (.135, .118, .140), (.085, .143, .168), (.030, .150, .177), (-.030, .149, .175), (-.080, .141, .164), (-.128, .120, .138)], 2.3)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


class Kit:
    """Adds pieces to one node with one weight rule."""

    def __init__(self, b, at, weights, base=None):
        self.b, self.at, self.w, self.base = b, at, weights, base

    def __call__(self, bm, role, local=None, hexa=None, weights=None, **kw):
        if hexa:
            kw["color"] = flat(hexa)
        if self.base:
            local = self.base @ local if local else self.base
        self.b.add(bm, role, self.w if weights is None else weights, at=self.at, local=local, **kw)

    def plate(self, bm, role, local=None, **kw):
        self(bm, role, local, flat=True, **kw)

    def lit(self, bm, role, local=None, **kw):
        self(bm, role, local, ao=False, **kw)


def edge(skin, a, ys, lift, r=.007, n=0):
    """A bead round a sheet that spans -a..a at each y."""
    pts = [skin.around(-x, y, lift)[0] for x, y in zip(a, ys)]
    pts += [skin.around(lerp(-a[-1], a[-1], i / (n + 1)), ys[-1], lift)[0] for i in range(1, n + 1)]
    pts += [skin.around(x, y, lift)[0] for x, y in zip(a[::-1], ys[::-1])]
    return vm.tube(pts, r, 5)


# ------------------------------------------------------------------ helmet

def face_point(yaw, t, lift=0.0):
    """On the face plate: t 0 under the visor, 1 at the jaw. A sharp keel
    down the middle, the jaw rising toward the ears."""
    y = lerp(-.026, -.158, t) + .050 * smoothstep(24, 80, abs(yaw)) * t
    rx, rz = HELM.section(max(y, -.128))
    a = math.radians(yaw)
    keel = .034 * max(0.0, 1.0 - abs(yaw) / 30.0) * (.55 + .45 * math.sin(math.pi * min(1.0, t * 1.1)))
    tuck = 1.0 - .10 * smoothstep(.55, 1.0, t)
    return Vector(((rx + .015 + lift) * tuck * math.sin(a), y, ((rz + .015 + lift) * tuck + keel) * math.cos(a)))


def head(b):
    add = Kit(b, "head", b.bone("head"))
    # Neck bellows down into the collar.
    add(vm.loft([(-.215, .092, .092, 2, 0, -.014), (-.190, .104, .104, 2, 0, -.014), (-.165, .093, .093, 2, 0, -.012), (-.140, .105, .106, 2, 0, -.010), (-.105, .098, .100, 2, 0, -.006)],
                16, cap0=None, cap1=0), PAINT, hexa=DEEP)
    add(HELM.mesh(26, cap0=.42, cap1=0), HULL)
    # The visor: a black slot with one lit line.
    slot, _ = HELM.sheet(-84, 84, [.056, .012, -.032], .003, .006, 15)
    add(slot, SMALL, hexa=BLACK)
    line, _ = HELM.sheet([-60, -64, -60], [60, 64, 60], [.024, .010, -.004], .010, .006, 15)
    add.lit(line, "core")
    # A heavy brow, cut lower at the temples.
    a, ys = [54, 74, 86, 88], [.122, .098, .068, .046]
    brow, _ = HELM.sheet([-x for x in a], a, ys, .021, .026, 17)
    add(brow, HULL)
    add(vm.tube([HELM.around(x, .046, .020)[0] for x in range(-88, 89, 16)], .0075, 5), PAINT, hexa=SLATE)
    # The face plate, with two raked breather slots each side of the keel.
    yaws = [-84, -66, -48, -32, -18, -8, 0, 8, 18, 32, 48, 66, 84]
    mask, _ = k.shell([[tuple(face_point(y, j / 5)) for j in range(6)] for y in yaws], .018)
    add(mask, HULL)
    add(vm.tube([face_point(y, 1.0) for y in yaws], .0085, 5), PAINT, hexa=SLATE)
    muzzle, _ = k.shell([[tuple(face_point(q * w, t, .007)) for t, w in ((.10, .55), (.30, 1.0), (.62, .85), (.96, .55))] for q in (-15, -7.5, 0, 7.5, 15)], .012)
    add(muzzle, PAINT, hexa=SLATE)
    for s in (-1, 1):
        for i in range(3):
            y0 = 24 + i * 11
            pts = [face_point(s * (y0 + 6 * (t - .3)), t, .002) for t in (.24, .52, .84 - .10 * i)]
            add(k.sweep(pts, (1, 0, -.6 * s), [(-.0072, -.004), (.0072, -.004), (.0072, .004), (-.0072, .004)]), SMALL, hexa=BLACK)
        # Ear pods: slate housing, gold ring, teal lamp.
        pod = tr(.146 * s, .008, -.022) @ rot(z=-90 * s)
        add(vm.cylinder(.056, .050, .034, 14, .006), PAINT, pod, hexa=SLATE)
        add(vm.torus(.034, .006, 14, 5), METAL, pod @ tr(0, .034, 0), hexa=GOLD)
        add.lit(vm.ellipsoid(.018, .006, .018, 10, 4), "tint", pod @ tr(0, .035, 0))
    # Crest: a low fin from the brow to the nape, with the team light on top.
    def arc(r, lo, hi, n):
        return [(0, .012 + (.168 + r) * math.sin(math.radians(q)), -.002 + (.180 + r) * math.cos(math.radians(q))) for q in [lerp(lo, hi, i / n) for i in range(n + 1)]]
    top = arc(.034, 24, 186, 13)
    add.plate(k.sweep(top, (1, 0, 0), [k.chamfered(lerp(.034, .056, math.sin(math.pi * i / 12)), .046, .008) for i in range(14)]), PAINT, hexa=SLATE)
    add.lit(k.sweep(arc(.057, 32, 176, 12), (1, 0, 0), k.chamfered(.020, .014, .003)), "team", flat=True)
    # Nape guard: two lames over the back of the neck.
    for y0, y1, lift in ((-.040, -.105, .016), (-.092, -.158, .026)):
        g = []
        for i in range(11):
            q = lerp(98, 262, i / 10)
            g.append([tuple(HELM.around(q, max(y, -.128), lift + .012 * t)[0] + Vector((0, min(0.0, y + .128), 0))) for t, y in ((0, y0), (.5, (y0 + y1) / 2), (1, y1))])
        out, _ = k.shell(g, .012)
        add(out, HULL)
    # Officer's antenna on the right pod.
    add(vm.tube([(-.168, .030, -.036), (-.172, .120, -.052), (-.166, .215, -.076)], .005, 6, [.010, .007, .005]), "rgb:FFFFFF+metal", hexa=STEEL)


# ------------------------------------------------------------------ body

def tape_path():
    """The sash of cordon tape: points and outward directions, from the right
    shoulder down across the chest to the left hip and up the back."""
    pts = []
    for i in range(21):
        t = i / 20
        pts.append(BODY.around(lerp(-38, 78, t), lerp(.690, .175, t), .043))
    for q in (92, 106):
        pts.append(BODY.around(q, .165, .043))
    for i in range(21):
        t = i / 20
        pts.append(BODY.around(lerp(114, 214, t), lerp(.175, .690, t), .043))
    x = -.168
    pts += [(Vector((x, .748, -.090)), Vector((-.2, 1, -.6))), (Vector((x, .774, -.035)), Vector((-.2, 1, 0))), (Vector((x, .774, .030)), Vector((-.2, 1, 0))), (Vector((x + .012, .742, .100)), Vector((-.2, 1, .8)))]
    return pts + [pts[0]]


def body(b, hips, torso):
    waist = vm.split(torso, hips, .14, .20)
    add, top, low = Kit(b, "torso", waist), Kit(b, "torso", torso), Kit(b, "torso", hips)
    low(vm.loft([(-.135, .110, .100, 2.6), (-.07, .185, .140, 2.8), (.02, .198, .146, 2.7), (.10, .191, .143, 2.6)], 20, cap0=.4, cap1=None), PAINT, hexa=NAVY)
    add(BODY.mesh(24, cap0=.1), PAINT, hexa=NAVY)

    # Breastplate and backplate, each with a slate bead.
    ys = [.715, .665, .590, .500, .420, .372]
    a = [36, 52, 62, 64, 61, 50]
    plate, _ = BODY.sheet([-x for x in a], a, ys, .020, .028, 15)
    top(plate, HULL)
    top(edge(BODY, a, ys, .019, .008, 5), PAINT, hexa=SLATE)
    back, _ = BODY.sheet([180 - x for x in a], [180 + x for x in a], ys, .018, .026, 13)
    top(back, HULL)
    # Belly lames, front and back.
    for i, w in enumerate((44, 40, 36)):
        y = .322 - i * .050
        for turn in (0, 180):
            lame, _ = BODY.sheet(turn - w, turn + w, [y + .026, y, y - .020], .020 - .002 * i, .014, 9)
            add(lame, HULL if i % 2 == 0 else PAINT, hexa=None if i % 2 == 0 else SLATE)
    # Side straps with gold buckles.
    for s in (-1, 1):
        for y in (.455, .545):
            pts = [BODY.around(q * s, y, .014) for q in (58, 74, 90, 106, 122)]
            top(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .034, .012), PAINT, hexa=DEEP)
            p, n = BODY.around(84 * s, y, .018)
            top.plate(k.block(.030, .044, .014, .004), METAL, k.place(p, n), hexa=GOLD)

    # The officer's badge, low on the right breast.
    p, n = BODY.on(-.128, .520, .022)
    badge = k.place(p, n)
    crest = [(0, -.058), (.036, -.028), (.044, .026), (.022, .036), (0, .050), (-.022, .036), (-.044, .026), (-.036, -.028)]
    top.plate(k.plate(crest, .018, .004), METAL, badge, hexa=GOLD)
    top.plate(k.plate([(x * .62, y * .62) for x, y in crest], .028, .003), PAINT, badge, hexa=NAVY)
    top.lit(k.bar(.034, .007, .034), "tint", badge @ tr(0, .004, 0))
    # Status lights on the left breast.
    p, n = BODY.on(.130, .600, .022)
    f = k.place(p, n)
    top.plate(k.block(.090, .044, .014, .004), PAINT, f, hexa=DEEP)
    for i in range(3):
        top.lit(k.bar(.018, .022, .018), "tint", f @ tr(-.026 + .026 * i, 0, 0))

    # The sash: teal and white blocks of cordon tape.
    path = tape_path()
    for i in range(len(path) - 1):
        (p, n), (q, m) = path[i], path[i + 1]
        w = vm.rigid(torso) if min(p.y, q.y) > .32 else waist
        top(vm.ribbon([p, q], [n, m], .058, .012), SMALL, hexa=TEAL if i % 2 else WHITE, weights=w)
    p, n = BODY.around(-26, .637, .050)
    top.plate(k.block(.070, .020, .014, .004), METAL, k.place(p, n) @ rot(z=47), hexa=GOLD)

    # Collar the helmet turns in: open at the front, tall behind.
    ring = []
    for i in range(22):
        q = 2 * math.pi * i / 22
        up = .5 - .5 * math.cos(q)
        ring.append((.150 * math.sin(q), .752 + .052 * up, -.010 + .138 * math.cos(q)))
    top(k.sweep(ring, (0, 1, 0), [(-.040, -.026), (.020, .008), (.024, .018), (.014, .026), (-.040, .004)], close=True), HULL)
    top(vm.tube([(x * 1.03, y + .020, z * 1.03) for x, y, z in ring] + [(ring[0][0], ring[0][1] + .020, ring[0][2] * 1.03)], .007, 5), PAINT, hexa=SLATE)

    # Belt: the team light over dark webbing, a square buckle, pouches.
    add.lit(vm.band(.118, .150, .206, .158, 2.6, .020, 26), "team")
    add(vm.band(.056, .118, .212, .164, 2.6, .024, 26), PAINT, hexa=DEEP)
    add.plate(k.block(.088, .080, .026, .008), METAL, tr(0, .090, .164), hexa=GOLD)
    add.plate(k.block(.056, .048, .018, .005), HULL, tr(0, .090, .176))
    for q in (34, -96, 100, -128, 132):
        p, n = BODY.around(q, .066, .038)
        f = k.place(p, n)
        low.plate(k.block(.074, .096, .044, .009), PAINT, f, hexa=SLATE)
        low.plate(k.block(.080, .036, .050, .007), PAINT, f @ tr(0, .034, 0), hexa=DEEP)
        low.plate(k.bar(.016, .020, .010), METAL, f @ tr(0, .014, .024), hexa=GOLD)

    # The hard-light generator on the back: a hexagon cell in a white case.
    case = tr(0, .555, -.208)
    top.plate(k.block(.250, .290, .076, .016, (.86, .8)), HULL, case)
    hexa = [(.078 * math.sin(math.radians(60 * i)), .078 * math.cos(math.radians(60 * i))) for i in range(6)][::-1]
    top.plate(k.plate(hexa, .030, .006), PAINT, case @ tr(0, .016, -.040), hexa=DEEP)
    top.lit(k.plate([(x * .66, y * .66) for x, y in hexa], .034, .004), "tint", case @ tr(0, .016, -.044), flat=True)
    top.lit(k.block(.170, .024, .020, .004), "team", case @ tr(0, .118, -.032), flat=True)
    for s in (-1, 1):
        top.plate(k.block(.040, .230, .056, .010), PAINT, case @ tr(.138 * s, -.010, .004), hexa=SLATE)
        for i in range(3):
            top.plate(k.bar(.026, .012, .010), SMALL, case @ tr(.138 * s, -.060 + i * .030, -.027), hexa=BLACK)
    for i in range(3):
        top.plate(k.bar(.110, .010, .012), SMALL, case @ tr(0, -.092 - i * .020, -.036), hexa=BLACK)
    # Its cable runs over the left shoulder toward the shield arm.
    add(vm.tube([(.120, .640, -.225), (.165, .735, -.200), (.205, .765, -.110), (.245, .745, -.030)], .013, 6), PAINT, hexa=DEEP)
    # A shock baton across the back of the belt.
    rod = tr(-.150, .020, -.196) @ rot(z=-90)
    low(vm.cylinder(.017, .017, .190, 8, .003), PAINT, rod, hexa=BLACK)
    low(vm.cylinder(.012, .012, .120, 8, .003), METAL, rod @ tr(0, .185, 0), hexa=STEEL)
    low(vm.cylinder(.022, .022, .014, 8, .003), METAL, rod @ tr(0, .180, 0), hexa=GOLD)


def tails(b, hips, legs):
    """Two coat tails, split up the middle, one behind each leg."""
    for name, s, thigh in (("_tail_l", 1, legs[0]), ("_tail_r", -1, legs[1])):
        swing = b.bone(name)

        def at(u, t, off=0.0):
            q = math.radians(lerp(6, 104 - 14 * t, u))
            r = 1.0 + .16 * t + .020 * t * math.cos(u * 12)
            drop = lerp(.075, -.500 + .16 * u, t)
            return (s * math.sin(q) * (.208 * r + off), drop, -math.cos(q) * (.162 * r + .040 * t + off))

        def rule(co):
            up = smoothstep(.0, .075, co[1])
            leg = (1 - up) * smoothstep(.0, -.25, co[1]) * .62
            return {hips: up, swing: 1 - up - leg, thigh: leg}
        add = Kit(b, "hips", rule)
        out, back = k.shell([[at(i / 9, j / 7) for j in range(8)] for i in range(10)], .012)
        add(out, PAINT, hexa=NAVY)
        add(back, PAINT, hexa=TEAL)
        hem = [at(0, j / 7) for j in range(8)] + [at(i / 9, 1) for i in range(1, 9)] + [at(1, j / 7) for j in reversed(range(8))]
        add(vm.tube(hem, .0085, 4), PAINT, hexa=WHITE)
        # Cordon stripes above the hem.
        for i in range(5):
            u = .10 + i * .17
            quad = [Vector(at(u + du, t, .006)) for du, t in ((.0, .92), (.09, .92), (.15, .76), (.06, .76))]
            mid = sum(quad, Vector()) / 4
            n = Vector((mid.x, 0, mid.z)).normalized()
            pts = [q + n * d for q in quad for d in (.002, -.010)]
            add.plate(k.shard(pts, 0), SMALL, hexa=TEAL)


def charter(b):
    """The Evacuation Charter: a pocket book, chained to the belt."""
    n = Vector((-.62, 0, .78))
    face = tr(-.012, -.115, .016) @ k.place((0, 0, 0), n)
    add = Kit(b, "_charter", b.bone("_charter"), face)
    add.plate(k.block(.098, .128, .030, .003), PAINT, hexa="F1E9D2")
    for z in (-.017, .017):
        add.plate(k.block(.108, .138, .008, .003), PAINT, tr(0, 0, z), hexa=TEAL)
    add.plate(k.block(.014, .138, .042, .004), PAINT, tr(-.052, 0, 0), hexa=TEAL)
    for x in (-.044, .044):
        for y in (-.058, .058):
            add.plate(k.block(.024, .024, .046, .003), METAL, tr(x, y, 0), hexa=GOLD)
    add.plate(k.plate([(-.020, .0), (0, -.026), (.020, .0), (0, .026)], .012, .002), METAL, tr(0, .006, .022), hexa=GOLD)
    for x in (-.030, .030):
        add(vm.tube([(x, .062, 0), (x * .8, .092, 0), (x * .5, .125, -.006)], .006, 5), METAL, hexa=GOLD)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.50, -.93)
    knee = vm.split(thigh, shin, -.50, .14)
    add, up, low = Kit(b, name, knee), Kit(b, name, thigh), Kit(b, name, shin)
    rings = [(.045, .100, .112), (-.08, .106, .116), (-.24, .097, .106), (-.38, .086, .094), (-.445, .086, .094), (-.470, .076, .084), (-.500, .086, .094), (-.530, .076, .084),
             (-.560, .086, .094), (-.70, .080, .088)]
    add(vm.loft([(y, x, z, 2.3) for y, x, z in rings], 16, cap0=.4, cap1=None), PAINT, hexa=NAVY)
    sk = k.Skin(rings, 2.3)
    # Thigh plate: outside and front, on a dark strap.
    a0, a1 = (-46, 118) if side > 0 else (-118, 46)
    ys = [-.070, -.15, -.24, -.33, -.385]
    out, _ = sk.sheet([a0 * .7, a0, a0, a0, a0 * .6], [a1 * .7, a1, a1, a1, a1 * .6], ys, .016, .020, 11)
    up(out, HULL)
    up(vm.band(-.262, -.226, .116, .126, 2.3, .010, 16), PAINT, hexa=DEEP)
    p, n = sk.around(66 * side, -.244, .024)
    up.plate(k.block(.036, .044, .012, .004), METAL, k.place(p, n), hexa=GOLD)
    # Knee: a pointed cup over a slate one.
    kn = Kit(b, name, vm.split(thigh, shin, -.50, .05))
    cup = [(-.052, -.052), (0, -.082), (.052, -.052), (.066, .010), (.046, .066), (-.046, .066), (-.066, .010)]
    kn.plate(k.plate(cup, .034, .010), PAINT, tr(0, -.500, .088), hexa=SLATE)
    kn.plate(k.shard(k.slate([(x * .78, y * .78) for x, y in cup], .030, .0, (0, -.008, .044)), .004), HULL, tr(0, -.498, .100))
    # Greave with a ridge, and a slate calf band.
    g = k.Skin([(-.86, .078, .092), (-.74, .088, .098), (-.63, .092, .100), (-.57, .084, .092)], 2.2)

    def shin_at(q, y):
        p, n = g.around(q, y, .014)
        return p + n * .020 * max(0.0, 1 - abs(q) / 26)
    out, _ = k.shell([[tuple(shin_at(q, y)) for y in (-.570, -.625, -.72, -.80, -.862)] for q in (-84, -62, -40, -20, 0, 20, 40, 62, 84)], .018)
    low(out, HULL)
    low(vm.band(-.690, -.655, .096, .106, 2.2, .012, 16), PAINT, hexa=DEEP)
    low.lit(k.bar(.012, .070, .012), "tint", tr(0, -.760, .128) @ rot(x=3), flat=True)
    # Tall mag boots with white toe caps.
    k.boot(b, name, shin, -1.02, PAINT, sole="rgb:FFFFFF+ink", w=1.12, length=1.02, top=.26, shaft=1.14, segs=16)
    for piece, hx in zip(b.pieces[-2:], (SLATE, BLACK)):
        piece["color"] = flat(hx)
    low(vm.sphere_patch(.088, -90, 90, 4, 82, 12, 5, ry=.066, rz=.096, center=(0, -.994, .098)), HULL)
    for s in (-1, 1):
        low.plate(k.block(.022, .046, .110, .007), PAINT, tr(.084 * s, -.965, .006), hexa=DEEP)


def pauldron(add, side, big):
    """Three lames over a shoulder, built upright round the shoulder joint."""
    def at(j, q, e, lift=0.0):
        r = (.128 + .010 * j) * big + lift
        w = math.radians(q)
        return Vector((side * (math.cos(w) * r * math.cos(math.radians(e)) - .012), .012 - .036 * j + r * .88 * math.sin(math.radians(e)), math.sin(w) * r * 1.10 * math.cos(math.radians(e))))
    for j, es in enumerate(((84, 60, 34, 8), (30, 8, -14), (20, -2, -22))):
        g = [[tuple(at(j, lerp(-112, 112, i / 12), e)) for e in es] for i in range(13)]
        out, _ = k.shell(g, .015)
        add(out, HULL if j != 1 else PAINT, hexa=None if j != 1 else SLATE)
        rim = [at(j, lerp(-112, 112, i / 12), es[-1], .001) for i in range(13)]
        if j == 2:
            add.lit(vm.tube(rim, .010, 5), "team")
        else:
            add(vm.tube(rim, .007, 5), PAINT, hexa=SLATE if j == 0 else DEEP)
    # Rank: cordon stripes painted on the cap.
    for i in range(4):
        q = -44 + i * 22
        rows = [[tuple(at(0, q + dq + 14 * t, lerp(17, 48, t), .0045)) for t in (0, .33, .67, 1)] for dq in (0, 6, 12)]
        out, _ = k.shell(rows, .012)
        add(out, SMALL, hexa=TEAL)


def sleeve(rings):
    return vm.loft([(y, r, r * d, 2.2) for y, r, d in rings], 14, cap0=.5, cap1=None)


def bracer(add, y0, y1, side, flip=1):
    """Forearm plate from the elbow to the wrist, with a wrist screen."""
    n = 5
    prof = [(lerp(y0, y1, i / (n - 1)), lerp(.074, .062, i / (n - 1)) + (.008 if i == 1 else 0)) for i in range(n)]
    add.plate(k.sweep([(0, y, 0) for y, _ in prof], (1, 0, 0), [k.chamfered(2 * r, 2.1 * r, r * .62) for _, r in prof]), HULL)
    for y, r in ((y0 + .004, .079), (y1 + .010, .066)):
        add.plate(k.sweep([(0, y + .012, 0), (0, y - .012, 0)], (1, 0, 0), k.chamfered(2 * r, 2.1 * r, r * .62)), PAINT, hexa=SLATE)
    f = tr(.070 * side, lerp(y0, y1, .5), 0) @ rot(y=90 * side)
    add.plate(k.block(.066, .110, .018, .006), PAINT, f, hexa=DEEP)
    add.lit(k.block(.044, .052, .016, .003), "tint", f @ tr(0, .018, .006), flat=True)
    for i in range(2):
        add.plate(k.bar(.040, .010, .014), SMALL, f @ tr(0, -.026 - i * .016, .004), hexa=GOLD)


def arm_right(b):
    name, side = "arm_r", -1
    upper, fore = b.arm(name, -.300)
    add, up, low = Kit(b, name, vm.split(upper, fore, -.30, .11)), Kit(b, name, upper), Kit(b, name, fore)
    add(sleeve([(.030, .074, 1.05), (-.03, .084, 1.05), (-.12, .078, 1.05), (-.20, .070, 1.05), (-.250, .070, 1.05), (-.275, .061, 1.05), (-.300, .070, 1.05), (-.325, .061, 1.05),
                (-.350, .068, 1.05), (-.42, .060, 1.05), (-.55, .050, 1.05)]), PAINT, hexa=NAVY)
    pauldron(up, side, 1.0)
    low.plate(k.shard(k.slate([(-.038, -.050), (.038, -.050), (.050, .010), (.030, .050), (-.030, .050), (-.050, .010)], .026, .0, (0, 0, .036)), .005), HULL,
              tr(0, -.302, -.064) @ rot(y=180))
    bracer(low, -.375, -.545, side)
    # The open hand that steers the hard light: an emitter on its back.
    hand = tr(0, -.565, 0)
    low(k.open_hand(side, .9, 1.22), PAINT, hand, hexa=DEEP)
    low.plate(k.block(.020, .070, .078, .007), HULL, hand @ tr(.030 * side, -.052, 0))
    low.lit(vm.cylinder(.017, .014, .012, 10), "tint", hand @ tr(.040 * side, -.052, 0) @ rot(z=-90 * side))


def arm_left(b):
    """The shield arm: the shoulder plates follow arm_l, the arm itself two
    joints that the script keeps on the shield's handle."""
    upright = b.mat("arm_l").inverted() @ tr(*b.pos("arm_l"))
    pauldron(Kit(b, "arm_l", b.bone("arm_l"), upright), 1, 1.0)
    r, f = b.bone("_reach_l"), b.bone("_fore_l")
    up, low = Kit(b, "_reach_l", r), Kit(b, "_fore_l", f)
    up(vm.ellipsoid(.084, .084, .084, 12, 8), PAINT, hexa=NAVY)
    up(sleeve([(.0, .080, 1.0), (-.08, .078, 1.0), (-.17, .070, 1.0), (-.22, .068, 1.0), (-.245, .060, 1.0), (-.270, .066, 1.0), (-.300, .058, 1.0)]), PAINT, hexa=NAVY)
    up(vm.ellipsoid(.066, .066, .066, 12, 8), PAINT, tr(0, -.300, 0), hexa=NAVY)
    low(sleeve([(.0, .060, 1.0), (-.03, .068, 1.0), (-.06, .060, 1.0), (-.12, .062, 1.0), (-.27, .050, 1.0)]), PAINT, hexa=NAVY)
    bracer(low, -.085, -.255, 1)
    # Elbow cup on the outside of the bend.
    e = (b.mat("_fore_l").inverted() @ b.pos("_reach_l") + Vector((0, -.33, 0)) * .9)
    out = -Vector((0, e.y, e.z)).normalized()
    low.plate(k.shard(k.slate([(-.042, -.050), (.042, -.050), (.052, .010), (.030, .052), (-.030, .052), (-.052, .010)], .030, .0, (0, 0, .042)), .005), HULL,
              k.place(out * .052, out))
    return f


# ------------------------------------------------------------------ the shield

FOLD, SLOPE = .185, .48


def back_of(x):
    """How far the shield's wings fold back at x."""
    return -max(0.0, abs(x) - FOLD) * SLOPE


def across(x0, x1, y0, y1, z, thick, cut=0.0, flare=0.0):
    """A strip across the shield between x0 and x1, y0 to y1, that follows its
    folds, `z` in front of it. `cut` takes the corners off."""
    xs = sorted({x0, x1} | {x for x in (-FOLD, FOLD) if x0 < x < x1} | ({x0 + cut, x1 - cut} if cut else set()))
    mid, half = (y0 + y1) / 2, (y1 - y0) / 2
    secs = []
    for x in xs:
        h = half - (cut if cut and (x == x0 or x == x1) else 0.0)
        secs.append([(-h, thick / 2), (-h, -thick / 2), (h, -thick / 2), (h, thick / 2)])
    pts = [(x, mid, back_of(x) + z - thick / 2) for x in xs]
    bm = k.sweep([pts[0]] + pts[1:], (0, 1, 0), secs)
    return bm


def folded(bm, z=0.0):
    """Bends a flat piece back with the shield's wings."""
    return vm.deform(bm, lambda co: Vector((co.x, co.y, co.z + z + back_of(co.x))))


def loop_of(w, h, c, z):
    """The shield's outline as points: corners cut, split at the folds."""
    x, y = w / 2, h / 2
    pts = [(x, -y + c), (x, 0), (x, y - c), (x - c, y), (FOLD, y), (-FOLD, y), (-x + c, y), (-x, y - c), (-x, 0), (-x, -y + c), (-x + c, -y), (-FOLD, -y), (FOLD, -y), (x - c, -y)]
    return [(px, py, back_of(px) + z) for px, py in pts]


def shield(b):
    add = Kit(b, "_shield", b.bone("_shield"))
    # Core slab, the white frame and its raised rim.
    add.plate(across(-.310, .310, -.775, .775, .014, .042, .070), PAINT, hexa=PANEL)
    add.plate(k.sweep(loop_of(.600, 1.530, .068, .0), (0, 0, 1), [(-.036, -.022), (.030, -.022), (.036, -.014), (.036, .014), (.028, .024), (-.036, .024)], close=True), HULL)
    # Ribs along the folds, so the three panels read as a door.
    for s in (-1, 1):
        add.plate(k.block(.030, .740, .040, .009), HULL, tr(FOLD * s, -.085, .010), ao=False)
    add.plate(across(-.290, .290, .262, .300, .034, .030), HULL)
    add.plate(across(-.290, .290, -.470, -.432, .034, .030), HULL)
    # Viewport: smoked glass in a slate frame, with two glints.
    add.plate(across(-.262, .262, .428, .652, .030, .024, .030), PAINT, hexa=SLATE)
    add.plate(across(-.236, .236, .456, .624, .036, .024, .022), "rgb:FFFFFF+metal", color=k.fade("0E1620", "3A5B70", .45, .63, 1))
    for x, w in ((-.105, .016), (-.075, .007)):
        add.lit(k.shard([(x + dx + e, y, z) for dx, y in ((-.030, .470), (.030, .610)) for e in (0, w) for z in (.034, .039)], 0), SMALL, hexa="A9C6D2", flat=True)
    # The teal bar.
    add.plate(across(-.232, .232, .318, .404, .030, .022, .018), PAINT, hexa=DEEP)
    add.lit(across(-.212, .212, .336, .386, .040, .022, .012), "tint", flat=True)
    # The team light along the top, on the face and over the edge.
    add.lit(across(-.236, .236, .728, .752, .034, .030, .008), "team", flat=True)
    add.lit(across(-.220, .220, .768, .786, .016, .034, .006), "team", flat=True)
    # Halcyon's wings round a hexagon cell.
    for s in (-1, 1):
        for j, wing in enumerate(([(.040, .010), (.090, .034), (.150, .092), (.156, .124), (.096, .090), (.040, .050)],
                                  [(.044, -.020), (.090, -.004), (.142, .040), (.150, .070), (.092, .026), (.044, .004)],
                                  [(.034, -.052), (.074, -.040), (.122, -.006), (.130, .020), (.082, -.012), (.038, -.026)])):
            pts = [(x * s * 1.10, y * 1.25 - .06) for x, y in wing]
            add.plate(k.plate(pts[::s], .018, .003), METAL if j != 1 else HULL, tr(0, 0, .018), hexa=GOLD if j != 1 else None)
    hexa = [(.060 * math.sin(math.radians(60 * i)), .060 * math.cos(math.radians(60 * i))) for i in range(6)][::-1]
    add.plate(k.plate(hexa, .026, .005), METAL, tr(0, -.065, .020), hexa=GOLD)
    add.lit(k.plate([(x * .62, y * .62) for x, y in hexa], .036, .003), "tint", tr(0, -.065, .020), flat=True)
    # Unit number, small, under the wings: two bars and a block.
    for x, w in ((-.050, .014), (-.026, .014), (.022, .054)):
        add.plate(k.bar(w, .036, .012), SMALL, tr(x, -.290, .016), hexa=WHITE)
    # Side panels: two cut-outs each, with bolts.
    for s in (-1, 1):
        wing = tr(.240 * s, 0, back_of(.240) + .016) @ rot(y=math.degrees(math.atan(SLOPE)) * s)
        for y0, y1 in ((-.400, -.180), (-.140, .220)):
            add.plate(k.block(.062, y1 - y0, .014, .005), PAINT, wing @ tr(0, (y0 + y1) / 2, 0), hexa=SLATE)
    # The striped foot: a steel kick plate with cordon tape painted across.
    add.plate(across(-.262, .262, -.716, -.486, .028, .020, .020), PAINT, hexa=WHITE)
    for i in range(5):
        x = -.250 + i * .110
        quad = [(x - .020, -.700), (x + .036, -.700), (x + .090, -.502), (x + .034, -.502)]
        # Split at the folds, so a stripe lies flat on each panel.
        for lo, hi in ((-.262, -FOLD), (-FOLD, FOLD), (FOLD, .262)):
            piece = clip(clip(quad, lo, 1), hi, -1)
            if len(piece) >= 3:
                pts = [(px, py, back_of(px) + z) for px, py in piece for z in (.020, .031)]
                add.plate(k.shard(pts, 0), SMALL, hexa=TEAL)
    # Emitters at the corners: they flare with the outline.
    for x in (-.272, .272):
        for y in (-.712, .712):
            f = tr(x, y, back_of(x) + .012) @ rot(y=math.degrees(math.atan(SLOPE)) * (1 if x > 0 else -1))
            add.plate(k.block(.058, .078, .050, .010), PAINT, f, hexa=SLATE)
            add.lit(k.block(.028, .044, .060, .005), "var:_light_mat", f, flat=True)
    for y in (-.30, .16):
        for s in (-1, 1):
            add(vm.ellipsoid(.013, .013, .009, 8, 4), METAL, tr(FOLD * s, y, .031), hexa=GOLD)

    # The back: cross ribs, the generator pads and the handle.
    for y in (.590, -.060, -.560):
        add.plate(across(-.280, .280, y - .028, y + .028, -.026, .026), PAINT, hexa=SLATE)
    add.lit(across(-.200, .200, .640, .664, -.030, .012), "team", flat=True)
    add.plate(k.block(.180, .260, .040, .010), PAINT, tr(0, -.310, -.042), hexa=DEEP)
    add.lit(k.block(.120, .030, .050, .005), "tint", tr(0, -.250, -.042), flat=True)
    for i in range(3):
        add.plate(k.bar(.120, .012, .052), SMALL, tr(0, -.315 - i * .030, -.040), hexa=SLATE)
    gy, gz = .30, -.115
    add(vm.tube([(0, gy - .150, -.030), (0, gy - .135, gz + .012), (0, gy - .110, gz), (0, gy + .110, gz), (0, gy + .135, gz + .012), (0, gy + .150, -.030)], .017, 8), PAINT, hexa=BLACK)
    for y in (gy - .150, gy + .150):
        add.plate(k.block(.080, .056, .024, .006), METAL, tr(0, y, -.034), hexa=STEEL)
    # The fist, closed round the handle (the script holds it there until he falls).
    Kit(b, "_fist_l", b.bone("_fist_l"))(k.fist(-1, .020), PAINT, rot(x=90) @ rot(z=-20) @ vm.scl(1.28, 1.28, 1.28), hexa=DEEP)

    # Tether reel on the rim: two flanges, wound line, a crank.
    reel = tr(.335, .450, -.066) @ rot(z=-90)
    add.plate(k.block(.074, .120, .050, .010), PAINT, tr(.300, .450, -.066), hexa=DEEP)
    add(vm.lathe([(.052, .010), (.060, .020), (.052, .030), (.060, .040), (.052, .050), (.060, .060), (.052, .070)], 16), SMALL, reel, hexa=TEAL)
    for y in (.0, .066):
        add.plate(k.gear(.096, .034, 8, .014, .010), METAL, reel @ tr(0, y + .006, 0) @ rot(x=90), hexa=STEEL)
    add.lit(vm.torus(.074, .008, 18, 5), "tint", reel @ tr(0, .078, 0))
    add(vm.cylinder(.036, .030, .026, 12, .004), METAL, reel @ tr(0, .070, 0), hexa=GOLD)
    hook = Kit(b, "_hook", b.bone("_hook"))
    hook(vm.tube([(-.012, .020, 0), (0, -.030, 0), (0, -.085, 0)], .007, 5), SMALL, hexa=TEAL)
    hook(vm.cylinder(.014, .020, .040, 8, .003), METAL, tr(0, -.125, 0), hexa=GOLD)
    claw = [(.030 * math.sin(math.radians(q)), -.158 + .034 * math.cos(math.radians(q)), 0) for q in range(0, 271, 30)]
    hook(vm.tube(claw, .009, 5, [.010] * 8 + [.007, .004]), METAL, hexa=STEEL)


def clip(poly, x, keep):
    """The part of a 2D polygon right (keep 1) or left (keep -1) of x."""
    out = []
    for i, p in enumerate(poly):
        q = poly[(i + 1) % len(poly)]
        a, c = (p[0] - x) * keep, (q[0] - x) * keep
        if a >= 0:
            out.append(p)
        if (a > 0 > c) or (a < 0 < c):
            t = a / (a - c)
            out.append((x, lerp(p[1], q[1], t)))
    return out


def outline(b):
    """The hard light: a thin bright blade all round the shield."""
    add = Kit(b, "_light", b.bone("_light"))
    add.lit(k.sweep(loop_of(.700, 1.620, .080, -.004), (0, 0, 1), [(-.020, 0), (0, -.012), (.020, 0), (0, .012)], close=True), "var:_light_mat", flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = (b.leg("leg_l", -.50, -.93)[0], b.leg("leg_r", -.50, -.93)[0])
    body(b, hips, torso)
    tails(b, hips, legs)
    charter(b)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm_right(b)
    arm_left(b)
    head(b)
    shield(b)
    outline(b)
