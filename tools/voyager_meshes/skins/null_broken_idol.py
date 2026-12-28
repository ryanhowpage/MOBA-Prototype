"""Broken Idol (Flagship): Null as a statue somebody carved, coming apart.

Form 1, Marble: all white stone. A carved face lies over the sealed helmet like
a mask, its eyes shut (the lids light up when Null strikes), a gold sunburst
stands behind the head, a stone sash and mantle hang off the shoulders and one
crack glows over the heart.
Form 2, Cracked: the right half of the stone is gone and the night sky it was
covering shows, stars and all. Half the face is left, the halo is snapped and
loose slabs hang behind the shoulders.
Form 3, Open Sky: a body of night with a few chips of stone still on it, two
wings of long shards and a crown of light.

The night is painted per vertex (sky()), its stars are small lights laid on
whatever is left bare (stars()).
"""

import math

import bmesh
import numpy as np
import vm
from mathutils import noise
from mathutils.bvhtree import BVHTree
from skinkit import Skin, Swap, rgb
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import null as n
from voyagers import o6kit as k

STONE, MID, SHADE, GROOVE = "FBF7EE", "EEE7DA", "DED6C8", "9A9082"
VEIN = rgb("A79E93")
GOLD, PALE_GOLD = "DDA93A", "F6D98A"
CRACK, LIGHT = "glow:6FE8FF", "glow:DFF4FF"
INK = "rgb:FFFFFF+ink"
PLAIN = "rgb:FFFFFF"
LEAF = "rgb:FFFFFF+metal+ink"


# ------------------------------------------------------------------ paint

def marble(h):
    """Stone in color `h`, with soft gray veins running through it."""
    c = rgb(h)

    def fn(w):
        q = Vector((w.x * 5 + 1.7 * w.y, w.y * 4, w.z * 5))
        v = 1 - min(abs(noise.noise(q) + .5 * noise.noise(q * 2.3)) * 5.5, 1)
        warm = .5 + .5 * noise.noise(w * 3 + Vector((9, 0, 0)))
        v = .55 * v ** 2
        return tuple((x + (y - x) * v) * (1 - .05 * warm * i) for i, (x, y) in enumerate(zip(c, VEIN)))
    return fn


def sky(light=0.0):
    """The night under the stone: deep blue with clouds of violet and teal."""
    deep, blue, violet, teal = (np.array(rgb(h)) for h in ("070618", "131240", "422580", "13365C"))

    def fn(w):
        a = .5 + .5 * noise.noise(w * 2.6 + Vector((3, 1, 7)))
        b = noise.noise(w * 3.4 + Vector((11, 4, 2)))
        c = deep + (blue - deep) * smoothstep(.25, .75, a + light)
        c = c + (violet - c) * smoothstep(.12, .55, b) * .85
        c = c + (teal - c) * smoothstep(.14, .55, -b) * .75
        return tuple(np.clip(c * (1 + light), 0, 1))
    return fn


def jag(t, seed=0.0, step=.07, size=1.0):
    """A broken edge: a saw of uneven teeth, -1 to 1."""
    i = math.floor(t / step)
    f = t / step - i
    a, b = (noise.noise(Vector((q * 7.31 + seed, 1.7 * seed, .4))) * 1.6 + (.55 if q % 2 else -.55) for q in (i, i + 1))
    return max(-1.0, min(1.0, lerp(a, b, f))) * size


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = Swap({})           # painted here, from the default body's own colors
    broken(b, s, form)
    if form == 1:
        mask(s)
        sash(s)
        heart(s)
    if form == 2:
        mask(s, 2)
        shell(s)
    if form == 3:
        chips(s)
        crown(s)
    halo(s, form)
    if form > 1:
        wings(s, form)
    for side in (1, -1):
        mantle(s, side, form)
    if form > 1:
        stars(b, 150 if form == 2 else 240)


# ------------------------------------------------------------------ the Voyager's own body

