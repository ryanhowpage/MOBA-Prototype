"""Titan Unchained (Flagship): Breach, chained to a mountain, then not.

Form 1, Stone Prisoner: a carved gray titan with a beard over the sealed
helmet, in broken iron cuffs. The ram is the block of mountain he was bolted to.
Form 2, Lifted Chains: the stone has split, hot bronze shows in the cracks, and
the chains glow and float.
Form 3, Bronze Titan: polished bronze with a snowy mountain on each shoulder,
and the ram has become a battering ram's head with curled horns.

His vent and charge rings stay the lights they were: a crack in the breast and
three hot bands round the ram.
"""

import math

import numpy as np
import vm
from skinkit import Skin, Swap
from skins import _fire_rock as f
from skins import _myths as my
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import breach, o6kit as k

VENT, RING = "var:_vent_mat", "var:_ring_mat"
IRON, RUST = "4B5058", "6E5548"
HOT = "glow:FF9A2E"
GOLD, PALE = "E9B646", "FFE3A0"
SNOW = "F4F8FF"


def paints(form):
    """(body, armor, dark) colors of the point."""
    if form == 1:
        return my.rock("9A9184", "CFC6B6", "EDE7DA", 7), my.rock("877E72", "B9AF9F", "DDD5C6", 9, 3), my.rock("5C564E", "7F776B", None, 9, 6)
    if form == 2:
        def warm(fn):
            return lambda co: f.blend(fn(co), f.rgb("A8703C"), .55 * smoothstep(.50, .72, f.noise(co, 4.5, 12)))
        return tuple(warm(p) for p in (my.rock("625C58", "938A80", "C9B79C", 7), my.rock("544E4B", "80776E", None, 9, 3), my.rock("3B3738", "57504D", None, 9, 6)))

    def bronze(low, high):
        a, c = f.rgb(low), f.rgb(high)
        return lambda co: f.blend(a, c, smoothstep(.1, 1.0, .55 * f.noise(co, 5, 2) + .5 * smoothstep(.2, 1.9, co[1])))
    return bronze("C98A2E", "FFD683"), bronze("B8782A", "F6BE5E"), bronze("7A4E20", "B07A34")


# ------------------------------------------------------------------ the body

def torso_field(p):
    """A carved chest over his own trunk."""
    q = k.mirror(p)
    d = k.ell(p, (0, .420, .000), (.355, .420, .235))
    d = k.su(d, k.ell(p, (0, .100, .010), (.285, .270, .205)), .10)
    d = k.su(d, k.ell(q, (.165, .515, .150), (.175, .125, .115)), .030)
    for y, x, r in ((.345, .070, .066), (.240, .068, .060)):
        d = k.su(d, k.ell(q, (x, y, .200 - (.345 - y) * .10), (r, .050, .046)), .020)
    d = k.su(d, k.ell(q, (.235, .300, .110), (.090, .150, .100)), .04)
    d = k.su(d, k.ell(q, (.170, .520, -.165), (.160, .150, .080)), .05)
    return k.ss(d, k.cap(p, (0, .620, .275), (0, .260, .262), .010), .018)


VIEW = (0, .360, 0)


