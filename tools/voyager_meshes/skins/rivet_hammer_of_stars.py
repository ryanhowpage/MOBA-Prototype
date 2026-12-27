"""Hammer Of Stars (Flagship): Rivet, and three hammers.

Plain Hammer: a dock hand in a canvas coat and a knit cap pulled over his sealed
helmet, with a sledge from the tool shed. Bright Runes: black steel and bronze,
square runes lit down both arms and on the face of a square hammer. Small Sun: a
star smith in midnight and gold, his hammer a small sun in a golden cage.
"""

import math

import vm
from skinkit import Skin
from skins import _engines as e
from skins._engines import metal, pick
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k
from voyagers import rivet as smith

SUN, EYE = "FFD166g", "FFDC8Cg"
BODY, HELM = smith.BODY, smith.HELM
BRONZE, GOLD = "B9803A", "F0BC4A"
NIGHT, NIGHT_LT = "1B1230", "43305F"
STEEL, STEEL_LT = "383A42", "8C8E9A"
# Square runes, strokes on a grid of three by three.
# Closed and even on both sides: no hooks, no bent arms, nothing that is a letter of a real script.
RUNES = [[[(0, 0), (0, 2), (2, 2), (2, 0)], [(1, 0), (1, 1)]], [[(0, 0), (0, 2), (2, 2), (2, 0), (0, 0)], [(1, .8), (1, 1.2)]], [[(0, 1), (0, 2), (2, 2), (2, 1), (0, 1)], [(1, 1), (1, 0)]],
         [[(0, 2), (0, 0), (2, 0), (2, 2)], [(1, 2), (1, 1)]], [[(0, 0), (0, 1), (2, 1), (2, 0), (0, 0)], [(1, 1), (1, 2)]]]


def rune(i, size, thick=.010, deep=.010):
    """One square rune facing +Z, `size` across."""
    parts, u, w = [], size / 2, thick
    for line in RUNES[i % len(RUNES)]:
        for (x0, y0), (x1, y1) in zip(line, line[1:]):
            a, b = (x0 - 1) * u, (y0 - 1) * u
            c, d = (x1 - 1) * u, (y1 - 1) * u
            parts.append(vm.moved(k.bar(abs(c - a) + w, abs(d - b) + w, deep), tr((a + c) / 2, (b + d) / 2, 0)))
    return vm.merge(*parts)


def mallet(size, thick, deep):
    """A square hammer facing +Z, head up, `size` tall."""
    head = vm.moved(k.block(size * .78, size * .36, deep, thick * .25), tr(0, size * .30, 0))
    caps = [vm.moved(k.block(size * .13, size * .46, deep * 1.15, thick * .2), tr(size * .42 * q, size * .30, 0)) for q in (-1, 1)]
    return vm.merge(head, *caps, vm.moved(k.bar(thick, size * .66, deep), tr(0, -size * .17, 0)))


def build(b, form):
    s = Skin(b, __file__, form)
    off = list(range(2, 27)) + list(range(31, 51)) + list(range(73, 81)) + list(range(84, 88)) + list(range(97, 105)) + list(range(111, 118)) + list(range(145, 184))
    off += pick(form, [57, 65, 137], [55, 58, 63, 66, 132, 133, 134, 135, 137, 29, 30], [55, 58, 63, 66, 132, 133, 134, 135, 137, 29, 30, 56, 57, 64, 65])
    s.body(drop=off)
    pick(form, dock, steel, night)(s)
    hammer(s, form)
    for q, arm in ((1, "arm_l"), (-1, "arm_r")):
        shoulder(s, form, arm, q)
    # His team, front and back, whatever he wears.
    s.light("torso", (0, .560, pick(form, -.262, -.268, -.285)), .240)


def hoop(skin, y, lift, step=15, a0=0, a1=360):
    return [skin.around(d, y, lift)[0] for d in range(a0, a1, step)]


# ---------------------------------------------------------------- form 1

