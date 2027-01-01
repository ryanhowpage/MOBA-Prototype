"""Yo-Yo (Dock): Retrograde out of the toy box. Bright orange and violet
lacquer, a striped rubber ball for a head, striped coat tails, and on his back
a big wooden yo-yo whose cord runs down his arm to one finger."""

import math

import vm
from skinkit import WHITE as PAINT
from skinkit import Skin
from skins import _burning as bu
from skins import _signals as sig
from skins import _sky as sky
from skins import _wild as wild
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

ORANGE, VIOLET, CREAM, WOOD, YELLOW = "F5842A", "6A34B0", "FBEFD6", "D9A05E", "FFD257"
GLOW = "var:_glow_mat"


def stripes(co):
    """Stripes that follow the folds of the default coat tail, column by column."""
    a = math.degrees(math.atan2(abs(co[0]), co[2])) % 360
    foot = -.660 + .230 * smoothstep(110, 48, a) - .040 * math.sin(math.radians(a - 90) * 2)
    t = min(1, max(0, (.034 - co[1]) / (.034 - foot)))
    i = round((a - 50 - 8 * t) / (124 - 13 * t) * 14)
    return bu.rgb((ORANGE, ORANGE, CREAM, VIOLET, VIOLET, CREAM)[i % 6])


def ball(s):
    """A rubber ball of twelve stripes with a yellow cap at both ends."""
    pen = s.on("_globe")
    for i in range(12):
        c = (ORANGE, CREAM, VIOLET, CREAM)[i % 4]
        pen.add(vm.sphere_patch(.158, 30 * i, 30 * i + 30, -64, 64, 4, 12, ry=.150, rz=.158, center=(0, 0, 0)), c)
    for q in (-1, 1):
        pen.add(vm.sphere_patch(.159, 0, 360, 62, 90, 24, 4, ry=.151 * q, rz=.159, center=(0, 0, 0)), YELLOW)


def change(p, paint=bu.repaint({"hull": ORANGE, "trim": "33205A", "paint2": CREAM, "C39A4A": YELLOW, "B9A2E6": VIOLET, "D9572B": VIOLET, "FFFFFF": ORANGE})):
    if p["i"] in (85, 124):
        p["role"], p["color"] = PAINT + "+ink", stripes
        return True
    if p["i"] in (66, 105, 57, 96, 1):   # every second lacquered piece is violet
        p["role"] = "rgb:%s+ink" % VIOLET
        return True
    return paint(p)


def yo_yo(s):
    pen = s.on("_halo")

    def grain(co):
        return bu.mix("B87A3E", WOOD, .5 + .5 * math.sin(math.atan2(co[0], co[1]) * 10 + co[0] * 40))
    # Two wooden halves with rounded rims, and the gap the cord runs in.
    bands = [(YELLOW, [(0, .062), (.105, .062)]), (VIOLET, [(.105, .056), (.150, .056)]), (CREAM, [(.150, .062), (.230, .064)]), (ORANGE, [(.230, .064), (.315, .062)]), (CREAM, [(.315, .062), (.345, .060)]), (VIOLET, [(.345, .060), (.425, .054)]),
             (grain, [(.425, .054), (.446, .048), (.470, .034), (.474, .020), (.440, .012), (.110, .012)])]
    for q in (-1, 1):
        for paint, prof in bands:
            pen.add(vm.moved(vm.lathe(prof, 40, cap0=False, cap1=False), rot(x=90 * q)), paint)
        pen.add(sky.star(.090, .45, 5, .014), CREAM, tr(0, 0, .064 * q) @ rot(y=0 if q > 0 else 180))
        pen.add(vm.moved(vm.torus(.388, .0095, 40, 5), rot(x=90)), "team", tr(0, 0, .0585 * q), ao=False)
        pen.add(vm.moved(vm.torus(.272, .0075, 36, 4), rot(x=90)), GLOW, tr(0, 0, .0645 * q), ao=False)
    pen.add(vm.moved(vm.cylinder(.13, .13, .030, 20), tr(0, 0, -.015) @ rot(x=90)), CREAM)
    pen.add(vm.moved(vm.torus(.140, .012, 24, 6), rot(x=90)), CREAM)
    # Eight round-ended wooden blades, so it still cuts.
    for i in range(8):
        o = [(-.050, -.02), (.050, -.02), (.058, .030), (.086, .092), (.066, .100), (.010, .078), (-.034, .040)]
        pen.add(vm.slab(o, .020, .004, 1), YELLOW if i % 2 else ORANGE, rot(z=-45 * i - 22.5) @ tr(0, .468, 0), flat=True)


def cord(s):
    """From the axle over his right shoulder, twice round the arm, to the finger."""
    b = s.b
    body, arm = b.mat("torso"), b.mat("arm_r")
    to = body.inverted() @ arm
    a = [Vector(p) for p in ((0, .50, -.275), (-.05, .60, -.23), (-.12, .665, -.12))]
    c = [to @ Vector(p) for p in ((-.030, .150, -.040), (-.115, .080, .020), (-.105, -.060, .070))]
    for i in range(13):
        t = i / 12
        g = math.radians(60 + 500 * t)
        r = lerp(.078, .086, smoothstep(.45, .6, t)) - .018 * smoothstep(.75, 1, t)
        c.append(to @ Vector((-math.cos(g) * r, lerp(-.110, -.640, t), math.sin(g) * r)))
    c += [to @ Vector(p) for p in ((-.030, -.72, .046), (-.018, -.790, .030), (.004, -.800, .012), (-.022, -.806, .002), (-.034, -.795, .020), (-.018, -.785, .032))]
    pts = wild.smooth(a + c, 3)
    move = s.moves("arm_r")
    chest, spot = b.bone("torso"), to.inverted()

    def rule(co):
        p = spot @ Vector(co)
        w = smoothstep(.06, -.10, p.x) * smoothstep(-.16, -.03, p.z + .10 * smoothstep(.10, -.05, p.y))
        out = {chest: 1 - w}
        for n, v in (move(p) if callable(move) else {move: 1.0}).items():
            out[n] = out.get(n, 0) + v * w
        return {n: v for n, v in out.items() if v > .001}
    s.on("torso", weights=rule).add(vm.tube(pts, .0075, 5), CREAM)
    s.on("arm_r").add(vm.torus(.020, .007, 12, 5), CREAM, tr(-.016, -.795, .018) @ rot(x=20))


def build(b):
    s = Skin(b, __file__)
    s.body(drop=[130, *range(141, 164)], change=change)
    ball(s)
    s.on("_globe").add(vm.ellipsoid(.022, .012, .022, 10, 5), VIOLET, tr(0, .150, 0))
    yo_yo(s)
    cord(s)
    # Wooden beads on the shoulders and big toy buttons down the chest.
    for side, q in (("l", 1), ("r", -1)):
        arm = s.on("arm_" + side)
        for z, c in ((-.060, YELLOW), (0, CREAM), (.060, YELLOW)):
            arm.add(vm.ellipsoid(.026, .026, .026, 12, 8), c, tr(.050 * q, .118, z))
        arm.add(vm.band(-.250, -.225, .052, .056, 2, .014, 16), "team", ao=False)
    sig.trim(b, most=26200)