def body(b, s, form):
    skin, plate, dark = paints(form)
    metal = False                               # bright paint: a metal finish goes dark on him

    def change(p):
        if my.lit(p["role"]):
            return True
        i, where = p["i"], p["node"]
        if form == 1 and p["role"].startswith("rgb:1C1B1C") and i < 60:
            return my.repaint(p, dark)
        fn = skin if p["role"].startswith(("rgb:6B6156", "rgb:5A4434")) else dark if "1C1B1C" in p["role"] or "8B8D8E" in p["role"] else plate
        return my.repaint(p, fn, metal)

    gone = list(range(2, 28)) + list(range(30, 41 + 1)) + list(range(43, 60)) + list(range(60, 69)) + ["apron", "tags", "tow"]
    gone += [73, 74, 75, 92, 93, 94, 95] + list(range(77, 84)) + list(range(96, 103))                       # boot clamps (left and right)
    gone += [108, 109, 111, 112, 117, 118, 120, 121, 122, 123, 124, 126, 110, 119]
    gone += [130, 131, 132, 134, 135, 136, 133, 137, 139]       # the breathing gear
    gone += [167, 168, 170, 206, 207, 208] + list(range(177, 206)) + list(range(209, 221))
    kept = set((54, 61, 42))                                    # the team's light on the shoulders and back
    s.body(drop=[i for i in gone if i not in kept], change=change)
    pen = s.on("torso")
    m = "+metal" if metal else ""
    add = lambda pen, bm, fn, local=None, flat=False: f.metal(pen, bm, fn, local, flat) if metal else pen.add(bm, fn, local, flat=flat)
    here = lambda node, fn: (lambda co, at=b.mat(node): fn(at @ Vector(co)))
    add(pen, k.sculpt(torso_field, VIEW, k.dense_front(24, 12), [-68, -50, -36, -25, -16, -8, 0, 8, 16, 24, 33, 44, 56, 72], .75), here("torso", skin), flat=form < 3)
    # Neck and the slope of the shoulders, up to the collar.
    add(pen, vm.loft([(.600, .330, .200, 2.4), (.690, .270, .185, 2.3), (.770, .165, .140, 2.2), (.840, .110, .105, 2)], 18, cap0=0, cap1=0), here("torso", skin), flat=form < 3)
    for q, name in ((1, "arm_l"), (-1, "arm_r")):
        up, fore = b.arm(name, -.28)
        arm = s.on(name, vm.split(up, fore, -.28, .11))
        arm_paint = here(name, skin)
        add(arm, vm.ellipsoid(.128, .150, .136, 12, 8), arm_paint, tr(.012 * q, -.045, 0), flat=form < 3)
        add(arm, vm.ellipsoid(.098, .115, .072, 10, 6), arm_paint, tr(0, -.170, .052), flat=form < 3)
        add(arm, vm.ellipsoid(.104, .120, .108, 10, 6), arm_paint, tr(.012 * q, -.350, .006), flat=form < 3)
        # The caps the peaks stand on, lit from under by his team's band.
        cap = vm.lathe([(.150, -.085), (.196, -.070), (.196, -.045), (.170, .030), (.090, .085)], 14)
        add(pen, cap, here("torso", plate), tr(.455 * q, .760, 0) @ rot(z=-14 * q) @ vm.scl(1, 1, 1.22), flat=form < 3)
        leg = "leg_l" if q > 0 else "leg_r"
        thigh, shin = b.leg(leg, -.44, -.82)
        lp = s.on(leg, vm.split(thigh, shin, -.44, .13))
        add(lp, vm.ellipsoid(.112, .180, .105, 10, 6), here(leg, skin), tr(.010 * q, -.210, .044), flat=form < 3)
    for name in ("leg_l", "leg_r"):
        thigh, shin = b.leg(name, -.44, -.82)
        lp = s.on(name, shin)
        # Ankle irons.
        irons(lp, form, (0, -.735, .004), .148, .058, 40 if name == "leg_l" else 200)
        if form == 1:
            my.chain(s.on(name, shin), [(.0, -.750, -.150), (.020, -.820, -.205), (.05 if name == "leg_l" else -.05, -.872, -.285), (.09 if name == "leg_l" else -.09, -.880, -.380)], .026, .0085, IRON + "m")


