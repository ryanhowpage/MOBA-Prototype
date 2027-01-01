"""Thunderhead (Deep Space): Rivet.

A storm that took up smithing. A winged silver helmet over a sealed visor, a
beard of storm cloud that ends in scrolls, a wolf-fur mantle over scale mail, a
torn blue cape, and a short-hafted hammer bound in gold whose bolt runes light
with the swing. The sparks on the hammer and in the beard are drawn live
(visuals/skins/rivet_thunderhead.gd).
"""

import math
import random

import bmesh
import vm
from skinkit import Skin, curve, rgb, turned
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers import rivet as smith

SILVER = "D3DAE6m"
STEEL = "98A5BAm"
GOLD = "E3B04Am"
CLOUD = ("6C7EA3", "8798BA", "A9B8D3", "CDD8EA")
FUR = ("7E8798", "A7AFBF", "666E80")
LEATHER = "5A3A26"
NAVY = "1D3B86"
dice = random.Random(3)

BOLT = [(-.012, -.100), (.050, .018), (.012, .018), (.034, .100), (-.030, .100), (-.050, -.012), (-.010, -.012)]


def bolt(size, depth, bevel=.003):
    return vm.slab([(x * size, y * size) for x, y in BOLT], depth, bevel, 1)


def lock(pen, pts, r, color, turn, curl=.042, segs=6):
    """A lock of cloud: along `pts`, then round into a scroll. `turn` 1 or -1 is
    the way it curls."""
    line = curve([Vector(p) for p in pts], 3)
    d = (line[-1] - line[-2]).normalized()
    side = Vector((-d.y, d.x, 0)).normalized() * turn
    c = line[-1] + side * curl
    n = 9
    for i in range(1, n + 1):
        a = math.radians(i * 46)
        q = curl * (1 - .62 * i / n)
        line.append(c - side * q * math.cos(a) + d * q * math.sin(a) + Vector((0, 0, .012 * i / n)))
    m = len(line) - 1
    radii = [r * (.55 + .45 * smoothstep(0, .25, i / m)) * lerp(1, .50, smoothstep(.45, 1, i / m)) for i in range(m + 1)]
    pen.add(vm.tube(line, r, segs, radii), color)


def tuft(pen, p, out, length, r, color, local=None):
    """One tuft of fur, from p, bending down as it goes out."""
    p, out = Vector(p), Vector(out).normalized()
    pts = [p, p + out * length * .4 + Vector((0, -.05 * length, 0)), p + out * length * .75 + Vector((0, -.35 * length, 0)), p + out * length * .9 + Vector((0, -.85 * length, 0))]
    pen.add(vm.tube(pts, r, 5, [r * .7, r, r * .75, r * .12]), color, local)


# ------------------------------------------------------------------ the head

def helmet(s):
    pen = s.on("head")
    squash = vm.scl(1, 1, 1.08)
    bowl = [(.160, .040), (.186, .040), (.186, .095), (.172, .150), (.136, .205), (.082, .248), (.030, .272), (0, .280)]
    pen.add(turned(bowl, 24), SILVER, squash)
    pen.add(turned([(.180, .030), (.196, .030), (.199, .054), (.196, .078), (.180, .078)], 24), GOLD, squash)
    pen.add(vm.torus(.190, .0075, 24, 5), "team", squash @ tr(0, .094, 0))
    for a in (0, 90, 180, 270):
        rib = [Vector((0, y, r + .004)) for r, y in ((.186, .100), (.172, .150), (.136, .205), (.082, .248), (.026, .276))]
        pen.add(k.sweep(rib, (1, 0, 0), k.chamfered(.030, .014, .004)), GOLD, squash @ rot(y=a), flat=True)
    pen.add(turned([(.034, .268), (.040, .284), (.018, .300), (.022, .318), (0, .345)], 10), GOLD)
    # The nose guard and the cheek plates.
    nose = [(-.030, .050), (-.014, -.040), (-.020, -.078), (0, -.096), (.020, -.078), (.014, -.040), (.030, .050)]
    pen.add(vm.slab(nose, .020, .005, 1), GOLD, tr(0, 0, .206) @ rot(x=-4), flat=True)
    for side in (-1, 1):
        a = sorted((58 * side, 112 * side))
        mid = sorted((64 * side, 108 * side))
        low = sorted((54 * side, 88 * side))
        for bm in smith.HELM.sheet([a[0], mid[0], low[0]], [a[1], mid[1], low[1]], [.045, -.050, -.150], .022, .014, 6):
            pen.add(bm, SILVER)
        p, d = smith.HELM.around(82 * side, -.025, .038)
        pen.add(turned([(0, .012), (.020, .010), (.034, 0), (.036, -.012), (0, -.012)], 10), GOLD, k.place(p, d) @ rot(x=90))
    # Eyes behind the visor.
    for side in (-1, 1):
        p, d = smith.HELM.around(24 * side, -.018, .018)
        pen.add(k.shard([(-.032, .004, 0), (.028, .014, 0), (.030, -.002, 0), (-.016, -.013, 0), (0, 0, .006)], 0), "tint", k.place(p, d) @ vm.scl(side, 1, 1), flat=True, ao=False)


