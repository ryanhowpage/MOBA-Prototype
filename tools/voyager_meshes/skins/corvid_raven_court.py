"""Raven Court (Deep Space): Corvid.

The queen the birds elected: a raven's head worn over the sealed helmet, a
silver crown of feather spires on its own pivot (`_crown`), a collar of
standing quills and a two-tier mantle, two great wings folded round her as a
cloak (the default `_wing_l` and `_wing_r`), a train (`_train`), and a silver
birdcage in her left fist (`_cage`, `_cage_door`) with a raven of light on its
swing (`_spirit`). Her eight drones are feathers set with moonstones.
"""

import math

import bmesh
import vm
from skinkit import Skin, turned
from skins import _night_wings as nw
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import corvid as cv
from voyagers import o6kit as k

INK, NIGHT = "171929", "2C3357"
SHEEN, PALE = "93A6E4", "C6D3F6"
SILVER, DULL = "DDE4F2", "8791AC"
MOON = "B8D8FFg"


# ------------------------------------------------------------------ the mask

CENTER = Vector((0, .015, -.010))


def raven(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .038, -.022), (.128, .136, .158))
    d = k.su(d, k.ell(q, (0, -.060, .010), (.098, .080, .112)), .06)  # throat
    d = k.su(d, k.ell(q, (0, .020, .092), (.066, .060, .070)), .05)  # the root of the beak
    d = k.su(d, k.cap(q, (.030, .074, .126), (.112, .092, .040), .017, .012), .022)  # brow
    return k.ss(d, k.ell(q, (.094, .040, .106), (.030, .019, .030)), .016)


def near(x, y, z, lift=0.0):
    d = Vector((x, y, z)) - CENTER
    return k.on_field(raven, CENTER, math.degrees(math.atan2(d.x, d.z)), math.degrees(math.asin(d.y / d.length)), lift, .5)[0]


