"""Nightmare (Flagship): Sable.

Form 1, Dark Robe: a sleeper in a pleated night robe, a nightcap, a satin
sleep mask and a pillow on her back. Form 2, Open Eyes: the robe turns black
and ragged, and eyes open all over it. Form 3, Black Mist Horse: a black horse
with a crescent for a horn, hooves, a long mane and a torn cloak.

Pivots of its own (entities/models/skins/sable_nightmare.gd): `_mask`,
`_horse_jaw`, `_mane`, `_tail`, `_cap` and `_eyes`.
"""

import math

import bmesh
import vm
from skinkit import Skin, curve
from skins import _court as court
from skins import _night as night
from skins import _sky as sky
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

# Per form: robe, its hem, lining, trim, dark, blade.
LOOKS = {
    1: dict(robe="4B3C86", low="2A2058", lining="A9B4EC", trim="C9D2F6", dark="1D1638", blade="B9C9F4m"),
    2: dict(robe="2C1C48", low="0E0818", lining="5A2E86", trim="7A5AB4", dark="0A0612", blade="8E7FC4m"),
    3: dict(robe="191226", low="06040A", lining="4A2C78", trim="8F7BD6", dark="08060E", blade="D9D2FFm"),
}
EYES = [1.0, .8, .62, 1.35, 1.8, 1.2, 1.0]


def body(s, look, form):
    change = night.repaint(s, {"857878": look["robe"], "B7925A": look["robe"], "6D4D3B": look["robe"], "4A3428": look["dark"], "9A7152": look["trim"], "17141B": look["dark"], "604434": look["low"],
                               "71573B": look["low"], "987340": look["trim"], "2E2420": look["dark"], "7E6140": look["low"], "231F47": look["lining"], "B68C4F": look["trim"], "332824": look["dark"],
                               "6A4B3A": look["low"], "5A3E6E": look["low"], "77719A": look["blade"], "0E0B14": look["dark"] + "m", "0A080E": "05030A", "C9BBE8": look["trim"]},
                           {"hull": look["robe"] if form < 3 else "1C152C", "rgb:C99C52": look["trim"] + "m"})
    drop = ["cloak", "mantle", "wing", "@_charms", "@_lantern", "@_sash", 1, 2, 3, 20, 21, 25, 26] + list(range(8, 19)) + list(range(260, 278))
    if form < 3:
        drop += ["@_coat_l", "@_coat_r", 28, 29, 30, 31, 34, 35, 38, 39, 53, 54, 65, 66] + list(range(55, 63))
    else:
        drop += [22, 23, 24, 28, 29, 30, 31, 34, 35, 42, 43, 44, 53, 54, 69, 70, 71] + list(range(55, 63))
    s.body(drop=drop, change=change)