def broken(b, s, form):
    """Null's body in stone, in night, or half of each (split down the middle)."""
    keep = {70, 20, 19, 25, 58} if form == 3 else set()     # the last stone still on it

    def change(p):
        i, was = p["i"], p["role"]
        if i in (135, 137) and form == 1:
            return False                    # the visor is behind the carved face
        if i in (43, 44):
            return False                    # the mark on the breast: its own is below
        if form == 1 and i == 34:
            return False
        if not (was.startswith("rgb:FFFFFF") or was == "hull+ink"):
            return True                     # team light, the slit, the blade's edge
        hexa = None
        if p["color"] is not None:
            c = p["color"](p["bm"].verts[:][0].co)
            hexa = "%02X%02X%02X" % tuple(int(round(x * 255)) for x in c)
        fn = p["by"][0]
        suit, metal = was == "hull+ink", "+metal" in was
        if suit:
            p["role"] = INK                 # painted here too, without the hull's panel lines
        place = p["place"].copy()
        if fn == "blade":
            p["color"] = blade(p, i, hexa, form)
            if i == 105:
                p["role"] = LEAF if form == 1 else INK
            return True
        if i in (135,):
            p["color"] = lambda co: tuple(np.array(sky()(place @ co)) * .28)
            return True
        if fn == "tags":
            c = {"DCE9EE": STONE, "7B52C9": GOLD}.get(hexa, GROOVE)
            p["color"] = lambda co: rgb(c)
            return True
        if form == 1:
            if metal or i in (141, 147) or hexa == "7B52C9":
                p["color"] = lambda co: rgb(GOLD)
                return True
            h = SHADE if suit else {n.SILVER: STONE, n.GREY: MID, n.NIGHT: SHADE, n.BLACK: GROOVE}.get(hexa, MID)
            paint = marble(h)
            p["color"] = lambda co: paint(place @ co)
            return True
        stone, night = marble(STONE if hexa == n.SILVER else MID if not suit else SHADE), sky(0.0 if suit else .32)
        if metal and form == 2 and i != 136:
            stone = lambda w: rgb(GOLD)
        if metal and form == 3:
            night = lambda w: rgb("B9C8F0")
        if i in (141, 147):
            p["role"], p["color"] = CRACK if form == 2 else LIGHT, None
            return True
        if form == 3:
            paint = stone if i in keep else night
            p["color"] = lambda co: paint(place @ co)
            return True
        # Form 2: his left is stone. The suit under the breast is night all over.
        if i in (28, 34, 30, 31, 32, 33, 134) or i in (36, 38, 35, 37):
            p["color"] = lambda co: night(place @ co)
            return True
        chip = i in (20, 58, 88)            # a few pieces hold on, on the other side
        p["color"] = lambda co: stone(place @ co) if chip or (place @ co).x > .02 * jag((place @ co).y, 2.0) else night(place @ co)
        return True

    gone = ["tail", "cowl"]
    if form == 2:
        gone += [15, 40, 42]
    if form == 3:
        gone += [68]
    s.body(drop=gone, change=change)
    collar(s, form)


def blade(p, i, hexa, form):
    """Stone with a gold seam; then a strip of night with a white edge."""
    if form == 1:
        c = {102: STONE, 103: GOLD, 105: PALE_GOLD, 106: STONE, 107: GOLD}[i]
        if c == STONE:
            return lambda co: rgb(STONE)
        return lambda co: rgb(c)
    if i == 102:
        lo, hi = np.array(rgb("2B3F9E")), np.array(rgb("F2F8FF"))
        was = p["color"]
        # The default edge is paler toward the cut: the same places turn white.
        return lambda co: tuple(lo + (hi - lo) * smoothstep(.70, .90, was(co)[0]))
    if i == 103:
        paint = sky(.2)
        return lambda co: paint(co * 1.6)
    if form == 2:
        return lambda co: rgb(STONE)
    return lambda co: rgb("DCE6FF" if i == 105 else "1B2A6B")


def collar(s, form):
    """The neck of the mantle: three stiff folds of cloth, carved."""
    pen = s.on("torso")
    night = sky(.25)
    for q, (y, rx, rz, w, dip) in enumerate(((.632, .132, .122, .034, .020), (.668, .110, .106, .028, .022), (.703, .092, .092, .021, .014))):
        loop, secs = [], []
        for i in range(20):
            a = 2 * math.pi * i / 20
            loop.append((math.sin(a) * rx, y - dip * math.cos(a) + .006 * math.sin(2 * a + q * 2), math.cos(a) * rz - .004))
            f = w * (1 + .12 * math.sin(3 * a + q))
            secs.append([(f * math.cos(z), f * .8 * math.sin(z)) for z in [2 * math.pi * j / 6 for j in range(6)]])
        stone = marble(GOLD if form == 1 and q == 1 else (STONE, MID)[q % 2])
        gold = form == 1 and q == 2

        def paint(co, stone=stone, gold=gold):
            if form == 3 or (form == 2 and co.x < .025 * jag(co.y + co.z, 5.0, .05)):
                return night(co)
            return rgb(GOLD) if gold else stone(co)
        pen.add(k.sweep(loop, (0, 1, 0), secs, close=True), paint)


# ------------------------------------------------------------------ the carved face

FACE = k.Face(1.40, nose=1.12, brow=.9, jaw=1.02)
FACE_AT = np.array((0, -.004, .040))


