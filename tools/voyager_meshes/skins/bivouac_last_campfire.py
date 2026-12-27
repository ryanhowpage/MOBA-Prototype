"""Last Campfire (Flagship): Bivouac, telling the one about the bear.

Form 1, Lone Camper: a plaid blanket, a knitted hat, a bedroll, a tin mug, a
marshmallow on a branch and one small lantern.
Form 2, Story Circle: a storyteller's cloak with the fire carried on the back,
and the animals of the story standing round behind as shadows with lit edges.
Form 3, Night Bear: the bear came. It is made of night sky, its head hangs over
the helmet like a hood and its paws rest on the camper's shoulders.
"""

import math

import vm
from skinkit import Skin, curve, rgb, turned
from skins import _heroes as h
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

EMBER, CREAM, WOOD, DARK, BRASS = "E8843A", "F4E6C8", "7A5230", "2A2430", "E0B050m"
FIDDLY = [23, 24, 25, 26, 33, 34, 35, 36, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48]
PACK, LID, STRIPS = list(range(52, 79)), list(range(79, 89)), list(range(89, 107))
TARP, LANTERN, ROPE, MALLET = list(range(107, 113)), list(range(113, 122)), list(range(122, 129)), list(range(224, 237))
EYES = list(range(191, 199))        # behind the gold visor nobody sees them


def build(b, form):
    s = Skin(b, __file__, form)
    (camper, circle, bear)[form - 1](s, b)


def lantern(s, frame, light="FFD98Ag", glass=True):
    p = s.on("_lantern")
    p.add(vm.torus(.040, .007, 14, 5), frame, tr(0, -.010, 0) @ rot(x=90))
    p.add(turned([(.015, -.045), (.040, -.055), (.062, -.080), (.060, -.092), (.0, -.092)], 12), frame)
    p.add(turned([(.0, -.215), (.070, -.215), (.074, -.200), (.056, -.180), (.0, -.180)], 12), frame)
    p.add(vm.ellipsoid(.030, .044, .030, 10, 8), "core", tr(0, -.138, 0))
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        p.add(vm.tube([(.058 * math.cos(a), -.09, .058 * math.sin(a)), (.066 * math.cos(a), -.138, .066 * math.sin(a)), (.058 * math.cos(a), -.19, .058 * math.sin(a))], .006, 4), frame)


def branch(p, pts, r0, r1, color=WOOD):
    c = curve([Vector(q) for q in pts], 3)
    p.add(vm.tube(c, r0, 7, [lerp(r0, r1, i / (len(c) - 1)) for i in range(len(c))]), color)


# ------------------------------------------------------------------ form 1

def plaid(u, t):
    """Wool in mustard, brick, cream and brown, checked."""
    a, c = (u * 14) % 1, (t * 5) % 1
    col = rgb("D98B3A")
    if a < .42:
        col = h.mix(col, rgb("7C3F2C"), .60)
    if c < .42:
        col = h.mix(col, rgb("7C3F2C"), .60)
    if .66 < a < .76 or .66 < c < .76:
        col = h.mix(col, rgb("FFF0CF"), .75)
    return col


