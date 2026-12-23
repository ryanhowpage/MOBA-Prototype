"""Infall, Mage (Ouros): a diver stretched by a black hole.

Made by Opus 5.6 (Dec 2026) after the approved concept: a heavy black pressure
suit with a bellows waist, a bolted corselet and a round brass-ribbed helmet
with one narrow orange window. Below the ribs the suit tears into a long
twisting cone with bright threads wound round it. Two air tanks and the
snapped end of a steel cable hang on her back. The gas disc is drawn by the
model script's own shader; only the dark rocks in it are modeled here.
"""

import math
import random

import bmesh
import vm
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k
from voyagers.b11kit import adder, along, bolts, flat, rolls

HULL, HULL_S, SUIT, SUIT_S = "hull+ink", "hull", "paint2+ink", "paint2"
PAINT, PAINT_I = "rgb:FFFFFF", "rgb:FFFFFF+ink"
BRASS, BRASS_I = "rgb:A67F4B+metal", "rgb:A67F4B+metal+ink"
STEEL = "rgb:8D959D+metal"
WINDOW, STRAND = "var:_window_mat", "var:_strand_mat"
RUBBER, GLOVE, ROCK, ROCK_LIT, LEAD = "1B1C21", "2E3038", "4D3D35", "8A4A24", "6A6E77"
W = 1.02  # the waist, where the torso node sits


def rock(seed, r):
    """A chipped stone, 20 to 36 flat faces."""
    rng = random.Random(seed)
    pts = []
    for i in range(12):
        z = 1 - 2 * (i + .5) / 12
        a = i * 2.39996
        q = math.sqrt(1 - z * z)
        f = r * rng.uniform(.72, 1.12)
        pts.append((math.cos(a) * q * f * 1.15, z * f * .85, math.sin(a) * q * f))
    return k.shard(pts, 0)


# ------------------------------------------------------------------ torso