def robe(s, look, form):
    """The robe: bodice, skirt and wide sleeves."""
    b = s.b
    t = s.on("torso")
    top = sky.hang(-180, 180, .765, .04, (.165, .128), (.212, .165), 14, .007, None, .8)
    sky.cloth(t, top, 48, 6, sky.fade(look["low"] if form == 2 else look["robe"], look["robe"], .05, .5), look["lining"])
    rag = None if form == 1 else lambda u: .16 * abs(math.sin(u * math.pi * 7)) + .10 * abs(math.sin(u * math.pi * 11 + 1))
    skirt, pen = night.skirt(s, .13, -.86 if form == 1 else -.92, (.190, .155), (.345, .320), sky.fade(look["low"], look["robe"], -.84, -.05), look["lining"], look["trim"] if form == 1 else None,
                             folds=14, deep=.016, nu=64, nv=8, hem=rag)
    # The sash, in the team's light, tied at one side.
    s.band("torso", (0, .085, 0), .196, (1, .84), thick=.024)
    for i, x in enumerate((-.03, .03)):
        s.on("hips").add(vm.ribbon(curve([Vector((.13 + x * .5, .08, .15)), Vector((.15 + x, -.06, .19)), Vector((.16 + x * 1.6, -.26 - .05 * i, .215))], 3), [(0, .2, 1)] * 7, .040, .010), "team", ao=False)
    s.on("hips").add(vm.ellipsoid(.034, .028, .026, 10, 6), look["trim"], tr(.13, .085, .150))
    for arm in ("arm_l", "arm_r"):
        w = night.bones(b, arm)
        pen2 = s.on(arm)
        at = sky.hang(-180, 180, .075, -.535, (.070, .075), (.150, .165), 9, .010, None if form == 1 else lambda u: .22 * abs(math.sin(u * math.pi * 5)), 1.5)
        sky.cloth(pen2, at, 30, 6, sky.fade(look["low"], look["robe"], -.52, -.1), look["lining"], look["trim"] if form == 1 else None, thick=.010, bead=.008)
        pen2.add(vm.sphere_patch(.082, 0, 360, 5, 90, 16, 4), look["robe"], tr(0, .052, 0))
        s.band(arm, (0, -.20, 0), .098, thick=.010)
    if form == 1:  # moons and stars sewn down the skirt
        for i in range(17):
            u, v = (i * .618) % 1, .40 + .48 * ((i * .37) % 1)
            m = sky.pin(skirt, u, v, .010)
            if i % 3 == 0:
                pen.add(sky.crescent(.040, .028, .010, n=12), "E6ECFFb", m @ rot(z=70), flat=True)
            else:
                pen.add(sky.star(.020 + .008 * (i % 2), .30, 4, .006), "BFCBFFb", m, flat=True)
        pen.add(sky.strip(skirt, 0, 1, .885, .925, 60, .006, .008), "8F9FEA")
        t.add(vm.ribbon([Vector((x, y, z)) for x, y, z in ((-.105, .765, .085), (-.045, .60, .158), (0, .44, .172), (.0, .12, .178))], [(0, .3, 1)] * 4, .034, .012), look["lining"])
        t.add(vm.ribbon([Vector((x, y, z)) for x, y, z in ((.105, .765, .085), (.050, .62, .156), (.012, .47, .170))], [(0, .3, 1)] * 3, .034, .012), look["lining"])
    else:  # smaller eyes look out between the folds, and stay open
        for i, (u, v, big) in enumerate(((.47, .34, .75), (.58, .62, .9), (.33, .50, .7), (.70, .40, .75), (.22, .70, .8), (.80, .68, .7))):
            night.eye(pen, .105 * big, .058 * big, "F0B428bn", sky.pin(skirt, u, v, .012) @ rot(z=(14, -20, 24, -12, -26, 16)[i]), look_at=((i % 3 - 1) * .8, 0))


def ruff(s, look, form):
    """What lies round the shoulders: a shawl, later ragged."""
    hem = None if form == 1 else lambda u: .34 * abs(math.sin(u * math.pi * 8)) + .12 * abs(math.sin(u * math.pi * 13))
    night.capelet(s, .800, .510 if form == 1 else .440, (.125, .118), (.335, .245), sky.fade(look["low"], look["robe"], .50, .74), look["lining"], look["trim"] if form == 1 else None, folds=10, deep=.012, curve=.62,
                  nu=56, nv=6, team=.60 if form == 1 else .45, hem=hem)


