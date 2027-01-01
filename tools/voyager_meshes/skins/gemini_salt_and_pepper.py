"""Salt And Pepper (Orbit): Gemini.

A salt shaker and a pepper shaker who share a table: white porcelain and black,
silver caps with holes in the crown, faceted glass jars for bodies with what is
left in them showing, and a checkered cloth round the waist. The blade is a
table knife, the launcher a pepper mill.
"""

import math

import bmesh
import vm
from skinkit import Skin
from skins._court import blend, sheet
from skins._duo import Put, SIDES, bend, bulb, others, patch
from skins._spirit import repaint
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import gemini as gm, o6kit as k

SILVER, STEEL = "E3E7EEm", "9AA1AEm"
# Per half: porcelain, its shade, what is inside, trim.
LOOK = {-1: ("FFFDF6", "D9D2C6", "FFFFFF", "E9B949"), 1: ("33303A", "1C1A22", "14121A", "E9B949")}
CLOTH, CHECK = "FFF3D6", "E39A2D"


def shaker(s, side, q):
    main, shade, fill, trim = LOOK[side]
    waist = vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .20)
    body, put = Put(s, "torso", waist), Put(s, "torso")
    o = tr(gm.LOBE * side, 0, 0)
    # An eight sided jar, wide at the foot, with a silver collar.
    ring = lambda y, r: (y, r, r * .95, 2.0)
    body(vm.loft([ring(.160, .186), ring(.200, .206), ring(.330, .210), ring(.520, .198), ring(.640, .186), ring(.700, .150)], 8, cap0=0, cap1=.2), main, o @ rot(y=22.5), flat_=True)
    # Ribs on the corners and a window on every face, filled to the line.
    for i in range(8):
        a = 45 * i + 22.5
        d = Vector((math.sin(math.radians(a)), 0, math.cos(math.radians(a)) * .95))
        put(vm.tube([d * r + Vector((0, y, 0)) for y, r in ((.215, .206), (.330, .211), (.520, .199), (.635, .187))], .0095, 4), SILVER, o)
    # Silver bands, and a round pane in front with what is left behind it.
    for y, r in ((.235, .209), (.612, .190)):
        put(vm.torus(r, .012, 8, 5), SILVER, o @ tr(0, y, 0) @ rot(y=22.5) @ scl(1, 1, .95))
    m = o @ k.place(Vector((0, .425, .196)), Vector((0, .06, 1)))
    put(vm.moved(vm.cylinder(.074, .074, .016, 18, .003), rot(x=90)), SILVER, m)
    put(vm.moved(vm.cylinder(.060, .060, .020, 18, .002), rot(x=90)), "4A5560" if side < 0 else "B9C4C4", m)
    heap = [(-.054, -.020), (-.036, -.045), (0, -.057), (.036, -.045), (.054, -.020), (.050, .012), (.020, .002), (-.016, .016), (-.050, .004)]
    put(vm.slab(heap, .026, .002, 1), fill, m, flat_=True)
    for j in range(6):
        x, y = -.036 + .015 * j, .018 + .013 * ((j * 2) % 3)
        put(k.bar(.010, .010, .008) if side < 0 else vm.ellipsoid(.008, .008, .006, 6, 4), fill + "n", m @ tr(x, y, .012) @ rot(z=j * 31))
    put(vm.loft([(.690, .150, .143, 2), (.700, .160, .152, 2), (.745, .156, .148, 2), (.760, .140, .134, 2)], 20, cap0=None, cap1=None), SILVER, o)


def head(s, side, q):
    main, shade, fill, trim = LOOK[side]
    put = bulb(s, q, main, SILVER)
    # The helmet runs up into a tall porcelain dome, silver rimmed holes on top.
    dome = [(.146, .078), (.150, .100), (.146, .135), (.128, .176), (.094, .205), (.048, .220), (0, .224)]
    put(vm.lathe(dome, 20, False, True), main)
    put(vm.lathe([(.150, .070), (.158, .078), (.158, .096), (.150, .104)], 20, False, False), SILVER)
    f = lambda r: lerp(.224, .205, (r / .094) ** 2)
    spots = [(0, 0)] + [(.056, 60 * i) for i in range(6)] + ([(.098, 36 * i + 18) for i in range(10)] if side > 0 else [])
    for r, a in spots:
        a = math.radians(a)
        p = Vector((math.sin(a) * r, f(r) + .001, math.cos(a) * r))
        m = k.place(p, Vector((p.x * 1.6, .13, p.z * 1.6)).normalized())
        put(vm.moved(vm.cylinder(.0205, .0205, .008, 10), rot(x=90)), SILVER, m)
        put(vm.moved(vm.cylinder(.0125, .0125, .012, 8), rot(x=90)), "2A2730n", m)
    for e in (-1, 1):
        p, n = gm.ball(90 * e, -8, -.006)
        put(vm.moved(vm.cylinder(.038, .032, .022, 12, .005), rot(x=90)), SILVER, k.place(p, n))
    put(vm.lathe([(.130, -.074), (.146, -.062), (.150, -.044)], 18, False, False), "E9B949m")


