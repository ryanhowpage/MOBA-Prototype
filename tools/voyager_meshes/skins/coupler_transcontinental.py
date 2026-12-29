"""Transcontinental (Flagship): Coupler, in three engines.

Yard Engine: a small brown switcher with a round smokebox for a chest, a plain
stovepipe and a brass bell. Gold Express: gloss black and gold, with a cow
catcher, a balloon stack and a lamp as big as his face. Star Engine: a midnight
streamliner with a star burning in the smokebox and a loop of glowing track
round his knees, where a train the size of a hand runs with its windows lit.
"""

import math

import vm
from skinkit import Skin
from skins import _engines as e
from skins._engines import forward, metal, pick
from vm import Vector, lerp, rot, scl, tr
from voyagers import o6kit as k

GLOW, LAMP, STACK = "var:_glow_mat", "var:_lamp_mat", "var:_stack_mat"
MID = .475      # the height of the boiler's middle


class Look:
    def __init__(self, f):
        self.f = f
        self.body = pick(f, "8E5138", "17171C", "43205F")
        self.deep = pick(f, "5A2E22", "0B0B0F", "1C0D30")
        self.iron = pick(f, "6E6252", "24232A", "2A1444")
        self.trim = pick(f, "D9C49A", "F0B73C", "FFE2A0")
        self.trim2 = pick(f, "8A6A3A", "A8741C", "C99A4E")
        self.shine = pick(f, "", "m", "m")


def build(b, form):
    s = Skin(b, __file__, form)
    o = Look(form)
    off = list(range(1, 11)) + list(range(15, 75)) + [106, 107, 108, 149, 150, 151] + list(range(243, 247))
    off += [94, 95, 96, 97, 98] if form == 1 else list(range(75, 103))
    s.body(drop=off)
    boiler(s, o)
    stack(s, o)
    pilot(s, o)
    tender(s, o)
    for side, node in ((1, "_wheel_l"), (-1, "_wheel_r")):
        wheel(s, o, node, side)
    if form > 1:
        cab(s, o)
        for side, arm in ((1, "arm_l"), (-1, "arm_r")):
            shoulder(s, o, arm, side)
    bell(s, o)
    if form == 3:
        loop(s, o)


def boiler(s, o):
    pen, f = s.on("torso"), o.f
    at = tr(0, MID, 0)
    # The barrel, lying front to back, and the smokebox in front of it.
    long = pick(f, .285, .300, .300)
    barrel = [(0, -.300), (.270, -.300), (.300, -.270), (long, .190), (long, .200)]
    metal(pen, forward(barrel + [(.0, .200)], 28), e.worn(o.deep, o.body, 6, 1, y=(MID - .36, MID + .05)) if f < 3 else e.worn("2C1448", "5C3288", 5, 2), at)
    r = pick(f, .312, .330, .325)
    nose = pick(f, [(r, .170), (r, .340), (r * .95, .360), (.0, .362)], [(r, .170), (r, .345), (r * .94, .368), (.0, .370)], [(r, .170), (r * .99, .260), (r * .90, .345), (r * .78, .385), (.0, .390)])
    metal(pen, forward([(0, .170)] + nose, 30), o.iron, at)
    # Boiler bands.
    for z in pick(f, (-.200, .060), (-.230, -.100, .040, .165), (-.220, -.080, .060, .165)):
        metal(pen, forward([(long - .01, z - .013), (long + .013, z - .013), (long + .013, z + .013), (long - .01, z + .013), (long - .01, z - .013)], 28), o.trim if f > 1 else o.trim2, at, ink=False)
    # His team, a bright hoop round the smokebox and one behind.
    for z, q in ((.318, r + .006), (-.284, .300)):
        pen.add(vm.moved(vm.torus(q, .015, 30, 6), rot(x=90)), "team", local=at @ tr(0, 0, z))
    door(pen, o, at, r)
    # Running boards along both sides, with the handrail above.
    for side in (-1, 1):
        pen.add(k.block(.110, .036, .560, .006), o.trim if f > 1 else o.trim2, local=tr(.345 * side, .300, -.020), flat=True)
        pen.add(k.block(.090, .110, .500, .010), o.body if f != 2 else "2A2A33", local=tr(.335 * side, .225, -.020), flat=True)
        rail = [(.255 * side, .640, .310), (.262 * side, .660, .290), (.262 * side, .660, -.180), (.255 * side, .640, -.200)]
        metal(pen, vm.tube(rail, .011, 6), o.trim, ink=False)
        # Cylinder boxes low in front.
        metal(pen, forward([(0, .150), (.072, .150), (.080, .165), (.080, .330), (.070, .345), (0, .346)], 14), o.iron, tr(.330 * side, .205, 0))
        metal(pen, forward([(0, .330), (.050, .340), (.038, .360), (0, .362)], 12), o.trim, tr(.330 * side, .205, 0), ink=False)
    # Saddle under the smokebox.
    pen.add(k.block(.340, .160, .300, .014, (.8, 1)), o.iron, local=tr(0, .170, .160), flat=True)


