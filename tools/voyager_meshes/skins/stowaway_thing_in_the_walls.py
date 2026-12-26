"""Thing In The Walls (Flagship): Stowaway.

Form 1, Crayon Monster: a kid's drawing come alive, white paper scribbled over
in fat wax lines, with two crayons for knives. Form 2, Luggage Beast: a beast
of lost suitcases whose head is an open one full of teeth. Form 3, Tall Smile:
a black shadow with a wide white smile, and closet doors for ribs.

Pivots of its own (entities/models/skins/stowaway_thing_in_the_walls.gd):
`_face`, `_jaw`, `_doors_l` and `_doors_r`.
"""

import math

import vm
from skinkit import Skin, curve
from skins import _court as court
from skins import _night as night
from skins import _sky as sky
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

PAPER, WAX = "F7F2E3", "232128"


# ------------------------------------------------------------------ 1: Crayon Monster

def wob(i, a=.006):
    return a * math.sin(i * 2.7) + a * .7 * math.sin(i * 1.3 + 2)


def scribble(pen, c, r, color, y0, y1, a0=-180, a1=180, passes=9, fat=.010, lift=.004, seed=0):
    """One fat crayon line going to and fro over an ellipsoid (middle c, radii
    r) between angles a0 and a1, from pitch y0 to y1 (degrees)."""
    pts, n = [], 13
    for j in range(passes):
        for i in range(n):
            t = i / (n - 1)
            t = t if j % 2 == 0 else 1 - t
            a = math.radians(lerp(a0, a1, t) + 5 * math.sin(j * 3.1 + seed))
            e = math.radians(lerp(y0, y1, (j + i / (n - 1)) / passes) + 4 * math.sin(i * 1.9 + j * 2.3 + seed))
            pts.append(Vector((c[0] + math.sin(a) * math.cos(e) * (r[0] + lift), c[1] + math.sin(e) * (r[1] + lift), c[2] + math.cos(a) * math.cos(e) * (r[2] + lift))))
    pen.add(vm.tube(pts, fat, 4), color + "n")


def outline(pen, pts, fat=.011, color=WAX, close=False):
    """A line as a small hand draws it: never quite straight, never one width."""
    pts = [Vector(p) + Vector((wob(i), wob(i + 5), 0)) for i, p in enumerate(pts)]
    if close:
        pts.append(pts[0])
    pen.add(vm.tube(pts, fat, 5, [fat * (1 + .35 * math.sin(i * 1.7)) for i in range(len(pts))]), color + "n")


def crayon(s, node, wax, dark):
    """A crayon as long as a knife, held like one."""
    pen = s.on(node)
    pen.add(vm.moved(vm.cylinder(.031, .031, .40, 12), tr(0, -.315, .008)), wax)
    pen.add(vm.lathe([(.031, -.312), (.027, -.330), (.010, -.442), (.0, -.452)], 12), dark, tr(0, 0, .008))
    for y in (.050, -.255):
        pen.add(vm.moved(vm.torus(.032, .0045, 14, 4), tr(0, y, .008)), WAX)
    pen.add(vm.moved(vm.cylinder(.0335, .0335, .060, 12), tr(0, -.222, .008)), PAPER)
    pen.add(vm.moved(vm.torus(.034, .005, 14, 4), tr(0, -.160, .008)), WAX)


