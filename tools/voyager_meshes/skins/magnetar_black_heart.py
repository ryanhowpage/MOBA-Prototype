"""Black Heart (Flagship): Magnetar, and the cage that was built for a star.

Form 1, Iron Cage: a coat of dark iron plates, riveted bars over the chest, and
over the collar a birdcage with a dim ember star in it.
Form 2, Bent Cage: the star is hot, the bars bend in toward it, the plates have
buckled and glow at the cracks.
Form 3, Crushed Star: black iron with thin cold lines, the bars wound round a
tiny white star, and light itself bent round it (the card with the rings is
magnetar_black_heart_bend.gdshader).
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import magnetar as mg
from voyagers import o6kit as k

from skins import _orbits as o
from skins._court import slim
from skins._silk import smooth

LOOKS = [
    dict(suit="2C2F38", plate="4B505C", pale="6A707E", edge="8A8F9C", iron="3A3D47", rust="8A5232", dark="16171D", line="E8803A", hot="FFB070"),
    dict(suit="2B2022", plate="5A3A30", pale="8A5438", edge="B8907A", iron="4C3832", rust="A8582A", dark="141114", line="FF9A3A", hot="FFE0A8"),
    dict(suit="0E0F16", plate="171925", pale="3A4058", edge="8E98B8", iron="343A4E", rust="6A7596", dark="07070B", line="DCE6FF", hot="FFFFFF"),
]


def build(b, form):
    s = Skin(b, __file__, form)
    s.look, s.rng = LOOKS[form - 1], np.random.default_rng(form)
    base(s, form)
    chest(s, form)
    shoulders(s, form)
    collar(s, form)
    cage(s, form)
    star(s, form)
    chains(s, form)
    if form > 1:
        ribs(s, form)
        cracks(s, form)
        slim(b, .92, 300)


def base(s, form):
    c = s.look
    glow = c["line"] + "g"
    s.body(drop=["bottle", "magnet", "star", "rings", "drift", "collar"] + list(range(2, 6)) + list(range(7, 16)) + list(range(129, 133)) + list(range(149, 153)) + list(range(278, 286)),
           change=o.dress({"hull": c["suit"], "trim": c["dark"], "C6CCDA": o.speckle(c["plate"], c["pale"], 7, form), "D6A02A": c["edge"] + "m", "171A24": c["dark"], "232735": c["iron"] + "m", "14161E": c["dark"], "939BAD": c["edge"] + "m", "tint": glow, "core": c["hot"] + "g"}, c["dark"]))


def rivets(pen, spots, color, r=.010):
    pen.add(vm.merge(*[vm.moved(vm.sphere_patch(r, 0, 360, 8, 90, 6, 2, ry=r * .7), k.place(p, n) @ rot(x=90)) for p, n in spots]), color)


def chest(s, form):
    """Bars over the ribs, and the padlock that was meant to hold."""
    c = s.look
    t = s.on("torso")
    t.add(o.wrap(-96, 96, [(.655, .196, .140), (.55, .222, .166), (.42, .206, .162), (.28, .176, .140), (.18, .176, .142)], .014, 14), o.speckle(c["plate"], c["iron"], 8, 3))
    iron = c["iron"] + "m"
    for i, d in enumerate((-75, -45, -15, 15, 45, 75)):
        pts = []
        for j in range(9):
            y = lerp(.640, .200, j / 8)
            rx, rz = lerp(.205, .232, smoothstep(.20, .55, y)), lerp(.160, .182, smoothstep(.20, .55, y))
            dd = d
            if form == 2:       # they lean toward the star
                dd = d * (1 - .42 * smoothstep(.30, .64, y))
            if form == 3:       # and in the end they run up into it
                dd = d * (1 - .70 * smoothstep(.24, .64, y)) + 26 * math.sin(y * 9 + i)
            pts.append(o.around(dd, rx, rz, y))
        t.add(vm.tube(pts, .013, 6), iron)
        rivets(t, [(pts[j] + o.around(d, .012, .012, 0), o.around(d, 1, 1, 0)) for j in (0, 8)], c["edge"] + "m", .013)
    for y, r in ((.640, .206), (.205, .206)):
        t.add(vm.tube([o.around(d, r, r * .79, y) for d in range(-100, 101, 12)], .016, 6), iron)
    # The lock.
    p = s.on("_lock")
    if form < 3:
        p.add(k.block(.090, .078, .034, .010), c["rust"] + "m", local=tr(0, -.030, .008), flat=True)
        p.add(vm.tube([Vector((.030 * math.cos(a), .012 + .040 * math.sin(a), .008)) for a in [math.pi * i / 8 for i in range(9)]], .010, 6), c["edge"] + "m")
        p.add(vm.moved(vm.cylinder(.012, .012, .010, 10), rot(x=90)), c["line"] + "g", local=tr(0, -.022, .026))
        p.add(k.bar(.010, .026, .010), c["line"] + "g", local=tr(0, -.040, .026))
        if form == 2:
            p.add(vm.tube([(-.040, .0, .027), (-.016, -.018, .028), (-.026, -.036, .028), (.0, -.062, .027)], .005, 4), c["hot"] + "g")
    else:                       # half of it, the rest went in
        p.add(k.shard([Vector(q) for q in ((-.045, .010, -.01), (-.045, .010, .024), (.0, -.010, .024), (.030, .012, .010), (-.040, -.066, .024), (.028, -.066, .020), (-.040, -.066, -.01), (.028, -.066, -.01))], .004), c["rust"] + "m", flat=True)
        p.add(vm.tube([(.0, -.008, .026), (-.012, -.030, .027), (.006, -.044, .026), (-.004, -.064, .025)], .006, 4), c["hot"] + "g")
    # The back: a riveted door with team light.
    t.add(k.block(.250, .360, .040, .012), c["iron"] + "m", local=tr(0, .430, -.185), flat=True)
    rivets(t, [(Vector((x, y, -.206)), Vector((0, 0, -1))) for x in (-.105, .105) for y in (.28, .355, .43, .505, .58)], c["edge"] + "m", .013)
    s.light("torso", (0, .46, -.210), .15)
    for y in (.33, .555):
        t.add(k.block(.270, .030, .050, .006), c["rust"] + "m", local=tr(0, y, -.188), flat=True)


def shoulders(s, form):
    c = s.look
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        p = s.on(name)
        m = rot(z=-14 * q)
        for i, (y, r, h) in enumerate(((.060, .098, .060), (.010, .122, .055), (-.040, .116, .050))):
            push = (0, .012, .0)[form - 1]
            bm = vm.moved(o.wrap(-180, 180, [(y + .028, r * .74 if i == 0 else r * .92, r * .80 if i == 0 else r * .98), (y, r, r * 1.06), (y - h * .5, r * .98, r * 1.04)], .014, 16), m)
            if form > 1:        # buckled
                for v in bm.verts:
                    v.co += Vector((math.sin(v.co.z * 40 + i), .8 * math.sin(v.co.x * 34 + 2 * i), 0)) * (push or .009)
            p.add(bm, (c["plate"], c["pale"], c["plate"])[i] if form < 3 else (c["pale"], c["plate"], c["pale"])[i])
        rivets(p, [(m @ o.around(d, .124, .131, .008), m.to_3x3() @ o.around(d, 1, 1, 0)) for d in range(0, 360, 40)], c["edge"] + "m", .012)
        p.add(vm.torus(.088, .012, 18, 5), "team", local=tr(0, -.085, 0) @ scl(1, 1, 1.06))
        # Spikes of cage iron: upright, then pulled toward the star.
        n = (3, 4, 5)[form - 1]
        for i in range(n):
            z = lerp(-.072, .072, i / (n - 1))
            root = m @ Vector((.040 * q, .080, z))
            h = (.075, .135, .200)[form - 1] * (1 - .25 * abs(z) / .072)
            pull = (.0, -.085, -.150)[form - 1] * q
            pts = [root + Vector((pull * t ** 1.7 + (.02 * q * math.sin(t * 3) if form > 1 else 0), h * t, -z * .4 * t * (form > 1))) for t in (0, .25, .5, .75, 1)]
            p.add(vm.tube(pts, .012, 6, [.015, .014, .012, .010, .004 if form > 1 else .010]), c["iron"] + "m")
            if form == 3:
                p.add(vm.ellipsoid(.008, .008, .008, 6, 4), c["hot"] + "g", local=tr(*pts[-1]))


def collar(s, form):
    c = s.look
    t = s.on("torso")
    t.add(vm.lathe([(.150, .640), (.255, .672), (.262, .706), (.205, .745), (.150, .752)], 24), c["plate"])
    t.add(vm.torus(.266, .013, 30, 5), "team", local=tr(0, .690, 0))
    t.add(vm.torus(.205, .018, 26, 6), c["iron"] + "m", local=tr(0, .752, 0))
    t.add(vm.cylinder(.150, .150, .010, 20), c["dark"], local=tr(0, .752, 0))
    t.add(vm.torus(.120, .008, 22, 5), c["line"] + "g", local=tr(0, .762, 0))
    for i in range(8):
        a = 360 / 8 * i + 22.5
        t.add(k.block(.040, .034, .030, .006), c["rust"] + "m", local=o.on_ring(a, .235, .722) @ rot(x=-32), flat=True)


def ribs(s, form):
    """Bars that tore loose from his back and now reach for the star."""
    c = s.look
    for name, q in (("_rib_l", 1), ("_rib_r", -1)):
        p = s.on(name, like="torso")
        n = 3 if form == 2 else 4
        for i in range(n):
            y0 = .60 - .115 * i
            out, top = ((.30, .36, .33), (.36, .45, .47, .42))[form - 2][i], ((.86, .72, .54), (1.22, 1.06, .84, .60))[form - 2][i]
            line = [Vector((.09 * q, y0, -.19)), Vector((out * .62 * q, y0 + .02, -.27 - .01 * i)), Vector((out * q, lerp(y0, top, .45), -.24)), Vector((out * .92 * q, lerp(y0, top, .82), -.13)),
                    Vector((out * (.72 if form == 3 else .84) * q, top, -.02 - .02 * i))]
            pts = smooth(line, 4)
            m = len(pts) - 1
            w = (.017, .021)[form - 2]
            p.add(vm.tube(pts, w, 6, [w * lerp(1, .16, (j / m) ** 1.6) for j in range(m + 1)]), c["iron"] + "m")
            tip = pts[int(m * (.80 if form == 2 else .55)):]
            p.add(vm.tube([v + Vector((0, 0, .006)) for v in tip], w, 5, [w * lerp(.62 if form == 3 else .8, .22, j / (len(tip) - 1)) for j in range(len(tip))]), c["line"] + "g")
            rivets(p, [(pts[3] + Vector((0, 0, -w)), Vector((0, 0, -1)))], c["edge"] + "m", .016)


# ------------------------------------------------------------------ the cage

def bar_path(form, i):
    """Bar i, in the space of the star, from the bottom ring to the top."""
    a0 = 360 / 8 * i
    pts = []
    for j in range(15):
        t = j / 14
        if form == 1:
            r = lerp(.170, .245, math.sin(math.pi * min(t * 1.02, 1) ** .9)) if t < .5 else lerp(.055, .245, math.sin(math.pi * t) ** .75)
            y, a = lerp(-.215, .300, t), a0
        elif form == 2:
            r = lerp(.170, .058, t) + .070 * math.sin(math.pi * t) - .100 * math.exp(-((t - (.44 + .08 * math.sin(i * 2.1))) / .15) ** 2) * (1 if i % 2 else .55) + .055 * math.sin(math.pi * t) * (0 if i % 2 else 1)
            y, a = lerp(-.215, .300, t) - .02 * math.sin(math.pi * t) * (i % 3), a0 + 16 * math.sin(math.pi * t) * (-1) ** i
        else:
            r = lerp(lerp(.170, .285, smoothstep(0, .30, t)), .118, smoothstep(.26, 1, t))
            y = lerp(-.215, -.045 + .025 * (i % 2), smoothstep(0, .42, t)) + .040 * smoothstep(.4, 1, t)
            a = a0 + 205 * t ** 1.3
        q = math.radians(a)
        pts.append(Vector((math.cos(q) * r, y, math.sin(q) * r)))
    return pts


def cage(s, form):
    c = s.look
    iron = c["iron"] + "m"
    g = s.on("_cage")
    g.add(vm.torus(.170, .015, 26, 6), iron, local=tr(0, -.215, 0))
    g.add(o.arc(.170, 0, 360, .040, .012, 26), c["rust"] + "m", local=tr(0, -.228, 0))
    for i in range(8):
        p = s.on("_bars[%d]" % i, like="head")
        pts = bar_path(form, i)
        thick = (.0115, .0120, .0100)[form - 1]
        p.add(vm.tube(pts, thick, 6, [thick * (1 if form < 3 else lerp(1.2, .30, j / 14)) for j in range(15)]), iron)
        out = Vector((pts[0].x, 0, pts[0].z))
        rivets(p, [(pts[0] + out.normalized() * .010 + Vector((0, .006, 0)), out)], c["edge"] + "m", .015)
        if form > 1:            # hot, or cold, where it bends nearest the star
            j0 = 5 if form == 2 else 7
            seg = pts[j0:j0 + 4]
            p.add(vm.tube(seg, thick * 1.12, 6, [thick * w for w in (.5, 1.14, 1.14, .5)] if form == 2 else [.004, .0115, .0115, .004]), c["line"] + "g")
    cap = s.on("_cap", like="head")
    if form == 1:
        cap.add(vm.lathe([(.070, .292), (.076, .304), (.040, .328), (.014, .336)], 16), iron)
        cap.add(vm.moved(vm.torus(.034, .0085, 18, 6), tr(0, .372, 0) @ rot(x=90)), c["edge"] + "m")
        g.add(vm.torus(.243, .0085, 34, 5), iron, local=tr(0, .030, 0))
    elif form == 2:
        m = tr(.018, .285, 0) @ rot(z=-17, x=8)
        cap.add(vm.lathe([(.066, .0), (.074, .012), (.040, .036), (.014, .044)], 14), iron, local=m)
        cap.add(vm.moved(vm.torus(.034, .0085, 18, 6), tr(0, .076, 0) @ rot(x=90)), c["edge"] + "m", local=m)
        # The hoop round the middle has snapped.
        pts = [Vector((math.cos(math.radians(a)) * lerp(.215, .165, abs(a - 160) / 160), .030 + .035 * math.sin(math.radians(a * 1.5)), math.sin(math.radians(a)) * lerp(.215, .165, abs(a - 160) / 160))) for a in range(10, 311, 20)]
        g.add(vm.tube(pts, .009, 5), iron)
    else:                       # what is left of the cap, torn in pieces and hanging there
        for i, (x, y, z, r) in enumerate(((.10, .215, .05, .030), (-.12, .190, -.03, .036), (.02, .270, -.07, .026), (-.05, .245, .08, .022), (.16, .115, -.10, .024), (-.17, .070, .10, .028))):
            bits = [Vector(v) * r for v in np.random.default_rng(i).normal(0, .75, (8, 3))]
            cap.add(k.shard(bits, .002), iron, local=tr(x, y, z), flat=True)


def star(s, form):
    """The star itself: solid light, and a crust that is nearly gone."""
    c = s.look
    core = s.on("_core")
    r = (.088, .108, .052)[form - 1]
    core.add(vm.ellipsoid(r, r, r, 18, 12), "var:_core_mat" if form == 3 else c["line"] + "g")
    if form < 3:
        rnd = np.random.default_rng(form)
        for i in range((11, 6)[form - 1]):
            d = Vector(rnd.normal(0, 1, 3)).normalized()
            size = r * float(rnd.uniform(.34, .52))
            pts = [(size * math.cos(a) * float(rnd.uniform(.7, 1.1)), size * math.sin(a) * float(rnd.uniform(.7, 1.1))) for a in [math.pi * 2 * j / 6 for j in range(6)]]
            core.add(k.plate(pts, .016, .003), "3A2420" if form == 1 else "5A2A1C", local=k.place(d * r * .985, d), flat=True)
    # Lines of force: one lazy ring, two, then three thin ones that never settle.
    for i in range(3):
        p = s.on("_fields[%d]" % i)
        if i < (1, 2, 1)[form - 1]:
            R = (.285, .335, .385)[i]
            p.add(vm.torus(R, (.0030, .0036, .0030)[form - 1], 48, 4), c["line"] + "g")
            p.add(k.crystal(.036, .011, 5), c["hot"] + "g", local=tr(R, 0, -.018), flat=True)


def chains(s, form):
    c = s.look
    n = (6, 5, 4)[form - 1]
    for name, q in (("_chain_l", 1), ("_chain_r", -1)):
        p = s.on(name)
        for i in range(n):
            t = i / n
            m = tr(.010 * q * math.sin(i), -.028 - .046 * i, .018 + .006 * i) @ rot(y=90 * (i % 2) + 20)
            if form == 3:       # they float, pulled up toward it
                m = tr(-.030 * q * t, .045 + .046 * i, .050 + .010 * i) @ rot(y=90 * (i % 2) + 20, z=14 * q * i)
            p.add(vm.moved(vm.torus(.019, .0062, 10, 5), rot(x=90)), (c["iron"], c["edge"])[i % 2] + "m", local=m @ scl(.80, 1.30, 1))
        if form == 2:
            p.add(vm.ellipsoid(.010, .010, .010, 6, 4), c["hot"] + "g", local=tr(.01 * q, -.030 - .046 * n, .040))


def cracks(s, form):
    """Light in the seams of the coat and the limbs."""
    c = s.look
    glow = c["line"] + "g"
    rnd = np.random.default_rng(5)
    w = .0055 if form == 2 else .0040
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        for d0, y0, y1, rr in ((14 * q, -.12, -.38, .112), (-22 * q, -.58, -.76, .092), (70 * q, -.16, -.34, .110)):
            pts = [o.around(d0 + float(rnd.uniform(-11, 11)), rr, rr * 1.08, lerp(y0, y1, j / 6)) for j in range(7)]
            s.on(name).add(vm.tube(pts, w, 4, [w * x for x in (.4, 1, 1, 1.2, 1, .8, .3)]), glow)
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        pts = [o.around(75 * q + float(rnd.uniform(-14, 14)), .072, .076, lerp(-.36, -.49, j / 5)) for j in range(6)]
        s.on(name).add(vm.tube(pts, w, 4), glow)
    for d in (-32, 32, 0):
        pts = [o.around(d + float(rnd.uniform(-7, 7)), .214, .172, lerp(.60, .24, j / 7)) for j in range(8)]
        s.on("torso").add(vm.tube(pts, w, 4, [w * x for x in (.4, 1, 1.2, 1, 1.2, 1, .8, .3)]), glow)
    if form == 3:               # filings standing up off the coat, drawn to the star
        for i in range(16):
            d = 360 / 16 * i
            root = o.around(d, .272, .225, .16 + .05 * (i % 3))
            tip = root + Vector((-root.x * .05, .10 + .035 * (i % 2), -root.z * .05)) + o.around(d, .035, .035, 0)
            s.on("torso").add(vm.tube([root, root.lerp(tip, .5) + o.around(d, .012, .012, 0), tip], .008, 5, [.010, .007, .0015]), c["edge"] + "m")
        s.b.keep_part("_bend")