def door(pen, o, at, r):
    f = o.f
    if f == 1:
        metal(pen, forward([(0, .355), (.235, .356), (.228, .374), (.180, .392), (.0, .402)], 26), "A3937A", at)
        # Strap hinges, the dogs round the door and the dart that locks it.
        for y in (-.085, .085):
            metal(pen, k.block(.250, .030, .014, .004), o.trim2, at @ tr(-.080, y, .392), flat=True, ink=False)
        spots = [(.262 * math.sin(a), .262 * math.cos(a), .362) for a in [math.tau * i / 12 for i in range(12)]]
        metal(pen, e.rivets(spots, .014), "A79F90", at, ink=False)
        for a in (20, 110):
            metal(pen, k.bar(.150, .022, .016), "B9B2A4", at @ tr(0, 0, .420) @ rot(z=a), flat=True, ink=False)
        metal(pen, forward([(0, .395), (.040, .395), (.034, .425), (0, .432)], 12), o.trim, at)
        # The number of the yard engine, chalked on.
        pen.add(vm.merge(k.bar(.020, .090, .006), vm.moved(k.bar(.034, .016, .006), tr(-.012, .032, 0) @ rot(z=35))), "F1E7CE", local=at @ tr(.110, -.005, .397), flat=True)
    elif f == 2:
        metal(pen, forward([(0, .360), (.268, .362), (.262, .382), (.200, .400), (.0, .410)], 28), "1D1D24", at)
        for q, w in ((.270, .014), (.175, .010)):
            metal(pen, vm.moved(vm.torus(q, w, 28, 6), rot(x=90)), o.trim, at @ tr(0, 0, .384 if q > .2 else .404), ink=False)
        # A sunburst of gold bars and a round plate.
        for i in range(12):
            metal(pen, k.bar(.012, .068, .010), o.trim, at @ rot(z=30 * i) @ tr(0, .222, .396) @ rot(x=-10), flat=True, ink=False)
        metal(pen, forward([(0, .405), (.120, .405), (.112, .424), (0, .428)], 22), "23304A", at)
        # A compass rose in brass: four long points over four short ones.
        metal(pen, e.slab_star(4, .062, .024, .012), o.trim2, at @ tr(0, 0, .428) @ rot(z=45), flat=True, ink=False)
        metal(pen, e.slab_star(4, .108, .024, .018), o.trim, at @ tr(0, 0, .434), flat=True)
        pen.add(vm.moved(vm.ellipsoid(.022, .022, .012, 10, 5), tr(0, 0, .446)), GLOW, local=at)
    else:
        # A star burns behind the ring of the smokebox.
        metal(pen, vm.moved(vm.torus(.238, .020, 28, 6), rot(x=90)), o.trim, at @ tr(0, 0, .388))
        pen.add(forward([(0, .386), (.225, .386), (.225, .392), (0, .392)], 24), "180A2A", local=at)
        pen.add(e.slab_star(8, .222, .074, .030), GLOW, local=at @ tr(0, 0, .402), flat=True)
        pen.add(e.slab_star(4, .150, .046, .030), "FFFFFFg", local=at @ rot(z=0) @ tr(0, 0, .420), flat=True)


