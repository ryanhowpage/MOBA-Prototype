"""Top Of The World (Flagship): Summit.

A climber in blue and white with a small flag on the pack. At level 6 snow lies
on their shoulders and a mountain spirit's face of frost looks out from behind
them, and at level 12 the climber is the peak: rock and snow from boots to
helmet, a ridge with the flag on its top, and a ring of cloud at the waist.
"""

import math
import random

import vm
from skinkit import Skin
from skins import _worlds as w
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

SNOW, SHADE, ICE, DEEP = "FFFFFF", "A9C6EC", "CDEBFF", "2B4A86"
ROCK = ("3C4A70", "7083AE", "B2C1DC")
FLAG, POLE = "FF9A2E", "E9DFC8"
RED_ROPE = list(range(214, 222))


def snow(p, r, at, turn=(0, 0, 0), seed=1, cols=16, drip=.35):
    """A cap of snow with a thick rounded lip, blue where it turns under."""
    n = w.Noise(seed, 1.8, 2)
    bm = vm.ellipsoid(1, 1, 1, cols, 9)
    for v in bm.verts:
        d = v.co.normalized()
        y = d.y if d.y > 0 else d.y * (.28 + drip * max(0, n(d)))
        s = 1 + .10 * n(d * 1.3)
        v.co = Vector((d.x * r[0] * s, y * r[1], d.z * r[2] * s))
    p.add(bm, w.rise(SHADE, SNOW, -.35 * r[1], .30 * r[1]), tr(*at) @ rot(*turn))


