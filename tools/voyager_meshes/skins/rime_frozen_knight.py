"""Frozen Knight (Deep Space): Rime.

He kept the gate all winter and the winter kept him. Plate over the quilted
suit, a sealed great helm with a frosted plume, a stiff blue tabard, and clear
ice grown up his back with his own sword still in it. The pod lid is a heater
shield with a glowing crack; the ice of the default still grows on his left
shoulder and arm, where the spells light it.
"""

import math

import bmesh
import vm
from skinkit import Skin, rgb
from skins import _ice as ice
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

STEEL, DARK, RIM, CLOTH, CLOTH_LO = "9FB4CE", "4A5E7C", "DCE8F5", "2F62B8", "9CC4EC"
BRASS = "C8A862"


def plate_ring(pen, rings, color, segs=24, n=2.4):
    pen.add(vm.loft([(y, rx, rz, n) + tuple(c) for y, rx, rz, *c in rings], segs, cap0=None, cap1=None), color)


def helm(s):
    pen = s.on("head")
    rings = [(-.225, .150, .165, 2.6, 0, .012), (-.190, .188, .208, 2.6, 0, .014), (-.060, .205, .226, 2.7, 0, .012), (.060, .205, .226, 2.7, 0, .010), (.170, .190, .208, 2.6, 0, .000), (.235, .140, .155, 2.4, 0, -.008), (.262, .050, .060, 2.2, 0, -.010)]
    pen.add(vm.loft(rings, 26, cap0=0, cap1=.2), ice.fade("6581A8", "D2E4F6", -.22, .22))
    face = lambda x, y, lift=0.0: Vector((x, y, .012 + .226 * max(0.0, 1 - abs(x / .206) ** 2.7) ** (1 / 2.7) + lift))
    # The cross of the visor: brass over a dark slit, the light behind it.
    slit = [face(x, .045, .004) for x in (-.180, -.150, -.110, -.060, 0, .060, .110, .150, .180)]
    pen.add(k.sweep(slit, (0, 1, 0), [(.034, -.012), (.034, .006), (-.034, .006), (-.034, -.012)]), "101A2A", flat=True)
    pen.add(k.sweep([p + Vector((0, 0, .002)) for p in slit[1:-1]], (0, 1, 0), [(.013, -.006), (.013, .009), (-.013, .009), (-.013, -.006)]), "core", flat=True)
    for y in (.088, .002):
        pen.add(k.sweep([face(x, y, .008) for x in (-.186, -.150, -.110, -.060, 0, .060, .110, .150, .186)], (0, 1, 0), [(.011, -.012), (.007, .008), (-.007, .008), (-.011, -.012)]), BRASS + "m", flat=True)
    pen.add(k.sweep([Vector((0, y, z)) for y, z in ((-.180, .236), (-.10, .243), (0, .246), (.10, .232), (.160, .210), (.190, .186))], (1, 0, 0), [(.024, -.018), (.013, .010), (-.013, .010), (-.024, -.018)]), BRASS + "m", flat=True)
    for x in (.050, .085, .120):
        for y in (-.055, -.095, -.135):
            for q in (1, -1):
                p = face(x * q, y, .003)
                pen.add(vm.moved(vm.cylinder(.0085, .0085, .006, 6), k.place(p, (x * q * 2.4, 0, 1)) @ rot(x=90)), "101A2An")
    plate_ring(pen, [(-.205, .196, .214, 0, .013), (-.186, .204, .222, 0, .013), (-.170, .198, .216, 0, .013)], RIM + "m")
    # The team's light round the back of the helm.
    band = [Vector((.209 * math.sin(math.radians(a)), .135, .206 * math.cos(math.radians(a)) + .002)) for a in range(95, 266, 17)]
    pen.add(k.sweep(band, (0, 1, 0), [(.015, -.012), (.015, .008), (-.015, .008), (-.015, -.012)]), "team", flat=True)
    # Ice over one side of it, and frost hanging from the chin.
    ice.icicles(pen, [Vector((x, -.200, .205 * math.cos(x * 5.2) + .012)) for x in (-.115, -.075, -.030, .015, .060, .105)], .12, 6, .015)
    ice.cluster(pen, (.175, .130, -.060), (1, .9, -.2), .20, 6, 12, low="4FA6E4")
    # Plume: frozen horsehair, swept back off a brass socket.
    pen.add(vm.cylinder(.030, .022, .060, 10), BRASS + "m", tr(0, .245, -.015))
    pl = s.on("_plume", like="head")
    for j, (w, a, ln, high) in enumerate(((0, 0, .54, 1.0), (.034, .22, .46, .86), (-.034, -.22, .46, .86), (.050, .42, .34, .66), (-.050, -.42, .34, .66))):
        rows = []
        for i in range(11):
            t = i / 10
            y = .285 + high * (.30 * math.sin(t * 1.9) - .16 * t * t)
            z = -.010 - ln * t ** 1.15
            x = w * math.sin(math.pi * min(t * 1.2, 1)) + a * .30 * t * t
            half = .066 * math.sin(math.pi * (.12 + .80 * t)) ** .7 * (1 - .35 * t) * (1.0 if i % 2 else 1.32)
            tilt = Vector((math.sin(a * 1.2), math.cos(a * 1.2), .55 * t)).normalized()
            c = Vector((x, y, z))
            rows.append([c - tilt * half, c - tilt * half * .3 + Vector((.013, 0, 0)), c + tilt * half + Vector((0, 0, -.020 if i % 2 else -.050)), c - tilt * half * .3 - Vector((.013, 0, 0))])
        bm = bmesh.new()
        g = [[bm.verts.new(p) for p in r] for r in rows]
        for p, q in zip(g, g[1:]):
            for i in range(4):
                bm.faces.new((p[i], p[(i + 1) % 4], q[(i + 1) % 4], q[i]))
        bm.faces.new(g[0])
        bm.faces.new(g[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        ice.bright(pl, bm, ice.fade("FFFFFF", "4E9EE6", -.50, -.02, 2))


def armor(s):
    t = s.on("torso")
    body = k.Skin([(.80, .20, .17), (.72, .285, .205), (.60, .305, .225), (.46, .295, .228), (.32, .268, .205), (.22, .258, .195), (.10, .275, .205)], 2.5)
    front, back = body.sheet(-88, 88, (.745, .70, .62, .52, .42, .32, .235), .020, .020, 15), body.sheet(92, 268, (.745, .70, .62, .52, .42, .32, .235), .018, .020, 13)
    for out, inn in (front, back):
        t.add(out, ice.fade("E8F6FF", "6F8BB2", .22, .60))
        t.add(inn, DARK + "n")
    # A keel down the breastplate, rolled edges, and the frozen core on it.
    t.add(k.sweep([body.on(0, y, .020)[0] for y in (.72, .62, .50, .38, .25)], (1, 0, 0), [(.022, -.010), (0, .020), (-.022, -.010)]), RIM + "m", flat=True)
    for y, r in ((.738, .012), (.242, .013)):
        t.add(vm.tube([body.around(a, y, .024)[0] for a in range(0, 361, 15)], r, 5), RIM + "m")
    m = k.place(*body.on(0, .555, .040))
    t.add(k.crystal(.050, .056, 6, w=.12), "core", m, flat=True)
    t.add(vm.moved(vm.torus(.062, .012, 6, 5), rot(x=90)), BRASS + "m", m, flat=True)
    # Gorget.
    plate_ring(t, [(.735, .215, .190), (.800, .185, .175), (.850, .175, .172)], ice.fade("6F8BB2", "D4E4F4", .73, .84))
    t.add(vm.tube([Vector((.176 * math.sin(a), .850, .173 * math.cos(a))) for a in [2 * math.pi * i / 20 for i in range(21)]], .012, 5), RIM + "m")
    # Belt and three lames of the fauld under it.
    for i in range(3):
        y = .055 - .068 * i
        w = .285 + .020 * i
        plate_ring(t, [(y - .042, w + .020, .232 + .016 * i), (y - .036, w + .024, .236 + .016 * i), (y + .036, w, .212 + .016 * i)], ice.fade("DCEEFB", "6A86AE", y - .04, y + .03))
    # Tabard: frozen stiff, its hem torn into icicles.
    for node, z0, q in (("_tabard", .262, 1), ("_tabard_b", -.262, -1)):
        pen = s.on(node, like="torso")
        g = []
        cols = 10
        for i in range(cols + 1):
            u = i / cols * 2 - 1
            hem = (0.0, .07, .02, .10, .03, .13, .05, .09, .00, .06, .02)[i]
            g.append([Vector((u * lerp(.120, .165, t_), .030 - (.56 - hem) * t_, z0 + q * (.060 * t_ + .012 * math.cos(u * 7.5) * t_ - .020 * u * u))) for t_ in (0, .2, .4, .6, .8, 1)])
        a, c = k.shell(g, .012)
        pen.add(a, ice.fade("D8F0FF", CLOTH, -.52, -.10))
        pen.add(c, "1E3F80n")
        at = lambda x, y: Vector((x, y, z0 + q * (.060 * (.03 - y) / .56 + .010)))
        for w, h in ((.030, .230), (.140, .034)):
            y = -.150 if h > w else -.105
            pen.add(k.block(w, h, .010, .003), RIM, tr(*at(0, y)) @ rot(x=-6 * q), flat=True)
        ice.icicles(pen, [g[i][5] + Vector((0, .015, 0)) for i in range(0, 11, 2)], .10, 8 + q, .013)
        if q < 0:
            bar = [at(x, .000 - .02) + Vector((0, 0, -.012)) for x in (-.115, 0, .115)]
            pen.add(k.sweep(bar, (0, 1, 0), [(.016, -.006), (.016, .008), (-.016, .008), (-.016, -.006)]), "team", flat=True)


def limbs(s):
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        pen = s.on(name)
        if q < 0:
            # Three-lame pauldron on the shield side.
            for i in range(3):
                pen.add(vm.moved(vm.loft([(0, .150 - .010 * i, .182 - .010 * i, 2.3), (.012, .153 - .010 * i, .186 - .010 * i, 2.3), (.075 if i else .10, .128 - .006 * i, .150 - .006 * i, 2.2)] + ([(.150, .050, .060, 2.0)] if i == 0 else []), 18, cap0=None, cap1=.3 if i == 0 else None), tr(-.030, .035 - .062 * i, 0) @ rot(z=-8)),
                        ice.fade("E4F4FF", "6A86AE", .0, .10))
            pen.add(vm.moved(vm.torus(.142, .010, 18, 5, 1.0), vm.scl(1, 1, 1.2)), "team", tr(-.030, -.098, 0) @ rot(z=-8))
            ice.snow(pen, [((-.035, .185, -.01), (.075, .038, .100)), ((-.085, .160, .05), (.045, .034, .055))], cols=16, rows=7)
        # Couter and vambrace.
        pen.add(vm.ellipsoid(.098, .072, .104, 12, 7), ice.fade("DCEEFB", "6A86AE", -.05, .06), tr(0, -.275, -.012))
        pen.add(vm.loft([(-.540, .098, .100, 2.3), (-.520, .104, .106, 2.3), (-.440, .092, .096, 2.3), (-.345, .102, .108, 2.3)], 14, cap0=None, cap1=None), ice.fade("E8F6FF", "6A86AE", -.54, -.40))
        pen.add(vm.moved(vm.torus(.101, .010, 14, 5), tr(0, -.530, 0)), BRASS + "m")
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        pen = s.on(name)
        # Cuisse, poleyn with its wing, greave, sabaton.
        pen.add(vm.loft([(-.385, .128, .138, 2.3, 0, .004), (-.370, .133, .143, 2.3, 0, .004), (-.200, .145, .155, 2.3), (-.120, .138, .148, 2.3)], 16, cap0=None, cap1=None), ice.fade("DCEEFB", "6A86AE", -.38, -.20))
        pen.add(vm.ellipsoid(.104, .082, .074, 12, 7), RIM + "m", tr(0, -.455, .092))
        pen.add(k.shard([(.030, .070, 0), (.075, .030, 0), (.075, -.030, 0), (.030, -.070, 0), (-.020, 0, 0), (.030, 0, .030)], .004), RIM + "m", tr(.108 * q, -.455, .030) @ rot(y=90 * q), flat=True)
        pen.add(vm.loft([(-.800, .118, .128, 2.4, 0, .006), (-.700, .134, .146, 2.4, 0, .002), (-.590, .138, .152, 2.4, 0, .002), (-.520, .122, .134, 2.4, 0, .004)], 16, cap0=None, cap1=None), ice.fade("F0FAFF", "6A86AE", -.80, -.58))
        for i in range(4):
            z = .200 - .055 * i
            pen.add(vm.moved(vm.loft([(0, .092 + .006 * i, .070, 2.3), (.055 + .008 * i, .080, .052, 2.1), (.075 + .012 * i, .040, .030, 2.0)], 12, cap0=None, cap1=.3), tr(0, -.890, z)), ice.fade("E4F4FF", "7F97B6", .0, .06))
        ice.cluster(pen, (.120 * q, -.720, -.020), (q, .75, -.15), .19, 5, 40 + q, low="4FA6E4")
        ice.cluster(pen, (-.02 * q, -.860, -.110), (.2 * q, .55, -1), .17, 4, 50 + q, low="4FA6E4")


def block(s):
    """The clear ice up his back, his sword in it."""
    pen = s.on("torso")
    glass = "7FD0F6c"
    big = [(-.215, -.02, -.20), (.215, .02, -.20), (-.265, .30, -.18), (.270, .34, -.18), (-.150, .02, -.36), (.150, .04, -.35), (-.205, .34, -.43), (.200, .38, -.41), (-.215, .70, -.40), (.215, .76, -.38), (-.240, .84, -.20), (.250, .92, -.20), (-.090, 1.02, -.33), (.120, 1.12, -.30), (.02, 1.08, -.22)]
    pen.add(k.shard(big, .006), glass, flat=True)
    # The sword, point down, only its hilt out in the air.
    m = tr(-.045, .98, -.300) @ rot(z=9)
    blade = [(-.040, -.02), (.040, -.02), (.034, -.70), (0, -.80), (-.034, -.70)]
    pen.add(vm.slab(blade[::-1], .018, .006, 1), "E8F4FF", m, flat=True)
    pen.add(vm.slab([(.006, -.02), (-.006, -.02), (-.005, -.62), (.005, -.62)], .024, 0, 1), "core", m, flat=True)
    pen.add(k.block(.250, .040, .046, .010, (.92, .8)), BRASS + "m", m, flat=True)
    for q in (1, -1):
        pen.add(vm.ellipsoid(.026, .026, .026, 8, 6), BRASS + "m", m @ tr(.128 * q, 0, 0))
    pen.add(vm.cylinder(.020, .017, .170, 8), CLOTH, m @ tr(0, .020, 0))
    pen.add(vm.ellipsoid(.034, .034, .024, 10, 6), BRASS + "m", m @ tr(0, .215, 0))
    for p, r in (((-.09, 1.02, -.300), (.080, .032, .060)), ((.09, 1.10, -.265), (.085, .036, .065)), ((.22, .92, -.250), (.055, .032, .070))):
        ice.snow(pen, [(p, r)], cols=12, rows=6)
    # Solid crystals round the root of it.
    for p, d, z, n, seed in (((-.20, .30, -.28), (-1, .9, -.5), .34, 6, 61), ((.21, .28, -.27), (1, .7, -.6), .30, 6, 62), ((-.17, .80, -.26), (-.8, 1.2, -.3), .36, 6, 63), ((.02, .10, -.33), (0, -.2, -1), .20, 5, 64)):
        ice.cluster(pen, p, d, z, n, seed, .7, "3F9ADE", "F0FBFF")
    # The team's light, on a bar of steel across the ice.
    s.light("torso", (0, .56, -.445), .30, high=.05)
    for q in (1, -1):
        pen.add(k.sweep([(.172 * q, .56, -.435), (.235 * q, .56, -.36), (.285 * q, .56, -.21), (.285 * q, .56, -.10)], (0, 1, 0), [(.028, -.008), (.028, .010), (-.028, .010), (-.028, -.008)]), "20242C", flat=True)


def face(u, v, lift=0.0):
    """The heater shield, facing -X: u -1..1 along Z, v 0 (top) to 1 (point)."""
    w = .325 if v < .34 else .325 * math.sqrt(max(0.0, 1 - ((v - .34) / .66) ** 2.1))
    return Vector((-.105 + .085 * u * u + .035 * (v - .4) ** 2 - lift, .455 - .97 * v + (.030 * (1 - u * u) if v < .01 else 0), u * w))


def shield(s):
    pen = s.on("_lid")
    vs = (0, .10, .22, .34, .46, .58, .69, .79, .88, .95, .995)
    g = [[face(lerp(-1, 1, i / 14), v) for v in vs] for i in range(15)]
    a, c = k.shell(g, .034)
    pen.add(a, ice.fade("7F97B6", "D4E6F6", -.45, .40))
    pen.add(c, DARK)
    rim = [face(-1, v) for v in vs[:-1]] + [face(0, 1)] + [face(1, v) for v in vs[:-1]][::-1] + [face(u, 0) for u in (.6, .2, -.2, -.6)]
    pen.add(vm.tube([p + Vector((.012, 0, 0)) for p in rim + rim[:1]], .026, 6), RIM + "m")
    lay = lambda line, half, color, up=.006, flat=True: pen.add(k.sweep([face(u, v, up) for u, v in line], half[0], [(half[1], -.008), (half[1], .010), (-half[1], .010), (-half[1], -.008)]), color, flat=flat)
    lay([(0, v) for v in (.05, .2, .35, .5, .65, .8, .92)], ((0, 0, 1), .046), CLOTH)
    lay([(u, .31) for u in (-.90, -.6, -.3, 0, .3, .6, .90)], ((0, 1, 0), .046), CLOTH)
    for q in (1, -1):
        lay([(.18 * q, v) for v in (.06, .2, .245)], ((0, 0, 1), .007), BRASS + "mn", .012)
    # The crack, lit from inside, and what grows out of it.
    crack = [(.62, .02), (.46, .13), (.52, .22), (.22, .33), (.28, .42), (-.02, .54), (.08, .63), (-.16, .78)]
    lay(crack, ((0, 0, 1), .017), "tint", .020)
    for a_, b_ in (((.52, .22), (.80, .30)), ((.28, .42), (.52, .50)), ((-.02, .54), (-.34, .50)), ((.46, .13), (.22, .10))):
        lay([a_, ((a_[0] + b_[0]) / 2, (a_[1] + b_[1]) / 2 + .02), b_], ((0, .7, .7), .009), "tint", .018)
    for (u, v), d, z, seed in (((.55, .04), (-.7, 1, .4), .22, 71), ((-.10, .80), (-1, -.3, -.4), .17, 72), ((-.88, .10), (-.5, .9, -.8), .15, 74)):
        ice.cluster(pen, face(u, v, -.01), d, z, 5, seed, .7, "4FA6E4")
    ice.icicles(pen, [face(u, v, .0) + Vector((.012, -.01, 0)) for u, v in ((-.98, .62), (-.96, .72), (-.9, .82), (.9, .82), (.96, .72), (.98, .62), (-.7, .92), (.7, .92))], .12, 9, .013)
    # The team's light down both edges, front and back.
    for q in (1, -1):
        lay([(.88 * q, v) for v in (.05, .2, .34, .5, .64, .76)], ((0, 0, 1), .014), "team", .010)
    pen.add(k.sweep([face(u, .14, -.044) for u in (-.75, -.4, 0, .4, .75)], (0, 1, 0), [(.020, -.008), (.020, .010), (-.020, .010), (-.020, -.008)]), "team", flat=True)


def build(b):
    s = Skin(b, __file__)
    s.design["hide"] = []
    legs = [n for i in (93, 113) for n in range(i + 1, i + 20) if n not in (i + 6, i + 7)]
    s.body(drop=["pack", "umbilical", "tag", "head", "glove@arm_r", "glove@arm_l"] + list(range(3, 25)) + list(range(27, 48)) + legs + list(range(153, 160)) + list(range(209, 255)))
    helm(s)
    armor(s)
    limbs(s)
    block(s)
    shield(s)