def camper(s, b):
    s.body(drop=FIDDLY + PACK[1:8] + [69, 70, 71, 72, 73, 74, 75] + TARP + LANTERN + MALLET + [204, 205, 216, 217, 14, 15, 18, 19, 213, 214, 215, 153, 163, 164, 165, 179] + EYES)
    t = s.on("torso")
    # The blanket: over the shoulders, open in front, its corners pinned.
    arms = (b.bone("arm_l"), b.bone("arm_r"))
    main = b.bone("torso")

    def drag(co):
        w = .85 * smoothstep(.24, .44, abs(co.x))
        return {main: 1 - w, arms[0 if co.x > 0 else 1]: w}
    at = lambda u, q: (lambda a: ((lerp(.215, .565, q ** .75) + .016 * math.sin(u * 40) * q) * math.sin(a), .775 - .08 * q - .44 * q ** 2.0 - .10 * q * abs(math.cos(a)), (lerp(.200, .330, q ** .7) + .010 * math.sin(u * 40) * q) * math.cos(a) - .010))(math.radians(lerp(22, 338, u)))
    h.cloth(s.on("torso", drag), at, [i / 42 for i in range(43)], [i / 10 for i in range(11)], plaid, thick=.022)
    for i in range(30):
        u = (i + .5) / 30
        c, d = Vector(at(u, 1)), Vector(at(u, 1)) - Vector(at(u, .9))
        s.on("torso", drag).add(vm.tube([c, c + d.normalized() * .025, c + Vector((0, -.055, 0))], .009, 4), "FFF0CF")
    t.add(vm.tube([Vector(at(i / 24, .52)) + Vector((math.sin(math.radians(lerp(22, 338, i / 24))), .6, math.cos(math.radians(lerp(22, 338, i / 24))))) * .010 for i in range(25)], .012, 6), "team")
    t.add(k.bar(.24, .026, .026), BRASS, tr(0, .56, .275) @ rot(z=8), flat=True)
    # The knitted hat, pulled down over the helmet.
    p = s.on("head")
    ribs = lambda co: h.mix(rgb(("2F5F8F", CREAM, "E8843A", CREAM)[int(max(0, (co[1] - .10)) * 22) % 4]), rgb("1E2A40"), .18 + .18 * math.sin(math.atan2(co[0], co[2]) * 26))
    p.add(turned([(.262, .105), (.272, .125), (.270, .150), (.255, .180), (.225, .222), (.170, .262), (.100, .288), (.0, .300)], 30), ribs, tr(0, 0, -.03) @ rot(x=-9))
    p.add(vm.torus(.262, .030, 30, 7), CREAM, tr(0, .118, -.03) @ rot(x=-9) @ scl(1, 1.1, 1))
    p.add(h.crumple(vm.ellipsoid(.058, .052, .058, 12, 9), .010, 30), CREAM, tr(0, .300, -.080))
    s.band("head", (0, .152, -.036), .270, turn=(-9, 0, 0), thick=.012)
    # Bedroll, pan and mug on the pack.
    q = s.on("_tarp")
    q.add(vm.moved(vm.cylinder(.110, .110, .66, 16), tr(.33, 0, 0) @ rot(z=90)), "5D7FA8", tr(0, -.16, -.20))
    for d in (-1, 1):
        roll = [Vector((.333 * d, .012 * i * math.sin(i * .8) * .62, .012 * i * math.cos(i * .8) * .62)) for i in range(14)]
        q.add(vm.tube(roll, .008, 4), CREAM, tr(0, -.16, -.20))
        q.add(vm.moved(vm.torus(.113, .013, 18, 5), rot(z=90)), WOOD, tr(.19 * d, -.16, -.20))
        q.add(vm.moved(vm.torus(.114, .010, 18, 5), rot(z=90)), "team", tr(.30 * d, -.16, -.20))
    c = s.on("_pack")
    for i, x in enumerate((-.13, .13)):
        c.add(k.block(.17, .24, .070, .020), "A5793F", tr(x, .40, -.250), flat=True)
        c.add(k.block(.18, .075, .080, .014), WOOD, tr(x, .50, -.254), flat=True)
        c.add(vm.ellipsoid(.014, .014, .010, 8, 5), BRASS, tr(x, .475, -.296))
    s.light("_pack", (0, .665, -.262), .20)
    c.add(vm.cylinder(.105, .090, .030, 18), "3A3A44m", tr(-.275, .52, -.03) @ rot(z=90) @ rot(x=0), flat=True)
    c.add(vm.tube([(-.29, .42, -.03), (-.29, .30, -.03), (-.29, .20, -.03)], .014, 6), "3A3A44m")
    c.add(turned([(.040, .0), (.046, .005), (.046, .085), (.040, .085), (.038, .01), (.0, .01)], 14), "DCE6EE", tr(.285, .22, -.08))
    c.add(vm.torus(.026, .007, 12, 5), "2F5F8F", tr(.335, .265, -.08) @ rot(x=90))
    lantern(s, BRASS)
    # Two marshmallows on a branch.
    m = s.on("_mallet")
    branch(m, [(0, 0, -.12), (.010, .006, .08), (-.008, 0, .26), (.0, 0, .56)], .022, .012)
    branch(m, [(0, 0, .20), (.05, .03, .27), (.075, .04, .33)], .012, .006)
    for z, r, tone in ((.35, .082, 0), (.48, .076, .5)):
        toast = lambda co, tone=tone: h.mix(rgb("FFF8EC"), rgb("B9702E"), smoothstep(.2, 1, .5 + .5 * math.sin(co[0] * 40 + co[1] * 25) * (.6 + tone)) * (.35 + tone))
        m.add(vm.moved(turned([(.0, -.052), (r * .8, -.052), (r, -.035), (r, .035), (r * .8, .052), (.0, .052)], 16), rot(x=90)), toast, tr(0, 0, z))