def dock(s):
    pen = s.on("torso")
    coat = e.worn("8A7650", "BFA878", 8, 1)
    dark = "5C4A30"
    # The coat, open at the front over a cream sweater, down past the belt.
    ys = [.660, .560, .420, .300, .205]
    out, back = BODY.sheet([20, 26, 30, 32, 34], [340, 334, 330, 328, 326], ys, .026, .018, 24)
    pen.add(out, coat)
    pen.add(back, dark)
    low = [(math.sin(math.radians(d)), math.cos(math.radians(d))) for d in range(34, 328, 14)]
    for x0, z0 in [(0, 0)]:
        import bmesh
        bm = bmesh.new()
        grid = [[bm.verts.new((x * r, y, z * r * .80)) for x, z in low] for y, r in ((.115, .318), (.02, .325), (-.09, .345), (-.180, .362), (-.176, .345), (.02, .308), (.115, .300))]
        for a, c in zip(grid, grid[1:]):
            for i in range(len(low) - 1):
                bm.faces.new((a[i], c[i], c[i + 1], a[i + 1]))
        pen.add(bm, coat)
    for q in (-1, 1):
        pen.add(vm.tube([BODY.around(d * q, y, .034)[0] for d, y in zip((20, 26, 30, 32, 34), ys)], .012, 5), dark)
        # Pocket flaps and horn toggles.
        p, n = BODY.around(52 * q, .330, .044)
        pen.add(k.block(.130, .050, .016, .004), dark, local=k.place(p, n), flat=True)
        for y in (.540, .430):
            p, n = BODY.around(20 * q, y, .040)
            pen.add(vm.cylinder(.012, .012, .060, 6, .004), "F1E4C4", local=k.place(p, n) @ rot(z=90 + 12 * q))
    # The sweater: ribs, and a rolled neck under the helmet.
    for d in range(-20, 21, 8):
        pen.add(vm.tube([BODY.around(d, y, .006)[0] for y in (.640, .520, .400, .300, .215)], .014, 5), "F0E6CE")
    neck = [(.180 * math.sin(a), .700, .140 * math.cos(a)) for a in [math.tau * i / 18 for i in range(18)]]
    pen.add(k.sweep(neck, (0, 1, 0), k.chamfered(.080, .050, .020), close=True), e.worn("D8CBAC", "F6EDD8", 18))
    collar = [(.240 * math.sin(a), .690 - .02 * abs(math.cos(a)), .190 * math.cos(a)) for a in [math.radians(d) for d in range(40, 321, 20)]]
    pen.add(k.sweep(collar, (0, 1, 0), k.chamfered(.110, .030, .010)), dark)
    # Rope over one shoulder and a belt pouch with a rule in it.
    rope = [BODY.around(d, y, .052)[0] for d, y in ((-150, .30), (-120, .22), (-80, .26), (-48, .36), (-22, .47), (6, .57), (34, .645), (70, .690))]
    pen.add(vm.tube(e.f.spline(rope, 4), .022, 6), e.worn("B08A4E", "E2C484", 40))
    tools(s, "6A4A2C", "8E8A82")
    # A knit cap pulled down over the helmet, with a fold and a bobble.
    head = s.on("head")
    rows = [(.0, .178, .196), (.060, .180, .198), (.120, .164, .180), (.175, .118, .130), (.205, .055, .060)]
    cap = k.Skin(rows[::-1], 2.2)
    head.add(cap.mesh(26, cap0=.3, cap1=0), e.worn("B4572C", "DA7E42", 22), local=tr(0, .035, -.005))
    for d in range(0, 360, 20):
        head.add(vm.tube([cap.around(d, y, .000)[0] + Vector((0, .035, -.005)) for y in (.055, .120, .170, .200)], .010, 4), "C4642F")
    head.add(k.sweep([cap.around(d, .030, .010)[0] + Vector((0, .035, -.005)) for d in range(0, 360, 15)], (0, 1, 0), k.chamfered(.070, .026, .010), close=True), e.worn("C96A34", "EFA05A", 26))
    head.add(vm.ellipsoid(.046, .042, .046, 10, 7), "F0E6CE", local=tr(0, .262, -.005))


def tools(s, leather, iron):
    """The belt's tools, on their own pivot at his left hip."""
    pen = e.hung(s, "_tools", TOOLS)
    pen.add(k.block(.080, .150, .130, .012, (1.05, 1.1)), leather, local=tr(.335, .085, -.02), flat=True)
    pen.add(k.block(.090, .050, .140, .008), leather, local=tr(.338, .150, -.02), flat=True)
    metal(pen, k.bar(.016, .170, .020), iron, tr(.338, .185, .012) @ rot(x=8), flat=True)
    metal(pen, k.block(.030, .040, .070, .006), iron, tr(.338, .275, .024) @ rot(x=8), flat=True)
    pen.add(vm.cylinder(.012, .012, .110, 6), "D9A24A", local=tr(.338, .190, -.050) @ rot(x=-6))