def body(b):
    t = b.bone("torso")
    add = adder(b, t, "torso")
    # The waist bellows: four fat folds of rubbered canvas between two belts.
    add(rolls([(.36, .222, .160, 2.5), (.24, .196, .148, 2.4), (.10, .172, .138, 2.4), (.00, .178, .142, 2.4)], 4, .015, 26), SUIT)
    # The corselet, a spun metal yoke with a rolled lower edge.
    chest = k.Skin([(.548, .150, .140), (.520, .200, .165), (.480, .243, .188), (.425, .262, .203), (.365, .256, .196), (.335, .250, .190)], 2.5)
    add(chest.mesh(32, cap0=0, cap1=None), HULL)
    add(vm.band(.318, .348, .262, .202, 2.5, .030, 32), BRASS_I)
    # A raised front plate with the lamp, and a seam down each side.
    out, back = chest.sheet(-37, 37, [.500, .470, .430, .390, .366], .010, .012, 11)
    add(vm.merge(out, back), HULL)
    for s in (-1, 1):
        for y in (.475, .378):
            p, n = chest.around(31 * s, y, .012)
            add(vm.moved(vm.cylinder(.0125, .010, .010, 8), rot(x=90)), BRASS, k.place(p, n))
    p, n = chest.around(0, .428, .008)
    m = k.place(p, n)
    add(vm.moved(vm.lathe([(.056, .000), (.056, .016), (.046, .024), (.036, .020), (.034, .008)], 20, cap0=True, cap1=False), rot(x=90)), BRASS_I, m)
    add(vm.moved(vm.ellipsoid(.034, .012, .034, 16, 8), rot(x=90)), "team", m @ tr(0, 0, .014), ao=False)
    for a in (0, 90):
        add(vm.moved(k.bar(.078, .007, .007), rot(z=a + 45)), BRASS, m @ tr(0, 0, .030))
    # Lead weights on the belt and a pressure gauge between them.
    add(vm.band(.040, .088, .196, .158, 2.4, .030, 30), BRASS_I)
    add(vm.band(.052, .076, .201, .163, 2.4, .010, 30), PAINT, color=flat(RUBBER))
    for deg in (-62, -34, 34, 62):
        a = math.radians(deg)
        p = Vector((math.sin(a) * .196, .078, math.cos(a) * .164))
        add(k.block(.070, .108, .044, .010, (.86, .86)), PAINT_I, k.place(p, (math.sin(a), 0, math.cos(a))), flat=True, color=flat(LEAD))
        add(k.bar(.024, .118, .008), PAINT, k.place(p + Vector((math.sin(a), 0, math.cos(a))) * .022, (math.sin(a), 0, math.cos(a))), color=flat(RUBBER))
    g = tr(0, .066, .168)
    add(vm.moved(vm.cylinder(.036, .033, .024, 18, .004), rot(x=90)), BRASS_I, g)
    add(vm.moved(vm.cylinder(.026, .026, .004, 16), rot(x=90)), PAINT, g @ tr(0, 0, .022), color=flat("E9DFC8"), ao=False)
    add(k.bar(.005, .022, .004), PAINT, g @ tr(.004, .005, .027) @ rot(z=-35), color=flat("B3261E"), ao=False)
    # Straps from the corselet to the belt.
    for s in (-1, 1):
        pts, nr = [], []
        for y, x, z in ((.350, .150, .178), (.270, .142, .176), (.180, .132, .166), (.092, .122, .160)):
            pts.append((x * s, y, z))
            nr.append((.55 * s, 0, .85))
        add(vm.ribbon(pts, nr, .030, .010), PAINT, color=flat("4A3A2A"))
        add(k.block(.040, .028, .014, .004), BRASS, k.place((.139 * s, .235, .180), (.55 * s, 0, .85)), flat=True)
    # The neck ring: two rolls of brass with twelve bolts in between.
    add(vm.moved(vm.torus(.166, .024, 36, 8), scl(1, .85, 1)), BRASS_I, tr(0, .548, .004))
    add(vm.torus(.150, .017, 32, 7), BRASS, tr(0, .582, .004))
    add(bolts([tr(math.sin(i * math.tau / 12) * .170, .566, .004 + math.cos(i * math.tau / 12) * .170) @ rot(x=-90) for i in range(12)], .0125, .012), BRASS)
    # Shoulder yokes with the team light, over the arm joints.
    for s in (-1, 1):
        q = tr(.232 * s, .492, 0) @ rot(z=-28 * s)
        add(k.block(.115, .030, .190, .011, (.80, .84)), HULL, q, flat=True)
        add(k.bar(.040, .012, .130), "team", q @ tr(.006 * s, .018, 0), ao=False)
        for z in (-.080, .080):
            add(vm.cylinder(.011, .009, .010, 7), BRASS, q @ tr(0, .012, z))


def tanks(b):
    t = b.bone("torso")
    add = adder(b, t, "torso")
    for s in (-1, 1):
        f = tr(.077 * s, .335, -.236)
        add(vm.lathe([(.020, -.205), (.048, -.195), (.064, -.168), (.066, -.10), (.066, .10), (.064, .135), (.050, .168), (.026, .182)], 18), HULL, f)
        for y in (-.105, .085):
            add(vm.moved(vm.torus(.066, .009, 18, 6), scl(1, 1.3, 1)), BRASS, f @ tr(0, y, 0))
        add(vm.cylinder(.020, .017, .040, 10), BRASS, f @ tr(0, .180, 0))
        add(vm.torus(.021, .0065, 10, 5), BRASS, f @ tr(0, .222, 0))
    add(k.block(.150, .230, .060, .012), SUIT, tr(0, .335, -.196), flat=True)
    add(k.block(.076, .054, .026, .007), BRASS_I, tr(0, .345, -.302), flat=True)
    add(k.bar(.052, .032, .010), "team", tr(0, .345, -.316), ao=False)
    # Hoses from the tanks up into the sides of the helmet.
    for s in (-1, 1):
        pts = along([(.085 * s, .545, -.236), (.150 * s, .600, -.215), (.225 * s, .665, -.130), (.232 * s, .735, -.030), (.196 * s, .752, .004)], 9)
        add(vm.tube(pts, .0225, 9), PAINT_I, color=flat("363941"))
        for i in range(1, 9):
            d = (pts[min(i + 1, 9)] - pts[i - 1]).normalized()
            add(vm.moved(vm.torus(.0235, .0050, 9, 4), Vector((0, 1, 0)).rotation_difference(d).to_matrix().to_4x4()), PAINT, tr(*pts[i]), color=flat("50545E"))
    # The eye the cable was shackled to.
    add(k.block(.100, .070, .040, .010), BRASS_I, tr(0, .205, -.262), flat=True)
    add(vm.moved(vm.torus(.030, .010, 14, 6), rot(z=90)), "rgb:8D959D+metal", tr(0, .212, -.290))


