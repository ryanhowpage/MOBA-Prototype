"""World Anchor (Flagship): Hawser.

1, Iron Hook: a dock hand in blue dungarees and a knitted cap, a spotted
neckerchief (_neckerchief), and one great iron cargo hook on her line.
2, Rising Chains: heavy iron over sea blue. Four chains rise from her back by
themselves (_chains, _chain_tips), and the hook has become a ship's anchor.
3, Star Anchor: a giant with a beard of braided rope (_beard, _beard_tip) hung on
her sealed helmet, a mantle of night sky (_mantle), and an anchor made of blue
stars.
"""

import math

import vm
from skinkit import Skin
from skins import _harbor as hb
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

IRON, EDGE, GOLD = "4A535E", "A9B6C2", "E2B04A"
STAR, HAZE = "8FD0FFg", "4C9CF0a"
SHIRT, DENIM = "F2E8D2", "3E669C"


# ------------------------------------------------------------------ 1, the dock hand

def dock_hand(s):
    def change(p):
        if p["i"] in (0, 82, 92):
            hb.repaint(SHIRT)(p)
        elif p["i"] in (2, 5, 14, 62, 72):
            hb.repaint(DENIM)(p)
    s.body(drop=[12, 13, 20, 21, 22, 97, 98, 99, 100, 101, 102, 103, 63, 73, 83] + list(range(133, 146)) + list(range(149, 164)), change=change)
    t = s.on("torso")
    # The bib of her dungarees, with a pocket and two brass studs.
    g = [[Vector((x, y, .176 + .010 * math.cos(x * 9) - .03 * abs(x) * 4)) for y in (.16, .32, .46, .575)] for x in (-.135, -.07, 0, .07, .135)]
    out, inside = k.shell(g[::-1], .012)
    t.add(vm.merge(out, inside), DENIM)
    t.add(k.plate([(-.060, -.045), (.060, -.045), (.060, .045), (-.060, .045)], .012, .003), "5C8AC4", tr(-.03, .44, .200) @ rot(x=-6), flat=True)
    # Rolled sleeves.
    for arm, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(arm)
        p.add(vm.loft([(-.335, .098, .104, 2.2), (-.330, .110, .116, 2.2), (-.400, .114, .120, 2.2), (-.408, .100, .106, 2.2)], 16, cap0=0, cap1=0), "D6C6A2")
        p.add(vm.torus(.107, .010, 18, 4), "team", tr(.010 * q, -.215, 0))
    # A canvas shoulder pad on the side that carries.
    s.on("arm_r").add(vm.ellipsoid(.122, .066, .130, 14, 6), "8A5B36", tr(-.028, .052, 0))
    s.on("arm_r").add(vm.torus(.121, .009, 16, 4), "C89A5C", tr(-.028, .040, 0))
    knit_cap(s)
    kerchief(s)
    cargo_hook(s)


def knit_cap(s):
    h = s.on("head")
    n = 26
    wool = lambda co: sea.blend(sea.rgb("8E2F22"), sea.rgb("E8683A"), smoothstep(-.7, .5, math.sin(math.atan2(co[0], co[2]) * n / 2)))
    g = []
    for i in range(n * 2 + 1):
        a = math.pi * i / n
        r = 1.0 + (.022 if i % 2 else 0)
        g.append([Vector((math.sin(a) * x * r, y, math.cos(a) * z * r - .004)) for x, z, y in ((.170, .184, .085), (.166, .180, .140), (.130, .142, .205), (.070, .076, .240), (.012, .012, .250))])
    h.add(k.shell(g, .006)[0], wool)
    ring = [Vector((math.sin(math.pi * i / 13) * .176, .090, math.cos(math.pi * i / 13) * .190 - .004)) for i in range(26)]
    h.add(k.sweep(ring, (0, 1, 0), k.ring_pts(.018, .034, 8), close=True), "F2784A")
    h.add(k.sweep([p * 1.10 for p in ring], (0, 1, 0), k.ring_pts(.007, .010, 4), close=True), "team", tr(0, -.009, 0))
    h.add(vm.ellipsoid(.036, .032, .036, 8, 5), SHIRT, tr(0, .268, 0))