def mask(s):
    h = s.on("head")
    torso = s.b.bone("torso")
    neck = s.on("head", vm.split(s.b.bone("head"), torso, -.13, .08))
    neck.add(vm.loft([(-.05, .074, .078, 2), (-.12, .070, .074, 2), (-.20, .078, .082, 2)], 14, cap0=None, cap1=None), INK)
    yaws = [-70, -56, -45, -37, -30, -23, -16, -8, 0, 8, 16, 23, 30, 37, 45, 56, 70, 90, 115, 145, 180, 215, 245, 270]
    pitch = [-70, -50, -36, -25, -16, -8, -2, 3, 8, 13, 18, 24, 32, 43, 57, 74]
    ink, blue = k.srgb(INK), k.srgb("3E4A80")
    h.add(k.sculpt(raven, CENTER, yaws, pitch, .5), lambda co: tuple(ink + (blue - ink) * smoothstep(.02, .17, co[1])))
    # The beak: deep, ridged, hooked at the tip.
    up = [((0, .016, .118), .056, .052), ((0, .018, .180), .047, .050), ((0, .008, .245), .036, .043), ((0, -.012, .305), .024, .033), ((0, -.044, .350), .011, .018), ((0, -.070, .362), .003, .005)]
    sec = lambda w, t: [(-w, -.55 * t), (-w * .95, .05 * t), (-w * .42, .82 * t), (0, t), (w * .42, .82 * t), (w * .95, .05 * t), (w, -.55 * t)]
    h.add(k.sweep([p for p, _, _ in up], (-1, 0, 0), [sec(w, t) for _, w, t in up]), k.fade("30364E", "77829F", -.01, .062, 1))
    jaw = [((0, -.030, .110), .048, .032), ((0, -.032, .180), .038, .028), ((0, -.040, .250), .026, .020), ((0, -.050, .312), .008, .008)]
    h.add(k.sweep([p for p, _, _ in jaw], (-1, 0, 0), [[(-w, .42 * t), (-w * .6, -t), (w * .6, -t), (w, .42 * t)] for _, w, t in jaw]), "282D43")
    for side in (-1, 1):
        # A silver ridge laid along the beak, a nostril, and bristles over it.
        h.add(vm.tube([(.050 * side, -.013, .125), (.043 * side, -.013, .190), (.031 * side, -.018, .255), (.017 * side, -.032, .312)], .0045, 5, [.005, .005, .004, .001]), SILVER + "mn")
        for i in range(5):
            p = near(.070 * side - .013 * i * side, .046 + .010 * i, .120 + .008 * i, -.004)
            h.add(nw.tuft(.078, .013, .25), nw.fur(.078, INK, "4A5890"), tr(*p) @ rot(y=(16 - 5 * i) * side) @ rot(x=8 - 5 * i))
        # The eye: a lit almond in a silver setting.
        c = Vector((.094 * side, .038, .104))
        eye = [near(x * side, y, z, -.001) for x, y, z in ((.058, .020, .130), (.072, .048, .124), (.098, .062, .104), (.126, .058, .068), (.112, .030, .094), (.086, .016, .118))]
        bm = bmesh.new()
        mid = bm.verts.new(sum(eye, Vector()) / 6 + (c - CENTER).normalized() * .008)
        v = [bm.verts.new(q) for q in eye]
        for i in range(6):
            j = (i + 1) % 6
            bm.faces.new((mid, v[j], v[i]) if side > 0 else (mid, v[i], v[j]))
        h.add(bm, MOON)
        rim = [near(q.x, q.y, q.z, .003) for q in eye]
        h.add(vm.tube(rim + rim[:1], .0048, 5), SILVER + "mn")
    # Hackles: rows of feathers down the back of the head and the throat.
    for y, a0, a1, n, l, up_ in ((.120, 62, 298, 9, .150, 34), (.055, 66, 294, 11, .150, 24), (-.015, 58, 302, 13, .150, 16)):
        for i in range(n):
            a = lerp(a0, a1, i / (n - 1))
            g = math.radians(a)
            p = near(math.sin(g) * .13, y, math.cos(g) * .13 - .02, -.012)
            h.add(nw.feather(l, .072, nw.SHORT, .012), nw.plume(l, INK, "6474BC", SHEEN), nw.hang(p, a, up_))
    # A silver gorget, the seal of the helmet under the mask.
    h.add(vm.band(-.146, -.112, .108, .112, 2, .020, 22, 0, .002), SILVER + "m")


def crown(s):
    c = s.on("_crown")
    c.add(turned([(.126, -.022), (.137, -.022), (.141, .000), (.139, .026), (.128, .026), (.126, -.022)], 28), SILVER + "m")
    for y in (-.020, .024):
        c.add(vm.torus(.139, .0065, 28, 5), DULL + "mn", tr(0, y, 0))
    n = 9
    for i in range(n):
        a = 360 / n * i
        front = .5 + .5 * math.cos(math.radians(a))
        l = lerp(.090, .175, front ** 1.5)
        # Spires shaped like standing quills, cut down the middle.
        out = [(-.022, 0), (.022, 0), (.030, l * .38), (.017, l * .76), (0, l), (-.017, l * .76), (-.030, l * .38)]
        f = rot(y=a) @ tr(0, .018, .134) @ rot(x=13)
        c.add(k.shard([(x, y, -.006) for x, y in out] + [(0, l * .10, .010), (0, l * .74, .009)], 0), SILVER + "m", f, flat=True)
        c.add(turned([(0, -.020), (.011, 0), (0, .026)], 6), MOON, f @ tr(0, l * .36, .013) @ vm.scl(1, 1, .6), flat=True)
        if i % 3 == 0:
            c.add(vm.ellipsoid(.011, .011, .011, 8, 5), MOON, f @ tr(0, l + .008, 0))
        a += 180 / n
        c.add(turned([(0, -.015), (.015, 0), (0, .015)], 4), "7F98E0m", rot(y=a) @ tr(0, .002, .141) @ vm.scl(1, 1, .5), flat=True)


