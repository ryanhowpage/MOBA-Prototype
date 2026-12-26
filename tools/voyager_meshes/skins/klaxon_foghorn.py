"""Foghorn (Deep Space): Klaxon.

The harbor's last warning, walked up out of the water. A copper diver's helmet
bolted into a brass collar, two great bells on the horn pivots (`_horns`), and
on top a lighthouse lamp whose lenses turn with the beacon (`_beacon`). Kelp
hangs in three bunches (`_kelp_l`, `_kelp_r`, `_kelp_b`), a glass float in its
net where the muster tags were (`_tags`), and a ship's bell for the mast
(`_mast`, its clapper on `_sock`).
"""

import math

import bmesh
import vm
from mathutils import noise
from skinkit import Skin, turned
from skins import _bones as o
from skins import _sea_life as sea
from skins._sea_life import blend, rgb, smooth
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

BRASS, OLD, DARK, GREEN = "E0A23E", "9C6424", "4A2C14", "4E9A84"
KELP = ("2A6A44", "46A05A", "C4CC58")


def worn(lo=OLD, hi=BRASS, size=7.0, seed=0.0, amount=.55):
    """Brass that has stood in salt water: bright on the bulges, green in patches."""
    base, sea_green, off = o.cloudy(lo, hi, size, seed=seed), rgb(GREEN), Vector((seed, 4.2, 1.1))
    return lambda co: blend(base(co), sea_green, amount * smoothstep(.12, .50, noise.noise(Vector(co) * size * 1.6 + off)))


def metal(s, node, bm, paint, local=None, ink=True, flat=False):
    sea.put(s, node, bm, paint, ink=ink, metal=True, local=local, flat=flat)


def bolts(s, node, spots, r=.020, color=OLD):
    parts = [vm.moved(vm.lathe([(r, 0), (r, r * .5), (r * .6, r * .95)], 6, False), o.aim(p, n) @ rot(x=90)) for p, n in spots]
    metal(s, node, vm.merge(*parts), color, ink=False)


# ------------------------------------------------------------------ collar and helmet

def collar(s):
    ring = turned([(.31, -.075), (.345, -.080), (.360, -.060), (.352, -.020), (.312, .020), (.292, .058), (.300, .070), (.288, .086), (.250, .086), (.250, -.05)], 28)
    at = tr(0, .800, .010) @ vm.scl(1.06, 1, .98)
    metal(s, "_collar", ring, worn(seed=2), at)
    spots = []
    for i in range(12):
        a = 2 * math.pi * (i + .5) / 12
        n = Vector((math.sin(a), .75, math.cos(a)))
        spots.append((Vector((math.sin(a) * .336 * 1.06, .800 - .002, .010 + math.cos(a) * .336 * .98)), n))
    bolts(s, "_collar", spots, .024)
    # Four clamps down over the chest and back.
    for d in (-32, 32, 148, 212):
        a = math.radians(d)
        m = tr(math.sin(a) * .372, .742, .010 + math.cos(a) * .350) @ rot(y=d)
        s.on("_collar").add(vm.moved(k.block(.060, .130, .030, .008), m), OLD + "m", flat=True)
        s.on("_collar").add(vm.moved(vm.cylinder(.012, .012, .074, 6), m @ tr(-.037, -.042, .018) @ rot(z=-90)), DARK + "mn")