def kerchief(s):
    spots = lambda co: sea.blend(sea.rgb("E8A02E"), sea.rgb("FFF4D8"), smoothstep(.55, .75, math.sin(co[0] * 120) * math.sin(co[1] * 120)))
    t = s.on("torso")
    pts = [Vector((math.sin(a) * .176, .735 + .040 * math.cos(a) * -1, math.cos(a) * .160)) for a in [2 * math.pi * i / 22 for i in range(22)]]
    t.add(k.sweep(pts, (0, 1, 0), k.ring_pts(.026, .034, 7), close=True), "E8A02E")
    g = []
    for i in range(9):
        u = i / 8 * 2 - 1
        g.append([Vector((u * w, y, z - .045 * u * u)) for w, y, z in ((.150, .735, -.170), (.115, .620, -.232), (.050, .500, -.262), (.004, .430, -.270))])
    out, inside = k.shell(g, .010)
    t.add(vm.merge(out, inside), spots)
    p = s.on("_neckerchief")
    p.add(vm.ellipsoid(.036, .030, .026, 9, 5), "E8A02E", tr(0, .075, .040))
    for q in (-1, 1):
        p.add(k.plate([(-.018, 0), (.018, 0), (.046, -.110), (0, -.150), (-.036, -.100)][::-1], .012, .003), spots, tr(.014 * q, .070, .044) @ rot(z=20 * q, x=-6), flat=True)


def hook_line(size, tip):
    """A cargo hook's middle line: down the shank, round, and up to its point."""
    pts = [(0, .02), (0, -.05), (.012, -.10), (.075, -.150), (.098, -.225), (.060, -.300), (-.020, -.325), (-.092, -.290), (-.118, -.215), (-.108, -.160 + tip)]
    return sea.smooth([Vector((x * size, y * size, 0)) for x, y in pts], 2)


def cargo_hook(s):
    p = s.on("_grapnel")
    iron = hb.rust("6E7A86", "8A5A3E", "3A3230", 2.0, .35)
    line = hook_line(1.0, 0)
    n = len(line) - 1
    p.add(vm.tube(line, .03, 9, [lerp(.024, .040, math.sin(math.pi * min(i / n * 1.05, 1)) ** .8) * (1 if i < n - 2 else (.62 if i < n else .10)) for i in range(n + 1)]), iron)
    p.add(vm.lathe([(.026, -.03), (.044, -.02), (.044, .030), (.028, .040)], 8), GOLD + "m", flat=True)
    p.add(k.plate([(-.012, 0), (.012, 0), (.008, -.115), (-.008, -.115)], .016, .003), EDGE + "m", tr(-.028, -.100, 0) @ rot(z=-38), flat=True)
    p.add(vm.torus(.038, .009, 12, 4), "team", tr(0, -.045, 0))


# ------------------------------------------------------------------ 2, the rising chains

def rising(s, link, end, glow=None):
    """Four chains, each on two joints, a hook at the end of every one."""
    for i in range(4):
        ln = .30 if i < 2 else .28
        c, t = s.on("_chains[%d]" % i), s.on("_chain_tips[%d]" % i)
        c.add(hb.chain([(0, -.02, 0), (0, .13, 0), (0, .275, 0)], .112, .070, .0145, 7, 4, 1), link)
        t.add(hb.chain([(0, .015, 0), (0, .15, 0), (0, ln, 0)], .104, .064, .0130, 7, 4, 1), link)
        end(t, tr(0, ln + .005, 0), i)
        if glow:
            for pen, y in ((c, .045), (c, .165), (t, .045), (t, .165)):
                pen.add(vm.ellipsoid(.015, .026, .015, 6, 4), glow, tr(0, y, 0))


