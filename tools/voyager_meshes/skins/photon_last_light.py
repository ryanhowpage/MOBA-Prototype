"""Last Light (Flagship): Photon.

1, Hand Lamp: a lighthouse keeper in a navy greatcoat with two rows of brass
buttons, a peaked cap (_hat), a knitted scarf and a lit lamp on her belt
(_hand_lamp).
2, Lamp Room: the coat is a striped tower and the whole lamp room rides on her
back (_room) with its lens (_lens) and a weather vane (_vane).
3, Turning Beam: a tower of light. A great ring lens stands behind her (_room,
_lens) and a thin double beam turns round her head (_halo).
The coat's skirt is two panels (_skirt_f, _skirt_b) in every form.
"""

import math

import vm
from skinkit import Skin
from skins import _harbor as hb
from skins import _sea_life as sea
from skins.photon_anglers_light import BODY, SKIRT
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

NAVY, DEEP, BRASS = "2B4C7E", "17294A", "E0AC44"
RED, WHITE = "E0483C", "FBF7EC"
AMBER, GOLD, LIGHT = "FFC04A", "FFD060", "FFF2B8"
COAT = [53, 55, 56, 57] + list(range(58, 114)) + list(range(114, 157)) + list(range(167, 172)) + list(range(216, 220)) + [221, 222] + list(range(227, 231)) + list(range(233, 237)) + [238, 239, 215, 232]
YAWS = [18 * i for i in range(21)]


def sheet(pen, g, thick, paint, lining):
    out, inside = k.shell(g, thick)
    pen.add(out, paint)
    pen.add(inside, lining + "n")


STRIPE = .132


def rows(ys):
    """Heights from ys[0] down or up to ys[-1] with a pair at each edge of the stripes."""
    lo, hi = min(ys), max(ys)
    cuts = [(i * STRIPE) - .02 + d for i in range(-6, 9) for d in (-.006, .006)]
    out = sorted([y for y in cuts if lo + .012 < y < hi - .012] + list(ys))
    return out if ys[0] < ys[-1] else out[::-1]


def line(pen, body, y, yaws, color, wide=.022, lift=.010, thick=.008):
    at = [body.around(a, y, lift) for a in yaws]
    pen.add(vm.ribbon([p for p, _ in at], [n for _, n in at], wide, thick), color)


def merge_paint(p, more=None):
    """Small default colors go on the painted surface: a form may have 24 at most."""
    flat = {"rgb:18222D": "18222D", "rgb:9A6A1C": "A87420", "rgb:F1ECDC": "F1ECDC", "rgb:E9C668": "E9C668"}
    base = p["role"].split("+")[0] if isinstance(p["role"], str) else ""
    if base in flat:
        p["role"] = "rgb:FFFFFF" + p["role"][len(base):]
        p["color"] = lambda co, c=sea.rgb(flat[base]): c
    if more:
        more(p)