# ------------------------------------------------------------------ the mantle

def follows(b, pivot, arms):
    """A mantle pivot's feathers swing with it, and their sides with the arms."""
    here = b.mat("torso").inverted() @ b.mat(pivot)
    rule = nw.ringed(b.bone(pivot), arms, .16, .27, .40)
    return lambda co: rule(here @ Vector(co))


def mantle(s):
    b = s.b
    torso = b.bone("torso")
    arms = (b.arm("arm_l", -.28)[0], b.arm("arm_r", -.28)[0])
    pens = {}
    for n in ("_mantle_l", "_mantle_r", "_mantle_b"):
        pens[n] = s.on(n, follows(b, n, arms), like="torso")
    side = lambda a: pens["_mantle_b" if 125 < a < 235 else "_mantle_l" if a < 180 else "_mantle_r"]
    t = s.on("torso", nw.ringed(torso, arms, .16, .27, .40))
    # An underlayer, so nothing shows between the feathers.
    cols = [[Vector((math.sin(g) * lerp(.120, .262, v ** .8), lerp(.735, .575, v ** 1.5), math.cos(g) * lerp(.108, .185, v ** .8) - .004)) for v in (0, .35, .7, 1)] for g in (math.radians(lerp(24, 336, i / 26)) for i in range(27))]
    out, lin = k.shell(cols, .010)
    t.add(vm.merge(out, lin), INK + "n")
    tiers = ((.592, .262, .190, 17, .300, .112, 9, 30, NIGHT, "7E90DA"), (.650, .222, .166, 16, .215, .098, 20, 27, INK, "5E6EB4"), (.700, .168, .136, 13, .150, .086, 34, 24, NIGHT, "93A5E8"))
    for q, (y, rx, rz, n, l, w, flare, gap, low, high) in enumerate(tiers):
        for i in range(n):
            a = lerp(gap, 360 - gap, i / (n - 1))
            g = math.radians(a)
            side(a).add(nw.feather(l, w, nw.POINT if q == 0 else nw.SHORT, -.02), nw.plume(l, low, high, PALE if q != 1 else SHEEN, .25), nw.hang((math.sin(g) * rx, y, math.cos(g) * rz), a, flare, 4 * (-1) ** i))
    # Her team's light, set between the tiers.
    for y, rx, rz, r in ((.664, .240, .180, .0085),):
        cord = [Vector((math.sin(g) * rx, y, math.cos(g) * rz)) for g in (math.radians(lerp(27, 333, i / 40)) for i in range(41))]
        t.add(vm.tube(cord, r, 6), "team")
    # The standing collar: long quills behind her head, silver along the shaft.
    for i in range(13):
        u = i / 12 * 2 - 1
        a = 180 + 112 * u
        g = math.radians(a)
        l = .300 - .110 * abs(u) ** 1.6
        f = tr(math.sin(g) * .118, .705, math.cos(g) * .112 - .004) @ rot(y=a) @ rot(x=180 + 30 + 8 * abs(u)) @ rot(z=0)
        t.add(nw.feather(l, .100, nw.POINT, .03), nw.plume(l, INK, "6576C2", None, .2), f)
        t.add(vm.tube([f @ Vector((0, -l * v, .011 + .03 * v * v)) for v in (.05, .35, .65, .93)], .0045, 4, [.0050, .0045, .0032, .001]), SILVER + "mn")
    # The clasp: a moonstone in silver between two small wings.
    f = tr(0, .600, .176) @ rot(x=-10)
    t.add(turned([(0, -.024), (.030, -.004), (.018, .016), (0, .020)], 8), MOON, f @ vm.scl(1, 1.5, 1) @ rot(x=90), flat=True)
    t.add(vm.torus(.036, .007, 16, 5), SILVER + "m", f @ vm.scl(1, 1.45, 1) @ rot(x=90))
    for side in (-1, 1):
        for i in range(4):
            l = .135 - .018 * i
            t.add(vm.moved(nw.feather(l, .032, nw.SHORT, -.02), vm.scl(side, 1, 1)), SILVER + "m", f @ tr(.032 * side, .022 - .018 * i, -.004) @ rot(y=22 * side) @ rot(z=(112 - 17 * i) * side))