def carved(p):
    """The mask: a skin over the helmet with a face standing out of it."""
    q = p - FACE_AT
    f = FACE.field(q)
    lip = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], -1)
    f = k.su(f, k.cap(lip, (0, -.094, .136), (.020, -.096, .126), .0095, .004), .008)
    f = k.su(f, k.cap(lip, (0, -.112, .132), (.017, -.109, .124), .0105, .004), .008)
    return k.su(f, n.helm_field(p) - .013, .018)


def on_mask(yaw, pitch, lift=0.0):
    return k.on_field(carved, n.HC, yaw, pitch, lift, .36)[0]


def curls(pen, form, cut, wide):
    """Two rows of carved curls along the brow, as old statues wear them."""
    stone, groove = marble(MID), np.array(rgb("B3A998"))

    def paint(co):
        c = np.array(stone(co))
        return tuple(c + (groove - c) * .55 * smoothstep(.55, .95, math.hypot(co.x, co.y) / .026))
    for pitch, count, size in ((41, 7, .0265), (30.5, 10, .0235)):
        for i in range(count):
            yaw = lerp(-1, 1, (i + .5) / count) * (wide(pitch) - 3)
            if form == 2 and yaw < cut(pitch) + 5:
                continue
            at = Vector(on_mask(yaw, pitch, -.002))
            d = (at - Vector(n.HC)).normalized()
            pen.add(vm.ellipsoid(size, size * .92, size * .62, 9, 5), paint, local=tr(*at) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4())


def mask(s, form=1):
    pen = s.on("_mask", like="head")
    pitches = [-60, -53, -47, -42.5, -39, -36, -33, -30, -27, -24, -21, -17, -13, -9, -5, -1.5, 2, 5.5, 9, 13, 18, 25, 33, 42, 50]
    cols = 31
    g = []

    def wide(p):
        return 63 * math.sqrt(max(1 - (abs(p + 3) / 60) ** 2.6, .04))

    def cut(p):                             # where the face is broken off, in form 2
        return -4 + 13 * jag(p, 3.0, 11.0)
    for i in range(cols):
        t = i / (cols - 1)
        col = []
        for p in pitches:
            lo, hi = (cut(p), wide(p)) if form == 2 else (-wide(p), wide(p))
            u = 2 * t - 1
            u = math.copysign(abs(u) ** 1.18, u) if form == 1 else 2 * t ** 1.12 - 1
            col.append(on_mask(lerp(lo, hi, (u + 1) / 2), p))
        g.append(col)
    stone, groove = marble(STONE), np.array(rgb("A99F92"))

    def paint(co):
        q = co - Vector(FACE_AT)
        x, y = abs(q.x) / 1.4, q.y / 1.4
        shade = .55 * math.exp(-((x - .033) ** 2 / .00035 + (y - .012) ** 2 / .00005))      # under the brow
        shade += .95 * math.exp(-(x ** 2 / .00030 + (y + .0735) ** 2 / .000022)) if q.z > .1 else 0      # between the lips
        shade += .35 * math.exp(-((x - .020) ** 2 / .00006 + (y + .035) ** 2 / .0003))     # beside the nose
        c = np.array(stone(co))
        return tuple(c + (groove - c) * min(shade, .9))
    # The brow, nose and lips take no ink: its shell pokes out of folds this small.
    face = n.sheet(g, Vector((.05 if form == 2 else 0, 0, .5)), .014)
    fine = face.copy()

    def small(f):
        c = f.calc_center_median() - Vector(FACE_AT)
        return abs(c.x) < .082 and -.142 < c.y < .062 and c.z > .05
    bmesh.ops.delete(face, geom=[f for f in face.faces if small(f)], context="FACES")
    bmesh.ops.delete(fine, geom=[f for f in fine.faces if not small(f)], context="FACES")
    pen.add(face, paint, ao=True)
    s.b.add(fine, PLAIN, pen.w, at=pen.at, local=pen.place, ao=True, color=paint)
    curls(pen, form, cut, wide)
    # The shut lids: dark until Null strikes, like the slit they stand for.
    for side in ((1, -1) if form == 1 else (1,)):
        line = []
        for i in range(8):
            t = i / 7
            at = Vector(FACE_AT) + Vector((side * lerp(.0165, .0510, t), .001 - .0062 * math.sin(math.pi * t) + .003 * t, .1)) * 1.4
            d = (at - Vector(n.HC))
            line.append(on_mask(math.degrees(math.atan2(d.x, d.z)), math.degrees(math.atan2(d.y, math.hypot(d.x, d.z))), .0015))
        pen.add(vm.tube(line, .005, 5, [.0018, .0042, .0052, .0056, .0056, .0052, .0040, .0015]), "var:_slit_mat")
    if form == 2:
        edge = [on_mask(cut(p) - .5, p, -.006) for p in np.linspace(-57, 48, 30)]
        pen.add(vm.tube(edge, .0042, 5), CRACK)
    else:
        # A thin gold band closes the mask at the brow and holds it on.
        rim = [on_mask(-wide(p), p, .001) for p in pitches[14:]] + [on_mask(lerp(-wide(50), wide(50), i / 6), 50, .001) for i in range(1, 6)] + [on_mask(wide(p), p, .001) for p in pitches[:13:-1]]
        pen.add(vm.tube(rim, .0062, 5), GOLD + "m")


