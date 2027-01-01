"""Sapper, Fighter (Drifters): the lanky demolitionist who cracks stations open.

Made by Opus 5.6 (Dec 2026): a long, narrow man in a stitched burnt-orange
blast suit over soot black. A sealed bomb-disposal helmet with a thick bolted
face plate, one glowing slit and a headlamp, sunk into a tall padded collar.
Warning tape round the arms and thighs, a bandolier of four charges with red
lights, a rack of blasting tubes and a coil of cord on his back, his woven
blast mat rolled on the left forearm. The breaching hammer has a long haft, a
plunger T-grip at the end and a two-faced steel head with a shaped-charge cone
in each face, so it reads the same however he swings it.
"""

import math

import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k
from voyagers.b11kit import (BLACK, IRON, IRON_I, PAINT, PAINT_I, STEEL, STEEL_I, YELLOW, adder, along, bolts, flat, hazard, rolls, stripes, tape)

SUIT, SOOT, SOOT_S, UNDER = "hull+ink", "trim+ink", "trim", "paint2+ink"
SLIT, BLINK, LAMP, FACE = "var:_glow_mat", "var:_blink_mat", "var:_lamp_mat", "var:_hammer_head_mat"
CORD, LEATHER = "D9CDA8", "6A4024"

BODY = k.Skin([(.770, .085, .085), (.735, .150, .115), (.680, .205, .138), (.580, .214, .152), (.460, .196, .148), (.340, .170, .134),
               (.230, .162, .126), (.120, .170, .130), (.000, .176, .134)], 2.5)
HELM = k.Skin([(.205, .096, .108), (.170, .132, .146), (.110, .156, .170), (.040, .162, .176), (-.030, .156, .170), (-.090, .136, .150)], 2.35)


# ------------------------------------------------------------------ head

def head(b, h, torso):
    add = adder(b, h, "head")
    add(HELM.mesh(30, cap0=.42, cap1=0), SUIT)
    # The face plate: a thick steel shield standing off the shell, with the slit.
    ys, a = [.118, .092, .070], [50, 58, 62]
    up, back = HELM.sheet([-v for v in a], a, ys, .030, .026, 13)
    add(vm.merge(up, back), SOOT_S)
    ys, a = [.026, -.010, -.050, -.086], [62, 60, 50, 36]
    low, back = HELM.sheet([-v for v in a], a, ys, .034, .030, 13)
    add(vm.merge(low, back), SOOT)
    slit, _ = HELM.sheet(-60, 60, [.074, .048, .022], .013, .010, 15)
    add(slit, SLIT, ao=False)
    for s in (-1, 1):
        # Hinge hubs that carry the plate, and a cooling tube down to the collar.
        p, n = HELM.around(74 * s, .048, .006)
        f = k.place(p, n)
        add(vm.moved(vm.cylinder(.052, .046, .034, 14, .007), rot(x=90)), STEEL_I, f)
        add(vm.moved(vm.cylinder(.024, .020, .014, 8, .003), rot(x=90)), PAINT, f @ tr(0, 0, .034), color=flat(YELLOW))
        add(vm.tube([HELM.around(d * s, y, r)[0] for d, y, r in ((80, .010, .030), (92, -.035, .046), (112, -.085, .040), (128, -.125, .020))], .015, 7), SOOT_S)
        for d, y in ((24, .101), (48, .097), (22, -.070), (50, -.014)):
            p, n = HELM.around(d * s, y, .034)
            add(bolts([k.place(p, n)], .0095, .007), STEEL)
        # Two filter cans at the jaw.
        p, n = HELM.around(24 * s, -.060, .036)
        f = k.place(p, n) @ rot(x=22)
        add(vm.moved(vm.cylinder(.030, .032, .040, 12, .005), rot(x=90)), STEEL_I, f)
        add(vm.moved(vm.cylinder(.021, .021, .004, 10), rot(x=90)), PAINT, f @ tr(0, 0, .040), color=flat(BLACK))
    # A nose ridge up the plate and a bar over the slit.
    add(vm.merge(*[vm.moved(k.block(.016, .046, .020, .004), k.place(*HELM.around(d, .048, .022))) for d in (-21, 21)]), SOOT_S, flat=True)
    # Two stitched ribs over the crown with a yellow stripe between them.
    for x, w, role, kw in ((-.050, .020, "hull", {}), (.050, .020, "hull", {}), (0, .046, PAINT, {"color": flat(YELLOW)})):
        pts = []
        for i in range(13):
            q = math.radians(lerp(38, 172, i / 12))
            y = .035 + (.192 if x == 0 else .180) * math.sin(q) ** .8
            pts.append((x, y, .186 * math.cos(q) * (1 if x == 0 else .96)))
        add(k.sweep(pts, (1, 0, 0), k.chamfered(w, .022, .006)), role, flat=True, **kw)
    # The headlamp on its bracket.
    f = tr(0, .172, .150) @ rot(x=72)
    add(k.block(.092, .040, .070, .010), SOOT_S, tr(0, .160, .128) @ rot(x=-18), flat=True)
    add(vm.cylinder(.040, .049, .058, 14, .006), STEEL_I, f)
    add(vm.ellipsoid(.040, .014, .040, 12, 6), LAMP, f @ tr(0, .056, 0), ao=False)
    # Team light: a bar down the back of the helmet.
    g = [[HELM.around(180 + d, y, .012)[0] for y in (.150, .100, .040, -.020)] for d in (-9, 0, 9)]
    add(k.shell(g, .012)[0], "team", ao=False)
    neck = vm.split(h, torso, -.100, .05)
    b.add(vm.loft([(-.060, .112, .120, 2.2), (-.100, .118, .124, 2.2), (-.150, .124, .128, 2.2)], 18, cap0=None, cap1=None), SOOT_S, neck, at="head")


