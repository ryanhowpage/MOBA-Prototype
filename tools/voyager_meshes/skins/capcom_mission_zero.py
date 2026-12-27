"""Mission Zero (Flagship): Capcom, who has talked down forty crews.

Desk Operator: shirt sleeves, a white waistcoat, a thin tie (_tie), and a
little green screen where the drone was. Control Room: a navy coat with tails
(_tails) and three consoles floating round him (_desk_l, _desk_r, _desk_b).
Conductor: a white tailcoat, a cape that is a map of the planets (_cape,
_cape_low), satellites on two orbits (_orbit_a, _orbit_b) and a baton.
"""

import math

import vm
from skinkit import Skin, Swap
from skins import _signals as sig, _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SWAP = {
    "39445A": ("23262E", "1D2C52", "141B38"), "232A38": ("16181E", "121A30", "0B1024"), "F0B23C": ("8C939E", "D9A83E", "F0B840"),
    "D9682F": ("23262E", "D9A83E", "F0B840"), "F6F0E2": ("F4EEDC", "ECE6D8", "FBF8F2"), "E9E1CF": ("E9E1CF", "D9D2C2", "F1EDE4"),
    "2E384B": ("C9D7E8", "1D2C52", "FBF8F2"), "F2DA62": ("4DF5B8", "4DF5B8", "7CF7D0"), "8E846F": ("8E846F", "8E846F", "C8B890"), "A9B0B8": ("A9B0B8",) * 3,
}
# (height, half width, half depth) of what he wears over the suit.
BODY = k.Skin([(.700, .150, .134), (.665, .200, .156), (.60, .226, .178), (.52, .230, .184), (.42, .220, .178), (.32, .208, .168), (.22, .207, .164), (.12, .210, .164)], 2.3)
MINT, LINE = "3DF0ACg", "A8FFE0g"
CREAM, GRAY, BLACK, NAVY, GOLD = "E9DFC4", "8C939E", "17191F", "1D2C52", "F0B840m"


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap(sig.swaps(SWAP, form - 1))
    gone = list(range(8, 12)) + list(range(15, 24)) + list(range(45, 135)) + [28, 29, 191, 192, 193, 235] + list(range(41, 45)) + list(range(251, 330)) + ["tablet"]
    if form > 1:
        gone += list(range(198, 203)) + [203, 204, 205, 206]
    if form == 3:
        gone += [13, 12, 14, 38, 39, 40]
    s.body(drop=gone, change=lambda p: dress(p, form))
    (desk, room, conductor)[form - 1](s)
    if form > 1:
        glass(s, form)
    sig.trim(b)


def dress(p, form):
    """The suit is one paint. Trousers, sleeves and helmet each get their own."""
    legs = p["node"] in ("leg_l", "leg_r")
    if p["role"] == "hull+ink":
        c = (("3A3F4C", "17203A", "141B38") if legs or p["i"] == 1 else ("C9D7E8", "1D2C52", "FBF8F2"))[form - 1]
        low = ("3A3F4C", "17203A", "141B38")[form - 1] if p["i"] == 0 else c
        p["role"], p["color"] = "rgb:FFFFFF+ink", lambda co: sig.rgb(low if co[1] < .150 else c)
    elif legs and "boot" not in "".join(p["by"]) and p["i"] in (136, 137, 138, 139, 140, 149, 150, 151, 152, 153, 154, 155):
        return False
    return None


def glass(s, form):
    """The visor turns into a screen: dark glass, a green trace across it."""
    from voyagers import capcom as cp
    pen = s.on("head")
    a = [lerp(-78, 78, i / 20) for i in range(21)]
    grid = [[cp.MASK.around(d, lerp(.090 - .012 * (d / 80) ** 2, -.050 + .026 * smoothstep(30, 78, abs(d)), j / 5), .010)[0] for j in range(6)] for d in a]
    pen.add(k.shell(grid, .008)[0], sig.fade("06120F", "124238", -.05, .10), ao=False)

    def wave(d):
        return .024 + (.034 * math.sin(d * .22) * math.exp(-(d / 26) ** 2) if form == 2 else .016 * math.sin(math.radians(d * 2.3)))
    pen.add(vm.tube([cp.MASK.around(d, wave(d), .0135)[0] for d in [lerp(-66, 66, i / 30) for i in range(31)]], .0042, 4), MINT)
    for y, e in ((.070, 40), (-.022, 34)):
        pen.add(vm.tube([cp.MASK.around(d, y, .0125)[0] for d in [lerp(-e, e, i / 10) for i in range(11)]], .0018, 3), LINE)


