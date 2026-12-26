"""Storm Caller (Flagship): Ion.

1 Kite And Key: a yellow oilskin coat and hood, a striped kite on the back with
a tail of bows, a reel of string and an iron key on a cord.
2 Storm Coat: the coat goes the gray of a squall and its hem is weather (cards
in the model script); the kite is burnt to its spars, and they glow.
3 Cloud Giant: near black, with lightning running through the cloth, brass
rods round the hood and a kite made of light. The giant is the script's too.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _silk as si
from skins._desert import slim
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import ion as io
from voyagers import o6kit as k

LOOK = {
    1: dict(coat="F2B632", dark="C98618", light="FFD86E", lining="35407A", suit="35407A", boot="5A3A28", sole="2B1C14", wrap="F4E8CC", glove="8A5A34",
            shell="39444A", ring="C9A24A", trim="FFF1CC", metal="C98F3Am", bolt="FFF6DA", key="8C93A6m"),
    2: dict(coat="747C98", dark="434A66", light="A4ACC4", lining="2A2352", suit="2C3048", boot="23263A", sole="14161F", wrap="8890AA", glove="3A3560",
            shell="23263A", ring="8890AA", trim="C9BCFF", metal="A9B2C8m", bolt="D9C8FFb", key="C9BCFFg"),
    3: dict(coat="2A2150", dark="120E28", light="5A48A0", lining="8E72F0", suit="1A1534", boot="1A1534", sole="0C0A18", wrap="6E5CB8", glove="E9E2FF",
            shell="120E28", ring="E8C06A", trim="E8C06A", metal="E8C06Am", bolt="E6DAFFg", key="FFF3D0g"),
}
KNEE = -.40


def dress(s, c):
    ink, bare = "rgb:FFFFFF+ink", "rgb:FFFFFF"
    col = {q: si.rgb(c[q][:6]) for q in c}
    who = {81: "coat", 82: "dark", 83: "dark", 84: "light", 86: "suit", 91: "glove", 92: "glove", 207: "shell", 209: "ring", 210: "shell", 212: "shell",
           215: "sole", 216: "wrap", 217: "wrap", 218: "wrap", 219: "shell", 221: "shell", 224: "lining", 225: "light", 232: "light", 28: "suit", 29: "suit"}
    for j, q in {0: "suit", 1: "metal", 2: "sole", 3: "sole", 4: "boot", 5: "sole", 8: "wrap", 9: "wrap", 10: "wrap", 11: "wrap", 12: "sole"}.items():
        who[j] = who[j + 14] = q
    for i in range(81, 93):
        if i in who:
            who[i + 18] = who[i]

    def change(p):
        i = p["i"]
        if i == 223:
            lo, hi = si.rgb(c["dark"]), si.rgb(c["coat"])
            p["color"] = lambda co: si.blend(lo, hi, smoothstep(-.16, .12, co[1]))
        elif i in who:
            q = col[who[i]]
            p["role"], p["color"] = (ink if p["role"].endswith("ink") else bare), lambda co: q
    keep = [i for i in who] + [59, 85, 103, 208, 211, 213, 223] + list(range(226, 232))
    s.body(keep=keep, change=change)


def coat(s, c):
    """A long flared raincoat, open down the front: a jacket, a shoulder cape
    and two skirt halves with a joint at the knee."""
    f = s.form
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .14))
    ys = [.70, .64, .54, .42, .30, .20, .13]
    shade = si.fade([c["dark"], c["coat"], c["coat"]], .12, .62)
    for q in (-1, 1):
        inner = [26, 22, 15, 11, 9, 9, 10]
        out, lining = io.BODY.sheet([a * q for a in inner], [181 * q] * 7, ys, .030, .016, 14)
        t.add(out, shade)
        t.add(lining, c["lining"])
        edge = [io.BODY.around(a * q, y, .034)[0] for a, y in zip(inner, ys)]
        t.add(vm.tube(edge, .009, 5), c["trim"])
        for y in (.50, .38, .26):  # clasps
            p, n = io.BODY.around(17 * q, y, .038)
            t.add(vm.cylinder(.015, .013, .012, 8), c["metal"], k.place(p, n) @ rot(x=90))

    def at(q, u, tt, lift=0.0):
        """u 0 front edge .. 1 middle of the back, tt 0 waist .. 1 hem."""
        a = math.radians(lerp(lerp(8, 24, tt), 181, u))
        r = lerp(.215, (.43, .47, .49)[f - 1], tt ** .9)
        r *= 1 + .055 * smoothstep(.1, .9, tt) * math.cos(a * 7 + .5) + lift
        long = (.60, .56, .70)[f - 1] + (.05 * math.cos(a * 7 + .5) if f > 1 else 0) * tt
        if f == 3:  # it hangs longest behind
            long += .10 * smoothstep(.3, 1, u) * tt
        return Vector((q * r * math.sin(a), .15 - long * tt, r * lerp(.78, .92, tt) * math.cos(a)))
    ts = [0, .12, .28, .45, .60, .75, .88, 1.0]
    for q, name in ((1, "l"), (-1, "r")):
        up, lo = s.b.bone("_coat_" + name), s.b.bone("_coat_%s_low" % name)
        pen = s.on("_coat_" + name, vm.split(up, lo, KNEE + .02, .16), like="hips")
        us = [i / 20 for i in range(21)]
        out, lining = k.shell([[at(q, u, v) for v in ts] for u in us], .013)
        pen.add(si.outside(out), si.fade([c["dark"], c["coat"], c["coat"]] if f == 1 else [c["dark"], c["dark"], c["coat"]] if f == 2 else [c["light"], c["coat"], c["dark"]], -.50, .10))
        pen.add(si.inside(lining), c["lining"])
        pen.add(vm.tube([at(q, 0, v, .01) for v in ts], .009, 5), c["trim"])
        pen.add(vm.tube([at(q, u, 1.0) for u in us], .010, 4), c["trim"])
        band = [[at(q, u, v, .014) for v in (.80, .885)] for u in us]
        pen.add(si.outside(k.shell(band, .008)[0]), "team")
        if f == 1:
            for u in (.16, .5):  # deep pockets
                p = at(q, u, .36, .03)
                m = k.place(p, Vector((p.x, .08, p.z)))
                pen.add(vm.moved(k.block(.13, .12, .022, .006), m), c["dark"], flat=True)
                pen.add(vm.moved(k.block(.145, .040, .030, .006), m @ tr(0, .055, .004)), c["coat"], flat=True)
        else:
            rnd = random.Random(3 + f + q)
            for u0 in ((.14, .42, .72) if f == 2 else (.08, .27, .47, .67, .88)):  # lightning down the cloth
                pts, u = [], u0
                for i in range(8):
                    pts.append(at(q, u, .10 + .84 * i / 7, .022))
                    u += (.045 if i % 2 else -.035) * rnd.uniform(.6, 1.4)
                n = [Vector((p.x, 0, p.z)).normalized() for p in pts]
                w = .012 if f == 2 else .018
                pen.add(vm.ribbon(pts, n, w, .007, [w * .3, w, w * 1.2, w, w * .9, w * .7, w * .5, w * .15]), c["bolt"])
                fork = [pts[3], (pts[3] + at(q, min(u0 + .10, .98), .62, .022)) / 2 + Vector((0, .02, 0)), at(q, min(u0 + .10, .98), .70, .022)]
                pen.add(vm.ribbon(fork, [Vector((p.x, 0, p.z)).normalized() for p in fork], w * .7, .006, [w * .7, w * .5, w * .1]), c["bolt"])

    # The shoulder cape.
    t = s.on("torso")
    rings = [(.755, .165, .135), (.70, .255, .185), (.60, .325, .235), (.49, .355, .265)]
    cape = si.Pleats(rings, 11, (.02, .035, .035)[f - 1], (0, 10, 0)[f - 1], .4, (.0, .016, .010)[f - 1])
    a0, a1 = 20, 340
    out, lining = cape.cloth(a0, a1, rows=5, cols=48, thick=.012)
    t.add(out, si.fade([c["coat"], c["coat"], c["light"]] if f < 3 else [c["light"], c["coat"], c["dark"]], .49, .75))
    t.add(lining, c["lining"])
    t.add(cape.cord(1.0, .009, .002, a0, a1, 4), c["trim"])
    if f == 1:
        t.add(cape.cord(.86, .005, .004, a0, a1), c["dark"])
    if f == 3:
        for i in range(12):
            d = 34 + 26.6 * i
            pts = [cape.at(d + (5 if j % 2 else -5), lerp(.15, .96, j / 5), .010) for j in range(6)]
            t.add(vm.ribbon(pts, [Vector((p.x, .3, p.z)).normalized() for p in pts], .014, .007, [.004, .014, .015, .013, .009, .002]), c["bolt"])
    # Wide cuffs.
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        a = s.on(name)
        m = tr(.037 * q, -.36, -.085) @ rot(x=-16)
        a.add(vm.lathe([(.082, .05), (.100, -.02), (.112, -.055), (.104, -.058), (.088, -.02)], 14, False, False), c["light"], m)
        a.add(vm.torus(.110, .008, 14, 4), c["trim"], m @ tr(0, -.056, 0))


def kite(s, c):
    f = s.form
    pen = s.on("_kite")
    m = tr(0, (.13, .11, .04)[f - 1], 0) @ rot(x=8, z=(-24, 20, 0)[f - 1])
    w, up, dn = (.33, .30, .46) if f < 3 else (.34, .30, .46)
    corners = [Vector((0, up, 0)), Vector((w, 0, 0)), Vector((0, -dn, 0)), Vector((-w, 0, 0))]
    cols = {1: ("2F6FC0", "FFF3DA", "2F6FC0", "FFF3DA"), 2: ("3A3560", "565C7C", "3A3560", "2A2352")}.get(f)
    if cols:
        rnd = random.Random(2)
        for i in range(4):
            a, b = corners[i], corners[(i + 1) % 4]
            if f == 1:
                rim = [Vector((0, 0, .022)), a * .97, a.lerp(b, .5) * .93, b * .97]
            else:  # torn and burnt away along the edge
                rim = [Vector((0, 0, .022))] + [a.lerp(b, j / 6) * (rnd.uniform(.55, .74) if j % 2 else .92) for j in range(7)]
            bm = vm.bmesh.new()
            top, back = [bm.verts.new(p + Vector((0, 0, .004))) for p in rim], [bm.verts.new(p - Vector((0, 0, .004))) for p in rim]
            for j in range(1, len(rim) - 1):
                bm.faces.new((top[0], top[j + 1], top[j]))
                bm.faces.new((back[0], back[j], back[j + 1]))
            for j in range(len(rim)):
                j2 = (j + 1) % len(rim)
                bm.faces.new((top[j], top[j2], back[j2], back[j]))
            vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            pen.add(bm, cols[i], m, flat=True)
    spar = {1: "7A4E2C", 2: "D9C8FFg", 3: "E6DAFFg"}[f]
    pen.add(vm.tube([corners[0] * 1.06 + Vector((0, 0, -.02)), Vector((0, 0, .012)), corners[2] * 1.03], .010, 6), spar, m)
    pen.add(vm.tube([corners[1] * 1.04 + Vector((0, 0, -.02)), Vector((0, .0, .012)), corners[3] * 1.04 + Vector((0, 0, -.02))], .010, 6), spar, m)
    if f == 3:
        for i in range(4):
            pen.add(vm.tube([corners[i], corners[(i + 1) % 4]], .008, 5), "E8C06Am", m)
            pen.add(vm.tube([corners[i] * .62, corners[(i + 1) % 4] * .62], .005, 4), spar, m)
            pen.add(vm.ellipsoid(.022, .022, .022, 8, 5), "E8C06Am", m @ tr(*corners[i]))
    else:
        for i in range(4):
            pen.add(vm.tube([corners[i], corners[(i + 1) % 4]], .0045, 4), c["trim"], m)
    if f == 1:
        # A sun sewn on the middle.
        pen.add(vm.cylinder(.055, .055, .012, 14), "F2B632", m @ tr(0, 0, -.006) @ rot(x=90))
        for i in range(8):
            pen.add(si.ray(.055, .014, .010, .002), "F2B632", m @ rot(z=45 * i) @ tr(0, .062, -.004), flat=True)
    # A buckle of team light that holds it to the back.
    s.light("torso", (0, .30, -.205), .16, (0, 0, 0), .05)
    # The tail of bows, one joint after another.
    ends = [(.03, -.20, -.04), (-.03, -.20, -.02), (.02, -.17, -.02)]
    for i, e in enumerate(ends):
        p = s.on("_tail[%d]" % i)
        e = Vector(e)
        p.add(vm.tube([(0, 0, 0), e * .5 + Vector((.012, 0, 0)), e], .006, 4), {1: "FFF3DA", 2: "D9C8FFb", 3: "E6DAFFg"}[f])
        for j, g in enumerate((.30, .82)):
            col = {1: ("F2B632", "2F6FC0"), 2: ("565C7C", "3A3560"), 3: ("E8C06Am", "8E72F0b")}[f][(i + j) % 2]
            for q in (-1, 1):
                wing = [(0, -.012), (.075 * q, -.040), (.066 * q, 0), (.075 * q, .040), (0, .012)]
                if q < 0:
                    wing.reverse()
                p.add(vm.slab(wing, .012, .002, 1), col, tr(*(e * g)) @ rot(y=20, z=10 * (j - .5)), flat=True)


def key(s, c):
    """An old iron key on a cord at the chest."""
    f = s.form
    t = s.on("torso")
    for q in (-1, 1):
        t.add(vm.tube([io.BODY.around(40 * q, .70, .05)[0], io.BODY.around(24 * q, .60, .06)[0], (.012 * q, .505, .205)], .006, 4), "7A4E2C" if f == 1 else c["trim"])
    p, big = s.on("_key"), (1.0, 1.1, 1.35)[f - 1]
    m = vm.scl(big, big, big)
    iron = c["key"]
    p.add(vm.torus(.034, .010, 14, 5), iron, m @ tr(0, -.040, .01) @ rot(x=90))
    p.add(vm.torus(.012, .006, 8, 4), iron, m @ tr(0, -.040, .01) @ rot(x=90))
    p.add(vm.cylinder(.011, .010, .135, 8, .002), iron, m @ tr(0, -.205, .01))
    p.add(vm.cylinder(.018, .018, .018, 8, .003), iron, m @ tr(0, -.092, .01))
    for y, w in ((-.196, .050), (-.168, .036)):
        p.add(k.block(w, .018, .014, .002), iron, m @ tr(w / 2, y, .01), flat=True)


def reel(s, c):
    p = s.on("_reel")
    wood = "8A5A34" if s.form == 1 else c["dark"]
    for x in (-.045, .045):
        p.add(vm.cylinder(.066, .066, .014, 14, .003), wood, tr(x - .007 - .03, -.05, 0) @ rot(z=-90))
    p.add(vm.lathe([(.040, -.038), (.052, -.02), (.054, .0), (.052, .02), (.040, .038)], 14), {1: "FFF3DA", 2: "C9BCFF", 3: "E6DAFFg"}[s.form], tr(-.03, -.05, 0) @ rot(z=90))
    p.add(vm.tube([(-.085, -.05, 0), (-.11, -.05, 0), (-.11, -.05, .045)], .008, 5), c["metal"])


def rods(s, c):
    """Brass lightning rods set round the hood like a crown, a spark ball on each."""
    h = s.on("_rods")
    for i in range(7):
        a = -75 + 25 * i
        ln = .27 - .085 * abs(i - 3) / 3
        m = rot(z=-a) @ tr(0, .185, -.02) @ rot(x=-12)
        h.add(vm.tube([(0, -.02, 0), (0, ln, 0)], .011, 6, [.014, .006]), "E8C06Am", m)
        for y in (.25, .5):
            h.add(vm.torus(.017, .005, 9, 4), "E8C06Am", m @ tr(0, ln * y, 0))
        h.add(vm.ellipsoid(.021, .021, .021, 8, 6), "E6DAFFg", m @ tr(0, ln + .012, 0))
    h.add(vm.tube([Vector((.192 * math.sin(math.radians(-95 + 19 * i)), .190 * math.cos(math.radians(-95 + 19 * i)), -.02)) for i in range(11)], .013, 6), "E8C06Am")


def build(b, form):
    s = Skin(b, __file__, form)
    c = LOOK[form]
    dress(s, c)
    coat(s, c)
    kite(s, c)
    key(s, c)
    reel(s, c)
    if form == 2:  # what is left of the string whips up from the hood
        h = s.on("_rods")
        for x, ln, z in ((-.10, .24, -.08), (.0, .34, -.12), (.10, .27, -.08)):
            h.add(vm.tube(si.smooth([(x, .06, z), (x * 1.3, .06 + ln * .5, z - .03), (x * 1.2 + .03, .06 + ln, z - .02)], 3), .007, 5), "A9B2C8m")
            h.add(vm.ellipsoid(.016, .016, .016, 7, 5), "D9C8FFg", tr(x * 1.2 + .03, .06 + ln, z - .02))
    if form == 3:
        rods(s, c)
    for n in ["_storm[%d]" % i for i in range(8)] + ["_giant", "_giant_l", "_giant_r"]:
        b.keep_part(b.path(n) + "/0")
    slim(b, 24600)