def coat(s, paint, lining, edge, hem=-.43, collar=.822, shine="m"):
    """The long coat: body, standing collar, sleeves and two skirt panels."""
    t = s.on("torso")
    ys = (.09, .30, .50, .64, .72, .800)
    grid = lambda hs: [[BODY.around(a, y)[0] for y in hs] for a in YAWS]
    t.add(k.shell(grid(rows(ys) if paint is stripe else ys), .012)[0], paint)
    t.add(k.shell(grid((.09, .50, .800)), .012)[1], lining + "n")
    g = []
    for i in range(17):
        a = math.radians(lerp(32, 328, i / 16))
        d = Vector((math.sin(a), 0, math.cos(a)))
        g.append([Vector((d.x * r, y, d.z * r * .96 - .004)) for r, y in ((.168, .755), (.190, .785), (.206, collar - .012 * math.cos(a)))])
    sheet(t, g, .012, paint, lining)
    t.add(vm.tube([c[-1] for c in g], .007, 4), edge + shine)
    # Belt, with the team's light in it.
    line(t, BODY, .150, YAWS, lining, .062, .012, .012)
    line(t, BODY, .150, YAWS, "team", .024, .020)
    for arm in ("arm_l", "arm_r"):
        q = 1 if arm == "arm_l" else -1
        p = s.on(arm)
        spec = [(.075, .040, .050), (.050, .080, .086), (-.06, .096, .100), (-.20, .088, .094), (-.34, .086, .092), (-.470, .096, .102)]
        if paint is stripe:
            at = lambda y: next((lerp(a[1], b[1], (a[0] - y) / (a[0] - b[0])), lerp(a[2], b[2], (a[0] - y) / (a[0] - b[0]))) for a, b in zip(spec, spec[1:]) if b[0] <= y <= a[0])
            spec = [(y, *at(y)) for y in rows([v[0] for v in spec])]
        p.add(vm.loft([(y, a, b, 2.2) for y, a, b in spec], 16, cap0=.4, cap1=0), paint)
        p.add(vm.loft([(-.395, .100, .106, 2.2), (-.402, .108, .114, 2.2), (-.495, .114, .120, 2.2), (-.505, .106, .112, 2.2)], 16, cap0=0, cap1=0), edge if shine == "" else lining)
        p.add(vm.band(-.418, -.400, .109, .115, 2.2, .010, 18), edge + shine)
        p.add(vm.band(-.290, -.268, .089, .095, 2.2, .010, 18), "team")
    if hem:
        skirt(s, paint, lining, edge + shine, hem)


def panel(s, node):
    """(weights, yaws, fold) of a skirt panel: it hangs from its joint and gives way to the thighs."""
    b = s.b
    a0, a1 = (100, -100) if node == "_skirt_f" else (92, 268)
    dy = (b.mat(node).inverted() @ b.mat("hips") @ Vector((0, 0, 0))).y

    def share(co):
        return .55 * smoothstep(-.02, -.42, co.y - dy)
    w = vm.blend((vm.rigid(b.bone(node)), lambda co: 1 - share(co)),
                 (vm.rigid(b.bone("leg_l", "thigh")), lambda co: share(co) * smoothstep(-.12, .12, co.x)),
                 (vm.rigid(b.bone("leg_r", "thigh")), lambda co: share(co) * (1 - smoothstep(-.12, .12, co.x))))
    lift = 0.0 if node == "_skirt_f" else -.012
    return w, [lerp(a0, a1, i / 14) for i in range(15)], lambda a, y: lift + .012 * math.sin(math.radians(a) * 8 + .6) * smoothstep(.02, -.42, y)


def skirt(s, paint, lining, edge, hem):
    ys = [.135, .01, hem * .34, hem * .68, hem]
    for node in ("_skirt_f", "_skirt_b"):
        w, yaws, fold = panel(s, node)
        pen = s.on(node, w, "hips")
        grid = lambda hs: [[SKIRT.around(a, y, fold(a, y))[0] for y in hs] for a in yaws]
        pen.add(k.shell(grid(rows(ys) if paint is stripe else ys), .012)[0], paint if paint is not stripe else lambda co, d=(s.b.mat(node).inverted() @ s.b.mat("hips") @ Vector((0, 0, 0))).y: SKIRT_STRIPE((co[0], co[1] - d, co[2])))
        pen.add(k.shell(grid(ys[::2]), .012)[1], lining + "n")
        at = [SKIRT.around(a, hem + .055, fold(a, hem + .055) + .008) for a in yaws]
        pen.add(vm.ribbon([p for p, _ in at], [n for _, n in at], .024, .008), "team")
        pen.add(vm.tube([SKIRT.around(a, hem, fold(a, hem))[0] for a in yaws], .010, 4), edge)


# ------------------------------------------------------------------ 1, the keeper

