"""Dinner Bell (Dock): Knell, who wants to see clean hands.

A checked apron over a cream robe, a quilted oven cloth for a hood, a long
wooden ladle with a steel dinner triangle and a brass hand bell in it, spoons
and whisks at the belt and a covered pie on the shoulder.
"""

import math

import vm
from skinkit import Skin
from skins import _night as night
from skins import _ringer as ringer
from skins import _sea_life as sea
from skins._court import slim
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import knell as own
from voyagers import o6kit as k

CREAM, LINEN, BUTTER, HONEY, CRUST, CRUST_DK, STEEL, BRASS = "F6EBD2", "FFF9EC", "F2CE72", "DE8F2C", "E2A24E", "A8662A", "D6DCE2mn", "DDA63Em"
WOOD, WOOD_DK = "B98046", "7A4A24"


def apron(s):
    p = s.on("_panel")

    def at(u, v, lift=0.0):
        x = u * 2 - 1
        w = lerp(.150, .205, v)
        z = .008 + (.150 + .02 * v) * v ** .92 - .075 * x * x * (1 - .25 * v) + lift
        return Vector((x * w, .010 - .86 * v + .030 * abs(x) ** 3 * smoothstep(.8, 1, v), z + .008 * math.sin(x * 7 + 1) * v))
    bm, paint = ringer.checks(at, 9, 19, LINEN, HONEY)
    p.add(bm, paint)
    _, lin = k.shell([[at(i / 8, j / 10) for j in range(11)] for i in range(9)], .008)
    p.add(lin, BUTTER + "n")
    # A white frill along the bottom and the sides, and a pocket with a spoon in it.
    rim = [at(0, j / 10, .003) for j in range(11)] + [at(i / 14, 1, .003) for i in range(1, 14)] + [at(1, 1 - j / 10, .003) for j in range(11)]
    p.add(vm.tube(rim, .013, 6, [.013 * (1 + .30 * (i % 2)) for i in range(len(rim))]), LINEN)
    g = [[at(.28 + .44 * i / 6, .30 + .19 * j / 4, .012 + .010 * math.sin(math.pi * i / 6)) for j in range(5)] for i in range(7)]
    p.add(k.shell(g, .008)[0], BUTTER)
    p.add(vm.tube([g[i][0] + Vector((0, 0, .003)) for i in range(7)], .007, 5), LINEN + "n")
    spoon(p, at(.42, .30, .018), .13, "D9A262n", up=True)
    whisk(p, at(.60, .30, .018), .13, up=True)
    # The bib over the bellows of the robe, tucked under the mantle.
    t = s.on("torso")
    bib = lambda u, v: own.BODY.around(lerp(-42, 42, u), lerp(.40, .155, v), .014)[0]
    bm, paint = ringer.checks(bib, 7, 5, LINEN, HONEY)
    t.add(bm, paint)
    for q in (0, 1):
        t.add(vm.tube([bib(q, j / 6) for j in range(7)], .009, 5), LINEN)
    # A big bow at the back of the belt.
    c = Vector((0, .105, -.185))
    for q in (-1, 1):
        t.add(vm.moved(vm.ellipsoid(.070, .040, .020, 12, 8), tr(.066 * q, .012, 0) @ rot(z=14 * q)), LINEN, tr(*c))
        g = [[Vector((q * (.018 + .055 * v) + u * .022, -.20 * v, -.012 - .040 * v)) for v in [j / 5 for j in range(6)]] for u in (-1, 0, 1)]
        o, l = k.shell(g, .007)
        t.add(o, LINEN, tr(*c))
        t.add(l, BUTTER + "n", tr(*c))
    t.add(vm.ellipsoid(.024, .026, .022, 10, 7), LINEN, tr(*c))


def spoon(pen, at, ln, color, up=False):
    q = 1 if up else -1
    at = Vector(at)
    pen.add(vm.tube([at - Vector((0, q * .03, 0)), at + Vector((0, q * ln * .62, 0)), at + Vector((0, q * ln * .72, 0))], .0065, 6), color)
    pen.add(vm.ellipsoid(.024, .034, .010, 12, 8), color, tr(*(at + Vector((0, q * ln * .92, 0)))))