TOOLS = (.320, .150, -.02)


# ---------------------------------------------------------------- form 2 and 3

def panels(pen, low, high, trim, rows):
    """Overlapping bands of plate round his body, each with a bright lower edge."""
    for i, (y0, y1) in enumerate(rows):
        out, back = BODY.sheet(0, 354, [y0, (y0 + y1) / 2, y1], .024, .018, 26)
        metal(pen, vm.merge(out, back), e.worn(low, high, 9, i))
        metal(pen, k.sweep(hoop(BODY, y1 + .006, .030, 15), (0, 1, 0), k.chamfered(.020, .012, .003), close=True), trim, flat=True, ink=False)


def tabard(s, color, edge, sign, f):
    """A long front piece that hangs on his own _apron pivot."""
    pen = e.hung(s, "_apron", (0, .15, .20))
    rows = ((.120, .120, .235), (-.05, .128, .262), (-.24, .134, .272), (-.40, .128, .262), (-.50, .0, .255))
    pts = []
    import bmesh
    for dz, paint in ((0, color), (.004, None)):
        bm = bmesh.new()
        g = [[bm.verts.new((x * w, y, z + (.012 if dz == 0 else .0) - .030 * abs(x) ** 2)) for x in (-1, -.5, 0, .5, 1)] for y, w, z in rows[:4]]
        tip = bm.verts.new((0, rows[4][0], rows[4][2] + (.012 if dz == 0 else 0)))
        for a, c in zip(g, g[1:]):
            for i in range(4):
                bm.faces.new((a[i], c[i], c[i + 1], a[i + 1]))
        for i in range(4):
            bm.faces.new((g[3][i], tip, g[3][i + 1]))
        if dz:
            bmesh.ops.reverse_faces(bm, faces=bm.faces)
        pen.add(bm, color)
    line = [Vector((-w, y, z - .016)) for y, w, z in rows[:4]] + [Vector((0, -.505, .266))] + [Vector((w, y, z - .016)) for y, w, z in rows[:4]][::-1]
    metal(pen, k.sweep(line, (0, 0, 1), k.chamfered(.018, .016, .004)), edge, flat=True, ink=False)
    if f == 2:
        for i, y in enumerate((-.02, -.15, -.28)):
            r = (.040, .052, .036)[i]
            pen.add(e.slab_star(4, r, r * .34, .012), sign, local=tr(0, y, .284 - abs(y + .24) * .04), flat=True)
    else:
        for y, r, n in ((-.05, .045, 4), (-.18, .062, 8), (-.33, .040, 4)):
            pen.add(e.slab_star(n, r, r * .36, .014), sign, local=tr(0, y, .286 - abs(y + .24) * .05), flat=True)


