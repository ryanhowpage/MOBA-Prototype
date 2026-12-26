"""Twin Oracles (Deep Space): Ansible.

The comms rig as an oracle in white linen. Her own mask, porcelain with gold
leaves round it, looks ahead with lit eyes and says nothing; the second, on a
gold stick in her left hand, has its eyes shut and its mouth open. Two bronze
bowls of light (_orb_l, _orb_r) hang at her sides and one arc joins them
(_arc). No dish, no pack: a sash crosses her chest and falls down her back.
"""

import math

import vm
from skinkit import Skin, turned
from skins import _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import ansible as an, o6kit as k

GOLD, GOLD_N = "E3B04Bm", "E3B04Bmn"
BRONZE, BRONZE_DK = "B8743Am", "7A4A26m"
LINEN, SHADE, FOLD = "FBF7EC", "C9C2DA", "A9A2C4"
PORCELAIN, INK, LIP = "F6EDDF", "2A1E2A", "B8453A"


def linen(co):
    return sky.mix(SHADE, LINEN, smoothstep(-.80, -.30, co[1]))


def leaves(pen, n, r, long, arc=212, m=None):
    """Two rows of gold leaves fanned round a mask."""
    for row, (size, back, shift) in enumerate(((1.0, 0.0, 0.0), (.72, .012, .5))):
        for i in range(n - row):
            a = lerp(-arc / 2, arc / 2, (i + shift) / (n - 1))
            up = .82 + .18 * math.cos(math.radians(a))
            q = rot(z=-a) @ tr(0, r, back) @ rot(x=-14)
            pen.add(sky.leaf(long * size * up, long * .42, .008, -.018), GOLD if row == 0 else "C48A2Em", (m @ q) if m else q, flat=True)


def mask(s, node, eyes, at, m, awake):
    """One of the pair: `awake` sees, the other speaks."""
    pen, look = s.on(node), s.on(eyes)
    out, lining = m.shell(nx=14, ny=16)

    def skin(co):
        v = co.y / m.r[1]
        blush = math.exp(-((abs(co.x) - m.r[0] * .50) / (m.r[0] * .22)) ** 2 - ((v + .22) / .16) ** 2)
        return sky.mix(PORCELAIN, "E9B79A" if awake else "B9B4DC", .55 * blush)
    pen.add(out, skin, at)
    pen.add(lining, "4A3B52", at)
    back = tr(*(s.b.mat(eyes).inverted() @ s.b.mat(node)).to_translation())
    for e in (-1, 1):
        dark, top, low = m.eye(e, 1.22, 0.0 if awake else 1.0, .002)
        if awake:
            pen.add(dark, INK + "n", at)
        lit, _, _ = m.eye(e, .86 if awake else 1.0, 0.0 if awake else .92, .0055)
        look.add(lit, "8AF0FFg", back @ at)
        pen.add(vm.tube(top if awake else low, .0036, 5, [.0012, .003, .004, .0045, .0045, .0045, .004, .003, .0012]), INK + "n", at)
        pen.add(m.line([(e * x, y) for x, y in ((.12, .27), (.30, .375), (.52, .39), (.74, .29))], .0065, .001), GOLD_N, at)
    if awake:
        for y, c in ((-.475, LIP), (-.520, "C9584A")):
            pen.add(m.line([(x, y + .035 * abs(x) ** 1.2 - (.012 if abs(x) < .03 and y > -.5 else 0)) for x in (-.26, -.14, 0, .14, .26)], .0085), c + "n", at)
        # One gold tear line under each eye: what she has seen.
        for e in (-1, 1):
            pen.add(m.line([(e * .42, -.05), (e * .43, -.20), (e * .40, -.36)], .0040), GOLD_N, at)
    else:
        o = m.on(0, -.50 * m.r[1], -.004)
        ring = [Vector((o.x + math.sin(a) * m.r[0] * .19, o.y + math.cos(a) * m.r[1] * .165, 0)) for a in [2 * math.pi * i / 14 for i in range(15)]]
        ring = [m.on(p.x, p.y, .002) for p in ring]
        pen.add(vm.tube(ring, .0075, 5), LIP + "n", at)
        hole = vm.ellipsoid(m.r[0] * .185, m.r[1] * .160, .010, 12, 5)
        pen.add(hole, INK + "n", at @ tr(o.x, o.y, o.z - .001))
    # A gold rim, and a sun or a moon on the brow.
    rim = []
    for i in range(33):
        a = 2 * math.pi * i / 32
        v = math.cos(a)
        w = m.r[0] * (1 - m.chin * smoothstep(.1, -1.0, v))
        rim.append(Vector((math.sin(a) * w, v * m.r[1], .002)))
    pen.add(vm.tube(rim, .0085, 5), GOLD, at)
    p = m.on(0, m.r[1] * .60)
    pen.add(vm.cylinder(.021, .021, .010, 14, .002), GOLD, at @ tr(*p) @ rot(x=72))
    pen.add(vm.cylinder(.0145, .0145, .012, 12, .002), "team", at @ tr(*(p + Vector((0, 0, .003)))) @ rot(x=72))