def small_hook(t, m, i):
    line = [Vector((x, -y, 0)) for x, y in ((0, 0), (0, -.030), (.030, -.060), (.036, -.100), (.004, -.128), (-.034, -.108), (-.040, -.075))]
    t.add(vm.tube(sea.smooth(line, 2), .013, 6, [.012, .012, .013, .015, .016, .017, .017, .016, .015, .013, .010, .007, .002]), EDGE + "m", m)
    t.add(vm.torus(.016, .008, 8, 4), "team", m)


def rising_chains(s):
    s.body(drop=[12, 13, 20, 21, 22, 97, 98, 99, 100, 101, 102, 103] + list(range(32, 43)) + list(range(146, 146)) + list(range(149, 164)))
    t = s.on("torso")
    # A bandolier of ship's chain, front and back.
    pts = [(-.185, .20, .150), (-.120, .30, .200), (-.02, .43, .215), (.085, .56, .200), (.165, .690, .130), (.185, .765, .0), (.150, .690, -.170), (.060, .56, -.215), (-.040, .42, -.225), (-.140, .29, -.195), (-.215, .20, -.080), (-.225, .175, .060)]
    t.add(hb.chain(pts, .120, .078, .0175, 7, 4, 3), "6C7A88" + "m")
    # A gorget and iron shoulders, bossed like bollards.
    t.add(vm.moved(vm.lathe([(.150, .70), (.205, .715), (.222, .745), (.190, .790), (.165, .820), (.150, .815)], 18), vm.scl(1, 1, .84)), "3C4652", tr(0, 0, -.02))
    t.add(vm.moved(vm.torus(.222, .011, 20, 5), vm.scl(1, 1, .84)), EDGE + "m", tr(0, .745, -.02))
    for arm, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(arm)
        c = tr(.026 * q, .020, 0) @ rot(z=-16 * q)
        p.add(vm.lathe([(.120, -.075), (.146, -.060), (.146, -.030), (.128, .010), (.118, .040), (.070, .070), (.0, .078)], 16), "3C4652", c)
        p.add(vm.torus(.146, .012, 18, 5), EDGE + "m", c @ tr(0, -.045, 0))
        p.add(vm.lathe([(.046, .060), (.036, .100), (.058, .118), (.058, .136), (.0, .142)], 10), EDGE + "m", c, flat=True)
        p.add(vm.torus(.124, .010, 18, 4), "team", c @ tr(0, .012, 0))
        # Chain wound round the forearm.
        wind = [(math.sin(a) * .118, -.415 - .115 * a / (4 * math.pi), math.cos(a) * .122) for a in [4 * math.pi * j / 16 for j in range(17)]]
        p.add(hb.chain(wind, .078, .046, .0105, 6, 3, 1), EDGE + "m")
    rising(s, "6C7A88m", small_hook, "6FB8FFg")
    ships_anchor(s, hb.rust("5A6672", "3E5A74", "20262E", 1.6, .4), EDGE + "m")


def ships_anchor(s, iron, edge):
    p = s.on("_grapnel")
    p.add(k.sweep([(0, y, 0) for y in (.05, -.08, -.20, -.315)], (1, 0, 0), [k.chamfered(w, w, w * .24) for w in (.034, .036, .042, .056)]), iron, flat=True)
    p.add(k.sweep([(0, -.02, z) for z in (-.125, 0, .125)], (0, 1, 0), [k.chamfered(w, w, w * .22) for w in (.024, .036, .024)]), edge, flat=True)
    for z in (-.130, .130):
        p.add(vm.ellipsoid(.020, .020, .020, 7, 5), edge, tr(0, -.02, z))
    for q in (-1, 1):
        pts = [Vector((q * .185 * math.sin(math.radians(d)), -.130 - .185 * math.cos(math.radians(d)), 0)) for d in (0, 25, 50, 78)]
        p.add(k.sweep(pts, (0, 0, 1), [k.chamfered(w, w * .9, w * .24) for w in (.058, .050, .040, .024)]), iron, flat=True)
        p.add(k.plate([(0, .074), (-.040, -.002), (-.022, -.022), (.022, -.022), (.040, -.002)], .022, .005), edge, tr(pts[3].x, pts[3].y + .006, 0) @ rot(z=6 * q), flat=True)
    p.add(vm.torus(.036, .009, 12, 4), "team", tr(0, -.090, 0))