def port(s, m, r, bars=False):
    """A round window: frame, glass and, in front, a grille."""
    metal(s, "head", vm.moved(vm.lathe([(r * 1.36, -.03), (r * 1.36, .010), (r * 1.18, .028), (r * 1.0, .026), (r * .96, .004)], 20, False, False), m @ rot(x=90)), worn(seed=6, amount=.35))
    lens = vm.moved(vm.ellipsoid(r * 1.0, r * 1.0, r * .20, 18, 8), m @ tr(0, 0, .002))
    sea.put(s, "head", lens, lambda co: blend(rgb("0B2C3A"), rgb("3E9AA8"), smoothstep(-r, r, (m.inverted() @ Vector(co)).y * .8 - (m.inverted() @ Vector(co)).x * .5)), ink=False, ao=False)
    n = 8 if bars else 6
    bolts(s, "head", [(m @ Vector((math.cos(2 * math.pi * i / n) * r * 1.27, math.sin(2 * math.pi * i / n) * r * 1.27, .012)), m.to_3x3() @ Vector((0, 0, 1))) for i in range(n)], .012, DARK)
    if bars:
        for u in (-.42, 0, .42):
            h = math.sqrt(1 - u * u) * r * 1.05
            for a in (0, 90):
                pts = [m @ rot(z=a) @ Vector((u * r, y * h, r * .20 * (1 - .8 * y * y) + .022)) for y in (-1, -.5, 0, .5, 1)]
                s.on("head").add(vm.tube(pts, .0085, 5), BRASS + "mn")


def helmet(s):
    metal(s, "head", turned([(.262, -.055), (.268, .010), (.262, .080), (.236, .150), (.190, .200), (.130, .226), (0, .232)], 26), worn("B06A30", "F0A860", 6, 9.0), tr(0, .010, -.010))
    for y, r in ((.020, .271), (.150, .240)):
        metal(s, "head", vm.torus(r, .0095, 26, 5), OLD, tr(0, y, -.010), ink=False)
    port(s, tr(0, .060, .246), .128, True)
    for q in (-1, 1):
        port(s, tr(.240 * q, .085, .040) @ rot(y=80 * q), .070)
    # Two warm eyes behind the glass, so there is somebody in there.
    for q in (-1, 1):
        s.on("head").add(vm.ellipsoid(.026, .017, .010, 10, 5), "var:_strobe_mat", tr(.048 * q, .070, .270) @ rot(z=-10 * q))
    # Air hose from the back of the helmet into the tanks.
    pts = smooth([Vector(p) for p in ((.09, .08, -.24), (.16, .06, -.36), (.15, -.12, -.43), (.10, -.26, -.42))], 4)
    s.on("torso", like="head").add(vm.tube(pts, .026, 7, [.026 if i % 2 else .021 for i in range(len(pts))]), "B0552C")


# ------------------------------------------------------------------ the lamp

def lamp(s):
    # The gallery stands still on the helmet: deck, posts and a rail.
    metal(s, "head", turned([(.12, .222), (.178, .236), (.182, .252), (.150, .262), (.0, .262)], 20), worn(seed=4, amount=.3))
    posts = [Vector((math.cos(2 * math.pi * i / 6 + .3) * .166, .252, math.sin(2 * math.pi * i / 6 + .3) * .166)) for i in range(6)]
    s.on("head").add(vm.merge(*[vm.tube([p, p + Vector((0, .062, 0))], .007, 5) for p in posts], vm.moved(vm.torus(.166, .0075, 18, 5), tr(0, .314, 0))), "F2EADA")
    # What turns: the lens frame, two bullseyes and the red roof.
    b = s.on("_beacon")
    b.add(vm.ellipsoid(.052, .072, .052, 12, 8), "var:_strobe_mat", tr(0, .150, 0))
    for q in (-1, 1):
        m = tr(0, .150, 0) @ rot(y=0 if q > 0 else 180)
        for r, z in ((.098, .086), (.072, .100), (.046, .110)):
            b.add(vm.moved(vm.torus(r, .0105, 18, 5), m @ tr(0, 0, z) @ rot(x=90)), "FFF2C0n")
        b.add(vm.moved(vm.ellipsoid(.030, .030, .014, 12, 6), m @ tr(0, 0, .112)), "var:_strobe_mat")
        b.add(vm.moved(vm.ellipsoid(.096, .096, .020, 16, 6), m @ tr(0, 0, .092)), "FFF0C0a")
        b.add(vm.moved(vm.torus(.114, .013, 20, 6), m @ tr(0, 0, .078) @ rot(x=90)), BRASS + "m")
        # A brass blind on the dark sides of the lamp.
        metal(s, "_beacon", vm.moved(k.block(.020, .200, .130, .006), tr(.112 * q, .150, 0)), worn(seed=q * 3, amount=.3), flat=True)
    metal(s, "_beacon", vm.lathe([(.122, .044), (.126, .050), (.126, .064), (.112, .070)], 16), OLD)
    roof = turned([(.0, .262), (.150, .254), (.158, .262), (.146, .276), (.090, .322), (.030, .350), (.024, .366), (.030, .380), (.018, .396), (0, .400)], 16)
    b.add(roof, lambda co: blend(rgb("9C1E28"), rgb("F04A44"), smoothstep(.25, .34, co[1])))
    for i in range(8):
        a = math.radians(45 * i)
        b.add(vm.tube([(math.sin(a) * .148, .275, math.cos(a) * .148), (math.sin(a) * .090, .327, math.cos(a) * .090), (math.sin(a) * .030, .355, math.cos(a) * .030)], .0055, 4), "7A141Cn")