# ------------------------------------------------------------------ cloaks and hoods

def cloak(s, paint, lining, wide=.55, deep=.42, long=1.18, hem=None, node="_cloak", lit=False, back=.0, thick=.020, n=36):
    p = s.on(node, like="torso")

    def at(u, q):
        a = math.radians(lerp(62, 298, u))
        f = 1 + .055 * math.sin(u * 44) * smoothstep(.15, 1, q)
        rag = .030 * math.sin(u * 31) * smoothstep(.8, 1, q)
        x, z = lerp(.29, wide, q ** .75) * f, lerp(.235, deep, q ** .75) * f
        return x * math.sin(a), .735 - long * q - .02 * math.cos(a) + rag, z * math.cos(a) - back * smoothstep(0, .35, q)
    h.cloth(p, at, [i / n for i in range(n + 1)], [i / 11 for i in range(12)], paint, lining, thick, lit)
    if hem:
        p.add(vm.tube([Vector(at(i / 40, .93)) + Vector((math.sin(math.radians(lerp(62, 298, i / 40))), 0, math.cos(math.radians(lerp(62, 298, i / 40))))) * .012 for i in range(41)], .013, 5), hem)
    return p, at


def hood(p, paint, lining, r=.288, tall=1.0, rim=None, reach=.13, lit=False, node_scale=1.0):
    """A hood over the helmet: rings from the face opening to the nape."""
    def at(u, t):
        a = math.radians(lerp(-138, 138, u))
        b_ = t * math.pi * .5
        q = r * (math.cos(b_) ** .55 if t < 1 else .0)
        return q * math.sin(a), .015 + q * math.cos(a) * tall, reach - (reach + .285) * math.sin(b_) ** 1.0
    h.cloth(p, at, [i / 22 for i in range(23)], [min(i / 9, .995) for i in range(10)], paint, lining, .018, lit)
    if rim:
        p.add(vm.tube([Vector(at(i / 22, 0)) for i in range(23)], .016, 6), rim)
    return at


# ------------------------------------------------------------------ form 2

ANIMALS = {
    "stag": [(-.10, 0), (-.085, .15), (-.13, .20), (-.12, .25), (.02, .255), (.055, .33), (.02, .36), (-.03, .36), (-.05, .42), (-.02, .385), (.03, .385), (.05, .45), (.06, .38), (.085, .37), (.12, .44),
             (.115, .37), (.16, .36), (.10, .345), (.10, .33), (.15, .29), (.145, .27), (.10, .285), (.085, .20), (.075, .15), (.085, 0), (.06, 0), (.045, .14), (-.05, .14), (-.075, 0)],
    "wolf": [(-.15, 0), (-.13, .12), (-.19, .07), (-.22, .02), (-.19, .14), (-.12, .20), (.01, .22), (.05, .30), (.055, .35), (.08, .33), (.15, .41), (.165, .395), (.125, .31), (.13, .27), (.10, .20), (.095, 0), (.065, 0), (.055, .12), (-.08, .11), (-.115, 0)],
    "hare": [(-.10, 0), (-.12, .06), (-.15, .07), (-.145, .10), (-.11, .11), (-.06, .17), (.01, .19), (.025, .24), (.0, .33), (.015, .39), (.045, .33), (.055, .27), (.07, .37), (.095, .39), (.095, .31), (.075, .255), (.115, .225), (.11, .195), (.07, .18), (.075, .08), (.095, .015), (.10, 0)],
    "owl": [(-.03, 0), (-.09, .06), (-.115, .17), (-.105, .28), (-.085, .37), (-.045, .335), (.045, .335), (.085, .37), (.105, .28), (.115, .17), (.09, .06), (.03, 0)],
    "bear": [(-.13, 0), (-.145, .14), (-.17, .26), (-.215, .37), (-.185, .39), (-.13, .33), (-.075, .38), (-.095, .44), (-.075, .475), (-.04, .465), (.02, .48), (.045, .50), (.07, .48), (.06, .45), (.115, .41), (.11, .385), (.06, .37), (.10, .31), (.17, .33), (.195, .30), (.13, .24), (.12, .13), (.12, 0), (.035, 0), (.01, .10), (-.03, .10), (-.05, 0)],
}