def stack(s, o):
    pen, f = e.hung(s, "_stack", (0, .700, -.235)), o.f
    at = tr(0, .700, -.235)
    if f == 1:
        metal(pen, vm.lathe([(.105, .0), (.082, .040), (.070, .070), (.070, .350), (.086, .360), (.088, .395), (.072, .400)], 16), o.iron, at)
        metal(pen, vm.torus(.074, .010, 16, 5), o.trim2, at @ tr(0, .200, 0), ink=False)
        pen.add(vm.cylinder(.060, .060, .006, 14), STACK, local=at @ tr(0, .398, 0))
    elif f == 2:
        # The balloon stack of the old expresses.
        metal(pen, vm.lathe([(.110, .0), (.080, .045), (.066, .075), (.066, .190), (.150, .320), (.158, .345), (.150, .370), (.096, .440), (.092, .455)], 20), "1B1B21", at)
        for y, r, w in ((.345, .158, .013), (.190, .068, .012), (.452, .092, .011), (.060, .078, .012)):
            metal(pen, vm.torus(r, w, 20, 5), o.trim, at @ tr(0, y, 0), ink=False)
        pen.add(vm.cylinder(.078, .078, .006, 14), STACK, local=at @ tr(0, .456, 0))
    else:
        # A crown of rays round a well of light.
        metal(pen, vm.lathe([(.120, .0), (.084, .050), (.070, .120), (.080, .260), (.118, .350), (.110, .356), (.080, .340)], 20), "3A1B5A", at)
        for y, r in ((.120, .074), (.350, .116)):
            metal(pen, vm.torus(r, .011, 20, 5), o.trim, at @ tr(0, y, 0), ink=False)
        for i in range(8):
            ln = .135 if i % 2 == 0 else .085
            metal(pen, k.shard([(-.022, 0, .006), (.022, 0, .006), (0, 0, -.010), (0, ln, .022), (0, ln * .3, .014)], 0), o.trim, at @ rot(y=45 * i) @ tr(0, .346, .112) @ rot(x=14), flat=True)
        pen.add(vm.ellipsoid(.082, .050, .082, 14, 7), STACK, local=at @ tr(0, .345, 0))
    # Steam dome and sand dome are hidden by the cab; a whistle stands beside it.
    for x, h in pick(f, ((.150, .10),), ((.165, .13), (.205, .10), (.125, .10)), ((.165, .13), (.205, .10), (.125, .10))):
        metal(pen, vm.lathe([(.010, 0), (.010, h * .4), (.022, h * .45), (.022, h), (.0, h + .018)], 10), o.trim, tr(-x, .740, -.150), ink=False)


def pilot(s, o):
    pen, f = e.hung(s, "_pilot", (0, .050, .300)), o.f
    if f == 1:
        # A plank to stand on, two buffers and a hanging lamp bracket.
        pen.add(k.block(.660, .090, .050, .008), "B98A4E", local=tr(0, .010, .375), flat=True)
        pen.add(k.bar(.012, .092, .052), "6E4A26", local=tr(0, .010, .376), flat=True)
        for x in (-.23, .23):
            metal(pen, forward([(.0, .39), (.036, .39), (.030, .43), (.066, .445), (.066, .462), (0, .468)], 14), o.iron, tr(x, .012, 0))
        pen.add(k.block(.600, .030, .120, .006), "8F6838", local=tr(0, -.085, .330), flat=True)
        for x in (-.25, .25):
            pen.add(k.bar(.024, .110, .024), o.iron, local=tr(x, -.040, .345), flat=True)
        return
    # The cow catcher: a plow of bars that meet at a point.
    top, low, n = pick(f, 0, (.34, .300, .455), (.34, .300, .470)), pick(f, 0, (.40, .255, .610), (.42, .235, .640)), 6
    y0, y1 = .055, pick(f, 0, -.275, -.265)
    for side in (-1, 1):
        for i in range(n):
            t = i / n
            a = Vector((lerp(0, top[0], t) * side, y0, lerp(top[2], top[1], t)))
            c = Vector((lerp(0, low[0], t) * side, y1 + .05 * t, lerp(low[2], low[1], t)))
            if i == 0 and side < 0:
                continue
            mid = (a + c) / 2 + Vector((0, -.018, -.022))
            metal(pen, k.sweep([a, mid, c], (1, 0, 0), k.chamfered(.030, .026, .006)), o.trim if (f == 2 or i % 2 == 0) else "6C3E9C", flat=True)
        for y, q, w in ((y0, top, .034), (y1, low, .030)):
            pts = [(0, y, q[2]), (q[0] * side, y + (.05 if y < 0 else 0), q[1])]
            metal(pen, k.sweep(pts, (0, 1, 0), k.chamfered(w, w, .007)), o.iron if f == 2 else o.trim, flat=True)
        if f == 3:
            pts = [(0, y0 + .032, top[2] - .004), (top[0] * side, y0 + .032, top[1] - .004)]
            pen.add(k.sweep(pts, (0, 1, 0), k.chamfered(.016, .020, .004)), GLOW, flat=True)
    pen.add(k.block(.560, .070, .200, .010), o.iron, local=tr(0, .040, .260), flat=True)