def bowl(s, name):
    """A wide bronze bowl on a foot, a key pattern round it, light inside."""
    pen = s.on(name)
    pen.add(turned([(0, -.128), (.070, -.128), (.074, -.112), (.038, -.092), (.052, -.076), (.112, -.044), (.150, .006), (.166, .044), (.176, .050), (.174, .062), (.160, .060), (.146, .020), (.100, -.022), (0, -.040)], 20), BRONZE)
    pen.add(vm.moved(vm.torus(.170, .0085, 20, 4), tr(0, .056, 0)), GOLD)
    pen.add(vm.moved(vm.torus(.052, .0070, 12, 4), tr(0, -.080, 0)), GOLD_N)
    pen.add(vm.moved(vm.torus(.1555, .0075, 20, 4), tr(0, .016, 0)), "team")
    pen.add(vm.lathe([(.158, .034), (.120, .040), (.050, .037)], 18), "8AF0FFg")
    for i in range(10):
        a = rot(y=36 * i)
        pen.add(k.bar(.026, .006, .008), GOLD_N, a @ tr(0, -.014, .1415) @ rot(x=34), flat=True)
        pen.add(k.bar(.006, .022, .008), GOLD_N, a @ tr(.011, -.024, .1330) @ rot(x=40), flat=True)
    for q in (-1, 1):
        pen.add(vm.tube([(.166 * q, .040, -.034), (.206 * q, .046, -.022), (.214 * q, .040, 0), (.206 * q, .046, .022), (.166 * q, .040, .034)], .0080, 6), GOLD)


def arc(s):
    """The light from bowl to bowl, one meter wide: the pivot stretches it."""
    pen = s.on("_arc")
    pts = []
    for i in range(29):
        a = math.pi * i / 28
        pts.append(Vector((-.5 * math.cos(a), .050 + 1.02 * math.sin(a) ** .85, -.10 * math.sin(a))))
    pen.add(vm.tube(pts, .0075, 5, [lerp(.012, .0060, math.sin(math.pi * i / 28)) for i in range(29)]), "8AF0FFg")
    for t in (.17, .36, .52, .70, .86):
        a = math.pi * t
        pen.add(vm.ellipsoid(.012, .021, .021, 8, 5), "D8FBFFg", tr(-.5 * math.cos(a), .050 + 1.02 * math.sin(a) ** .85, -.10 * math.sin(a)))


def dress(s):
    b = s.b
    for name, a0, a1 in (("_apron_f", -62, 62), ("_apron_b", 118, 242)):
        pen = s.on(name, sky.follow(b, name, "hips", -.75, -.10, .42), like="hips")
        at = sky.hang(a0, a1, .120, -.80, (.176, .144), (.300, .270), 5, .014, lambda u: .055 * abs(math.sin(u * math.pi * 3)))
        sky.cloth(pen, at, 20, 6, linen, FOLD, GOLD, bead=.0075)
        pen.add(sky.strip(at, .03, .97, .845, .865, 22), GOLD_N)
        # A running key along the hem, and the team light over it.
        pen.add(sky.strip(at, .03, .97, .770, .800, 22), "team")
        for i in range(9):
            pen.add(k.bar(.018, .026, .006), GOLD_N, sky.pin(at, .08 + .105 * i, .895, .010), flat=True)
    pen = s.on("hips")
    pen.add(vm.band(.090, .150, .196, .164, 2.3, .022, 30), GOLD)
    pen.add(vm.band(.111, .129, .201, .169, 2.3, .012, 30), BRONZE_DK + "n")
    pen.add(k.plate(k.chamfered(.10, .072, .018), .022, .004), GOLD, tr(0, .120, .172), flat=True)
    pen.add(vm.ellipsoid(.026, .022, .012, 12, 6), "team", tr(0, .120, .186))