def crayon_monster(s):
    b = s.b
    purple, orange, blue, yellow, red, green = "7A45E6", "FF8A1F", "2F86F0", "FFC928", "E8433A", "3DB35A"
    change = night.repaint(s, {"837F8D": PAPER, "7A5890": PAPER, "2B2433": PAPER}, {"hull": PAPER})
    s.body(keep=[0, 11, 12, 15, 30, 31, 66, 75, 87, 98, 162, 163], change=change)
    # The body: a paper egg, scribbled over.
    t = s.on("torso")
    c, r = (0, .265, 0), (.225, .375, .180)
    t.add(vm.ellipsoid(*r, 28, 18), PAPER, tr(*c))
    scribble(t, c, r, purple, 62, -58, 42, 318, 15, .0125)
    scribble(t, c, r, "9B6BFF", 40, -40, 60, 300, 7, .009, .012, 2)
    # Its belly is a spiral, because bellies are.
    pts = []
    for i in range(44):
        a, q = i * .46, .012 + .0032 * i
        x, y = math.sin(a) * q * 1.0, math.cos(a) * q * 1.05
        pts.append(Vector((x + wob(i, .003), .20 + y, r[2] * math.sqrt(max(0, 1 - (x / r[0]) ** 2 - ((y - .065) / r[1]) ** 2)) + .008)))
    t.add(vm.tube(pts, .0105, 5), orange)
    for i in range(5):  # buttons, or teeth marks
        t.add(night.dome(.020, .5, 10, 2), (red, yellow, blue)[i % 3], tr(lerp(-.09, .09, i / 4), .455 + .012 * (i % 2), .152 - .05 * abs(i - 2) / 2) @ rot(x=-22))
    # Paper spikes down the back, each with its own color and a black edge.
    for i in range(6):
        e = math.radians(lerp(72, -42, i / 5))
        p = Vector((wob(i, .01), c[1] + math.sin(e) * r[1], -math.cos(e) * r[2]))
        m = k.place(p, (0, math.sin(e) * .6 + .25, -math.cos(e))) @ rot(x=90)
        tall = .135 - .05 * abs(i - 2) / 3
        q = [(-.055, -.02), (.055, -.02), (.008, tall)]
        t.add(vm.slab(q, .020, 0), (orange, yellow, green, blue, red, orange)[i], m @ rot(y=90), flat=True)
        outline(s.on("torso"), [m @ rot(y=90) @ Vector((x, y, 0)) for x, y in ((-.055, -.02), (-.025, tall * .5), (.008, tall), (.034, tall * .45), (.055, -.02))], .0075)
    s.band("torso", (0, .045, 0), .218, (1, .80), thick=.021)
    s.band("torso", (0, .520, 0), .182, (1, .82), thick=.015)
    # Arms, hands and legs, scribbled round.
    for arm in ("arm_l", "arm_r"):
        w = night.bones(b, arm)
        pen, n = s.on(arm, weights=vm.split(w[0], w[1], -.29, .05)), 60
        coil = lambda q, y0, y1, turns: [Vector((math.sin(i / n * turns * 2 * math.pi) * (q + wob(i, .003)), lerp(y0, y1, i / n) + wob(i, .004), math.cos(i / n * turns * 2 * math.pi) * (q + wob(i, .003)))) for i in range(n + 1)]
        pen.add(vm.tube(coil(.061, .02, -.44, 9), .0120, 4), blue + "n" if arm == "arm_l" else green + "n")
        pen.add(vm.ellipsoid(.078, .070, .080, 14, 9), PAPER, tr(0, .005, 0))
        s.band(arm, (0, -.445, 0), .060, thick=.011)
    for hand, side in (("hand_l", 1), ("hand_r", -1)):
        pen = s.on(hand)
        for z in (-.030, .0, .030):
            pen.add(vm.lathe([(.014, 0), (.0, .058)], 6), yellow, tr(.050 * side, -.020, z) @ rot(z=-115 * side))
    for leg in ("leg_l", "leg_r"):
        w = night_leg(b, leg)
        pen = s.on(leg, weights=w)
        pts = []
        for i in range(61):
            a, y = i / 60 * 8 * 2 * math.pi, lerp(-.03, -.58, i / 60)
            q = lerp(.088, .066, i / 60) + wob(i, .003)
            pts.append(Vector((math.sin(a) * q, y + wob(i, .004), math.cos(a) * q + .100 * math.exp(-((y + .33) / .20) ** 2))))
        pen.add(vm.tube(pts, .0130, 4), purple + "n" if leg == "leg_l" else orange + "n")
        # Big flat feet with three toes.
        for x in (-.040, .0, .040):
            pen.add(vm.ellipsoid(.026, .030, .038, 10, 6), PAPER, tr(x, -.690, .165))
            pen.add(vm.lathe([(.016, 0), (.0, .045)], 6), WAX, tr(x, -.695, .190) @ rot(x=80))
        outline(pen, [Vector((math.sin(a) * .066, -.712, math.cos(a) * .118 + .050)) for a in [2 * math.pi * i / 16 for i in range(16)]], .0095, close=True)
    # The head: too big, as heads are.
    h = s.on("_face")
    c, r = (0, .055, -.030), (.205, .200, .185)
    h.add(vm.ellipsoid(*r, 28, 18), PAPER, tr(*c))
    scribble(h, c, r, purple, 78, -40, 52, 308, 13, .0125)
    scribble(h, c, r, purple, 80, 48, -52, 52, 5, .0125, .004, 3)
    ring = [Vector((math.sin(a) * .168, c[1] + .012 + math.cos(a) * .165, 0)) for a in [2 * math.pi * i / 26 for i in range(26)]]
    for p in ring:
        p.z = c[2] + r[2] * math.sqrt(max(0, 1 - (p.x / r[0]) ** 2 - ((p.y - c[1]) / r[1]) ** 2)) + .008
    outline(h, ring, .0105, close=True)
    s.band("_face", (0, .150, -.030), .182, (1, .90), (6, 0, 4), .012)
    # Two eyes that never met: one huge, one small.
    for x, y, q, look_at, col in ((.070, .100, .074, (.014, -.010), yellow), (-.082, .072, .047, (-.008, .010), "FFFFFF")):
        m = tr(x, y, c[2] + r[2] * math.sqrt(max(0, 1 - (x / r[0]) ** 2 - ((y - c[1]) / r[1]) ** 2)) + .002) @ rot(y=22 * (1 if x > 0 else -1), x=-12)
        h.add(night.dome(q, .42, 18, 4), "FFFFFFb", m)
        outline(h, [m @ Vector((math.cos(a) * q, math.sin(a) * q, .004)) for a in [2 * math.pi * i / 16 for i in range(16)]], .0095, close=True)
        h.add(night.dome(q * .40, .40, 12, 2), WAX, m @ tr(look_at[0], look_at[1], q * .34))
    # Stiff lashes on the big one.
    for i in range(4):
        a = math.radians(lerp(40, 120, i / 3))
        h.add(vm.tube([Vector((.070 + math.cos(a) * .074, .100 + math.sin(a) * .074, .148)), Vector((.070 + math.cos(a) * .115, .100 + math.sin(a) * .115, .150))], .007, 4), WAX)
    # A zigzag mouth, colored outside the lines.
    front = lambda x, y, q=.010: Vector((x, y, c[2] + r[2] * math.sqrt(max(0, 1 - (x / r[0]) ** 2 - ((y - c[1]) / r[1]) ** 2)) + q))
    jaw = s.on("_jaw", like="_face")
    for j in range(5):
        y = lerp(-.022, -.072, j / 4)
        jaw.add(vm.tube([front(lerp(-.115, .115, i / 10) * (1 - .09 * j), y - .020 * math.cos(math.pi * (i / 5 - 1)) * 0 - .030 * (1 - (i / 5 - 1) ** 2), .005) for i in range(11)], .0085, 4), red)
    zig = [front(lerp(-.135, .135, i / 14), -.012 - .034 * (1 - (i / 7 - 1) ** 2) + (.024 if i % 2 else -.014), .013) for i in range(15)]
    h.add(vm.tube(zig, .0105, 5), WAX)
    for i in range(1, 14, 2):
        a, q, d = zig[i - 1], zig[i], zig[i + 1]
        h.add(k.shard([a, q, d, a - Vector((0, 0, .008)), q - Vector((0, 0, .008)), d - Vector((0, 0, .008))], 0), "FFFFFFb", flat=True)
    # Horns, one straight, one bent, and three hairs.
    for side, pts in ((1, [(.105, .205, -.03), (.150, .275, -.03), (.160, .350, -.03)]), (-1, [(-.105, .205, -.03), (-.165, .250, -.03), (-.160, .320, -.03), (-.105, .345, -.03)])):
        p = curve([Vector(q) for q in pts], 3)
        n = len(p) - 1
        h.add(vm.tube(p, .03, 8, [lerp(.040, .006, i / n) for i in range(n + 1)]), orange)
        for i in range(1, n - 1, 2):
            h.add(vm.moved(vm.torus(lerp(.042, .008, i / n), .0065, 10, 4), k.place(p[i], p[i + 1] - p[i]) @ rot(x=90)), WAX)
    for x in (-.03, .0, .03):
        outline(h, [(x * .6, .245, -.03), (x * 1.4, .300, -.04), (x * 2.2, .335, -.03)], .008)
    crayon(s, "_knife_l", orange, "FFA850")
    crayon(s, "_knife_r", blue, "6BB0FF")