def sleeper(s, look):
    """Form 1: nightcap, sleep mask and pillow."""
    h = s.on("head")
    # The cap: a fat rolled brim, a cone over the crown, and a tail that hangs.
    h.add(vm.moved(vm.deform(vm.torus(.146, .036, 32, 8), lambda c: Vector((c.x, c.y, c.z * 1.04))), tr(0, .072, -.012) @ rot(x=-10)), "DDE4FF")
    stripe = lambda co: sky.mix("5B4BA8", "AEBBF6", smoothstep(-.2, .2, math.sin(co[1] * 62 + co[2] * 22)))
    pts = curve([Vector(p) for p in ((0, .060, -.012), (0, .145, -.020), (.004, .205, -.050), (.012, .235, -.095))], 3)
    n = len(pts) - 1
    h.add(vm.tube(pts, .1, 18, [lerp(.150, .070, (i / n) ** 1.5) for i in range(n + 1)]), stripe)
    tail = s.on("_cap")
    pts = curve([Vector(p) for p in ((.010, .036, -.005), (.040, .030, -.075), (.075, -.045, -.125), (.092, -.155, -.135), (.094, -.250, -.120))], 3)
    n = len(pts) - 1
    tail.add(vm.tube(pts, .06, 12, [lerp(.074, .020, (i / n) ** .8) for i in range(n + 1)]), stripe)
    tail.add(vm.ellipsoid(.046, .046, .046, 12, 8), "F4F7FF", tr(.094, -.285, -.118))
    s.band("head", (0, .118, -.016), .143, (1, 1.04), (-10, 0, 0), .012)
    # The mask: satin, padded, two rows of closed lashes sewn on it.
    g = []
    for i in range(19):
        u = i / 18 * 2 - 1
        a = math.radians(u * 88)
        tall = .062 * (1 - .22 * math.exp(-(u / .10) ** 2)) * (1 - .45 * abs(u) ** 3)
        g.append([(math.sin(a) * (.124 + .012 * math.sin(math.pi * j / 6)), .010 + tall * (1 - j / 3) - (.010 * math.exp(-(u / .12) ** 2) if j > 3 else 0), math.cos(a) * (.140 + .018 * math.sin(math.pi * j / 6)) + .004) for j in range(7)])
    out, _ = k.shell(g, .012)
    h.add(out, "9FB0F2")
    rim = [Vector(c[0]) for c in g] + [Vector(c[-1]) for c in reversed(g)]
    h.add(vm.tube(rim + rim[:1], .0075, 5), "EEF2FF")
    for side in (1, -1):
        for j in range(9):
            t = j / 8
        arc = []
        for j in range(9):
            t = j / 8
            a = math.radians(side * lerp(10, 50, t))
            arc.append(Vector((math.sin(a) * .138, .014 - .026 * math.sin(math.pi * t), math.cos(a) * .162 + .004)))
        h.add(vm.tube(arc, .0055, 5), "231A4C")
        for j in (1, 3, 5, 7):
            p = arc[j]
            h.add(vm.tube([p, p + Vector((p.x * .06 + side * .004 * (j - 4), -.024, .006))], .0038, 4), "231A4C")
    h.add(vm.moved(vm.torus(.134, .010, 28, 5), tr(0, .012, -.006) @ scl(.95, 1, 1.02)), "7384D8")
    # The pillow, slung on her back by a ribbon.
    t = s.on("torso")
    m = tr(0, .375, -.300) @ rot(x=6) @ rot(z=-14)

    def plump(co):
        x, y = co.x / .5, co.y / .5
        puff = (1 - abs(x) ** 3.0) * (1 - abs(y) ** 3.0)
        pinch = 1 - .09 * (1 - x * x) * abs(y) - .0 * abs(x)
        return Vector((x * .215 * (1 - .10 * (1 - y * y)), y * .165 * pinch, math.copysign(.018 + .078 * max(puff, 0) ** .55, co.z)))
    bm = bmesh.new()
    n = 10
    for z in (1, -1):
        rows = [[bm.verts.new((i / n - .5, j / n - .5, z * .1)) for j in range(n + 1)] for i in range(n + 1)]
        for i in range(n):
            for j in range(n):
                q = (rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1])
                bm.faces.new(q if z > 0 else q[::-1])
    vm.deform(bm, plump)
    t.add(bm, lambda co: sky.mix("F3F5FF", "C6D0F6", smoothstep(.55, .95, max(abs(co[0]) / .215, abs(co[1]) / .165))), m)
    edge = [Vector((math.copysign(abs(math.cos(a)) ** .35, math.cos(a)) * .205, math.copysign(abs(math.sin(a)) ** .35, math.sin(a)) * .155, 0)) for a in [2 * math.pi * i / 32 for i in range(33)]]
    t.add(vm.tube(edge, .010, 5), "8F9FEA", m)
    for x, y in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        t.add(vm.ellipsoid(.020, .020, .020, 8, 6), "8F9FEA", m @ tr(.212 * x, .162 * y, 0))
    t.add(vm.moved(vm.torus(1, .07, 24, 5), scl(.100, .100, .115) @ rot(x=0)), "team", m @ rot(z=90) @ rot(x=0) @ tr(0, 0, 0) @ scl(1.75, .9, 1), ao=False)
    t.add(sky.crescent(.060, .042, .012), "8F9FEA", m @ rot(y=180) @ tr(.085, .02, .092) @ rot(z=70), flat=True)


