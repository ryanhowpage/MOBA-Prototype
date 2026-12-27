"""Thirteenth Moon (Flagship): Wane.

Form 1, Thin Moon: a navigator in midnight blue, a thin silver moon behind the
head. Form 2, Moon Phases: a longer, darker coat with the phases sewn on its
cape, and eight real ones circling behind. Form 3, Silver Face: silver all
over, and a big sleepy moon face of silver looking down over both shoulders.

Pivots of its own (entities/models/skins/wane_thirteenth_moon.gd): `_moon`,
`_phases`, `_moons` (one a phase), `_lid_l`, `_lid_r`, `_cape` and `_cape_low`.
"""

import math

import bmesh
import vm
from skinkit import Skin
from skins import _court as court
from skins import _night as night
from skins import _sky as sky
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

SILVER, DARK = "DDE4F4m", "10142E"
LIT = "F2F6FFg"
# Per form: coat, its lower half, trim, lining, cap, cloth of the cape.
LOOKS = {
    1: dict(coat="35509E", low="182656", trim="DDE4F4m", lining="B9C8EE", dark="131A3C", cape="24377A", hem="131C48"),
    2: dict(coat="272342", low="7A6BC0", trim="E8ECFAm", lining="C9BCF4", dark="100E20", cape="1B1834", hem="6C5CB4"),
    3: dict(coat="F1F4FC", low="A9B8E4", trim="F3D58Em", lining="7F93D8", dark="4A5C9C", cape="E6ECFB", hem="8EA2DC"),
}


