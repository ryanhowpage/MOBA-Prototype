"""Grave Guard (Deep Space): Vigil.

Nobody told her the war was over. Old iron under a stone yoke with candles
standing on it (_candles, six), ivy over everything (_ivy: three loose strands),
a headstone for a shield, and where the crystal arm was, an iron one with a
stone sword in its fist (_sword). A gray cloak hangs down her back (_cloak).
"""

import math

import numpy as np
import skinkit
import vm
from skinkit import Skin
from skins import _stones as st
from skins._fur import blend, put, rgb, smooth
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

IRON, IRON_LIT, IRON_DARK, RUST = "565C60", "8A9296", "2C3134", "8A5432"
STONE, STONE_LIT, STONE_DARK, BRASS = "9A9E98", "C8CBC0", "5E645F", "A88A50"
WAX = "FFE9B0"

_age = st.wobble(5, .5, .9)


def iron(co):
    """Old plate: gray, rust creeping in from below and in patches."""
    v = _age(np.array([co]))[0]
    c = blend(rgb(IRON), rgb(IRON_LIT), .4 + v)
    return blend(c, rgb(RUST), smoothstep(.12, .42, v) * .75)


_grain = st.wobble(9, .5, 1.3)


def rock(low=None, high=None):
    """Old stone, with moss up to `low` from below when given."""
    def paint(co):
        v = _grain(np.array([co]))[0]
        c = blend(rgb(STONE), rgb(STONE_LIT if v > 0 else STONE_DARK), min(abs(v) * 2.2, 1) * .8)
        if low is not None:
            c = blend(rgb("5F7E3C"), c, smoothstep(low, high, co[1] + v * .10))
        return c
    return paint


def chipped(outline, seed, amount=.010, step=.055):
    """An outline with its long sides cut up and knocked about."""
    rng = np.random.default_rng(seed)
    out = []
    for a, b in zip(outline, outline[1:] + outline[:1]):
        n = max(1, round(math.dist(a, b) / step))
        for i in range(n):
            t = i / n
            w = 0 if i == 0 else 1
            out.append((lerp(a[0], b[0], t) + rng.uniform(-amount, amount) * w, lerp(a[1], b[1], t) + rng.uniform(-amount, amount) * w))
    return out


def helm(s):
    rings = [(-.095, .120, .140), (-.040, .140, .163), (.040, .152, .175), (.150, .158, .178), (.225, .150, .168), (.262, .118, .132), (.280, .060, .068)]
    body = k.Skin(rings, 2.3)
    put(s, "head", vm.loft([(y, x, z, 2.3) for y, x, z in rings], 24, cap0=None, cap1=.2), iron, metal=True)
    pen = lambda *a, **kw: put(s, "head", *a, **kw)
    # The eye slit, a warm light far back in it.
    slot, _ = body.sheet(-64, 64, [.128, .084], .006, .010, 15)
    pen(slot, "14171A", ink=False)
    for a0, a1 in ((-46, -12), (12, 46)):
        lit, _ = body.sheet(a0, a1, [.116, .097], .011, .008, 7)
        s.on("head").add(lit, "core")
    for y, h in ((.140, .020), (.072, .018)):
        lip, _ = body.sheet(-70, 70, [y + h / 2, y - h / 2], .020, .022, 15)
        pen(lip, IRON_DARK, metal=True)
    # A nose ridge, a band round the brow, breath holes and rivets.
    pts = [body.on(0, y, .018) for y in (.245, .200, .150, .100, .040, -.020, -.080)]
    pen(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .036, .026, [.050, .040, .034, .030, .034, .030, .020]), BRASS, metal=True)
    band, _ = body.sheet(-180, 180, [.202, .176], .012, .016, 25)
    pen(band, BRASS, metal=True)
    for q in (-1, 1):
        for i in range(3):
            for y in (.030, -.005, -.040):
                p, n = body.around((24 + 14 * i) * q, y - .008 * i, .003)
                pen(vm.ellipsoid(.0075, .0085, .004, 6, 3), "14171A", local=k.place(p, n), ink=False)
        for i in range(5):
            p, n = body.around((22 + 34 * i) * q, .189, .015)
            pen(vm.ellipsoid(.009, .009, .006, 6, 3), "D8C088", metal=True, local=k.place(p, n), ink=False)
    pen(vm.torus(.150, .026, 22, 6), IRON_DARK, metal=True, local=tr(0, -.100, .0) @ scl(1, 1, 1.12))
    # A crown of ivy nobody took off her.
    ring = [body.around(20 * i, .236 + .012 * math.sin(i * 2.2), .016) for i in range(19)]
    st.leaves(s, "head", [p for p, _ in ring], [n + Vector((0, .5, 0)) for _, n in ring], size=.056, step=.040, seed=3)