# ------------------------------------------------------------------ the wings

def wing(s, name, side):
    """A great wing folded down behind her, in its joint's space."""
    pen = s.on(name)
    flip = vm.scl(side, 1, 1)
    wrist, root = Vector((.165, .115, -.035)), Vector((-.045, .035, -.010))

    def lay(p, l, w, tilt, fan, yaw, paint, lean=.03):
        pen.add(vm.moved(nw.feather(l, w, nw.POINT if l > .4 else nw.SHORT, .045 * l, lean=-lean), flip @ tr(*p) @ rot(y=180 - yaw) @ rot(x=-tilt) @ rot(z=-fan) @ vm.scl(-1, 1, 1)), painted(paint, flip @ tr(*p) @ rot(y=180 - yaw) @ rot(x=-tilt) @ rot(z=-fan) @ vm.scl(-1, 1, 1)))
    for i in range(7):
        t = i / 6
        l = lerp(1.12, .72, t)
        lay(wrist.lerp(root, t) + Vector((0, -.02, .012 - .008 * i)), l, .135, lerp(9, 12, t), lerp(9, -7, t), lerp(40, 14, t), nw.plume(l, INK, "7084D4", PALE, .45))
    for r, (n, l, z, low, high, w) in enumerate(((6, .52, -.050, INK, "6677C4", .125), (5, .32, -.066, NIGHT, "8FA2EA", .115), (4, .19, -.078, NIGHT, "B2C1F6", .100))):
        for i in range(n):
            t = i / (n - 1)
            m = l * lerp(1, .85, t)
            lay(wrist.lerp(root, t) + Vector((0, .006, z + .020 - .006 * i)), m, w, 11, lerp(10, -6, t), lerp(40, 14, t), nw.plume(m, low, high, SHEEN, .1))
    # The arm of the wing: small feathers over a silver spar with her team's light.
    spar = [root + Vector((0, .010, 0)), root.lerp(wrist, .5) + Vector((0, .032, -.006)), wrist + Vector((.012, .012, 0))]
    pen.add(vm.moved(vm.tube(spar, .026, 8, [.024, .030, .026]), flip), NIGHT)
    pen.add(vm.moved(vm.tube([p + Vector((-.004, .026, -.010)) for p in spar], .011, 6), flip), "team")
    pen.add(vm.moved(vm.tube([wrist, wrist + Vector((.030, .040, .008)), wrist + Vector((.034, .086, .026))], .014, 7, [.018, .013, .001]), flip), SILVER + "m")
    # A line of light down the outer edge, so the cloak reads from behind.
    edge = [flip @ (tr(*(wrist + Vector((0, -.02, -.056)))) @ rot(y=140) @ rot(x=-10) @ rot(z=-9) @ Vector((0, -.50 * v, .010 + .012 * v))) for v in (.55, .75, .95, 1.12)]
    pen.add(vm.tube(edge, .008, 5, [.004, .009, .009, .003]), "team")


def painted(paint, m):
    """A paint given in a piece's own space, for a mesh already moved by `m`."""
    back = m.inverted()
    return lambda co: paint(back @ Vector(co))


