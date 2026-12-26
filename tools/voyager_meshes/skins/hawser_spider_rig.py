"""Spider Rig, a skin for Hawser: eight jointed cable legs arch from her back,
a spider's mask sits over the sealed helmet, silver web runs across her chest."""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

from skins import _wild as w

INK, PLUM, SILVER, RED, WINE = "1C1724", "3C2C48", "DDE2F0", "FF4A6A", "6A1A3A"

# Root, knee, ankle and tip of each left leg, on the torso; top pair first.
LEGS = [((.075, .655, -.30), (.30, 1.20, -.36), (.52, 1.10, -.25), (.60, .72, -.10)),
        ((.095, .605, -.32), (.46, 1.02, -.38), (.80, .86, -.26), (.92, .42, -.09)),
        ((.095, .545, -.33), (.52, .78, -.40), (.90, .54, -.28), (1.04, .06, -.10)),
        ((.080, .490, -.32), (.46, .54, -.40), (.80, .22, -.30), (.92, -.28, -.12))]


def cable(p, a, b, bow, r0, r1, n=4):
    """A length of leg from a to b: ribbed dark cable in a silver cuff at each end."""
    a, b = Vector(a), Vector(b)
    mid = (a + b) * .5 + Vector(bow)
    pts = w.smooth([a, mid, b], n)
    m = len(pts) - 1
    rad = [lerp(r0, r1, i / m) * (1.10 if i % 2 else .90) * (1 + .16 * math.sin(math.pi * i / m)) for i in range(m + 1)]
    p.add(vm.tube(pts, r0, 6, rad), lambda co: w.blend(w.rgb(INK), w.rgb(PLUM), .5 + .5 * math.sin(co[1] * 60)))
    for q, t, r in ((pts[1], pts[2] - pts[0], r0), (pts[-2], pts[-1] - pts[-3], r1)):
        p.add(vm.cylinder(r * 1.28, r * 1.28, .030, 7), SILVER + "m", w.aim(q, t) @ rot(x=90))
    return pts


def legs(s):
    for i, leg in enumerate(LEGS):
        for q in (1, -1):
            n = i * 2 + (0 if q > 0 else 1)
            root, knee, ankle, tip = (Vector((x * q, y, z)) for x, y, z in leg)
            p = s.on("_legs8[%d]" % n)
            p.add(vm.ellipsoid(.050, .050, .050, 7, 5), INK)
            cable(p, (0, 0, 0), knee - root, (0, .035, 0), .036, .030)
            o = s.on("_knees8[%d]" % n)
            joint(o, .042)
            cable(o, (0, 0, 0), ankle - knee, (0, .030, 0), .029, .023, 3)
            e = s.on("_tips8[%d]" % n)
            joint(e, .032)
            cable(e, (0, 0, 0), (tip - ankle) * .74, (.012 * q, .0, 0), .022, .016, 3)
            # The foot: a long silver needle with a red glint above it.
            d = tip - ankle
            f = w.aim(d * .72, d)
            e.add(vm.lathe([(.022, 0), (.026, .02), (.014, .07), (.002, d.length * .30)], 7), SILVER + "m", f @ rot(x=90))
            e.add(vm.torus(.019, .006, 10, 4), RED + "g", f @ tr(0, 0, -.012) @ rot(x=90))


def joint(p, r):
    p.add(vm.ellipsoid(r, r, r, 7, 5), INK + "m")
    p.add(vm.moved(vm.torus(r * .98, r * .17, 9, 3), rot(x=90)), SILVER + "m")
    for z in (-1, 1):
        p.add(vm.ellipsoid(r * .44, r * .44, r * .30, 5, 3), RED + "g", tr(0, 0, r * .92 * z))