# ------------------------------------------------------------------ on the breast

def crack(pen, skin, runs, lift, r=.0055, color=CRACK):
    """Glowing cracks over a Skin: each run is points of (degrees, height)."""
    for run in runs:
        pts = []
        for (a0, y0), (a1, y1) in zip(run, run[1:]):
            pts += [skin.around(lerp(a0, a1, t), lerp(y0, y1, t), lift)[0] for t in (0, .5)]
        pts.append(skin.around(*run[-1], lift)[0])
        m = len(pts) - 1
        pen.add(vm.tube(pts, r, 5, [max(r * (1 - .75 * i / m), .0012) for i in range(m + 1)]), color)


def heart(s):
    """One crack over the heart, branching like ice."""
    pen = s.on("torso")
    crack(pen, n.BODY, [[(36, .505), (30, .53), (34, .56), (26, .59)], [(36, .505), (44, .48), (40, .455), (52, .425), (49, .40)],
                        [(36, .505), (26, .49), (22, .465), (13, .455)], [(44, .48), (55, .487), (62, .47)], [(26, .49), (18, .505)], [(34, .56), (43, .572)]], .045, .0062)
    p, nn = n.BODY.around(36, .505, .043)
    pen.add(k.plate([(.020 * math.cos(math.radians(a)) * f, .024 * math.sin(math.radians(a)) * f) for a, f in ((0, 1), (55, .5), (95, 1.1), (140, .5), (190, .9), (235, .5), (275, 1.2), (320, .5))], .010, .0), CRACK, k.place(p, nn))


def sash(s):
    """A sash of carved cloth from the right shoulder to the left hip, gold
    along both edges, with the sun on the pin that holds it."""
    pen = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .13, .12))
    across, along = 13, 15
    way = [(-62, .625), (-44, .585), (-26, .525), (-6, .450), (16, .365), (38, .285), (58, .215), (78, .150), (96, .095)]
    ts = np.linspace(0, len(way) - 1, along)
    g = []
    for i in range(across):
        u = i / (across - 1) * 2 - 1
        col = []
        for t in ts:
            a = float(np.interp(t, range(len(way)), [w[0] for w in way]))
            y = float(np.interp(t, range(len(way)), [w[1] for w in way]))
            half = .060 + .010 * math.sin(t * .8)
            fold = .010 * math.cos(u * 7.5 + .5 * math.sin(t * 1.3)) + .006 * math.cos(u * 15 + t)
            col.append(n.BODY.around(a + u * half * 260, y + u * half * .86, .047 + fold - .012 * u * u)[0])
        g.append(col)
    sheet = n.sheet(g, n.BODY.around(0, .43, .3)[0], .020)
    mid = [n.BODY.around(float(np.interp(t, range(len(way)), [w[0] for w in way])), float(np.interp(t, range(len(way)), [w[1] for w in way])), .047)[0] for t in np.linspace(0, len(way) - 1, 60)]
    stone, deep = marble(STONE), np.array(rgb(SHADE))
    edges = [Vector(p) for c in (g[0], g[1], g[-2], g[-1]) for p in c]

    def paint(co):
        if min((co - e).length for e in edges) < .004:
            return rgb(GOLD)
        return stone(co)
    pen.add(sheet, paint)
    p, nn = n.BODY.around(-40, .590, .066)
    m = k.place(p, nn)
    pen.add(sun(.052, .036, 12, .014), GOLD + "m", m, flat=True)
    pen.add(vm.moved(vm.ellipsoid(.022, .010, .022, 12, 5), rot(x=90)), STONE, m @ tr(0, 0, .010))