def train(s):
    t = s.on("_train")
    for i, (a, l) in enumerate(((-34, .46), (34, .46), (-22, .60), (22, .60), (-11, .70), (11, .70), (0, .78))):
        t.add(nw.feather(l, .120, nw.POINT, -.05), nw.plume(l, INK, "7084D4", PALE, .35), tr(.0024 * a, 0, -.012 - .007 * i) @ rot(y=180) @ rot(x=-15 + abs(a) * .1) @ rot(z=a))
    # Shorter feathers round her hips, over the belt pouches.
    h = s.on("hips")
    for q, (y, l, high, off) in enumerate(((-.030, .30, "5E6EB4", 0), (.000, .20, "8396E0", 9))):
        for i in range(8 - q):
            a = 58 + off + 18 * i
            for sg in (1, -1):
                g = math.radians(a * sg)
                h.add(nw.feather(l, .088, nw.SHORT, -.02), nw.plume(l, INK, high, SHEEN, .2), nw.hang((math.sin(g) * .196, y, math.cos(g) * .140), a * sg, 13 + 5 * q))


# ------------------------------------------------------------------ the birdcage

def cage(s):
    upper, fore = s.b.arm("arm_l", -.28)
    c = s.on("_cage")
    # Her fist round the ring.
    c.add(k.fist(-1, .012), "3A4266", s.b.mat("_cage").inverted() @ s.b.mat("hand_l"))
    c.add(vm.tube([(0, -.128, 0), (0, -.112, .034), (0, -.066, .058), (0, -.014, .050), (0, .000, .020), (0, .000, -.020), (0, -.014, -.050), (0, -.066, -.058), (0, -.112, -.034), (0, -.128, 0)], .0075, 6), SILVER + "m")
    r, top, low = .094, -.205, -.385
    c.add(turned([(0, low - .022), (r * .70, low - .022), (r + .016, low - .010), (r + .016, low + .006), (r, low + .014), (0, low + .014)], 20), SILVER + "m")
    c.add(turned([(.006, low - .060), (.017, low - .046), (.008, low - .030), (.026, low - .020)], 10), DULL + "m")
    for y in (top, (top + low) / 2 - .012):
        c.add(vm.torus(r, .0055, 24, 5), SILVER + "mn", tr(0, y, 0))
    for i in range(12):
        a = 2 * math.pi * i / 12
        if i in (2, 3, 4):  # the doorway
            pts = [(1, top), (.93, top + .032), (.66, top + .058), (.24, top + .072)]
        else:
            pts = [(1, low), (1.03, low + .09), (1, top), (.93, top + .032), (.66, top + .058), (.24, top + .072)]
        c.add(vm.tube([Vector((math.cos(a) * r * q, y, math.sin(a) * r * q)) for q, y in pts], .0042, 4), SILVER + "mn")
    c.add(turned([(.0, -.142), (.012, -.140), (.030, -.130), (.020, -.120), (.008, -.112), (0, -.110)], 12), SILVER + "m")
    c.add(turned([(.012, -.150), (.034, -.142), (.030, -.128), (.010, -.126)], 12), DULL + "m")
    # The swing.
    for x in (-.030, .030):
        c.add(vm.tube([(x, -.300, 0), (x * .4, -.140, 0)], .0022, 3), SILVER + "mn")
    c.add(vm.tube([(-.036, -.302, 0), (.036, -.302, 0)], .0048, 5), "C8A860mn")
    # The door, hinged at her left, its bars bent to the cage.
    d = s.on("_cage_door")
    hinge = Vector((.050, -.27, .078))
    p = lambda a, y: Vector((math.cos(a) * r * 1.03, y, math.sin(a) * r * 1.03)) - hinge
    a0, a1, y0, y1 = math.radians(57), math.radians(123), -.375, -.215
    d.add(vm.tube([p(a0, y0), p(a0, y1), p(lerp(a0, a1, .5), y1), p(a1, y1), p(a1, y0), p(lerp(a0, a1, .5), y0), p(a0, y0)], .0055, 5), SILVER + "mn")
    for t in (.33, .67):
        d.add(vm.tube([p(lerp(a0, a1, t), y0), p(lerp(a0, a1, t), y1)], .0035, 4), SILVER + "mn")
    d.add(vm.ellipsoid(.009, .009, .009, 6, 4), "C8A860m", tr(*p(a1, (y0 + y1) / 2)))
    spirit(s)