def limbs(s, side, q):
    main, shade, fill, trim = LOOK[side]
    arm = bend(s, "arm_" + q)
    arm(vm.loft([(.135, .030, .030, 2), (.118, .090, .090, 2), (.050, .130, .130, 2), (-.030, .128, .128, 2), (-.075, .108, .108, 2)], 8, cap0=.5, cap1=None), main, rot(y=22.5), flat_=True)
    arm(vm.torus(.110, .012, 16, 5), SILVER, tr(0, -.075, 0))
    arm(vm.loft([(-.060, .084, .086, 2.1), (-.200, .078, .082, 2.1), (-.290, .066, .070, 2.1), (-.340, .076, .080, 2.1)], 12, cap0=None, cap1=None), shade)
    arm(vm.loft([(-.325, .084, .086, 2), (-.345, .102, .104, 2), (-.480, .092, .094, 2), (-.505, .074, .076, 2)], 8, cap0=0, cap1=0), main, rot(y=22.5), flat_=True)
    arm(vm.band(-.430, -.408, .106, .108, 2, .016, 16), "var:_stripe_mat")
    arm(vm.torus(.082, .012, 14, 5), SILVER, tr(0, -.510, 0))
    leg = bend(s, "leg_" + q)
    leg(vm.loft([(.040, .098, .104, 2.1), (-.200, .104, .110, 2.1), (-.380, .090, .096, 2.1), (-.440, .082, .088, 2.1), (-.520, .092, .096, 2.1)], 12, cap0=0, cap1=None), shade)
    leg(vm.loft([(-.500, .096, .100, 2), (-.530, .122, .128, 2), (-.700, .110, .116, 2), (-.780, .100, .106, 2)], 8, cap0=0, cap1=0), main, rot(y=22.5), flat_=True)
    leg(vm.torus(.122, .012, 16, 5), SILVER, tr(0, -.530, 0) @ scl(1, 1, 1.05))
    leg(vm.torus(.106, .014, 16, 5), SILVER, tr(0, -.775, 0) @ scl(1, 1, 1.06))
    leg(vm.moved(vm.lathe([(.046, 0), (.046, .010), (.030, .022), (0, .026)], 10, False, True), rot(x=90)), SILVER, tr(0, -.440, .084))