# ------------------------------------------------------------------ body

def charge(add, m, w=1.0, light=True):
    """One satchel charge facing +Z: a black brick, tape, two caps, a red light."""
    m = m @ scl(w, w, w)
    add(k.block(.098, .074, .054, .009), SOOT_S, m, flat=True)
    add(k.block(.032, .080, .060, .005), PAINT, m @ tr(-.020, 0, 0), flat=True, color=flat(YELLOW))
    add(vm.moved(vm.cylinder(.016, .014, .012, 8, .003), rot(x=90)), STEEL, m @ tr(.024, 0, .025))
    add(vm.ellipsoid(.0125, .0125, .010, 8, 6), BLINK, m @ tr(.024, 0, .039), ao=False)


def body(b, hips, torso, legs):
    waist = vm.split(torso, hips, .12, .20)
    add = adder(b, waist, "torso")
    # Quilted suit in four stitched rolls over black trousers.
    add(rolls([(y, rx, rz, 2.5) for y, rx, rz in BODY.rings[1:-1]], 5, .017, 22, cap0=.3), SUIT)
    b.add(vm.loft([(.14, .158, .122, 2.5), (.04, .176, .134, 2.6), (-.05, .176, .136, 2.6), (-.11, .140, .120, 2.4)], 22, cap0=None, cap1=.5), SUIT, hips, at="torso")
    # The tall blast collar, open in front of the chin.
    g = []
    for i in range(21):
        d = lerp(-150, 150, i / 20) + 180
        up = lerp(.900, .800, smoothstep(95, 150, abs(d - 180)))
        g.append([(math.sin(math.radians(d)) * r * 1.03, y, math.cos(math.radians(d)) * r) for y, r in ((.700, .158), (lerp(.700, up, .5), .196), (up, .190))])
    out, lining = k.shell(g, .034)
    b.add(vm.merge(out, lining), SUIT, torso, at="torso")
    b.add(vm.tube([Vector(c[2]) + Vector((0, .002, 0)) for c in g], .019, 7), SOOT, torso, at="torso")
    b.add(vm.band(.725, .790, .150, .146, 2.2, .030, 22), SOOT_S, torso, at="torso")

    # Chest plate behind the bandolier.
    out, _ = BODY.sheet([-34, -40, -40, -30], [34, 40, 40, 30], [.665, .590, .500, .425], .030, .022, 11)
    b.add(out, UNDER, torso, at="torso")
    for s in (-1, 1):
        b.add(bolts([k.place(*BODY.around(d * s, y, .030)) for d, y in ((29, .640), (33, .455))], .010, .008), STEEL, torso, at="torso")

    # Bandolier: a wide strap, left shoulder to right hip and round the back.
    def on(x, y, lift, back=False):
        return BODY.on(x, y, lift, back)
    pts, nrm = [], []
    for x, y in ((.150, .700), (.105, .620), (.050, .530), (-.010, .440), (-.075, .345), (-.140, .255)):
        q, m = on(x, y, .040)
        pts.append(q); nrm.append(m)
    for x, y in ((-.170, .225), (-.100, .280), (0, .400), (.090, .540), (.150, .660)):
        q, m = on(x, y, .026, True)
        pts.append(q); nrm.append(m)
    q = Vector((.165, .752, -.02))
    pts.append(q); nrm.append(Vector((.25, 1, 0)))
    pts.append(pts[0]); nrm.append(nrm[0])
    add(vm.ribbon(pts, nrm, .070, .014), PAINT_I, color=flat(LEATHER))
    for x, y in ((.112, .632), (.046, .523), (-.022, .420), (-.094, .318)):
        q, m = on(x, y, .070)
        w = vm.pinned(waist, y)
        charge(lambda bm, role, local, **kw: b.add(bm, role, w, at="torso", local=local, **kw), k.place(q, m) @ rot(z=-33), 1.05)

    # Belt with the team light all round, buckle, pouches.
    add(vm.band(.175, .222, .184, .146, 2.5, .026, 26), SOOT)
    add(vm.band(.138, .176, .188, .150, 2.5, .026, 26), "team", ao=False)
    add(k.block(.100, .092, .030, .010), STEEL_I, tr(0, .180, .152), flat=True)
    add(stripes(.076, .050, 5, .010), PAINT, tr(0, .180, .166), color=flat(YELLOW))
    on_belt = vm.pinned(waist, .15)
    for d, w, h in ((62, .085, .110), (-64, .085, .110), (128, .100, .100)):
        q, m = BODY.around(d, .095, .042)
        b.add(k.block(w, h, .056, .010), SOOT, on_belt, at="torso", local=k.place(q, m), flat=True)
        b.add(k.block(w + .006, .036, .062, .007), PAINT, on_belt, at="torso", local=k.place(q + Vector((0, h * .34, 0)), m), flat=True, color=flat(LEATHER))

    # Groin flap: a padded tongue in front, hung between the legs.
    def rule(co):
        up, left = smoothstep(-.02, .14, co[1]), smoothstep(-.09, .09, co[0])
        low = (1 - up) * smoothstep(.05, -.22, co[1]) * .6
        return {hips: 1 - low, legs[0]: low * left, legs[1]: low * (1 - left)}
    rows = []
    for i in range(9):
        u = lerp(-1, 1, i / 8)
        col = []
        for j in range(9):
            t = j / 8
            puff = .014 * abs(math.sin(t * math.pi * 4))
            col.append((u * lerp(.115, .086, t), lerp(.150, -.235, t) - .012 * u * u, .158 + .030 * t - .030 * u * u + puff))
        rows.append(col)
    out, lining = k.shell(rows, .020)
    b.add(vm.merge(out, lining), UNDER, rule, at="torso")
    b.add(vm.tube([Vector(rows[0][j]) for j in range(9)] + [Vector(rows[i][8]) for i in range(1, 8)] + [Vector(rows[8][j]) for j in reversed(range(9))], .010, 5), SOOT_S, rule, at="torso")


