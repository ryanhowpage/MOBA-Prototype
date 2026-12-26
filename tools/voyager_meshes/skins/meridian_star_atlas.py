"""Star Atlas (Deep Space): Meridian.

A maker of maps in a long night-blue coat sewn with gold constellations (each
on its own pivot, _lines, so one can go out at a time), a wide hat with a quill
in the band, and a globe on the staff where the old lamp cage was. Three small
planets ride the hoop round the waist (_grid).
"""

import math

import vm
from skinkit import Skin, turned
from skins import _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import meridian as me, o6kit as k

GOLD, GOLD_N, OLD = "EDBB4Em", "EDBB4Emn", "A87A2Em"
NIGHT, BLUE = "17246E", "3450C4"
PAPER, LINING, INK = "F5E6BE", "D9B25C", "3A2C5A"


def coat(s):
    B = me.BODY
    pen = s.on("torso")
    ys = [.750, .700, .600, .500, .400, .300, .200, .100]
    for d in (-1, 1):
        inner = [26, 19, 13, 9, 7, 6, 6, 7]
        out, lining = B.sheet([d * a for a in inner], [d * 179.5] * 8, ys, .016, .020, 14)
        pen.add(out, sky.fade("22348E", BLUE, .1, .7))
        pen.add(vm.tube([B.around(d * a, y, .028)[0] for a, y in zip(inner, ys)], .0125, 5), GOLD)
        # Wide lapels in parchment, and three buttons.
        lap, _ = B.sheet([d * a for a in (27, 21, 15, 10)], [d * a for a in (46, 50, 36, 12)], [.748, .690, .560, .430], .030, .014, 5)
        pen.add(lap, PAPER)
        for y in (.36, .28, .20):
            p, n = B.around(d * 16, y, .038)
            pen.add(vm.ellipsoid(.015, .015, .010, 8, 5), GOLD_N, k.place(p, n))
    # The collar stands behind the neck.
    grid = []
    for i in range(17):
        a = math.radians(lerp(38, 322, i / 16))
        up = .085 * (.55 + .45 * -math.cos(a))
        grid.append([Vector((math.sin(a) * lerp(.150, .188, t), .735 + up * t, math.cos(a) * lerp(.118, .152, t) - .004)) for t in (0, .5, 1)])
    a, c = k.shell(grid, .013)
    pen.add(a, BLUE)
    pen.add(c, LINING)
    pen.add(vm.tube([g[-1] for g in grid], .0085, 5), GOLD)
    p, n = B.around(0, .655, .034)
    pen.add(vm.cylinder(.040, .040, .018, 18, .004), GOLD, k.place(p, n) @ rot(x=90))
    pen.add(vm.cylinder(.026, .026, .012, 14, .003), "team", k.place(p + n * .012, n) @ rot(x=90))
    # Belt.
    pen = s.on("hips")
    pen.add(vm.band(.095, .150, .236, .182, 2.4, .018, 30), "7A4E2A")
    pen.add(vm.band(.112, .132, .242, .188, 2.4, .012, 30), "team")
    pen.add(k.plate(k.chamfered(.095, .070, .014), .020, .004), GOLD, tr(0, .122, .198), flat=True)

    # The two front tails and the long back, each with its constellations.
    stars = {
        "_coat_l": ([(.20, .14), (.45, .24), (.25, .40), (.55, .52), (.35, .68), (.66, .76)], [(0, 1), (1, 2), (2, 3), (3, 4), (3, 5)]),
        "_coat_r": ([(.24, .16), (.52, .13), (.40, .33), (.20, .47), (.42, .60), (.70, .54), (.62, .76)], [(0, 1), (1, 2), (0, 2), (2, 3), (3, 4), (4, 5), (4, 6)]),
    }
    for d, node, line in ((1, "_coat_l", 0), (-1, "_coat_r", 1)):
        pen = s.on(node, like="hips")
        at = sky.hang(d * 8, d * 104, .130, -.74, (.232, .178), (.350, .330), 3, .016, None, .9)
        sky.cloth(pen, at, 11, 7, sky.fade(NIGHT, BLUE, -.72, .10), LINING, GOLD, bead=.010, sides=True)
        pen.add(sky.strip(at, .04, .96, .885, .918, 14), "team")
        sky.constellation(s.on("_lines[%d]" % line, like="hips"), at, *stars[node], size=.025)
    pen = s.on("_coat_b", like="torso")
    at = sky.hang(98, 262, .700, -.76, (.268, .196), (.375, .370), 5, .020, None, 1.15)
    sky.cloth(pen, at, 18, 9, sky.fade(NIGHT, BLUE, -.72, .60), LINING, GOLD, bead=.010, sides=True)
    pen.add(sky.strip(at, .03, .97, .925, .948, 24), "team")
    back = (
        ([(.28, .08), (.42, .13), (.55, .09), (.70, .14), (.58, .22), (.44, .25)], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 1)]),
        ([(.22, .36), (.36, .32), (.50, .38), (.64, .34), (.78, .40), (.50, .50), (.36, .53)], [(0, 1), (1, 2), (2, 3), (3, 4), (2, 5), (5, 6)]),
        ([(.18, .66), (.32, .62), (.44, .70), (.58, .64), (.72, .70), (.84, .65), (.58, .80), (.38, .82)], [(0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (3, 6), (2, 7)]),
    )
    for i, (points, links) in enumerate(back):
        sky.constellation(s.on("_lines[%d]" % (i + 2), like="torso"), at, points, links, size=.030)


