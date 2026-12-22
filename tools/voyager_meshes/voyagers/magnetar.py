"""Magnetar, The Collapsed Star (Mage, Kestrel): a field researcher who became
part of a magnetar flare.

Made by Opus 5.6 (Dec 2026): a navy containment suit under a pale lab coat of
overlapping ceramic plates. There is no head: the back of her burst helmet
still stands on the collar like a broken eggshell, and the collapsed star
hangs where her face was, a cracked crust over blinding light with a pole
beam up and down. Magnetic fluid in the open collar stands up in spikes
toward it, bolts and helmet shards float round it, and three brass field
rings turn about it. A plasma bottle glows in the chest, a horseshoe
electromagnet is bolted to the back, and a compass that no longer works
hangs at the hip.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
TRIM = "trim+ink"
PALE = "rgb:C6CCDA+ink"
PALE_IN = "rgb:C6CCDA"
GLOVE = "rgb:232735+ink"
RUBBER = "rgb:171A24"
GOLD = "rgb:D6A02A+metal"
GOLD_INK = "rgb:D6A02A+metal+ink"
STEEL = "rgb:939BAD+metal"
CRUST = "rgb:3A2C2A"
GLOW = "tint"
EMIT = "var:_emit_mat"

BODY = k.Skin([(.705, .120, .100), (.665, .195, .136), (.60, .216, .152), (.50, .205, .155), (.40, .181, .143), (.30, .163, .130), (.20, .170, .133),
               (.10, .196, .147), (.03, .205, .152)], 2.4)
STAR = Vector((0, .98, 0))  # the core at rest, in the torso's space


def arc(r, a0, a1, n, y=0.0):
    return [(r * math.sin(math.radians(lerp(a0, a1, i / (n - 1)))), y, r * math.cos(math.radians(lerp(a0, a1, i / (n - 1))))) for i in range(n)]


def spike(base, tip, r, segs=6):
    """A thorn from base to tip, a little hollow in its flanks."""
    a, c = Vector(base), Vector(tip)
    return vm.tube([a, a.lerp(c, .3), a.lerp(c, .65), c], r, segs, [r, r * .60, r * .27, r * .04])


# ------------------------------------------------------------------ legs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.48, -.90)
    knee = vm.split(thigh, shin, -.48, .13)
    b.add(vm.loft([(.06, .100, .106, 2.3), (-.06, .108, .114, 2.3), (-.18, .102, .108, 2.3), (-.30, .090, .096, 2.3), (-.40, .080, .086, 2.3)], 16, cap0=.4, cap1=None),
          SUIT, knee, at=name)
    ribs = []
    for i in range(4):
        y = -.39 - i * .042
        ribs += [(y, .076, .082, 2.2), (y - .021, .088, .094, 2.2)]
    b.add(vm.loft(ribs + [(-.565, .076, .082, 2.2)], 14, cap0=None, cap1=None), TRIM, knee, at=name)
    b.add(vm.loft([(-.545, .080, .088, 2.3), (-.64, .084, .092, 2.3), (-.74, .076, .084, 2.3), (-.80, .072, .078, 2.3)], 16, cap0=None, cap1=None), SUIT, shin, at=name)
    # Kneepad.
    b.add(k.block(.082, .098, .030, .012, (.72, .8)), PALE, vm.split(thigh, shin, -.48, .05), at=name, local=tr(0, -.478, .092), flat=True)
    # Greave: a pale plate, gold round the top.
    gr = k.Skin([(-.545, .080, .088), (-.64, .084, .092), (-.74, .076, .084), (-.80, .072, .078)], 2.3)
    out, _ = gr.sheet([-62, -66, -58, -40], [62, 66, 58, 40], [-.565, -.635, -.725, -.80], .012, .014, 7)
    b.add(out, PALE, shin, at=name)
    b.add(vm.tube([gr.around(a, -.567, .013)[0] for a in range(-62, 63, 31)], .007, 5), GOLD, shin, at=name)
    # Heavy boot on a magnet sole that glows all round.
    k.boot(b, name, shin, -.97, GLOVE, sole="rgb:14161E+ink", w=1.20, length=1.02, top=.215, shaft=1.0)
    b.add(vm.loft([(-.950, .101, .154, 3.0, 0, .040), (-.932, .098, .151, 3.0, 0, .040)], 18, cap0=0, cap1=0), GLOW, shin, at=name, ao=False)
    b.add(vm.sphere_patch(.094, -88, 88, 3, 80, 10, 5, ry=.066, rz=.098, center=(0, -.928, .098)), SUIT, shin, at=name)
    for y in (-.795, -.768):
        b.add(vm.torus(.083, .0105, 16, 5, 1.0), GOLD, shin, at=name, local=tr(0, y, 0) @ vm.scl(1, 1, 1.06))


# ------------------------------------------------------------------ arms

def arm(b, name, side):
    upper, fore = b.arm(name, -.30)
    elbow = vm.split(upper, fore, -.30, .12)
    em = b.bone("_emitters[%d]" % (0 if side > 0 else 1))
    b.add(vm.loft([(.05, .078, .080, 2.2), (-.02, .088, .090, 2.2), (-.10, .080, .082, 2.2), (-.18, .072, .074, 2.2), (-.24, .076, .078, 2.2), (-.262, .082, .084, 2.2)],
                  16, cap0=.6, cap1=0), PALE, elbow, at=name)
    b.add(vm.torus(.081, .0075, 16, 5), GOLD, elbow, at=name, local=tr(0, -.262, 0))
    ribs = []
    for i in range(3):
        y = -.245 - i * .038
        ribs += [(y, .056, .058, 2.2), (y - .019, .066, .068, 2.2)]
    b.add(vm.loft(ribs + [(-.36, .056, .058, 2.2)], 14, cap0=None, cap1=None), TRIM, elbow, at=name)
    b.add(vm.loft([(-.345, .060, .062, 2.2), (-.40, .066, .068, 2.2), (-.47, .060, .062, 2.2), (-.50, .056, .058, 2.2)], 14, cap0=None, cap1=None), SUIT, fore, at=name)

    # Shoulder: two pale petals over a dark ball, gold on their rims.
    for j, (r, p0, p1, lift) in enumerate(((.118, -4, 58, .0), (.112, 26, 84, .020))):
        g, rim = [], []
        for i in range(11):
            yaw = math.radians(lerp(-88, 88, i / 10))
            dip = p0 - 14 * math.cos(yaw)
            col = []
            for n in range(5):
                p = math.radians(lerp(dip, p1, n / 4))
                col.append((side * math.cos(yaw) * math.cos(p) * r, r * math.sin(p) + lift - .018, math.sin(yaw) * math.cos(p) * r * 1.05))
            g.append(col)
            rim.append(col[0])
        out, _ = k.shell(g, .014)
        b.add(out, (SUIT, PALE)[j], upper, at=name, local=rot(z=-12 * side))
        b.add(vm.tube(rim, .0068, 5), GOLD, upper, at=name, local=rot(z=-12 * side))
    # Team light on the outside of the arm.
    b.add(k.block(.020, .075, .040, .005), "team", upper, at=name, local=tr(.079 * side, -.165, 0), ao=False, flat=True)

    # The field emitter: a ring magnet between two flanges, wound in gold.
    for y in (-.505, -.595):
        b.add(vm.cylinder(.078, .078, .022, 16, .006), GLOVE, fore, at=name, local=tr(0, y - .011, 0))
    b.add(vm.torus(.076, .021, 18, 6), EMIT, em, at=name, local=tr(0, -.550, 0), ao=False)
    for i in range(6):
        a = 60 * i + 30
        b.add(k.block(.026, .070, .026, .006), GOLD, fore, at=name, local=rot(y=a) @ tr(0, -.550, .092), flat=True)
    b.add(k.open_hand(side, .9, 1.18), GLOVE, fore, at=name, local=tr(0, -.612, 0))
    b.add(vm.cylinder(.021, .021, .010, 12, .003), EMIT, em, at=name, local=tr(-.019 * side, -.672, .004) @ rot(z=90 * side), ao=False)


# ------------------------------------------------------------------ body

COAT_Y = [.655, .60, .52, .43, .34, .25, .16]
COAT_A = [54, 45, 40, 39, 36, 32, 30]


def body(b, hips, torso):
    waist = vm.split(torso, hips, .14, .16)
    b.add(vm.loft([(-.10, .150, .110, 2.5), (-.04, .195, .140, 2.5), (.05, .204, .152, 2.5)], 18, cap0=.3, cap1=None), SUIT, hips, at="hips")
    b.add(BODY.mesh(24, cap0=.3), SUIT, waist, at="torso")
    # Soft ribs at the waist, where the coat stands open.
    for y in (.195, .225, .255, .285):
        b.add(vm.tube([BODY.around(a, y, .003)[0] for a in range(-40, 41, 16)], .0125, 5), RUBBER, waist, at="torso")

    # The coat: one pale shell from edge to edge round the back.
    out, _ = BODY.sheet(COAT_A, [360 - a for a in COAT_A], COAT_Y, .022, .020, 23)
    b.add(out, PALE, waist, at="torso")
    for s in (-1, 1):
        # Navy lapels folded back, piped in gold.
        ys = [.655, .60, .53, .46, .39, .32]
        a0 = [float(np.interp(-y, [-q for q in COAT_Y], COAT_A)) for y in ys]
        wide = [38, 40, 34, 24, 13, 2]
        inner, outer = [s * a for a in a0], [s * (a + w) for a, w in zip(a0, wide)]
        lap, _ = BODY.sheet(inner, outer, ys, .036, .014, 6)
        b.add(lap, SUIT, torso, at="torso")
        b.add(vm.tube([BODY.around(a, y, .037)[0] for a, y in zip(outer, ys)], .0062, 5), GOLD, torso, at="torso")
        b.add(vm.tube([BODY.around(s * a, y, .024)[0] for a, y in zip(COAT_A, COAT_Y)], .0068, 5), GOLD, waist, at="torso")
        # Dark seams of the coat's plates.
        b.add(vm.tube([BODY.around(s * a, y, .0225)[0] for a, y in ((98, .62), (104, .50), (112, .38), (112, .27), (106, .17))], .0045, 4), RUBBER, waist, at="torso")
    b.add(vm.tube([BODY.around(a, .385, .0225)[0] for a in range(113, 248, 15)], .0045, 4), RUBBER, waist, at="torso")

    # Belt: dark, with a team light on every side.
    b.add(vm.band(.090, .150, .236, .184, 2.4, .026, 26), TRIM, waist, at="torso")
    for y in (.090, .150):
        b.add(vm.band(y - .006, y + .006, .240, .188, 2.4, .022, 26), GOLD, waist, at="torso")
    for a, w in ((0, .100), (48, .040), (-48, .040), (90, .070), (-90, .070), (135, .040), (-135, .040), (180, .130)):
        p, n = BODY.around(a, .120, .044)
        b.add(k.block(w, .030, .018, .005), "team", waist, at="torso", local=k.place(p, n), ao=False, flat=True)

    bottle(b, torso)
    magnet(b, torso)


def bottle(b, torso):
    """The containment window: a magnetic bottle holding a pinch of star."""
    f = tr(0, .455, .172)
    oct_ = [Vector((x, y, 0)) for x, y in k.chamfered(.196, .250, .050)]
    b.add(k.plate(k.chamfered(.190, .244, .048), .030, .004), RUBBER, torso, at="torso", local=f @ tr(0, 0, -.018), flat=True)
    b.add(k.sweep(oct_, (0, 0, 1), k.chamfered(.046, .030, .008), close=True), TRIM, torso, at="torso", local=f @ tr(0, 0, -.004), flat=True)
    b.add(k.plate(k.chamfered(.140, .194, .034), .012, .002), GLOW, torso, at="torso", local=f @ tr(0, 0, -.002), ao=False, flat=True)
    neck = [(.012, -.088), (.036, -.062), (.036, -.044), (.014, -.022), (.014, -.008), (.040, .012), (.040, .034), (.012, .058), (.012, .088)]
    b.add(vm.lathe([(r, y) for r, y in neck], 10), "core", torso, at="torso", local=f @ tr(0, 0, .004) @ vm.scl(1, 1, .7), ao=False)
    for y in (-.090, -.015, .072):
        b.add(k.block(.148, .017, .046, .005), GOLD, torso, at="torso", local=f @ tr(0, y, .008), flat=True)
    for x, y in k.chamfered(.200, .254, .050):
        b.add(vm.ellipsoid(.0095, .0095, .007, 6, 4), STEEL, torso, at="torso", local=f @ tr(x, y, .018))


def magnet(b, torso):
    """A horseshoe electromagnet on the back, its poles up."""
    f = tr(0, .33, -.215) @ rot(x=3)
    path = [(-.105, .27, 0), (-.105, .17, 0), (-.105, .07, 0)] + [(-.105 * math.cos(math.radians(a)), -.105 * math.sin(math.radians(a)), 0) for a in range(15, 180, 25)] + [
        (.105, .07, 0), (.105, .17, 0), (.105, .27, 0)]
    b.add(k.sweep(path, (0, 0, 1), k.chamfered(.070, .068, .014)), SUIT, torso, at="torso", local=f, flat=True)
    for s in (-1, 1):
        x = .105 * s
        b.add(k.block(.076, .058, .078, .010), PALE, torso, at="torso", local=f @ tr(x, .290, 0), flat=True)
        b.add(k.block(.050, .018, .052, .004), GLOW, torso, at="torso", local=f @ tr(x, .322, 0), ao=False, flat=True)
        # Gold windings.
        for i in range(5):
            b.add(k.block(.086, .020, .088, .007), GOLD, torso, at="torso", local=f @ tr(x, .065 + i * .0235, 0), flat=True)
        b.add(k.block(.094, .014, .096, .004), GLOVE, torso, at="torso", local=f @ tr(x, .044, 0), flat=True)
        b.add(k.block(.094, .014, .096, .004), GLOVE, torso, at="torso", local=f @ tr(x, .180, 0), flat=True)
        # Lead up to the collar.
        b.add(vm.tube([(.105 * s, .53, -.230), (.170 * s, .575, -.225), (.200 * s, .640, -.195)], .013, 6), RUBBER, torso, at="torso")
    # Between the arms: a team light over a plate with two lit cells.
    b.add(k.block(.130, .250, .040, .008), TRIM, torso, at="torso", local=f @ tr(0, .115, .004), flat=True)
    b.add(k.block(.034, .170, .022, .005), "team", torso, at="torso", local=f @ tr(0, .125, -.022), ao=False, flat=True)


def skirt(b, hips, torso, thighs):
    """The coat below the belt: six columns of two overlapping plates."""
    def at(a, t, lift=0.0):
        r = math.radians(a)
        s, c = math.sin(r), math.cos(r)
        rx, rz = .232 + .085 * t, .178 + .095 * t
        q = (abs(s / rx) ** 2.3 + abs(c / rz) ** 2.3) ** (-1 / 2.3) + lift
        return Vector((s * q, .110 - .600 * t, c * q))
    #        node, middle angle, half width, length, thigh share, side
    for n, mid, half, long_, share in ((13, 0, 15, .72, .10), (12, -50, 29, 1.0, .42), (14, 50, 29, 1.0, .42), (10, 180, 19, 1.08, .08), (9, -132, 25, 1.04, .40), (11, 132, 25, 1.04, .40)):
        pb = b.bone("0/2/%d" % n)

        def rule(co, pb=pb, share=share):
            low = smoothstep(.02, -.40, co[1]) * share
            left = smoothstep(-.08, .08, co[0])
            top = smoothstep(.02, .10, co[1])
            return {q: w for q, w in {pb: (1 - low) * (1 - top), hips: top, thighs[0]: low * left, thighs[1]: low * (1 - left)}.items() if w > 0}
        cuts = (0.0, .52, 1.0)
        for j in range(2):
            t0, t1 = long_ * (cuts[j] - .05 * j), long_ * cuts[j + 1]
            g = []
            for i in range(7):
                u = i / 3 - 1
                cut = .055 * (abs(u) ** 1.5) * (1 if j else .5)
                g.append([at(mid + u * half * (1 + .05 * j), lerp(t0, t1 - cut, m / 4), .013 * (1 - j) + .010 * m / 4) for m in range(5)])
            out, _ = k.shell(g, .015)
            b.add(out, PALE, rule, at="torso")
            b.add(vm.tube([c[-1] for c in g], .0085 if j else .005, 5), GOLD, rule, at="torso")
            # A lit seam down the middle of each plate.
            v = (.14, .42, .70)
            pts = [at(mid, lerp(t0, t1, q), .013 * (1 - j) + .010 * q + .007) for q in v]
            nr = [Vector((math.sin(math.radians(mid)), .1, math.cos(math.radians(mid))))] * 3
            b.add(vm.ribbon(pts, nr, .020, .010), GLOW, rule, at="torso", ao=False)


# ------------------------------------------------------------------ collar, helmet

def collar(b, torso):
    b.add(vm.lathe([(.130, .610), (.215, .632), (.262, .668), (.266, .716), (.240, .748), (.212, .756)], 28, False, False), TRIM, torso, at="torso")
    b.add(vm.torus(.264, .017, 32, 7), "team", torso, at="torso", local=tr(0, .692, 0), ao=False)
    b.add(vm.lathe([(.216, .748), (.222, .776), (.196, .784), (.180, .762)], 28, False, False), GOLD_INK, torso, at="torso")
    b.add(vm.cylinder(.194, .194, .012, 20), RUBBER, torso, at="torso", local=tr(0, .740, 0), ao=False)
    b.add(vm.torus(.095, .010, 16, 4), GLOW, torso, at="torso", local=tr(0, .753, 0), ao=False)
    # Latches that held the helmet, some still shut.
    for i in range(6):
        a = 30 + 60 * i
        f = rot(y=a) @ tr(0, .732, .248) @ rot(x=-38)
        b.add(k.block(.052, .060, .030, .007), PALE, torso, at="torso", local=f, flat=True)
        b.add(k.block(.022, .034, .020, .004), GOLD, torso, at="torso", local=f @ tr(0, 0, .014), flat=True)
    # Magnetic fluid in the ring, drawn up in spikes toward the star.
    rng = np.random.default_rng(38)
    for i in range(13):
        a = math.radians(lerp(-84, 84, i / 12) + rng.uniform(-3, 3))
        base = Vector((.186 * math.sin(a), .752, .186 * math.cos(a)))
        aim = (STAR - base).normalized() + Vector((math.sin(a), 0, math.cos(a))) * .55
        b.add(spike(base, base + aim.normalized() * (.108 if i % 2 == 0 else .070) * rng.uniform(.9, 1.15), .021, 6), "rgb:10121B+metal", torso, at="torso")

    # What is left of the helmet: the back of the shell, its edge broken.
    jag = [.835, .800, .868, .842, .905, .880, .955, .925, .985, .930, 1.005, .960, .985, .915, .950, .885, .925, .850, .872, .806, .830]
    ys, rs = [.760, .80, .85, .90, .95, 1.0], [.200, .216, .229, .235, .234, .227]

    def wall(cols, rows, off):
        g = []
        for i in range(cols):
            u = i / (cols - 1)
            a = math.radians(lerp(82, 278, u))
            top = float(np.interp(u, [q / 20 for q in range(21)], jag))
            g.append([(math.sin(a) * (r + off), y, math.cos(a) * (r + off)) for y in [lerp(.765, top, j / (rows - 1)) for j in range(rows)] for r in [float(np.interp(y, ys, rs))]])
        return g
    out, lining = k.shell(wall(21, 4, 0), .014)
    b.add(out, PALE, torso, at="torso")
    b.add(lining, "rgb:FFFFFF", torso, at="torso", color=k.fade("241F2C", "E0A92E", .79, .99, 1), ao=False)
    b.add(vm.tube([(math.sin(math.radians(a)) * .232, .872 if 120 < a < 240 else .83, math.cos(math.radians(a)) * .232) for a in range(100, 261, 16)], .0055, 4), GOLD, torso, at="torso")


def drift(b):
    d = b.bone("_drift")
    for (x, y, z), r in (((.285, .040, .150), .024), ((-.300, .075, .060), .020), ((.250, .110, -.200), .018), ((-.215, .020, .235), .017)):
        to = (Vector((0, .18, 0)) - Vector((x, y, z))).normalized()
        q = vm.Matrix.Translation(Vector((x, y, z))) @ Vector((0, 1, 0)).rotation_difference(to).to_matrix().to_4x4()
        b.add(vm.cylinder(r, r, r * .9, 6), STEEL, d, at="_drift", local=q)
        b.add(vm.cylinder(r * .5, r * .5, r * 2.6, 6), STEEL, d, at="_drift", local=q @ tr(0, -r * 2.5, 0))
    s = b.bone("_shards")
    rng = np.random.default_rng(7)
    for yaw, pitch, size, r in ((205, 30, .062, .235), (140, 22, .050, .235), (258, 26, .046, .240), (98, 34, .036, .245), (175, 56, .042, .235)):
        y, p = math.radians(yaw), math.radians(pitch)
        n = Vector((math.sin(y) * math.cos(p), math.sin(p), math.cos(y) * math.cos(p)))
        m = 5
        ring = [(size * rng.uniform(.65, 1.1) * math.cos(2 * math.pi * i / m), size * rng.uniform(.65, 1.1) * math.sin(2 * math.pi * i / m)) for i in range(m)]
        b.add(k.shard([(px, py, z - (px * px + py * py) * 2) for px, py in ring for z in (-.006, .006)], 0), PALE_IN, s, at="_shards", local=k.place(n * r, n), flat=True)


# ------------------------------------------------------------------ the star

def star(b):
    head, core = b.bone("head"), b.bone("_core")
    b.add(vm.ellipsoid(.130, .130, .130, 24, 14), "var:_core_mat", core, at="_core", ao=False)
    # A crust of dead iron, broken off above: long shards cup it from below.
    rng = np.random.default_rng(38)
    tops = [6, -20, 24, -12, 2, -26, 30, -8, 14]
    for i, top in enumerate(tops):
        mid, w = 360 * i / len(tops) + rng.uniform(-4, 4), 180 / len(tops)
        lean = rng.uniform(-9, 9)
        shape = []
        for pitch, half, off in ((-66, .80, 0), (-42, .86, 0), (lerp(-42, top, .55), .66, lean * .5), (top, .06, lean)):
            for q in (-1, 1):
                y, p = math.radians(mid + off + q * w * half), math.radians(pitch)
                n = Vector((math.sin(y) * math.cos(p), math.sin(p), math.cos(y) * math.cos(p)))
                shape += [n * .124, n * .1405]
        b.add(k.shard(shape, 0), CRUST, core, at="_core", flat=True, ao=False)
    # The poles: a brass cap and a beam that narrows to a point.
    for s in (1.0, -1.0):
        q = rot(x=0 if s > 0 else 180)
        ln = .47 if s > 0 else .20
        b.add(vm.lathe([(.030, 0), (.022, ln * .22), (.027, ln * .42), (.014, ln * .72), (.002, ln)], 10), "core", head, at="head", local=q @ tr(0, .135, 0), ao=False)
        b.add(vm.lathe([(.062, .118), (.068, .132), (.058, .150), (.034, .152)], 16, False, False), GOLD_INK, head, at="head", local=q)
        if s > 0:
            for y, r in ((.250, .046), (.330, .034)):
                b.add(vm.torus(r, .0065, 16, 5), GOLD, head, at="head", local=tr(0, y, 0))


def rings(b):
    """Three field rings: brass bands with a lit line and marks, a charge riding each."""
    for i in range(3):
        name = "_fields[%d]" % i
        fb = b.bone(name)
        r, long_ = .3075 + i * .07, 1.28
        n = 38
        path = [(r * math.cos(2 * math.pi * j / n), 0, r * long_ * math.sin(2 * math.pi * j / n)) for j in range(n)]
        b.add(k.sweep(path, (0, 1, 0), [(.0135, -.006), (.0135, .003), (.008, .007), (-.008, .007), (-.0135, .003), (-.0135, -.006)], close=True), GOLD, fb, at=name)
        lit = [(x * (1 + .009 / r), 0, z * (1 + .009 / r)) for x, _, z in path]
        b.add(k.sweep(lit, (0, 1, 0), [(.0045, -.003), (.0045, .002), (-.0045, .002), (-.0045, -.003)], close=True), "core", fb, at=name, ao=False)
        for j in range(12):
            a = 2 * math.pi * (j + .5) / 12
            b.add(k.bar(.008, .036, .008), CRUST, fb, at=name, local=tr(r * math.cos(a), 0, r * long_ * math.sin(a)) @ rot(y=-math.degrees(a)), flat=True)
        c = tr(.31 + i * .07, 0, 0)
        b.add(vm.ellipsoid(.034, .034, .034, 10, 6), "core", fb, at=name, local=c, ao=False)
        for s in (-1, 1):
            b.add(vm.torus(.026, .009, 12, 5), GOLD, fb, at=name, local=c @ tr(0, 0, .030 * s) @ rot(x=90))


def hip(b, hips):
    # The compass, on a short chain.
    c = b.bone("_compass")
    b.add(vm.tube([(0, .03, 0), (-.012, -.02, .004), (-.014, -.07, 0)], .0075, 5), GOLD, c, at="_compass")
    f = tr(-.018, -.120, 0) @ rot(y=-90) @ rot(x=90)
    b.add(vm.cylinder(.054, .054, .024, 18, .005), GOLD_INK, c, at="_compass", local=f @ tr(0, -.012, 0))
    b.add(vm.cylinder(.043, .043, .008, 16), "rgb:F2EBD8", c, at="_compass", local=f @ tr(0, .008, 0), ao=False)
    g = f @ tr(0, .018, 0) @ rot(x=-90) @ rot(z=28)
    b.add(vm.slab([(-.009, 0), (.009, 0), (0, .037)], .005, 0), "rgb:C4392E", c, at="_compass", local=g, ao=False, flat=True)
    b.add(vm.slab([(.009, 0), (-.009, 0), (0, -.037)], .005, 0), RUBBER, c, at="_compass", local=g, ao=False, flat=True)
    # Her field notebook in a strap on the other side.
    n = tr(.262, .010, .020) @ rot(z=5) @ rot(y=90)
    b.add(k.block(.110, .145, .040, .006), "rgb:7A4A2C+ink", hips, at="hips", local=n, flat=True)
    b.add(k.block(.100, .150, .026, .003), "rgb:F2EBD8", hips, at="hips", local=n @ tr(.008, 0, 0), flat=True)
    b.add(k.block(.022, .156, .048, .004), GOLD, hips, at="hips", local=n @ tr(-.018, 0, 0), flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    thighs = b.bone("leg_l", "thigh"), b.bone("leg_r", "thigh")
    skirt(b, hips, torso, thighs)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    collar(b, torso)
    drift(b)
    star(b)
    rings(b)
    hip(b, hips)