def monitor(pen, m, w, h, shell, rows=(), wave=None, keys=0, deep=.10, trim="8C939E"):
    """A vintage console: a tube in a case, and a slanted desk of keys below."""
    sig.screen(pen, m, w, h, shell, None, MINT, deep, "0A2A22", rows, wave, .020)
    pen.add(k.block(w * .72, h * .74, .07, .014), trim, m @ tr(0, 0, -deep / 2 - .026), flat=True)
    if keys:
        d = m @ tr(0, -h / 2 - .008, deep / 2 + .010) @ rot(x=32)
        pen.add(k.block(w, .024, .120, .006), shell, d, flat=True)
        for i in range(keys):
            for j in range(2):
                c = ("F0B840g", "F4EEDCn", MINT, "F4EEDCn")[(i + j * 3) % 4]
                pen.add(k.bar(w / keys * .55, .014, .026), c, d @ tr((i - (keys - 1) / 2) * w / keys * .9, .014, -.026 + .046 * j), flat=True)


# ------------------------------------------------------------------ the desk

def desk(s):
    # A white waistcoat, buttoned, with a pocket full of pens.
    pen = sig.coat(s, BODY, .16, .690, "F7F3E8", "C9D7E8", "B9B2A0", v=.50)
    for i in range(4):
        sig.stud(pen, k.place(*BODY.around(14, .20 + .078 * i, .006)), .012, BLACK)
    p, n = BODY.around(-36, .545, .008)
    m = k.place(p, n)
    pen.add(k.block(.080, .070, .012, .004), "E4DDCA", m, flat=True)
    for x, c in ((-.022, "C8402E"), (0, "2F63B8"), (.020, BLACK)):
        pen.add(k.bar(.010, .046, .010), c + "n", m @ tr(x, .050, .004), flat=True)
    patch(pen, k.place(*BODY.around(38, .555, .006)), .040)
    patch(pen, k.place(*BODY.around(180, .500, .006)), .100)
    s.light("torso", (0, .345, -.180), .22)
    pen.add(vm.band(.075, .120, .206, .156, 2.3, .012, 26), "5A3A22")
    pen.add(k.block(.056, .050, .012, .008), GOLD, tr(0, .097, .162), flat=True)
    # The tie, thin and black.
    t = s.on("_tie")
    t.add(k.block(.042, .036, .030, .008), BLACK, tr(0, 0, .004), flat=True)
    t.add(k.sweep([(0, -.010, .010), (0, -.12, .034), (0, -.24, .044), (0, -.300, .044)], (1, 0, 0), [k.chamfered(.030, .010, .003), k.chamfered(.042, .010, .003), k.chamfered(.050, .010, .003), k.chamfered(.004, .010, .001)]), BLACK, flat=True)
    t.add(k.bar(.056, .010, .016), GOLD, tr(0, -.150, .038), flat=True)
    # Rolled sleeves.
    for arm in ("arm_l", "arm_r"):
        s.on(arm).add(vm.torus(.057, .014, 16, 6), "DDE7F2", tr(0, -.335, 0))
    # The green screen that came along: two loops of aerial, four small fans.
    c = s.on("_crate_spin")
    for turn in (0, 180):
        sig.screen(c, rot(y=turn) @ tr(0, .010, .075), .30, .25, CREAM, None, MINT, .13, "0A2A22",
                   [(-.20, .28, .34), (.0, .12, .72), (-.10, -.04, .54)] if turn else (), None if turn else (lambda u: math.sin(u * 7) * math.exp(-u * u * 2.5)), .026)
    c.add(k.block(.32, .030, .30, .006), "7A5A38", tr(0, -.128, 0), flat=True)
    for e in (-1, 1):
        c.add(vm.tube([(.02 * e, .14, 0), (.14 * e, .31, -.02)], .006, 5), "B9C2D0m")
        c.add(vm.ellipsoid(.014, .014, .014, 8, 5), "team", tr(.14 * e, .315, -.02))
        for z in (-1, 1):
            m = tr(.205 * e, -.10, .15 * z)
            c.add(vm.torus(.068, .010, 16, 4), GRAY, m)
            c.add(vm.torus(.052, .006, 14, 3), "team", m @ tr(0, .006, 0))
            c.add(k.bar(.120, .006, .014), BLACK + "n", m, flat=True)
    # And its keys in his hand.
    t = s.on("_tablet")
    t.add(k.block(.29, .030, .20, .008), CREAM, tr(0, -.004, .07), flat=True)
    for i in range(6):
        for j in range(3):
            t.add(k.bar(.030, .012, .034), (MINT if (i, j) in ((1, 0), (4, 2)) else ("F0B840g" if (i, j) == (3, 1) else BLACK + "n")), tr(-.108 + .043 * i, .016, .022 + .046 * j), flat=True)
    t.add(k.bar(.24, .012, .014), "team", tr(0, -.004, .172), flat=True)