def visor(s, f):
    """The helmet: square cheeks and brow in form 2, a rayed crown in form 3."""
    pen = s.on("head")
    low, high = pick(f, 0, (STEEL, STEEL_LT), (NIGHT, NIGHT_LT))
    trim = pick(f, 0, BRONZE, GOLD)
    dome = k.Skin([(.220, .060, .066), (.200, .118, .130), (.150, .164, .180), (.080, .182, .200), (.030, .184, .204)], 2.8 if f == 2 else 2.2)
    metal(pen, dome.mesh(26, cap0=.3, cap1=0), e.worn(low, high, 10))
    metal(pen, k.sweep(hoop(dome, .046, .004), (0, 1, 0), k.chamfered(.044, .022, .006), close=True), trim, flat=True)
    for q in (-1, 1):
        # Cheek plates that meet over the breather.
        plate = [HELM.around(d * q, y, .020)[0] for d, y in ((96, -.02), (62, -.075), (34, -.110), (8, -.135))]
        metal(pen, k.sweep(plate, (0, 1, 0), [k.chamfered(w, .026, .006) for w in (.120, .085, .070, .060)]), e.worn(low, high, 10, q), flat=True)
        metal(pen, k.sweep([p + Vector((0, h, .004)) for p, h in zip(plate, (.060, .044, .036, .030))], (0, 1, 0), k.chamfered(.012, .032, .003)), trim, flat=True, ink=False)
    # Eyes behind the glass.
    for q in (-1, 1):
        p, n = HELM.around(24 * q, -.018, .018)
        pen.add(k.block(.056, .020, .010, .003), EYE, local=k.place(p, n) @ rot(z=8 * q), flat=True)
    if f == 2:
        # Two square horns of plate and a star on the brow.
        p, n = dome.around(0, .112, .006)
        pen.add(e.slab_star(4, .046, .015, .012), EYE, local=k.place(p, n), flat=True)
        for q in (-1, 1):
            horn = [(.186 * q, .060, .0), (.236 * q, .085, -.005), (.252 * q, .160, -.010), (.226 * q, .235, -.010)]
            metal(pen, k.sweep(horn, (0, 0, 1), [k.chamfered(w, w, .008) for w in (.075, .066, .050, .022)]), BRONZE, flat=True)
        ridge = [(0, y, z) for y, z in ((.090, .206), (.165, .170), (.222, .080), (.232, -.020), (.200, -.130), (.100, -.204))]
        metal(pen, k.sweep(ridge, (1, 0, 0), k.chamfered(.050, .026, .006)), BRONZE, flat=True)
    else:
        # A crown of rays behind the brow, longest on top, and one star in front.
        for i in range(11):
            a = lerp(-100, 100, i / 10)
            ln = .150 if i % 2 == 0 else .092
            m = tr(0, .075, -.045) @ rot(z=-a) @ tr(0, .180, 0)
            metal(pen, k.shard([(-.017, 0, 0), (.017, 0, 0), (0, 0, -.010), (0, 0, .010), (0, ln, 0)], 0), GOLD, m, flat=True, ink=i % 2 == 0)
        ring = [tr(0, .075, -.045) @ rot(z=-a) @ Vector((0, .184, 0)) for a in range(-112, 113, 14)]
        metal(pen, k.sweep(ring, (0, 0, 1), k.chamfered(.024, .026, .005)), GOLD, flat=True)
        p, n = dome.around(0, .108, .010)
        pen.add(e.slab_star(4, .070, .020, .018), EYE, local=k.place(p, n), flat=True)
        for d, y in ((40, .13), (64, .10), (52, .175), (-40, .13), (-64, .10), (-52, .175), (150, .12), (-150, .12), (180, .17)):
            p, n = dome.around(d, y, .003)
            pen.add(e.slab_star(4, .016, .005, .006), EYE, local=k.place(p, n), flat=True)


def steel(s):
    pen = s.on("torso")
    panels(pen, STEEL, STEEL_LT, BRONZE, ((.670, .520), (.535, .385), (.400, .250), (.270, .205)))
    # A square breastplate with a hammer between two stars.
    p, n = BODY.around(0, .470, .030)
    m = k.place(p, n)
    metal(pen, k.block(.270, .250, .040, .012), BRONZE, m, flat=True)
    metal(pen, k.block(.226, .206, .050, .010), "1D1E22", m, flat=True)
    pen.add(mallet(.128, .026, .018), EYE, local=m @ tr(0, -.004, .030), flat=True)
    for x in (-.080, .080):
        pen.add(e.slab_star(4, .026, .009, .014), EYE, local=m @ tr(x, -.048, .030), flat=True)
    for x in (-.118, .118):
        for y in (-.108, .108):
            metal(pen, vm.ellipsoid(.013, .013, .010, 7, 4), "E9C98A", m @ tr(x, y, .022), ink=False)
    collar = [(.225 * math.sin(a), .690, .175 * math.cos(a)) for a in [math.tau * i / 16 for i in range(16)]]
    metal(pen, k.sweep(collar, (0, 1, 0), k.chamfered(.070, .044, .012), close=True), BRONZE, flat=True)
    tabard(s, e.worn("4A2430", "6E3A44", 9), BRONZE, EYE, 2)
    tools(s, "3A2A22", "B9803A")
    p = tr(0, .165, .240)
    metal(pen, k.block(.150, .100, .040, .010), BRONZE, p, flat=True)
    pen.add(e.slab_star(4, .034, .011, .012), EYE, local=p @ tr(0, 0, .022), flat=True)
    visor(s, 2)
    plates(s, 2)