def irons(pen, form, at, r, high, gap, squash=1.0, node=None):
    """A cuff: riveted iron, snapped open at `gap` degrees; later hot, then gold."""
    paint = {1: my.rock(RUST, IRON, "8A9099", 14, 2), 2: my.rock("7A4A24", "C47A2E", "FFC468", 14, 2), 3: lambda co: f.rgb(GOLD)}[form]
    width = 0 if form == 3 else 26
    g = []
    n = 14
    for i in range(n + 1):
        a = math.radians(gap + width / 2 + (360 - width) * i / n)
        out = .012 * (1 if i in (0, n) and width else 0)
        g.append([(math.sin(a) * (r + e + out), y, math.cos(a) * (r + e + out) * squash) for y, e in ((-high / 2, 0), (-high / 2, .020), (-high * .30, .026), (high * .30, .026), (high / 2, .020), (high / 2, 0))])
    f.metal(pen, k.shell(g, .008)[0], paint, tr(*at), flat=True)
    for i in range(6):
        a = gap + 45 + 54 * i
        f.metal(pen, vm.ellipsoid(.012, .012, .009, 5, 2), "9AA0A8" if form == 1 else PALE, tr(*at) @ rot(y=a) @ tr(0, 0, (r + .026) * (squash if False else 1)), ink=False)
    if form == 3:                                               # a hot line round the gold
        pen.add(vm.torus(r + .027, .006, 24, 4), HOT, tr(*at) @ vm.scl(1, 1, squash))


# ------------------------------------------------------------------ the head

def face(p):
    """The carved helmet: brow, nose guard and cheeks round his own visor."""
    return k.ell(p, (0, 0, 0), (.165, .170, .180))


def head(b, s, form):
    skin, plate, dark = paints(form)
    metal = False
    at = b.mat("head")
    here = lambda fn: (lambda co: fn(at @ Vector(co)))
    pen = s.on("head")
    add = lambda pen, bm, fn, local=None, flat=False: f.metal(pen, bm, fn, local, flat) if metal else pen.add(bm, fn, local, flat=flat)
    hair = {1: my.rock("A89E90", "DCD4C5", "F2EDE2", 20, 4), 2: my.rock("6A5E54", "A8927A", "E0A050", 20, 4), 3: my.rock("D08F2E", "F7C65A", "FFE9A8", 20, 4)}[form]
    # A heavy brow, and a crown of short curls over the skull.
    for q in (-1, 1):
        add(pen, vm.tube([(.004 * q, .058, .172), (.060 * q, .074, .160), (.112 * q, .062, .124), (.142 * q, .030, .070)], .02, 7, [.017, .023, .019, .008]), hair)
    for pitch, n, size, off in ((27, 11, .046, 0), (46, 9, .048, 14), (66, 5, .050, 0), (86, 1, .052, 0)):
        for i in range(n):
            yaw = 360 / n * i + off
            if pitch == 26 and abs((yaw + 180) % 360 - 180) < 40:
                continue
            c, d = math.cos(math.radians(pitch)), math.sin(math.radians(pitch))
            u = Vector((math.sin(math.radians(yaw)) * c, d, math.cos(math.radians(yaw)) * c))
            pen_at = Vector((u.x * .156, u.y * .146 + .012, u.z * .170))
            add(pen, my.scroll(size, .9, .84, 5, hand=1 if i % 2 else -1, sides=5), hair, k.place(pen_at, u))
    # A headband: bronze first, then hot, then a gold crown with points like a ridge.
    if form < 3:
        f.metal(pen, vm.moved(vm.torus(.166, .011, 26, 5), vm.scl(1, 1, 1.07)), "8C6A3C" if form == 1 else "E08A34", tr(0, .078, 0) @ rot(x=-6))
    else:
        for i in range(11):
            a = -100 + 20 * i
            h = .105 - abs(i - 5) * .011
            f.metal(pen, k.shard([(-.022, 0, .006), (.022, 0, .006), (0, h, 0), (-.016, 0, -.006), (.016, 0, -.006), (0, h * .4, .013)], 0), GOLD, tr(0, .074, 0) @ rot(y=a) @ tr(0, 0, .180 - .012 * abs(math.sin(math.radians(a)))) @ rot(x=8), flat=True)
        f.metal(pen, vm.moved(vm.torus(.170, .013, 28, 6), vm.scl(1, 1, 1.07)), GOLD, tr(0, .076, 0) @ rot(x=-4))
    # The beard: ropes of curl hanging from the jaw, longest in the middle.
    beard = s.on("_beard", like="head")
    for i in range(7):
        t = i / 6 * 2 - 1
        yaw = math.radians(t * 62)
        x, z = math.sin(yaw) * .150, math.cos(yaw) * .168
        ln = .235 - .120 * abs(t)
        pts, rad = [], []
        for j in range(7):
            v = j / 6
            pts.append((x * (1 - .25 * v) + .012 * math.sin(v * 9 + i * 2), -.085 - ln * v - .02 * (1 - abs(t)), z + .030 + .012 * math.cos(v * 9 + i * 2) - .02 * v))
            rad.append((.034 - .006 * abs(t)) * (1 - .62 * v ** 1.6) * (1 + .10 * math.cos(j * math.pi)))
        add(beard, vm.tube(pts, .03, 7, rad), hair)
    for q in (-1, 1):                                           # and the moustache
        add(beard, vm.tube([(.004 * q, -.090, .190), (.050 * q, -.104, .188), (.100 * q, -.142, .160), (.112 * q, -.190, .140)], .02, 6, [.014, .023, .018, .005]), hair)