def whisk(pen, at, ln, up=False):
    q = 1 if up else -1
    at = Vector(at)
    pen.add(vm.tube([at - Vector((0, q * .03, 0)), at + Vector((0, q * ln * .45, 0))], 0.0095, 6), "A8683An")
    for i in range(4):
        a = math.pi * i / 4
        d = Vector((math.cos(a), 0, math.sin(a)))
        loop = [at + Vector((0, q * ln * (.45 + .30 * (1 - math.cos(x))), 0)) + d * .030 * math.sin(x) for x in [math.tau * j / 12 for j in range(13)]]
        pen.add(vm.tube(loop, .0036, 4), STEEL)


def belt(s):
    for name, q in (("_cords_l", 1), ("_cords_r", -1)):
        pen, c = s.on(name), Vector((.16 * q, .10, .15))
        for i, deg in enumerate((62, 86, 112)):
            p = own.BODY.around(deg * q, .055, .078)[0] - c
            pen.add(vm.tube([p + Vector((0, .02, 0)), p + Vector((0, -.045, 0))], .0045, 4), "E8D8B8n")
            hang = p + Vector((math.sin(math.radians(deg * q)) * .012, -.060, .006))
            if (i + (q < 0)) % 2:
                whisk(pen, hang, .27)
            else:
                spoon(pen, hang, .27, "D9A262n" if i else STEEL)


def ladle(s):
    pen = s.on("_staff")
    line = [(-1.16, 0, .020), (-.80, .003, .023), (-.40, -.003, .023), (0, 0, .0215), (.40, .004, .022), (.80, -.002, .022), (1.05, -.012, .022), (1.22, -.012, .0215),
            (1.33, .022, .021), (1.395, .090, .0205), (1.415, .175, .020), (1.385, .262, .0185), (1.320, .320, .017), (1.262, .342, .0155)]
    pen.add(vm.tube([(0, y, z) for y, z, _ in line], .02, 10, [r for _, _, r in line]), lambda co: sea.blend(sea.rgb(WOOD_DK), sea.rgb(WOOD), .65 + .35 * math.sin(co[1] * 21 + 2 * math.sin(co[1] * 8))))
    pen.add(vm.lathe([(.0, -1.200), (.022, -1.198), (.032, -1.170), (.030, -1.115), (.0, -1.110)], 12), WOOD_DK)
    for y in (-.16, .16):
        pen.add(vm.torus(.0265, .0075, 14, 5), HONEY, tr(0, y, 0))
    # The bowl of the ladle, on top of the bend.
    bowl = [(.012, -.078), (.060, -.066), (.098, -.030), (.114, .022), (.112, .036), (.102, .034), (.088, -.010), (.050, -.046), (.0, -.056)]
    pen.add(vm.lathe(bowl, 24), WOOD, tr(0, 1.490, .055) @ rot(x=14))
    pen.add(vm.lathe([(.0, .012), (.098, .010), (.100, .004)], 22), "F5C45An", tr(0, 1.490, .055) @ rot(x=14))
    pen.add(vm.tube([(0, 1.33, .010), (0, 1.40, .020), (0, 1.43, .045)], .020, 8), WOOD)
    pen.add(vm.torus(.0205, .0062, 12, 5), STEEL, tr(0, 1.245, .345) @ rot(z=90))
    # The dinner triangle, one corner open, and the hand bell that hangs in it.
    b, c = s.on("_bell"), s.on("_clapper")
    b.add(vm.tube([(0, .012, 0), (0, -.045, 0)], .006, 5), "E8D8B8n")
    tri = [(.012, -.040), (.090, -.180), (.196, -.385), (.200, -.420), (.170, -.432), (.0, -.432), (-.170, -.432), (-.200, -.420), (-.196, -.385), (-.120, -.240), (-.070, -.150)]
    pts = sea.smooth([Vector((x, y, 0)) for x, y in tri], 3)
    b.add(vm.tube(pts, .0165, 8), "D7DDE2m")
    b.add(vm.torus(.118, .0070, 24, 5), "var:_ring_mat", tr(0, -.300, 0) @ rot(x=90), ao=False)
    z = .40
    c.add(vm.tube([(0, .085, 0), (0, .0, 0)], .0045, 4), "E8D8B8n")
    c.add(vm.tube([(0, .012, 0), (0, -.030, 0), (0, -.075, 0)], .015, 8, [.012, .016, .011]), WOOD_DK)
    c.add(vm.lathe([(r * z * 1.05, y * z * .95 - .070) for r, y in own.BELL], 22, cap1=False), BRASS)
    c.add(vm.lathe([(.078, -.245), (.050, -.170), (.0, -.110)], 16, cap0=False), "6A4418n")
    c.add(vm.ellipsoid(.017, .017, .017, 8, 6), STEEL, tr(0, -.248, 0))