def shell(s):
    """Form 2: the left half of the breast, still stone, broken off down the
    middle, with light in the break."""
    pen = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .13, .12))
    ys = [.205, .235, .27, .30, .33, .365, .40, .435, .47, .505, .54, .57, .60]
    lo = [30, 12, 26, 2, 14, -10, 6, -16, 2, -22, -4, -18, -6]
    hi = [66, 74, 80, 84, 88, 92, 96, 98, 98, 96, 90, 80, 66]
    lift = lambda y: .020 + .020 * smoothstep(.30, .47, y) * smoothstep(.62, .52, y)
    g = []
    for i in range(12):
        t = i / 11
        g.append([n.BODY.around(lerp(a, c, t), y, lift(y) + .010 * math.sin(math.pi * min(t * 1.15, 1)))[0] for y, a, c in zip(ys, lo, hi)])
    stone = marble(STONE)
    pen.add(n.sheet(g, n.BODY.around(45, .42, .3)[0], .024), stone)
    edge = [n.BODY.around(a - 1.5, y, lift(y) - .008)[0] for y, a in zip(ys, lo)]
    pen.add(vm.tube(edge, .0062, 5), CRACK)
    crack(pen, n.BODY, [[(2, .47), (20, .485), (30, .46), (46, .475), (60, .455)], [(30, .46), (36, .43), (50, .405)], [(-10, .365), (14, .372), (28, .35), (42, .356)], [(20, .485), (28, .515), (24, .54)]], .053, .0048)
    # Two pieces just coming off.
    for a, y, w, h, turn in ((-34, .50, .040, .050, 20), (-22, .335, .030, .036, -15), (-58, .42, .026, .034, 40)):
        p, nn = n.BODY.around(a, y, .050)
        pen.add(slab([(-w, -h * .4), (-w * .2, -h), (w * .9, -h * .5), (w, h * .5), (w * .1, h), (-w * .8, h * .55)], .020), stone, k.place(p, nn) @ rot(z=turn, y=12), flat=True)
    # Breaks on the limbs.
    leg = s.on("leg_l", s.b.bone("leg_l", "thigh"))
    pts = [n.UP @ n.THIGH.around(a, y, .030)[0] for a, y in ((-8, -.10), (6, -.13), (-2, -.165), (14, -.19), (8, -.225), (22, -.25))]
    leg.add(vm.tube(pts, .0045, 5, [.0015, .004, .0045, .0045, .004, .0015]), CRACK)


def slab(outline, depth):
    """A loose piece of stone: broken all round, so its back is smaller."""
    return k.shard([(x, y, depth * .5) for x, y in outline] + [(x * .80 + .004, y * .84, -depth * .5) for x, y in outline], min(depth * .18, .006))


def chips(s):
    """Form 3: what stone is left on it, and the light at the heart."""
    pen = s.on("torso")
    stone = marble(STONE)
    for a, y, w, h, turn, lift in ((34, .545, .052, .036, -20, .034), (64, .47, .034, .044, 10, .030), (-48, .52, .030, .026, 35, .032), (22, .33, .026, .034, 0, .026), (-70, .36, .030, .040, 60, .026)):
        p, nn = n.BODY.around(a, y, lift)
        pen.add(slab([(-w, -h * .4), (-w * .1, -h), (w * .95, -h * .6), (w, h * .4), (w * .2, h), (-w * .7, h * .7)], .018), stone, k.place(p, nn) @ rot(z=turn), flat=True)
    p, nn = n.BODY.around(0, .462, .034)
    m = k.place(p, nn)
    pen.add(star4(.078, .013), LIGHT, m)
    pen.add(vm.moved(star4(.050, .012), rot(z=45)), "ghost:8FD8FF", m @ tr(0, 0, -.004))
    head = s.on("_mask", like="head")
    # A chip of the face, still over the left cheek.
    g = [[on_mask(lerp(a, c, i / 6), p, .001) for p, a, c in ((-46, 24, 34), (-40, 14, 45), (-33, 22, 54), (-26, 16, 58), (-19, 30, 60), (-12, 26, 58), (-6, 42, 52))] for i in range(7)]
    head.add(n.sheet(g, on_mask(38, -26, .2), .012), stone)


def star4(r, waist):
    """A four pointed star, thin, facing +Z."""
    o = [((r if i % 2 == 0 else waist) * math.cos(math.pi / 4 * i), (r * 1.25 if i % 4 == 2 else r if i % 2 == 0 else waist) * math.sin(math.pi / 4 * i)) for i in range(8)]
    return vm.slab(o, .008, 0)


# ------------------------------------------------------------------ halo and crown

def arc(r, a0, a1, w, count, close=False):
    """A square rod bent along a circle in the XY plane (degrees from up)."""
    pts = [(r * math.sin(math.radians(a)), r * math.cos(math.radians(a)), 0) for a in np.linspace(a0, a1, count + (1 if not close else 0), endpoint=not close)[:count if close else None]]
    return k.sweep(pts, (0, 0, 1), k.chamfered(w * .8, w, w * .22), close=close)


