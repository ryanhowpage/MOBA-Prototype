"""Ice Serpent (Deep Space): Comet.

The thing sailors drew at the edge of the map: a finned serpent of blue ice, a
horned head with a frost beard, gills that light up, and a long scaled body
that is the comet's tail. The body bends over the nine tail pivots
(`_tail_bits`); jaw, beard, whiskers, frill and front fins have their own.
"""

import math

import bmesh
import numpy as np
import vm
from skinkit import Skin, rgb
from skins import _ice as ice
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

NIGHT, BACK, SIDE, BELLY = "1B4F9C", "2A7BD0", "5CB8F0", "E6F8FF"
FIN_LO, FIN_HI = "3A94E0", "DDF7FF"

C = (0, .045, .060)


def head_field(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .055, -.020), (.225, .200, .270))
    d = k.su(d, k.ell(q, (.110, .000, .040), (.120, .115, .160)), .08)       # jowls
    d = k.su(d, k.cap(q, (0, .035, .180), (0, -.010, .500), .150, .098), .10)  # muzzle
    d = k.su(d, k.cap(q, (.045, .030, .500), (.030, -.010, .560), .050, .045), .04)  # nose
    d = k.su(d, k.cap(q, (.098, .165, .210), (.170, .215, -.060), .040, .050), .05)  # brow
    d = k.su(d, k.cap(q, (.020, .130, .150), (.012, .085, .480), .022, .016), .04)   # ridge
    d = k.ss(d, k.ell(q, (.175, .105, .180), (.055, .046, .072)), .03)          # eye socket
    d = k.ss(d, k.ell(q, (.058, .052, .560), (.020, .016, .030)), .014)         # nostril
    # The roof of the mouth: flat underneath, so the jaw has somewhere to close.
    return k.ss(d, k.ell(q, (0, -.175, .420), (.125, .100, .300)), .03)


def head_paint(co):
    x, y, z = co
    top = smoothstep(-.10, .16, y - .10 * z)
    c = [lerp(a, b, top) for a, b in zip(rgb(SIDE), rgb(BACK))]
    low = smoothstep(-.02, -.12, y)
    c = [lerp(a, b, low) for a, b in zip(c, rgb(BELLY))]
    mark = smoothstep(.10, .16, y) * smoothstep(.11, .02, abs(x)) * smoothstep(.55, .25, z)
    c = [lerp(a, b, .8 * mark) for a, b in zip(c, rgb(NIGHT))]
    pale = smoothstep(.34, .54, z) * .55
    return tuple(lerp(a, b, pale) for a, b in zip(c, rgb("A8E4FF")))


def on(x, y, z, lift=0.0):
    d = Vector((x, y, z)) - Vector(C)
    yaw, pitch = math.degrees(math.atan2(d.x, d.z)), math.degrees(math.asin(d.y / d.length))
    return k.on_field(head_field, C, yaw, pitch, lift, .75)[0]