def abdomen(s):
    a = s.on("_abdomen")
    size = (.190, .200, .235)
    m = tr(0, -.03, -.255) @ rot(x=14)

    a.add(vm.ellipsoid(*size, 18, 11), w.fade(INK, PLUM, -.12, .18, 1), m)
    # Silver chevrons down its back.
    for i in range(3):
        pts = [Vector((x, size[1] * math.sqrt(max(0, 1 - (x / size[0]) ** 2 - (z / size[2]) ** 2)) + .002, z)) for x, z in ((q * .024 * abs(q) ** .3, .075 - .075 * i + .020 * abs(q)) for q in (-3, -2, -1, 0, 1, 2, 3))]
        a.add(vm.tube(pts, .008, 5, [.003, .006, .009, .011, .009, .006, .003]), SILVER + "m", m)
    a.add(vm.tube([(0, 0, 0), (0, -.005, -.05), (0, -.01, -.09)], .05, 10, [.062, .048, .075]), INK)
    # The hourglass, red on its back end; the team's rings before and behind.
    def on(u, v, lift=.0):
        """A point on its back: u to the side, v up, both from -1 to 1."""
        x, y = u * size[0], v * size[1]
        return Vector((x, y, -size[2] * math.sqrt(max(.02, 1 - u * u - v * v)) - lift))
    for up in (-1, 1):
        g = [[on(lerp(-1, 1, i / 6) * (.08 + .28 * j / 4), up * (.10 + .46 * j / 4), .008) for j in range(5)] for i in range(7)]
        a.add(vm.merge(*w.sheet(g, (0, 0, -1), .014)), RED + "g", m)
    for z in (-.105, .135):
        f = math.sqrt(1 - (z / size[2]) ** 2)
        a.add(vm.moved(vm.torus(1, .055, 22, 3, 1), m @ tr(0, 0, z) @ rot(x=90) @ vm.scl(size[0] * f * 1.005, .012 / .055, size[1] * f * 1.005)), "team")
    # Spinnerets, a silver thread hanging from them.
    for x, y in ((-.028, -.012), (.028, -.012), (0, .026)):
        a.add(vm.lathe([(.024, 0), (.019, .035), (.006, .062)], 8), WINE, m @ tr(x, y - .02, -.228) @ rot(x=-90))
    a.add(w.rope([(0, -.11, -.50), (.01, -.22, -.53), (-.01, -.38, -.51), (.0, -.52, -.51)], .004, .003, 4), "F2F6FFg")


def mask_field(p):
    d = k.ell(p, (0, .035, .0), (.182, .190, .196))
    m = k.mirror(p)
    d = k.su(d, k.cap(p, (0, .150, .120), (0, .200, -.02), .035, .040), .05)
    d = k.su(d, k.cap(m, (.055, -.030, .165), (.100, .010, .150), .038, .030), .03)
    front = np.maximum(-.045 - p[:, 2], -.052 - p[:, 1] + 1.1 * np.clip(np.abs(p[:, 0]) - .075, 0, 1) * -1)
    return np.maximum(d, front)


def head(s):
    h = s.on("head")

    def paint(p):
        c = k.mix(np.repeat(k.srgb(INK)[None], len(p), 0), k.srgb(PLUM)[None], k.step(-.05, .20, p[:, 1]))
        x = np.abs(p[:, 0])
        line = np.maximum(k.step(.010, .005, np.abs(x - .032 - .5 * np.clip(.20 - p[:, 1], 0, 1) ** 1.5)) * k.step(.13, .16, p[:, 1]), 0)
        return k.mix(c, k.srgb(SILVER)[None], line)
    h.add(k.sculpt(mask_field, (0, .06, .05), k.dense_front(20, 8), [-70, -50, -36, -24, -12, -2, 9, 20, 32, 45, 60, 78], .5), k.paint(paint))
    # Eight eyes: two large, two beside them, four small ones above.
    for yaw, pitch, r in ((17, -6, .041), (47, -1, .029), (15, 21, .022), (39, 27, .017)):
        for q in (-1, 1):
            p, d = k.on_field(mask_field, (0, .05, .02), yaw * q, pitch, -.004)
            f = k.place(p, d)
            h.add(vm.moved(vm.torus(r * 1.04, r * .22, 10, 3), rot(x=90)), SILVER + "m", f)
            h.add(vm.ellipsoid(r, r, r * .78, 10, 7), RED + "g", f)
            h.add(vm.ellipsoid(r * .30, r * .30, r * .16, 6, 4), "FFE8ECg", f @ tr(-r * .30, r * .34, r * .66))
    # A strap round the helmet.
    h.add(vm.band(.020, .060, .176, .188, 2.1, .014, 26, 0, -.004), WINE)
    # The jaws: a thick wine red base and a silver fang, one pivot each.
    for node, q in (("_fang_l", 1), ("_fang_r", -1)):
        p = s.on(node)
        p.add(vm.tube(w.smooth([(0, .012, -.02), (.018 * q, -.020, .028), (.012 * q, -.062, .045)], 4), .034, 9, [.026, .031, .034, .035, .034, .031, .027, .022, .016]), w.fade(WINE, "A82A50", -.06, .01, 1))
        p.add(vm.tube(w.smooth([(.012 * q, -.052, .044), (.004 * q, -.095, .046), (-.014 * q, -.130, .030)], 3), .014, 7, [.015, .014, .012, .010, .008, .005, .001]), SILVER + "m")