def hood(s):
    """Stripes and quilting on the oven cloth, and the loop it hangs by."""
    h = s.on("head")
    n = 30
    ang = [2 * math.pi * q / n - math.pi / 2 for q in range(n)]
    for i, col in ((1, HONEY), (2, BUTTER)):
        h.add(k.sweep([Vector(own.hood_pt(i, a, .004)) for a in ang], (0, 0, 1), [(-.013, -.003), (.013, -.003), (.013, .004), (-.013, .004)], close=True), col + "n")
    for q in range(2, n, 4):
        h.add(vm.tube([Vector(own.hood_pt(i, ang[q], .002)) for i in range(2, 7)], .0035, 4), "D9C79En")
    top = Vector(own.hood_pt(5, math.pi / 2, .0))
    h.add(vm.moved(vm.torus(.034, .009, 16, 6), rot(z=90)), HONEY, tr(*(top + Vector((0, .026, -.012)))))


def pie(s):
    q = s.on("_lantern")
    q.add(vm.lathe([(.0, .0), (.078, .0), (.112, .046), (.120, .050), (.118, .056), (.106, .054), (.0, .040)], 26), "D8DEE4m")
    q.add(vm.lathe([(.100, .050), (.090, .078), (.055, .096), (.0, .102)], 24, cap0=False), "B8481En")
    top = lambda x, z: .056 + .050 * max(1 - (x * x + z * z) / .0115, 0) ** .6
    for i in range(5):
        x = -.072 + .036 * i
        ln = math.sqrt(max(.103 ** 2 - x * x, 0))
        for turn in (0, 90):
            pts = [Vector((x, top(x, z) + .006 + .003 * (1 if (i + j) % 2 == (turn > 0) else -1), z)) for j, z in enumerate([-ln + 2 * ln * j / 6 for j in range(7)])]
            q.add(vm.ribbon(pts, [(0, 1, 0)] * 7, .018, .007), CRUST, rot(y=turn))
    crust = [Vector((math.sin(math.tau * i / 28) * .108, .060, math.cos(math.tau * i / 28) * .108)) for i in range(29)]
    q.add(vm.tube(crust, .012, 6, [.0125 if i % 2 else .0165 for i in range(29)]), CRUST_DK)
    # The cloth that covers its back half.
    def at(u, v):
        x, z = lerp(-.128, .128, u), lerp(.020, -.135, v)
        r = math.sqrt(x * x + z * z)
        return Vector((x, (top(x, z) if r < .1 else .056) + .022 - .065 * smoothstep(.100, .150, r), z))
    bm, paint = vm.bmesh.new(), sea.Paint()
    n, a, c = 8, sea.rgb(LINEN), sea.rgb(BUTTER)
    for i in range(n):
        for j in range(5):
            w = sea.blend(a, c, (i % 2 + j % 2) * .5)
            bm.faces.new([paint.vert(bm, at(x / n, y / 5), w) for x, y in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))])
    bm.normal_update()
    if sum(f.normal.y for f in bm.faces) < 0:
        vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)
    q.add(bm, paint)
    q.add(vm.tube([at(i / 10, 0) for i in range(11)], .006, 5), LINEN)


def build(b):
    s = Skin(b, __file__)
    drop = list(range(19, 76)) + [15, 16, 17, 104] + list(range(117, 127)) + list(range(129, 165))
    change = night.repaint(s, {"B5763A": BRASS, "7C4C26": "8A5A26m", "CFA653": "F0BC58m", "E4DBC2": LINEN, "B9AC8C": "D9C79E", "F1EBDB": LINEN, "6B4A30": HONEY, "3E2A1B": "6A4426", "4B4A45": WOOD_DK,
                               "3F4A32": "E99A34", "1C1A16": "3A2818", "F0E6CC": LINEN, "36402B": "C9A862"},
                           {"hull": ringer.by_height("E9D9B4", CREAM, -.9, -.3), "paint2": ringer.by_height("E3B650", BUTTER, .36, .64)})
    s.body(drop=drop, change=change)
    apron(s)
    belt(s)
    ladle(s)
    hood(s)
    pie(s)
    slim(b, .88, 220, skip=("team", "var"))