def tender(s, o):
    """His back: the firebox door between two lit gauges, over a team light."""
    pen, f = s.on("torso"), o.f
    back = tr(0, MID, -.300) @ rot(y=180)
    pen.add(vm.slab(k.chamfered(.400, .380, .070), .070, .010, 1), o.body if f != 2 else "22222A", local=back @ tr(0, -.020, .010), flat=True)
    metal(pen, forward([(0, .040), (.128, .040), (.128, .062), (.112, .070), (0, .070)], 22), o.trim if f > 1 else o.trim2, back)
    pen.add(forward([(0, .066), (.100, .066), (.100, .074), (0, .074)], 18), STACK, local=back)
    for i in range(3):
        metal(pen, k.bar(.200, .016, .012), o.iron, back @ tr(0, -.050 + .050 * i, .078), flat=True, ink=False)
    s.light("torso", (0, .720, -.325), .330, high=.034)
    if f == 1:
        # Coal in a crate on top.
        pen.add(k.block(.300, .060, .090, .008), "B98A4E", local=tr(0, .285, -.350), flat=True)
        for i in range(5):
            pen.add(e.rock(i, (.040, .034, .036), 10), "22201E", local=tr(-.11 + .055 * i, .325, -.350), flat=True)
    elif f == 2:
        for x in (-.150, .150):
            metal(pen, vm.slab([(-.030, -.05), (.030, -.05), (.030, .02), (0, .055), (-.030, .02)], .016, .004, 1), o.trim, back @ tr(x, -.150, .044), flat=True, ink=False)
    else:
        # Two fins of a streamliner, edged with light.
        for x in (-1, 1):
            fin = [(-.02, .26), (.10, .20), (.155, .02), (.145, -.10), (.06, -.14), (-.02, -.12)]
            pen.add(vm.slab(fin, .024, .006, 1), "56297A", local=tr(.185 * x, MID + .02, -.300) @ rot(y=90), flat=True)
            line = [Vector((.185 * x, MID + .02 + y, -.300 - z)) for z, y in fin[:5]]
            pen.add(k.sweep(line, (1, 0, 0), k.chamfered(.030, .012, .003)), GLOW, flat=True)


def wheel(s, o, node, side):
    """A spoked driving wheel facing out."""
    pen, f = s.on(node), o.f
    out = rot(z=-90 * side)
    R = .152
    color = pick(f, "7A736A", "F0B73C", "FFE2A0")
    metal(pen, vm.lathe([(R - .030, -.004), (R + .010, -.004), (R + .010, .012), (R - .004, .020), (R - .004, .048), (R - .030, .048)], 24, False, False), pick(f, "9A938A", "B9B9C6", "E9D7A8"), out)
    metal(pen, vm.torus(R - .030, .012, 22, 5), color, out @ tr(0, .040, 0), ink=False)
    spokes = pick(f, 6, 10, 8)
    if f < 3:
        metal(pen, vm.merge(*[vm.moved(k.bar(.018, .016, R - .040), rot(y=360 * i / spokes) @ tr(0, .030, (R - .040) / 2 + .010)) for i in range(spokes)]), color, out, flat=True, ink=False)
        metal(pen, vm.lathe([(R - .028, .0), (.0, .004)], 20, False, False), o.deep if f == 2 else "3A2A22", out, ink=False)
    else:
        pen.add(vm.moved(e.slab_star(8, R - .024, .040, .020), rot(x=-90) @ tr(0, 0, .034)), GLOW, local=out, flat=True)
        metal(pen, vm.lathe([(R - .028, .012), (.0, .014)], 20, False, False), "1C0D30", out, ink=False)
    metal(pen, vm.lathe([(.040, .020), (.040, .054), (.026, .064), (.0, .066)], 12), o.trim if f > 1 else o.trim2, out)
    # The counterweight.
    if f < 3:
        a = [math.radians(d) for d in range(-46, 47, 23)]
        o2 = [((R - .036) * math.sin(q), (R - .036) * math.cos(q)) for q in a] + [((R - .078) * math.sin(q), (R - .078) * math.cos(q)) for q in a[::-1]]
        metal(pen, vm.moved(vm.slab(o2[::-1], .022, .003, 1), rot(x=90)), color, out @ tr(0, .034, 0), flat=True, ink=False)