def yoke(s):
    """A stone ledge across her shoulders, with the candles."""
    pts = [Vector((math.sin(math.radians(a)) * .430, .725 - .030 * math.cos(math.radians(a)) * 0, -.020 - math.cos(math.radians(a)) * .215)) for a in range(-100, 101, 20)]
    sec = [(-.075, -.045), (.075, -.050), (.085, .010), (.070, .045), (-.070, .045), (-.080, .005)]
    bm = k.sweep(pts, (0, 1, 0), [(b, a) for a, b in sec][::-1])
    put(s, "torso", bm, rock(), flat=True)
    spots = [(-88, .165, .034), (-68, .110, .030), (-50, .200, .036), (50, .125, .032), (68, .215, .036), (88, .140, .030)]
    for i, (a, h, r) in enumerate(spots):
        # Each candle's pivot stands on the ledge (the model has the same list).
        node = "_candles[%d]" % i
        rnd = np.random.default_rng(20 + i)
        put(s, node, vm.lathe([(r * 1.35, -.004), (r * 1.10, .012), (r, .030), (r * .97, h - .020), (r * 1.06, h - .006), (r * .92, h), (r * .60, h - .010), (.002, h - .012)], 11), lambda co, h=h: blend(rgb("E0B870"), rgb(WAX), smoothstep(0, h, co.y)))
        for j in range(4):
            t = 2 * math.pi * (j + rnd.uniform(0, .6)) / 4
            ln = rnd.uniform(.35, .95) * h
            d = Vector((math.cos(t), 0, math.sin(t)))
            put(s, node, vm.tube([d * r * .98 + Vector((0, h - .004, 0)), d * r * 1.10 + Vector((0, h - ln * .5, 0)), d * r * 1.10 + Vector((0, h - ln, 0))], .008, 5, [.006, .008, .0105]), WAX, ink=False)
        put(s, node, vm.tube([(0, h - .012, 0), (.002, h + .010, 0), (.006, h + .022, 0)], .004, 4), "2A1E16", ink=False)
        # Wax that ran over the ledge.
        d = Vector((math.sin(math.radians(a)), 0, -math.cos(math.radians(a))))
        p = Vector((d.x * .430, .725, -.020 + d.z * .215))
        for j in (-1, 1):
            t = Vector((-d.z, 0, d.x)) * .022 * j
            put(s, "torso", vm.tube([p + t + Vector((0, .048, 0)) + d * .02, p + t + d * .066 + Vector((0, .046, 0)), p + t + d * .078 + Vector((0, .010, 0)), p + t + d * .070 + Vector((0, -.050 - .03 * (j > 0), 0))], .010, 5, [.010, .010, .009, .012]), WAX, ink=False)


def cloak(s):
    size = (.52, .82, 1.10, .16)
    at = tr(0, .655, -.215)
    bm = skinkit.cloth(*size, nx=14, ny=8)
    for v in bm.verts:
        if v.co.y < -size[2] * .98:
            v.co.y += .10 * abs(math.sin(v.co.x * 13 + .6)) + .05 * math.sin(v.co.x * 37)
    s.on("_cloak", like="torso").add(bm, lambda co: blend(rgb("4E5A50"), rgb("26302E"), smoothstep(-1.0, -.1, co.y)), local=at)
    s.on("_cloak", like="torso").add(skinkit.cape_light(*size, t=.62), "team", local=at)


def vines(s):
    body = k.Skin([(.74, .27, .19), (.55, .318, .206), (.30, .285, .200), (.10, .260, .190), (-.05, .265, .195)], 2.6)
    path = [(62, .700), (40, .620), (16, .530), (-6, .430), (-26, .330), (-48, .230), (-72, .150), (-100, .100)]
    at = [body.around(a, y, .022) for a, y in path]
    st.leaves(s, "torso", [p for p, _ in at], [n for _, n in at], size=.062, step=.046, seed=5)
    leg = k.Skin([(-.10, .115, .125), (-.45, .100, .110), (-.62, .105, .115), (-.90, .110, .130)], 2.1)
    at = [leg.around(150 - 68 * i, -.86 + .105 * i, .016) for i in range(7)]
    st.leaves(s, "leg_l", [p for p, _ in at], [n for _, n in at], size=.052, step=.052, seed=6)
    # Three loose strands: off both ends of the ledge and down the back of the helm.
    for i, ln in enumerate((.52, .44, .50)):
        pts = [Vector((.012 * math.sin(j * 1.7 + i), -ln * j / 5, .010 * math.cos(j * 1.3))) for j in range(6)]
        d = (Vector((1, 0, .2)), Vector((-1, 0, .2)), Vector((0, 0, -1)))[i]
        st.leaves(s, "_ivy[%d]" % i, pts, [d] * 6, size=.050, step=.044, seed=9 + i)