def the_head(s):
    pen = s.on("head")
    yaws = [6, 12, 18, 25, 33, 42, 53, 66, 82, 102, 128]
    pitch = [-76, -58, -44, -34, -26, -19, -13, -8, -3, 2, 7, 12, 18, 25, 33, 43, 55, 70]
    pen.add(ice.mask(head_field, C, yaws, 3, pitch, .75), head_paint)
    for q in (1, -1):
        # A slanting lit eye under the brow, with a slit.
        c = on(.21 * q, .115, .190)
        n = Vector((.86 * q, .18, .42)).normalized()
        m = k.place(c + n * .016, n) @ rot(z=-14 * q)
        ring = [m @ Vector((math.cos(a) * .078, math.sin(a) * .046 * (1.25 if math.sin(a) < 0 else .8), 0)) for a in [2 * math.pi * i / 12 for i in range(12)]]
        pen.add(ice.lens(ring, n * .020), "FFE27Ag")
        pen.add(vm.tube(ring + ring[:1], .010, 5), NIGHT + "n")
        pen.add(vm.ellipsoid(.010, .036, .008, 6, 5), "14305E" + "n", m @ tr(.006, 0, .018))
        # Teeth along the lip, two long ones in front.
        for i, (x, z, ln) in enumerate(((.062, .520, .105), (.090, .455, .060), (.112, .385, .075), (.132, .315, .055), (.146, .245, .062))):
            p = on(x * q, -.060, z, -.012)
            ice.bright(pen, vm.tube([p, p + Vector((.006 * q, -ln * .5, .010)), p + Vector((0, -ln, 0))], .013, 5, [.015, .010, .001]), "FFFFFF", ink=False)
        # Horns: swept back, ringed at the root.
        line = [(.105 * q, .200, -.020), (.165 * q, .310, -.120), (.215 * q, .375, -.270), (.235 * q, .470, -.400), (.215 * q, .585, -.470)]
        rad = [.050, .043, .034, .022, .002]
        ice.bright(pen, vm.tube(ice_curve(line), .05, 7, spread(rad, 17)), ice.fade("6FC0EE", "FFFFFF", .22, .50))
        for i in range(3):
            p = Vector(line[0]).lerp(Vector(line[1]), .15 + .33 * i)
            d = (Vector(line[1]) - Vector(line[0])).normalized()
            pen.add(vm.moved(vm.torus(.050 - .004 * i, .008, 10, 4), k.place(p, d)), "team")
        # A second, short pair behind the jaw.
        ice.crystal(pen, (.205 * q, .085, -.100), (.9 * q, .45, -.75), .26, .040, FIN_LO, "FFFFFF", 6)
        ice.crystal(pen, (.215 * q, -.010, -.110), (1.0 * q, -.05, -.65), .19, .032, FIN_LO, "FFFFFF", 6)
        # Gills that light with every spell.
        for i in range(3):
            z = -.075 - .058 * i
            r = .232 - .006 * i
            pts = [Vector((math.cos(a) * r * q, math.sin(a) * r * .88 + .035, z - .025 * math.cos(a * 1.4))) for a in [math.radians(lerp(-52, -2, j / 5)) for j in range(6)]]
            pen.add(k.sweep(pts, (0, 0, 1), [(.009, -.008), (.009, .010), (-.009, .010), (-.009, -.008)]), "var:_crack_mat", flat=True)
    # The team's light where she faces you: a band over the brow, between eyes and crest.
    brow = [on(x, y, .150, .006) for x, y in ((-.205, .185), (-.150, .220), (-.080, .240), (0, .245), (.080, .240), (.150, .220), (.205, .185))]
    pen.add(vm.tube(ice_curve(brow), .017, 6), "team")
    # Crest: blades of ice from the brow back.
    for i, (y, z, ln) in enumerate(((.190, .115, .13), (.235, .010, .20), (.235, -.105, .25), (.205, -.215, .22))):
        ice.crystal(pen, (0, y - .02, z), (0, 1, -.95), ln, .038, FIN_LO, "FFFFFF", 4)


def ice_curve(pts, per=4):
    from skinkit import curve
    return curve([Vector(p) for p in pts], per)


def spread(vals, n):
    return [float(np.interp(i / (n - 1), [j / (len(vals) - 1) for j in range(len(vals))], vals)) for i in range(n)]


def jaw(s):
    """The lower jaw, its tongue and the beard under it."""
    pen = s.on("_jaw")
    rows = [(0, .150, .070, -.010), (.12, .138, .062, -.012), (.24, .108, .052, -.014), (.34, .078, .042, -.010), (.41, .040, .026, .000)]
    out = [(-z, 0, 0) for z, *_ in rows]
    del out
    bm = vm.loft([(z, w, h, 2.6, 0, y) for z, w, h, y in rows], 14, cap0=.3, cap1=.5)
    # The loft stands on Y: lay it along +Z.
    pen.add(bm, lambda co: tuple(lerp(a, b, smoothstep(-.03, .035, co[2])) for a, b in zip(rgb("4FA9E8"), rgb(BELLY))), rot(x=90))
    pen.add(vm.ellipsoid(.050, .012, .150, 8, 5), "7FA8E8n", tr(0, .066, .200))
    for q in (1, -1):
        for x, z, ln in ((.052, .365, .075), (.082, .275, .045), (.104, .180, .050)):
            ice.bright(pen, vm.tube([(x * q, .030, z), (x * q * 1.05, .035 + ln * .6, z + .006), (x * q, .040 + ln, z)], .012, 5, [.013, .009, .001]), "FFFFFF", ink=False)
    beard = s.on("_beard", like="_jaw")
    for j, (y, z, n, w, ln) in enumerate(((-.030, .030, 9, .120, .20), (-.045, .140, 9, .100, .27), (-.045, .250, 7, .070, .33), (-.030, .330, 5, .036, .27))):
        pts = [Vector((lerp(-w, w, i / (n - 1)), y + .030 * abs(i / (n - 1) * 2 - 1), z)) for i in range(n)]
        ice.bright(beard, ice.fringe(pts, (0, 0, 1), (0, -1, -.42), ln, .030, seed=30 + j), ice.fade("7CC4F0", "FFFFFF", y - ln, y - .02))


def whiskers(s):
    for q, node in ((1, "_whisker_l"), (-1, "_whisker_r")):
        pen = s.on(node, like="head")
        line = ice_curve([(.070 * q, .020, .545), (.200 * q, .075, .640), (.360 * q, .050, .610), (.500 * q, -.060, .470), (.600 * q, -.055, .290), (.690 * q, .040, .140)])
        ice.bright(pen, vm.tube(line, .02, 6, spread([.024, .019, .015, .012, .009, .002], len(line))), "F4FCFF", ink=False)