def pack(b, torso):
    """The rack: four blasting tubes in two tiers and a coil of cord."""
    add = adder(b, torso, "torso")
    add(k.block(.300, .400, .040, .012), SOOT, tr(0, .490, -.178), flat=True)
    for y in (.330, .625):
        add(k.block(.330, .036, .150, .008), IRON_I, tr(0, y, -.235), flat=True)
    for i, x in enumerate((-.108, -.036, .036, .108)):
        z = -.246 - (.018 if i in (1, 2) else 0)
        c = vm.moved(vm.cylinder(.037, .037, .390, 10), tr(x, .290, z))
        add(c, PAINT_I, color=flat("C9B489"))
        add(vm.band(.420, .530, .039, .039, 2, .006, 10), PAINT, tr(x, 0, z), color=flat(YELLOW if i % 2 else "A63A22"))
        add(vm.cylinder(.030, .022, .030, 8), STEEL, tr(x, .678, z))
        add(vm.ellipsoid(.015, .015, .015, 6, 5), BLINK, tr(x, .716, z), ao=False)
    # Bare wires that join the caps.
    add(vm.tube([(-.108, .705, -.246), (-.072, .735, -.262), (-.036, .708, -.264), (0, .738, -.268), (.036, .708, -.264), (.072, .735, -.262), (.108, .705, -.246)], .006, 5),
        PAINT, color=flat("C9402C"))
    # Team light: a wide strip across the rack.
    add(k.block(.250, .034, .016, .004), "team", tr(0, .475, -.302), flat=True, ao=False)
    # A coil of detonating cord on the right, a hook on top.
    for i, z in enumerate((-.022, 0, .022)):
        add(vm.moved(vm.torus(.078 - .004 * (i % 2), .014, 14, 5), tr(-.196 + z, .440, -.200) @ rot(z=90)), PAINT if i != 1 else PAINT_I, color=flat(CORD))
    add(k.block(.080, .030, .036, .006), SOOT_S, tr(-.196, .515, -.200), flat=True)