def wings(s):
    for side, node in ((1, "_wing_l"), (-1, "_wing_r")):
        pen = s.on(node, like="head")
        root = tr(.190 * side, .070, -.015) @ rot(z=-16 * side) @ rot(y=-38 * side)
        for row, (count, long, step, z, col) in enumerate(((6, .420, .036, 0, SILVER), (5, .270, .026, .016, STEEL), (3, .150, .018, .030, SILVER))):
            for i in range(count):
                ln = long - step * i
                w = .036 - .002 * i
                feather = [(-.012, 0), (.014, 0), (w, ln * .30), (w * .95, ln * .72), (w * .35, ln), (-w * .55, ln * .80), (-w * .75, ln * .35)]
                lean = -4 - i * (15 + 3 * row)
                pen.add(vm.slab([(x * side, y) for x, y in feather][::side], .012, .004, 1), col,
                        root @ tr(.010 * side, 0, z * 1 - i * .004) @ rot(z=lean * side), flat=True)
        pen.add(turned([(0, .020), (.028, .016), (.044, 0), (.044, -.014), (0, -.014)], 12), GOLD, root @ tr(.012 * side, .004, .040) @ rot(x=90))


def beard(s):
    pen = s.on("_beard", like="head")
    # Under-layer, long.
    for i in range(7):
        t = (i - 3) / 3
        turn = 1 if t > 0 or i == 3 else -1
        x = .115 * t
        end = -.490 + .150 * abs(t)
        lock(pen, [(x * .9, -.105, .150 - .03 * abs(t)), (x * 1.35, -.200, .225 - .05 * abs(t)), (x * 1.5, lerp(-.2, end, .5), .240 - .05 * abs(t)), (x * 1.15, end, .235 - .04 * abs(t))],
             .046, CLOUD[i % 2], turn, .040)
    # Upper layer, shorter and lighter.
    for i in range(6):
        t = (i - 2.5) / 2.5
        turn = 1 if t < 0 else -1
        x = .100 * t
        end = -.350 + .080 * abs(t)
        lock(pen, [(x * .8, -.100, .178 - .03 * abs(t)), (x * 1.2, -.175, .262 - .05 * abs(t)), (x * 1.4, lerp(-.175, end, .6), .278 - .05 * abs(t)), (x * 1.2, end, .272 - .04 * abs(t))],
             .038, CLOUD[1 + i % 2], turn, .034)
    # The mustache: two big rolls of cloud.
    for side in (-1, 1):
        lock(pen, [(.004 * side, -.098, .205), (.060 * side, -.105, .232), (.125 * side, -.150, .215), (.168 * side, -.195, .165)], .034, CLOUD[3], side, .036, 7)


# ------------------------------------------------------------------ the body