def keeper(s):
    s.body(drop=COAT + [14, 15, 16] + list(range(32, 53)), change=lambda p: merge_paint(p, lambda q: hb.repaint("F4F0E4")(q) if q["i"] in (0, 17) else None))
    cloth = lambda co: sea.blend(sea.rgb(NAVY), sea.rgb(DEEP), .15 + .55 * max(0.0, math.sin(math.atan2(co[0], co[2]) * 8 + .6)) * smoothstep(.5, -.3, co[1]))
    coat(s, cloth, DEEP, BRASS, -.33, .800)
    t = s.on("torso")
    # Double breasted: a flap edge, two rows of buttons, wide lapels.
    for a in (-24, 24):
        for y in (.235, .335, .435, .535):
            p, n = BODY.around(a, y, .012)
            t.add(vm.moved(vm.ellipsoid(.019, .019, .010, 8, 4), k.place(p, n)), BRASS + "m")
    for q in (-1, 1):
        rows = []
        for y, a0, a1 in ((.755, 14, 44), (.66, 8, 50), (.60, 5, 34), (.565, 3, 12)):
            rows.append([BODY.around(q * lerp(a0, a1, j / 3), y, .020)[0] for j in range(4)])
        g = [[r[j] for r in rows] for j in range(4)]
        sheet(t, g if q > 0 else g[::-1], .010, "3D66A2", DEEP)
    line(t, BODY, .150, [-9, 0, 9], BRASS + "m", .070, .022, .012)
    # The scarf: two thick turns and an end down her back.
    knit = hb.stripes("F6E9C8", "D9563E", .055, 0)
    for y, r, z in ((.775, .176, .030), (.805, .168, .028)):
        pts = [Vector((math.sin(2 * math.pi * i / 18) * r, y + .010 * math.sin(4 * math.pi * i / 18 + y * 90), math.cos(2 * math.pi * i / 18) * r * .98)) for i in range(18)]
        t.add(k.sweep(pts, (0, 1, 0), k.ring_pts(z, z * .8, 7), close=True), knit)
    at = [(-.10, .78, -.155), (-.125, .72, -.215), (-.120, .58, -.232), (-.135, .44, -.236), (-.120, .33, -.240)]
    t.add(vm.ribbon(sea.smooth([Vector(p) for p in at], 2), [Vector((-.2, .1, -1))] * 9, .085, .020), hb.stripes("F6E9C8", "D9563E", .055, 1))
    cap(s)
    hand_lamp(s)


def cap(s):
    h = s.on("_hat")
    # Peaked keeper's cap: band, wide crown, shining peak.
    g = []
    for i in range(25):
        a = 2 * math.pi * i / 24
        f = math.cos(a)
        g.append([Vector((math.sin(a) * rx, y + f * lift, f * rz)) for rx, rz, y, lift in ((.176, .186, .070, .020), (.180, .190, .110, .020), (.216, .222, .168, .032), (.200, .206, .206, .034), (.110, .114, .222, .024), (.004, .004, .224, .020))])
    out, inside = k.shell(g, .008)
    h.add(out, hb.fade(DEEP, "35609C", .07, .20))
    band = [c[0].lerp(c[1], .5) for c in g]
    nrm = [Vector((p.x, 0, p.z)).normalized() for p in band]
    h.add(vm.ribbon([p + n * .008 for p, n in zip(band, nrm)], nrm, .046, .010), "10182A")
    h.add(vm.ribbon([p + n * .013 for p, n in zip(band, nrm)], nrm, .018, .010), "team")
    h.add(vm.tube([c[2] for c in g], .007, 4), BRASS + "m")
    peak = []
    for i in range(13):
        a = math.radians(lerp(-62, 62, i / 12))
        d = Vector((math.sin(a), 0, math.cos(a)))
        w = math.cos(a * 1.4)
        peak.append([Vector((d.x * (.178 + o * w), .082 + dy * w + .020 * d.z, d.z * (.188 + o * w))) for o, dy in ((0, 0), (.045, -.008), (.085, -.030))])
    out, inside = k.shell(peak, .010)
    h.add(vm.merge(out, inside), "0E1420")
    h.add(vm.tube([c[-1] for c in peak], .006, 4), BRASS + "m")
    # The badge: a little lighthouse on a brass oval.
    m = tr(0, .150, .222) @ rot(x=-12)
    h.add(vm.moved(vm.ellipsoid(.040, .034, .010, 12, 4), m), BRASS + "m")
    h.add(k.plate([(-.012, -.022), (.012, -.022), (.007, .012), (-.007, .012)], .012, .002), "FFFFFF", m @ tr(0, 0, .008), flat=True)
    h.add(vm.ellipsoid(.009, .009, .008, 6, 4), AMBER + "g", m @ tr(0, .018, .012))