# ------------------------------------------------------------------ helmet

def helmet(b):
    h = b.bone("head")
    add = adder(b, h, "head")
    c = Vector((0, .055, -.010))
    R, RY = .186, .190

    def dome(yaw, pitch, lift=0.0):
        a, e = math.radians(yaw), math.radians(pitch)
        n = Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
        return c + Vector((n.x * R, n.y * RY, n.z * R)) + n * lift, n

    add(vm.ellipsoid(R, RY, R, 34, 22), HULL, tr(*c))
    # One rib over the crown from the window to the nape, and one round the middle.
    rib = [dome(0, p, .000) for p in range(24, 90, 11)] + [dome(180, p, .000) for p in range(90, -42, -12)]
    sec = [(-.017, -.004), (.017, -.004), (.017, .008), (.010, .013), (-.010, .013), (-.017, .008)]
    add(k.sweep([p for p, _ in rib], (1, 0, 0), sec), BRASS_I)
    add(k.sweep([dome(0, p)[0] for p in range(-14, -52, -8)], (1, 0, 0), sec), BRASS_I)
    ring = [dome(y, -4)[0] for y in range(56, 305, 12)]
    add(k.sweep(ring, (0, 1, 0), [(-.010, -.003), (.010, -.003), (.010, .007), (-.010, .007)]), BRASS)
    # The window: a deep brass frame round a narrow curved slit of light.
    wide, y0 = 47, 3.0

    def slit(u, grow=0.0):
        """Half height of the slit (degrees) at yaw u (-1..1)."""
        return (9.6 * (1 - .42 * abs(u) ** 2.6)) + grow
    glass = []
    for i in range(19):
        u = -1 + 2 * i / 18
        glass.append([dome(u * wide, y0 + v * slit(u), .007 + .004 * (1 - v * v))[0] for v in (-1, -.5, 0, .5, 1)])
    add(k.shell(glass, .010)[0], WINDOW, ao=False)
    loop = [(u, 1) for u in [-1 + i / 9 for i in range(19)]] + [(u, -1) for u in [1 - i / 9 for i in range(19)]]
    pts = [dome(u * (wide + 1.5), y0 + v * (slit(u) + 1.2), .004)[0] for u, v in loop]
    nor = [dome(u * wide, y0 + v * slit(u))[1] for u, v in loop]
    bm = bmesh.new()
    rings = []
    for i, (p, n) in enumerate(zip(pts, nor)):
        d = (pts[(i + 1) % len(pts)] - pts[i - 1]).normalized()
        o = n.cross(d).normalized()
        if o.dot(p - dome(0, y0)[0]) < 0:
            o = -o
        rings.append([bm.verts.new(p + o * a + n * z) for a, z in ((-.003, -.010), (-.003, .016), (.005, .024), (.018, .021), (.023, .008), (.021, -.010))])
    for i in range(len(rings)):
        a, q = rings[i], rings[(i + 1) % len(rings)]
        for j in range(6):
            bm.faces.new((a[j], a[(j + 1) % 6], q[(j + 1) % 6], q[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    add(bm, BRASS_I)
    heads = []
    for u in (-.72, -.24, .24, .72):
        for v in (-1, 1):
            p, n = dome(u * wide, y0 + v * (slit(u) + 4.6), .016)
            heads.append(k.place(p, n))
    add(bolts(heads, .0095, .008), BRASS)
    # Hose sockets on both sides, the air valve on the crown, a grille under the window.
    for s in (-1, 1):
        p, n = dome(90 * s, 0, -.012)
        f = k.place(p, n)
        add(vm.moved(vm.lathe([(.052, 0), (.052, .022), (.040, .030), (.030, .034), (.030, .050)], 16), rot(x=90)), BRASS_I, f)
    add(vm.lathe([(.056, .230), (.056, .248), (.040, .256), (.040, .272), (.050, .278), (.050, .294), (.036, .302)], 16), BRASS_I, tr(0, .005, c.z))
    for i in range(3):
        p, n = dome(0, -24 - 7.5 * i, .012)
        add(k.bar(.074 - .010 * i, .009, .010), PAINT, k.place(p, n), color=flat(RUBBER))


# ------------------------------------------------------------------ arms

def arms(b):
    for s, side in ((1, "l"), (-1, "r")):
        up, fo, ha = b.bone("arm_" + side), b.bone("_fore_" + side), b.bone("hand_" + side)
        a = adder(b, up, "arm_" + side)
        # A round shoulder, three bellows, then the elbow ball.
        a(vm.loft([(.082, .040, .040, 2), (.066, .076, .078, 2.1), (.020, .096, .098, 2.2), (-.050, .090, .092, 2.2), (-.095, .080, .083, 2.2)], 18, cap0=.3, cap1=None), SUIT)
        a(rolls([(-.090, .078, .081, 2.2), (-.215, .072, .076, 2.2)], 3, .012, 18), HULL)
        a(vm.loft([(-.212, .075, .079, 2.2), (-.260, .071, .076, 2.2), (-.310, .068, .070, 2.1), (-.345, .054, .055, 2.0)], 16, cap0=None, cap1=.35), SUIT)
        f = adder(b, fo, "_fore_" + side)
        f(vm.loft([(.036, .054, .056, 2.0), (.0, .070, .073, 2.1), (-.070, .070, .076, 2.3), (-.150, .066, .070, 2.3), (-.250, .058, .060, 2.2), (-.285, .056, .058, 2.2)], 18, cap0=.35, cap1=None), SUIT)
        # The elbow cop and a plate down the back of the forearm.
        f(vm.moved(vm.ellipsoid(.052, .060, .030, 14, 9), tr(0, 0, 0)), HULL, tr(.010 * s, -.004, -.062))
        cuff = k.Skin([(-.085, .078, .083), (-.150, .074, .078), (-.225, .068, .071)], 2.3)
        out, back = cuff.sheet(100 * s - 78, 100 * s + 78, [-.085, -.120, -.180, -.225], .004, .012, 9)
        f(vm.merge(out, back), HULL)
        f(k.bar(.010, .085, .022), "team", tr(*cuff.around(100 * s, -.155, .008)[0]) @ rot(y=10 * s), ao=False)
        f(vm.moved(vm.torus(.060, .0145, 20, 7), scl(1, 1.15, 1)), BRASS_I, tr(0, -.268, 0))
        f(bolts([rot(y=60 * i) @ tr(0, -.268, .073) for i in range(6)], .008, .007), BRASS)
        h = adder(b, ha, "hand_" + side)
        h(vm.loft([(.034, .055, .057, 2.1), (.005, .048, .052, 2.2), (-.018, .040, .046, 2.3)], 14, cap0=None, cap1=None), PAINT_I, color=flat(GLOVE))
        h(k.open_hand(s, .85, 1.28), PAINT_I, tr(0, -.010, 0), color=flat(GLOVE))
        h(vm.loft([(-.040, .0365, .060, 2.6), (-.075, .034, .062, 2.6)], 12, cap0=0, cap1=0), PAINT, color=flat("3A3D46"))


# ------------------------------------------------------------------ the cone

def centre(t):
    """The middle of the drawn-out cone, t from the ribs (0) to its tip (1)."""
    return Vector((.055 * math.sin(t * 3.4) * t, 1.045 - .965 * t, -.085 * t * t))


def girth(t):
    return .182 * (1 - t) ** 1.18 + .013 + .040 * math.exp(-((t - .035) / .055) ** 2)


def on_tail(links):
    ys = [1.0, .78, .54, .30]

    def fn(co):
        out = {}
        i = 0
        while i < 3 and co[1] < ys[i + 1]:
            i += 1
        # Each link hands over to the next across a wide band.
        near = min(range(4), key=lambda j: abs(co[1] - ys[j]))
        if near > 0 and abs(co[1] - ys[near]) < .085:
            w = vm.smoothstep(ys[near] + .085, ys[near] - .085, co[1])
            out = {links[near - 1]: 1 - w, links[near]: w}
        else:
            out = {links[i]: 1.0}
        return out
    return fn


def tail(b):
    links = [b.bone("_tail[%d]" % i) for i in range(4)]
    rule = on_tail(links)
    segs, rows, lobes, twist = 40, 44, 5, 6.6
    suit, char, ember = k.srgb("3A3C45"), k.srgb("2E1913"), k.srgb("B4501C")
    bm = bmesh.new()
    grid = []
    for j in range(rows + 1):
        t = j / rows
        c, r = centre(t), girth(t)
        ring = []
        for i in range(segs):
            a = math.tau * i / segs
            u = a + t * twist
            fold = math.sin(u * lobes)
            q = r * (1 + (.115 - .05 * t) * fold)
            # The top edge is torn into points where the suit gave way.
            y = c.y + (.030 * max(0.0, math.sin(a * 6 + .6)) if j == 0 else 0.0)
            ring.append(bm.verts.new((c.x + q * math.cos(a), y, c.z + q * math.sin(a) * .88)))
        grid.append(ring)
    for a, q in zip(grid, grid[1:]):
        for i in range(segs):
            m = (i + 1) % segs
            bm.faces.new((a[i], a[m], q[m], q[i]))
    # Closed inside the ribs and at the tip.
    top = bm.verts.new((0, .985, 0))
    low = bm.verts.new(centre(1.012))
    for i in range(segs):
        m = (i + 1) % segs
        bm.faces.new((grid[0][m], grid[0][i], top))
        bm.faces.new((grid[-1][i], grid[-1][m], low))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    def paint(co):
        t = min(max((1.045 - co[1]) / .965, 0.0), 1.0)
        c, r = centre(t), girth(t)
        a = math.atan2((co[2] - c.z) / .88, co[0] - c.x)
        fold = math.sin((a + t * twist) * lobes)
        base = suit + (char - suit) * vm.smoothstep(.10, .85, t)
        return tuple(base + (ember - base) * max(0.0, (-fold - .35) / .65) * vm.smoothstep(.10, .45, t) * .85)
    b.add(bm, PAINT_I, rule, color=paint)
    # Bright threads drawn out of the suit, wound round the cone in its folds.
    for i in range(6):
        t0, t1 = .10 + .055 * (i % 3), .985 - .02 * (i % 2)
        pts, rad = [], []
        for j in range(17):
            t = lerp(t0, t1, j / 16)
            c, r = centre(t), girth(t) * 1.10 + .012 * (1 - t)
            a = -t * twist + math.tau * (i + .25) / 6
            pts.append((c.x + r * math.cos(a), c.y, c.z + r * math.sin(a) * .88))
            rad.append(lerp(.0095, .0032, t) * min(1.0, .25 + j / 2.5))
        b.add(vm.tube(pts, .008, 6, rad), STRAND, rule, ao=False)
    # Rags of the suit's outer skin still hanging off the belt.
    body_bone = b.bone("torso")
    for deg, long, wide in ((22, .150, .078), (74, .105, .064), (128, .165, .084), (176, .110, .070), (226, .150, .080), (282, .120, .066), (330, .095, .060)):
        a = math.radians(deg)
        n = Vector((math.sin(a), 0, math.cos(a)))
        side = Vector((n.z, 0, -n.x))
        g = []
        for i in range(5):
            x = -1 + i / 2
            col = []
            for j in range(4):
                f = j / 3
                w = wide * .5 * (1 - f * .82)
                p = Vector((n.x * .186, 1.075 - long * f * (1 - .12 * abs(x)), n.z * .150)) + n * (.030 * math.sin(f * 2.6) + .004) + side * (x * w + .030 * f * f)
                col.append(p)
            g.append(col)
        out, back = k.shell(g, .008)
        b.add(vm.merge(out, back), SUIT_S, body_bone)


# ------------------------------------------------------------------ cable, rocks

def cable(b):
    links = [b.bone("_cable[%d]" % i) for i in range(3)]
    pts = along([(0, 1.235, -.290), (.035, 1.10, -.44), (.02, .86, -.575), (-.09, .60, -.655), (-.04, .36, -.735)], 18)

    def rule(co):
        if co[1] > .94:
            return {links[0]: 1.0}
        if co[1] > .86:
            w = vm.smoothstep(.94, .86, co[1])
            return {links[0]: 1 - w, links[1]: w}
        w = vm.smoothstep(.64, .56, co[1])
        return {links[1]: 1 - w, links[2]: w}
    # Laid wire: a core with two strands wound round it.
    b.add(vm.tube(pts, .0155, 8), "rgb:8D959D+metal+ink", rule)
    for q in (0, math.pi):
        lay = []
        for i in range(55):
            f = i / 54 * 18
            j = min(int(f), 17)
            p = pts[j].lerp(pts[j + 1], f - j)
            d = (pts[j + 1] - pts[j]).normalized()
            u = d.cross(Vector((1, 0, 0))).normalized()
            v = d.cross(u)
            a = f * 1.9 + q
            lay.append(p + (u * math.cos(a) + v * math.sin(a)) * .0135)
        b.add(vm.tube(lay, .0062, 4), PAINT, rule, color=flat("5C636B"))
    end = pts[-1]
    b.add(vm.cylinder(.024, .022, .050, 10, .004), BRASS_I, rule, local=tr(end.x, end.y - .012, end.z + .004) @ rot(x=16))
    # The burst end: eight wires splayed where it was cut.
    for i in range(8):
        a = math.tau * i / 8 + .3
        f = .030 + .022 * (i % 3)
        o = Vector((math.cos(a), 0, math.sin(a)))
        b.add(vm.tube([end + o * .010, end + o * (f * .55) + Vector((0, -.045, -.008)), end + o * f * 1.35 + Vector((0, -.072 - .012 * (i % 2), -.012))], .0055, 4, [.0065, .0055, .0030]),
              STEEL, rule)


def rocks(b):
    r = b.bone("_rocks")
    rng = random.Random(7)
    for i in range(17):
        a = math.tau * (i * .618) + rng.uniform(-.2, .2)
        d = rng.uniform(.43, .76)
        s = rng.choice((.017, .021, .026, .034, .040))
        lit = rng.random() < .3
        b.add(rock(i + 20, s), PAINT_I if s > .022 else PAINT, r, at="_rocks",
              local=tr(math.cos(a) * d, rng.uniform(-.030, .034), math.sin(a) * d) @ rot(x=rng.uniform(0, 180), y=rng.uniform(0, 360)),
              flat=True, color=flat(ROCK_LIT if lit else ROCK))


def build(b):
    body(b)
    tanks(b)
    helmet(b)
    arms(b)
    tail(b)
    cable(b)
    rocks(b)
    b.keep_part("_gas")