# ------------------------------------------------------------------ the horns

def IN(y):
    """Halfway between the bell's inside and its outside, at height `y`."""
    mid = [(.084, .054), (.17, .078), (.245, .120), (.298, .183), (.325, .240), (.345, .257)]
    return next((lerp(a[1], b[1], (y - a[0]) / (b[0] - a[0])) for a, b in zip(mid, mid[1:]) if a[0] <= y <= b[0]), 0.0)


def horns(s):
    for i, q in ((0, -1), (1, 1)):
        node = "_horns[%d]" % i
        base = tr(.115 * q, .330, .030) @ rot(y=17 * q) @ rot(x=-17)
        # The throat comes up out of the collar and swings forward into the bell.
        way = [Vector((-.045 * q, .035, .03)), Vector((-.010 * q, .150, -.085)), Vector((.055 * q, .270, -.115)), base @ Vector((0, 0, -.020)), base @ Vector((0, 0, .060))]
        neck = smooth(way, 4)
        metal(s, node, vm.tube(neck, .06, 10, [lerp(.072, .056, j / (len(neck) - 1)) for j in range(len(neck))]), worn(seed=11 + q))
        for t in (4, 9):
            d = (neck[t + 1] - neck[t - 1]).normalized()
            metal(s, node, vm.moved(vm.torus(.068, .014, 14, 6), o.aim(neck[t], d) @ rot(x=90)), OLD)
        out = [(.052, .02), (.062, .09), (.086, .170), (.128, .240), (.190, .290), (.246, .312)]
        bell = turned(out + [(.262, .322), (.264, .336), (.250, .342), (.232, .332)] + [(.176, .306), (.112, .250), (.070, .176), (.045, .09), (0, .085)], 24)

        def shine(co, base=worn(seed=21 + q)):
            deep = smoothstep(.10, .31, co[1])
            inside = math.hypot(co[0], co[2]) < IN(co[1])
            return blend(rgb(DARK), rgb("FFC860"), deep) if inside else base(co)
        metal(s, node, bell, shine, base @ rot(x=90))
        # The reed, lit deep in the throat, on a three-armed bracket.
        s.on(node).add(vm.torus(.052, .010, 16, 5), "var:_horn_mat", base @ tr(0, 0, .185) @ rot(x=90))
        s.on(node).add(vm.ellipsoid(.030, .030, .040, 10, 6), OLD + "m", base @ tr(0, 0, .175))
        for a in (0, 120, 240):
            s.on(node).add(vm.tube([(0, .02, .175), (0, .085, .195)], .008, 4), OLD + "mn", base @ rot(z=a))
    # Barnacles that settled on the left bell.
    for node, p, n, r in (("_horns[1]", (.255, .345, .165), (1, .1, -.6), .026), ("_horns[1]", (.225, .230, .150), (.7, -.7, -.5), .020), ("_horns[1]", (.262, .285, .200), (1, -.3, -.4), .018), ("_horns[0]", (-.110, .560, .150), (.1, 1, -.5), .022)):
        crust(s, node, p, n, r)