# ------------------------------------------------------------------ 3, the star anchor

NIGHT = hb.fade("0F1E46", "2E5FB0", -.55, .10)


def star_anchor(s):
    def change(p):
        if p["i"] in (0, 2):
            hb.repaint(lambda co: sea.blend(sea.rgb("14244E"), sea.rgb("355FA6"), smoothstep(-.15, .8, co[1])))(p)
    s.body(drop=[5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 29, 30, 31, 97, 98, 99, 100, 101, 102, 103] + list(range(32, 62)) + [120, 121, 122, 123, 124, 128] + list(range(139, 146)) + list(range(149, 164)), change=change)
    t = s.on("torso")
    # A great gold star on the chest, held by two straps of chain.
    m = tr(0, .455, .190) @ rot(x=-4)
    t.add(vm.moved(vm.lathe([(.110, 0), (.118, .010), (.104, .022), (.0, .024)], 20), rot(x=90)), "14244E", m @ tr(0, 0, -.010))
    t.add(vm.torus(.112, .011, 22, 5), GOLD + "m", m @ rot(x=90))
    t.add(hb.star(.098, .030, .026, 8), STAR, m @ tr(0, 0, .016))
    for q in (-1, 1):
        t.add(hb.chain([(.085 * q, .53, .200), (.150 * q, .66, .165), (.170 * q, .765, .03), (.150 * q, .72, -.150)], .078, .052, .0125, 7, 4, 3), GOLD + "m")
        t.add(k.block(.026, .30, .014, .003), "team", k.place(Vector((.200 * q, .40, .110)), Vector((q, 0, .7))), flat=True)
    # Heavy shoulders of night sky, rimmed with gold.
    for arm, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(arm)
        c = tr(.030 * q, .022, 0) @ rot(z=-18 * q)
        p.add(vm.lathe([(.128, -.090), (.160, -.072), (.164, -.040), (.150, .005), (.112, .055), (.056, .084), (.0, .092)], 18), hb.fade("0F1E46", "3A6CC0", -.09, .09), c)
        p.add(vm.torus(.163, .013, 20, 5), GOLD + "m", c @ tr(0, -.058, 0))
        p.add(vm.torus(.151, .010, 20, 4), "team", c @ tr(0, .004, 0))
        stars(p, [(math.sin(a) * r * .01, y, math.cos(a) * r * .01) for a, r, y in ((.3, 14.8, .015), (1.3, 13.2, .032), (2.4, 12.0, .046), (3.6, 13.8, .025), (4.6, 12.4, .042), (5.5, 9.6, .066))], c, .011)
        p.add(vm.lathe([(.104, -.405), (.122, -.415), (.126, -.500), (.112, -.545), (.100, -.540)], 16), GOLD + "m")
        p.add(vm.torus(.128, .008, 18, 4), "team", tr(0, -.455, 0))
    hat(s)
    beard(s)
    mantle(s)
    rising(s, "3E7ED0m", star_end, STAR)
    anchor_of_stars(s)


def stars(pen, spots, m, r):
    for i, p in enumerate(spots):
        f = r * (.7 + .6 * hb.noise(i, 3))
        pen.add(vm.ellipsoid(f, f, f, 5, 3), STAR, m @ tr(*p))