# ------------------------------------------------------------------ the lights

def zigzag(points, r):
    return f.crack(points, r, .3, 5)


def on_chest(x, y, lift=.004):
    p = f.surface(torso_field, VIEW, x, y)
    return Vector((p.x, p.y, p.z + lift))


def lights(b, s, form):
    pen = s.on("torso")
    lines = [[(0, .600), (.022, .555), (-.018, .515), (.026, .470), (-.012, .425), (.014, .385)],
             [(-.018, .515), (-.070, .535), (-.105, .505)], [(.026, .470), (.080, .462), (.120, .490)]]
    for i, line in enumerate(lines):
        pen.add(zigzag([on_chest(x, y) for x, y in line], .021 if i == 0 else .014), VENT)
    if form > 1:
        # The heat runs out from it through the whole of him.
        rows = [[(-.105, .505), (-.170, .470), (-.215, .420)], [(.120, .490), (.180, .455), (.220, .400)], [(.014, .385), (-.030, .330), (.010, .275), (-.020, .220)],
                [(.010, .275), (.070, .250), (.110, .205)], [(-.030, .330), (-.090, .315), (-.150, .270)]]
        for line in rows:
            pen.add(zigzag([on_chest(x, y, .002) for x, y in line], .010), HOT)
    if form > 1:
        for q, name in ((1, "leg_l"), (-1, "leg_r")):
            thigh, shin = b.leg(name, -.44, -.82)
            s.on(name, thigh).add(zigzag([(.02 * q, -.10, .152), (.05 * q, -.16, .150), (.01 * q, -.22, .154), (.05 * q, -.30, .138)], .011), HOT)
            s.on(name, shin).add(zigzag([(-.02 * q, -.52, .128), (.02 * q, -.58, .128), (-.02 * q, -.65, .126)], .010), HOT)
        for q, name in ((1, "arm_l"), (-1, "arm_r")):
            up, fore = b.arm(name, -.28)
            s.on(name, up).add(zigzag([(.09 * q, -.02, .105), (.06 * q, -.08, .125), (.085 * q, -.14, .098), (.03 * q, -.20, .122)], .010), HOT)
    if form == 3:
        # Gold borders where a bronze would be inlaid: breast, thigh and arm.
        for q, name in ((1, "arm_l"), (-1, "arm_r")):
            up, fore = b.arm(name, -.28)
            f.metal(s.on(name, up), vm.lathe([(.116, -.262), (.128, -.255), (.128, -.215), (.116, -.208)], 18), GOLD)