def spirit(s):
    """A raven of light, about as long as a finger."""
    e = s.on("_spirit")
    e.add(vm.ellipsoid(.026, .024, .042, 10, 7), MOON, rot(x=-24))
    e.add(vm.ellipsoid(.018, .018, .020, 8, 6), MOON, tr(0, .030, .032))
    e.add(vm.tube([(0, .030, .046), (0, .026, .064), (0, .018, .072)], .006, 5, [.008, .005, .001]), "7FA8F0g")
    for side in (-1, 1):
        e.add(nw.feather(.072, .036, nw.POINT), "7FA8F0g", tr(.022 * side, .014, .010) @ rot(y=90 * side) @ rot(z=62 * side))
    e.add(nw.feather(.066, .032, nw.POINT), "7FA8F0g", tr(0, -.006, -.028) @ rot(y=180) @ rot(x=-52))


def shells(s):
    """Eight feathers down her front, each with a moonstone for an eye."""
    for i, a in enumerate([-24, 0, 24, -24, 0, 24, -13, 13]):
        n = "_shells[%d]" % i
        p = s.on(n)
        m = rot(y=a)
        for dx, z, l, w, low, high in ((-.022, -.012, .130, .060, INK, "5E6EB4"), (.022, -.012, .130, .060, INK, "5E6EB4"), (0, .000, .165, .078, NIGHT, "8B9DE4")):
            p.add(nw.feather(l, w, nw.SHORT, -.006), nw.plume(l, low, high, PALE, .1), m @ tr(dx, .060, z) @ rot(z=dx * 900) @ rot(x=-3))
        p.add(vm.ellipsoid(.016, .016, .010, 10, 5), cv.EYE, m @ tr(0, .030, .016))
        p.add(vm.torus(.0185, .0050, 12, 4), SILVER + "mn", m @ tr(0, .030, .014) @ rot(x=90))


def build(b):
    s = Skin(b, __file__)
    steel = k.fade("56648C", "C3CEE6", -.09, .05, 1)
    cloth = tuple(k.srgb("20243A"))
    silver = lambda i: i in (147, 154, 155, 156, 159, 167, 174, 175, 176, 179, 192, 196, 197, 198, 211, 215, 216, 217)

    def change(p):
        if p["color"] is None:
            return
        if p["i"] in (147, 167):
            p["color"] = k.fade("20243A", "4A5684", -.90, -.62, 1)
        elif silver(p["i"]):
            p["color"] = steel
        elif p["role"].startswith("rgb:FFFFFF") and ("leg" in p["by"] or "arm" in p["by"]) and len(p["bm"].faces) < 60:
            l = .25
            p["color"] = nw.plume(l, INK, "6474BC", SHEEN, .15)
    s.body(drop=["head", "drone", "wing", "scout", "@_tail"] + list(range(2, 16)) + list(range(20, 33)) + [81, 82, 83, 96, 95, 97, 118, 139, 202] + [92, 94, 93], change=change)
    # A quilted doublet between the feathers: silver seams down the front.
    t = s.on("torso", vm.split(b.bone("torso"), b.bone("hips"), .10, .14))
    for side in (-1, 1):
        for x in (.060, .118):
            t.add(vm.tube([cv.BODY.on(x * side * w, y, .004)[0] for y, w in ((.52, 1), (.40, .95), (.28, .86), (.16, .86), (.06, .95))], .0045, 4), DULL + "mn")
    mask(s)
    crown(s)
    mantle(s)
    wing(s, "_wing_l", 1)
    wing(s, "_wing_r", -1)
    train(s)
    cage(s)
    shells(s)