def star_end(t, m, i):
    t.add(hb.star(.058, .020, .018, 4), STAR, m @ tr(0, .045, 0))
    t.add(vm.torus(.016, .008, 8, 4), "team", m)


def hat(s):
    """Three gold points on the brow of the storm hat, a star on the tallest."""
    h = s.on("head")
    for x, z, ln, turn in ((0, .186, .120, 0), (-.075, .168, .080, 14), (.075, .168, .080, -14)):
        m = tr(x, .085, z) @ rot(y=math.degrees(math.atan2(x, z)), x=-10) @ rot(z=turn * .4)
        h.add(k.plate([(-.026, 0), (.026, 0), (.020, ln * .5), (0, ln), (-.020, ln * .5)], .016, .004), GOLD + "m", m, flat=True)
    h.add(hb.star(.044, .015, .014, 4), STAR, tr(0, .150, .200) @ rot(x=-10))


def beard(s):
    """Rope: a moustache and three plaits hung on the chin guard, the middle one on two joints."""
    p = s.on("_beard")
    rope = lambda co: sea.blend(sea.rgb("D9B878"), sea.rgb("FFF0CC"), .5 + .5 * math.sin(co[1] * 90 + co[0] * 60))
    for q in (-1, 1):
        p.add(hb.rope([(.0, .050, .060), (.060 * q, .036, .058), (.115 * q, .000, .026), (.140 * q, -.050, .012), (.128 * q, -.095, .030)], .026, 3, 6), rope)
        p.add(hb.braid([(.066 * q, .030, .036), (.082 * q, -.060, .062), (.088 * q, -.150, .074), (.078 * q, -.235, .078)], .034, 2.2, 3, 5, .55), rope)
        p.add(vm.lathe([(.024, -.014), (.030, 0), (.024, .014)], 8), GOLD + "m", tr(.079 * q, -.215, .077))
        p.add(vm.lathe([(.004, -.070), (.026, -.045), (.018, 0)], 7), rope, tr(.078 * q, -.235, .078))
    p.add(vm.ellipsoid(.105, .058, .050, 12, 6), rope, tr(0, .012, .026))
    p.add(hb.braid([(0, .020, .040), (0, -.080, .064), (0, -.215, .046)], .052, 2.0, 4, 6, .92), rope)
    t = s.on("_beard_tip")
    t.add(hb.braid([(0, .010, .010), (0, -.090, .012), (0, -.185, .004)], .047, 1.8, 4, 6, .60), rope)
    t.add(vm.lathe([(.036, -.020), (.046, -.012), (.046, .012), (.036, .020)], 10), GOLD + "m", tr(0, -.030, .012))
    t.add(vm.torus(.045, .006, 12, 4), "team", tr(0, -.030, .012))
    t.add(vm.lathe([(.004, -.110), (.042, -.070), (.034, -.030), (.022, 0)], 9), rope, tr(0, -.180, .004))