def shade(p, name, m, size):
    out = [(x * size, y * size) for x, y in ANIMALS[name]]
    area = sum(a[0] * c[1] - c[0] * a[1] for a, c in zip(out, out[1:] + out[:1]))
    out = out if area > 0 else out[::-1]
    p.add(vm.slab(out, .012, 0), "2A1440a", m)
    loop = [Vector((x, y, 0)) for x, y in out]
    p.add(vm.tube(loop + loop[:1], .0065, 4), "FFA64Dg", m)
    eye = {"stag": (.105, .315), "wolf": (.10, .335), "hare": (.07, .225), "owl": (.045, .27), "bear": (.03, .435)}[name]
    for x in ((eye[0], -eye[0]) if name == "owl" else (eye[0],)):
        p.add(vm.ellipsoid(.012 * size, .012 * size, .010, 7, 5), "FFF0B8g", m @ tr(x * size, eye[1] * size, 0))


def circle(s, b):
    s.body(drop=FIDDLY + PACK + LID + STRIPS + TARP + LANTERN + MALLET + ROPE + [204, 205, 213, 214, 215, 216, 217, 12, 13, 14, 15, 16, 17, 18, 19])
    dusk = lambda u, q: h.ramp(("2A2452", "3A2C6A", "7A3C62", "E07A3A"), q ** 1.6 + .05 * math.sin(u * 44))
    cloak(s, dusk, "8A3F2A", .52, .40, 1.14, "team")
    p = s.on("head")
    hood(p, lambda u, t: h.mix(rgb("2A2452"), rgb("4A3A86"), t), "8A3F2A", rim="team")
    # Marks of the story run round the hood and the collar.
    for i in range(9):
        a = math.radians(-100 + 25 * i)
        m = tr(.302 * math.sin(a), .015 + .302 * math.cos(a), .060) @ rot(z=-math.degrees(a)) @ rot(x=-80)
        p.add(h.star((4, 3, 5)[i % 3], .026, .010, .006, puff=.004), "FFC15Ag", m, flat=True)
    t = s.on("torso")
    t.add(turned([(.300, .640), (.310, .680), (.285, .735), (.235, .745), (.225, .700)], 26), "3A2C6A", scl(1, 1, .82))
    t.add(vm.torus(.302, .014, 26, 5), BRASS, tr(0, .655, 0) @ scl(1, 1, .82))
    t.add(vm.cylinder(.058, .058, .020, 16), BRASS, tr(0, .600, .255) @ rot(x=82), flat=True)
    t.add(vm.ellipsoid(.036, .036, .016, 12, 6), "core", tr(0, .602, .270) @ rot(x=-8))
    # A string of carved animals and beads across the chest.
    arc = [Vector((.20 * math.cos(a), .52 - .17 * math.sin(a), .262 + .02 * math.sin(a))) for a in [math.pi * i / 12 for i in range(13)]]
    t.add(vm.tube(arc, .007, 5), WOOD)
    for i in (2, 4, 6, 8, 10):
        t.add(vm.ellipsoid(.020, .026, .016, 8, 6), (CREAM, "FFC15Ag")[i % 4 == 0], tr(*arc[i]))
    # The fire pit, carried on a frame: stones, logs, embers. The flames are effects.
    f = s.on("_pack")
    for d in (-1, 1):
        branch(f, [(.16 * d, -.10, .08), (.20 * d, .20, -.02), (.17 * d, .52, .0)], .028, .022)
        f.add(vm.tube([(.19 * d, .10, -.02), (0, .24, -.13), (-.19 * d, .38, -.02)], .016, 6), "A9743Am")
    f.add(turned([(.0, .50), (.12, .505), (.200, .555), (.225, .620), (.205, .625), (.180, .575), (.11, .540), (.0, .540)], 22), "2A2430m")
    f.add(vm.torus(.222, .014, 24, 5), "team", tr(0, .600, 0))
    r = h.rng(6)
    for i in range(10):
        a = 2 * math.pi * i / 10
        f.add(h.crumple(vm.ellipsoid(.052, .040, .046, 8, 6), .010, 14, i), ("8E8794", "6F6878", "A49CA8")[i % 3], tr(.205 * math.sin(a), .635, .205 * math.cos(a)) @ rot(y=math.degrees(a)))
    for i in range(5):
        a = 72 * i
        f.add(vm.tube([(.0, .70, .035), (0, .64, .10), (0, .60, .15)], .030, 7, [.022, .030, .030]), "3A2418", rot(y=a))
        f.add(vm.ellipsoid(.024, .018, .024, 8, 5), "FF9A3Dg", rot(y=a + 36) @ tr(0, .612, .075))
    f.add(vm.ellipsoid(.115, .040, .115, 14, 6), "FF7A2Ag", tr(0, .585, 0))
    s.light("_pack", (0, .43, -.170), .18)
    branch(f, [(.17, .50, .0), (.27, .70, .02), (.33, .84, .03)], .016, .010)
    lantern(s, "3A2C2Am")
    # The listeners, in a half circle behind, each on its own pivot.
    for i, (name, a, y, size) in enumerate((("hare", 114, 0, 1.15), ("stag", 145, 0, 1.34), ("bear", 180, 0, 1.32), ("wolf", 215, 0, 1.28), ("owl", 246, 0, 1.12))):
        g = s.on("_shades[%d]" % i)
        shade(g, name, rot(y=a), size)
    # A burning brand for the mallet.
    m = s.on("_mallet")
    branch(m, [(0, 0, -.12), (.006, .006, .10), (0, 0, .36)], .026, .034)
    m.add(vm.moved(turned([(.0, .30), (.045, .31), (.062, .36), (.058, .48), (.030, .53), (.0, .53)], 10), rot(x=90)), "2A1A16")
    for i in range(5):
        a = 72 * i
        m.add(vm.tube([(.056, .0, .34), (.064, .006, .42), (.044, 0, .51)], .010, 4), "FF9A3Dg", rot(z=a))
    m.add(vm.torus(.046, .011, 14, 5), "team", tr(0, 0, .285) @ rot(x=90))