def cloth(s):
    """A checkered cloth tied round both, its corner hanging in front."""
    b = s.b
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = [b.bone("leg_l", "thigh"), b.bone("leg_r", "thigh")]

    def rule(co):
        w = smoothstep(-.02, -.34, co[1]) * .55
        l = smoothstep(-.12, .12, co[0])
        return {i: v for i, v in {hips: 1 - w, legs[0]: w * l, legs[1]: w * (1 - l)}.items() if v > 0}
    put = Put(s, "hips", rule)
    n = 48

    def at(i, t, lift=0.0):
        a = 2 * math.pi * i / n
        long = .215 + .100 * max(0, math.cos(a * 4)) ** 2
        r = 1 + .10 * t + .050 * t * math.cos(a * 12)
        x, z = math.sin(a), math.cos(a)
        q = (abs(x / .372) ** 2.6 + abs(z / .215) ** 2.6) ** (-1 / 2.6)
        return Vector((x * q * r + x * lift, .155 - (long + .07) * t, z * q * r + z * lift))
    # Squares: every other one a color, the ones between a half tone, as woven.
    tones = [CLOTH, "F1C67F", CHECK]
    bits = [bmesh.new() for _ in tones]
    rows = 6
    for i in range(n):
        for j in range(rows):
            bm = bits[(i // 2 % 2) + (j % 2)]
            for face in ((0, 1), (-.012, -1)):
                q = [at(i, j / rows, face[0]), at(i + 1, j / rows, face[0]), at(i + 1, (j + 1) / rows, face[0]), at(i, (j + 1) / rows, face[0])]
                vs = [bm.verts.new(p) for p in (q[::-1] if face[1] > 0 else q)]
                bm.faces.new(vs)
    for bm, c in zip(bits, tones):
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        put(bm, c + "n")
    hem = [at(i, 1, -.004) for i in range(n)]
    put(vm.tube(hem + hem[:1], .008, 4), CHECK)
    # The rolled top edge in the team's light, and a knot at the side.
    put(vm.tube([at(i, 0, .004) for i in range(0, n + 1, 2)], .017, 6), CLOTH)
    put(vm.tube([at(i, .16, .006) for i in range(0, n + 1, 2)], .0085, 5), "team")
    side = Put(s, "hips")
    side(vm.ellipsoid(.042, .038, .042, 10, 7), CHECK, tr(.385, .130, .060))
    for a, ln in ((-20, .20), (16, .16)):
        g = [[Vector((.400 + .040 * t, .120 - ln * t, .060 + w * u + math.sin(math.radians(a)) * ln * t)) for t, w in ((0, .012), (.4, .034), (.8, .042), (1, .030))] for u in (-1, 1)]
        side(sheet(g, .010), CLOTH if a > 0 else CHECK)


def knife(s):
    put = Put(s, "_blade")
    lay = vm.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
    put(vm.lathe([(0, -.290), (.026, -.284), (.036, -.250), (.028, -.150), (.024, .060), (.032, .110), (.020, .140)], 12), "FFFDF6", rot(x=90) @ scl(1, 1, 1))
    put(vm.moved(vm.torus(.032, .009, 14, 5), rot(x=90)), SILVER, tr(0, 0, .112))
    put(vm.moved(vm.torus(.036, .008, 14, 5), rot(x=90)), SILVER, tr(0, 0, -.235))
    # A round-tipped table knife, one side straight, the other bellied.
    out = [(-.020, .140), (.024, .140), (.050, .200), (.066, .420), (.074, .640), (.066, .780), (.036, .856), (-.004, .880), (-.036, .850), (-.046, .780), (-.044, .420), (-.038, .200)]
    put(vm.slab(out, .012, .003, 1), "var:_blade_mat", lay, flat_=True)
    put(vm.slab([(x * .78, lerp(.150, .845, (z - .14) / .74)) for x, z in out], .024, .006, 1), "F2F5FAm", lay, flat_=True)
    put(vm.slab([(-.010, .190), (.014, .190), (.018, .560), (.002, .600), (-.012, .560)], .030, .003, 1), "B9C0CCm", lay, flat_=True)


def mill(s):
    put = Put(s, "_launcher")
    m, fwd = tr(0, .172, 0), rot(x=90)
    wood = lambda co: blend("8A5230", "5E3419", .5 + .5 * math.sin(co[2] * 90 + 3 * math.sin(co[0] * 40)))
    put(k.block(.046, .170, .054, .012), "5E3419", tr(0, .014, 0), flat_=True)
    # Turned walnut: a round head, a waist, a belly, a flared foot at the muzzle.
    put(vm.lathe([(.0, -.262), (.040, -.256), (.070, -.226), (.078, -.190), (.064, -.150), (.050, -.132), (.066, -.112), (.074, -.040), (.060, .040), (.054, .110), (.066, .165), (.052, .182)], 16), wood, m @ fwd)
    put(vm.lathe([(.046, .284), (.064, .284), (.070, .330), (.090, .390), (.090, .412), (.056, .412), (.046, .350)], 16, False, False), wood, m @ fwd)
    for a in range(45, 400, 90):
        put(k.block(.013, .013, .120, .002), SILVER, m @ rot(z=a) @ tr(0, .058, .232), flat_=True)
    for z, r in ((-.140, .056), (.170, .066), (.292, .066), (.400, .091)):
        put(vm.moved(vm.torus(r, .009, 16, 4), fwd), SILVER, m @ tr(0, 0, z))
    # The crank on top, with its knob.
    put(vm.cylinder(.012, .012, .060, 8), SILVER, m @ tr(0, .072, -.190))
    put(vm.tube([Vector(p) for p in ((0, .132, -.190), (0, .138, -.150), (0, .134, -.075))], .010, 5), SILVER, m)
    put(vm.ellipsoid(.024, .028, .024, 10, 7), wood, m @ tr(0, .165, -.072))
    put(vm.moved(vm.torus(.068, .012, 16, 5), fwd), "var:_barrel_mat", m @ tr(0, 0, .412))
    put(vm.moved(vm.cylinder(.036, .036, .004, 12), fwd), "var:_barrel_mat", m @ tr(0, 0, .190))
    put(vm.moved(vm.torus(.074, .007, 16, 4), fwd), "var:_barrel_mat", m @ tr(0, 0, -.045))


def build(b):
    s = Skin(b, __file__)
    keep = {14, 16, 34, 36, 51, 52, 56, 91, 92, 98, 104, 118, 130, 131, 137, 143, 157, 159, 176}
    s.body(drop=others(keep), change=repaint({
        14: "8D94A3m", 34: "8D94A3m", 16: "2A2730", 36: "2A2730", 51: "E39A2D", 56: "2C2932", 91: "33303A", 130: "FFFDF6", 92: "9AA1AEm", 131: "9AA1AEm",
        104: "FFFDF6", 143: "FFFDF6", 159: "FFFDF6", 176: "FFFDF6"}))
    for side, q in SIDES:
        shaker(s, side, q)
        head(s, side, q)
        limbs(s, side, q)
        # A folded napkin over the back of each collar, edged in the team's light.
        p, n = Vector((gm.LOBE * side, .560, -.186)), Vector((0, .08, -1))
        put = Put(s, "torso")
        put(vm.slab([(-.090, .10), (.090, .10), (.078, -.05), (0, -.130), (-.078, -.05)], .014, .003, 1), CHECK if side < 0 else CLOTH, k.place(p, n), flat_=True)
        put(vm.slab([(-.070, .045), (.070, .045), (.066, .012), (-.066, .012)], .022, .002, 1), "team", k.place(p, n), flat_=True)
    cloth(s)
    knife(s)
    mill(s)