# ------------------------------------------------------------------ limbs

def leg(b, name, s):
    thigh, shin = b.leg(name, -.50, -.93)
    knee = vm.split(thigh, shin, -.50, .13)
    limb = k.Skin([(.060, .092, .098), (-.120, .100, .106), (-.300, .090, .096), (-.440, .080, .086), (-.520, .074, .080), (-.640, .078, .084), (-.800, .070, .076)], 2.2)
    b.add(rolls([(y, rx, rz, 2.2) for y, rx, rz in limb.rings], 6, .014, 14, cap0=.4), SUIT, knee, at=name)
    tape(b, thigh, name, limb, -.262, -.318, .020, n=6)
    b.add(vm.band(-.262, -.252, .112, .118, 2.2, .024, 16), SOOT_S, thigh, at=name)
    # Knee guard and shin plate.
    b.add(k.shard(k.slate([(-.058, -.060), (.058, -.060), (.072, .010), (.046, .076), (-.046, .076), (-.072, .010)], .040, -.030, (0, .008, .052)), .006), SOOT,
          vm.split(thigh, shin, -.50, .05), at=name, local=tr(0, -.500, .082), flat=True)
    out, _ = limb.sheet([-46, -52, -44], [46, 52, 44], [-.590, -.700, -.800], .026, .020, 9)
    b.add(out, UNDER, shin, at=name)
    g = [[limb.around(d, y, .031)[0] for y in (-.615, -.690, -.770)] for d in (-7, 7)]
    b.add(k.shell(g, .008)[0], PAINT, shin, at=name, color=flat(YELLOW))
    k.boot(b, name, shin, -1.02, SOOT, toe=STEEL_I, w=1.10, length=1.08, top=.235, shaft=1.12)
    b.add(vm.band(-.822, -.782, .094, .100, 2.2, .022, 16), PAINT_I, shin, at=name, color=flat(LEATHER))
    if s > 0:
        # Pliers in a holster on the left thigh.
        f = tr(.108, -.170, .010) @ rot(y=90)
        b.add(k.block(.074, .110, .034, .008), SOOT_S, thigh, at=name, local=f, flat=True)
        for x in (-.014, .014):
            b.add(vm.tube([(x * .5, .040, .006), (x * 1.6, .085, .010), (x * 1.3, .128, .010)], .0095, 6), PAINT, thigh, at=name, local=f, color=flat("C9402C"))