def hat(s):
    pen = s.on("_hat")
    felt = sky.fade("1D2C82", BLUE, .0, .20)
    shape = [(.004, .212), (.075, .216), (.118, .206), (.138, .176), (.147, .10), (.158, .030), (.180, .010), (.240, .004), (.300, .020), (.334, .046), (.340, .040), (.306, .008), (.242, -.010), (.176, -.008), (.150, .004), (.144, .10), (.120, .180), (.004, .196)]

    def brim(co):
        # Pinched at the front of the crown and dipped over the brow.
        r = math.hypot(co.x, co.z)
        f = co.z / max(r, .001)
        y = co.y - (.045 * smoothstep(.18, .34, r) * max(0, f) ** 2) + .035 * smoothstep(.2, .34, r) * (co.x / max(r, .001)) ** 2
        pinch = 1 - .14 * smoothstep(.12, .21, co.y) * max(0, f)
        return Vector((co.x * pinch, y, co.z * 1.03))
    pen.add(vm.deform(turned(shape, 24), brim), felt)
    edge = [brim(Vector((math.sin(math.radians(a)) * .338, .043, math.cos(math.radians(a)) * .338))) for a in range(0, 361, 12)]
    pen.add(vm.tube(edge, .0075, 5), GOLD)
    pen.add(vm.moved(vm.lathe([(.160, .030), (.164, .036), (.160, .066), (.153, .070)], 28), tr(0, 0, 0)), GOLD)
    pen.add(vm.lathe([(.156, .070), (.160, .075), (.156, .096), (.149, .100)], 28), "team")
    pen.add(sky.star(.062, .28, 4, .018, 1.35), "FFE9A6g", tr(0, .078, .170) @ rot(x=-8), flat=True)
    # A white quill in the band, over the left ear.
    q = tr(.150, .050, -.030) @ rot(z=-38) @ rot(x=-26)
    pen.add(sky.leaf(.300, .070, .008, -.060), "F7F4FF", q @ tr(0, .040, 0), flat=True)
    pen.add(vm.tube([(0, -.03, 0), (0, .10, -.004), (0, .32, -.058)], .005, 5, [.005, .005, .002]), GOLD_N, q)


def land(d):
    v = math.sin(d.x * 3.1 + 1.2) * math.cos(d.y * 4.3 - .4) + .8 * math.sin(d.z * 4.1 + d.x * 2.3) + .5 * math.cos(d.y * 7 + d.z * 5)
    return smoothstep(.38, .50, v)