def back(b, s, form):
    """The slab of mountain still bolted to his back, his team's light on it."""
    skin, plate, dark = paints(form)
    pen = s.on("torso")
    stone = {1: my.rock("6E675E", "A09788", "C9C0B0", 8, 9), 2: my.rock("48444A", "75696A", "D08A3E", 8, 9), 3: my.rock("3E4656", "76819A", "AEB9D0", 8, 9)}[form]
    here = lambda co: stone(b.mat("torso") @ Vector(co))
    pen.add(my.crag(4, (.300, .330, .140), 26, .016, .12), here, tr(0, .440, -.235), flat=True)
    if form < 3:
        for x, y in ((-.200, .620), (.200, .620), (-.200, .270), (.200, .270)):
            f.metal(pen, vm.lathe([(.034, 0), (.036, .012), (.026, .030), (0, .034)], 6), IRON if form == 1 else "A86A34", tr(x, y, -.318) @ rot(x=-90), flat=True)
    s.light("torso", (0, .470, -.372), .300)
    if form == 2:
        for line in ([(-.24, .60), (-.17, .55), (-.20, .49), (-.13, .42), (-.17, .34)], [(.21, .57), (.15, .59), (.10, .55)], [(.10, .37), (.16, .33), (.12, .27), (.18, .22)]):
            pts = []
            for x, y in line:
                pts.append((x, y, -.352 + .5 * abs(x) ** 2.0 * 1.6 + .10 * abs(y - .44) ** 1.5))
            pen.add(zigzag(pts, .012), HOT)


# ------------------------------------------------------------------ the shoulders

def shoulders(b, s, form):
    for q, name in ((1, "_peak_l"), (-1, "_peak_r")):
        pen = s.on(name)
        turn = rot(z=-12 * q)
        if form == 1:
            stone = my.rock("786F64", "ADA392", "D9D0BF", 9, 9 + q)
            pen.add(my.crag(11 + q, (.205, .140, .245), 20), stone, turn @ tr(.015 * q, .045, 0), flat=True)
            pen.add(my.crag(23 + q, (.105, .105, .120), 12, .010), stone, turn @ tr(.055 * q, .150, -.060), flat=True)
            # The ring they bolted through him.
            f.metal(pen, vm.lathe([(.040, 0), (.042, .014), (.030, .030), (0, .034)], 8), IRON, turn @ tr(.02 * q, .150, .095) @ rot(x=30))
            pen.add(my.link(.040, .011, 1.0, 12), IRON + "m", turn @ tr(.02 * q, .170, .140) @ rot(x=24, y=20 * q))
        elif form == 2:
            stone = my.rock("48444A", "80736E", "D08A3E", 9, 9 + q)
            rows = my.peak(5 + q, (.220, .255), .300, 5, 16, 5, .24, (.03 * q, -.02))
            pen.add(my.skinned(rows), stone, turn @ tr(.01 * q, -.020, 0), flat=True)
            for ang in (20, 95, 170, 250, 320):
                i = int((90 - ang) % 360 / 360 * 16)
                line = [Vector(rows[j][(i + (j % 2)) % 16]) * 1.012 for j in (1, 2, 3, 4)]
                pen.add(zigzag(line, .011), HOT, turn @ tr(.01 * q, -.020, 0))
        else:
            mountain(pen, q, turn)