def ray(length, w, d=.012):
    """One ray of the sunburst, up +Y from the origin, ridged down its middle."""
    return k.shard([(-w, 0, 0), (w, 0, 0), (0, length, 0), (0, length * .12, d), (0, length * .12, -d)], 0)


def sun(r1, r0, rays, d):
    o = []
    for i in range(rays * 2):
        r = r1 if i % 2 == 0 else r0
        o.append((r * math.sin(math.pi * i / rays), r * math.cos(math.pi * i / rays)))
    return k.plate(o[::-1], d, .002)


def halo(s, form):
    pen = s.on("_halo")
    if form == 3:
        pen.add(vm.moved(vm.torus(.300, .0042, 40, 5), rot(x=90)), LIGHT)
        for i in range(16):
            a = 360 / 16 * i
            pen.add(ray(.050 if i % 4 else .105, .0055, .004), LIGHT if i % 4 == 0 else "ghost:BFE8FF", rot(z=-a) @ tr(0, .312, 0), flat=True)
        return
    whole = form == 1
    gone = (18, 142)            # degrees, clockwise from the top, that broke off
    there = lambda a: whole or not gone[0] - 4 < a % 360 < gone[1] + 4
    if whole:
        pen.add(arc(.266, 0, 360, .026, 40, True), GOLD + "m", flat=True)
        pen.add(arc(.236, 0, 360, .009, 36, True), PALE_GOLD + "m", flat=True)
    else:
        pen.add(arc(.266, gone[1], 360 + gone[0], .026, 26), GOLD + "m", flat=True)
        pen.add(arc(.236, gone[1] + 14, 360 + gone[0] - 9, .009, 24), PALE_GOLD + "m", flat=True)
        for a in gone:
            m = rot(z=-a) @ tr(0, .266, 0)
            pen.add(k.shard([(x, y, z) for x in (-.008, .008) for y in (-.012, .012) for z in (-.010, .010)], 0), CRACK, m)
        # What broke off hangs near where it was.
        for a, r, w, turn in ((44, .325, 22, 24), (84, .350, 26, -30), (120, .315, 14, 40)):
            piece = vm.moved(arc(.266, -w / 2, w / 2, .026, 4), tr(0, -.266, 0))
            m = rot(z=-a) @ tr(0, r, .02) @ rot(z=turn, x=25)
            pen.add(piece, GOLD + "m", m, flat=True)
            pen.add(ray(.060, .012, .008), GOLD + "m", m @ tr(0, .012, 0), flat=True)
    for i in range(24):
        a = 15 * i
        if there(a):
            pen.add(ray(.098 if i % 2 == 0 else .052, .0150 if i % 2 == 0 else .0115, .009), GOLD + "m", rot(z=-a) @ tr(0, .276, 0), flat=True)


def crown(s):
    """Blades of light standing round the helmet, the tallest in front."""
    pen = s.on("head")
    count = 11
    for i in range(count):
        a = 360 / count * i
        front = .5 + .5 * math.cos(math.radians(a))
        h = (.150 + .085 * front) * (1.0 if i % 2 == 0 else .64)
        w = .021 if i % 2 == 0 else .015
        m = tr(0, .118, -.045) @ rot(y=a) @ tr(0, .012 * front, .150) @ rot(x=13)
        pen.add(vm.slab([(0, -.018), (w, h * .24), (0, h), (-w, h * .24)], .009, 0), "ghost:CFEFFF", m)
        pen.add(vm.slab([(0, 0), (w * .34, h * .24), (0, h * .92), (-w * .34, h * .24)], .013, 0), LIGHT, m)


# ------------------------------------------------------------------ behind it