def night_leg(b, leg):
    """The rule the default body's own leg pieces use on these bent legs."""
    thigh, shin = b.bone(leg, "thigh"), next((i for i, q in enumerate(b.bones) if q["path"] == b.path(leg) and q["kind"] == "shin"), None)
    if shin is None:
        return thigh
    y = (b.mat(leg).inverted() @ Vector(b.bones[shin]["at"])).y
    return vm.split(thigh, shin, y, .05)


# ------------------------------------------------------------------ 2: Luggage Beast

def case(pen, m, w, h, d, color, strap="4A2C1C", metal="E8C274m", seam=True, straps=(-.27, .27), handle=True, corners=True):
    """A suitcase standing up: w wide, h tall, d deep, its lid facing +Z."""
    pen.add(k.block(w, h, d, min(w, h, d) * .13), color, m, flat=True)
    if seam:
        pen.add(k.block(w * 1.012, h * 1.012, .012, .003), "2A1C16", m, flat=True)
    for x in straps:
        pen.add(k.block(.030, h * 1.03, d * 1.045, .005), strap, m @ tr(x * w, 0, 0), flat=True)
        pen.add(k.block(.040, .034, .014, .004), metal, m @ tr(x * w, h * .12, d * .53), flat=True)
    if corners:
        for x in (1, -1):
            for y in (1, -1):
                pen.add(k.block(.040, .040, d * 1.05, .010), metal, m @ tr(x * (w / 2 - .014), y * (h / 2 - .014), 0), flat=True)
    if handle:
        pen.add(vm.tube([Vector(p) for p in ((-.045, h / 2, 0), (-.040, h / 2 + .030, 0), (.040, h / 2 + .030, 0), (.045, h / 2, 0))], .0095, 6), strap, m)