def mountain(pen, q, turn):
    """A peak with snow on it, a lower one beside it, and a few pines."""
    base = turn @ tr(.012 * q, -.030, 0)
    low, high, snow = f.rgb("3C465A"), f.rgb("8E9CB8"), f.rgb(SNOW)

    def paint(line, seed):
        def fn(co):
            a = math.atan2(co[2], co[0])
            edge = line + .034 * math.sin(a * 5 + seed) + .022 * math.sin(a * 11 + 2 * seed)
            c = f.blend(low, high, smoothstep(0, line, co[1]) * .6 + .4 * f.noise(co, 14, seed))
            return snow if co[1] > edge else c
        return fn
    for seed, r, h, at, line, cols in ((31 + q, (.215, .250), .470, (.0, 0, .015), .235, 20), (41 + q, (.140, .145), .290, (.060 * q, 0, -.130), .165, 14), (51 + q, (.130, .125), .215, (-.045 * q, 0, .155), .140, 12)):
        pen.add(my.skinned(my.peak(seed, r, h, 5, cols, 7, .25, (.02 * q, 0))), paint(line, seed), base @ tr(*at), flat=True)
    # A gold rim holds the mountain, and pines stand along it.
    f.metal(pen, vm.moved(vm.torus(.205, .017, 26, 6), vm.scl(1, 1, 1.20)), GOLD, base @ tr(0, .010, 0))
    for i, (a, h) in enumerate(((18, .070), (38, .085), (62, .062), (112, .080), (150, .066), (205, .080), (232, .062), (300, .078), (338, .060))):
        x, z = math.sin(math.radians(a)) * .178, math.cos(math.radians(a)) * .214
        pen.add(vm.lathe([(.030, 0), (.0, h * 1.1)], 5), "3E7466" if i % 2 else "2F6058", base @ tr(x, .012, z), flat=True)


# ------------------------------------------------------------------ chains

def chains(b, s, form):
    iron = {1: "5C626B" + "m", 2: "glow:FFB044", 3: "FFC850n"}[form]
    dull = {1: "5C626B" + "m", 2: "C97A30n", 3: "FFC850n"}[form]
    size, r = .040, .0125
    neck = s.on("torso")
    irons(neck, form, (0, .770, .012), .205, .075, 20, .86)
    loose = s.on("_chain_neck", like="torso")
    if form == 1:
        for q, ln in ((-1, .30), (1, .19)):
            my.chain(loose, [(.085 * q, .745, .200), (.120 * q, .690, .262), (.135 * q, .60, .292), (.130 * q, .740 - .06 - ln, .286)], size, r, iron)
    elif form == 2:
        for q in (-1, 1):
            my.chain(loose, [(.120 * q, .780, -.150), (.190 * q, .860, -.250), (.230 * q, .980, -.330), (.190 * q, 1.100, -.340), (.110 * q, 1.150, -.300)], size, r, iron)
    else:
        # One long gold chain, floating behind him from shoulder to shoulder.
        pts = [(math.cos(math.radians(a)) * .470, .640 + math.sin(math.radians(a)) * .480, -.420) for a in range(200, -21, -24)]
        my.chain(loose, pts, .046, .0135, "glow:FFC24A")
    for q, name in ((1, "arm_l"), (-1, "arm_r")):
        up, fore = b.arm(name, -.28)
        pen = s.on(name, fore)
        side = "l" if q > 0 else "r"
        irons(s.on("_cuff_" + side), form, (0, 0, 0), .108, .092, 90 * q)
        names = ["_chain_" + side + n for n in ("", "2", "3")]
        for name_ in names:
            for i, y in enumerate((-.040, -.110)):
                s.on(name_).add(my.link(size, r), iron, tr(0, y, 0) @ rot(y=90 * i))
        my.broken(s.on(names[2]), tr(0, -.185, 0) @ rot(z=180), size, r, iron)
        if form == 3:                                           # wrapped round the forearm
            pts = [(math.sin(a) * .122, lerp(-.400, -.215, i / 26), math.cos(a) * .124) for i, a in enumerate(np.linspace(0, 3 * math.pi, 27))]
            my.chain(pen, pts, .036, .0115, dull, smooth=1, segs=6)


# ------------------------------------------------------------------ the kilt