def patch(pen, m, r):
    """The mission's badge: a zero with an orbit through it."""
    pen.add(vm.moved(vm.cylinder(r, r, .008, 20), rot(x=90)), NAVY, m)
    pen.add(vm.moved(vm.torus(r, r * .09, 20, 4), rot(x=90)), "D9A83E", m)
    pen.add(vm.deform(sig.hoop(r * .46, r * .18, .008, 18), lambda c: Vector((c.x * .72, c.y * 1.15, c.z))), "F7F3E8n", m @ tr(0, 0, .008))
    pen.add(vm.deform(sig.hoop(r * .74, r * .07, .006, 20), lambda c: Vector((c.x, c.y * .38, c.z))), MINT, m @ tr(0, 0, .011) @ rot(z=28))


# ------------------------------------------------------------------ the control room

def tails(s, out, lining, edge, y1):
    for a0, a1 in ((108, 176), (184, 252)):
        pen = s.on("_tails", sky.follow(s.b, "_tails", "hips", -.62, -.08, .40), like="hips")
        at = sky.hang(a0, a1, .165, y1, (.212, .168), (.262, .262), 2, .012, lambda u, e=a0 > 180: .34 * (u if e else 1 - u) ** 1.5)
        sky.cloth(pen, at, 10, 7, out, lining, edge, bead=.006, sides=True)


def belt(s, color, buckle):
    pen = s.on("torso")
    pen.add(vm.band(.150, .205, .218, .175, 2.3, .014, 28), color)
    pen.add(vm.band(.168, .187, .2225, .1795, 2.3, .012, 28), "team")
    p, n = BODY.around(0, .178, .022)
    pen.add(k.block(.070, .060, .014, .010), buckle, k.place(p, n), flat=True)


def shoulders(pen, color):
    """Boards on the shoulders, lit in the team's color, with a gold fringe."""
    for e in (-1, 1):
        m = tr(.232 * e, .724, 0) @ rot(z=-10 * e)
        pen.add(vm.lathe([(.080, -.012), (.088, -.003), (.084, .008), (.070, .013)], 16), color, m @ vm.scl(1, 1, 1.15))
        pen.add(k.block(.115, .010, .046, .003), "team", m @ tr(-.008 * e, .016, 0), flat=True)
        for i in range(8):
            a = math.radians(-84 + 24 * i)
            q = Vector((e * math.cos(a) * .082, -.008, math.sin(a) * .094))
            pen.add(vm.tube([q, q + Vector((e * .006 * math.cos(a), -.052, .004 * math.sin(a)))], .011, 4, [.009, .012]), GOLD, m)