def crag(p, at, h, r, seed, turn=(0, 0, 0), cap=.45, sides=7, lean=(0, 0), dawn=1.0):
    """A sharp little peak: cut faces of rock with snow down to a ragged line."""
    rng = random.Random(seed)
    rings = [[Vector((r * s * math.sin(math.tau * (i + .5 * j) / sides) * rng.uniform(.82, 1.12) + lean[0] * t, h * t, r * s * math.cos(math.tau * (i + .5 * j) / sides) * rng.uniform(.82, 1.12) + lean[1] * t)) for i in range(sides)] for j, (t, s) in enumerate(((-.08, 1.0), (.30, .74), (.62, .42)))]
    top = Vector((lean[0], h, lean[1]))
    lo, mid, hi = (w.rgb(c) for c in ROCK)
    white, blue = w.rgb(SNOW), w.rgb(SHADE)

    def shell(grow, low):
        bm = vm.bmesh.new()
        vs = [[bm.verts.new(q + Vector((q.x - lean[0] * q.y / h, 0, q.z - lean[1] * q.y / h)) * grow + Vector((0, grow * .05, 0))) for q in ring] for ring in rings[low:]]
        tip = bm.verts.new(top + Vector((0, grow * .10 * h, 0)))
        for a, c in zip(vs, vs[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                bm.faces.new((a[i], a[j], c[j]))
                bm.faces.new((a[i], c[j], c[i]))
        for i in range(sides):
            bm.faces.new((vs[-1][i], vs[-1][(i + 1) % sides], tip))
        if low:
            foot = bm.verts.new(Vector((lean[0] * .5, h * .42, lean[1] * .5)))
            for i in range(sides):
                bm.faces.new((vs[0][(i + 1) % sides], vs[0][i], foot))
                if i % 2:
                    vs[0][i].co.y -= h * .16
        vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return bm
    m = tr(*at) @ rot(*turn)
    p.add(shell(0, 0), lambda co: w.blend(w.blend(lo, mid, co[1] / h * 1.6), hi, .35 + .5 * math.sin(co[0] * 40 + co[2] * 31)), m, flat=True)
    if cap:
        p.add(shell(.16, 1), lambda co: w.blend(w.blend(blue, white, .5 + .8 * co[1] / h - .2), w.rgb("FFC79C"), dawn * smoothstep(.72, 1.05, co[1] / h)), m, flat=True)


def flag(s, high, w_, h_, low):
    """The small flag, on the pennant's joint over the pack."""
    f = s.on("_pennant")
    w.flag(f, tr(.012, high, 0) @ rot(y=12), w_, h_, FLAG, 0, 1.1)
    w.bare(f, vm.moved(vm.ellipsoid(.040, .040, .013, 10, 5), tr(0, 0, 0)), SNOW, tr(.012, high, 0) @ rot(y=12) @ tr(.085, 0, .006))
    f.add(vm.cylinder(.012, .010, high + .06 + low, 6), POLE, tr(0, -low, 0))
    f.add(vm.ellipsoid(.022, .022, .022, 8, 6), "team", tr(0, high + .075, 0))


def rope(s, tone):
    """The rope coil and its end in this skin's own color."""
    c = s.on("_coil")
    for i, y in enumerate((-.02, .03, .075)):
        c.add(vm.moved(vm.torus(.150 - .006 * i, .034, 18, 7), tr(0, y, -.035) @ scl(1.08, 1, .78)), tone if i % 2 else w.shade(tone, -.18))
    for q in (-1, 1):
        c.add(k.block(.040, .165, .085, .008), "F2F4F8", tr(.17 * q, .03, -.04), flat=True)
    e = s.on("_rope_end")
    w.vine(e, [Vector((0, .02, 0)), Vector((.008, -.14, -.02)), Vector((-.006, -.26, -.05))], .017, .015, tone)
    e.add(vm.ellipsoid(.028, .032, .028, 7, 5), tone, tr(-.006, -.28, -.055))


def goggles(h, tint="8FE0FFb"):
    """A sealed snow helmet's wide visor, in ice colors."""
    pts = [Vector((math.sin(math.radians(a)) * .178, .000 + .012 * math.cos(math.radians(a * 2)), -.01 + math.cos(math.radians(a)) * .196)) for a in range(-70, 71, 14)]
    h.add(vm.tube(pts, .046, 8, [.020, .036, .044, .048, .050, .050, .050, .048, .044, .036, .020]), "182A4E")
    h.add(vm.tube([q * 1.10 for q in pts[1:-1]], .034, 7, [.014, .027, .034, .037, .038, .037, .034, .027, .014]), "core")


def climber(s, form):
    """Forms 1 and 2: the suit in blue and white, fur at the hood and cuffs."""
    h = s.on("head")
    goggles(h)
    fur = []
    for i in range(18):
        a = math.tau * i / 18
        fur.append(vm.moved(vm.ellipsoid(.046, .040, .040, 7, 5), tr(.180 * math.sin(a), .010 + .175 * math.cos(a), .085 - .02 * abs(math.sin(a)))))
    h.add(vm.merge(*fur), w.rise(SHADE, SNOW, -.2, .1))
    # A knitted hat over the helmet: bobble, band and snowflakes.
    h.add(vm.lathe([(.172, .060), (.178, .110), (.150, .175), (.095, .220), (.030, .238), (.001, .240)], 16), lambda co: w.blend(w.rgb("2F7FE0"), w.rgb(SNOW), 1.0 if .115 < co[1] < .150 else 0.0), tr(0, 0, -.02))
    h.add(vm.torus(.176, .026, 20, 6), SNOW, tr(0, .078, -.02))
    h.add(vm.ellipsoid(.046, .046, .046, 9, 6), SNOW, tr(0, .262, -.02))
    # Snowflake badge and the scarf.
    t = s.on("torso")
    t.add(vm.torus(.170, .046, 18, 7), FLAG, tr(0, .735, .005) @ scl(1, 1, .92))
    w.vine(t, [Vector((.09, .72, .15)), Vector((.115, .60, .215)), Vector((.10, .47, .215)), Vector((.115, .38, .225))], .042, .046, FLAG, segs=6)
    w.bare(t, k.bar(.10, .018, .02), SNOW, tr(.110, .415, .245), flat=True)
    flake(t, tr(-.11, .555, .222) @ rot(y=-18), .060)
    for name, q in (("l", 1), ("r", -1)):
        s.on("arm_" + name).add(vm.torus(.086, .032, 14, 6), SNOW, tr(0, -.505, 0))
        g = s.on("leg_" + name)
        g.add(vm.torus(.108, .036, 14, 6), SNOW, tr(0, -.545, .008))
        s.band("leg_" + name, (0, -.330, 0), .108, thick=.013)
    s.band("torso", (0, -.02, 0), .235, (1, .78), thick=.016)


def flake(p, at, r):
    arms = []
    for i in range(6):
        q = rot(z=60 * i)
        arms.append(vm.moved(k.bar(r * .13, r, .010), q @ tr(0, r / 2, 0)))
        for d in (-1, 1):
            arms.append(vm.moved(k.bar(r * .11, r * .36, .010), q @ tr(d * r * .11, r * .72, 0) @ rot(z=-d * 50)))
    w.bare(p, vm.merge(*arms), SNOW, at, flat=True)


def spirit(s):
    """The face in the snow behind them: frost, thin and clear, looking out over
    their head from a joint of its own."""
    p = s.on("_face")
    frost, edge = "9FD4FFa", "FFFFFFn"

    def drift(pts, q=1, rim=True):
        p.add(k.shard([(q * x, y, z) for x, y, z in pts], .004), frost, flat=True)
        if rim:
            top = sorted(pts, key=lambda c: -c[1])[:3]
            p.add(vm.tube([Vector((q * x, y, z + .008)) for x, y, z in sorted(top)], .009, 5, [.004, .010, .004]), edge)
    for q in (-1, 1):
        # Heavy brows, slanting in; cheeks; a beard that blows out to the sides.
        drift([(.015, .085, .07), (.13, .150, .05), (.32, .185, .00), (.35, .125, -.01), (.16, .080, .05), (.03, .035, .08)], q)
        drift([(.12, -.045, .05), (.25, .010, .02), (.34, .030, -.01), (.33, -.10, -.02), (.20, -.13, .02)], q, False)
        drift([(.17, -.12, .03), (.33, -.08, -.02), (.40, -.24, -.04), (.27, -.38, -.03), (.20, -.24, .01)], q, False)
        p.add(k.shard([(q * .070, .028, .070), (q * .125, .062, .060), (q * .235, .080, .035), (q * .215, .022, .040), (q * .13, .000, .060), (q * .15, .035, .075)], .002), "E6FAFFg", flat=True)
        # A crown of small peaks with snow on them.
        for x, top, wide in ((.11, .345, .10), (.25, .300, .085), (.35, .235, .06)):
            drift([(x - wide, .165, 0), (x + wide, .165, -.01), (x, top, -.02), (x, .18, .035)], q, False)
            p.add(k.shard([(q * (x - wide * .42), top - .075, .010), (q * (x + wide * .42), top - .075, .006), (q * x, top + .008, -.016), (q * (x + wide * .1), top - .105, .020), (q * x, top - .07, -.03)], .001), edge, flat=True)
    drift([(-.028, .10, .07), (.028, .10, .07), (0, -.055, .125), (-.055, -.070, .07), (.055, -.070, .07)], 1, False)
    drift([(-.085, .165, 0), (.085, .165, 0), (0, .395, -.02), (0, .19, .04)], 1, False)
    p.add(k.shard([(-.040, .305, .010), (.040, .305, .010), (0, .403, -.016), (.01, .27, .02), (0, .31, -.03)], .001), edge, flat=True)


def boulder(p, at, r, seed, turn=(0, 0, 0), cap=True, n=26):
    """A cut block of mountain, snow lying on its upper faces."""
    rng, pts = random.Random(seed), []
    for i in range(n):
        d = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        f = 1 / max(abs(d.x), abs(d.y), abs(d.z)) ** .45 * rng.uniform(.92, 1.0)
        pts.append(Vector((d.x * r[0] * f, d.y * r[1] * f, d.z * r[2] * f)) * .92)
    m = tr(*at) @ rot(*turn)
    lo, mid, hi = (w.rgb(c) for c in ROCK)
    p.add(k.shard([tuple(q) for q in pts], min(r) * .06), lambda co: w.blend(w.blend(lo, mid, .5 + co[1] / r[1] * .8), hi, .30 + .45 * math.sin(co[0] * 34 + co[1] * 27 + seed)), m, flat=True)
    if cap:
        up = [q for q in pts if q.y > r[1] * .28]
        ring = [Vector((math.sin(math.tau * i / 9) * r[0] * .86, r[1] * (.40 + (.30 if i % 2 else -.05)), math.cos(math.tau * i / 9) * r[2] * .86)) for i in range(9)]
        top = [tuple(Vector((q.x * 1.05, q.y * 1.02 + r[1] * .12, q.z * 1.05))) for q in up + ring]
        p.add(k.shard(top, min(r) * .10), w.rise(SHADE, SNOW, r[1] * .30, r[1] * .85), m, flat=True)


def drifts(s, form):
    """Snow lying on them, on joints of its own: it slides off when they fall."""
    for i, q in ((0, 1), (1, -1)):
        p = s.on("_slabs[%d]" % i, like="torso")
        if form > 1:
            snow(p, (.165, .105, .205), (.225 * q, .690, 0), (0, 0, -10 * q), 3 + i)
    b = s.on("_slabs[2]", like="torso")
    if form == 2:
        snow(b, (.195, .085, .165), (0, .875, -.31), (0, 0, 0), 8)
    if form > 1:
        for name, q in (("l", 1), ("r", -1)):
            snow(s.on("leg_" + name), (.105, .050, .115), (0, -.795, .125), (6, 0, 0), 12 + q, 12)
            snow(s.on("arm_" + name), (.088, .050, .088), (.012 * q, -.385, 0), (0, 0, 0), 14 + q, 12)


def pick(s):
    """The ice axe: a shaft of blue ash and a head of clear ice."""
    p = s.on("_axe")
    p.add(vm.moved(vm.cylinder(.024, .020, .70, 8), tr(-.040, -.115, 0) @ rot(z=5.5)), "2F5FB0")
    for y in (-.05, -.01, .03):
        p.add(vm.moved(vm.torus(.026, .008, 10, 5), tr(-.040 - .096 * (y + .115), y, 0) @ rot(z=5.5)), FLAG)
    p.add(k.block(.060, .095, .085, .010), "D9E6F6m", tr(-.104, .600, 0), flat=True)
    p.add(k.shard([(-.13, .64, .03), (-.08, .64, .03), (-.104, .60, .03), (-.12, .61, .20), (-.09, .61, .20), (-.104, .53, .30), (-.104, .57, .19)], .003), "BFE9FFb", flat=True)
    p.add(k.shard([(-.15, .625, -.03), (-.06, .625, -.03), (-.16, .600, -.17), (-.05, .600, -.17), (-.104, .575, -.10)], .003), "BFE9FFb", flat=True)
    p.add(k.shard([(-.118, .640, .06), (-.092, .640, .06), (-.104, .575, .27), (-.104, .640, .16)], 0), "var:_axe_glint", tr(0, .012, 0), flat=True)


def peak(s):
    """Form 3: the mountain itself, still with a sealed visor in it."""
    t = s.on("torso")
    boulder(t, (0, .505, .005), (.262, .215, .185), 1)
    boulder(t, (0, .225, .010), (.205, .170, .160), 2, cap=False)
    boulder(t, (0, -.035, .000), (.250, .130, .185), 3)
    # A glacier runs down the front.
    t.add(k.shard([(-.060, .57, .185), (.060, .57, .185), (.080, .37, .215), (-.02, .13, .195), (.035, .11, .195), (-.080, .39, .210), (0, .44, .232), (0, .25, .215)], .006), w.rise("5FB4F2", SNOW, .10, .52), flat=True)
    s.band("torso", (0, .085, 0), .235, (1, .80), thick=.017)
    for name, q in (("l", 1), ("r", -1)):
        side = "_slabs[%d]" % (0 if q > 0 else 1)
        p = s.on(side, like="torso")
        for j, (x, z, h, r) in enumerate(((.245, .00, .270, .125), (.200, -.115, .20, .085), (.225, .115, .170, .080), (.325, .015, .140, .064))):
            crag(p, (x * q, .645, z), h, r, 20 + j + (q > 0) * 5, (0, 0, -9 * q), .5, 6)
        s.band(side, (.025 * q, -.030, 0), .155, (1, 1.05), (0, 0, -12 * q), .015)
        a = s.on("arm_" + name)
        boulder(a, (0, -.135, 0), (.085, .155, .092), 31 + q, cap=False, n=20)
        boulder(a, (.004 * q, -.425, 0), (.096, .130, .100), 33 + q, n=20)
        boulder(a, (-.010 * q, -.630, .010), (.072, .080, .080), 35 + q, cap=False, n=20)
        s.band("arm_" + name, (0, -.285, 0), .082, thick=.013)
        g = s.on("leg_" + name)
        boulder(g, (0, -.190, 0), (.108, .200, .115), 41 + q, cap=False, n=22)
        boulder(g, (0, -.585, .005), (.118, .190, .125), 43 + q, n=24)
        boulder(g, (0, -.825, .050), (.115, .065, .170), 45 + q, n=22)
        # Pines at the tree line, as small as trees are from up here.
        for j in range(6):
            an = 60 * j + 20
            w.pine(g, rot(y=an) @ tr(0, -.775 + .02 * (j % 2), .125), .115, ("1F5A4A", "56B088"), 3, 6)
        for j in range(3):
            w.pine(t, tr((.10 + .055 * j) * q, .025, .165 - .045 * j), .12, ("1F5A4A", "56B088"), 3, 6)
    # The helmet: a summit of its own, its visor a band of glacier ice.
    h = s.on("head")
    boulder(h, (0, -.010, -.005), (.165, .165, .165), 52, cap=False)
    goggles(h)
    crag(h, (0, .055, -.02), .230, .180, 52, (0, 0, 0), .5, 8, (.012, -.02))
    crag(h, (.115, .040, .010), .125, .080, 53, (0, 0, -14), .5, 6)
    crag(h, (-.115, .040, .015), .110, .076, 54, (0, 0, 14), .5, 6)
    # On their back, in place of the pack, the great peak with its two shoulders.
    b = s.on("_shell")
    for j, (x, y, z, hh, r) in enumerate(((0, -.38, -.150, 1.18, .235), (-.150, -.36, -.130, .80, .150), (.155, -.36, -.130, .92, .150), (.02, -.40, -.215, .66, .130), (-.275, -.02, -.170, .62, .125), (.275, -.02, -.180, .70, .130))):
        crag(b, (x, y, z), hh, r, 60 + j, (0, 0, 0), .5, 8)
    s.light("_shell", (0, -.10, -.345), .17, high=.035)
    w.cottage(b, tr(.115, .06, -.250) @ rot(y=180), .080, .056, .066, "9A6B3E", SNOW)
    # A path of tiny climbers' lamps up the back.
    for j in range(6):
        w.bare(b, vm.ellipsoid(.009, .009, .009, 5, 3), "FFD27A", tr(-.10 + .028 * j + .02 * (j % 2), -.30 + .085 * j, -.335 + .022 * j))
    boulder(s.on("_pack"), (0, -.05, -.060), (.150, .270, .085), 77)


def build(b, form):
    s = Skin(b, __file__, form)
    if form < 3:
        s.body(drop=["racks", "axe", "coil"] + list(range(24, 32)) + [5, 6, 142, 143, 144, 145, 146, 147, 203] + list(range(149, 168)))
        climber(s, form)
        rope(s, "2F7FE0")
    else:
        s.body(keep=list(range(205, 214)))
        peak(s)

    drifts(s, form)
    pick(s)
    flag(s, .10, .25, .16, .10 if form < 3 else .62)
    if form == 2:
        spirit(s)
    if form == 3:
        # The ring of cloud's own birds; the cloud itself is drawn by the game.
        c = s.on("_cloud")
        for i in range(4):
            a = i * 1.57 + .4
            w.bird(c, tr(math.sin(a) * .42, .06 * (i % 2), math.cos(a) * .40) @ rot(y=math.degrees(a) + 90), .075, SNOW)
    w.slim(b, 24500)