def mantle(s):
    p = s.on("_mantle")
    n = 14
    rows = ((.02, .235, .00), (-.10, .285, .055), (-.26, .305, .085), (-.42, .325, .115), (-.56, .345, .150))

    def at(u, j, lift=0.0):
        y, w, z = rows[j]
        fold = .012 * math.sin(u * 13) * j / 4
        return Vector((u * w, y - .05 * (1 - u * u) * (j == 4), -.055 - z * (1 - .35 * u * u) + .135 * abs(u) ** 3 * (1 - j * .10) + fold - lift))
    g = [[at(i / n * 2 - 1, j) for j in range(5)] for i in range(n + 1)]
    out, inside = k.shell(g, .012)
    p.add(out, NIGHT)
    p.add(inside, "0C1838n")
    p.add(vm.tube([c[-1] for c in g], .012, 5), GOLD + "m")
    p.add(vm.tube([c[0] for c in g], .016, 5), GOLD + "m")
    row = [at(i / n * 2 - 1, 4, .012).lerp(at(i / n * 2 - 1, 3, .012), .30) for i in range(n + 1)]
    p.add(vm.ribbon(row, [Vector((0, 0, -1))] * (n + 1), .024, .008), "team")
    # The Anchor, drawn in stars and joined by thin lines.
    spots = {"ring": (0, .3), "top": (0, .75), "l": (-.42, 1.05), "r": (.42, 1.05), "foot": (0, 2.75), "al": (-.42, 2.45), "ar": (.42, 2.45), "tl": (-.62, 1.85), "tr": (.62, 1.85)}

    def pos(u, v):
        j = min(int(v), 3)
        return at(u, j, .017).lerp(at(u, j + 1, .017), v - j)
    where = {name: pos(*uv) for name, uv in spots.items()}
    for a, b in (("ring", "top"), ("l", "top"), ("top", "r"), ("top", "foot"), ("foot", "al"), ("foot", "ar"), ("al", "tl"), ("ar", "tr")):
        p.add(vm.tube([where[a], where[a].lerp(where[b], .5) + Vector((0, 0, -.004)), where[b]], .0055, 4), "6FB4F4n")
    for name, v in where.items():
        f = .030 if name in ("top", "foot", "tl", "tr") else .022
        p.add(hb.star(f, f * .36, .012, 4), STAR, tr(*v))
    stars(p, [pos(hb.noise(i, 1) * 1.7 - .85, .4 + 3.0 * hb.noise(i, 2)) for i in range(16)], tr(0, 0, 0), .0065)


def anchor_of_stars(s):
    """Haze in the shape of an anchor, bright stars where a chart would put them."""
    p = s.on("_grapnel")
    p.add(vm.tube([Vector((0, .05, 0)), Vector((0, -.10, 0)), Vector((0, -.33, 0))], .02, 7, [.015, .020, .030]), HAZE)
    p.add(vm.tube([Vector((-.150, -.02, 0)), Vector((0, -.02, 0)), Vector((.150, -.02, 0))], .016, 6, [.010, .019, .010]), HAZE)
    pts = {}
    for q in (-1, 1):
        arc = [Vector((q * .215 * math.sin(math.radians(d)), -.125 - .215 * math.cos(math.radians(d)), 0)) for d in (0, 22, 44, 66, 88)]
        p.add(vm.tube(arc, .03, 7, [.034, .032, .028, .022, .012]), HAZE)
        p.add(k.plate([(0, .100), (-.052, -.002), (-.026, -.024), (.026, -.024), (.052, -.002)], .020, .005), "BFE4FFm", tr(arc[4].x, arc[4].y + .004, 0) @ rot(z=6 * q), flat=True)
        pts[q] = arc
        p.add(hb.star(.036, .012, .018, 4), STAR, tr(.155 * q, -.02, 0))
        for i, r in ((1, .022), (2, .034), (3, .022)):
            p.add(hb.star(r, r * .36, r * .6, 4), STAR, tr(*arc[i]))
        for a, b in zip(arc, arc[1:]):
            p.add(vm.tube([a, b], .006, 4), "D8F0FFn")
    for y, r in ((-.02, .044), (-.13, .026), (-.235, .030), (-.34, .062)):
        p.add(hb.star(r, r * .34, r * .6, 4), STAR, tr(0, y, 0))
    p.add(vm.tube([Vector((0, .05, 0)), Vector((0, -.34, 0))], .006, 4), "D8F0FFn")
    p.add(vm.tube([Vector((-.155, -.02, 0)), Vector((.155, -.02, 0))], .006, 4), "D8F0FFn")
    p.add(vm.torus(.034, .010, 12, 5), GOLD + "m", tr(0, .035, 0))
    p.add(vm.torus(.036, .008, 12, 4), "team", tr(0, -.075, 0))


def build(b, form=1):
    s = Skin(b, __file__, form)
    (dock_hand, rising_chains, star_anchor)[form - 1](s)