def room(s):
    pen = sig.coat(s, BODY, .15, .690, NAVY, "3A4A7A", GOLD)
    sig.lapels(pen, BODY, "121A30", GOLD)
    for q in (-1, 1):
        for i in range(3):
            sig.stud(pen, k.place(*BODY.around(q * 20, .235 + .075 * i, .004)), .015, GOLD)
    p, n = BODY.around(0, .575, -.010)
    pen.add(k.sweep([(0, .690, .140), (0, .60, .172), (0, .47, .186)], (1, 0, 0), [k.chamfered(.026, .010, .003), k.chamfered(.040, .010, .003), k.chamfered(.050, .010, .003)]), "3DB890", flat=True)
    patch(pen, k.place(*BODY.around(42, .530, .010)), .036)
    patch(pen, k.place(*BODY.around(180, .520, .006)), .085)
    shoulders(pen, "D9A83Em")
    belt(s, "121A30", GOLD)
    tails(s, NAVY, "3DB890", GOLD, -.60)
    # Three consoles from the front row.
    l = s.on("_desk_l")
    monitor(l, rot(y=-16), .27, .21, "D5CDB8", wave=lambda u: math.sin(u * 5.2) * .8, keys=5)
    r = s.on("_desk_r")
    monitor(r, rot(y=16), .27, .21, "D5CDB8", [(-.22, .30, .36), (.10, .30, .18), (-.05, .10, .70), (-.18, -.10, .44), (.05, -.28, .66)], keys=5)
    d = s.on("_desk_b")
    m = rot(x=0)
    monitor(d, m, .52, .28, "D5CDB8", deep=.08)
    # The big screen: the world, the ground track over it, a cross where the crew is.
    for i, (x, y, q) in enumerate(((-.13, .03, .062), (.02, .04, .046), (.13, -.01, .056))):
        d.add(sig.flat_hoop(q, .006, 14), "1F9A78g", m @ tr(x, y, .050) @ rot(x=90) @ vm.scl(1, 1, .62))
    d.add(vm.tube([(u * .22, .075 * math.sin(u * 5), .054) for u in [i / 14 * 2 - 1 for i in range(15)]], .0045, 4), "F0B840g", m)
    for q in (l, r):
        q.add(k.block(.20, .150, .012, .006), BLACK, rot(y=-16 if q is l else 16) @ tr(0, 0, -.115), flat=True)
        q.add(k.block(.17, .030, .014, .004), "team", rot(y=-16 if q is l else 16) @ tr(0, .03, -.120), flat=True)
    d.add(k.block(.36, .032, .016, .004), "team", tr(0, 0, -.105), flat=True)
    d.add(k.block(.44, .016, .020, .004), "team", tr(0, .148, 0), flat=True)
    # A flight controller's board in his hand.
    board(s, "121A30", "D9A83Em")
    # The supply drone: a small round relay.
    c = s.on("_crate_spin")
    sig.sat(c, vm.Matrix.Identity(4), 1.75, "ECE6D8", "D9A83E", "1D3F8F", rich=False)


def board(s, base, rim):
    t = s.on("_tablet")
    m = tr(0, 0, .07)
    t.add(k.block(.30, .022, .21, .008), base, m, flat=True)
    t.add(k.block(.31, .010, .22, .004), rim, m @ tr(0, -.010, 0), flat=True)
    t.add(vm.torus(.082, .0035, 24, 4), MINT, m @ tr(-.03, .014, 0))
    t.add(vm.torus(.045, .003, 18, 4), LINE, m @ tr(-.03, .014, 0))
    t.add(vm.ellipsoid(.015, .012, .015, 8, 5), "F0B840g", m @ tr(-.03, .018, 0))
    t.add(vm.ellipsoid(.010, .010, .010, 8, 5), MINT, m @ tr(.028, .018, -.058))
    for i in range(4):
        t.add(k.bar(.040, .012, .020), "F0B840g" if i == 1 else "F4EEDCn", m @ tr(.112, .012, -.066 + .044 * i), flat=True)
    t.add(k.bar(.24, .012, .014), "team", m @ tr(0, 0, .108), flat=True)


# ------------------------------------------------------------------ the conductor