def sash(s):
    """Folded linen from her right shoulder to the left hip, front and back."""
    pen = s.on("torso")
    C = an.CHEST
    for back in (False, True):
        cols = []
        for i in range(10):
            t = i / 9
            x, y = lerp(-.135, .150, t), lerp(.712, .352, t ** .92)
            col = []
            for j in range(9):
                w = (j / 8 * 2 - 1) * lerp(.062, .088, t)
                q = max(min(y + w * .80, .700), .347)
                p, n = C.on(x + w * .55, q, .017 + .007 * math.cos(j * math.pi), back)
                col.append(p)
            cols.append(col)
        out, _ = k.shell(cols, .012)
        pen.add(out, lambda co: sky.mix(SHADE, LINEN, smoothstep(.30, .60, co[1])))
        for j in (0, 8):
            pen.add(vm.tube([c[j] for c in cols], .0055, 5), GOLD_N)
    # Over the shoulder, and the brooch that holds it.
    top = [Vector((-.135, .690, z)) for z in (-.105, -.05, 0, .05, .105)]
    pen.add(vm.ribbon([p + Vector((0, .026 - 1.5 * p.z * p.z, 0)) for p in top], [Vector((-.2, 1, 0))] * 5, .125, .020), LINEN)
    p, n = C.on(-.112, .655, .030)
    m = k.place(p, n)
    pen.add(vm.cylinder(.038, .036, .016, 18, .004), GOLD, m @ rot(x=90))
    pen.add(vm.ellipsoid(.021, .021, .012, 12, 6), "8AF0FFg", m @ tr(0, 0, .012))
    # The loose end behind the shoulder.
    pen = s.on("_sash")

    def fall(u, t, lift=0.0):
        w = lerp(.050, .100, t)
        f = math.cos(u * math.pi * 5) * .010 * smoothstep(0, .4, t)
        return Vector(((u * 2 - 1) * w - .02 * t, .035 - .74 * t, -.035 - .10 * t ** 1.4 - f - lift))
    sky.cloth(pen, fall, 10, 8, lambda co: sky.mix(SHADE, LINEN, smoothstep(-.7, -.2, co[1])), FOLD, GOLD, bead=.0065, sides=True)
    pen.add(sky.strip(fall, .04, .96, .84, .885, 8), "team")


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["pack", "dish", "handset", "relay"] + list(range(10, 40)) + list(range(41, 45)) + [46] + list(range(130, 161)) + [171, 172] + list(range(265, 282)) + list(range(298, 305)))
    m = sky.Mask(.150, .196, .105)
    head = tr(0, .020, .055)
    mask(s, "_mask", "_eyes", head, m, True)
    leaves(s.on("_laurel"), 13, .165, .118, 216, tr(0, -.025, .045))
    t = sky.Mask(.118, .155, .080)
    up = tr(0, .322, .030)
    mask(s, "_twin", "_twin_eyes", up, t, False)
    pen = s.on("_twin")
    leaves(pen, 11, .130, .088, 208, tr(0, .322, .022))
    pen.add(vm.tube([(0, -.10, 0), (0, .05, 0), (0, .175, .020)], .0125, 8, [.012, .014, .011]), GOLD)
    pen.add(vm.ellipsoid(.021, .021, .021, 10, 6), GOLD, tr(0, -.110, 0))
    pen.add(k.fist(-1, .013), "2B2638", rot(x=90))
    for name in ("_orb_l", "_orb_r"):
        bowl(s, name)
    arc(s)
    dress(s)
    sash(s)
    s.light("torso", (0, .530, -.168), .15, (0, 0, 0))