def hood(s, look):
    """Form 2: a deep hood with nothing in it but a gaze."""
    h = s.on("head")
    g = []
    for i in range(21):
        a = math.radians(lerp(-150, 150, i / 20))
        c = math.cos(a)
        col = []
        for t in (0, .10, .28, .50, .72, .90, 1):
            z = lerp(.150 + .035 * max(c, 0) ** 2 - .06 * max(-c, 0), -.250, t)
            fat = math.sqrt(max(0.0, 1 - max(0.0, (t - .25) / .77) ** 2.0))
            col.append((math.sin(a) * .172 * fat, .015 + c * (.205 if c > 0 else .20) * fat + .060 * smoothstep(.35, 1, t) * max(c, 0) - .040 * t * t + .028 * math.sin(a * 5) * smoothstep(.2, 0, t) * .4, z))
        g.append(col)
    out, lining = k.shell(g, .014)
    h.add(out, sky.fade(look["low"], look["robe"], -.15, .16))
    h.add(lining, "0B0713")
    h.add(vm.tube([Vector(c[0]) for c in g], .012, 6), look["trim"])
    h.add(vm.tube([Vector(p) + Vector((0, .006, 0)) for p in g[10][1:]], .010, 5), "team", ao=False)
    # Two big, slanted eyes in the dark, over the sealed visor.
    for side in (1, -1):
        night.eye(h, .098, .058, "FFC93Ag", tr(.054 * side, .012, .150) @ rot(y=20 * side) @ rot(z=14 * side), rim="0A0612", slit=.22)
    for i, (x, y, r) in enumerate(((-.10, .160, .055), (.115, .140, .045))):
        night.eye(h, .080, .046, "F0B428bn", tr(x, y + .045, -.02) @ rot(x=-62) @ rot(z=(20, -25)[i]))


def cloak(s, look, form):
    long = -.72 if form == 2 else -.86
    pen = s.on("_cloak", weights=sky.follow(s.b, "_cloak", "torso", -.95, -.2, .35), like="torso")
    hem = lambda u: .20 * abs(math.sin(u * math.pi * 6)) + .12 * abs(math.sin(u * math.pi * 10 + .7))
    at = sky.hang(104, 256, .745, long, (.210, .170), (.430, .420), 6, .020, hem, .8)
    sky.cloth(pen, at, 48, 10, sky.fade(look["low"], look["robe"], long, .35), look["lining"], look["trim"] if form == 3 else None, sides=True, bead=.006)
    pen.add(sky.strip(at, .05, .95, .235, .265, 30), "team", ao=False)
    return at, pen


def eyes(s, form):
    for i, big in enumerate(EYES):
        if form == 3 and i < 3:
            continue
        pen = s.on("_eyes[%d]" % i)
        col = "F0B428bn" if form == 2 else "B79BFFbn"
        night.eye(pen, .125 * big, .070 * big, col, look_at=((i % 3 - 1) * .7, 0), lid="4A2E78")