def tag(pen, m, color="F5E3B6"):
    pen.add(vm.tube([Vector((0, .055, -.006)), Vector((.003, .015, .004))], .0035, 4), "2A1C16", m)
    pen.add(k.shard([(x, y, z) for x, y in ((-.024, .005), (.0, .020), (.024, .005), (.024, -.065), (-.024, -.065)) for z in (0, .007)], 0), color, m, flat=True)
    for i in range(2):
        pen.add(k.bar(.030 - .010 * i, .006, .003), "7A3A26", m @ tr(0, -.016 - .020 * i, .009), flat=True)


def luggage_beast(s):
    b = s.b
    tan, teal, rust, mustard, plum = "B9763C", "2F8E92", "B4482C", "E3A72F", "6E3F78"
    change = night.repaint(s, {"8B8796": tan, "2B2433": "3A241A", "7A5890": tan, "C08A3C": mustard, "D6D2DE": "E8C274m", "E6E3EC": "D9DDE4m", "6E6A78": "8A6A44m"},
                           {"hull": "4A2F22", "var:_pad_mat": "FFC765bn"})
    s.body(keep=[0, 11, 12, 15, 30, 31, 34, 66, 75, 87, 98, 162, 163, "hook"], change=change)
    # The trunk is a trunk: one big tan case, its lid to the front.
    t = s.on("torso")
    case(t, tr(0, .285, .010) @ rot(z=2), .390, .530, .265, tan, handle=False)
    t.add(vm.moved(vm.tube([Vector(p) for p in ((-.06, 0, 0), (-.05, 0, .034), (.05, 0, .034), (.06, 0, 0))], .012, 6), tr(0, .300, .142)), "4A2C1C")
    for x in (-.105, .105):  # latches, lit from inside
        t.add(k.block(.050, .062, .016, .005), "E8C274m", tr(x, .405, .148), flat=True)
        t.add(k.block(.012, .030, .010, .002), "FFC765bn", tr(x, .402, .158), flat=True)
    # Old stickers from old trips.
    for x, y, q, col, inner in ((-.070, .175, .042, teal, "F5E3B6"), (.095, .170, .034, rust, mustard), (.020, .100, .030, mustard, plum)):
        t.add(night.disc(q, .008, 14), col, tr(x, y, .145), flat=True)
        t.add(sky.star(q * .62, .42, 5, .006), inner, tr(x, y, .151), flat=True)
    # Smaller cases strapped to its back, at angles.
    case(t, tr(-.050, .420, -.200) @ rot(z=9, y=180), .300, .200, .150, teal)
    case(t, tr(.050, .200, -.185) @ rot(z=-7, y=180), .260, .190, .130, rust, straps=(0,))
    t.add(vm.moved(vm.cylinder(.058, .058, .340, 14, .012), tr(.170, .575, -.165) @ rot(z=90)), plum)
    for x in (-.10, .10):
        t.add(vm.moved(vm.torus(.060, .009, 16, 5), tr(x, .575, -.165) @ rot(z=90)), "4A2C1C")
    s.light("torso", (-.050, .420, -.285), .170, (0, 0, 9), .040)
    s.band("torso", (0, .030, .008), .225, (1, .74), thick=.018)
    tag(t, tr(.190, .080, .110) @ rot(y=40, z=-8))
    tag(t, tr(-.185, .310, -.180) @ rot(y=200, z=10), "BFE6E0")
    # Shoulders: a hatbox on one, a small case on the other.
    a = s.on("arm_l")
    a.add(vm.moved(vm.cylinder(.112, .112, .120, 20, .010), tr(.030, .030, 0) @ rot(z=-18)), mustard)
    a.add(vm.moved(vm.cylinder(.118, .118, .040, 20, .008), tr(.044, .082, 0) @ rot(z=-18)), plum)
    a.add(vm.moved(vm.torus(.114, .009, 22, 5), tr(.024, .008, 0) @ rot(z=-18)), "team", ao=False)
    a = s.on("arm_r")
    case(a, tr(-.040, .030, 0) @ rot(z=16) @ rot(y=90), .210, .130, .150, teal, straps=(.0,), handle=False)
    a.add(k.block(.170, .022, .225, .004), "team", tr(-.030, .000, 0) @ rot(z=16), flat=True, ao=False)
    for arm, side, col, col2 in (("arm_l", 1, rust, teal), ("arm_r", -1, tan, mustard)):
        w = night.bones(b, arm)
        a = s.on(arm, weights=w[1])
        a.add(k.block(.125, .170, .130, .018, (1.12, 1.12)), col, tr(0, -.385, 0), flat=True)
        for y in (-.335, -.430):
            a.add(k.block(.138, .022, .143, .005), "4A2C1C", tr(0, y, 0), flat=True)
        a.add(k.block(.016, .050, .042, .004), "E8C274m", tr(.068 * side, -.385, 0), flat=True)
        s.on(arm, weights=w[0]).add(k.block(.105, .130, .110, .014), col2, tr(0, -.180, 0), flat=True)
    # Legs of stacked cases, and wheels, one of which always squeaks.
    for leg, side, c1, c2 in (("leg_l", 1, teal, tan), ("leg_r", -1, mustard, rust)):
        w = night_leg(b, leg)
        pen = s.on(leg, weights=w)
        case(pen, tr(0, -.150, .055) @ rot(x=-14), .165, .215, .170, c1, straps=(0,), handle=False)
        shin = max(w((0, -.60, 0)), key=lambda q: w((0, -.60, 0))[q])
        low = s.on(leg, weights=shin)
        case(low, tr(0, -.500, .050) @ rot(x=16), .150, .200, .150, c2, straps=(-.25, .25), handle=False)
        low.add(k.block(.150, .070, .250, .014), "4A2C1C", tr(0, -.660, .060), flat=True)
        for z in (-.045, .150):
            for x in (-.060, .060):
                low.add(vm.moved(vm.cylinder(.034, .034, .024, 12), tr(x, -.700, z) @ rot(z=90)), "2A1C16")
                low.add(vm.moved(vm.cylinder(.014, .014, .030, 8), tr(x, -.700, z) @ rot(z=90)), "E8C274m")
    # The head: an open case. Lid above, bottom below, teeth all round.
    h = s.on("_face")
    lid = tr(0, .115, .020) @ rot(x=-10)
    h.add(k.block(.400, .150, .330, .024), rust, lid, flat=True)
    h.add(k.block(.408, .018, .338, .004), "E8C274m", lid @ tr(0, -.068, 0), flat=True)
    h.add(k.block(.360, .012, .290, .003), "7C2F4E", lid @ tr(0, -.076, 0), flat=True)
    for x in (-.115, .115):
        h.add(k.block(.034, .160, .340, .006), "4A2C1C", lid @ tr(x, .002, 0), flat=True)
    for x in (1, -1):
        for z in (1, -1):
            h.add(k.block(.046, .158, .046, .010), "E8C274m", lid @ tr(.182 * x, 0, .146 * z), flat=True)
    h.add(k.block(.060, .014, .345, .004), "team", lid @ tr(0, .073, 0), flat=True, ao=False)
    h.add(k.block(.406, .020, .336, .004), "team", lid @ tr(0, -.030, 0), flat=True, ao=False)
    # Eyes: two brass portholes with a light behind, wide awake.
    for side in (1, -1):
        m = lid @ tr(.088 * side, .078, .118) @ rot(x=-26, y=12 * side)
        h.add(vm.lathe([(.0, -.02), (.060, -.02), (.064, .010), (.052, .020), (.0, .012)], 18), "E8C274m", m @ rot(x=90))
        h.add(night.dome(.050, .5, 16, 3), "FFD873g", m @ tr(0, 0, .014), ao=False)
        h.add(night.almond(.022, .070, .012, 6), "2A1C16", m @ tr(-.006 * side, -.004, .036), flat=True)
        # Handles for horns, still up.
        h.add(vm.tube(curve([Vector(p) for p in ((.150 * side, .180, -.02), (.215 * side, .235, -.02), (.235 * side, .310, .0), (.205 * side, .360, .03))], 3), .02, 8, night.spread([.026, .025, .024, .022, .020, .018, .015, .011, .005], 10)), "4A2C1C")
        h.add(vm.moved(vm.torus(.028, .008, 14, 5), k.place((.160 * side, .190, -.02), (.65 * side, .75, 0)) @ rot(x=90)), "E8C274m")
    jaw = s.on("_jaw", like="_face")
    low = tr(0, -.085, .012) @ rot(x=10)
    jaw.add(k.block(.380, .095, .315, .020), tan, low, flat=True)
    jaw.add(k.block(.388, .016, .322, .004), "E8C274m", low @ tr(0, .044, 0), flat=True)
    jaw.add(k.block(.340, .012, .280, .003), "5C1F3A", low @ tr(0, .050, 0), flat=True)
    # A striped sock for a tongue.
    jaw.add(vm.ribbon(curve([Vector(p) for p in ((.02, -.020, .02), (.025, -.022, .13), (.035, -.055, .195), (.045, -.140, .200))], 4), [(0, 1, .1)] * 5 + [(0, .8, .6)] * 4 + [(0, .1, 1)] * 4, .085, .022), lambda co: sky.mix("F5E3B6", rust, 1.0 if math.sin((co[2] - co[1]) * 95) > 0 else 0.0))
    for upper, pen, m, n, y in ((True, h, lid, 7, -.080), (False, jaw, low, 6, .054)):
        for i in range(n):
            x = lerp(-.165, .165, (i + (0 if upper else 0)) / (n - 1))
            pen.add(vm.lathe([(.024, 0), (.018, .030), (.0, .064 if upper else .050)], 5), "FFF7E0", m @ tr(x, y, .150) @ rot(z=180 if upper else 0) @ rot(y=20), flat=True)
        for side in (1, -1):
            for z in (.075, .0, -.075):
                pen.add(vm.lathe([(.022, 0), (.0, .046)], 5), "FFF7E0", m @ tr(.172 * side, y, z) @ rot(z=180 if upper else 0), flat=True)
    # Dark throat behind the teeth, over the sealed visor.
    h.add(vm.ellipsoid(.135, .090, .110, 16, 10), "1C0C16", tr(0, .015, -.020))
    tag(h, tr(.205, .120, -.060) @ rot(y=85))
    tag(h, tr(-.120, .010, -.155) @ rot(y=180, z=8), "BFE6E0")