def arm(b, name, s):
    upper, fore = b.arm(name, -.34)
    elbow = vm.split(upper, fore, -.34, .11)
    limb = k.Skin([(.050, .074, .078), (-.060, .082, .086), (-.200, .072, .076), (-.340, .062, .066), (-.460, .066, .070), (-.620, .056, .060)], 2.1)
    b.add(rolls([(y, rx, rz, 2.1) for y, rx, rz in limb.rings], 5, .013, 12, cap0=.6), SUIT, elbow, at=name)
    tape(b, upper, name, limb, -.182, -.232, .017, n=5)
    # Shoulder guard: two padded lames with the team light on the rim.
    for j, (y, r) in enumerate(((.030, .122), (-.040, .128))):
        g = []
        for i in range(11):
            q = math.radians(lerp(-105, 105, i / 10))
            g.append([(s * (math.cos(q) * r * math.cos(math.radians(e)) - .010), y + r * .82 * math.sin(math.radians(e)), math.sin(q) * r * 1.02 * math.cos(math.radians(e)))
                      for e in ((84, 56, 26, -6) if j == 0 else (22, 0, -26))])
        out, inner = k.shell(g, .018)
        b.add(vm.merge(out, inner), SUIT if j == 0 else UNDER, upper, at=name)
        b.add(vm.tube([c[-1] for c in g], .010, 6), "team" if j else SOOT_S, upper, at=name, ao=not j)
    # Gauntlet: a flared cuff and a hard outer plate.
    b.add(vm.loft([(-.420, .086, .090, 2.2), (-.445, .096, .100, 2.2), (-.540, .082, .086, 2.2), (-.640, .062, .066, 2.2), (-.668, .054, .056, 2.2)], 16, cap0=0, cap1=.3), SOOT, fore, at=name)
    b.add(vm.band(-.442, -.420, .100, .104, 2.2, .020, 16), PAINT, fore, at=name, color=flat(LEATHER))
    if s > 0:
        # The blast mat, rolled up and strapped along the forearm.
        f = tr(.112, -.440, 0)
        turns = [((.012 + .0042 * i) * math.cos(i * .7), (.012 + .0042 * i) * math.sin(i * .7)) for i in range(12)]
        b.add(vm.moved(vm.cylinder(.056, .056, .260, 12, .006), tr(0, -.130, 0)), PAINT_I, fore, at=name, local=f, color=flat("4A4335"))
        for y in (.129, -.137):
            b.add(vm.tube([(x, y, z) for x, z in turns], .005, 4), PAINT, fore, at=name, local=f, color=flat(CORD))
        for y in (-.090, 0, .090):
            b.add(vm.band(y - .012, y + .012, .061, .061, 2, .008, 12), STEEL if y == 0 else PAINT, fore, at=name, local=f, **({} if y == 0 else {"color": flat(YELLOW)}))
        b.add(k.open_hand(1, 1.25, 1.34), SOOT, fore, at=name, local=tr(0, -.665, -.012) @ rot(y=90))
    else:
        b.add(k.plate([(-.040, -.085), (.040, -.085), (.052, .040), (.034, .090), (-.034, .090), (-.052, .040)], .024, .006), UNDER, fore, at=name,
              local=tr(-.090, -.530, 0) @ rot(y=-90) @ rot(x=5), flat=True)
        b.add(bolts([tr(-.103, y, 0) @ rot(y=-90) for y in (-.470, -.590)], .011, .008), STEEL, fore, at=name)
        # A ball wrist, so the fist can turn with the haft.
        b.add(vm.ellipsoid(.046, .046, .046, 12, 8), SOOT_S, fore, at=name, local=tr(0, -.690, .030))
    return upper


# ------------------------------------------------------------------ what he carries

def hammer(b):
    d = b.bone("_hammer")
    add = adder(b, d, "_hammer")
    # His right fist, closed round the haft; the wrist looks toward +Z of the haft.
    add(vm.moved(k.fist(1, .025), scl(1.22, 1.22, 1.22)), SOOT, rot(x=90) @ rot(z=0))
    add(vm.cylinder(.021, .021, .900, 10), PAINT_I, tr(0, -.780, 0), color=flat("4B2E1C"))
    wrap = []
    for i in range(9):
        y = .075 - i * .034
        wrap += [(y, .0235, .0235, 2), (y - .017, .0265, .0265, 2)]
    add(vm.loft(wrap, 10, cap0=0, cap1=0), PAINT, color=flat(BLACK))
    # The plunger: a steel rod, a collar and the yellow T-grip.
    add(vm.cylinder(.015, .015, .080, 8), STEEL, tr(0, .060, 0))
    add(vm.cylinder(.030, .026, .026, 12, .005), IRON_I, tr(0, .074, 0))
    add(vm.moved(vm.cylinder(.022, .022, .180, 12, .008), rot(z=90) @ tr(0, -.090, 0)), PAINT_I, tr(0, .150, 0), color=flat(YELLOW))
    for x in (-.093, .093):
        add(vm.ellipsoid(.014, .026, .026, 10, 6), PAINT, tr(x, .150, 0), color=flat(BLACK))
    # Tape on the haft, steel langets, the firing cord spiraling down.
    rod = k.Skin([(-.400, .021, .021), (-.700, .021, .021)], 2)
    tape(b, d, "_hammer", rod, -.440, -.560, .006, n=3, skew=1.6, cols=3)
    for z in (-1, 1):
        add(k.block(.022, .200, .012, .004), STEEL, tr(0, -.700, .025 * z), flat=True)
    # The head: an eight-sided block, collars and a cone in each face.
    at = tr(0, -.860, 0)
    s8 = lambda w: k.chamfered(w, w, w * .27)
    add(k.sweep([(0, 0, z) for z in (-.105, -.085, .085, .105)], (1, 0, 0), [s8(.128), s8(.152), s8(.152), s8(.128)]), IRON_I, at, flat=True)
    add(k.block(.060, .176, .076, .010), STEEL_I, at, flat=True)
    add(k.block(.172, .060, .076, .010), PAINT, at, flat=True, color=flat(YELLOW))
    for z in (-1, 1):
        f = at @ (rot() if z > 0 else rot(y=180))
        add(k.sweep([(0, 0, q) for q in (.098, .116, .184, .198)], (1, 0, 0), [s8(.140), s8(.176), s8(.176), s8(.160)]), STEEL_I, f, flat=True)
        for q in (-1, 1):
            add(k.block(.182, .012, .030, .002), PAINT, f @ tr(0, .040 * q, .150), flat=True, color=flat(BLACK))
        add(vm.moved(vm.torus(.052, .010, 16, 6), rot(x=90)), IRON, f @ tr(0, 0, .199))
        add(vm.moved(vm.cylinder(.046, .046, .006, 16), rot(x=90)), FACE, f @ tr(0, 0, .196), ao=False)
        add(vm.moved(vm.cylinder(.018, .008, .012, 8), rot(x=90)), STEEL, f @ tr(0, 0, .200))


