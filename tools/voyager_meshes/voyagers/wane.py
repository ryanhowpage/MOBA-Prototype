"""Wane, Mage (Halcyon): the night navigator who stared the nebula down.

Made by Opus 5.6 (Dec 2026): a tall, narrow officer in a long flight coat that
wanes from moon-silver at the shoulders to open night at the hem, where the
stars come out. The coat hangs open over silver boots and shows a nebula for a
lining, and a half cape on her back carries her charted route in stars. A
navigator's peaked cap sits on a sealed helmet with one dark round viewport for
a face: two pupil-less violet eyes behind it, and twelve studs round its rim,
one for each hour of the blackout, with only the eleventh lit. The raised right
glove has turned violet at the fingertips. On the belt hang the sextant and the
chart case she no longer needs. The halo is a star compass of hard light.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

INK = "rgb:FFFFFF+ink"      # painted per vertex, with an outline
PLAIN = "rgb:FFFFFF"        # the same without one: linings, small marks
METAL = "rgb:FFFFFF+metal"
EYE, HALO = "var:_eye_mat", "var:_halo_mat"

MOON, MOON_DK, DUSK, NIGHT = "D3CFE6", "A5A0C4", "6A5BA8", "231F42"
MIDNIGHT, INKBLUE = "34325A", "1B1930"
NEBULA, ROSE, VIOLET = "5A3AA6", "B05CC8", "B48CFF"
SILVER, BRASS, STAR = "E4E2F2", "D2AE6C", "F1EAFF"

BODY = k.Skin([(.745, .078, .072), (.715, .140, .098), (.66, .188, .116), (.57, .188, .124), (.46, .170, .120), (.34, .148, .108), (.22, .138, .102),
               (.10, .150, .110), (.02, .164, .122)], 2.5)


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def stops(marks, axis=1):
    """A per-vertex paint through (height, hex) marks, high to low."""
    hs = [m[0] for m in marks][::-1]
    cs = np.array([k.srgb(m[1]) for m in marks][::-1])
    return lambda co: tuple(float(np.interp(co[axis], hs, cs[:, i])) for i in range(3))


COAT = stops([(-.02, MOON), (-.22, MOON_DK), (-.42, DUSK), (-.62, NIGHT)])


def cloud(co):
    """The nebula: violet and rose clouds on midnight."""
    x, y, z = co
    a = .5 + .5 * math.sin(x * 17 + 2.2 * math.sin(y * 9 + z * 5))
    c = .5 + .5 * math.sin(y * 13 - x * 8 + 1.7 * math.sin(x * 11 + 1.3))
    base, n, r = k.srgb("2A2152"), k.srgb(NEBULA), k.srgb(ROSE)
    v = base * (1 - a) + n * a
    return tuple(v * (1 - .55 * c * a) + r * (.55 * c * a))


def cord(points, r=.0055, segs=4):
    return vm.tube([tuple(p) for p in points], r, segs)


def star4(r, waist=.30, depth=.006):
    pts = []
    for i in range(8):
        q = r if i % 2 == 0 else r * waist
        a = -math.pi * i / 4
        pts.append((q * math.sin(a), q * math.cos(a)))
    return vm.slab(pts, depth, 0)


# ------------------------------------------------------------------ helmet

HC = (0, .0, 0)


def helm(p):
    d = k.ell(p, (0, .018, -.012), (.126, .138, .140))
    d = k.su(d, k.ell(p, (0, -.070, .030), (.082, .074, .088)), .07)
    return k.su(d, k.ell(p, (0, -.075, -.050), (.088, .050, .076)), .05)


def on(yaw, pitch, lift=0.0):
    return k.on_field(helm, HC, yaw, pitch, lift, .35)


def port(r, deg, lift=0.0):
    """A point on the viewport: r 0 the middle, 1 the rim; deg clockwise from 12 as seen from the front."""
    a = math.radians(deg)
    return on(54 * r * math.sin(a), -9 + 29 * r * math.cos(a), .005 + .014 * (1 - r * r) + lift)


def head(b):
    h, torso = b.bone("head"), b.bone("torso")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, h, at="head", local=local, **kw)
    # Neck: a bellows down into the collar.
    neck = [(-.215, .074, .070, 2)]
    for i in range(4):
        y = -.195 + i * .024
        neck += [(y, .080, .076, 2), (y + .012, .068, .064, 2)]
    b.add(vm.loft(neck + [(-.085, .074, .070, 2)], 14, cap0=None, cap1=None), PLAIN, vm.split(h, torso, -.16, .07), at="head", color=flat(INKBLUE))
    add(k.sculpt(helm, HC, k.dense_front(20, 14), [-78, -64, -52, -42, -32, -22, -12, -2, 8, 18, 30, 44, 60, 78]), INK,
        color=stops([(.0, MOON), (-.08, MOON_DK), (-.14, DUSK)]))

    # The viewport: dark glass with the nebula deep inside.
    bm, n = bmesh.new(), 24
    mid = bm.verts.new(port(0, 0)[0])
    loops = [[bm.verts.new(port(r, 360 * i / n)[0]) for i in range(n)] for r in (.25, .5, .75, 1.0)]
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((mid, loops[0][i], loops[0][j]))
        for a, c in zip(loops, loops[1:]):
            bm.faces.new((a[i], c[i], c[j], a[j]))
    bm.normal_update()
    if sum(f.normal.z for f in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)

    def glass(co):
        w = .60 * smoothstep(-.02, -.11, co[1]) * (.55 + .45 * math.sin(co[0] * 46 + 1.0))
        return tuple(k.srgb("0D0B1C") * (1 - w) + k.srgb(NEBULA) * w)
    add(bm, METAL, color=glass, ao=False)
    rim = [port(1.02, a, .004)[0] for a in range(0, 375, 15)]
    add(cord(rim, .0115, 6), METAL, color=flat(SILVER))
    for i in range(12):
        p, nr = port(1.03, 30 * i, .013)
        lit = i == 11
        add(vm.ellipsoid(.0100 if lit else .0068, .0100 if lit else .0068, .007, 8, 4), EYE if lit else PLAIN, k.place(p, nr), color=None if lit else flat(INKBLUE), ao=False)
    # Pupil-less eyes, tilted up at the outside.
    for s in (-1, 1):
        pts = []
        for t in (0, .2, .45, .7, 1):
            yaw, pitch = lerp(9, 38, t), lerp(-3.5, 4.5, t)
            r = math.hypot(yaw / 54, (pitch + 9) / 29)
            pts.append(tuple(on(s * yaw, pitch, .010 + .014 * (1 - r * r))[0]))
        add(k.sweep(pts, (0, 1, 0), [k.chamfered(w, .008, .002) for w in (.004, .022, .030, .023, .003)]), EYE, ao=False, flat=True)
    # Breather slots on the chin.
    for x in (-14, 0, 14):
        p, nr = on(x, -48, .002)
        add(k.bar(.020, .007, .008), PLAIN, k.place(p, nr), color=flat(INKBLUE), flat=True)
    # Ear comms with a short mast on her left.
    for s in (-1, 1):
        p, nr = on(94 * s, -4, -.006)
        m = k.place(p, Vector((s, 0, 0))) @ rot(x=90)
        add(vm.lathe([(.042, -.01), (.044, .012), (.034, .022)], 16), INK, m, color=flat(MIDNIGHT))
        add(vm.torus(.030, .0052, 16, 4), METAL, m @ tr(0, .021, 0), color=flat(SILVER))
        add(vm.cylinder(.016, .014, .012, 10), EYE, m @ tr(0, .017, 0), ao=False)

    # The navigator's cap: band, wide white crown, dark peak.
    c = tr(0, -.006, -.010) @ rot(x=-6)
    add(vm.loft([(.066, .126, .138, 2.0), (.085, .128, .140, 2.0), (.128, .127, .139, 2.0)], 26, cap0=None, cap1=None), INK, c, color=flat(MIDNIGHT))
    add(cord([(math.sin(a) * .131, .124, math.cos(a) * .143) for a in np.linspace(0, 2 * math.pi + .25, 28)], .0062), METAL, c, color=flat(BRASS))
    crown = vm.loft([(.120, .124, .136, 2.0), (.136, .150, .162, 2.0), (.156, .180, .190, 2.0), (.170, .184, .194, 2.0), (.182, .172, .182, 2.0), (.190, .120, .128, 2.0)], 28, cap0=None, cap1=.03)

    def slouch(v):
        # High at the front, sagging a little to her right.
        t = smoothstep(.12, .17, v.y)
        return Vector((v.x, v.y + t * (.11 * v.z * (1 if v.z > 0 else .5) + .05 * v.x), v.z))
    add(vm.deform(crown, slouch), INK, c, color=flat(MOON))
    seam = [slouch(Vector((math.sin(a) * .1855, .163, math.cos(a) * .1955))) for a in np.linspace(0, 2 * math.pi + .25, 32)]
    add(cord(seam, .0055), PLAIN, c, color=flat(DUSK))
    # A compass rose stitched on top, for the match camera.
    for n, ln, w, col in ((4, .150, .024, VIOLET), (4, .098, .018, DUSK)):
        for i in range(4):
            q = 90 * i + (0 if ln > .1 else 45)
            pts = [(0, ln), (-w, w * 1.1), (0, 0), (w, w * 1.1)]
            ray = bmesh.new()
            vs = [ray.verts.new(slouch(Vector(rot(y=q) @ Vector((x, .1995 - .0085 * (z / .150) ** 2 + (.002 if j == 2 else 0), z))))) for j, (x, z) in enumerate(pts)]
            ray.faces.new((vs[0], vs[1], vs[2]))
            ray.faces.new((vs[0], vs[2], vs[3]))
            ray.normal_update()
            if ray.faces[:][0].normal.y < 0:
                bmesh.ops.reverse_faces(ray, faces=ray.faces)
            add(ray, PLAIN, c, color=flat(col), ao=False)
    g = []
    for i in range(15):
        a = math.radians(lerp(-64, 64, i / 14))
        out = .078 * math.cos(a * 1.28) ** .7
        g.append([(math.sin(a) * (.126 + out * t * .55), .078 - .030 * t ** 1.4 * math.cos(a), math.cos(a) * .138 + out * t) for t in (0, .5, 1)])
    top, under = k.shell(g, .010)
    add(top, INK, c, color=flat(INKBLUE))
    add(under, PLAIN, c, color=flat(INKBLUE))
    add(cord([q[-1] for q in g], .0052), METAL, c, color=flat(BRASS))
    # Badge: a four-point star in a silver ring.
    m = c @ tr(0, .132, .152) @ rot(x=-10)
    add(vm.cylinder(.027, .027, .010, 14), METAL, m @ rot(x=90), color=flat(MIDNIGHT))
    add(vm.torus(.028, .0048, 16, 4), METAL, m @ tr(0, 0, .009) @ rot(x=90), color=flat(BRASS))
    add(star4(.040, .28, .010), EYE, m @ tr(0, 0, .014), ao=False, flat=True)


# ------------------------------------------------------------------ bodice

def bodice(b):
    hips, torso = b.bone("hips"), b.bone("torso")
    waist = vm.split(torso, hips, .08, .12)

    def add(bm, role, bone=torso, local=None, **kw):
        b.add(bm, role, bone, at="torso", local=local, **kw)
    add(BODY.mesh(30, cap0=None), INK, waist, color=flat(MOON))
    # The V of the undersuit, then lapels faced with the lining.
    ys = [.722, .690, .640, .580, .515, .450, .400]
    v = [44, 38, 31, 24, 16, 8, 2]
    add(BODY.sheet([-a for a in v], v, ys, .011, .012, 9)[0], PLAIN, color=flat(INKBLUE))
    for y in (.615, .560, .505):
        add(cord([BODY.around(a, y, .012)[0] for a in np.linspace(-26, 26, 7) * (y - .36) / .26], .0042), PLAIN, color=flat(DUSK))
    for s in (-1, 1):
        wide = [22, 26, 31, 34, 24, 13, 4]
        lap = BODY.sheet([s * a for a in v], [s * (a + w) for a, w in zip(v, wide)], ys, .025, .012, 6)
        add(lap[0], PLAIN, color=lambda co: tuple(np.array(cloud(co)) * .92))
        edge = [BODY.around(s * (a + w), y, .026)[0] for a, w, y in zip(v, wide, ys)]
        add(cord(edge, .0050), METAL, color=flat(SILVER))
        p, n = BODY.around(s * 44, .60, .029)
        add(star4(.017), PLAIN, local=k.place(p, n), color=flat(STAR), ao=False, flat=True)
        # Princess seams, front and back, and a pocket flap.
        for a0, a1, y0, y1 in ((62, 34, .54, .12), (128, 152, .62, .12)):
            add(cord([BODY.around(s * lerp(a0, a1, t), lerp(y0, y1, t), .001)[0] for t in np.linspace(0, 1, 6)], .0038, 3), PLAIN, waist, color=flat(DUSK))
        for y in (.355, .275, .195):
            p, n = BODY.around(s * 23, y, .002)
            q = k.place(p, n) @ rot(x=90)
            add(vm.lathe([(.0165, 0), (.0165, .006), (.010, .010)], 10), METAL, waist, q, color=flat(BRASS))
        # Epaulette: a dark board with the team light down its middle.
        m = tr(s * .186, .722, -.002) @ rot(z=-14 * s)
        board = [(-.080, -.042), (.052, -.042), (.082, -.026), (.092, 0), (.082, .026), (.052, .042), (-.080, .042)]
        add(vm.moved(k.plate([(x * s, z) for x, z in board][::s], .020, .005), rot(x=90)), INK, local=m, color=flat(MIDNIGHT), flat=True)
        add(k.block(.128, .012, .032, .004), "team", local=m @ tr(0, .012, 0), ao=False, flat=True)
        add(cord([(x * s, .009, z) for x, z in board], .0052), METAL, local=m, color=flat(BRASS))
    # Front fold of the double-breasted closing.
    add(cord([BODY.around(lerp(3, 6, t), lerp(.40, .13, t), .003)[0] for t in np.linspace(0, 1, 6)], .0050), PLAIN, waist, color=flat(DUSK))

    # High collar, open at the throat, lined with the nebula.
    g = []
    for i in range(23):
        a = math.radians(lerp(34, 326, i / 22))
        back = .5 - .5 * math.cos(a)
        g.append([(math.sin(a) * lerp(.122, .162, t ** 1.3), .700 + (.066 + .056 * back) * t, math.cos(a) * lerp(.094, .150, t ** 1.3) - .010 * back) for t in (0, .35, .7, 1)])
    out, lining = k.shell(g, .008)
    add(out, INK, color=flat(MOON))
    add(lining, PLAIN, color=cloud)
    add(cord([g[0][1], g[0][2]] + [c[-1] for c in g] + [g[-1][2], g[-1][1]], .0055), METAL, color=flat(SILVER))
    # The team light all round the foot of the collar.
    ring = [(math.sin(a) * .146, .706 + .004 * math.cos(a), math.cos(a) * .112) for a in np.linspace(math.radians(30), math.radians(330), 28)]
    add(vm.tube(ring, .0125, 6), "team", ao=False)

    # Belt and buckle.
    add(vm.band(.055, .125, .172, .132, 2.5, .024, 28), INK, waist, color=flat(MIDNIGHT))
    for y in (.060, .120):
        add(vm.band(y - .005, y + .005, .175, .135, 2.5, .010, 28), METAL, waist, color=flat(BRASS))
    m = tr(0, .090, .134)
    add(vm.lathe([(.043, -.006), (.045, .008), (.036, .014)], 18), METAL, waist, m @ rot(x=90), color=flat(BRASS))
    add(vm.cylinder(.033, .033, .004, 16), PLAIN, waist, m @ tr(0, 0, .013) @ rot(x=90), color=flat(INKBLUE))
    add(star4(.031, .28, .008), EYE, waist, m @ tr(0, 0, .020), ao=False, flat=True)


# ------------------------------------------------------------------ coat skirt

HEM = -.765


def skirt_r(y):
    t = smoothstep(.06, -.95, y) ** .9
    return lerp(.164, .400, t), lerp(.124, .372, t)


def skirt_pt(deg, y, lift=0.0, fold=1.0):
    rx, rz = skirt_r(y)
    a = math.radians(deg)
    f = 1 + fold * .060 * smoothstep(-.06, -.66, y) * (math.cos(a * 9 + .5) + .4 * math.cos(a * 4 + 2.0))
    n = Vector((math.sin(a) / rx, 0, math.cos(a) / rz)).normalized()
    return Vector((rx * f * math.sin(a), y, rz * f * math.cos(a))) + n * lift, n


def skirt(b):
    hips, robe = b.bone("hips"), b.bone("robe")
    legs = {1: b.leg("leg_l", -.48, -.88), -1: b.leg("leg_r", -.48, -.88)}

    def rule(co):
        top = smoothstep(-.10, .02, co[1])
        s = 1 if co[0] > 0 else -1
        # The front rides the knees in a crouch, the back hangs freer.
        w = lerp(.45, .85, smoothstep(-.10, .10, co[2])) * smoothstep(-.02, -.26, co[1]) * smoothstep(.0, .10, abs(co[0])) * (1 - top)
        low = smoothstep(-.42, -.54, co[1])
        return {hips: top, legs[s][0]: w * (1 - low), legs[s][1]: w * low, robe: 1 - top - w}

    def add(bm, role, local=None, **kw):
        b.add(bm, role, rule, at="robe", local=local, **kw)
    rng = np.random.default_rng(11)
    for s in (-1, 1):
        def front(t):
            return lerp(3 if s < 0 else -5, 30, t ** 1.15)

        def back(t):
            return 180 - 13 * smoothstep(.42, 1, t) * 1

        def at(u, t, lift=0.0):
            return skirt_pt(s * lerp(front(t) * (1 if s > 0 else 1), back(t), u), lerp(.055, HEM, t), lift)
        cols, rows = 25, 12
        g = [[at(i / (cols - 1), j / (rows - 1))[0] for j in range(rows)] for i in range(cols)]
        out, lining = k.shell(g, .011)
        add(out, INK, color=COAT)
        add(lining, PLAIN, color=cloud)
        hem = [c[-1] for c in g]
        add(cord(hem, .0072, 4), METAL, color=flat(SILVER))
        # Front edges: her left one carries the team light, the right one silver.
        edge = [at(0, t, .004)[0] for t in np.linspace(.05, .99, 12)]
        add(vm.tube(edge, .0105 if s > 0 else .0068, 5), "team" if s > 0 else METAL, color=None if s > 0 else flat(SILVER), ao=False)
        # Team light up the back vent as well.
        vent = [at(1, t, .004)[0] for t in np.linspace(.52, .99, 6)]
        add(vm.tube(vent, .0095, 5), "team", ao=False)
        # Slanted pocket welt.
        welt = [skirt_pt(s * lerp(44, 80, t), lerp(-.095, -.150, t), .011) for t in np.linspace(0, 1, 6)]
        add(vm.ribbon([p for p, _ in welt], [n for _, n in welt], .042, .012), PLAIN, color=flat(MOON_DK))
        add(cord([p + Vector((0, -.021, .001)) for p, _ in welt], .0045, 3), PLAIN, color=flat(DUSK))
        # Stars come out toward the hem.
        for i in range(15):
            t = lerp(.60, .95, ((i * .618 + .1) % 1) ** .6)
            u = (i + .5 + rng.uniform(-.25, .25)) / 15 * .92 + .04
            p, n = at(u, t, .003)
            add(star4((.021, .012, .015)[i % 3], .30, .005), PLAIN, k.place(p, n) @ rot(z=float(rng.uniform(-12, 12))), color=flat(STAR if i % 3 else VIOLET), ao=False, flat=True)


# ------------------------------------------------------------------ legs

def leg(b, name, s):
    thigh, shin = b.leg(name, -.48, -.88)
    knee = vm.split(thigh, shin, -.48, .12)
    b.add(vm.loft([(-.17, .054, .058, 2.1), (-.22, .062, .068, 2.1), (-.30, .063, .068, 2.1), (-.42, .056, .062, 2.1), (-.50, .053, .058, 2.1), (-.60, .050, .055, 2.1)],
                  12, cap0=.4, cap1=None), INK, knee, at=name, color=flat(MIDNIGHT))
    boot = [(-.932, .046, .104, 2.6, 0, .040), (-.905, .051, .108, 2.5, 0, .038), (-.868, .048, .078, 2.3, 0, .016), (-.82, .045, .055, 2.1, 0, .0), (-.74, .050, .058, 2.1, 0, -.004),
            (-.65, .060, .067, 2.1, 0, -.006), (-.57, .064, .070, 2.1), (-.53, .066, .073, 2.1)]
    b.add(vm.loft(boot, 14, cap0=0, cap1=None), INK, vm.split(thigh, shin, -.48, .06), at=name, color=stops([(-.54, MOON), (-.80, MOON_DK), (-.93, DUSK)]))
    b.add(vm.loft([(-.95, .048, .110, 2.8, 0, .042), (-.928, .053, .116, 2.8, 0, .042)], 14, cap0=0, cap1=0), PLAIN, shin, at=name, color=flat(INKBLUE))
    # Turned-down cuff with a notch, a strap and a toe cap.
    b.add(vm.band(-.572, -.520, .073, .080, 2.1, .014, 14), INK, shin, at=name, color=flat(MIDNIGHT))
    b.add(vm.band(-.580, -.570, .075, .082, 2.1, .014, 14), METAL, shin, at=name, color=flat(BRASS))
    b.add(vm.band(-.842, -.820, .053, .064, 2.1, .012, 12), PLAIN, shin, at=name, color=flat(MIDNIGHT))
    b.add(k.block(.012, .026, .022, .003), METAL, shin, at=name, local=tr(s * .054, -.831, .008), color=flat(BRASS), flat=True)
    b.add(vm.sphere_patch(.052, -85, 85, 0, 75, 10, 4, ry=.042, rz=.066, center=(0, -.922, .084)), PLAIN, shin, at=name, color=flat(MIDNIGHT))


# ------------------------------------------------------------------ arms

def hand(side, spread, curl):
    """An open glove hanging down -Y from the wrist, palm toward the body, thumb
    to the front; `spread` fans the fingers. side 1 left, -1 right."""
    palm = vm.loft([(.020, .020, .024, 2.2), (-.018, .021, .031, 2.4, 0, .002), (-.050, .019, .039, 2.6, 0, .002), (-.074, .015, .037, 2.6, 0, .002)], 10, cap0=.3, cap1=.4)
    parts = []
    for i, (z, n) in enumerate(((.031, .076), (.011, .088), (-.009, .083), (-.028, .066))):
        a, fan = 0.0, spread * (.30 - .20 * i)
        p = [(0.0, -.066, z)]
        for seg in (.40, .33, .27):
            a += .34 * curl * (.8 + .12 * i)
            q = p[-1]
            p.append((q[0] - side * math.sin(a) * n * seg, q[1] - math.cos(a) * n * seg * math.cos(fan), q[2] + math.sin(fan) * n * seg))
        parts.append(vm.tube(p, .0098, 6, [.0110, .0104, .0094, .0062]))
    parts.append(vm.tube([(-.004 * side, -.014, .022), (-.009 * side, -.038, .046 + .012 * spread), (-.016 * side, -.066, .056 + .030 * spread)], .011, 6, [.0125, .0112, .0072]))
    return palm, vm.merge(*parts)


def arm(b, name, hand_name, s):
    torso = b.bone("torso")
    upper, fore = b.arm(name, -.30)
    elbow = vm.split(upper, fore, -.30, .10)
    b.add(vm.loft([(.050, .036, .040, 2), (.026, .062, .068, 2), (-.03, .072, .078, 2), (-.12, .064, .068, 2), (-.22, .055, .058, 2), (-.30, .050, .053, 2), (-.40, .054, .056, 2), (-.47, .058, .060, 2)],
                  14, cap0=.5, cap1=None), INK, elbow, at=name, color=stops([(-.16, MOON), (-.34, MOON_DK), (-.46, DUSK)]))
    # Gathers at the elbow and a sleeve seam.
    for i, y in enumerate((-.255, -.292, -.330)):
        b.add(vm.torus(.0505, .0085, 11, 3), PLAIN, elbow, at=name, local=tr(0, y, 0) @ rot(x=(-8, 0, 9)[i]), color=flat(MOON_DK))
    b.add(cord([(s * .001, y, -r - .001) for y, r in ((.0, .077), (-.12, .069), (-.22, .059))], .0036, 3), PLAIN, upper, at=name, color=flat(DUSK))
    # Wide turned-back cuff, faced with the lining, two rank rings on it.
    cuff = vm.loft([(-.392, .083, .086, 2), (-.44, .078, .081, 2), (-.505, .069, .072, 2), (-.520, .060, .062, 2)], 18, cap0=None, cap1=None)
    for v in cuff.verts:  # a point on the outside
        v.co.y += .030 * smoothstep(-.44, -.392, v.co.y) * max(0, v.co.x * s / .083) ** 2
    b.add(cuff, INK, fore, at=name, color=flat(MIDNIGHT))
    b.add(vm.loft([(-.394, .080, .083, 2), (-.46, .060, .062, 2)], 14, cap0=None, cap1=0), PLAIN, fore, at=name, color=flat(NEBULA))
    lip = [(math.sin(a) * .083, -.392 + .030 * max(0, math.sin(a) * s) ** 2, math.cos(a) * .086) for a in np.linspace(0, 2 * math.pi + .3, 20)]
    b.add(cord(lip, .0055), METAL, fore, at=name, color=flat(SILVER))
    for y, r in ((-.455, .0785), (-.482, .0745)):
        b.add(vm.band(y - .006, y + .006, r, r + .003, 2, .010, 18), METAL, fore, at=name, color=flat(BRASS))
    # Glove: the raised right one has gone violet from the fingertips down.
    hb = b.bone(hand_name)
    hy = (b.mat(name).inverted() @ b.mat(hand_name).translation).y
    b.add(vm.loft([(-.50, .046, .048, 2), (hy + .010, .028, .031, 2)], 12, cap0=None, cap1=.3), INK, fore, at=name, color=flat(MOON))
    # (No ink on the fingers: outlines would fill the gaps between them.)
    paint = stops([(-.02, MOON), (-.075, VIOLET), (-.13, "8E54F0")]) if s < 0 else flat(MOON)
    turn = rot(y=68 if s < 0 else 12)
    palm, fingers = hand(s, 1.0 if s < 0 else .15, .35 if s < 0 else 1.0)
    b.add(palm, INK, hb, at=hand_name, local=turn, color=paint)
    b.add(fingers, PLAIN, hb, at=hand_name, local=turn, color=paint)


# ------------------------------------------------------------------ loose gear

def mantle(b):
    """The half cape: the nebula, with her route through it."""
    torso, m = b.bone("torso"), b.bone("_mantle")
    # Pivot space: torso (0, .70, -.11).

    def pt(u, t, lift=0.0):
        x0 = lerp(.168, -.150 + .125 * smoothstep(.15, 1, t), u)
        low = lerp(-1.16, -.74, u ** .8) + .06 * math.sin(u * math.pi)
        y = lerp(.004 - .018 * abs(2 * u - 1), low, t)
        ty = y + .70
        rz = BODY.section(max(.02, ty))[1] if ty > .05 else skirt_r(ty)[1] * 1.07
        x = x0 * lerp(1, 1.26, t) + .018 * t
        fold = .016 * smoothstep(.05, .6, t) * math.cos(u * 15 + .4)
        z = -(rz * math.sqrt(max(.35, 1 - (x / .42) ** 2)) + .020 + .030 * smoothstep(0, .35, t)) + .11 + fold - lift
        return Vector((x, y, z))

    def rule(co):
        t = smoothstep(-.04, -.20, co[1])
        return {torso: 1 - t, m: t}
    g = [[pt(i / 14, j / 13) for j in range(14)] for i in range(15)]
    out, lining = k.shell(g, .009)
    # The far side of the sheet is the one seen from behind.
    zs = [sum(f.normal.z for f in q.faces) for q in (out, lining)]
    for q in (out, lining):
        q.normal_update()

    def add(bm, role, local=None, bone=rule, **kw):
        b.add(bm, role, bone, at="_mantle", local=local, **kw)
    add(out, INK, color=cloud)
    add(lining, PLAIN, color=cloud)
    edge = [c for c in g[0][1:]] + [c[-1] for c in g[1:]] + [c for c in g[-1][-2:0:-1]]
    add(cord(edge, .0065), METAL, color=flat(SILVER))
    # The route: stars joined by a fine line.
    route = [(.20, .92), (.36, .78), (.24, .64), (.50, .54), (.70, .60), (.58, .38), (.78, .26), (.44, .20)]
    pts = []
    for (u0, t0), (u1, t1) in zip(route, route[1:]):
        pts += [pt(lerp(u0, u1, f), lerp(t0, t1, f), .010) for f in (0, .33, .67)]
    add(cord(pts + [pt(*route[-1], .010)], .0032, 3), PLAIN, color=flat("CDB8FF"), ao=False)
    for i, (u, t) in enumerate(route):
        add(star4(.030 if i in (0, 5) else .019, .30, .006), PLAIN, tr(*pt(u, t, .013)) @ rot(y=180), color=flat(STAR), ao=False, flat=True)
    for u, t in ((.10, .40), (.86, .70), (.88, .46), (.12, .74), (.52, .86), (.30, .36)):
        add(star4(.011, .32, .005), PLAIN, tr(*pt(u, t, .009)) @ rot(y=180), color=flat(VIOLET), ao=False, flat=True)
    # Clasps on the shoulder blades and the chain between them.
    for u in (.04, .96):
        p = pt(u, .012, .006)
        add(vm.ellipsoid(.022, .022, .013, 12, 6), METAL, tr(*p), torso, color=flat(BRASS))
    add(cord([pt(u, .05 + .07 * math.sin(math.pi * u), .010) for u in np.linspace(.04, .96, 9)], .0050), METAL, color=flat(BRASS))


def case(b):
    """The chart case across the small of her back, team light in both caps."""
    c = b.bone("_case")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, c, at="_case", local=local, **kw)
    # Pivot space: hips (-.09, .05, -.15).
    m = tr(-.105, -.130, -.090) @ rot(z=-52) @ rot(z=90)
    add(vm.loft([(-.185, .036, .036, 2), (.185, .036, .036, 2)], 14, cap0=0, cap1=0), INK, m, color=flat(MIDNIGHT))
    for s in (-1, 1):
        q = m @ (rot(z=180) if s < 0 else tr())
        add(vm.lathe([(.043, .150), (.045, .158), (.045, .196), (.038, .204)], 14), METAL, q, color=flat(BRASS))
        add(vm.lathe([(.030, .200), (.030, .212), (.022, .220)], 12), "team", q, ao=False)
        add(vm.band(.088, .112, .041, .041, 2, .008, 14), PLAIN, q, color=flat("7A5B45"))
        p = q @ Vector((0, .10, 0))
        add(cord([(p.x, p.y + .034, p.z), (lerp(p.x, -.02, .5), p.y * .4 - .01, p.z * .7), (-.02, .018, .012)], .0075), PLAIN, color=flat("7A5B45"))
    # A corner of a chart that never went back in.
    leaf = [[(x * .5 + .0, y, .038 + .010 * math.sin(y * 40)) for y in np.linspace(-.075, .065, 6)] for x in (-.0, .07, .13)]
    add(k.shell([[(q[1] * .9, .0 - q[0] * 1.1 - .030, -.012 - q[2] * .55) for q in r] for r in leaf], .004)[0], PLAIN, tr(-.105, -.130, -.090) @ rot(z=-52), color=flat("E9E0F6"))


def sextant(b):
    """A brass sextant on a short chain, folded for good."""
    x = b.bone("_sextant")

    def add(bm, role, local=None, **kw):
        b.add(bm, role, x, at="_sextant", local=local, **kw)
    add(vm.torus(.014, .0042, 10, 4), METAL, tr(-.006, .004, .010) @ rot(z=90), color=flat(SILVER))
    add(cord([(-.008, -.008, .012), (-.016, -.034, .018)], .0045), METAL, color=flat(SILVER))
    m = tr(-.034, -.036, .024) @ rot(y=-58)
    arc = [(math.sin(a) * .118, -math.cos(a) * .118, 0) for a in np.radians(np.linspace(-36, 36, 10))]
    add(k.sweep(arc, (0, 0, 1), k.chamfered(.014, .022, .003)), METAL, m, color=flat(BRASS), flat=True)
    for a in (-34, 34):
        q = math.radians(a)
        add(cord([(0, 0, 0), (math.sin(q) * .112, -math.cos(q) * .112, 0)], .0068, 5), METAL, m, color=flat(BRASS))
    add(cord([(-.036, -.060, 0), (.036, -.060, 0)], .0050), METAL, m, color=flat(BRASS))
    add(cord([(0, 0, .010), (.022, -.128, .010)], .0055, 5), METAL, m, color=flat(SILVER))
    add(vm.cylinder(.013, .013, .024, 10), METAL, m @ tr(0, 0, -.010) @ rot(x=90), color=flat(SILVER))
    add(vm.cylinder(.010, .013, .060, 10), PLAIN, m @ tr(-.030, -.040, .016) @ rot(z=-90), color=flat(INKBLUE))


# ------------------------------------------------------------------ halo

def halo(b):
    """A star compass of hard light: ring, four points, eight ticks."""
    h = b.bone("_halo")
    tilt = rot(x=10)
    b.add(vm.band(-.009, .009, .226, .226, 2.0, .014, segs=44), HALO, h, at="_halo", local=tilt, ao=False)
    b.add(vm.torus(.186, .0028, 40, 4), HALO, h, at="_halo", local=tilt, ao=False)
    for i in range(12):
        m = tilt @ rot(y=30 * i)
        if i % 3 == 0:
            b.add(vm.slab([(-.015, .220), (0, .178), (.015, .220), (0, .280)], .010, .003, 1), HALO, h, at="_halo", local=m @ rot(x=90), ao=False, flat=True)
        else:
            b.add(k.bar(.008, .010, .026), HALO, h, at="_halo", local=m @ tr(0, 0, .234), ao=False, flat=True)


def build(b: vm.Build):
    for i in range(6):
        b.keep_part("_motes[%d]" % i)
    head(b)
    bodice(b)
    skirt(b)
    for name, s in (("leg_l", 1), ("leg_r", -1)):
        leg(b, name, s)
    for name, h, s in (("arm_l", "hand_l", 1), ("arm_r", "hand_r", -1)):
        arm(b, name, h, s)
    mantle(b)
    case(b)
    sextant(b)
    halo(b)