# ------------------------------------------------------------------ 3: Tall Smile

def door(pen, m, w, h, color, knob, side):
    """A paneled door hinged at x = 0, reaching w toward -side."""
    c = m @ tr(-side * w / 2, 0, 0)
    pen.add(k.block(w, h, .022, .004), color, c, flat=True)
    for y in (-.23, .23):
        for q, d in ((1.0, .006), (.82, .010)):
            pen.add(k.block(w * .70 * q, h * .36 * q, d, .002), (lambda co, a=color, z=q: sky.mix(a, "120B1C", .45 if z == 1.0 else .0)), c @ tr(0, y * h, .012), flat=True)
    pen.add(vm.ellipsoid(.0115, .0115, .0115, 8, 6), knob, c @ tr(-side * w * .36, 0, .022))


def tall_smile(s):
    b = s.b
    black, deep, ghost = "120D20", "0A0714", "3A2C66"
    dark = lambda y0, y1: sky.fade("0A0714", "2A2050", y0, y1)
    change = night.repaint(s, {"8B8796": deep, "2B2433": deep, "7A5890": black}, {"hull": dark(-.9, .6)})
    s.body(keep=[0, 11, 12, 15, 30, 31, 34, 66, 75, 87, 98, 162, 163], change=change)
    t = s.on("torso")
    # A narrow chest, hollow and lit from within.
    t.add(vm.loft([(.700, .070, .070, 2.0, 0, 0), (.640, .150, .105, 2.2, 0, 0), (.540, .182, .122, 2.4, 0, 0), (.330, .165, .116, 2.4, 0, 0), (.080, .135, .100, 2.2, 0, 0), (-.060, .150, .112, 2.2, 0, 0)], 24), dark(.0, .66))
    t.add(k.block(.285, .440, .030, .008), "FFE4A0g", tr(0, .350, .098), flat=True, ao=False)
    cream, frame = "F4ECD8", "5B3A2A"
    # The frame: posts and rails, so the doors have something to hang on.
    for x in (-.155, .155):
        t.add(k.block(.022, .475, .040, .004), frame, tr(x, .350, .108), flat=True)
    for y in (.590, .427, .277, .115):
        t.add(k.block(.325, .020, .040, .004), frame, tr(0, y, .108), flat=True)
    tones = (("4F86B8", "B8503C"), ("E0A93E", "5E8E62"), ("A9608E", "E4DCC4"))
    for i in range(3):
        for side, node in ((1, "_doors_l"), (-1, "_doors_r")):
            w = .148 - .012 * i
            door(s.on("%s[%d]" % (node, i)), tr(0, 0, .012), w - .004, .136, tones[i][0 if side > 0 else 1], "FFD873b", side)
            # Real ribs curl round from the back to every door.
            y = .5 - .15 * i
            pts = [Vector((side * math.sin(a) * (.196 - .012 * i), y + .030 * math.cos(a) * 0 + .018 * math.sin(a), math.cos(a) * .140)) for a in [math.radians(lerp(178, 42, j / 9)) for j in range(10)]]
            t.add(vm.tube(pts, .013, 6, [.009 + .006 * math.sin(math.pi * j / 9) for j in range(10)]), "E9E0CC")
    # On its back, one tall closet door, shut, with light under it.
    m = tr(0, .330, -.170) @ rot(y=180)
    t.add(k.block(.300, .600, .030, .006), frame, m, flat=True)
    t.add(k.block(.250, .550, .034, .005), "FFE4A0g", m @ tr(0, -.006, .001), flat=True, ao=False)
    t.add(k.block(.232, .520, .044, .005), cream, m @ tr(0, .006, .004), flat=True)
    for y, q in ((.135, .20), (-.115, .24)):
        t.add(k.block(.170, q, .012, .003), "CDBFA2", m @ tr(0, y, .026), flat=True)
        t.add(k.block(.135, q - .035, .016, .003), cream, m @ tr(0, y, .028), flat=True)
    t.add(vm.ellipsoid(.016, .016, .016, 10, 6), "E8C274m", m @ tr(-.095, .005, .042))
    s.light("torso", (0, .330 + .235, -.196), .110, (0, 0, 0), .024)
    s.band("torso", (0, .035, 0), .150, (1, .76), thick=.019)
    s.band("torso", (0, .672, 0), .118, (1, .80), thick=.014)
    # Rags of shadow from the shoulders and hips.
    rag = lambda u: .36 * abs(math.sin(u * math.pi * 7)) + .16 * abs(math.sin(u * math.pi * 12 + 1))
    night.capelet(s, .700, .440, (.115, .100), (.290, .215), sky.fade("0A0714", "2A2050", .44, .66), ghost, None, folds=8, deep=.014, nu=56, nv=5, hem=rag, a0=48, a1=312, team=.42)
    tarp = s.on("_tarp", weights=sky.follow(b, "_tarp", "torso", -.52, -.1, .4), like="torso")
    at = sky.hang(118, 242, .12, -.56, (.170, .135), (.330, .330), 4, .020, rag, .8)
    sky.cloth(tarp, at, 40, 7, sky.fade("05030A", "2A2050", -.5, .1), ghost, None, sides=False)
    tarp.add(sky.strip(at, .08, .92, .24, .275, 24), "team", ao=False)
    # The head: a tall egg, split by the smile.
    h = s.on("_face")
    c, r = (0, .080, -.010), (.158, .238, .160)
    h.add(vm.ellipsoid(*r, 28, 20), sky.fade("0A0714", "33275E", -.25, .24), tr(*c))
    front = lambda x, y, q=.004: Vector((x, y, c[2] + r[2] * math.sqrt(max(0, 1 - (x / r[0]) ** 2 - ((y - c[1]) / r[1]) ** 2)) + q))
    import bmesh
    n = 18
    grin = lambda u, v: front(u * .150, .004 + .135 * abs(u) ** 1.8 + lerp(-1, 1, v) * (.070 * (1 - abs(u) ** 2.2) + .002), .006)
    bm = bmesh.new()
    g = [[bm.verts.new(grin(i / n * 2 - 1, j / 5)) for j in range(6)] for i in range(n + 1)]
    for a, q in zip(g, g[1:]):
        for j in range(5):
            bm.faces.new((a[j], q[j], q[j + 1], a[j + 1]))
    h.add(bm, "FFF6E2g", ao=False)
    for i in range(1, 10):  # teeth: too many, too even
        u = i / 5 - 1
        h.add(vm.tube([grin(u, v / 4) + Vector((0, 0, .003)) for v in range(5)], .0036, 4), deep + "n")
    h.add(vm.tube([grin(i / n * 2 - 1, .5) + Vector((0, 0, .003)) for i in range(n + 1)], .0036, 4), deep + "n")
    for side in (1, -1):
        p = front(.062 * side, .165, -.002)
        h.add(night.dome(.028, .3, 14, 2), "05030A", k.place(p, (.40 * side, .35, 1)))
        h.add(vm.ellipsoid(.0135, .0135, .010, 10, 6), "FFF6E2g", tr(p.x, p.y, p.z + .008), ao=False)
    # Its crown bends over at the top, as if it had to stoop under a ceiling.
    pts = curve([Vector(p) for p in ((0, .200, -.012), (.004, .300, -.018), (.030, .372, -.030), (.085, .400, -.030), (.125, .372, -.020))], 4)
    h.add(vm.tube(pts, .05, 14, night.spread([.118, .112, .088, .058, .034, .016, .003], len(pts))), "33275E")
    for x, z, long in ((-.05, .05, .16), (.06, -.05, .13), (-.02, -.09, .19)):
        h.add(vm.tube(curve([Vector((x, .24, z)), Vector((x * 1.8, .24 + long * .7, z * 1.4)), Vector((x * 3.0, .24 + long, z * 1.2))], 3), .01, 5, night.spread([.020, .013, .002], 7)), "2A2050")
    s.band("_face", (.006, .310, -.018), .108, (1, 1), (0, 0, -8), .012)
    # Hands with fingers that go on too long, round a pair of iron door keys.
    for hand, node, side in (("hand_l", "_knife_l", 1), ("hand_r", "_knife_r", -1)):
        pen = s.on(hand)
        for i, z in enumerate((.042, .014, -.014, -.042)):
            long = (.20, .25, .24, .18)[i]
            pen.add(vm.tube(curve([Vector(p) for p in ((.044 * side, -.010, z), (.082 * side, -.075, z * 1.3), (.070 * side, -.075 - long * .55, z * 1.7), (.020 * side, -.075 - long, z * 1.6))], 3), .01, 5, [.017, .016, .014, .015, .012, .010, .011, .008, .005, .002]), "2A2050")
        key = s.on(node)
        key.add(vm.moved(vm.cylinder(.013, .013, .50, 10), tr(0, -.440, .010)), "C9B48Am")
        for y, q in ((.018, .022), (-.120, .020), (-.300, .018)):
            key.add(vm.moved(vm.torus(q, .007, 12, 5), tr(0, y, .010)), "C9B48Am")
        for x, y in ((0, .108), (-.034, .062), (.034, .062)):
            key.add(vm.moved(vm.torus(.030, .009, 14, 5), tr(0, y - .012, .010 + x) @ rot(z=90)), "C9B48Am")
        for y, long in ((-.330, .085), (-.375, .055), (-.418, .095)):
            key.add(k.block(.014, .028, long, .003), "FFF0C8b", tr(0, y, .020 + long / 2), flat=True)
    # Thin ankles, team light at the knees.
    for leg in ("leg_l", "leg_r"):
        s.band(leg, (0, -.585, .025), .062, thick=.010)


def build(b, form):
    s = Skin(b, __file__, form)
    {1: crayon_monster, 2: luggage_beast, 3: tall_smile}[form](s)
    if form < 3:
        court.slim(b, .86, 200)