def shoulder(s, o, arm, side):
    """A fender over each wheel, gold on black, then a streamlined one with a wing of light."""
    pen, f = s.on(arm), o.f
    ring = []
    for a in range(-65, 66, 13):
        q = math.radians(a)
        ring.append((.140 * side, .190 * math.cos(q) - .005, .195 * math.sin(q)))
    metal(pen, k.sweep(ring, (1, 0, 0), k.chamfered(.170, .020, .006)), "22222A" if f == 2 else "56297A", flat=True)
    for x in (.062, .224):
        metal(pen, k.sweep([(x * side, y, z) for _, y, z in ring], (1, 0, 0), k.chamfered(.018, .028, .005)), o.trim, flat=True, ink=False)
    if f == 3:
        for i in range(3):
            pts = [(.232 * side, .150 - .055 * i, -.080 - .02 * i), (.236 * side, .150 - .055 * i, -.190), (.228 * side, .135 - .055 * i, -.300 + .045 * i)]
            pen.add(k.sweep(pts, (0, 1, 0), [k.chamfered(.024, .016, .003), k.chamfered(.020, .014, .003), k.chamfered(.005, .006, .001)]), GLOW, flat=True)


def cab(s, o):
    pen, f = s.on("head"), o.f
    M = lambda pts: [(q * x, y, z) for x, y, z in pts for q in (-1, 1)]
    if f == 2:
        # A tall black cab with an arched roof and gold window frames.
        metal(pen, k.shard(M([(.205, -.110, .175), (.205, -.110, -.170), (.215, .100, .185), (.215, .100, -.180)]), .010), "17171C", flat=True)
        roof = [(-.262, .085), (-.225, .135), (-.130, .178), (0, .192), (.130, .178), (.225, .135), (.262, .085), (.225, .100), (.130, .140), (0, .152), (-.130, .140), (-.225, .100)]
        metal(pen, vm.slab(roof[::-1], .460, .006, 1), "7A1F2B", tr(0, .010, .010), flat=True)
        for z in (.240, -.222):
            metal(pen, k.sweep([(x, y + .012, z) for x, y in roof[:7]], (0, 0, 1), k.chamfered(.022, .024, .005)), o.trim, flat=True, ink=False)
        eyes = [(.028, .030), (.165, .062), (.165, -.012), (.050, -.030)]
        lamp_at, lamp_r = (0, -.062, .190), .098
    else:
        # A bullet nose with one long band of glass.
        nose = [(.200, -.120, .120), (.120, -.120, .205), (.205, -.120, -.170), (.222, .010, .130), (.120, .010, .240), (.222, .010, -.190), (.190, .130, .060), (.095, .130, .165), (.190, .130, -.200), (.080, .195, -.020), (.080, .195, -.200)]
        metal(pen, k.shard(M(nose), .014), e.worn("32184F", "6C3E9C", 5, 4), flat=True)
        crest = [(.265, .010), (.200, .130), (.060, .215), (-.130, .245), (-.230, .220), (-.200, .150), (.040, .150), (.170, .060)]
        metal(pen, vm.moved(vm.slab(crest, .036, .008, 1), rot(y=-90)), o.trim, flat=True)
        eyes = [(.022, .012), (.180, .070), (.196, .030), (.050, -.030)]
        lamp_at, lamp_r = (0, -.078, .205), .058
    for q in (-1, 1):
        z = pick(f, 0, .188, .222)
        turn = tr(0, .045, z) @ (rot(y=0) if f == 2 else rot(y=24 * q))
        shape = [(x * q, y) for x, y in eyes][::q]
        pen.add(vm.slab(shape[::-1], .022, .004, 1), GLOW, local=turn, flat=True)
        frame = [Vector((x * q, y, .010)) for x, y in eyes]
        metal(pen, k.sweep(frame, (0, 0, 1), k.chamfered(.018, .016, .004), close=True), o.trim, turn, flat=True, ink=False)
        # The side windows.
        metal(pen, k.block(.020, .110, .190, .005), o.trim, tr(.212 * q, .030, -.040), flat=True, ink=False)
        pen.add(k.bar(.012, .078, .150), GLOW, local=tr(.220 * q, .030, -.040), flat=True)
        metal(pen, k.bar(.016, .080, .012), "17171C" if f == 2 else "3A1B5A", tr(.222 * q, .030, -.040), flat=True, ink=False)
        # Team light along the edge of the roof.
        pen.add(k.block(.022, .024, .300, .005), "team", local=tr(pick(f, 0, .246, .196) * q, pick(f, 0, .118, .146), -.040), flat=True)
    # The headlamp.
    at = tr(*lamp_at)
    r = lamp_r
    metal(pen, forward([(0, .0), (r * .85, .0), (r, .030), (r * 1.04, .090), (r * 1.12, .105), (r * 1.04, .118), (r * .86, .112), (r * .80, .080), (0, .080)], 22), o.trim, at)
    pen.add(vm.moved(vm.ellipsoid(r * .84, r * .84, .024, 18, 7), tr(0, 0, .098)), LAMP, local=at)
    if f == 2:
        # Scrolls that hold the lamp up, and a little chimney on it.
        for q in (-1, 1):
            pts = [(.095 * q, -.09, .20), (.150 * q, -.105, .215), (.180 * q, -.070, .205), (.160 * q, -.040, .200), (.135 * q, -.055, .205)]
            metal(pen, vm.tube(e.f.spline(pts, 3), .012, 6), o.trim, ink=False)
        metal(pen, vm.lathe([(.034, 0), (.026, .020), (.040, .034), (.0, .050)], 12), o.trim, tr(0, .036, .245), ink=False)