def night(s):
    pen = s.on("torso")
    cloth = e.worn(NIGHT, NIGHT_LT, 5, 3)
    out, back = BODY.sheet(0, 354, [.680, .560, .430, .300, .205], .024, .018, 28)
    pen.add(vm.merge(out, back), cloth)
    # Gold seams that open like a coat, and stars sewn on with thread.
    for q in (-1, 1):
        metal(pen, k.sweep([BODY.around(d * q, y, .034)[0] for d, y in ((40, .670), (30, .56), (20, .44), (15, .32), (14, .205))], (0, 1, 0), k.chamfered(.026, .016, .004)), GOLD, flat=True)
        for stars in (((60, .60), (46, .47), (66, .40), (50, .29)), ((112, .62), (134, .54), (118, .42), (146, .33), (120, .25))):
            pts = [BODY.around(d * q, y, .034)[0] for d, y in stars]
            metal(pen, vm.tube(pts, .0045, 4), GOLD, ink=False)
            for i, (d, y) in enumerate(stars):
                p, n = BODY.around(d * q, y, .034)
                pen.add(e.slab_star(4, .036 if i % 2 == 0 else .024, .009, .010), EYE, local=k.place(p, n), flat=True)
    # A sun on his chest, rays and all.
    p, n = BODY.around(0, .470, .036)
    m = k.place(p, n)
    metal(pen, e.slab_star(16, .150, .098, .030), GOLD, m, flat=True)
    metal(pen, e.forward([(0, .010), (.090, .010), (.090, .030), (.072, .036), (0, .030)], 22), NIGHT, m)
    pen.add(vm.moved(vm.ellipsoid(.060, .060, .024, 16, 6), tr(0, 0, .034)), EYE, local=m)
    collar = [(.235 * math.sin(a), .690 + .025 * (1 - math.cos(a)), .185 * math.cos(a)) for a in [math.tau * i / 18 for i in range(18)]]
    metal(pen, k.sweep(collar, (0, 1, 0), k.chamfered(.080, .036, .010), close=True), GOLD, flat=True)
    tabard(s, e.worn(NIGHT, NIGHT_LT, 5, 8), GOLD, EYE, 3)
    # Coat tails with a gold hem.
    import bmesh
    for a0, a1 in ((62, 172), (188, 298)):
        bm = bmesh.new()
        ang = [math.radians(lerp(a0, a1, i / 8)) for i in range(9)]
        rows = ((.115, .312), (-.05, .330), (-.25, .365), (-.46, .400), (-.458, .385), (-.05, .314), (.115, .296))
        g = [[bm.verts.new((math.sin(a) * r, y - .03 * math.sin(a * 6) * (r > .36), math.cos(a) * r * .82)) for a in ang] for y, r in rows]
        for u, v in zip(g, g[1:]):
            for i in range(8):
                bm.faces.new((u[i], v[i], v[i + 1], u[i + 1]))
        for i in (0, 8):
            bm.faces.new([r[i] for r in g][::-1] if i else [r[i] for r in g])
        pen.add(bm, cloth)
        hem = [Vector((math.sin(a) * .398, -.455 - .03 * math.sin(a * 6), math.cos(a) * .398 * .82)) for a in ang]
        metal(pen, k.sweep(hem, (0, 1, 0), k.chamfered(.026, .016, .004)), GOLD, flat=True)
        for i, (t, y) in enumerate(((.2, -.10), (.55, -.20), (.8, -.06), (.35, -.32), (.72, -.35))):
            a = math.radians(lerp(a0, a1, t))
            r = lerp(.318, .398, (.115 - y) / .575) + .008
            d = Vector((math.sin(a), 0, math.cos(a)))
            pen.add(e.slab_star(4, .034 if i % 2 else .022, .009, .010), EYE, local=k.place(Vector((d.x * r, y, d.z * r * .82)), d), flat=True)
    tools(s, "2A1C44", GOLD)
    p = tr(0, .165, .240)
    metal(pen, e.slab_star(8, .078, .052, .034), GOLD, p, flat=True)
    pen.add(vm.ellipsoid(.030, .030, .014, 10, 5), EYE, local=p @ tr(0, 0, .020))
    visor(s, 3)
    plates(s, 3)