def wings(s, form):
    for side in (1, -1):
        pen = s.on("_shards_l" if side > 0 else "_shards_r")
        flip = vm.scl(side, 1, 1)
        # Turned over in the mesh itself: a mirrored piece looks inside out to hollow().
        put = lambda bm, color, m, **kw: pen.add(vm.moved(bm, m), color, **kw)
        if form == 2:
            stone, night = marble(STONE), sky(.3)
            # Slabs of its own back, each hanging where it stopped.
            for q, (x, y, z, turn, tilt, big) in enumerate(((.13, .17, -.02, -24, 14, 1.12), (.27, .07, -.05, -58, -10, 1.0), (.36, -.11, -.03, -96, 16, .82), (.20, -.13, -.08, -120, -14, .70), (.37, .23, -.07, -38, 20, .52))):
                o = [(-.052, -.085), (.022, -.112), (.066, -.030), (.050, .062), (.006, .118), (-.046, .070), (-.070, -.010)]
                o = [(px * big * (1 + .22 * jag(px * 9 + q, q + side, .3)), py * big) for px, py in o]
                m = flip @ tr(x, y, z) @ rot(z=turn, x=tilt)
                put(slab(o, .040 * big + .008), stone, m, flat=True)
                # Its broken back is the night it covered.
                put(slab([(px * .74, py * .78) for px, py in o], .020), night, m @ tr(0, 0, -.020 * big - .006), flat=True)
                put(vm.tube([(o[6][0] * .8, o[6][1], .022 * big + .003), (-.014 * big, .012, .024 * big + .003), (.018 * big, -.016, .024 * big + .003), (o[2][0] * .8, o[2][1], .022 * big + .003)], .0036, 4), CRACK, m)
            continue
        stone, night = marble(STONE), sky(.38)
        lengths = (.66, .72, .66, .56, .45, .35, .26)
        for q, long in enumerate(lengths):
            a = -(10 + 17.5 * q)
            w = .046 * (1 - .05 * q)
            o = [(-w * .35, 0), (w * .45, .02), (w, long * .30), (w * .62, long * .80), (-w * .10, long), (-w * .72, long * .72), (-w * .95, long * .26)]
            m = flip @ rot(y=-16) @ rot(z=a) @ tr(0, .125 + .012 * (q % 2), -.012 * q)
            stony = q % 2 == 0
            put(slab(o, .026), stone if stony else (lambda co: night(co * 1.5)), m, flat=True)
            if not stony:       # light down the edge of the pieces of sky
                put(vm.tube([(o[i][0] * 1.02, o[i][1], .004) for i in (0, 6, 5, 4)], .0045, 4, [.002, .0045, .0045, .0015]), LIGHT, m)
            else:
                put(vm.tube([(-w * .5, long * .30, .015), (0, long * .37, .0155), (w * .1, long * .47, .0155), (w * .72, long * .52, .015)], .0032, 4), LIGHT, m)
            if q < 6:
                m2 = flip @ rot(y=-16) @ rot(z=a - 9) @ tr(0, .125 + long * (.86 if q % 2 else .98), .01)
                put(vm.slab([(0, -.022), (.009, 0), (0, .022), (-.009, 0)], .008, 0), LIGHT, m2)


def mantle(s, side, form):
    """Half of a carved mantle, on the tail Null's cowl had there: straight with
    a gold hem, then night with a torn one, then night going to pieces."""
    name = "_tail_l" if side > 0 else "_tail_r"
    pen = s.on(name)
    length = (.86, .88, 1.00)[form - 1]
    lean = rot(x=-14.3)         # the torso leans; the cloth hangs plumb
    nu, nv = 11, 11
    kt, ky, kz = [0, .08, .18, .34, .5, .7, 1], [.050, -.040, -.140, -.320, -.490, -.690, -1.0], [.012, -.040, -.080, -.140, -.180, -.212, -.250]

    def at(u, t):
        """u 0 at the middle of the back to 1 at the outer edge."""
        y, z = float(np.interp(t, kt, ky)) * length, float(np.interp(t, kt, kz))
        w = float(np.interp(t, [0, .10, .4, 1], [.135, .165, .200, .250]))
        x = -.086 + u * w
        z += -.016 * math.cos(u * 11 + .6 * side) * (.4 + t) + .050 * u * u * (1 - .5 * t) - .004 * side
        return lean @ Vector((side * x, y - .030 * u * u * (1 - t), z))
    cut = [1.0] * nu
    if form > 1:
        cut = [1 - (.16 if form == 2 else .24) * (.5 + .5 * jag(i + .5, 4.0 * form + side, 1.0)) for i in range(nu)]
    g = [[at(i / (nu - 1), j / (nv - 1) * cut[i]) for j in range(nv)] for i in range(nu)]
    out, lin = k.shell(g, .012)
    stone, night = marble(STONE), sky(.16)
    spots = [(Vector(g[i][j]), i / (nu - 1), j / (nv - 1)) for i in range(nu) for j in range(nv)]

    def where(co):
        return min(spots, key=lambda p: (p[0] - co).length_squared)[1:]

    def paint(co, dim=1.0):
        u, t = where(co)
        if form == 1:
            c = rgb(GOLD) if t > .93 or u > .97 else stone(co)
        elif form == 2:
            c = stone(co) if side > 0 and t < .34 + .10 * jag(u, 6.0, .12) else night(co)
        else:
            c = night(co)
        return tuple(x * dim for x in c)
    pen.add(out, paint)
    pen.add(lin, lambda co: tuple(np.array(rgb(SHADE)) * .8) if form == 1 else paint(co, .7), ao=True)
    # Its team light: a line across the back.
    t = .70
    pts = [at(u, t) + Vector((0, 0, -.017)) for u in np.linspace(.03, .97, 20)]
    pen.add(vm.ribbon(pts, [Vector((0, 0, -1))] * 20, .034, .010), "team")
    if form == 1:
        # And a pin where it hangs from the shoulder.
        pen.add(sun(.030, .021, 10, .012), GOLD + "m", lean @ tr(side * .055, .012, .004 - .040) @ rot(x=25, y=180), flat=True)
        return
    edge = [at(i / (nu - 1), cut[i]) for i in range(nu)]
    pen.add(vm.tube(edge, .0038, 4), CRACK if form == 2 else LIGHT)
    for i in range(1, nu - 1, 2 if form == 3 else 3):
        c = at(i / (nu - 1), min(cut[i] + .06 + .035 * (i % 4), 1.12))
        r = .012 + .005 * (i % 3)
        pen.add(k.shard([(0, r * 1.9, 0), (0, -r * 1.7, 0), (r, .1 * r, 0), (-r * .8, 0, 0), (0, 0, r * .5), (0, 0, -r * .5)], 0), stone if i % 4 == 1 else LIGHT, tr(*c) @ rot(y=40 * i, z=20), flat=True)