def bell(s, o):
    f = o.f
    if f == 3:
        return
    frame, pen = s.on("head"), s.on("_bell")
    base = .195
    for q in (-1, 1):
        metal(frame, vm.tube([(.075 * q, base, -.05), (.078 * q, .290, -.05), (.058 * q, .345, -.05), (.0, .352, -.05)], .012, 6), o.iron if f == 1 else o.trim)
    metal(pen, vm.lathe([(.014, -.004), (.028, -.018), (.036, -.050), (.044, -.085), (.062, -.112), (.056, -.114), (.034, -.080), (.0, -.060)], 16), "F0BC4A")
    pen.add(vm.ellipsoid(.015, .018, .015, 8, 5), "3A2A18", local=tr(0, -.112, 0))


def loop(s, o):
    """A loop of glowing track with a tiny train on it."""
    pen = s.on("_track")
    e.loop_track(pen, .80, GLOW, "C99A4Em", .086, 28, .014)
    cars = s.on("_cars")
    for i, (deg, ln) in enumerate(((0, .125), (-10.6, .105), (-20.2, .105), (-29.8, .105))):
        m = rot(y=deg) @ tr(0, .024, .80) @ rot(y=90)
        if i == 0:
            metal(cars, forward([(0, -.05), (.030, -.05), (.030, .055), (.018, .070), (0, .074)], 10), o.trim, m @ tr(0, .045, 0))
            cars.add(k.block(.066, .076, .050, .006), "56297A", local=m @ tr(0, .052, -.045), flat=True)
            metal(cars, vm.lathe([(.010, 0), (.009, .030), (.016, .044)], 8), o.trim, m @ tr(0, .072, .040), ink=False)
            cars.add(vm.ellipsoid(.013, .013, .008, 8, 4), "FFFFFFg", local=m @ tr(0, .046, .074))
        else:
            cars.add(k.block(.062, .056, ln, .006), "56297A", local=m @ tr(0, .046, 0), flat=True)
            metal(cars, k.block(.070, .012, ln + .008, .004), o.trim, m @ tr(0, .078, 0), flat=True, ink=False)
        cars.add(k.bar(.070, .018, .060 if i else .022), "FFD98Ag", local=m @ tr(0, .052, 0 if i else -.045), flat=True)
        cars.add(k.bar(.050, .018, ln * .9), "1C0D30", local=m @ tr(0, .012, 0), flat=True)