def horse(s, look):
    """Form 3: a horse's head worn over the sealed helmet."""
    coat = lambda co: sky.mix("0B0812", "33284E", smoothstep(-.10, .20, co[1] + .10 * co[2]))
    h = s.on("_mask")
    skull = [((0, .000, -.170), .050, .070), ((0, .005, -.125), .118, .132), ((0, .010, -.05), .146, .160), ((0, .004, .030), .144, .156), ((0, -.012, .105), .116, .124), ((0, -.036, .180), .084, .092), ((0, -.062, .255), .069, .070), ((0, -.084, .315), .072, .066), ((0, -.098, .352), .050, .044)]

    def skin(rows, top=True, n=18):
        secs = []
        for (_, rx, ry) in rows:
            sec = []
            for i in range(n):
                a = 2 * math.pi * i / n
                x, y = math.cos(a), math.sin(a)
                # A horse's face is flat along the nose and narrow under it.
                sec.append((x * rx * (1 - .16 * max(-y, 0)), y * ry))
            secs.append(sec)
        return k.sweep([p for p, _, _ in rows], (1, 0, 0), secs)
    h.add(skin(skull), coat)
    jaw = s.on("_horse_jaw")
    jaw.add(skin([((0, -.070, -.050), .070, .040), ((0, -.090, .030), .080, .046), ((0, -.112, .110), .058, .034), ((0, -.128, .185), .046, .026), ((0, -.134, .228), .030, .018)], n=12), coat)
    # Cheekbones, brow and a long bridge of paler hair.
    for side in (1, -1):
        h.add(vm.ellipsoid(.050, .075, .085, 12, 8), coat, tr(.098 * side, -.030, .030) @ rot(y=8 * side))
        h.add(vm.tube(curve([Vector((side * x, y, z)) for x, y, z in ((.040, .110, .120), (.092, .092, .085), (.128, .055, .030))], 3), .02, 7, [.008, .016, .019, .021, .019, .014, .007]), "2A2042")
        # Burning eyes, set wide and slanted, and lit nostrils.
        m = tr(.1135 * side, .038, .078) @ rot(y=52 * side) @ rot(z=20 * side)
        h.add(night.almond(.100, .056, .016), "05030A", m, flat=True)
        h.add(night.almond(.084, .040, .016), "E3D4FFg", m @ tr(0, 0, .006), flat=True, ao=False)
        h.add(night.almond(.014, .036, .010, 5), "1A0F33", m @ tr(.006 * side, 0, .017), flat=True)
        h.add(night.almond(.036, .022, .012, 6), "B58CFFg", tr(.052 * side, -.066, .330) @ rot(y=48 * side) @ rot(z=-30 * side), flat=True, ao=False)
        # Ears, laid a little back.
        ear = [(0, 0, 0), (side * .018, .070, -.006), (side * .022, .150, -.030)]
        h.add(vm.tube([Vector(p) for p in ear], .03, 7, [.036, .031, .004]), coat, tr(.078 * side, .128, -.030) @ rot(z=-10 * side))
        h.add(sky.leaf(.115, .034, .004), "5A3E92", tr(.082 * side, .138, .002) @ rot(z=-10 * side, x=-8), flat=True)
    pale = [Vector((0, y, z)) for y, z in ((.124, .108), (.078, .172), (.028, .245), (-.008, .305))]
    h.add(vm.ribbon(pale, [(0, .75, .6)] * 4, .040, .010, [.030, .046, .036, .016]), "8F7BD6")
    # The horn: a crescent moon standing on her brow, horns up.
    m = tr(0, .262, .070) @ rot(x=-14)
    h.add(sky.crescent(.150, .074, .040, -138, 138, 30), "EDE4FFg", m, ao=False)
    h.add(vm.tube([Vector((math.sin(a) * .160, -math.cos(a) * .160, 0)) for a in [math.radians(lerp(-105, 105, i / 20)) for i in range(21)]], .008, 5), "8F7BD6m", m)
    h.add(vm.moved(vm.torus(.030, .012, 14, 6), rot(x=90)), "8F7BD6m", tr(0, .118, .095) @ rot(x=-40))
    s.band("_mask", (0, .010, -.085), .152, (1, 1), (90, 0, 0), .010)
    # A tall mane of long locks, blown back, its ends going to violet.
    mane = s.on("_mane")
    hair = lambda co: sky.mix("120C1E", "9A7CF0", smoothstep(.10, .62, co[1]))
    for i in range(17):
        t = i / 16
        side = (i % 3 - 1)
        p = Vector((side * .030, lerp(.030, -.300, t), lerp(.030, -.085, math.sin(t * math.pi / 2))))
        long = .34 + .16 * math.sin(math.pi * min(1, t * 1.1)) + .04 * ((i * 7) % 3)
        lock = vm.ribbon(curve([Vector((0, 0, 0)), Vector((side * .02, long * .38, .050)), Vector((side * .05, long * .74, .010)), Vector((side * .09, long, .060))], 3), [(1, 0, .0)] * 10, .08, .018, [.055, .066, .072, .074, .068, .058, .046, .032, .018, .004])
        mane.add(lock, hair, tr(*p) @ rot(x=-lerp(62, 142, t), z=-side * 9))
    # The forelock falls between the eyes.
    for x in (-.026, .0, .028):
        h.add(sky.tuft(.150, .024, -.25), "2A2042", tr(x, .135, .062) @ rot(x=118, z=-x * 500))