def crust(s, node, p, n, r):
    bm, paint = sea.barnacle(r, 1.0, 6)
    sea.put(s, node, bm, paint, local=o.aim(p, n) @ rot(x=90), ink=False)


# ------------------------------------------------------------------ what the harbor left on it

def ruffle(pts, out, width, n=12, wave=.020, phase=0.0):
    """A ribbon of kelp with wavy edges, hanging along `pts`, facing `out`."""
    line = smooth([Vector(p) for p in pts], 4)
    n = len(line) - 1
    out = Vector(out).normalized()
    cols = []
    for i, p in enumerate(line):
        t = i / n
        d = (line[min(i + 1, n)] - line[max(i - 1, 0)]).normalized()
        side = d.cross(out).normalized()
        w = width * .5 * (.45 + .55 * math.sin(math.pi * min(t * 1.25 + .12, 1)) ** .7) * (1 if t < .85 else (1 - t) / .15 + .05)
        z = wave * min(1, t * 4)
        cols.append([p + side * u * w + out * (z * math.sin(i * 1.5 + phase + (0 if u < 0 else 1.6)) * abs(u) + .010 * (1 - abs(u))) for u in (-1, 0, 1)])
    a, b = k.shell(cols, .009)
    both = vm.merge(a, b)
    bmesh.ops.remove_doubles(both, verts=both.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(both, faces=both.faces)
    top, low = line[0].y, line[-1].y
    stops = [rgb(c) for c in KELP]

    def paint(co):
        t = (top - co[1]) / max(top - low, .01)
        return blend(blend(stops[0], stops[1], t * 1.5), stops[2], smoothstep(.55, 1.1, t))
    return both, paint, line


def kelp(s):
    rows = {
        "_kelp_l": (((.245, .770, .285), (.262, .640, .370), (.232, .470, .392), (.262, .300, .400), (.236, .120, .400)), (.330, .770, .200), (.1, 0, 1)),
        "_kelp_r": (((-.215, .770, .295), (-.232, .640, .380), (-.262, .450, .388), (-.228, .260, .402)), (-.320, .770, .210), (-.1, 0, 1)),
    }
    for node, (pts, second, out) in rows.items():
        q = 1 if node == "_kelp_l" else -1
        for path, w, ph in ((pts, .105, 0), ([second, (second[0] + .11 * q, .700, .245), (second[0] + .135 * q, .560, .265), (second[0] + .125 * q, .430, .275)], .085, 2)):
            bm, paint, line = ruffle(path, out, w, phase=ph)
            s.on(node, like="torso").add(bm, paint)
            for i in (5, 9) if len(line) > 14 else (6,):
                p = line[i] + Vector((.035 * q * (1 if i % 2 else -1), 0, .022))
                s.on(node, like="torso").add(vm.ellipsoid(.021, .028, .021, 8, 6), "A8B040", tr(*p))
    for path, w, ph in ((((-.10, .770, -.300), (-.13, .720, -.420), (-.20, .600, -.440), (-.27, .420, -.420), (-.30, .250, -.400)), .10, 1), (((.20, .770, -.280), (.27, .700, -.390), (.32, .560, -.400), (.35, .420, -.370)), .09, 3)):
        bm, paint, line = ruffle(path, (0, 0, -1), w, phase=ph)
        s.on("_kelp_b", like="torso").add(bm, paint)
    # One strand has got round his right forearm.
    turn = [Vector((math.sin(a) * .175, lerp(-.30, -.55, a / 9), math.cos(a) * .180)) for a in [i * .75 for i in range(13)]]
    s.on("arm_r").add(vm.tube(turn, .017, 5, [.010] + [.017] * 11 + [.004]), "2E7A4A")


def chest(s):
    """A riveted hatch with a slotted brass speaker for the alarm grille."""
    metal(s, "torso", vm.moved(turned([(.0, 0), (.196, 0), (.200, .012), (.186, .026), (.166, .026), (.158, .012), (0, .012)], 24), tr(0, .490, .338) @ rot(x=90)), worn(seed=31, amount=.4))
    s.on("torso").add(vm.lathe([(.152, 0), (.152, .003)], 20), "var:_horn_mat", tr(0, .490, .349) @ rot(x=90))
    for i in range(-3, 4):
        w = 2 * math.sqrt(.158 ** 2 - (i * .042) ** 2)
        s.on("torso").add(vm.moved(k.block(w, .024, .022, .005), tr(0, .490 + i * .042, .362) @ rot(x=28)), BRASS + "mn", flat=True)
    bolts(s, "torso", [(Vector((math.cos(2 * math.pi * i / 10) * .183, .490 + math.sin(2 * math.pi * i / 10) * .183, .364)), Vector((0, 0, 1))) for i in range(10)], .013, DARK)


def float_ball(s):
    t = s.on("_tags")
    c = Vector((.035, -.145, .020))
    t.add(vm.ellipsoid(.084, .084, .084, 16, 10), lambda co: blend(rgb("1E7A78"), rgb("9AF0D8"), smoothstep(-.05, .09, co[1] - .4 * co[0])), tr(*c))
    for i in range(4):
        t.add(vm.torus(.086, .0055, 14, 4), "C8B080n", tr(*c) @ rot(y=45 * i) @ rot(x=90))
    t.add(vm.torus(.086, .0055, 14, 4), "C8B080n", tr(*c))
    t.add(vm.tube([(0, .015, 0), (.015, -.020, .012), c + Vector((0, .080, 0))], .011, 5), "C8B080")
    t.add(vm.ellipsoid(.020, .016, .020, 8, 5), "C8B080", tr(*(c + Vector((0, .086, 0)))))


def ship_bell(s):
    m = s.on("_mast")
    m.add(vm.tube([(0, -.06, 0), (0, .20, 0), (-.03, .30, -.02), (-.11, .33, -.05)], .015, 6), OLD + "m")
    metal(s, "_mast", turned([(.022, .080), (.036, .072), (.048, .030), (.058, -.010), (.078, -.030), (.072, -.036), (.040, .02), (0, .060)], 14), worn(seed=40, amount=.3), tr(-.105, .235, -.048))
    s.on("_sock", like="_mast").add(vm.tube([(-.105, .28, -.048), (-.105, .185, -.048)], .006, 4), DARK + "mn")
    s.on("_sock", like="_mast").add(vm.ellipsoid(.017, .017, .017, 8, 5), DARK + "m", tr(-.105, .185, -.048))


def back(s):
    """The exit board now shows a wave under the team light."""
    for y, h in ((.690, .016), (.655, .016), (.625, .012)):
        pts = [Vector((x * .040, y + h * math.sin(x * 1.35), -.336)) for x in range(-5, 6)]
        s.on("torso").add(vm.tube(pts, .0075, 4), "2A6A80n")


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["head", 52] + list(range(23, 32)) + list(range(70, 76)))
    collar(s)
    helmet(s)
    lamp(s)
    horns(s)
    kelp(s)
    chest(s)
    float_ball(s)
    ship_bell(s)
    back(s)
    for node, p, n, r in (("arm_l", (.215, .075, .06), (1, .5, .3), .030), ("arm_l", (.205, .035, .115), (1, .2, .6), .022), ("arm_l", (.150, .120, .10), (.3, 1, .4), .024),
                          ("_foot_l", (.12, .055, .16), (.4, 1, .4), .026), ("_foot_r", (-.10, .055, .20), (-.3, 1, .4), .024), ("torso", (-.40, .60, .21), (-.6, .2, 1), .024)):
        crust(s, node, p, n, r)
    bm, paint = sea.starfish(.085, ("FFC46A", "E8682E"), h=.32)
    sea.put(s, "arm_r", bm, paint, local=o.aim((-.200, .070, .085), (-1, .55, .55)))