def hand_lamp(s):
    p = s.on("_hand_lamp")
    p.add(vm.tube(sea.smooth([Vector(q) for q in ((0, .02, 0), (.05, .01, .0), (.085, -.045, 0))], 2), .009, 5), BRASS + "m")
    hb.lantern(p, tr(.090, -.315, 0), .235, AMBER, BRASS)
    pts = [Vector((.090 + math.cos(a) * .062, -.085 + math.sin(a) * .050, 0)) for a in [math.pi * i / 8 for i in range(9)]]
    p.add(vm.tube(pts, .007, 5), BRASS + "m")
    p.add(vm.torus(.088, .008, 14, 4), "team", tr(.090, -.292, 0))


# ------------------------------------------------------------------ 2, the lamp room

stripe = hb.stripes(WHITE, RED, STRIPE, 1, .02)
SKIRT_STRIPE = hb.stripes(WHITE, RED, STRIPE, 1, .02)


def lamp_room(s):
    s.body(drop=COAT, change=merge_paint)
    coat(s, stripe, "3A2A2E", GOLD, -.43)
    t = s.on("torso")
    # Doorway and little windows up the front of the tower.
    for a, y, h in ((0, .40, .085), (0, .60, .060)):
        p, n = BODY.around(a, y, .010)
        window(t, k.place(p, n), h, "FFE9A0", GOLD)
    for node, spots in (("_skirt_f", ((38, -.12), (-38, -.12))), ("_skirt_b", ((180, -.16),))):
        w, _, fold = panel(s, node)
        inv = s.b.mat(node).inverted() @ s.b.mat("hips")
        for a, y in spots:
            p, n = SKIRT.around(a, y, fold(a, y) + .010)
            window(s.on(node, w), inv @ k.place(p, n), .070, "FFE9A0", GOLD)
    # Straps that carry it all.
    for q in (-1, 1):
        pts = sea.smooth([Vector((x * q, y, z)) for x, y, z in ((.10, .40, -.215), (.125, .70, -.195), (.120, .815, -.04), (.125, .75, .165), (.120, .55, .212), (.135, .30, .212), (.19, .22, .16))], 2)
        nn = [Vector((0, 0, -1)), Vector((0, .3, -1)), Vector((0, .8, -.6)), Vector((0, 1, 0)), Vector((0, 1, .1)), Vector((0, .7, .7)), Vector((0, .2, 1))] + [Vector((0, 0, 1))] * 4 + [Vector((.5 * q, 0, 1))] * 2
        t.add(vm.ribbon(pts, [v.normalized() for v in nn[:len(pts)]], .046, .014), "6A3A26")
        t.add(k.bar(.060, .044, .016), GOLD + "m", tr(.120 * q, .55, .222), flat=True)
    room(s)
    barrel(s, stripe_z(WHITE, RED))
    gallery_hat(s)


def window(pen, m, h, glow, frame):
    w = h * .55
    o = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h * .20), (w * .30, h * .42), (0, h / 2), (-w * .30, h * .42), (-w / 2, h * .20)]
    pen.add(k.plate([(x * 1.45, y * 1.28) for x, y in o], .014, .003), frame + "m", m, flat=True)
    pen.add(k.plate(o, .024, .002), glow + "g", m, flat=True)


def stripe_z(a, b):
    return hb.stripes(a, b, .052, 2)