def phase(r, i, thick=.018, n=16):
    """The lit part of moon phase i (0 new .. 4 full .. 7), a plate facing +Z."""
    if i == 4:
        return vm.slab([(r * math.cos(2 * math.pi * j / 20), r * math.sin(2 * math.pi * j / 20)) for j in range(20)], thick, 0)
    lit = i / 4 if i < 4 else (8 - i) / 4
    side = 1 if i < 4 else -1
    x = r * math.cos(math.pi * lit)  # where the terminator crosses the middle
    pts = [(side * r * math.cos(a), r * math.sin(a)) for a in [lerp(-math.pi / 2, math.pi / 2, j / n) for j in range(n + 1)]]
    pts += [(side * x * math.cos(a), r * math.sin(a)) for a in [lerp(math.pi / 2, -math.pi / 2, j / n) for j in range(1, n)]]
    if side < 0:
        pts.reverse()
    bm = bmesh.new()
    # The shape is hollow on one side: strips from limb to terminator.
    m = n
    rows = []
    for j in range(m + 1):
        a = lerp(-math.pi / 2, math.pi / 2, j / m)
        rows.append([bm.verts.new((side * q * math.cos(a), r * math.sin(a), z)) for q, z in ((r, thick / 2), (x, thick / 2), (x, -thick / 2), (r, -thick / 2))])
    for a, c in zip(rows, rows[1:]):
        for q in range(4):
            bm.faces.new((a[q], a[(q + 1) % 4], c[(q + 1) % 4], c[q]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def coat(s, look, form):
    """The default body in the skin's cloth. Drops the cap's crown for the
    skin's own, the old mantle and the stars on the skirt."""
    low, high = look["low"], look["coat"]
    skirt = sky.fade(low, high, -.78, -.10)

    def change(p):
        ok = paint(p)
        if ok and "skirt" in p["by"] and p["role"] == "rgb:FFFFFF+ink":
            p["color"] = skirt
        return ok
    paint = night.repaint(s, {"D3CFE6": high, "A5A0C4": look["lining"], "34325A": look["dark"], "6A5BA8": look["lining"], "1B1930": look["dark"], "0D0B1C": "0B1024m", "E4E2F2": look["trim"],
                              "D2AE6C": look["trim"], "B48CFF": "DCE6FFb", "F1EAFF": "FFFFFFb", "3D2A72": low, "482F7E": low, "603CA6": look["lining"], "5A3AA6": look["lining"],
                              "824AB5": look["lining"], "7A5B45": look["dark"], "E9E0F6": "FFFFFF", "B793FC": "E8EEFF"},
                          None)
    drop = ["mantle", 89, 111] + list(range(29, 39)) + list(range(90, 105)) + list(range(112, 127))
    if form > 1:
        drop += ["case"]
    if form == 3:
        drop += ["@_halo", 128, 136] + list(range(27, 45))
    s.body(drop=drop, change=change)


def cape(s, look, form):
    pen = s.on("_cape", weights=night.hangs(s.b, "_cape", "_cape_low", "torso", -.95, -.2, .35), like="torso")
    wide, long = {1: (.34, -.50), 2: (.42, -.84), 3: (.47, -.86)}[form]
    # The hem of the later capes is a row of crescents.
    hem = (lambda u: .02) if form == 1 else (lambda u: .10 * abs(math.sin(u * math.pi * 5)))
    at = sky.hang(100, 260, .735, long, (.200, .150), (wide, wide * .90), 5, .022, hem, .8)
    sky.cloth(pen, at, 40, 10, sky.fade(look["hem"], look["cape"], long, .20), look["lining"], look["trim"], sides=True)
    pen.add(sky.strip(at, .05, .95, .44, .47, 30), "team", ao=False)
    if form == 1:
        sky.constellation(pen, at, [(.22, .22), (.34, .30), (.44, .24), (.56, .32), (.70, .22), (.80, .30)], [(i, i + 1) for i in range(5)], .020, "FFFFFFb", "B9C8EEn")
        pen.add(sky.crescent(.085, .060, .012), "F2F6FFb", sky.pin(at, .5, .72, .016) @ rot(z=65), flat=True)
        return
    for i in range(1, 8):  # the phases, sewn on in an arc
        u = lerp(.13, .87, (i - 1) / 6)
        big = .052 if i == 4 else .040
        m = sky.pin(at, u, .70 + .06 * math.sin(math.pi * (i - 1) / 6), .012)
        pen.add(night.disc(big * 1.10, .010, 18), look["dark"] if form == 2 else "6C80C4", m, flat=True)
        pen.add(phase(big, i, .012, 8), "F6F8FFb", m @ tr(0, 0, .010), flat=True)
    for i in range(12):
        u, t = .08 + .84 * ((i * .618) % 1), .12 + .26 * ((i * .41) % 1)
        pen.add(sky.star(.012 + .006 * (i % 3), .28, 4, .006), "FFFFFFb", sky.pin(at, u, t), flat=True)


def collar(s, look, form):
    """A short cape over the shoulders with a high collar and moon clasps."""
    foot = {1: (.305, .205), 2: (.330, .225), 3: (.345, .235)}[form]
    night.capelet(s, .790, .545, (.130, .118), foot, sky.fade(look["hem"], look["cape"], .52, .72), look["lining"], look["trim"], a0=16, a1=344, folds=9, deep=.008, team=.66, curve=.62,
                  hem=None if form == 1 else lambda u: .22 * abs(math.cos(u * math.pi * 7)))
    t = s.on("torso")
    for side in (1, -1):
        m = tr(.062 * side, .700, .182) @ rot(y=16 * side, x=-20)
        t.add(night.disc(.034, .014, 16), look["trim"], m, flat=True)
        t.add(sky.crescent(.026, .018, .012), "FFFFFFb", m @ tr(0, 0, .010) @ rot(z=90 * side), flat=True)
    t.add(vm.tube([Vector((lerp(-.062, .062, i / 8), .685 - .040 * math.sin(math.pi * i / 8), .200)) for i in range(9)], .0055, 5), look["trim"])


def cap(s, look, form):
    """A navigator's cap: a wide soft crown tipped to one side."""
    h = s.on("head")
    if form < 3:
        crown = vm.lathe([(.0, .150), (.130, .148), (.196, .160), (.206, .176), (.196, .194), (.130, .212), (.0, .220)], 28)
        m = tr(0, .0, -.020) @ rot(z=-5, x=4)
        h.add(crown, look["coat"] if form == 1 else look["cape"], m)
        h.add(vm.moved(vm.torus(.205, .008, 32, 5), tr(0, .176, 0)), look["trim"], m)
        h.add(night.dome(.020, .6, 10, 2), look["trim"], m @ tr(0, .218, 0) @ rot(x=-90))
        s.band("head", (0, .128, -.018), .148, (1, 1.04), (4, 0, -5), .014)
        h.add(sky.crescent(.046, .032, .018), LIT, tr(0, .150, .150) @ rot(z=60, x=-8), flat=True, ao=False)
        return
    # The third form wears a circlet of moons over a silver hood.
    g = []
    for i in range(17):
        a = math.radians(lerp(-126, 126, i / 16))
        col = []
        for t in (0, .14, .38, .62, .84, 1):
            z = lerp(.090 + .03 * max(math.cos(a), 0), -.170, t)
            fat = math.sqrt(max(0.0, 1 - max(0.0, (t - .25) / .78) ** 2.2))
            col.append((math.sin(a) * .166 * fat, .010 + math.cos(a) * (.178 if math.cos(a) > 0 else .19) * fat - .03 * t * t, z))
        g.append(col)
    out, lining = k.shell(g, .012)
    h.add(out, sky.fade("A9B8E4", "F6F8FF", -.12, .14))
    h.add(lining, look["dark"])
    h.add(vm.tube([Vector(c[0]) for c in g], .011, 6), look["trim"])
    for i in range(1, 8):
        a = math.radians(lerp(-62, 62, (i - 1) / 6))
        big = .036 if i == 4 else .024
        m = tr(math.sin(a) * .172, .016 + math.cos(a) * .188, .110 + .03 * math.cos(a)) @ rot(z=-math.degrees(a))
        h.add(phase(big, i, .012, 8), LIT, m, flat=True, ao=False)


def thin_moon(s):
    """Form 1: one thin crescent, horns up, with a thread of light on its edge."""
    pen = s.on("_moon")
    m = tr(0, -.15, 0) @ rot(z=-24)
    pen.add(sky.crescent(.400, .105, .050, -152, 152, 40), sky.fade("A9B9E6", "FFFFFF", -.40, .10), m)
    pts = [Vector((math.sin(a) * .402, -math.cos(a) * .402, 0)) for a in [math.radians(lerp(-128, 128, i / 30)) for i in range(31)]]
    pen.add(vm.tube(pts, .008, 5, [lerp(.002, .009, math.sin(math.pi * i / 30)) for i in range(31)]), LIT, m, ao=False)
    # The rest of it, hardly there, and a star hung from the upper horn.
    pen.add(vm.tube([Vector((math.sin(a) * .392, -math.cos(a) * .392, 0)) for a in [math.radians(lerp(140, 220, i / 14)) for i in range(15)]], .0035, 4), "9FB4F0g", m, ao=False)
    p = m @ Vector((math.sin(math.radians(150)) * .37, -math.cos(math.radians(150)) * .37, 0))
    pen.add(vm.tube([p, p + Vector((0, -.120, 0))], .003, 4), SILVER)
    pen.add(sky.star(.042, .30, 4, .014, 1.3), LIT, tr(p.x, p.y - .165, 0), flat=True, ao=False)


def phases(s, r, size, form):
    """Eight phases on a thin ring that turns behind the shoulders."""
    pen = s.on("_phases")
    pen.add(vm.moved(vm.torus(r, .0055, 56, 5), rot(x=90)), SILVER if form == 2 else "F3D58Em")
    for i in range(8):
        m = rot(z=-45 * i) @ tr(0, r, 0)
        moon = s.on("_moons[%d]" % i)
        big = size * (1.18 if i == 4 else 1.0)
        for turn in (0, 180):
            q = m @ rot(y=turn)
            moon.add(vm.slab([(big * math.cos(2 * math.pi * j / 20), big * math.sin(2 * math.pi * j / 20)) for j in range(20)], .010, 0), "2A2F5C", q @ tr(0, 0, .006), flat=True)
            if i:
                moon.add(phase(big * .97, (i if turn == 0 else 8 - i), .012, 12), LIT, q @ tr(0, 0, .014), flat=True, ao=False)
        moon.add(vm.moved(vm.torus(big * 1.02, .0075, 22, 5), rot(x=90)), SILVER if form == 2 else "F3D58Em", m)
        a = -45 * i - 22.5
        pen.add(sky.star(.022, .30, 4, .008), LIT, rot(z=a) @ tr(0, r, .004), flat=True, ao=False)


def silver_face(s):
    """Form 3: a round silver face, half asleep, looking down past the hood."""
    pen = s.on("_moon")
    R = .400
    tilt = rot(x=9)

    def z(x, y):
        """The relief of the face."""
        d = math.hypot(x, y) / R
        v = .115 * math.sqrt(max(0, 1 - d * d))
        gx = lambda c, w, q: math.exp(-((q - c) / w) ** 2)
        v += .060 * gx(0, .034, x) * smoothstep(.13, -.055, y) * smoothstep(-.105, -.066, y)      # nose
        v += .020 * gx(0, .055, x) * gx(-.075, .030, y)
        for q in (1, -1):
            v += .030 * gx(q * .145, .105, x) * gx(.150 - .25 * (x * q - .145) ** 2 * 8, .026, y)   # brow
            v -= .034 * gx(q * .145, .070, x) * gx(.060, .044, y)                                  # socket
            v += .030 * gx(q * .190, .075, x) * gx(-.085, .070, y)                                # cheek
        v += .024 * gx(0, .080, x) * gx(-.158, .018, y) + .026 * gx(0, .062, x) * gx(-.202, .020, y)   # lips
        v -= .016 * gx(0, .100, x) * gx(-.180, .009, y)
        v += .026 * gx(0, .070, x) * gx(-.285, .040, y)                                         # chin
        return v
    bm, rings = bmesh.new(), []
    n, m = 56, 17
    mid = bm.verts.new((0, 0, z(0, 0)))
    for j in range(1, m + 1):
        r = R * (j / m) ** .92
        rings.append([bm.verts.new((r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n), z(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n)))) for i in range(n)])
    rings.append([bm.verts.new((v.co.x * .985, v.co.y * .985, -.022)) for v in rings[-1]])
    for i in range(n):
        bm.faces.new((mid, rings[0][i], rings[0][(i + 1) % n]))
    for a, c in zip(rings, rings[1:]):
        for i in range(n):
            bm.faces.new((a[i], c[i], c[(i + 1) % n], a[(i + 1) % n]))
    bm.faces.new(rings[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    def paint(co):
        flat = .115 * math.sqrt(max(0, 1 - (math.hypot(co[0], co[1]) / R) ** 2))
        c = sky.mix("5C6FBC", "F7F9FF", smoothstep(-.024, .022, co[2] - flat + .012))
        if co[2] < -.01:
            return sky.mix("7C8EC8", "7C8EC8", 0)
        # The far side of the moon creeps over one edge.
        shade = smoothstep(.62, .98, (co[0] * .8 - co[1] * .25) / R)
        lips = math.exp(-(co[0] / .075) ** 2) * (math.exp(-((co[1] + .158) / .016) ** 2) + math.exp(-((co[1] + .202) / .018) ** 2))
        c = tuple(p * (1 - .42 * shade) for p in c)
        return sky.mix(c, "8FA0E0", min(1, lips * .75))
    pen.add(bm, paint, tilt)
    for q in (1, -1):
        c = tr(q * .145, .058, z(.145, .058) + .006)
        m = tilt @ c @ rot(y=14 * q)
        pen.add(night.almond(.150, .064, .012, 10), "2A3778", m, flat=True)
        pen.add(night.almond(.134, .050, .012, 10), "EAF0FFb", m @ tr(0, 0, .005), flat=True)
        pen.add(vm.moved(vm.cylinder(.024, .024, .008, 14), rot(x=90)), "4A66E0", m @ tr(0, -.006, .010), flat=True)
        pen.add(vm.moved(vm.cylinder(.012, .012, .008, 12), rot(x=90)), "131A3C", m @ tr(0, -.008, .017), flat=True)
        pen.add(vm.moved(vm.cylinder(.005, .005, .006, 8), rot(x=90)), "FFFFFFb", m @ tr(.009, .004, .022), flat=True)
        # The lid hangs half down over it, and rolls down to shut.
        lid = s.on("_lid_l" if q > 0 else "_lid_r")
        bm = vm.ellipsoid(.080, .046, .052, 18, 10)
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, .004, 0), plane_no=(0, -1, 0), clear_outer=True)
        lid.add(bm, sky.fade("B4C2EC", "F4F7FF", .0, .030), tilt @ rot(y=14 * q) @ tr(0, .004, .012))
        lash = [Vector((math.cos(a) * .081, .005, math.sin(a) * .053)) for a in [math.radians(lerp(168, 12, i / 10)) for i in range(11)]]
        lid.add(vm.tube(lash, .0065, 5), "2A3778", tilt @ rot(y=14 * q) @ tr(0, .004, .012))
        brow = [Vector((q * (.075 + .150 * i / 8), .150 + .030 * math.sin(math.pi * i / 8), 0)) for i in range(9)]
        pen.add(vm.tube([p + Vector((0, 0, z(p.x, p.y) + .002)) for p in brow], .010, 6, [.004 + .008 * math.sin(math.pi * (i + .5) / 9) for i in range(9)]), "8FA0E0", tilt)
    # A rim of light, team light behind it, and small stars on the brow.
    pen.add(vm.moved(vm.torus(R * 1.012, .013, 56, 6), rot(x=90)), "F3D58Em", tilt @ tr(0, 0, -.006))
    pen.add(vm.moved(vm.torus(R * .93, .011, 48, 5), rot(x=90)), "team", tilt @ tr(0, 0, -.024), ao=False)
    pen.add(sky.crescent(.240, .100, .030), "F6F8FF", tilt @ rot(y=180) @ tr(0, 0, .030) @ rot(z=70), flat=True)
    for i in range(5):
        x = lerp(-.120, .120, i / 4)
        y = .285 - .9 * x * x
        pen.add(sky.star(.020 + .012 * (i == 2), .30, 4, .008, 1.2), "FFE9A6b", tilt @ tr(x, y, z(x, y) + .006), flat=True)


def build(b, form):
    s = Skin(b, __file__, form)
    look = LOOKS[form]
    coat(s, look, form)
    cape(s, look, form)
    collar(s, look, form)
    cap(s, look, form)
    if form == 1:
        thin_moon(s)
    elif form == 2:
        phases(s, .400, .070, form)
        # A crescent on the chest, behind the clasps.
        s.on("_moon").add(sky.crescent(.250, .050, .020), LIT, tr(0, -.13, -.01) @ rot(z=-20), flat=True, ao=False)
    else:
        silver_face(s)
        phases(s, .520, .048, form)
        # A train of silver over the coat, edged with moons.
        at, pen = night.skirt(s, .10, -.80, (.185, .150), (.400, .370), sky.fade("8EA2DC", "F6F8FF", -.78, -.10), look["lining"], look["trim"], a0=38, a1=322, folds=9, deep=.020,
                              hem=lambda u: .10 * abs(math.sin(u * math.pi * 6)))
        for i in range(8):
            u = .06 + .88 * i / 7
            pen.add(phase(.030, i % 8 or 4, .010, 8), "F3D58Eb", sky.pin(at, u, .80, .012), flat=True)
    court.slim(b, {1: .88, 2: .78, 3: .60}[form], 130)