def plates(s, f):
    """The rune plates: three down each forearm, on _runes_l and _runes_r."""
    for q, node in ((1, "_runes_l"), (-1, "_runes_r")):
        pen = s.on(node)
        for i, y in enumerate((-.300, -.390, -.480)):
            for side in range(3):
                deg = 90 * q + (side - 1) * 82
                m = tr(0, y, 0) @ rot(y=deg) @ tr(0, 0, .142)
                metal(pen, k.block(.086, .078, .018, .006), pick(f, 0, "1D1E22", GOLD), m, flat=True, ink=side == 1)
                if f == 3:
                    metal(pen, k.block(.070, .062, .022, .004), NIGHT, m, flat=True, ink=False)
                pen.add(rune(i * 2 + side + (q > 0), .044, .010, .010), EYE, local=m @ tr(0, 0, .013), flat=True)


def shoulder(s, f, arm, q):
    pen = s.on(arm)
    ys = pick(f, (.140, .100, .040, -.030), (.160, .120, .040, -.050), (.170, .130, .050, -.040))
    cap = k.Skin([(ys[0], .070, .085), (ys[1], .130, .150), (ys[2], .158, .178), (ys[3], .164, .184)], pick(f, 2.3, 4.0, 2.2))
    at = tr(.028 * q, 0, 0)
    if f == 1:
        pen.add(cap.mesh(20, cap0=.3, cap1=0), e.worn("8A7650", "BFA878", 8, 2), local=at)
        for d in (60, 120):
            pen.add(vm.tube([cap.around(d * q, y, .003)[0] for y in ys], .007, 5), "5C4A30", local=at)
        # The rolled cuff over the sweater's sleeve.
        pen.add(k.sweep([(.125 * math.sin(a), -.150, .122 * math.cos(a)) for a in [math.tau * i / 16 for i in range(16)]], (0, 1, 0), k.chamfered(.070, .030, .010), close=True), "F0E6CE")
    elif f == 2:
        metal(pen, cap.mesh(24, cap0=.4, cap1=0), e.worn(STEEL, STEEL_LT, 9, 2 + q), at)
        for y in (.118, -.040):
            metal(pen, k.sweep([cap.around(d, y, .004)[0] for d in range(0, 360, 15)], (0, 1, 0), k.chamfered(.026, .018, .005), close=True), BRONZE, at, flat=True)
        for i, d in enumerate((90 * q, 30 * q, 150 * q)):
            p, n = cap.around(d, .040, .006)
            pen.add(rune(i + 1, .074, .014, .014), EYE, local=at @ k.place(p, n), flat=True)
    else:
        metal(pen, cap.mesh(24, cap0=.3, cap1=0), e.worn("D09A30", "FFDA7A", 8, q), at)
        # Rays of a rising sun stand round the edge.
        for i in range(7):
            d = (90 + (i - 3) * 27) * q
            p, n = cap.around(d, .010, -.004)
            ln = .105 if i % 2 else .070
            m = at @ k.place(p, n) @ rot(x=-38)
            metal(pen, k.shard([(-.026, 0, 0), (.026, 0, 0), (0, .020, 0), (0, -.012, 0), (0, 0, ln)], 0), GOLD, m, flat=True)
        for i, d in enumerate((90 * q, 25 * q, 155 * q)):
            p, n = cap.around(d, .080, .004)
            pen.add(e.slab_star(4, .050 if i == 0 else .030, .012, .012), EYE, local=at @ k.place(p, n), flat=True)
        pen.add(k.sweep([cap.around(d, .118, .003)[0] for d in range(0, 360, 20)], (0, 1, 0), k.chamfered(.020, .010, .003), close=True), NIGHT, local=at)
    pen.add(k.sweep([cap.around(d, ys[3] - .004, .004)[0] for d in range(0, 360, 15)], (0, 1, 0), k.chamfered(.026, .016, .004), close=True), "team", local=at)


# ---------------------------------------------------------------- the hammers