# ------------------------------------------------------------------ form 3

def bear(s, b):
    s.body(drop=FIDDLY + PACK + LID + STRIPS + TARP + LANTERN + MALLET + ROPE + [204, 205, 213, 214, 215, 216, 217] + list(range(190, 201)) + [4, 5, 6, 7, 8, 9, 10, 11, 13, 17, 133, 138, 140, 145, 150, 152, 161, 187, 209, 210, 211, 212, 14, 15, 18, 19])
    sky = h.night("0A0E3A", "1B2A7E", "5636A8", "1F6CA8", 3.4)
    dawn = rgb("7FB4FF")
    r = h.rng(12)

    def coat(co):
        return h.mix(sky(co), dawn, .30 * smoothstep(.0, 1, .5 + .5 * math.sin(co[1] * 3)) * .6)
    s.on("head").add(vm.ellipsoid(.105, .125, .110, 10, 8), "5A3A34", tr(0, -.02, .02))
    # Its back and flanks: a cloak of night, wide as a bear.
    p, at = cloak(s, lambda u, q: coat(at0(u, q)), "141A52", .62, .50, 1.22, "team", "_bear", True, .10, .030, 30)
    # Fur along the edges of it.
    rows = []
    for i in range(22):
        u = i / 21
        c = Vector(at(u, .97))
        rows.append((c, Vector((c.x * .5, -1, c.z * .5)), .13, .030))
    for e in (0, 1):
        for i in range(9):
            c = Vector(at(e, .08 + .1 * i))
            rows.append((c, Vector((.5 * (1 if c.x > 0 else -1), -.9, .55)), .12, .026))
    for i in range(22):
        u = (i + .5) / 22
        c = Vector(at(u, .20 + .05 * (i % 2)))
        rows.append((c, Vector((c.x * .7, -.9, c.z * .7)), .17, .042))
    bm, look = h.locks(r, rows, "24349A", "9CC8FF", segs=4)
    h.bright(p, bm, look)
    # The Great Bear, in gold, across its back.
    dip = [(.10, .30), (.24, .25), (.36, .33), (.46, .36), (.50, .58), (.70, .55), (.68, .33)]
    e = 1e-2
    pts = []
    for u, q in dip:
        c = Vector(at(u, q))
        n = Vector((c.x, 0, c.z)).normalized()
        pts.append((c + n * .012, n))
    p.add(h.dots([(c, n, z) for (c, n), z in zip(pts, (1.3, 1, 1.1, 1, 1.2, 1.4, 1.3))], .052), "FFF0B8g")
    seg = list(zip(pts, pts[1:])) + [(pts[6], pts[3])]
    for (a, n), (c, m) in seg:
        mid = (a + c) / 2 + (n + m).normalized() * (.03 + .10 * (a - c).length)
        p.add(vm.tube(curve([a, mid, c], 3), .006, 4), "FFD98Ag")
    more = []
    for _ in range(44):
        c = Vector(at(r.uniform(.03, .97), r.uniform(.1, .95)))
        n = Vector((c.x, 0, c.z)).normalized()
        more.append((c + n * .010, n, r.uniform(.35, .9)))
    p.add(h.dots(more, .017), "EAF4FFg")
    # Its head, a hood over the helmet: brow, muzzle, round ears.
    g = s.on("_bear_head", like="head")
    hood(g, lambda u, t: coat(Vector((u * 2, t, .3))), "141A52", .292, .99, None, .150, True)
    h.bright(g, h.along([(.00, .15, .07, .0), (.10, .135, .070, .0), (.20, .100, .058, -.010), (.285, .078, .048, -.022), (.325, .040, .026, -.024)], 16, 2.2), lambda co: h.mix(coat(co), rgb("A9C8FF"), smoothstep(.12, .30, co[2]) * .8), tr(0, .235, .05) @ rot(x=6))
    g.add(vm.ellipsoid(.042, .026, .026, 12, 7), "0A0C28", tr(0, .200, .372))
    for d in (-1, 1):
        g.add(vm.ellipsoid(.020, .016, .016, 9, 6), "FFF0B8g", tr(.105 * d, .262, .190))
        m = tr(.215 * d, .245, -.02) @ rot(z=-38 * d) @ rot(x=-10)
        h.bright(g, vm.ellipsoid(.082, .080, .034, 14, 8), lambda co: rgb("24349A"), m)
        g.add(vm.ellipsoid(.050, .050, .020, 12, 6), "8FB8FF", m @ tr(0, -.004, .022))
        for i, z in enumerate((.29, .33)):
            g.add(k.shard([(.055 * d + .012, .175, z), (.055 * d - .012, .175, z), (.055 * d, .175, z + .014), (.055 * d, .125 + .012 * i, z + .004)], .001), "FFFFFF", flat=True)
    bm, look = h.locks(r, [((.292 * math.sin(a), .015 + .292 * math.cos(a), .02 - .10 * j), (math.sin(a) * .8, math.cos(a) * .15 - .25, -.8), .13, .034) for j in range(3) for a in [math.radians(-125 + 25 * i + 12 * j) for i in range(11)] if j or abs(a) > .9], "24349A", "9CC8FF", segs=4)
    h.bright(g, bm, look)
    g.add(h.dots([(Vector((.300 * math.sin(a) * math.cos(c), .02 + .300 * math.cos(a) * math.cos(c), .02 - .25 * math.sin(c))), Vector((math.sin(a), math.cos(a), -math.sin(c))), r.uniform(.4, 1)) for a, c in [(r.uniform(-1.6, 1.6), r.uniform(.1, 1.2)) for _ in range(16)]], .020), "EAF4FFg")
    g.add(h.star(4, .050, .016, .010, puff=.012), "FFF0B8g", tr(0, .305, .125) @ rot(x=-58), flat=True)
    j = s.on("_bear_jaw", like="head")
    ring = [Vector((.205 * math.sin(a), -.245, .015 + .215 * math.cos(a))) for a in [math.radians(-100 + 200 * i / 12) for i in range(13)]]
    h.bright(j, vm.tube(ring, .040, 8, [.018 + .026 * math.sin(math.pi * i / 12) for i in range(13)]), coat)
    j.add(vm.tube([c + Vector((c.x, 0, c.z)).normalized() * .034 + Vector((0, .012, 0)) for c in ring[1:-1]], .009, 5), "team")
    for i in (4, 5, 7, 8):
        c = ring[i]
        j.add(k.shard([tuple(c + Vector((x, .03, z))) for x, z in ((-.011, 0), (.011, 0), (0, .011), (0, -.011))] + [tuple(c + Vector((0, .072, 0)))], .001), "FFFFFF", flat=True)
    # Paws over both shoulders.
    for d, name in ((1, "_paw_l"), (-1, "_paw_r")):
        q = s.on(name, like="torso")
        line = [(.27 * d, .60, -.34), (.285 * d, .765, -.16), (.275 * d, .760, .10), (.235 * d, .600, .290), (.215 * d, .470, .335)]
        h.bright(q, h.limb(line, [.120, .115, .098, .086, .080], 12), coat)
        h.bright(q, vm.ellipsoid(.092, .078, .062, 14, 9), lambda co: h.mix(coat(co), rgb("5F8CF0"), .5), tr(.212 * d, .440, .345) @ rot(x=8))
        for i in range(4):
            x = (.212 + (i - 1.5) * .040) * d
            q.add(k.shard([(x + .012, .385, .37), (x - .012, .385, .37), (x, .385, .39), (x, .395, .355), (x, .325 + .006 * abs(i - 1.5), .392)], .001), "FFF0B8g", flat=True)
        q.add(vm.tube([Vector((.275 * d + .108 * math.sin(a), .755 + .108 * math.cos(a), .08 - .02 * math.cos(a))) for a in [2 * math.pi * i / 18 for i in range(19)]], .012, 4), "team")
        bm, look = h.locks(r, [((.285 * d + .05 * w * d, .845 - .02 * abs(w), z), (.35 * d * (1 + w), -.35, .6), .13, .030) for z in (-.20, -.08, .04) for w in (-.6, .8)], "24349A", "9CC8FF", segs=4)
        h.bright(q, bm, look)
        q.add(h.dots([(Vector((.24 * d, .60 + .05, .335)), Vector((0, .5, 1)), 1), (Vector((.27 * d, .76, .175)), Vector((0, 1, .6)), .8)], .030), "EAF4FFg")
    # The camper is dressed for it: a quilted sash of stars, a warm light within.
    t = s.on("torso")
    t.add(h.crescent(.082, .020, .82, .34, 20, -30), "FFE9A8g", tr(0, .31, .292), flat=True)
    lantern(s, "F0C66Am")
    f = s.on("_pack")
    branch(f, [(.12, .62, .10), (.25, .80, .04), (.33, .84, .03)], .018, .010, "F0C66Am")
    m = s.on("_mallet")
    branch(m, [(0, 0, -.12), (.006, .006, .10), (0, 0, .36)], .024, .020, "E4ECFF")
    m.add(h.crescent(.135, .040, .80, .36, 20, 90), "FFE9A8g", tr(0, 0, .42) @ rot(y=90), flat=True)
    m.add(h.star(5, .055, .024, .030, puff=.02), "FFFFFFg", tr(0, 0, .45) @ rot(y=90), flat=True)
    m.add(vm.torus(.034, .012, 14, 5), "team", tr(0, 0, .27) @ rot(x=90))


def at0(u, q):
    a = math.radians(lerp(62, 298, u))
    return Vector((.6 * math.sin(a), .735 - 1.2 * q, .5 * math.cos(a)))