def web(root, spines, sag=.22, per=3, thick=.010):
    """A webbed fin: `spines` are tips fanning out of points along `root`; the
    skin between two of them hangs in a scallop."""
    cols = []
    n = len(spines)
    for i in range((n - 1) * per + 1):
        a, f = min(i // per, n - 2), i / per - min(i // per, n - 2)
        r = Vector(root[a]).lerp(Vector(root[a + 1]), f)
        t = Vector(spines[a]).lerp(Vector(spines[a + 1]), f)
        t = r + (t - r) * (1 - sag * math.sin(math.pi * f))
        cols.append([r.lerp(t, j / 4) for j in range(5)])
    a, c = k.shell(cols, thick)
    bm = vm.merge(a, c)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def fin_paint(root):
    c = sum((Vector(p) for p in root), Vector()) / len(root)
    far = lambda co: (Vector(co) - c).length

    def at(co):
        t = smoothstep(.05, .42, far(co))
        return tuple(lerp(a, b, t) for a, b in zip(rgb(FIN_LO), rgb(FIN_HI)))
    return at


def fins(s):
    for q, frill, fin in ((1, "_frill_l", "_fin_l"), (-1, "_frill_r", "_fin_r")):
        # The frill behind the head, five spines and the skin between them.
        pen = s.on(frill, like="head")
        root = [(.130 * q, .215, -.170), (.200 * q, .135, -.180), (.225 * q, .045, -.185), (.205 * q, -.055, -.180), (.140 * q, -.140, -.170)]
        tips = [(.330 * q, .500, -.300), (.500 * q, .330, -.330), (.560 * q, .110, -.350), (.480 * q, -.110, -.330), (.320 * q, -.290, -.290)]
        ice.bright(pen, web(root, tips), fin_paint(root))
        for r, t in zip(root, tips):
            r, t = Vector(r), Vector(t)
            ice.bright(pen, vm.tube([r, r.lerp(t, .5) + Vector((0, 0, -.012)), t + (t - r) * .12], .016, 5, [.019, .013, .002]), "FFFFFF", ink=False)
        # A front fin, from the side of the neck: down and back like a turtle's.
        pen = s.on(fin, like="head")
        root = [(.190 * q, -.060, -.060), (.205 * q, -.080, -.130), (.200 * q, -.095, -.200), (.180 * q, -.100, -.260)]
        tips = [(.560 * q, -.300, -.160), (.600 * q, -.340, -.300), (.520 * q, -.330, -.420), (.380 * q, -.270, -.470)]
        ice.bright(pen, web(root, tips, .16), fin_paint(root))
        for r, t in zip(root, tips):
            r, t = Vector(r), Vector(t)
            ice.bright(pen, vm.tube([r, r.lerp(t, .5) + Vector((0, .010, 0)), t + (t - r) * .08], .018, 5, [.024, .014, .002]), "FFFFFF")


def body(s):
    """The long body over the tail's pivots."""
    b = s.b
    names = ["head"] + ["_tail_bits[%d]" % i for i in range(9)]
    seat = [b.pos("head", (0, .02, -.10))] + [b.pos(n) for n in names[1:]]
    last = seat[-1] + (seat[-1] - seat[-2]) * 1.4
    bend = ice.chain(b, names, seat + [last])
    pen = s.on("", weights=bend)
    line = ice_curve(seat + [last], 4)
    n = len(line) - 1
    thick = lambda t: float(np.interp(t, [0, .10, .22, .40, .62, .82, 1], [.225, .232, .218, .175, .118, .066, .026]))
    rows, segs = [], 20
    for i, (p, d, _, _) in enumerate(ice.frames(line)):
        t = i / n
        x = Vector((0, 1, 0)).cross(d).normalized()
        u = d.cross(x)
        rows.append([(p + x * math.sin(a) * thick(t) + u * math.cos(a) * thick(t) * .94, a, t, i) for a in [2 * math.pi * j / segs for j in range(segs)]])
    bm = bmesh.new()
    tag = {}
    vs = []
    for row in rows:
        out = []
        for co, a, t, i in row:
            v = bm.verts.new(co)
            tag[tuple(round(c, 5) for c in v.co)] = (a, t, i)
            out.append(v)
        vs.append(out)
    for p, q in zip(vs, vs[1:]):
        for j in range(segs):
            m = (j + 1) % segs
            bm.faces.new((p[j], p[m], q[m], q[j]))
    bm.faces.new(vs[0])
    bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    def scales(co):
        a, t, i = tag.get(tuple(round(c, 5) for c in co), (0, 0, 0))
        up = math.cos(a)
        j = round(a / (2 * math.pi) * segs)
        c = [lerp(p, q, smoothstep(-.1, .75, up)) for p, q in zip(rgb(SIDE), rgb(BACK))]
        c = [lerp(p, q, smoothstep(-.35, -.62, up)) for p, q in zip(c, rgb(BELLY))]
        if up > -.4:
            # Scales: every other point of the net is lit or shaded.
            c = [lerp(p, q, .42) for p, q in zip(c, rgb("BFEFFF" if (i + j) % 2 else NIGHT))]
        return tuple(c)
    pen.add(bm, scales)
    # Belly plates.
    fr = ice.frames(line)
    at = lambda t: fr[min(int(t * n), n)]
    # Dorsal sail: a scalloped web between spines that shrink to the tail.
    roots, tips = [], []
    count = 17
    for i in range(count):
        t = lerp(.10, .93, i / (count - 1))
        x = t * n
        j = min(int(x), n - 1)
        p, d = fr[j][0].lerp(fr[j + 1][0], x - j), fr[j][1]
        u = d.cross(Vector((0, 1, 0)).cross(d).normalized())
        roots.append(p + u * thick(t) * .86)
        tips.append(p + u * (thick(t) + lerp(.27, .10, t) * (1.0 if i % 2 == 0 else .74)) + d * lerp(.13, .05, t))
    ice.bright(pen, web(roots, tips, .34, 2, .012), lambda co: sail(co, seat))
    for i, (r, t) in enumerate(zip(roots, tips)):
        ice.bright(pen, vm.tube([r, r.lerp(t, .55) + Vector((0, .006, 0)), t + (t - r) * .16], .014, 5, [lerp(.026, .012, i / count), lerp(.016, .008, i / count), .001]), "FFFFFF", ink=False)
    # Two pairs of small side fins, and the fluke.
    for t, big in ((.46, .24), (.72, .16)):
        p, d, _, _ = at(t)
        for q in (1, -1):
            o = p + Vector((thick(t) * .9 * q, -.02, 0))
            root = [o, o + d * big * .28, o + d * big * .5]
            tip = [o + Vector((big * .95 * q, -big * .42, 0)) + d * big * .55, o + Vector((big * .85 * q, -big * .45, 0)) + d * big * .95, o + Vector((big * .4 * q, -big * .3, 0)) + d * big * 1.1]
            ice.bright(pen, web(root, tip, .18, 3), fin_paint(root))
            ice.bright(pen, vm.tube([root[0], root[0].lerp(tip[0], .5), tip[0] + (tip[0] - root[0]) * .08], .014, 5, [.016, .011, .001]), "FFFFFF")
    end, d = line[-1], fr[-1][1]
    for q in (1, -1):
        r = [end - d * .13, end - d * .07, end - d * .02, end + d * .01]
        t = [end + Vector((.24 * q, .20, 0)) + d * .10, end + Vector((.30 * q, .17, 0)) + d * .25, end + Vector((.24 * q, .10, 0)) + d * .36, end + d * .20]
        ice.bright(s.on("_tail_bits[8]", like=""), web(r, t, .26, 3, .012), fin_paint(r))
        for a, c in list(zip(r, t))[:3]:
            ice.bright(s.on("_tail_bits[8]", like=""), vm.tube([a, a.lerp(c, .5), c + (c - a) * .10], .013, 5, [.018, .011, .001]), "FFFFFF")
    # The team's light: a collar behind the frill, then two bands down the body.
    for t, w in ((.075, .034), (.36, .028), (.60, .024)):
        p, d, _, _ = at(t)
        r = thick(t)
        m = k.place(p, d)
        ring = [m @ Vector((math.cos(a) * r * 1.03, math.sin(a) * r * .99, 0)) for a in [2 * math.pi * i / 24 for i in range(24)]]
        pen.add(k.sweep(ring, d, [(w, -.012), (w * .7, .016), (-w * .7, .016), (-w, -.012)], close=True), "team", flat=True)
        for e in (w + .008, -w - .008):
            pen.add(vm.tube([q + d * e for q in ring] + [ring[0] + d * e], .011, 5), "F4FCFFn")


def sail(co, seat):
    d = min((Vector(co) - p).length for p in ice_curve(seat, 3))
    t = smoothstep(.16, .44, d)
    return tuple(lerp(a, b, t) for a, b in zip(rgb(FIN_LO), rgb(FIN_HI)))


def build(b):
    s = Skin(b, __file__)
    s.design["hide"] = []
    # Only the two orbiting shards stay of the old rock.
    s.body(keep=["shards"])
    the_head(s)
    jaw(s)
    whiskers(s)
    fins(s)
    body(s)