def body(s):
    pen = s.on("torso")
    # Scale mail.
    scale = [(-.036, .034), (.036, .034), (.038, -.008), (.022, -.034), (0, -.046), (-.022, -.034), (-.038, -.008)][::-1]
    for j in range(5):
        y = .250 + j * .066
        count = 9
        for i in range(count + j % 2):
            a = (i - (count - 1 + j % 2) / 2) * 14.5
            p, d = smith.BODY.around(a, y, .012)
            pen.add(vm.slab(scale, .012, .003, 1), SILVER if (i + j) % 3 else STEEL, k.place(p, d) @ rot(x=-9), flat=True)
    # The belt's round buckle, with a bolt on it.
    disc = tr(0, .160, .238) @ rot(x=90)
    pen.add(turned([(0, .020), (.050, .020), (.062, .032), (.086, .028), (.092, .008), (.092, -.014), (0, -.014)], 20), GOLD, disc)
    pen.add(turned([(0, .026), (.050, .024), (.050, .012), (0, .012)], 16), NAVY, disc)
    pen.add(bolt(.42, .012), "tint", tr(0, .160, .268), flat=True, ao=False)
    # The mantle: wolf fur round the neck and over the shoulders.
    for row, (n, rx, rz, y, long, r) in enumerate(((20, .235, .185, .705, .165, .036), (18, .190, .150, .745, .135, .034))):
        for i in range(n):
            a = (i + .5 * row) / n * math.tau
            p = Vector((rx * math.sin(a), y, rz * math.cos(a)))
            tuft(pen, p, (math.sin(a), .10, math.cos(a)), long * dice.uniform(.88, 1.14), r, FUR[(i * 2 + row + i // 3) % 3])
    pen.add(vm.moved(vm.torus(.190, .036, 18, 6), vm.scl(1, .8, .82)), FUR[0], tr(0, .752, 0))
    for side in (-1, 1):
        p = Vector((.215 * side, .640, .235))
        pen.add(turned([(0, .026), (.018, .024), (.026, .010), (.046, .014), (.056, 0), (.056, -.012), (0, -.012)], 14), GOLD, k.place(p, Vector((.35 * side, .25, 1))) @ rot(x=90))


def cape(s):
    pen = s.on("_cape", like="torso")

    def at(u, t, off=0.0):
        x = u * lerp(.300, .610, math.sqrt(t))
        z = .150 + .125 * smoothstep(0, .18, t) + .20 * t * t + .030 * math.cos(u * 11) * smoothstep(.2, 1, t) + off
        tear = (.070 * abs(((u * 4.5 + .25) % 1) * 2 - 1) + .040 * abs(((u * 11) % 1) * 2 - 1)) * smoothstep(.80, 1, t)
        return Vector((x, .745 - 1.42 * max(0, t - .03) - .05 * u * u * (1 - t) + tear, -z))
    ts = [0, .03, .07, .14, .24, .34, .44, .54, .64, .74, .82, .90, 1]
    us = [i / 13 - 1 for i in range(27)]
    out, back = k.shell([[at(u, t) for t in ts] for u in us], .014)
    top, low = rgb(NAVY), rgb("3E7BD0")

    def paint(co):
        t = smoothstep(-.05, -.66, co.y)
        return tuple(lerp(a, c, t * .85) for a, c in zip(top, low))
    pen.add(out, paint)
    if sum(f.normal.z for f in back.faces) < 0:  # the flat first row can fool shell()
        bmesh.ops.reverse_faces(back, faces=back.faces)
    pen.add(back, "2C5CB8n")
    band = [[at(u, t, .024) for t in (.745, .772)] for u in [i / 13 for i in range(-10, 11)]]
    pen.add(vm.merge(*k.shell(band, .012)), "team")
    # The storm's mark: a bolt out of two scrolls of cloud.
    face = tr(0, .270, -.345) @ rot(y=180) @ rot(x=-6)
    pen.add(bolt(1.75, .016, .004), GOLD, face @ tr(0, -.110, -.022), flat=True)
    flat = s.on("_cape", like="torso")
    for side in (-1, 1):
        for x0, y0, x1, y1, r, c, ln in ((.020, .080, .150, .120, .020, CLOUD[3], .042), (.030, .030, .200, .040, .018, CLOUD[2], .036)):
            class Flat:
                @staticmethod
                def add(bm, color):
                    flat.add(vm.moved(bm, vm.scl(1, 1, .5)), color, face)
            lock(Flat, [(x0 * side, y0, 0), ((x0 + x1) / 2 * side, y0 + .012, 0), (x1 * side, y1, 0)], r, c, side, ln, 5)


def limbs(s):
    for name in ("leg_l", "leg_r"):
        pen = s.on(name)
        for i in range(11):
            a = i / 11 * math.tau
            tuft(pen, (.092 * math.sin(a), -.580, .100 * math.cos(a)), (math.sin(a), .1, math.cos(a)), .090 * dice.uniform(.9, 1.15), .030, FUR[i % 3])
        for y, lean in ((-.668, 12), (-.668, -12), (-.735, 12), (-.735, -12)):
            pen.add(vm.moved(vm.band(-.012, .012, .117, .123, 2.2, .014, 16), tr(0, y, .004) @ rot(z=lean)), "8A5C3A")
    for name, front, hand in (("arm_l", 1, 1), ("arm_r", -1, -1)):
        pen = s.on(name)
        pen.add(k.sweep([(0, y, 0) for y in (-.368, -.396)], (1, 0, 0), k.chamfered(.276, .268, .072)), GOLD, flat=True)
        pen.add(bolt(.80, .016), "tint", tr(.133 * hand, -.440, 0) @ rot(y=90), flat=True, ao=False)
        for z in (-.085, .085):
            pen.add(bolt(.42, .014), "tint", tr(0, -.325, 0) @ rot(y=0) @ tr(z * .6, 0, .122 * front), flat=True, ao=False)


# ------------------------------------------------------------------ the hammer

def hammer(s):
    pen = s.on("_driver")
    y = -.500
    block = lambda xs, sizes: k.sweep([(x, y, 0) for x in xs], (0, 1, 0), [k.chamfered(w, w, w * c) for w, c in sizes])
    pen.add(block((-.262, -.246, -.150, -.138, .138, .150, .246, .262),
                  ((.255, .2), (.292, .16), (.292, .16), (.262, .16), (.262, .16), (.292, .16), (.292, .16), (.255, .2))), SILVER, flat=True)
    for side in (-1, 1):
        pen.add(block(sorted((.168 * side, .218 * side)), ((.312, .16), (.312, .16))), GOLD, flat=True)
        pen.add(block(sorted((.108 * side, .126 * side)), ((.278, .16), (.278, .16))), GOLD, flat=True)
        # The striking faces: a raised gold ring round a boss.
        end = tr(.262 * side, y, 0) @ rot(z=-90 * side)
        pen.add(vm.torus(.080, .011, 12, 5), GOLD, end)
        pen.add(turned([(0, .022), (.026, .018), (.040, 0), (0, 0)], 8), GOLD, end)
        # The runes: a bolt in a diamond, on both flanks.
        flank = tr(0, y, .131 * side) @ rot(y=0 if side > 0 else 180)
        pen.add(k.plate([(-.096, 0), (0, -.118), (.096, 0), (0, .118)], .016, .004), STEEL, flank, flat=True)
        pen.add(bolt(.92, .030), "var:_piston_mat", flank, flat=True, ao=False)
        for a in (-1, 1):
            for v in (-1, 1):
                pen.add(vm.slab([(.052 * a * v * -1 + q * a, w * v) for q, w in ((.050, .096), (.128, .096), (.128, .040))][:: a * v], .012, .002, 1), GOLD, flank, flat=True)
    # Top and bottom plates, and the socket.
    pen.add(k.block(.190, .020, .190, .008), GOLD, tr(0, y - .131, 0), flat=True)
    pen.add(bolt(.80, .016), "var:_piston_mat", tr(0, y - .140, 0) @ rot(x=90), flat=True, ao=False)
    pen.add(turned([(.030, -.250), (.044, -.262), (.044, -.290), (.060, -.305), (.066, -.345), (.082, -.370), (.030, -.372)][::-1], 12), GOLD)
    # The pommel and its leather loop.
    pen.add(turned([(.030, .205), (.040, .212), (.044, .232), (.034, .246), (.040, .262), (.032, .288), (.012, .300), (0, .302)], 12), GOLD)
    loop = [(0, .270, .026), (.050, .300, .030), (.072, .360, .020), (.050, .418, 0), (0, .436, -.010), (-.050, .418, -.006), (-.072, .360, .006), (-.050, .300, .022), (0, .270, .026)]
    pen.add(k.sweep(curve([Vector(p) for p in loop], 2), (0, 0, 1), k.chamfered(.026, .010, .002)), LEATHER, flat=True)


def build(b):
    s = Skin(b, __file__)
    # Off: the apron's bib, braces, tools and tanks, the hard hat, the breather
    # pipes, the gauntlets' machinery and the whole rivet driver but its grip.
    off = [2, 3, 4, 5] + list(range(8, 27)) + list(range(29, 51)) + [56, 58, 64, 66]
    off += list(range(73, 88)) + list(range(97, 108)) + [127, 128] + list(range(129, 159)) + list(range(161, 184))
    gold, navy, dark, sky, hide = rgb("E3B04A"), rgb("3763BE"), rgb("26324E"), rgb("182338"), rgb("5A3A26")

    def change(p):
        i = p["i"]
        if i in (7, 71, 72, 95, 96):
            p["color"] = lambda co: gold
        elif i == 6:
            p["color"] = lambda co: navy
        elif i in (69, 93):
            p["color"] = lambda co: dark
        elif i == 119:
            p["color"] = lambda co: sky
        elif i in (27, 159):
            p["color"] = lambda co: hide
    s.body(drop=off, change=change)
    helmet(s)
    wings(s)
    beard(s)
    body(s)
    cape(s)
    limbs(s)
    hammer(s)