def barrel(s, paint, segs=12):
    """The rifle's barrel sleeved like a tower, between its brass rings."""
    p = s.on("_rifle")
    for z0, z1 in ((.330, .462), (.500, .632), (.670, .782)):
        p.add(vm.moved(vm.lathe([(.060, 0), (.072, .006), (.072, z1 - z0 - .006), (.060, z1 - z0)], segs), tr(0, .02, z0) @ rot(x=90)), paint)


def gallery_hat(s):
    h = s.on("_hat")
    # The helmet's own little lamp gets a red roof and a rail.
    h.add(vm.lathe([(.105, .215), (.098, .228), (.050, .265), (.0, .280)], 10), RED, tr(0, 0, -.01), flat=True)
    h.add(vm.moved(vm.torus(.168, .010, 22, 4), vm.scl(1, 1, 1.05)), "team", tr(0, .115, -.004))
    h.add(vm.moved(vm.torus(.165, .016, 22, 5), vm.scl(1, 1, 1.05)), RED, tr(0, .090, -.004))


def room(s):
    r = s.on("_room")
    c = tr(0, 0, -.16) @ rot(y=22.5)
    r.add(vm.lathe([(.035, -.235), (.075, -.200), (.125, -.080), (.215, .005), (.232, .020)], 8), WHITE, c, flat=True)
    r.add(vm.lathe([(.080, -.205), (.092, -.170), (.108, -.130), (.100, -.128)], 8, False, False), RED, c, flat=True)
    r.add(vm.lathe([(.232, .018), (.246, .022), (.246, .044), (.150, .046)], 8), "3A424C", c, flat=True)
    # The gallery's rail.
    posts = [vm.moved(vm.cylinder(.0065, .0065, .098, 4), rot(y=45 * i) @ tr(.232, .090, 0)) for i in range(8)]
    r.add(vm.merge(*posts), GOLD + "m", c)
    for y, th in ((.138, .0085), (.095, .005)):
        r.add(vm.torus(.232, th, 8, 4), GOLD + "m", c @ tr(0, y, 0))
    # Low wall, team light on its sill, the glass and its bars.
    r.add(vm.lathe([(.172, .044), (.172, .128), (.160, .128)], 8, False, False), RED, c, flat=True)
    r.add(vm.torus(.174, .011, 8, 4), "team", c @ tr(0, .136, 0))
    r.add(vm.lathe([(.160, .130), (.160, .455)], 8, False, False), "FFC860c", c, flat=True)
    bars = [vm.moved(k.bar(.013, .330, .013), rot(y=45 * i) @ tr(.166, .292, 0)) for i in range(8)]
    r.add(vm.merge(*bars), "F4EEDC", c)
    for y in (.292,):
        r.add(vm.torus(.166, .006, 8, 4), "F4EEDC", c @ tr(0, y, 0))
    # The roof.
    r.add(vm.lathe([(.150, .452), (.208, .455), (.212, .474), (.190, .488), (.150, .556), (.082, .610), (.050, .622)], 8), RED, c, flat=True)
    r.add(vm.torus(.200, .008, 8, 4), "team", c @ tr(0, .490, 0))
    ribs = [vm.moved(vm.tube([Vector((.196, .488, 0)), Vector((.156, .558, 0)), Vector((.086, .614, 0))], .008, 4), rot(y=45 * i)) for i in range(8)]
    r.add(vm.merge(*ribs), GOLD + "m", c)
    r.add(vm.lathe([(.056, .612), (.060, .630), (.040, .650), (.052, .672), (.040, .700), (.010, .712), (.008, .745)], 10), GOLD + "m", c)
    lens(s, 1.0)
    v = s.on("_vane")
    v.add(vm.tube([Vector((0, 0, -.105)), Vector((0, 0, .105))], .006, 4), GOLD + "m")
    v.add(k.plate([(.090, -.026), (.145, 0), (.090, .026)], .010, .002), GOLD + "m", rot(y=-90), flat=True)
    v.add(k.plate([(-.090, .0), (-.135, -.035), (-.150, -.030), (-.130, .0), (-.150, .030), (-.135, .035)][::-1], .010, .002), GOLD + "m", rot(y=-90), flat=True)
    # A whale for a vane.
    o = [(.070, .020), (.060, .050), (.020, .062), (-.030, .045), (-.062, .050), (-.080, .078), (-.076, .044), (-.060, .026), (-.030, .012), (.040, .010)]
    v.add(k.plate(o, .012, .002), "3A424C", rot(y=-90), flat=True)