def web(s):
    """Silver lines over the chest from a red clasp, and rings between them."""
    t = s.on("torso")

    def at(x, y, back=False):
        z = .172 * (max(0, 1 - (abs(x) / .262) ** 2.4)) ** (1 / 2.4) + .010 + .012 * math.exp(-((y - .55) / .1) ** 2)
        return Vector((x, y, -z if back else z))
    c = (0, .46)
    ends = [(0, .72), (.15, .73), (.245, .62), (.235, .44), (.20, .26), (.07, .20), (-.07, .20), (-.20, .26), (-.235, .44), (-.245, .62), (-.15, .73)]
    for e in ends:
        t.add(vm.tube([at(lerp(c[0], e[0], i / 4), lerp(c[1], e[1], i / 4)) for i in range(1, 5)], .0052, 3), SILVER + "g", ao=False)
    for f in (.36, .60, .84):
        ring = []
        for a, b in zip(ends, ends[1:] + ends[:1]):
            for i in range(3):
                sag = 1 - .10 * math.sin(math.pi * i / 3)
                ring.append(at((lerp(a[0], b[0], i / 3)) * f * sag, c[1] + (lerp(a[1], b[1], i / 3) - c[1]) * f * sag))
        t.add(vm.tube(ring + ring[:1], .0042, 3), SILVER + "g", ao=False)
    t.add(k.shard([(x, y, z) for x, y, z in ((0, .012, .02), (.052, .078, 0), (-.052, .078, 0), (.040, .078, .030), (-.040, .078, .030), (.010, 0, .030), (-.010, 0, .030), (.012, 0, 0), (-.012, 0, 0))], .004), RED + "g", tr(0, .46, .185), flat=True)
    t.add(k.shard([(x, -y, z) for x, y, z in ((0, .012, .02), (.052, .078, 0), (-.052, .078, 0), (.040, .078, .030), (-.040, .078, .030), (.010, 0, .030), (-.010, 0, .030), (.012, 0, 0), (-.012, 0, 0))], .004), RED + "g", tr(0, .46, .185), flat=True)
    # The rig on her back all eight legs bolt to, and the team's light on it.
    t.add(k.block(.24, .34, .09, .02), INK, tr(0, .565, -.225), flat=True)
    t.add(k.block(.17, .28, .05, .012), WINE, tr(0, .575, -.285), flat=True)
    t.add(k.block(.115, .150, .016, .005), "14101A", tr(0, .715, -.300) @ rot(x=16), flat=True)
    t.add(k.block(.085, .120, .016, .004), "team", tr(0, .715, -.307) @ rot(x=16), flat=True)
    # Pointed plates over the shoulders, ringed cuffs down the arms.
    for q in (-1, 1):
        t.add(k.shard([(x * q, y, z) for x, y, z in ((.15, .735, .11), (.15, .735, -.12), (.30, .715, .09), (.30, .715, -.10), (.37, .640, .0), (.17, .780, .0), (.28, .775, -.01), (.33, .600, .07), (.33, .600, -.08), (.41, .720, -.02))], .010), w.fade(INK, PLUM, .60, .78, 1), flat=True)
        t.add(vm.tube([(.17 * q, .745, .115), (.305 * q, .722, .095), (.372 * q, .643, .0)], .007, 5), SILVER + "m")
    for node, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(node)
        for y, r in ((-.27, .092), (-.325, .088)):
            p.add(vm.torus(r, .012, 18, 6), SILVER + "m", tr(.008 * q, y, 0))
        for i in range(3):
            p.add(vm.tube([(.085 * q, -.42 - .05 * i, 0), (.125 * q, -.405 - .05 * i, -.01), (.150 * q, -.375 - .05 * i, -.015)], .011, 5, [.013, .009, .002]), INK)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["hat", "winch", "bundle", 6, 7, 8, 9, 10, 11, 12, 13, 17, 18, 19, 21, 22, 29, 30, 31, 100, 101])
    legs(s)
    abdomen(s)
    head(s)
    web(s)