def carried(b):
    # The spare charge he tosses.
    d = b.bone("_toss")
    charge(adder(b, d, "_toss"), rot(), 1.1)
    # The woven blast mat, shown at full size during Blast Mat (no ink: it hides small).
    d = b.bone("_mat")
    add = adder(b, d, "_mat")
    nx, ny = 7, 8
    warp, weft = [], []
    for i in range(nx):
        for j in range(ny):
            x, y = lerp(-.255, .255, i / (nx - 1)), lerp(-.305, .305, j / (ny - 1))
            over = (i + j) % 2 == 0
            warp.append(vm.moved(k.bar(.076, .088, .016), tr(x, y, .010 if over else -.010)))
            weft.append(vm.moved(k.bar(.086, .078, .016), tr(x, y, -.010 if over else .010)))
    add(vm.merge(*warp), PAINT, color=flat("4A4335"))
    add(vm.merge(*weft), PAINT, color=flat("2E2A24"))
    edge = [(-.300, -.350, 0), (.300, -.350, 0), (.300, .350, 0), (-.300, .350, 0)]
    for p, q in zip(edge, edge[1:] + edge[:1]):
        add(vm.tube([p, q], .018, 6), STEEL)
    for x, y, *_ in edge:
        add(k.block(.070, .070, .046, .008), PAINT, tr(x * .97, y * .97, 0), flat=True, color=flat(YELLOW))
    add(k.block(.480, .034, .044, .006), SLIT, tr(0, .358, 0), flat=True, ao=False)
    for x in (-.090, .090):
        add(vm.tube([(x, -.080, -.018), (x, -.060, -.050), (x, .060, -.050), (x, .080, -.018)], .012, 6), PAINT, color=flat(LEATHER))
    # Controlled Demolition: the big charge, shown only during R.
    d = b.bone("_big")
    add = adder(b, d, "_big")
    m = tr(0, .600, 0)
    add(k.block(.320, .230, .150, .018), SOOT_S, m, flat=True)
    for x in (-.115, 0, .115):
        add(vm.cylinder(.046, .046, .250, 12, .006), PAINT, m @ tr(x, -.125, -.070), color=flat("C9B489"))
    for y in (-.078, .078):
        add(k.block(.330, .040, .160, .006), PAINT, m @ tr(0, y, 0), flat=True, color=flat(YELLOW))
        add(stripes(.326, .036, 9, .008), PAINT, m @ tr(0, y, .080), color=flat(BLACK))
    add(vm.moved(vm.cylinder(.070, .082, .050, 16, .006), rot(x=90)), STEEL, m @ tr(0, 0, .072))
    add(vm.moved(vm.cylinder(.056, .056, .006, 16), rot(x=90)), BLINK, m @ tr(0, 0, .120), ao=False)
    add(vm.cylinder(.030, .024, .036, 10, .004), STEEL, m @ tr(0, .112, 0))
    add(vm.ellipsoid(.034, .034, .034, 12, 8), BLINK, m @ tr(0, .158, 0), ao=False)
    add(vm.tube(along([(.120, .110, 0), (.150, .170, -.02), (.090, .190, -.03), (.020, .140, 0)], 10), .008, 5), PAINT, m, color=flat("C9402C"))


def build(b: vm.Build):
    hips, torso, h = b.bone("hips"), b.bone("torso"), b.bone("head")
    legs = (b.leg("leg_l", -.50, -.93)[0], b.leg("leg_r", -.50, -.93)[0])
    body(b, hips, torso, legs)
    pack(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    head(b, h, torso)
    hammer(b)
    carried(b)