def sword_arm(s):
    pen = lambda bm, c=iron, **kw: put(s, "arm_r", bm, c, metal=True, **kw)
    pen(vm.loft([(.06, .070, .075, 2.2), (-.06, .088, .092, 2.2), (-.20, .080, .084, 2.2), (-.28, .066, .070, 2.2)], 14, cap0=.5, cap1=0))
    put(s, "arm_r", vm.loft([(-.24, .062, .066, 2), (-.32, .060, .064, 2), (-.40, .062, .066, 2)], 12, cap0=0, cap1=0), "23282A")
    pen(vm.loft([(-.345, .080, .084, 2.3), (-.36, .098, .102, 2.3), (-.45, .088, .092, 2.3), (-.545, .074, .078, 2.3), (-.560, .066, .070, 2.3)], 14, cap0=0, cap1=0))
    s.on("arm_r").add(vm.torus(.092, .012, 18, 5), "team", local=tr(0, -.430, 0) @ scl(1, 1, 1.05))
    # Elbow cop and the big round shoulder.
    pen(k.shard(k.slate([(.075 * math.cos(a), .075 * math.sin(a)) for a in (math.pi * i / 4 for i in range(8))], .050, -.02, (0, 0, .085)), .006), local=tr(0, -.310, -.040) @ rot(y=180), flat=True)
    for i, (y, r) in enumerate(((.030, .175), (-.040, .160), (-.100, .140))):
        pen(vm.sphere_patch(r, -180, 180, 8, 62 if i else 88, 18, 5, ry=r * .72, rz=r * 1.02, center=(-.035 + .008 * i, y - r * .30, 0)), iron)
    s.on("arm_r").add(vm.torus(.150, .013, 20, 5), "team", local=tr(-.030, -.070, 0) @ scl(1, 1, 1.02))
    grip = rot(x=55)
    fist = vm.moved(k.fist(1, .026), scl(1.35, 1.25, 1.25))
    put(s, "hand_r", fist, IRON_DARK, local=tr(0, -.010, .0) @ grip)
    for i in range(4):
        put(s, "hand_r", k.block(.050, .030, .026, .006), IRON_LIT, metal=True, local=grip @ tr(-.050, .000 - .010, .045 - .030 * i) @ rot(z=70), flat=True)
    put(s, "hand_r", vm.loft([(.105, .078, .082, 2.2), (.045, .066, .070, 2.2), (.020, .058, .062, 2.2)], 12, cap0=0, cap1=0), IRON, metal=True)


def sword(s):
    # Built along -Y, then leaned forward out of the fist.
    lean = rot(x=-35)
    pen = lambda bm, c, m=None, **kw: put(s, "_sword", bm, c, local=lean @ m if m is not None else lean, **kw)
    pen(vm.lathe([(.026, -.120), (.030, -.02), (.026, .100), (.030, .130)], 10), "4A3626")
    for i in range(6):
        pen(vm.torus(.030, .007, 9, 4), "2E2218", tr(0, -.100 + .040 * i, 0), ink=False)
    bm, paint = st.river(77, (.056, .050, .050), STONE_DARK, STONE_LIT, cols=12, rows=7)
    pen(bm, paint, tr(0, .165, 0))
    guard = chipped([(-.185, -.030), (.185, -.030), (.200, .016), (.150, .034), (-.150, .034), (-.200, .016)], 2, .006)
    pen(vm.slab(guard, .085, .010, 1), rock(), tr(0, -.150, 0), flat=True)
    blade = chipped([(-.088, -.165), (-.098, -.60), (-.094, -.96), (0, -1.150), (.094, -.96), (.098, -.60), (.088, -.165)], 7, .009, .075)
    core = lambda co: blend(rgb("7E9A50"), rock()(co), smoothstep(-.16, -.36, co.y + .05 * math.sin(co.x * 60)))
    bm = vm.slab(blade, .056, .022, 1)
    pen(bm, core, flat=True)
    for z in (-1, 1):
        # A worn groove, old letters and one long crack.
        pen(k.block(.030, .600, .006, .002), STONE_DARK, tr(0, -.500, .028 * z), ink=False, flat=True)
        for i in range(6):
            for x, y, w, h in (((-.022, 0, .010, .040), (.0, .012, .034, .009)), ((.020, 0, .010, .040), (-.002, -.012, .032, .009)), ((0, 0, .010, .044), (.010, .0, .024, .009)))[i % 3]:
                pen(k.bar(w, h, .006), "3E4440", tr(x, -.265 - .082 * i + y, .0305 * z), ink=False, flat=True)
        line = [(-.080, -.70), (-.040, -.735), (-.052, -.780), (.010, -.830), (.022, -.800), (.070, -.850)]
        pen(vm.tube([(x, y, .029 * z) for x, y in line], .0055, 4), "33383A", ink=False)