def lens(s, size):
    """A lighthouse's lens: a lit heart in stacked rings of glass, a bull's eye on four sides."""
    p = s.on("_lens")
    f = size
    p.add(vm.ellipsoid(.040 * f, .062 * f, .040 * f, 10, 6), "FFE9A0g")
    for y, r in ((-.105, .070), (-.075, .086), (-.045, .096), (.045, .096), (.075, .086), (.105, .070)):
        p.add(vm.torus(r * f, .0075 * f, 14, 4), "FFE9A0g", tr(0, y * f, 0))
    p.add(vm.lathe([(.062 * f, -.120 * f), (.094 * f, -.050 * f), (.098 * f, 0), (.094 * f, .050 * f), (.062 * f, .120 * f)], 14, False, False), "FFE09Aa")
    for i in range(4):
        m = rot(y=90 * i) @ tr(0, 0, .100 * f) @ rot(x=90)
        for r in (.018, .036):
            p.add(vm.torus(r * f, .0055 * f, 12, 4), GOLD + "m", m)


# ------------------------------------------------------------------ 3, the turning beam

beam_tower = hb.fade("FFDE96", "FFF6DE", .08, .45)


def light_skirt(s):
    """The skirt is a lens: lit glass between gold ribs, cut across by rings."""
    hem = -.43
    for node in ("_skirt_f", "_skirt_b"):
        w, yaws, fold = panel(s, node)
        pen = s.on(node, w, "hips")
        ys = (.135, .01, -.13, -.28, hem)
        g = [[SKIRT.around(a, y, fold(a, y))[0] for y in ys] for a in yaws]
        out, inside = k.shell(g, .010)
        pen.add(out, "FFB43Cg")
        pen.add(inside, "B8842An")
        for i in range(1 if node == "_skirt_f" else 0, 15, 2):
            pen.add(vm.tube([SKIRT.around(yaws[i], y, fold(yaws[i], y) + .003)[0] for y in ys[::2]], .011, 4), "FFF3D2")
        for y, r in ((-.03, .008), (-.17, .008), (-.29, .008), (hem, .013)):
            pen.add(vm.tube([SKIRT.around(a, y, fold(a, y) + .002)[0] for a in yaws], r, 4), GOLD + "m")
        at = [SKIRT.around(a, hem + .055, fold(a, hem + .055) + .012) for a in yaws]
        pen.add(vm.ribbon([p for p, _ in at], [n for _, n in at], .056, .010), "FFF3D2")
        at = [SKIRT.around(a, hem + .055, fold(a, hem + .055) + .017) for a in yaws]
        pen.add(vm.ribbon([p for p, _ in at], [n for _, n in at], .026, .008), "team")


def turning_beam(s):
    s.body(drop=COAT + list(range(32, 53)) + [14, 15, 16], change=merge_paint)
    coat(s, beam_tower, "B8842A", GOLD, None, .850)
    t = s.on("torso")
    # Lit windows climbing round the tower like its stair.
    for i in range(5):
        a, y = -144 + i * 72, .24 + .085 * i
        if y < .72:
            p, n = BODY.around(a, y, .010)
            window(t, k.place(p, n), .066, "FFE9A0", GOLD)
    light_skirt(s)
    for i in range(10):
        t.add(vm.tube([BODY.around(36 * i + 18, y, .014)[0] for y in (.18, .40, .62, .74)], .009, 4), GOLD + "m")
    # Prisms set in the shoulders, open like a lens.
    for arm, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(arm)
        for i in range(4):
            m = tr(.030 * q, .070 - .050 * i, 0) @ rot(z=(-26 - 8 * i) * q)
            r = .098 + .017 * i
            p.add(vm.lathe([(r, 0), (r + .026, -.012), (r + .018, -.030), (r - .004, -.022)], 12, False, False), "FFE6A0" if i % 2 else "FFF3D2", m, flat=True)
        p.add(vm.torus(.166, .009, 16, 4), "team", tr(.030 * q, -.100, 0) @ rot(z=-50 * q))
        p.add(vm.ellipsoid(.055, .036, .055, 10, 6), "FFE9A0g", tr(.026 * q, .078, 0) @ rot(z=-22 * q))
    crown(s)
    great_lens(s)
    halo(s)
    barrel(s, lambda co: sea.rgb("FFF4D0"))
    g = s.on("_rifle")
    for z, r in ((.845, .112), (.875, .128), (.905, .112)):
        g.add(vm.torus(r, .008, 18, 4), "FFE9A0g" if r > .12 else GOLD + "m", tr(0, .02, z) @ rot(x=90))