def globe(s):
    pen = s.on("_staff")
    pen.add(turned([(.022, 1.150), (.036, 1.168), (.030, 1.196), (.024, 1.216), (.050, 1.242), (.078, 1.272), (.092, 1.312), (.086, 1.316), (.066, 1.284), (.004, 1.262)], 18), GOLD)
    pen.add(vm.moved(vm.torus(.036, .0085, 16, 5), tr(0, 1.182, 0)), "team")
    pen = s.on("_globe")
    r = .142
    ball = vm.deform(vm.ellipsoid(r, r, r, 24, 15), lambda co: Vector(co).normalized() * r * (1 + .035 * land(Vector(co).normalized())))
    pen.add(ball, lambda co: sky.mix(sky.mix("1B3FA8", "3E86E8", .5 + .5 * co[1] / r), "FFD877", land(Vector(co).normalized())))
    for q in (rot(), rot(x=90), rot(x=90) @ rot(z=60), rot(x=90) @ rot(z=120)):
        pen.add(vm.moved(vm.torus(r * 1.012, .0028, 22, 3), q), GOLD_N)
    ring = s.on("_globe_ring")
    m = rot(z=24)
    ring.add(vm.moved(vm.torus(.222, .0125, 36, 6, .55), m), GOLD)
    ring.add(vm.moved(vm.torus(.200, .0060, 36, 5), m), "FFE9A6g")
    for i in range(12):
        a = rot(y=30 * i)
        ring.add(k.bar(.005, .008, .026), INK + "n", m @ a @ tr(0, .007, .222), flat=True)
    for a, size, c in ((205, .030, "F4F1FF"), (30, .021, "FFC46B")):
        ring.add(vm.ellipsoid(size, size, size, 12, 8), c, m @ rot(y=a) @ tr(0, 0, .222))


def planets(s):
    pen = s.on("_grid")
    pen.add(vm.torus(.470, .0055, 44, 4), GOLD_N)
    pen.add(vm.torus(.492, .0028, 44, 3), OLD)
    for a, r, c0, c1, ringed in ((52, .058, "8C5BE0", "D9B8FF", True), (188, .046, "D9702E", "FFD08A", False), (298, .050, "2E8FD0", "BDEBFF", False)):
        m = rot(y=a) @ tr(0, 0, .470)

        def bands(co, c0=c0, c1=c1, r=r):
            return sky.mix(c0, c1, .5 + .5 * math.sin(co[1] / r * 6 + 1))
        pen.add(vm.ellipsoid(r, r, r, 14, 9), bands, m)
        if ringed:
            pen.add(vm.moved(vm.torus(r * 1.55, .010, 24, 5, .25), rot(z=22)), "F0DCA8", m)
        pen.add(vm.ellipsoid(r * 1.02, r * .10, r * 1.02, 16, 4), GOLD_N, m)


def pages(s):
    for i in range(2):
        pen = s.on("_pages[%d]" % i)

        def at(u, t, lift=0.0, i=i):
            return Vector((.075 + .030 * math.sin(t * 3 + i) + lift, .01 - .200 * t, (u - .5) * .150 + .02 * t * (1 if i else -1)))
        sky.cloth(pen, at, 5, 5, PAPER, "E2CE9A", "B98A3E", bead=.004, sides=True)
        for t in (.22, .36, .50, .64, .78):
            pen.add(sky.strip(at, .16, .84 if t < .7 else .55, t, t + .035, 5, .002, .003), INK + "n")
        pen.add(vm.tube([(-.02, .015, 0), (.03, .022, 0), (.078, .008, 0)], .008, 5), GOLD)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=list(range(2, 8)) + list(range(26, 34)) + list(range(36, 48)) + ["chart", "case", "sextant", "pennant", "@_mantle", "@_flag", "@_grid", "globe"] + list(range(191, 201)) + list(range(258, 279)))
    coat(s)
    hat(s)
    globe(s)
    planets(s)
    pages(s)