def headstone(s):
    """The shield: x is through it, its face toward +X."""
    face = tr(.118, .040, .045) @ rot(y=68)      # faces out and forward, like the shield it replaces
    pen = lambda bm, c, m=None, **kw: put(s, "_shield", bm, c, local=face @ m if m is not None else face, **kw)
    arch = [(-.235, -.400), (.235, -.400), (.240, .180)] + [(.240 * math.cos(math.radians(a)), .180 + .235 * math.sin(math.radians(a))) for a in range(18, 163, 18)] + [(-.240, .180)]
    pen(vm.slab(chipped(arch, 4, .007, .09), .090, .014, 1), rock(-.42, -.16), flat=True)
    inner = [(x * .80, .03 + (y - .03) * .84) for x, y in arch]
    pen(k.plate(inner, .100, .006), "B8BCB2", flat=True)
    sunk = [(x * .90, .03 + (y - .03) * .92) for x, y in inner]
    pen(k.plate(sunk, .106, .003), rock(-.36, -.12), flat=True)
    # Carved: a lantern with its light still in it, and three worn lines.
    z = .055
    pen(k.plate([(-.050, .060), (.050, .060), (.064, .175), (.0, .245), (-.064, .175)], .016, .003), STONE_DARK, tr(0, 0, z), flat=True, ink=False)
    s.on("_shield").add(k.plate([(-.030, .082), (.030, .082), (.040, .165), (.0, .205), (-.040, .165)], .012, .002), "team", local=face @ tr(0, 0, z + .008), flat=True)
    pen(vm.moved(vm.torus(.024, .007, 12, 4), rot(x=90)), STONE_DARK, tr(0, .266, z), ink=False)
    for i, (w, x) in enumerate(((.250, 0), (.200, -.020), (.230, .008))):
        pen(k.bar(w, .016, .012), STONE_DARK, tr(x, -.010 - .062 * i, z), ink=False, flat=True)
    for q in (-1, 1):
        s.on("_shield").add(k.block(.020, .300, .016, .004), "team", local=face @ tr(.168 * q, -.030, .052), flat=True)
    # A broken corner and a crack from it.
    pen(vm.tube([(.236, .235, .048), (.170, .190, .057), (.150, .120, .056), (.095, .090, .057)], .006, 4), "3A403E", ink=False)
    # Back: a strap round the arm and the bar she holds.
    pen(k.block(.300, .050, .030, .008), "4A3626", tr(0, .130, -.050), flat=True)
    put(s, "_shield", vm.cylinder(.020, .020, .170, 8), IRON_DARK, metal=True, local=tr(0, 0, -.085) @ rot(x=90))
    for z in (-.085, .085):
        put(s, "_shield", k.block(.110, .036, .020, .005), IRON, metal=True, local=tr(.050, 0, z), flat=True)
    ivy = [(-.250, -.330, .030), (-.225, -.200, .062), (-.190, -.080, .064), (-.215, .060, .064), (-.170, .200, .064), (-.085, .320, .064), (.030, .395, .055), (.120, .400, .0)]
    st.leaves(s, "_shield", [face @ Vector(p) for p in ivy], [face.to_3x3() @ Vector(n) for n in [(0, 0, 1)] * 7 + [(0, 1, .4)]], size=.060, step=.045, seed=12)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["shards", "pack", "helm", "shield", "glass_arm", "fist", "loose"] + [15, 16, 17] + list(range(20, 35)) + [43] + list(range(80, 86)))
    helm(s)
    yoke(s)
    cloak(s)
    vines(s)
    sword_arm(s)
    sword(s)
    headstone(s)