def crown(s):
    """The tower's gallery round the top of the helmet, and a lit flame on top."""
    h = s.on("_hat")
    c = tr(0, 0, -.004)
    h.add(vm.lathe([(.166, .098), (.186, .112), (.186, .126), (.150, .130)], 20), GOLD + "m", c)
    h.add(vm.torus(.187, .009, 22, 4), "team", c @ tr(0, .119, 0))
    h.add(vm.lathe([(.060, .220), (.082, .236), (.082, .248), (.050, .252)], 12), GOLD + "m", c)
    h.add(vm.lathe([(.036, .248), (.050, .275), (.040, .300), (.0, .345)], 8), "FFE9A0g", c, flat=True)
    for i in range(6):
        h.add(vm.tube([Vector((.180, .126, 0)), Vector((.172, .185, 0)), Vector((.132, .222, 0)), Vector((.078, .240, 0))], .0085, 4), GOLD + "m", c @ rot(y=60 * i + 30))


def great_lens(s):
    """A ring lens standing behind her like the sun behind a tower."""
    r = s.on("_room")
    m = tr(0, .300, -.085) @ rot(x=90)
    for i, (rad, th) in enumerate(((.175, .010), (.245, .009), (.315, .010))):
        r.add(vm.torus(rad, th, 22, 4), ("FFE9A0g", GOLD + "m", "FFE9A0g")[i], m)
    r.add(vm.torus(.352, .013, 26, 4), GOLD + "m", m)
    r.add(vm.torus(.372, .007, 26, 4), "team", m)
    for a, b in ((.185, .236), (.255, .306)):
        r.add(vm.lathe([(a, -.006), (b, .006)], 26, False, False), "FFE09Aa", m)
    for i in range(12):
        long = i % 3 == 0
        r.add(k.plate([(-.013, 0), (.013, 0), (0, .105 if long else .058)], .010, .002), GOLD + "m", tr(0, .300, -.085) @ rot(z=30 * i) @ tr(0, .366, 0), flat=True)
    for i in range(8):
        r.add(vm.tube([Vector((0, .09, 0)), Vector((0, .345, 0))], .0055, 4), GOLD + "m", tr(0, .300, -.090) @ rot(z=45 * i + 22.5))
    r.add(vm.tube([Vector((0, .10, .02)), Vector((0, .20, -.06)), Vector((0, .30, -.09))], .022, 6), GOLD + "m")
    lens(s, .62)


def halo(s):
    p = s.on("_halo")
    p.add(vm.torus(.236, .0075, 30, 4), "FFE9A0g", tr(0, .080, 0))
    # Two thin beams, brightest at the lamp: thin haze.
    for q in (-1, 1):
        m = tr(0, .080, 0) @ rot(z=-90 * q)
        p.add(vm.lathe([(.008, .235), (.032, .600)], 8, False, False), "FFE09Aa", m)
        p.add(vm.ellipsoid(.026, .026, .026, 8, 5), "FFE9A0g", tr(.236 * q, .080, 0))


def build(b, form=1):
    s = Skin(b, __file__, form)
    (keeper, lamp_room, turning_beam)[form - 1](s)