def kilt(b, s, form):
    from skins import _court as co_
    skin, plate, dark = paints(form)
    rule = co_.legs(b)
    cloth = {1: my.rock("ADA496", "DDD6C8", "F2EDE2", 7, 8), 2: my.rock("7E7C7A", "B0A89C", "E8B070", 7, 8), 3: None}[form]
    if form == 3:
        deep, pale = f.rgb("CFC0A0"), f.rgb("FFF6E2")            # ivory, so the bronze reads
        cloth = lambda co: f.blend(deep, pale, smoothstep(-.42, .06, co[1]))
    pen = s.on("hips", rule)
    out, lining = my.skirt([(.080, .315, .222), (-.040, .352, .250), (-.200, .368, .268), (-.330, .372, .276)], 13, .020, rows=5, thick=.012, cols=52)
    pen.add(out, cloth, flat=False)
    pen.add(lining, "6A6258")
    # The hem, and the long fall in front that his apron was.
    edge = []
    for i in range(53):
        a = 2 * math.pi * i / 52
        w = math.sin(a * 13)
        w = math.copysign(abs(w) ** .6, w)
        edge.append((math.sin(a) * (.377 + .020 * w), -.322, math.cos(a) * (.281 + .020 * w)))
    trim = {1: "8C6A3C", 2: "E08A34", 3: GOLD}[form]
    f.metal(pen, vm.tube(edge, .009, 4), trim, ink=False)
    fall = s.on("_apron", like="hips")
    g = []
    for i in range(9):
        u = i / 8 * 2 - 1
        g.append([(u * (.112 + .02 * j / 6), .060 - .078 * j, .240 + .052 * smoothstep(0, 3, j) + .010 * math.cos(u * 8) * j / 6 + .004 * j) for j in range(7)])
    out, lining = k.shell(g, .012)
    fall.add(out, cloth)
    fall.add(lining, "6A6258")
    # A border of square keys near its foot, and a round clasp on the belt.
    for i in range(4):
        x = (i - 1.5) * .056
        pts = [(x - .020, -.020), (x - .020, .020), (x + .020, .020), (x + .020, -.010), (x - .004, -.010), (x - .004, .004)]
        f.metal(fall, vm.tube([(px, py, 0) for px, py in pts], .0045, 4), trim, tr(0, -.345, .334) @ rot(x=-2), ink=False)
    f.metal(fall, vm.tube([(-.128, -.385, .326), (0, -.387, .338), (.128, -.385, .326)], .010, 5), trim, ink=False)
    clasp = s.on("torso")
    f.metal(clasp, vm.lathe([(.074, 0), (.078, .012), (.062, .024), (.030, .020), (0, .030)], 16), trim, tr(0, .130, .250) @ rot(x=90))
    clasp.add(my.star(.040, .45, 8), HOT if form > 1 else "D9C08A", tr(0, .130, .282), flat=True)


# ------------------------------------------------------------------ the ram

def ram_face(p):
    q = k.mirror(p)
    d = k.ell(p, (0, .030, .500), (.150, .160, .150))
    d = k.su(d, k.cap(p, (0, .020, .560), (0, -.060, .745), .118, .078), .06)
    d = k.su(d, k.cap(q, (.035, .110, .560), (.030, .010, .735), .046, .034), .04)
    d = k.su(d, k.ell(q, (.075, -.045, .600), (.060, .070, .100)), .04)
    d = k.ss(d, k.ell(q, (.112, .058, .640), (.030, .017, .036)), .012)
    d = k.ss(d, k.ell(q, (.038, -.050, .815), (.014, .010, .020)), .008)
    return k.ss(d, k.cap(p, (0, -.105, .830), (0, -.120, .650), .006), .008)