# ------------------------------------------------------------------ stars

def stars(b, count):
    """Small lights on every bare bit of night, more of them small than big."""
    rng = np.random.default_rng(12)
    verts, faces = [], []
    for p in b.pieces:
        base = len(verts)
        p["bm"].verts.index_update()
        verts += [p["place"] @ v.co for v in p["bm"].verts]
        faces += [[base + v.index for v in f.verts] for f in p["bm"].faces]
    tree = BVHTree.FromPolygons(verts, faces)
    spots, area = [], []
    for q, p in enumerate(b.pieces):
        if p["color"] is None or p["role"].startswith(("team", "glow", "ghost")):
            continue
        for f in p["bm"].faces:
            c = p["color"](f.calc_center_median())
            if c[2] > .24 and c[2] > c[0] * 1.35 and c[0] < .55 or max(c) < .24 and c[2] > c[0] * 1.6:
                spots.append((q, f))
                area.append(f.calc_area())
    area = np.array(area)
    made, tries = {}, 0
    taken = []
    while sum(len(v) for v in made.values()) < count and tries < count * 12:
        tries += 1
        q, f = spots[rng.choice(len(spots), p=area / area.sum())]
        p = b.pieces[q]
        vs = [v.co for v in f.verts]
        i = rng.integers(1, len(vs) - 1)
        x, y = rng.random(2)
        x, y = (1 - x, 1 - y) if x + y > 1 else (x, y)
        co = vs[0] + (vs[i] - vs[0]) * x + (vs[i + 1] - vs[0]) * y
        f.normal_update()
        nn = f.normal.copy()
        w = p["place"] @ co
        out = (p["place"].to_3x3() @ nn).normalized()
        if p["place"].determinant() < 0:
            out = out        # a mirrored place keeps its normals pointing out
        if any((w - o).length < .030 for o in taken):
            continue
        if any(tree.ray_cast(w + out * .012, (out + Vector(d)).normalized(), .4)[0] is not None for d in ((0, 0, 0), (.3, .3, 0), (-.3, .3, .2))):
            continue
        taken.append(w)
        made.setdefault(q, []).append((co, nn, rng.random()))
    for q, some in made.items():
        p = b.pieces[q]
        for warm in (False, True):
            bm = bmesh.new()
            for co, nn, z in some:
                if (z > .86) != warm:
                    continue
                r = .0042 + .0115 * ((z / .86 if not warm else rng.random()) ** 3)
                side = nn.orthogonal().normalized()
                side = Matrix.Rotation(z * 40, 3, nn) @ side
                up = nn.cross(side)
                at = co + nn * .0035
                tip, waist = r * 1.5, r * .32
                rim = [bm.verts.new(at + side * math.cos(a) * d + up * math.sin(a) * d) for a, d in ((math.pi / 4 * i, tip if i % 2 == 0 else waist) for i in range(8))]
                top = bm.verts.new(at + nn * .003)
                for i in range(8):
                    bm.faces.new((top, rim[i], rim[(i + 1) % 8]))
            if bm.verts:
                b.pieces.append({"bm": bm, "role": "glow:FFE6B0" if warm else "glow:EAF4FF", "weights": p["weights"], "place": p["place"], "local": p["local"], "ao": False, "color": None, "flat": False})