def beast(s, look):
    """Form 3: the body under the head."""
    b = s.b
    t, h = s.on("torso"), s.on("hips")
    hair = lambda co: sky.mix("120C1E", "7E62D6", smoothstep(.02, .30, co[1]))
    # A thick coat of hair over chest and shoulders, in three rows.
    for row, (y, rx, rz, tilt, long, n) in enumerate(((.55, .225, .165, 152, .20, 17), (.655, .235, .165, 134, .19, 17), (.745, .185, .140, 112, .17, 14))):
        for i in range(n):
            a = 360 * (i + .5 * (row % 2)) / n
            w = math.radians(a)
            q = .5 + .5 * math.sin(i * 5.1 + row)
            t.add(sky.tuft(long * (.85 + .35 * q), .042, .20), hair, tr(math.sin(w) * rx, y - .02 * abs(math.sin(w)), math.cos(w) * rz) @ rot(y=a + 10 * (q - .5)) @ rot(x=tilt))
    # A crescent on her breast, and light in the seams under it.
    t.add(sky.crescent(.070, .044, .020), "E3D4FFg", tr(0, .56, .225) @ rot(x=-14), flat=True, ao=False)
    s.band("torso", (0, .30, 0), .182, (1, .76), thick=.014)
    # The torn kilt.
    rag = lambda u: .34 * abs(math.sin(u * math.pi * 6)) + .14 * abs(math.sin(u * math.pi * 11 + 1))
    night.skirt(s, .13, -.62, (.180, .140), (.300, .270), sky.fade("06040A", "2B2044", -.60, .05), look["lining"], None, folds=9, deep=.020, nu=60, hem=rag)
    s.band("hips", (0, .125, 0), .186, (1, .80), thick=.020)
    # Tail.
    tail = s.on("_tail")
    long_hair = lambda co: sky.mix("120C1E", "9A7CF0", smoothstep(-.35, -.95, co[1]))
    for i in range(9):
        x = (i - 4) / 4
        q = ((i * 5) % 9) / 9
        tail.add(vm.ribbon(curve([Vector((x * .010, .02, -.02)), Vector((x * .040, -.02, -.130)), Vector((x * .080, -.30, -.200 - .03 * q)), Vector((x * .110, -.66 - .16 * q, -.170)), Vector((x * .080, -.84 - .16 * q, -.230))], 3), [(.25 * x, .1, -1)] * 13, .08, .020, [.030, .040, .050, .056, .060, .062, .062, .060, .054, .044, .032, .018, .004]), long_hair)
    # Hooves and feathers of hair over the boots.
    for leg in ("leg_l", "leg_r"):
        shin = b.leg(leg, -.46, -.86)[1]
        pen = s.on(leg, weights=shin)
        pen.add(vm.loft([(-.985, .078, .098, 2.3, 0, .030), (-.93, .072, .088, 2.3, 0, .022), (-.865, .058, .066, 2.2, 0, .006)], 16, cap0=0, cap1=0), "5C4C8Em")
        pen.add(vm.torus(.064, .012, 16, 5), "team", tr(0, -.862, .006), ao=False)
        for i in range(11):
            a = 360 * i / 11
            w = math.radians(a)
            pen.add(sky.tuft(.150, .026, .16), hair, tr(math.sin(w) * .056, -.755, math.cos(w) * .056) @ rot(y=a) @ rot(x=160))
    for side, arm in ((1, "arm_l"), (-1, "arm_r")):
        pen = s.on(arm)
        for i in range(8):
            a = 45 * i
            w = math.radians(a)
            pen.add(sky.tuft(.130, .026, .2), hair, tr(math.sin(w) * .052, -.32, math.cos(w) * .052) @ rot(y=a) @ rot(x=148))
        for i in range(7):
            a = lerp(-20, 200, i / 6)
            w = math.radians(a)
            pen.add(sky.tuft(.170, .036, .2), hair, tr(math.sin(w) * .070 * side, .055, math.cos(w) * .070) @ rot(y=a * side) @ rot(x=138))


def build(b, form):
    s = Skin(b, __file__, form)
    look = LOOKS[form]
    body(s, look, form)
    if form < 3:
        robe(s, look, form)
        ruff(s, look, form)
    if form == 1:
        sleeper(s, look)
    else:
        cloak(s, look, form)
        eyes(s, form)
        (hood if form == 2 else horse)(s, look)
    if form == 3:
        beast(s, look)
    court.slim(b, {1: .85, 2: .80, 3: .72}[form], 130)