def ram(b, s, form):
    pen = s.on("_ram")
    skin, plate, dark = paints(form)
    m = rot(x=90)
    if form < 3:
        # The block of mountain he was bolted to, with the bolts still in.
        stone = my.rock("786F64", "B4AA99", "DDD5C5", 9, 17) if form == 1 else my.rock("48444A", "857870", "D08A3E", 9, 17)
        pen.add(my.crag(8, (.272, .272, .225), 24, .018, .14), stone, tr(0, 0, .505), flat=True)
        pen.add(my.crag(9, (.225, .225, .150), 18, .014, .14), stone, tr(0, 0, -.300), flat=True)
        for i in range(3):
            a = math.radians(90 + 120 * i)
            f.metal(pen, k.block(.060, .024, .600, .006), my.rock(RUST, IRON, "8A9099", 14, 2) if form == 1 else my.rock("7A4A24", "B87432", None, 14, 2), tr(math.cos(a) * .215, math.sin(a) * .215, .080) @ rot(z=90 + 120 * i - 90), flat=True)
        ring = tr(0, 0, .705) @ rot(y=0)
        f.metal(pen, vm.lathe([(.058, -.02), (.060, .014), (.044, .032), (0, .036)], 8), IRON if form == 1 else "B87432", ring @ m)
        pen.add(my.link(.050, .014, 1.0, 12), "5C626Bm" if form == 1 else "glow:FFB044", tr(0, -.020, .752) @ rot(x=60))
        if form == 2:
            for deg, rows in ((70, 1), (150, -1), (215, 1), (290, -1), (10, 1)):
                pts = []
                for j in range(5):
                    a = math.radians(deg + rows * (7 if j % 2 else -5) + j * 4)
                    z = .345 + j * .072
                    q = math.sqrt(max(1 - ((z - .505) / .215) ** 2, .08))
                    pts.append((math.cos(a) * .246 * q, math.sin(a) * .246 * q, z))
                pen.add(zigzag(pts, .013), HOT)
        return
    # A battering ram as they used to cast them: a bronze head with curled horns.
    VIEW_ = (0, .010, .560)
    low, high = f.rgb("B8782A"), f.rgb("FFD683")
    pen.add(k.sculpt(ram_face, VIEW_, k.dense_front(18, 9), [-78, -56, -40, -28, -17, -7, 2, 11, 21, 33, 48, 66, 80], .40), lambda co: f.blend(low, high, smoothstep(-.12, .16, co[1] + .3 * (co[2] - .5))))
    for q in (-1, 1):
        pts, n = [], 15
        for i in range(n):
            a = math.radians(70 + 410 * i / (n - 1))
            r = .150 * (1 - .62 * i / (n - 1))
            pts.append(((.120 + .105 * i / (n - 1)) * q, .020 + math.sin(a) * r, .500 - math.cos(a) * r * 1.0))
        f.metal(pen, f.horn(pts, .058, .010, 9, ridges=11, deep=.18, per=1), GOLD)
        e = f.surface(ram_face, VIEW_, .100 * q, .052)
        pen.add(vm.ellipsoid(.022, .012, .014, 9, 5), HOT, tr(e.x, e.y, e.z + .004) @ rot(y=48 * q))
    # Curls of fleece between the horns.
    for row, (y, z, n) in enumerate(((.170, .560, 3), (.186, .500, 4), (.178, .440, 5))):
        for i in range(n):
            x = (i - (n - 1) / 2) * .056
            f.metal(pen, my.scroll(.032, .9, .84, 5, hand=1 if (i + row) % 2 else -1, sides=5), "FFE3A0", tr(x, y - 1.1 * x * x * 3, z) @ rot(x=-62 + row * 8, y=60 * x))
    f.metal(pen, vm.lathe([(.180, .300), (.214, .318), (.214, .372), (.186, .392)], 20), GOLD, m)
    f.metal(pen, vm.lathe([(.000, -.420), (.110, -.405), (.176, -.340), (.190, -.250), (.190, -.215), (.165, -.200)], 18), skin and (lambda co: f.rgb("D09438")), m)
    f.metal(pen, vm.torus(.190, .014, 24, 5), GOLD, m @ tr(0, -.232, 0))
    for i in range(3):
        f.metal(pen, k.block(.050, .022, .500, .006), GOLD, rot(z=120 * i) @ tr(0, .215, .060), flat=True)


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({})                       # every part is painted here
    body(b, s, form)
    head(b, s, form)
    lights(b, s, form)
    back(b, s, form)
    shoulders(b, s, form)
    chains(b, s, form)
    kilt(b, s, form)
    ram(b, s, form)