def conductor(s):
    white = lambda co: sig.mix("C6CCDE", "FFFDF8", smoothstep(.10, .55, co.y))
    pen = sig.coat(s, BODY, .15, .690, white, "141B38", GOLD)
    sig.lapels(pen, BODY, "141B38", GOLD, wide=1.05)
    for q in (-1, 1):
        for i in range(3):
            sig.stud(pen, k.place(*BODY.around(q * 22, .235 + .075 * i, .004)), .017, GOLD)
    # A white bow tie, and a sun on a chain under it.
    for q in (-1, 1):
        pen.add(k.block(.060, .046, .024, .010, (1, 1)), "FFFDF8", tr(.036 * q, .690, .152) @ rot(z=10 * q), flat=True)
    pen.add(k.block(.022, .030, .030, .006), GOLD, tr(0, .690, .156), flat=True)
    shoulders(pen, GOLD)
    belt(s, "141B38", GOLD)
    tails(s, white, "141B38", GOLD, -.66)
    cape(s)
    # Helmet: gold wings swept back over the headset and a planet's orbit on top.
    h = s.on("head")
    for e in (-1, 1):
        for i, (ln, up) in enumerate(((.24, 34), (.20, 58), (.15, 82))):
            h.add(sky.leaf(ln, .050 - .006 * i, .012, .04), "F0B840m" if i != 1 else "FFF3D0", tr(.165 * e, .055 - .020 * i, -.030) @ rot(z=-12 * e) @ rot(x=-up), flat=True)
    h.add(sky.leaf(.24, .046, .016, .05), GOLD, tr(0, .135, .130) @ rot(x=-52), flat=True)
    # Baton: ebony, ivory and a lit tip.
    r = s.on("hand_r")
    m = tr(0, -.045, .040) @ rot(x=78)
    r.add(vm.lathe([(.004, -.06), (.020, -.045), (.022, -.015), (.010, .025)], 10), "141B38", m)
    r.add(vm.cylinder(.007, .004, .36, 6), "FFFDF8", m @ tr(0, .020, 0))
    r.add(vm.ellipsoid(.017, .017, .017, 10, 6), MINT, m @ tr(0, .385, 0))
    board(s, "141B38", GOLD)
    # Satellites keep his time.
    for name, r0, n, up in (("_orbit_a", .56, 2, 0), ("_orbit_b", .66, 2, 90)):
        o = s.on(name)
        o.add(sig.flat_hoop(r0, .0075, 44), MINT if name == "_orbit_a" else "F0B840g")
        for i in range(n):
            m = rot(y=180 * i + up) @ tr(0, 0, r0)
            sig.sat(o, m @ rot(y=90), .82, wing="2450B8", rich=False)
    c = s.on("_crate_spin")
    sig.sat(c, vm.Matrix.Identity(4), 2.0, "FFFDF8", "F0B840", "2450B8")


def cape(s):
    """A map of the planets, sewn in gold and green on midnight."""
    c = sig.Cape(s, "_cape", "_cape_low", y=.715, long=1.42, w0=.20, w1=.46, z0=-.185, z1=-.44, folds=3, deep=.020, hem=lambda u: .10 * u * u)
    c.cloth(sig.fade("23408F", "0C1230", -.70, .10), "6A2FA8", GOLD)
    c.strip(.905, "team", .036, .90)
    mid = (0, .47)
    for i, r in enumerate((.085, .150, .215)):
        c.ring(*mid, r, ("F0B840g", MINT, "F0B840g")[i], .008, 26)
    c.ring(*mid, .300, MINT, .007, 22, 118, 242)
    c.ring(*mid, .300, MINT, .007, 22, -52, 52)
    # A sun in the middle and the planets on their rings.
    m = c.spot(*mid, .008)
    c.pen.add(vm.ellipsoid(.046, .046, .018, 16, 6), "FFC64Ag", m)
    for i in range(8):
        c.pen.add(k.bar(.008, .022, .006), "FFC64Ag", m @ rot(z=45 * i) @ tr(0, .064, 0), flat=True)
    for a, r, size, col in ((40, .085, .018, "E9845A"), (200, .150, .028, "58B4F2"), (95, .215, .026, "E8D2A0"), (300, .215, .038, "E0A060"), (165, .300, .030, "7CE0E8"), (20, .300, .024, "B48AF0")):
        x, y = math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r
        t = mid[1] - y / 1.42
        u = x / lerp(.20, .46, t ** .7)
        q = c.spot(u, t, .010)
        c.pen.add(vm.ellipsoid(size, size, size * .45, 12, 6), col, q)
        if col == "E0A060":
            c.pen.add(vm.deform(sig.hoop(size * 1.6, .008, .005, 18), lambda co: Vector((co.x, co.y * .36, co.z))), "FFE9B0", q @ tr(0, 0, size * .4) @ rot(z=20))
    for i in range(9):
        u, t = (i * .618 % 1) * 1.6 - .8, .10 + (i * .377 % 1) * .74
        if abs(u) > .62 or t < .2:
            c.pen.add(sky.star(.014, .3, 4, .004), "FFF0C0g", c.spot(u, t, .008), flat=True)
    # A high collar.
    pen = s.on("torso")
    at = lambda u, t, lift=0.0: Vector((math.sin(math.radians(lerp(100, 260, u))) * (.150 + .035 * t + lift), .700 + .115 * t * (1 - .45 * (2 * u - 1) ** 2), math.cos(math.radians(lerp(100, 260, u))) * (.150 + .030 * t + lift)))
    sky.cloth(pen, at, 12, 3, "0C1230", "0C1230", GOLD, bead=.006, sides=True)
