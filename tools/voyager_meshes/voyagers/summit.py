"""Summit, Engage (Home): the Highpoint Surveyor, first up every new peak.

Made by Opus 5.6 (Dec 2026): a sealed cream climbing helmet, its amber glacier
visor mirroring a ridge line, with a breather over the chin; a quilted cream jacket with gold shoulder yokes, a
fleece collar and the team stripe; a red climbing harness hung with ice screws
and carabiners; slate trousers, cream gaiters and crampon boots. The alpine
pack carries the landing beacon and a pennant on the left, the grapple launcher on the right
and the red rope on top; its cream outer shell comes off in Second Wind. The
ice axe has a red shaft and a curved, toothed steel pick.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SLATE = "hull+ink"
CREAM = "rgb:EAD9B2+ink"
GOLD = "rgb:E8AC3E+ink"
RED = "rgb:C4362B+ink"
STEEL = "rgb:B9C2CC+metal+ink"
IRON = "rgb:444A53+metal+ink"
BLACK = "rgb:1C1D21"
PAINT = "rgb:FFFFFF+ink"
AMBER = "rgb:F2A02A+metal"

ELBOW, KNEE, ANKLE, FLOOR = -.30, -.46, -.80, -.905

# The jacket's outside, torso space.
BODY = k.Skin([(.735, .125, .105), (.695, .205, .140), (.63, .250, .166), (.52, .256, .176), (.40, .240, .170), (.28, .220, .160),
               (.17, .210, .155), (.05, .232, .168), (-.09, .260, .200)], 2.6)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def quilt(rings, step, puff, n):
    """Loft rings for a down-filled sleeve or body: even baffles between
    stitched seams. `rings`: (y, rx, rz), high to low."""
    ys = [-r[0] for r in rings]
    top, low = rings[0][0], rings[-1][0]
    count = max(1, round((top - low) / step))
    out = []
    for i in range(count * 3 + 1):
        y = lerp(top, low, i / (count * 3))
        d = -puff if i % 3 == 0 else 0.0
        out.append((y, float(np.interp(-y, ys, [r[1] for r in rings])) + d, float(np.interp(-y, ys, [r[2] for r in rings])) + d, n))
    return out


# ------------------------------------------------------------------ head

HELM = k.Skin([(.168, .040, .048), (.148, .086, .102), (.110, .126, .146), (.055, .147, .170), (-.010, .152, .176), (-.070, .146, .168),
               (-.120, .130, .146), (-.165, .108, .116)], 2.2)


def visor(yaw, t, lift):
    """The faceplate: a wide amber lens with a notch over the breather."""
    low = -.066 + .030 * math.exp(-(yaw / 17) ** 2)
    high = .072 - .020 * (yaw / 72) ** 2
    return HELM.around(yaw, lerp(low, high, t), lift + .010 * math.sin(math.pi * t))[0]


def head(b):
    """A sealed climbing helmet: nobody goes bareheaded out here."""
    h = b.bone("head")
    b.add(HELM.mesh(26, cap0=.3, cap1=0), CREAM, h, at="head")

    # The glacier visor, the last ridge climbed mirrored in it.
    yaws = [lerp(-72, 72, i / 16) for i in range(17)]
    out, _ = k.shell([[visor(y, t, .014) for t in (0, .2, .4, .6, .8, 1)] for y in yaws], .008)
    b.add(out, AMBER, h, at="head", ao=False, color=k.fade("C2661A", "FFDE8E", -.05, .07, 1))
    ridge = [(-60, .16), (-50, .34), (-41, .26), (-27, .66), (-16, .40), (-7, .52), (7, .24), (22, .46), (32, .34), (46, .22), (58, .12)]
    bm = vm.bmesh.new()
    rows = [[bm.verts.new(visor(y, lerp(.0, t, u), .0165)) for y, t in ridge] for u in (0, .5, 1)]
    for lo, hi in zip(rows, rows[1:]):
        for i in range(len(ridge) - 1):
            bm.faces.new((lo[i], lo[i + 1], hi[i + 1], hi[i]))
    b.add(bm, AMBER, h, at="head", ao=False, color=flat("6E3410"))
    for y0, y1 in ((38, 46), (49, 52)):
        bm = vm.bmesh.new()
        g = [[bm.verts.new(visor(y + 9 * t, t, .0165)) for t in (.50, .70, .90)] for y in (y0, y1)]
        for i in range(2):
            bm.faces.new((g[0][i], g[1][i], g[1][i + 1], g[0][i + 1]))
        b.add(bm, AMBER, h, at="head", ao=False, color=flat("FFF6DC"))
    edge = [visor(y, 0, .018) for y in yaws] + [visor(y, 1, .018) for y in reversed(yaws)]
    b.add(k.sweep(edge, (0, 1, 0), k.ring_pts(.012, .012, 6), close=True), IRON, h, at="head")

    # Brow guard in gold, and a keel over the crown.
    brow = [HELM.around(y, .098 - .020 * (y / 74) ** 2, .010)[0] for y in [lerp(-74, 74, i / 12) for i in range(13)]]
    b.add(k.sweep(brow, (0, 1, 0), k.chamfered(.026, .030, .007)), GOLD, h, at="head", flat=True)
    pts = []
    for i in range(11):
        a = math.radians(lerp(-52, 78, i / 10))
        pts.append((0, .168 * math.cos(a) ** .62 + .010, -.178 * math.sin(a)))
    b.add(k.sweep(pts, (1, 0, 0), k.chamfered(.044, .026, .006)), GOLD, h, at="head", flat=True)
    # Two vents beside it.
    for s in (-1, 1):
        for yaw, y in ((28, .128), (40, .118)):
            p, n = HELM.around(yaw * s, y, .001)
            b.add(k.block(.030, .012, .010, .002), BLACK, h, at="head", local=k.place(p, n + Vector((0, .5, 0))), flat=True)

    # Breather sealed over the chin: a snout, a valve and two filter cans.
    m = tr(0, -.106, .140) @ rot(x=10)
    b.add(vm.deform(vm.ellipsoid(.080, .052, .066, 16, 9), lambda v: Vector((v.x * (1 - .25 * smoothstep(.0, .05, v.y)), v.y, v.z))), IRON, h, at="head", local=m)
    b.add(vm.cylinder(.028, .025, .022, 12, .004), GOLD, h, at="head", local=m @ tr(0, -.004, .054) @ rot(x=90))
    for i in range(3):
        b.add(k.bar(.032 - .006 * abs(i - 1), .005, .006), BLACK, h, at="head", local=m @ tr(0, .006 - i * .010, .077))
    for s in (-1, 1):
        f = m @ tr(.062 * s, -.012, .026) @ rot(y=50 * s) @ rot(x=90)
        b.add(vm.cylinder(.034, .031, .034, 12, .005), SLATE, h, at="head", local=f)
        b.add(vm.cylinder(.022, .019, .010, 10, .002), STEEL, h, at="head", local=f @ tr(0, .032, 0))
        # Ribbed air hose round the jaw to the ear pod.
        pts = [(.058, -.122, .176), (.108, -.126, .170), (.146, -.112, .118), (.168, -.080, .056), (.166, -.030, .000), (.158, .0, -.020)]
        path = []
        for i in range(16):
            u = i / 15 * (len(pts) - 1)
            n = min(int(u), len(pts) - 2)
            p = Vector(pts[n]).lerp(Vector(pts[n + 1]), u - n)
            path.append((p.x * s, p.y, p.z))
        b.add(vm.tube(path, .018, 7, [.0205 if i % 2 else .0155 for i in range(16)]), SLATE, h, at="head")
        pod = tr(.148 * s, .004, -.022) @ rot(z=-90 * s)
        b.add(vm.cylinder(.050, .044, .034, 14, .007), IRON, h, at="head", local=pod)
        b.add(vm.cylinder(.028, .024, .012, 12, .004), GOLD, h, at="head", local=pod @ tr(0, .032, 0))
        b.add(k.block(.030, .034, .066, .008), IRON, h, at="head", local=tr(.172 * s, .058, .010), flat=True)
        b.add(k.block(.020, .022, .012, .003), "core", h, at="head", local=tr(.172 * s, .058, .046), ao=False, flat=True)
    # The gasket and ring that lock the helmet to the suit.
    b.add(vm.loft([(-.215, .112, .108, 2.1), (-.150, .108, .112, 2.1)], 16, cap0=0, cap1=0), IRON, h, at="head")
    b.add(vm.band(-.182, -.162, .124, .126, 2.1, .022, 20), GOLD, h, at="head")



# ------------------------------------------------------------------ body

def yoke(u, a, off=0.0):
    """Over the shoulder: u 0..1 from the neck out, a 0 (front) to 180 (back)."""
    a = math.radians(a)
    return Vector((lerp(.105, .262, u), .585 + (lerp(.160, .122, u) + off) * math.sin(a), (lerp(.186, .176, u) + off) * math.cos(a)))


def body(b, hips, torso, thighs):
    waist = vm.split(torso, hips, .15, .18)

    def hem(co):
        w = waist(co)
        leg = smoothstep(.02, -.12, co[1]) * .50
        left = smoothstep(-.08, .08, co[0])
        out = {i: v * (1 - leg) for i, v in w.items()}
        out[thighs[0]], out[thighs[1]] = leg * left, leg * (1 - left)
        return out
    rows = quilt(BODY.rings[1:], .088, .013, 2.6)
    b.add(vm.loft([(.735, .125, .105, 2.4)] + rows, 22, cap0=.2, cap1=None), CREAM, hem, at="torso")
    b.add(vm.band(-.112, -.082, .266, .206, 2.6, .020, 24), GOLD, hem, at="torso")
    b.add(vm.loft([(.0, .205, .150, 2.6), (-.08, .205, .150, 2.6), (-.13, .16, .13, 2.6)], 18, cap0=None, cap1=.5), SLATE, hips, at="torso")

    # Zip under a gold storm flap, and the stripe of team light.
    pts = [BODY.on(0, y, .010) for y in (.70, .64, .57, .48, .38, .28, .19, .10, .01, -.08)]
    b.add(vm.ribbon([p for p, _ in pts], [m for _, m in pts], .036, .020), GOLD, hem, at="torso")
    b.add(vm.band(.452, .500, .264, .186, 2.6, .024, 24), "team", torso, at="torso", ao=False)

    # Fleece collar, open at the throat.
    ring = []
    for i in range(18):
        a = math.radians(lerp(14, 346, i / 17))
        ring.append((.146 * math.sin(a), .712 - .026 * math.cos(a), .006 + .144 * math.cos(a)))
    b.add(vm.tube(ring, .034, 7, [.024 if i in (0, 17) else .036 + .004 * (i % 2) for i in range(18)]), PAINT, torso, at="torso", color=flat("F5EBD6"))
    b.add(vm.loft([(.66, .178, .142, 2.3), (.70, .150, .130, 2.2), (.725, .135, .120, 2.2)], 16, cap0=None, cap1=None), CREAM, torso, at="torso")

    # Gold yokes with a lit outer edge, seen from above in a match.
    for s in (-1, 1):
        arc = [lerp(-4, 184, i / 10) for i in range(11)]
        g = [[Vector((p.x * s, p.y, p.z)) for p in (yoke(u, a) for a in arc)] for u in (0, .33, .67, 1)]
        out, _ = k.shell(g, .020)
        b.add(out, GOLD, torso, at="torso")
        b.add(vm.tube([Vector((p.x * s, p.y, p.z)) for p in (yoke(1.0, a, .003) for a in arc)], .0095, 5), "team", torso, at="torso", ao=False)

    # Pack straps: over the yokes, down the chest and round under the arms.
    for s in (-1, 1):
        pts, nrm = [], []
        for a in (165, 140, 115, 90, 65, 40, 18):
            p = yoke(.20, a, .024)
            pts.append(Vector((p.x * s, p.y, p.z)))
            nrm.append(Vector((0, math.sin(math.radians(a)), math.cos(math.radians(a)))))
        for x, y in ((.140, .56), (.143, .48), (.150, .39), (.168, .31)):
            p, m = BODY.on(x * s, y, .030)
            pts.append(p)
            nrm.append(m)
        for a, y in ((72, .25), (100, .215), (128, .20)):
            p, m = BODY.around(a * s, y, .022)
            pts.append(p)
            nrm.append(m)
        w = [.058] * 9 + [.050, .038, .030, .030, .030]
        b.add(vm.ribbon(pts, nrm, .058, .020, w), SLATE, torso, at="torso")
        p, m = BODY.on(.150 * s, .385, .036)
        b.add(k.block(.072, .042, .020, .006), STEEL, torso, at="torso", local=k.place(p, m), flat=True)
        p, m = BODY.on(.140 * s, .565, .034)
        b.add(k.block(.066, .022, .016, .004), GOLD, torso, at="torso", local=k.place(p, m), flat=True)
    # Sternum strap, and a survey compass on the right-hand strap.
    b.add(vm.ribbon([BODY.on(x, .405, .034)[0] for x in (-.13, -.065, 0, .065, .13)], [(0, 0, 1)] * 5, .022, .010), RED, torso, at="torso")
    p, m = BODY.on(0, .405, .040)
    b.add(k.block(.050, .036, .018, .005), IRON, torso, at="torso", local=k.place(p, m), flat=True)

    # Harness: a padded red belt, buckle, belay loop, leg loops.
    b.add(vm.band(.090, .152, .242, .182, 2.6, .030, 20), RED, waist, at="torso")
    b.add(vm.band(.114, .128, .245, .185, 2.6, .030, 20), GOLD, waist, at="torso")
    b.add(k.block(.086, .072, .026, .008), STEEL, waist, at="torso", local=tr(0, .121, .186), flat=True)
    b.add(k.block(.050, .036, .020, .005), IRON, waist, at="torso", local=tr(0, .121, .197), flat=True)
    b.add(vm.moved(vm.torus(.036, .010, 10, 5), rot(z=90)), RED, hips, at="torso", local=tr(0, .058, .202))
    # Charge pouch on the left hip: three red canisters under a gold flap.
    p, m = BODY.around(66, .055, .054)
    f = k.place(p, m) @ rot(z=-3)
    b.add(k.block(.150, .125, .076, .014), SLATE, hips, at="torso", local=f, flat=True)
    b.add(k.block(.158, .040, .086, .010), GOLD, hips, at="torso", local=f @ tr(0, .020, .002), flat=True)
    for i in range(3):
        c = f @ tr(-.046 + i * .046, .050, 0)
        b.add(vm.cylinder(.020, .020, .044, 8, .004), RED, hips, at="torso", local=c)
        b.add(vm.cylinder(.009, .009, .056, 6), STEEL, hips, at="torso", local=c)


def carabiner(b, role, bone, name, local, r=.026):
    pts = [(r * .72 * math.cos(a), r * 1.35 * math.sin(a), 0) for a in [2 * math.pi * i / 10 for i in range(10)]]
    b.add(k.sweep(pts, (0, 0, 1), k.ring_pts(.007, .007, 4), close=True), role, bone, at=name, local=local)


def racks(b):
    """Gear swinging from the harness: ice screws on the right, carabiners and
    a loop of cord behind the pouch on the left."""
    r = b.bone("_rack_r")
    b.add(vm.tube([(0, .010, .085), (-.012, -.012, .045), (-.014, -.016, 0), (-.012, -.012, -.045), (0, .010, -.085)], .009, 6), BLACK, r, at="_rack_r")
    for i, z in enumerate((.052, .010, -.032)):
        m = tr(-.018, -.022, z) @ rot(z=-5, x=(-4, 0, 4)[i])
        carabiner(b, (GOLD, STEEL, GOLD)[i], r, "_rack_r", m @ tr(0, -.022, 0) @ rot(y=90), .024)
        s = m @ tr(0, -.052, 0)
        b.add(k.block(.028, .020, .040, .005), RED, r, at="_rack_r", local=s, flat=True)
        screw = [(-.008 - j * .0135, (.013 if j % 2 else .0095), (.013 if j % 2 else .0095), 2) for j in range(8)]
        b.add(vm.loft(screw, 6, cap0=0, cap1=1.6), STEEL, r, at="_rack_r", local=s)
    q = b.bone("_rack_l")
    for i, z in enumerate((-.020, -.055)):
        m = tr(.010, -.020 - .012 * i, z) @ rot(z=6)
        carabiner(b, (STEEL, GOLD)[i], q, "_rack_l", m @ rot(y=90), .026)
    for i in range(2):
        b.add(vm.moved(vm.torus(.040 - i * .006, .0075, 12, 4), rot(z=90) @ vm.scl(1.7, 1, 1)), RED, q, at="_rack_l", local=tr(.012 + i * .012, -.105, -.040 - i * .008))


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, KNEE, ANKLE)
    knee = vm.split(thigh, shin, KNEE, .14)
    b.add(vm.loft([(.06, .100, .108, 2.3), (-.06, .108, .114, 2.3), (-.20, .102, .108, 2.3), (-.32, .090, .096, 2.3), (-.385, .094, .099, 2.3), (-.42, .083, .088, 2.3),
                   (-.46, .087, .091, 2.3), (-.495, .080, .085, 2.3), (-.54, .086, .090, 2.3)], 12, cap0=.5, cap1=None), SLATE, knee, at=name)
    # Leg loop of the harness with a riser up to the belt, a thigh pocket.
    b.add(vm.band(-.192, -.150, .114, .120, 2.3, .022, 14), RED, thigh, at=name)
    b.add(k.block(.044, .054, .020, .005), STEEL, thigh, at=name, local=tr(.0, -.171, .121), flat=True)
    sk = k.Skin([(-.06, .108, .114), (-.20, .102, .108), (-.32, .090, .096)], 2.3)
    p, m = sk.around(90 * side, -.250, .012)
    b.add(k.block(.110, .120, .032, .010), SLATE, thigh, at=name, local=k.place(p, m), flat=True)
    b.add(k.block(.116, .030, .040, .006), GOLD, thigh, at=name, local=k.place(p + Vector((0, .044, 0)), m), flat=True)
    # Knee pad in two plates.
    pad = vm.split(thigh, shin, KNEE, .05)
    b.add(vm.ellipsoid(.070, .066, .040, 10, 6), CREAM, pad, at=name, local=tr(0, -.445, .080))
    b.add(vm.ellipsoid(.058, .040, .030, 10, 6), GOLD, pad, at=name, local=tr(0, -.452, .098))
    # Boot, then the gaiter over it: flared at the top, laced in front.
    b.add(vm.loft([(FLOOR + .020, .076, .140, 2.8, 0, .042), (FLOOR + .045, .084, .150, 2.8, 0, .042), (FLOOR + .085, .082, .130, 2.5, 0, .030),
                   (FLOOR + .125, .074, .090, 2.3, 0, .010)], 16, cap0=0, cap1=None), SLATE, shin, at=name)
    b.add(vm.loft([(FLOOR, .084, .154, 3.0, 0, .042), (FLOOR + .026, .090, .160, 3.0, 0, .042)], 16, cap0=0, cap1=0), BLACK, shin, at=name)
    g = [(-.545, .104, .110, 2.3), (-.565, .110, .116, 2.3), (-.62, .102, .108, 2.3), (-.70, .092, .100, 2.3), (-.755, .088, .102, 2.3, 0, .004),
         (-.805, .096, .124, 2.4, 0, .020), (-.835, .100, .142, 2.5, 0, .032)]
    b.add(vm.loft(g, 14, cap0=0, cap1=0), CREAM, shin, at=name)
    b.add(vm.band(-.578, -.542, .115, .121, 2.3, .020, 14), GOLD, shin, at=name)
    b.add(vm.band(-.850, -.826, .105, .148, 2.5, .016, 16, cz=.032), GOLD, shin, at=name)
    front = [(-.590, .112), (-.65, .110), (-.71, .104), (-.76, .110), (-.805, .146)]
    b.add(vm.ribbon([(0, y, z) for y, z in front], [(0, 0, 1)] * 4 + [(0, .6, 1)], .030, .012), BLACK, shin, at=name)
    for y, z in ((-.625, .114), (-.665, .111), (-.705, .108), (-.745, .110)):
        for s in (-1, 1):
            b.add(k.bar(.040, .008, .010), GOLD, shin, at=name, local=tr(0, y, z) @ rot(z=28 * s))
    crampon(b, name, shin)


def crampon(b, name, shin):
    """A steel frame strapped under the boot: ten points, two of them forward."""
    y = FLOOR - .004
    rail = [(.088 * math.sin(a) * (1.0 if math.cos(a) > 0 else .86), y, .042 + .158 * math.cos(a)) for a in [2 * math.pi * i / 14 for i in range(14)]]
    b.add(k.sweep(rail, (0, 1, 0), [(.006, -.013), (.006, .013), (-.006, .013), (-.006, -.013)], close=True), STEEL, shin, at=name, flat=True)

    def spike(p, d, r, ln):
        m = tr(*p) @ Vector(d).to_track_quat('Y', 'Z').to_matrix().to_4x4()
        b.add(vm.loft([(0, r, r * .55, 2), (ln, r * .12, r * .12, 2)], 5, cap0=0, cap1=0), STEEL, shin, at=name, local=m)
    for s in (-1, 1):
        for z in (.140, .040, -.050):
            spike((.080 * s, y + .004, z), (.12 * s, -1, .10), .017, .040)
        spike((.034 * s, y + .004, .194), (0, -.75, 1), .016, .042)
        # Strap over the instep.
        b.add(vm.ribbon([(.090 * s, y + .010, .085), (.092 * s, FLOOR + .060, .090), (.052 * s, FLOOR + .092, .100), (0, FLOOR + .098, .104)],
                        [(s, 0, 0), (s, .2, 0), (.5 * s, 1, .3), (0, 1, .3)], .026, .008), RED, shin, at=name)
    b.add(k.block(.034, .016, .036, .004), STEEL, shin, at=name, local=tr(0, FLOOR + .102, .106) @ rot(x=20), flat=True)


def arm(b, name, side):
    upper, fore = b.arm(name, ELBOW)
    elbow = vm.split(upper, fore, ELBOW, .12)
    sleeve = quilt([(.055, .078, .080), (.02, .098, .100), (-.08, .096, .098), (-.18, .086, .088), (-.262, .080, .082)], .088, .011, 2.1)
    b.add(vm.loft(sleeve, 14, cap0=.55, cap1=None), CREAM, elbow, at=name)
    # Slate elbow with a pad, cream forearm shell, gold cuff.
    b.add(vm.loft([(-.235, .078, .080, 2.1), (-.27, .074, .076, 2.1), (-.30, .076, .078, 2.1), (-.33, .070, .072, 2.1), (-.37, .072, .074, 2.1)], 14, cap0=None, cap1=None),
          SLATE, elbow, at=name)
    b.add(vm.ellipsoid(.052, .056, .030, 10, 7), GOLD, vm.split(upper, fore, ELBOW, .04), at=name, local=tr(.012 * side, -.300, -.066))
    b.add(vm.loft([(-.345, .080, .082, 2.1), (-.36, .084, .086, 2.1), (-.43, .078, .080, 2.1), (-.485, .068, .070, 2.1)], 14, cap0=None, cap1=None), CREAM, fore, at=name)
    b.add(vm.band(-.372, -.346, .089, .091, 2.1, .014, 14), GOLD, fore, at=name)
    # Glove gauntlet.
    b.add(vm.loft([(-.468, .078, .080, 2.1), (-.482, .080, .082, 2.1), (-.53, .062, .066, 2.1), (-.565, .052, .058, 2.1)], 14, cap0=None, cap1=None), SLATE, fore, at=name)
    b.add(vm.band(-.538, -.516, .068, .072, 2.1, .014, 14), RED, fore, at=name)
    if side > 0:
        b.add(vm.band(-.440, -.414, .085, .087, 2.1, .012, 14), "team", fore, at=name, ao=False)
        # Mission patch, wrist altimeter, and an open hand for charges.
        pt = tr(.104, -.118, 0) @ rot(z=-90)
        b.add(vm.cylinder(.040, .040, .012, 14, .003), IRON, upper, at=name, local=pt)
        peak = [(-.026, -.016), (.028, -.016), (.012, .004), (.006, -.002), (-.006, .020)]
        b.add(vm.slab(peak, .012, .001, 1), CREAM, upper, at=name, local=tr(.115, -.118, 0) @ rot(y=90), flat=True)
        w = tr(.074, -.470, .030) @ rot(y=70)
        b.add(vm.cylinder(.030, .028, .018, 12, .004), GOLD, fore, at=name, local=w @ rot(x=90))
        b.add(vm.ellipsoid(.021, .021, .006, 10, 4), "core", fore, at=name, local=w @ tr(0, 0, .019), ao=False)
        b.add(k.open_hand(1, 1.25, 1.18), SLATE, fore, at=name, local=tr(0, -.560, .004))
        b.add(k.block(.018, .040, .080, .006), CREAM, fore, at=name, local=tr(.026, -.630, .006), flat=True)
    else:
        # The right hand is closed on the axe, a little outside the wrist.
        m = tr(-.030, -.640, 0) @ rot(x=-24) @ vm.scl(1.22, 1.22, 1.22)
        b.add(k.fist(1, .021), SLATE, fore, at=name, local=m)
        # The wrist leans out to meet the palm.
        b.add(vm.loft([(-.545, .054, .060, 2.1), (-.580, .046, .056, 2.1, -.030, .004), (-.622, .040, .054, 2.1, -.058, .010)], 12, cap0=None, cap1=0), SLATE, fore, at=name)
        b.add(k.block(.020, .070, .100, .006), CREAM, fore, at=name, local=m @ tr(-.054, .012, 0), flat=True)


# ------------------------------------------------------------------ pack

def coil(b):
    """Three turns of rope lying on the lid, bound twice, a loose end."""
    c = b.bone("_coil")
    twist = lambda co: tuple(k.srgb("D0402F") if (math.atan2(co[2], co[0]) * 9 + co[1] * 30) % math.pi < 2.1 else k.srgb("8E2219"))
    for i, (y, rx, rz) in enumerate(((-.022, .172, .118), (.026, .180, .124), (.074, .166, .112))):
        pts = [(rx * math.cos(a), y + .008 * math.sin(a * 2 + i * 2), rz * math.sin(a) - .035) for a in [2 * math.pi * j / 22 for j in range(22)]]
        b.add(k.sweep(pts, (0, 1, 0), k.ring_pts(.030, .030, 6), close=True), PAINT, c, at="_coil", color=twist)
    for s in (-1, 1):
        b.add(k.block(.050, .168, .086, .014), GOLD, c, at="_coil", local=tr(.172 * s, .026, -.035), flat=True)
    # No ink on the loose end: it hides away from the pack and would leave a dot.
    e = b.bone("_rope_end")
    pts = [(0, .0, .0), (.004, -.030, -.040), (.002, -.090, -.056), (-.006, -.160, -.058), (.004, -.230, -.056), (-.002, -.290, -.056)]
    b.add(vm.tube(pts, .017, 7), RED[:-4], e, at="_rope_end")
    b.add(vm.ellipsoid(.031, .028, .031, 8, 6), RED[:-4], e, at="_rope_end", local=tr(-.002, -.250, -.056))
    b.add(vm.cylinder(.020, .020, .034, 8, .004), GOLD[:-4], e, at="_rope_end", local=tr(-.002, -.318, -.056))


def peak_mark(b, bone, name, z, s=1.0, y0=0.0):
    """The Highpoint mark in team light: a tall peak and its shoulder."""
    pts = [(-.105, -.050), (-.030, .070), (.012, .004), (.040, .040), (.100, -.050)]
    pts = [(-x * s, y0 + y * s, z) for x, y in pts]
    b.add(k.sweep(pts, (0, 0, 1), k.chamfered(.020, .024 * s, .004)), "team", bone, at=name, ao=False, flat=True)


def pack(b):
    p = b.bone("_pack")
    # The inner pack she keeps in Second Wind.
    b.add(vm.loft([(-.315, .125, .070, 3.4, 0, -.105), (-.27, .150, .084, 3.6, 0, -.106), (.0, .154, .088, 3.6, 0, -.108), (.30, .148, .084, 3.6, 0, -.106), (.355, .125, .070, 3.4, 0, -.104)],
                  14, cap0=0, cap1=0), SLATE, p, at="_pack")
    for y in (-.16, .22):
        b.add(vm.band(y - .018, y + .018, .162, .096, 3.6, .016, 14, cz=-.108), GOLD, p, at="_pack")
    peak_mark(b, p, "_pack", -.204, .8, -.050)
    # The lashing block the rope sits round. It also hides the dot of ink the
    # rope leaves when it slides off in death.
    b.add(k.block(.090, .080, .070, .010), SLATE, p, at="_pack", local=tr(0, .385, -.110), flat=True)

    # Outer shell: a deep cream bag with its lid, straps, pocket and mat.
    q = b.bone("_shell")
    ring = [(-.335, .150, .098, 3.4), (-.30, .176, .116, 3.6), (-.14, .184, .124, 3.6), (.10, .188, .128, 3.6), (.26, .182, .120, 3.6), (.335, .166, .108, 3.4)]
    b.add(vm.loft([(y, rx, rz, n, 0, -.146) for y, rx, rz, n in ring], 18, cap0=0, cap1=None), CREAM, q, at="_shell")
    b.add(vm.loft([(.272, .196, .134, 3.6, 0, -.148), (.300, .202, .140, 3.6, 0, -.148), (.350, .194, .132, 3.4, 0, -.146), (.378, .166, .108, 3.4, 0, -.144)], 18, cap0=0, cap1=0),
          CREAM, q, at="_shell")
    b.add(vm.band(.262, .284, .203, .141, 3.6, .018, 18, cz=-.148), "team", q, at="_shell", ao=False)
    b.add(vm.band(.338, .360, .200, .138, 3.5, .018, 18, cz=-.145), GOLD, q, at="_shell")
    for s in (-1, 1):
        x = .105 * s
        b.add(vm.ribbon([(x, .300, -.292), (x, .20, -.281), (x, .0, -.283), (x, -.20, -.279), (x, -.32, -.255)], [(0, 0, -1)] * 5, .034, .012), SLATE, q, at="_shell")
        b.add(k.block(.052, .036, .022, .005), STEEL, q, at="_shell", local=tr(x, .205, -.284), flat=True)
    b.add(k.block(.250, .200, .050, .018), CREAM, q, at="_shell", local=tr(0, -.165, -.285), flat=True)
    b.add(k.block(.258, .040, .060, .010), GOLD, q, at="_shell", local=tr(0, -.078, -.287), flat=True)
    peak_mark(b, q, "_shell", -.314, .92, -.172)
    # The sleeping mat rolled under it.
    mat = tr(-.200, -.392, -.150) @ rot(z=-90)
    b.add(vm.lathe([(.066, 0), (.066, .200), (.066, .400)], 10), SLATE, q, at="_shell", local=mat)
    for y in (.085, .290):
        b.add(vm.band(y - .015, y + .015, .072, .072, 2, .012, 10), RED, q, at="_shell", local=mat)
    for y in (-.001, .401):
        b.add(vm.moved(vm.torus(.040, .006, 10, 4), tr(0, y, 0)), GOLD, q, at="_shell", local=mat)

    # The landing beacon, clamped to the pack's left side.
    m = tr(.222, 0, -.110)
    b.add(vm.cylinder(.017, .017, .52, 6), STEEL, p, at="_pack", local=m @ tr(0, -.17, 0))
    for y in (-.10, .16):
        b.add(k.block(.110, .032, .060, .006), IRON, p, at="_pack", local=m @ tr(-.030, y, 0), flat=True)
    b.add(vm.lathe([(.022, .325), (.050, .345), (.056, .362), (.056, .378), (.046, .386)], 10), IRON, p, at="_pack", local=m)
    b.add(vm.cylinder(.036, .036, .118, 10), "core", p, at="_pack", local=m @ tr(0, .384, 0), ao=False)
    for i in range(4):
        a = math.pi / 2 * i + math.pi / 4
        x, z = math.cos(a), math.sin(a)
        b.add(vm.tube([(.048 * x, .378, .048 * z), (.053 * x, .44, .053 * z), (.048 * x, .504, .048 * z)], .0065, 5), IRON, p, at="_pack", local=m)
    b.add(vm.lathe([(.052, .498), (.058, .506), (.056, .520), (.030, .546), (.012, .552), (.010, .580)], 10), GOLD, p, at="_pack", local=m)
    b.add(vm.band(.352, .372, .061, .061, 2, .008, 12), "team", p, at="_pack", local=m, ao=False)

    # Above it a survey pennant, so the ships can see the wind.
    b.add(vm.cylinder(.0085, .0065, .215, 6), STEEL, p, at="_pack", local=m @ tr(0, .570, 0))
    b.add(vm.ellipsoid(.015, .015, .015, 8, 6), GOLD, p, at="_pack", local=m @ tr(0, .790, 0))
    f = b.bone("_pennant")

    def cloth(u, t):
        half = lerp(.070, .012, u)
        return (.150 * u + .022 * math.sin(u * 6.5), lerp(half, -half, t) - .020 * u, -.215 * u + .016 * math.sin(u * 6.5))
    out, back = k.shell([[cloth(i / 8, j / 4) for j in range(5)] for i in range(9)], .008)
    stripe = lambda co: tuple(k.srgb("F3E6C8" if abs(co[1] + .020 * co[0] / .16) < .019 else "C4362B"))
    b.add(vm.merge(out, back), PAINT, f, at="_pennant", color=stripe)

    launcher(b)
    coil(b)


def launcher(b):
    g = b.bone("_launcher")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, g, at="_launcher", local=local, **kw)
    add(vm.lathe([(.034, -.215), (.050, -.200), (.050, -.060), (.044, -.050), (.044, .110), (.058, .122), (.058, .165), (.046, .175)], 10), IRON)
    for y in (-.150, .010):
        add(vm.band(y - .013, y + .013, .056, .056, 2, .012, 10), GOLD)
    add(vm.cylinder(.030, .030, .060, 8), RED, tr(0, -.275, 0))
    add(k.block(.034, .110, .040, .008), STEEL, tr(-.050, -.110, 0), flat=True)
    # The hook in the muzzle: a barbed head and three folded flukes.
    add(vm.cylinder(.020, .016, .080, 8), STEEL, tr(0, .165, 0))
    add(vm.loft([(.235, .024, .024, 2), (.262, .020, .020, 2), (.305, .003, .003, 2)], 8, cap0=0, cap1=0), STEEL)
    for i in range(3):
        a = rot(y=120 * i)
        claw = [(.012, .190), (.056, .222), (.070, .262), (.052, .250), (.030, .232), (.012, .226)]
        add(vm.slab(claw, .016, 0), STEEL, a, flat=True)


# ------------------------------------------------------------------ ice axe

def axe(b):
    """Drawn a little outside the grip and leaning out, so it lies along the
    outside of the arm when she carries it on the shoulder."""
    a = b.bone("_axe")
    m = tr(-.030, 0, 0) @ rot(z=7)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, a, at="_axe", local=m @ (local or tr()), **kw)
    oval = k.ring_pts(.019, .026, 8)
    add(k.sweep([(0, -.120, .006), (0, .05, .002), (0, .25, 0), (0, .45, .002), (0, .640, .010)], (1, 0, 0), oval), RED)
    wrap = []
    for i in range(5):
        y = -.092 + i * .038
        wrap += [(y, .023, .029, 2, 0, .004), (y + .019, .028, .034, 2, 0, .004)]
    add(vm.loft(wrap, 8, cap0=0, cap1=0), BLACK)
    add(vm.loft([(-.122, .030, .037, 2, 0, .006), (-.100, .026, .032, 2, 0, .006)], 10, cap0=0, cap1=0), GOLD)
    add(vm.loft([(-.120, .018, .022, 2, 0, .006), (-.150, .015, .018, 2, 0, .006), (-.225, .002, .002, 2, 0, .006)], 8, cap0=0, cap1=0), STEEL)
    for y in (.300, .560):
        add(vm.loft([(y - .014, .0225, .030, 2, 0, .003), (y + .014, .0225, .030, 2, 0, .003)], 10, cap0=0, cap1=0), GOLD)
    # Head: a steel eye on the shaft, the curved pick forward, the adze behind.
    side = tr(0, .660, 0) @ rot(y=-90)
    add(k.block(.052, .092, .078, .010), IRON, tr(0, .660, .008), flat=True)
    top = [(.030, .034), (.090, .032), (.155, .012), (.215, -.026), (.262, -.078), (.292, -.140)]
    low = [(.268, -.108), (.246, -.092), (.244, -.076), (.220, -.072), (.216, -.056), (.190, -.054), (.184, -.040), (.156, -.040), (.148, -.028), (.100, -.026), (.030, -.030)]
    add(vm.slab((top + low)[::-1], .026, .005, 1), STEEL, side, flat=True)
    # The ground faces catch the light when Axe Drop is raised.
    shine = [(.100, .022), (.150, .005), (.206, -.032), (.250, -.082), (.276, -.120), (.248, -.084), (.200, -.048), (.150, -.018), (.100, -.004)]
    add(vm.slab(shine[::-1], .032, 0), "var:_axe_glint", side)
    adze = [(-.030, .028), (-.030, -.026), (-.095, -.020), (-.170, -.052), (-.182, -.036), (-.110, .022)]
    add(vm.slab(adze, .092, .006, 1), STEEL, side, flat=True)
    add(vm.slab([(-.186, -.036), (-.174, -.054), (-.150, -.046), (-.160, -.028)], .096, 0), "var:_axe_glint", side)
    # Wrist leash.
    add(vm.tube([(-.002, .235, .028), (-.030, .18, .050), (-.036, .10, .052), (-.024, .03, .046)], .0085, 5), GOLD)


def charge(b):
    # No ink: this node is hidden until Rockfall, and ink would leave a dot.
    c = b.bone("_charge")
    b.add(vm.cylinder(.040, .040, .110, 10), RED[:-4], c, at="_charge", local=tr(0, -.050, 0))
    for y in (-.034, .026):
        b.add(vm.band(y, y + .014, .044, .044, 2, .008, 10), GOLD[:-4], c, at="_charge")
    b.add(vm.cylinder(.012, .012, .050, 6), STEEL[:-4], c, at="_charge", local=tr(0, .058, 0))
    b.add(vm.ellipsoid(.015, .015, .015, 8, 6), "core", c, at="_charge", local=tr(0, .112, 0), ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    # Drawn by the model itself: the dropped axe, rope and pack shell (they
    # lie in the world, not on the body) and the grapple line.
    line = b.path("_line")
    for path, n in b.nodes.items():
        if n["class"] == "MeshInstance3D" and (path.split("/")[0] in ("1", "2", "3") or path.startswith(line + "/")):
            b.keep_part(path)
    thighs = (b.leg("leg_l", KNEE, ANKLE)[0], b.leg("leg_r", KNEE, ANKLE)[0])
    body(b, hips, torso, thighs)
    racks(b)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    head(b)
    pack(b)
    axe(b)
    charge(b)