def hammer(s, f):
    pen = s.on("_hammer")
    top = -.500
    wood = pick(f, e.worn("8A5A30", "C98F52", 22), "26272C", NIGHT)
    pen.add(vm.cylinder(.027, .024, .80, 8, .006), wood, local=tr(0, -.510, 0))
    metal(pen, vm.lathe([(.0, .272), (.030, .276), (.040, .296), (.036, .318), (.0, .330)], 10), pick(f, "8E8A82", BRONZE, GOLD))
    wrap = pick(f, "4A3524", "6E3A44", "7A5AA8")
    for i in range(7):
        pen.add(vm.torus(.029, .008, 10, 5), wrap, local=tr(0, -.085 + .030 * i, 0))
    if f == 1:
        # Straight out of the tool shed.
        head = k.sweep([(x, top, 0) for x in (-.185, -.175, -.150, -.060, .060, .150, .175, .185)], (0, 1, 0), [k.chamfered(a, a, a * .28) for a in (.110, .128, .134, .112, .112, .134, .128, .110)])
        metal(pen, head, e.worn("63605C", "B4B0A8", 9), flat=True)
        metal(pen, k.block(.080, .140, .080, .008), "4A4845", tr(0, top, 0), flat=True)
        pen.add(k.bar(.040, .136, .012), "E2A23A", local=tr(.0, top, .068), flat=True)
        return
    if f == 2:
        head = k.sweep([(x, top, 0) for x in (-.205, -.190, -.105, -.090, .090, .105, .190, .205)], (0, 1, 0), [k.chamfered(a, a, .020) for a in (.170, .200, .200, .170, .170, .200, .200, .170)])
        metal(pen, head, e.worn(STEEL, STEEL_LT, 9), flat=True)
        for x in (-1, 1):
            metal(pen, k.block(.026, .214, .214, .010), BRONZE, tr(.112 * x, top, 0), flat=True)
            pen.add(k.block(.010, .130, .130, .004), SUN, local=tr(.206 * x, top, 0), flat=True)
        for i in range(4):
            m = tr(0, top, 0) @ rot(x=90 * i)
            pen.add(rune(i, .100, .016, .016), SUN, local=m @ tr(0, 0, .087), flat=True)
        metal(pen, k.sweep([(0, y, 0) for y in (-.405, -.380, -.340)], (1, 0, 0), [k.chamfered(a, a, .012) for a in (.110, .090, .062)]), BRONZE, flat=True)
        return
    # A small sun held in a cage of gold.
    sun = s.on("_sun")
    sun.add(vm.ellipsoid(.138, .138, .138, 20, 12), SUN)
    for i in range(10):
        a, y = i * 2.4, 1 - 2 * (i + .5) / 10
        r = math.sqrt(1 - y * y)
        d = Vector((r * math.cos(a), y, r * math.sin(a)))
        ln = .045 if i % 2 else .030
        sun.add(k.shard([(-.022, 0, 0), (.022, 0, 0), (0, .022, 0), (0, -.022, 0), (0, 0, ln)], 0), SUN, local=k.place(d * .130, d), flat=True)
    for x in (-1, 1):
        # The two faces he strikes with.
        rows = [(.150 * x, .150), (.166 * x, .184), (.200 * x, .184), (.214 * x, .150)]
        metal(pen, k.sweep([(q, top, 0) for q, _ in rows], (0, 1, 0), [k.chamfered(a, a, .030) for _, a in rows]), e.worn("D09A30", "FFDA7A", 9, x), flat=True)
        pen.add(e.slab_star(8, .074, .030, .012), SUN, local=tr(.216 * x, top, 0) @ rot(y=90), flat=True)
        metal(pen, k.block(.012, .192, .192, .006), NIGHT, tr(.183 * x, top, 0), flat=True)
    for i in range(4):
        m = tr(0, top, 0) @ rot(x=45 + 90 * i)
        metal(pen, k.sweep([(-.160, .080, 0), (-.090, .150, 0), (0, .172, 0), (.090, .150, 0), (.160, .080, 0)], (0, 0, 1), k.chamfered(.016, .018, .004)), GOLD, m, flat=True)
    metal(pen, vm.moved(vm.torus(.172, .009, 24, 5), rot(z=90)), GOLD, tr(0, top, 0))
    metal(pen, vm.lathe([(.030, -.300), (.052, -.325), (.034, -.335), (.060, -.340), (.050, -.352), (.0, -.350)], 12), GOLD)
