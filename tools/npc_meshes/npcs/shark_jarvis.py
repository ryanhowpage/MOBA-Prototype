"""Jarvis, hull J-4 of the Admiralty's Shark-class: the burrowing war machine
Sharkbite rides.

Made by Opus 5.6 (Dec 2026). Gunmetal armor over a pale belly, in five
overlapping segments with steel collars between them; a heavy brow over red
sensor eyes; two rows of red plasma teeth in a jaw worked by rams; a phase
drill for a nose; gill louvers and thruster pods that burn blue. The dorsal
fin still has its tip snapped off and a harpoon hole with the torn line in
it. What Sharkbite added since: two foot plates welded to the back, a grab
ring, and the yellow yard tag that says he is only on loan.

Everything is rigid on _body, _jaw, _tail and _tail_fin; the nose drill,
pectoral fins, torn line and yard tag hang on their own pivots.
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import _shark as s
from voyagers import o6kit as k
from voyagers._shark import BELLY, BLACK, BRASS, CHROME, FRAME, GUN, GUNDARK, GUNLIGHT, IRON, RED, STEEL, WHITE, YELLOW, Pen

# Nodes of _shark's rig, and the parts whose light the pieces share.
HULL, JAW, TAIL, FLUKE, DRILL, PEC_L, PEC_R, LINE, TAG = "0", "0/73", "0/79", "0/79/3", "0/80", "0/81", "0/82", "0/83", "0/84"
TEAM, VENT, CYAN, EYE, TOOTH = "part:0/29", "part:0/31", "part:0/61", "part:0/64", "part:0/66"

MAW = "8A222B"  # the red of the furnace behind his teeth
LOW = .02  # the waterline between gunmetal and belly
# z, half width, top, bottom of the hull.
SHAPE = [(-1.42, .185, .185, -.155), (-1.05, .305, .310, -.255), (-.60, .415, .405, -.355), (-.10, .485, .460, -.420), (.40, .500, .470, -.435),
         (.85, .485, .455, -.400), (1.12, .455, .425, -.330), (1.40, .385, .355, -.200), (1.65, .290, .262, -.130), (1.86, .185, .175, -.120), (1.96, .150, .140, -.110)]


def hull(z):
    zs = [r[0] for r in SHAPE]
    for a, b in zip(SHAPE, SHAPE[1:]):
        if z <= b[0]:
            t = max(0.0, (z - a[0]) / (b[0] - a[0]))
            return tuple(lerp(a[i], b[i], t) for i in (1, 2, 3))
    return SHAPE[-1][1:]


def skin_at(z, x, lift=.0):
    """A point on the gunmetal half at x (signed), and its outward normal."""
    w, top, _ = hull(z)
    pts = s.upper(w, top, LOW)
    side = [p for p in pts if p[0] > 0]
    ax = min(abs(x), w)
    for a, b in zip(side, side[1:] + [(0, top)]):
        if b[0] <= ax <= a[0] or b[0] == 0:
            t = (a[0] - ax) / max(a[0] - b[0], 1e-6)
            y = lerp(a[1], b[1], t)
            n = Vector((b[1] - a[1], a[0] - b[0], 0)).normalized()
            break
    sx = 1 if x >= 0 else -1
    n.x *= sx
    return Vector((ax * sx, y, z)) + n * lift, n


def on_skin(z, x, lift=.0):
    """A frame on the hull: +Z out, +X along the hull toward the tail (left side) or nose (right)."""
    p, n = skin_at(z, x, lift)
    return k.place(p, n)


def segment(p, z0, z1, flare=.022, steps=4):
    """One armor segment: it starts tucked under the one ahead of it and ends
    in a raised lip. Gunmetal above the waterline, pale below."""
    up, dn = [], []
    for t in (0.0, .07) + tuple(i / steps for i in range(1, steps + 1)):
        z = lerp(z1, z0, t)  # nose to tail
        w, top, bot = hull(z)
        g = lerp(-.012, flare, t)
        up.append((z, w + g, top + g, LOW))
        dn.append((z, w + g - .016, bot - g + .010, LOW + .004))
    end = up[-1], dn[-1]
    up.append((z0 - .012, end[0][1] - .030, end[0][2] - .030, LOW))
    dn.append((z0 - .012, end[1][1] - .030, end[1][2] + .030, LOW))
    p(s.along(up, s.upper, .008), k.fade(GUN, GUNLIGHT, .16, .44, 1), None, "steel")
    p(s.along(dn, s.lower, .008), BELLY, None, "ink")


def ring(p, z, grow, deep, color, finish="steel"):
    """A steel collar round the whole hull."""
    w, top, bot = hull(z)
    w, top, bot = w + grow, top + grow, bot - grow
    loop = s.upper(w, top, LOW) + s.lower(w, bot, LOW)[1:-1]
    p(k.sweep([(x, y, z) for x, y in loop], (0, 0, 1), k.chamfered(deep, .030, .007), close=True), color, None, finish)


def body(b):
    p = Pen(b, HULL, None, s.PROP)
    # A dark core shows between the segments.
    core = [(z, w - .035, t - .035, LOW) for z, w, t, _ in SHAPE[:8]]
    p(s.along(core, s.upper), BLACK, None, "plain")
    p(s.along([(z, w - .045, bt + .045, LOW) for z, w, _, bt in SHAPE[:7]], s.lower), BLACK, None, "plain")
    for z0, z1 in ((-1.40, -.98), (-.92, -.42), (-.36, .20), (.26, .74)):
        segment(p, z0, z1)
    for z in (-.95, -.39, .23):
        ring(p, z, -.004, .036, STEEL)
    # Gill bay: a recessed dark ring with five lit louvers a side.
    for x in (-1, 1):
        for i in range(5):
            z = 1.06 - i * .062
            m = on_skin(z, .47 * x, .002)
            q, n = skin_at(z, x * .9, .0)
            q.y = .115
            f = k.place(Vector((q.x + .004 * x, .115, z)), Vector((x, .12, 0)))
            p.lit(k.bar(.016, .200, .030), VENT, f @ rot(z=-9 * x))
            p(k.block(.026, .235, .040, .005), GUNDARK, f @ tr(.030 * -x, .0, .004) @ rot(z=-9 * x, y=26 * x), "ink")
    # Belly skid plate with rubbing strips.
    for i in range(4):
        z = -.62 + i * .38
        _, _, bot = hull(z)
        p(k.block(.40, .034, .345, .010), IRON, tr(0, bot - .020, z) @ rot(x=[9, 4, 0, -3][i]), "steel")
        for x in (-.12, .12):
            p(k.block(.045, .030, .300, .006), GUNDARK, tr(x, bot - .044, z) @ rot(x=[9, 4, 0, -3][i]), "plain")

    # Spine: overlapping dark plates, bolted, with the fin standing in them.
    for i in range(6):
        z = -1.18 + i * .175 if i < 3 else .62 + (i - 3) * .175
        _, top, _ = hull(z)
        tilt = [15, 12, 10, 0, -4, -9][i]
        plate = k.shard([(x * w, y, zz) for x in (-1, 1) for w, y, zz in ((.125, -.020, -.095), (.105, -.020, .100), (.075, .030, -.085), (.055, .022, .085))], .006)
        m = tr(0, top + .026, z) @ rot(x=-tilt)
        p(plate, GUNDARK, m, "ink")
        for x in (-1, 1):
            p(vm.cylinder(.013, .010, .010, 6), STEEL, m @ tr(.056 * x, .024, -.045), "metal")

    # The dorsal fin, broken off where the harpoon pulled through.
    f = tr(0, .455, -.02)
    p(s.side_on(s.FIN, .078, .010, (0, 0, .0, .50, .45)), k.fade(GUN, GUNLIGHT, .0, .45, 1), f, "steel")
    edge = s.fin_edge(1.0, .008)
    p(k.bevel(k.sweep(edge, (1, 0, 0), [k.chamfered(w, d, .012) for w, d in ((.106, .070), (.092, .064), (.074, .056), (.050, .040))]), .004), STEEL, f, "steel")
    # Torn metal still hot along the break.
    p.lit(k.sweep([(0, y + .004, z) for z, y in s.BREAK], (1, 0, 0), k.chamfered(.040, .018, .004)), TOOTH, f)
    for x in (-1, 1):
        p(k.plate([(-.24, .035), (.33, .035), (.215, .20), (.10, .29), (-.13, .24)], .010, .003), GUNDARK, f @ tr(.031 * x, 0, 0) @ rot(y=-90), "plain")
        p.bolts([(z, y, .0) for z, y in ((-.18, .070), (.24, .070), (.11, .235), (-.09, .205))], f @ tr(.036 * x, 0, 0) @ rot(y=90 * x) @ (vm.scl(1, 1, 1) if x < 0 else rot(y=0)), .011) if x < 0 else \
            p.bolts([(-z, y, .0) for z, y in ((-.18, .070), (.24, .070), (.11, .235), (-.09, .205))], f @ tr(.036 * x, 0, 0) @ rot(y=90), .011)
        # The harpoon's hole, torn open.
        hole = f @ tr(.024 * x, .40, -.055) @ rot(y=90 * x)
        p(k.plate([(math.cos(math.radians(a)) * r, math.sin(math.radians(a)) * r) for a, r in ((0, .034), (50, .052), (95, .030), (150, .050), (200, .034), (255, .054), (310, .036))], .012, .0), BLACK, hole, "plain")
    # A skirt where the fin meets the back, and a red warning stripe on it.
    p(k.bevel(k.sweep([(0, 0, .56), (0, .0, .30), (0, 0, -.10), (0, -.012, -.44)], (1, 0, 0), [k.chamfered(w, .070, .016) for w in (.10, .19, .19, .10)]), .005), GUNDARK, tr(0, .468, -.02), "ink")

    # What Sharkbite welded on: a foot plate each side, set where his feet go,
    # and a grab ring ahead of the fin.
    for spot, ahead, x in (((.440, .432, .055), (.44, .42, .79), 1), ((-.440, .415, -.345), (.44, -.42, .79), -1)):
        z = Vector(ahead).normalized()
        side = Vector((0, 1, 0)).cross(z).normalized()
        up = z.cross(side)
        m = vm.tr(*spot) @ vm.Matrix(((side.x, up.x, z.x, 0), (side.y, up.y, z.y, 0), (side.z, up.z, z.z, 0), (0, 0, 0, 1))) @ tr(0, -.022, .035)
        p(k.block(.185, .026, .330, .007), YELLOW, m, "ink")
        for i in range(5):
            p(k.bar(.140, .010, .020), BLACK, m @ tr(0, .015, -.115 + i * .058), "plain")
        q, n = skin_at(spot[2], .36 * x, -.02)
        for dz in (-.09, .11):
            top = m @ Vector((0, -.010, dz))
            p(vm.tube([Vector((q.x, q.y, top.z)), (Vector((q.x, q.y, top.z)) + top) / 2 + Vector((.012 * x, -.01, 0)), top], .020, 7), FRAME, None, "ink", False)
        p(vm.tube([Vector((.42 * x, .22, spot[2] - .10)), Vector((.445 * x, .24, spot[2])), Vector((.42 * x, .22, spot[2] + .12))], .012, 5, [.014, .017, .013]), BRASS, None, "metal", False)
    p(vm.moved(vm.torus(.052, .013, 14, 6), rot(x=62)), STEEL, tr(0, .560, .545), "steel", False)
    p(k.block(.060, .046, .070, .008), FRAME, tr(0, .505, .545), "ink")

    # Flanks: the team light, the hull number, panel lines, scars.
    for x in (-1, 1):
        for z0, z1 in ((-1.30, -1.03), (-.86, -.48), (-.30, .12), (.31, .68)):
            pts = []
            for i in range(4):
                z = lerp(z0, z1, i / 3)
                q, n = skin_at(z, .0 * x + x * hull(z)[0] * .995, .0)
                g = lerp(.026, -.004, (z - z0 + .06) / (z1 - z0 + .12))
                pts.append((q.x + (g + .004) * x, LOW + .052, z))
            p.lit(k.sweep(pts, (0, 1, 0), k.chamfered(.050, .022, .006)), TEAM)
        w, top, _ = hull(-.12)
        a = (Vector((w * .97, LOW + .34 * (top - LOW), 0)) + Vector((w * .74, LOW + .74 * (top - LOW), 0))) / 2
        d = Vector((w * .23, -.40 * (top - LOW), 0))
        n = Vector((-d.y, d.x, 0)).normalized()
        face = k.place(Vector((a.x * x, a.y, -.005)) + Vector((n.x * x, n.y, 0)) * .016, Vector((n.x * x, n.y, 0)))
        p(s.letters("J-4", .150, .026, .008), WHITE, face @ tr(0, .004, 0), "plain", ao=False)
        for z in (-1.18, -.68, .50):  # panel lines
            for i in range(2):
                q, n = skin_at(z, x * hull(z)[0] * (.86 - .30 * i), .014)
                p(k.bar(.010, .125, .010), BLACK, k.place(q, n), "plain")
        for z, y0, l, t in ((.60, .74, .20, 34), (.52, .70, .16, 30), (-.80, .80, .14, -40)):  # furnace yard scars
            q, n = skin_at(z, x * hull(z)[0] * y0, .008 if z < 0 else .003)
            p(k.bar(.009, l, .008), STEEL, k.place(q, n) @ rot(z=t * x), "plain")
        # Thruster pods on short pylons.
        pod = tr(.455 * x, -.235, -.66)
        p(vm.moved(vm.lathe([(.045, .285), (.082, .235), (.100, .120), (.100, -.120), (.086, -.190), (.104, -.215), (.104, -.255), (.084, -.258), (.070, -.200)], 14, True, False), rot(x=90)), IRON, pod, "steel", False)
        p(k.block(.15, .060, .240, .010), GUNDARK, tr(.385 * x, -.185, -.62) @ rot(z=28 * x), "ink")
        p.lit(vm.moved(vm.cylinder(.074, .074, .012, 14), rot(x=90)), VENT, pod @ tr(0, 0, -.222), False)
        for i in range(3):
            p(k.bar(.016, .050, .150), GUNDARK, pod @ rot(z=-90 * x + (i - 1) * 40) @ tr(0, .100, -.01), "plain")


def face(b):
    p = Pen(b, HULL, None, s.PROP)
    # The skull: one long wedge over the mouth.
    st = [(z, w + .014, t + .014, LOW - .05) for z, w, t in ((1.02, .462, .432), (1.12, .455, .425), (1.40, .385, .355), (1.65, .290, .262), (1.86, .185, .175), (1.95, .150, .140))]
    p(s.along(st, s.upper, .010), k.fade(GUN, GUNLIGHT, .14, .42, 1), None, "steel")
    ring(p, 1.075, .020, .050, STEEL)
    # Its underside: the pale snout and the dark roof of the mouth.
    p(s.along([(1.42, .372, -.130, LOW - .046), (1.66, .284, -.128, LOW - .046), (1.86, .184, -.118, LOW - .046), (1.95, .148, -.106, LOW - .046)], s.lower, .008), BELLY, None, "ink")
    p(k.block(.62, .10, .52, .02), BLACK, tr(0, -.075, 1.16), "plain")
    p(k.block(.42, .05, .30, .01), MAW, tr(0, -.135, 1.22), "plain", ao=False)
    # Cheeks, down to the hinge.
    for x in (-1, 1):
        cheek = [(.90, -.02), (1.26, -.02), (1.32, -.09), (1.20, -.150), (1.12, -.175), (1.06, -.300), (.90, -.320)]
        p(s.side_on(cheek, .060, .010), GUN, tr(.418 * x, 0, 0) @ rot(y=0) @ tr(0, 0, 0), "steel")
        # Eyes: a black slot, red light, a steel brow that scowls.
        e = [Vector((x * (.418 + .010), .135, 1.24)), Vector((x * (.372 + .012), .125, 1.41)), Vector((x * (.300 + .010), .108, 1.585))]
        nrm = Vector((x, .42, .42))
        p(k.sweep(e, nrm.cross(Vector((0, 0, 1))), [k.chamfered(a, .060, .012) for a in (.120, .125, .080)]), BLACK, None, "ink")
        out = Vector((x * .020, .012, .008))
        p.lit(k.sweep([e[0] + out + Vector((0, .008, .03)), e[1] + out, e[2] + out * .9 + Vector((0, -.006, -.05))], nrm.cross(Vector((0, 0, 1))), [k.chamfered(a, .050, .010) for a in (.040, .064, .030)]), EYE)
        brow = [Vector((x * .400, .245, 1.16)), Vector((x * .372, .222, 1.36)), Vector((x * .285, .172, 1.60)), Vector((x * .205, .128, 1.70))]
        p(k.bevel(k.sweep(brow, (x * .8, .6, 0), [k.chamfered(a, c, .010) for a, c in ((.050, .050), (.105, .062), (.090, .052), (.036, .030))]), .004), STEEL, None, "steel")
        # Nostril and scratches.
        q, n = skin_at(1.78, .13 * x, .016)
        p(k.bar(.026, .070, .012), BLACK, k.place(q, n) @ rot(z=35 * x), "plain")
        for i in range(3):
            q, n = skin_at(1.52 + i * .035, .20 * x, .016)
            p(k.bar(.006, .100 - i * .02, .008), STEEL, k.place(q, n) @ rot(z=24 * x), "plain")
    # Hood plate between the brows, with a yellow chevron.
    hood = k.shard([(x * w, y, z) for x in (-1, 1) for w, y, z in ((.150, .430, 1.10), (.110, .335, 1.48), (.040, .262, 1.70), (.130, .462, 1.12), (.090, .362, 1.47), (.030, .285, 1.68))], .008)
    p(hood, GUNDARK, None, "ink")
    for x in (-1, 1):
        p(k.bar(.110, .010, .026), YELLOW, tr(.038 * x, .398, 1.385) @ rot(x=15) @ rot(y=32 * x), "plain")
    # Upper teeth, in a U along the lip.
    for i, (q, yaw, big) in enumerate(lip(.0, 13)):
        m = tr(*q) @ rot(y=yaw)
        p(k.block(.060, .040, .040, .006), IRON, m @ tr(0, .012, 0), "plain")
        p.lit(s.tooth(.082 * big, .128 * big, .034), TOOTH, m @ tr(0, -.004, .006))


def lip(grow, n, z0=1.16):
    """Tooth roots along the upper lip, from his right hinge to his left: (point, yaw, size)."""
    path = [Vector((-.375, -.145, z0)), Vector((-.345, -.138, 1.34)), Vector((-.262, -.136, 1.53)), Vector((-.130, -.136, 1.665)), Vector((0, -.136, 1.70))]
    path += [Vector((-v.x, v.y, v.z)) for v in reversed(path[:-1])]
    lens = [0.0]
    for a, c in zip(path, path[1:]):
        lens.append(lens[-1] + (c - a).length)
    out = []
    for i in range(n):
        d = lens[-1] * (i + .5) / n
        j = max(m for m in range(len(path) - 1) if lens[m] <= d)
        t = (d - lens[j]) / (lens[j + 1] - lens[j])
        q = path[j].lerp(path[j + 1], t)
        e = (path[j + 1] - path[j]).normalized()
        out.append((q - Vector((e.z * -1, 0, e.x)) * grow * -1, math.degrees(math.atan2(-e.z, e.x)), 1.0 if i % 2 == 0 else .74))
    return out


def jaw(b):
    p = Pen(b, JAW, None, s.PROP)
    o = tr(0, .20, -1.0)  # hull space to the jaw's
    # A scoop: pale outside, dark tongue plate, steel gum.
    st = [(-.10, .355, -.150, -.030), (.10, .372, -.165, -.030), (.30, .345, -.160, -.030), (.48, .265, -.135, -.030), (.60, .165, -.105, -.030), (.655, .085, -.080, -.030)]
    p(s.along(st, s.lower, .010), BELLY, None, "ink")
    p(k.sweep([(0, -.026, z) for z in (-.08, .10, .30, .47, .585, .635)], (1, 0, 0), [k.chamfered(w * 2, .020, .004) for w in (.340, .357, .330, .250, .150, .075)]), MAW, None, "plain")
    gum = [(-.335, -.018, .02), (-.352, -.018, .12), (-.325, -.018, .31), (-.248, -.018, .47), (-.145, -.018, .590), (0, -.018, .640)]
    gum += [(-x, y, z) for x, y, z in reversed(gum[:-1])]
    p(k.sweep(gum, (0, 1, 0), k.chamfered(.038, .044, .008)), IRON, None, "steel")
    for q, yaw, big in lip(.0, 10):
        v = o @ q
        m = tr(v.x * .80, -.008, v.z * .90 - .020) @ rot(y=yaw)
        p.lit(vm.moved(s.tooth(.060 * big, .100 * big, .028), rot(x=180)), TOOTH, m)
    # Chin guard, a bent bar with bolts.
    p(k.bevel(k.sweep([(-.300, -.085, .38), (-.215, -.090, .52), (-.110, -.085, .625), (0, -.080, .670), (.110, -.085, .625), (.215, -.090, .52), (.300, -.085, .38)], (0, 1, 0), k.chamfered(.070, .030, .008)), .003), GUNDARK, None, "ink")
    # Hinges and rams.
    for x in (-1, 1):
        p(s.across(.078, .070, 14, .008), STEEL, tr(.392 * x, -.010, -.01), "steel", False)
        p(s.across(.036, .086, 8), BLACK, tr(.392 * x, -.010, -.01), "plain", False)
        ram = [Vector((.430 * x, -.075, .26)), Vector((.445 * x, .075, .03))]
        d = ram[1] - ram[0]
        p(vm.tube([ram[0], ram[0] + d * .55], .026, 8), IRON, None, "steel", False)
        p(vm.tube([ram[0] + d * .5, ram[1]], .015, 7), CHROME, None, "metal", False)
        p(vm.ellipsoid(.032, .032, .032, 8, 6), STEEL, tr(*ram[0]), "metal", False)


def drill(b):
    p = Pen(b, DRILL, None, s.PROP)
    # Three cutting flutes twisting to a point.
    st, n = [], 24
    zs = (.02, .07, .13, .19, .25, .31, .37, .43, .485, .53)
    for z in zs:
        r = lerp(.138, .006, ((z - .02) / .51) ** 1.10)
        turn = z * 520
        st.append([(math.cos(math.radians(a * 15 + turn)) * r * (.94 + .22 * abs(math.cos(math.radians(a * 22.5))) ** 1.6), math.sin(math.radians(a * 15 + turn)) * r * (.94 + .22 * abs(math.cos(math.radians(a * 22.5))) ** 1.6)) for a in range(n)])
    p(k.sweep([(0, 0, z) for z in zs], (1, 0, 0), st), STEEL, None, "steel", False)
    # Light in the grooves, and a lit bearing ring behind.
    for f in range(3):
        pts = []
        for z in zs[1:-1]:
            r = lerp(.138, .006, ((z - .02) / .51) ** 1.10) * .93
            a = math.radians(f * 120 + 60 + z * 520)
            pts.append((math.cos(a) * r, math.sin(a) * r, z))
        p.lit(vm.tube(pts, .010, 5, [.013, .013, .012, .011, .010, .008, .006, .004]), CYAN, None, False)
    p.lit(vm.moved(vm.lathe([(.120, .010), (.152, .014), (.152, .036), (.120, .040)], 20), rot(x=90)), CYAN, None, False)
    p(vm.moved(vm.lathe([(.120, -.030), (.166, -.022), (.166, .012), (.120, .016)], 12), rot(x=90)), FRAME, tr(0, 0, .0), "ink", False)


def pectoral(b, x):
    p = Pen(b, PEC_L if x > 0 else PEC_R, None, s.PROP)
    m = rot(z=-26 * x)
    p(vm.moved(vm.lathe([(.070, -.03), (.092, -.01), (.092, .075), (.066, .092)], 12), rot(z=-90 * x)), STEEL, None, "steel", False)
    # A swept blade: two armor plates with a lit leading edge.
    fin = [(.05, .150), (.22, .085), (.42, -.060), (.56, -.250), (.60, -.375), (.48, -.330), (.30, -.255), (.05, -.200)]

    def blade(o, d, w):
        bm = vm.slab([(px * x, z) for px, z in (o if x > 0 else o[::-1])], d, w, 1)
        vm.deform(bm, lambda co: Vector((co.x, co.y, co.z * lerp(1.0, .40, smoothstep(.1, .6, abs(co.x))))))
        return vm.moved(bm, rot(x=90) @ vm.scl(1, 1, 1))
    # rot(x=90) lays the outline's y along +Z.
    p(blade(fin, .058, .012), GUN, m, "steel")
    inner = [(.11, .085), (.22, .040), (.38, -.075), (.485, -.235), (.32, -.190), (.11, -.140)]
    p(blade(inner, .080, .008), GUNDARK, m, "plain")
    edge = [(.10 * x, .0, .145), (.225 * x, 0, .096), (.425 * x, 0, -.050), (.560 * x, 0, -.236)]
    p.lit(k.sweep(edge, (0, 1, 0), [k.chamfered(a, c, .006) for a, c in ((.040, .026), (.036, .026), (.030, .024), (.018, .014))]), VENT, m)
    p.bolts([(.14 * x, .0, 0), (.14 * x, -.10, 0), (.36 * x, -.13, -.006)], m @ tr(0, .040, 0) @ rot(x=-90) @ vm.scl(1, 1, 1) @ rot(z=0), .012)


def tail(b):
    p = Pen(b, TAIL, None, s.PROP)
    w0 = [(.02, .195, .195, -.165), (-.20, .172, .172, -.150), (-.44, .138, .138, -.120)]
    w1 = [(-.44, .118, .118, -.104), (-.66, .096, .100, -.088), (-.86, .072, .080, -.072)]
    for st, g in ((w0, .018), (w1, .014)):
        up = [(z, w + g * i / 2, t + g * i / 2, .012) for i, (z, w, t, _) in enumerate(st)]
        dn = [(z, w + g * i / 2 - .010, bt - g * i / 2, .016) for i, (z, w, _, bt) in enumerate(st)]
        for l in (up, dn):
            z, w, t, lo = l[-1]
            l.append((z - .010, w - .024, t - math.copysign(.024, t), lo))
        p(s.along(up, s.upper, .006), k.fade(GUN, GUNLIGHT, .04, .16, 1), None, "steel")
        p(s.along(dn, s.lower, .006), BELLY, None, "ink")
    p(vm.moved(vm.lathe([(.085, -.03), (.142, -.02), (.142, .02), (.085, .03)], 14), tr(0, .006, -.462) @ rot(x=90)), STEEL, None, "steel", False)
    # Dorsal ridge and cable runs beside it.
    for i in range(3):
        z = -.10 - i * .12
        p(k.shard([(x * w, y, zz) for x in (-1, 1) for w, y, zz in ((.055, -.02, -.055), (.050, -.02, .060), (.022, .040, -.060), (.018, .012, .050))], .004), GUNDARK, tr(0, lerp(.200, .172, i / 2), z) @ rot(x=-7), "ink")
    for x in (-1, 1):
        p.lit(k.sweep([(.206 * x, .058, -.03), (.194 * x, .058, -.20), (.166 * x, .054, -.395)], (0, 1, 0), k.chamfered(.036, .020, .005)), TEAM)
        p(vm.tube([(.10 * x, .125, -.40), (.135 * x, .135, -.50), (.10 * x, .105, -.60), (.06 * x, .088, -.80)], .013, 6), BLACK, None, "plain", False)


def fluke(b):
    p = Pen(b, FLUKE, None, s.PROP)
    p(s.across(.100, .150, 14, .010), STEEL, None, "steel", False)
    p(s.across(.045, .172, 8), BLACK, None, "plain", False)
    up = [(.06, .05), (-.05, .28), (-.19, .52), (-.38, .82), (-.42, .80), (-.345, .55), (-.265, .36), (-.27, .30), (-.22, .10), (-.17, .0), (-.02, -.03)]
    lo = [(.05, -.04), (-.03, .02), (-.18, .0), (-.23, -.13), (-.32, -.36), (-.36, -.53), (-.32, -.545), (-.17, -.36), (-.05, -.20)]
    p(s.side_on(up, .080, .010, (0, 0, -.4, .82, .30)), k.fade(GUN, GUNLIGHT, .1, .7, 1), None, "steel")
    p(s.side_on(lo, .076, .010, (0, 0, -.35, -.54, .30)), GUN, None, "steel")
    for pts, c in ((((0, .115, .040), (0, .29, -.042), (0, .53, -.182), (0, .835, -.385)), STEEL), (((0, -.09, .035), (0, -.21, -.035), (0, -.37, -.155), (0, -.555, -.325)), STEEL)):
        p(k.sweep(pts, (1, 0, 0), [k.chamfered(a, d, .008) for a, d in ((.094, .052), (.082, .048), (.062, .040), (.030, .020))]), c, None, "steel")
    for x in (-1, 1):
        p(k.plate([(z, y) for z, y in ((-.05, .12), (-.12, .26), (-.215, .42), (-.27, .44), (-.21, .28), (-.17, .13))], .008, .002), GUNDARK, tr(.031 * x, 0, 0) @ rot(y=-90), "plain")
    # Heat bleeding off the trailing edges.
    p.lit(k.sweep([(0, .10, -.232), (0, .30, -.283), (0, .37, -.283), (0, .55, -.360), (0, .76, -.422)], (1, 0, 0), [k.chamfered(a, .018, .005) for a in (.040, .038, .036, .030, .018)]), VENT)
    p.lit(k.sweep([(0, -.02, -.200), (0, -.13, -.245), (0, -.34, -.328), (0, -.50, -.368)], (1, 0, 0), [k.chamfered(a, .018, .005) for a in (.040, .038, .032, .018)]), VENT)


def extras(b):
    # The harpoon's line, still knotted through the hole and torn at the end.
    p = Pen(b, LINE, None, s.PROP)
    rope = [(.050, .0, .02), (.056, -.035, -.03), (.030, -.05, -.12), (.018, -.16, -.24), (.030, -.31, -.37), (.055, -.385, -.52), (.065, -.405, -.66), (.045, -.43, -.76)]
    for turn in (0, 180):
        pts = []
        fine = [Vector(rope[0]).lerp(Vector(rope[0]), 0)]
        for a, c in zip(rope, rope[1:]):
            for i in range(1, 5):
                fine.append(Vector(a).lerp(Vector(c), i / 4))
        for i, q in enumerate(fine):
            a = math.radians(turn + i * 62)
            pts.append(q + Vector((math.cos(a) * .0085, math.sin(a) * .0085, 0)))
        p(vm.tube(pts, .0105, 5), "CDBB92" if turn else "A8956C", None, "plain", False)
    p(vm.moved(vm.torus(.036, .013, 12, 6), rot(z=80)), "CDBB92", tr(.040, -.01, .0), "ink", False)
    for a in (-30, 5, 40):
        q = Vector(rope[-1])
        p(vm.tube([q, q + Vector((math.sin(math.radians(a)) * .06, -.008, -.075))], .006, 4, [.007, .003]), "CDBB92", None, "plain", False)
    # The yard tag, wired to the last segment's lip.
    p = Pen(b, TAG, None, s.PROP)
    p(vm.tube([(0, .02, 0), (.022, -.015, 0), (.018, -.055, .0)], .006, 5), STEEL, None, "metal", False)
    card = [(-.075, -.250), (.075, -.250), (.075, -.085), (.040, -.045), (-.040, -.045), (-.075, -.085)]
    t = tr(.022, 0, 0) @ rot(z=6) @ rot(y=90)
    p(k.plate(card, .012, .003), YELLOW, t, "ink")
    for z in (-1, 1):
        f = t @ tr(0, 0, .0075 * z)
        p(k.bar(.105, .026, .003), BLACK, f @ tr(0, -.115, 0), "plain")
        for i, w in enumerate((.100, .080)):
            p(k.bar(w, .010, .003), BLACK, f @ tr(-.05 + w / 2, -.150 - i * .022, 0), "plain")
        p(vm.moved(vm.torus(.021, .005, 10, 4), rot(x=90)), RED, f @ tr(.035, -.212, 0), "plain", False)


def build(b):
    b.keep_part("1")  # the blue wake on the floor
    body(b)
    face(b)
    jaw(b)
    drill(b)
    pectoral(b, 1)
    pectoral(b, -1)
    tail(b)
    fluke(b)
    extras(b)
