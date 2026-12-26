"""Deep King (Flagship): Sharkbite, his ride and his crew, all of one blood.

Form 1, Reef Crew: a blue reef shark with black tipped fins and a yellow
kerchief, and two little sharks who swim round him.
Form 2, War Sharks: the same three in bronze, under a war banner.
Form 3, Wreck Crown: older than the ships he sank. Pale, scarred, grown over,
with an old sail for a cloak and four wrecks for a crown.
Jarvis is the same animal every time, on the default rig's own pivots.
"""

import math
import random

import numpy as np
import vm  # first: it loads Blender
import bmesh
from skinkit import Skin, turned
from skins import _bones as o
from skins import _deep_water as w
from skins import _desert as d
from skins import _sea_life as sea
from skins._sea_life import blend, ramp, rgb, smooth
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

BIG = 2.9                                   # Jarvis's head next to his rider's
# back, side, belly, fin tips
HIDE = {1: ("2F6E9E", "6FB0D2", "F4FAFA", "10202E"), 2: ("243C5E", "4C6E94", "D4DEE4", "0E1624"), 3: ("3F6E72", "86B0A8", "F6ECD0", "24464C")}
EYE = {1: "FFD85Ag", 2: "FFB03Ag", 3: "8CFFF0g"}
BRONZE = ("7A4A1E", "C88A38", "F6CE7C")
GUM = "8C3A4A"


def hide(form, size=1.0, mid=.075, seed=0.0):
    """Dark above, white below, with a torn line between."""
    back, side, belly, _ = [rgb(c) for c in HIDE[form]]
    spot = w.mottled(("000000", "FFFFFF"), 9 / size, seed)

    def fn(co):
        n = spot(co)[0] if form == 3 else .5
        y = co[1] / size + .010 * math.sin(co[2] / size * 34)
        c = blend(side, back, smoothstep(mid + .02, mid + .13, y))
        c = blend(belly, c, smoothstep(mid - .022, mid - .006, y))
        return blend(c, belly, .5 * smoothstep(.55, .85, n)) if form == 3 else c
    return fn


def plate_paint(seed=0.0):
    return w.mottled(BRONZE, 9, seed)


def metal(pen, bm, paint, local=None, flat=False):
    if pen.place is not None:
        local = pen.place @ local if local is not None else pen.place
    pen.b.add(bm, "rgb:FFFFFF+metal+ink", pen.w, at=pen.at, local=local, flat=flat, color=paint)


# ------------------------------------------------------------------ the head

def skull(p):
    """The upper head: a blunt wedge with a long nose, cut off along the lip."""
    q = k.mirror(p)
    f = k.ell(q, (0, .085, -.040), (.128, .098, .150))
    f = k.su(f, k.cap(q, (.020, .085, .060), (.010, .108, .245), .092, .042), .06)
    f = k.su(f, k.ell(q, (.058, .110, .075), (.050, .040, .080)), .04)
    f = k.su(f, k.ell(q, (.080, .050, .010), (.050, .046, .120)), .04)
    lip = .026 + .030 * np.clip((q[:, 2] - .02) / .22, 0, 1) ** 1.6
    return k.ss(f, -(lip - q[:, 1]) * -1 * -1, .008)


def head_mesh(fine):
    yaws = [-90, -72, -56, -42, -30, -20, -12, -5, 5, 12, 20, 30, 42, 56, 72, 90, 110, 135, 160, 180, 200, 225, 250]
    pitch = [-60, -34, -22, -14, -7, 0, 8, 17, 28, 42, 62]
    if fine:
        yaws = sorted(yaws + [-64, -49, -36, -25, -16, -8.5, 8.5, 0, 16, 25, 36, 49, 64, 80, 100])
        pitch = [-66, -42, -30, -22, -16, -11, -6, 0, 6, 13, 21, 30, 42, 58, 74]
    bm = k.sculpt(skull, (0, .080, .040), yaws, pitch, .40)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    return bm


def lip(q, t, y=0.0, grow=0.0):
    """Along the mouth, corner to nose tip, on side q."""
    a = math.radians(lerp(100, 4, t))
    return Vector((q * math.sin(a) * (.096 + grow) * (1 - .25 * t * t), .028 + .024 * smoothstep(.45, 1, t) + y, .030 + math.cos(a) * (.150 + grow)))


def jaw(p, form, m, size=1.0, form_seed=0):
    """Local to `_chin`: the lower jaw and its teeth."""
    us = [i / 12 for i in range(13)]
    line = [lip(1, u) for u in us] + [lip(-1, 1 - u) for u in us]
    line = [Vector((v.x * .90, 0, v.z * .97)) for v in line]
    # A scoop: rim, bulge, keel.
    rows = []
    for v in line:
        rows.append([Vector((v.x * a, y, lerp(-.02, v.z, b))) for a, b, y in ((.80, .84, -.004), (1.0, 1.0, .004), (1.04, 1.02, -.018), (.88, .92, -.044), (.40, .50, -.060), (0, .1, -.062))])
    bm = bmesh.new()
    vs = [[bm.verts.new(v) for v in r] for r in rows]
    for a, b in zip(vs, vs[1:]):
        for i in range(5):
            try:
                bm.faces.new((a[i], b[i], b[i + 1], a[i + 1]))
            except ValueError:
                pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    c = rgb(HIDE[form][2])
    dk = rgb(HIDE[form][1])
    p.add(bm, lambda co: blend(c, dk, .7 * smoothstep(-.030, -.004, (m.inverted() @ Vector(co))[1])) if form > 1 else c, m)
    p.add(vm.ellipsoid(.080, .010, .120, 12, 4), GUM, m @ tr(0, -.010, .055))
    spots = []
    for q in (-1, 1):
        for i in range(7):
            v = lip(q, .16 + .13 * i)
            spots.append((m @ Vector((v.x * .86, -.004, v.z * .93)), m.to_3x3() @ Vector((.12 * q, 1, .10)), (.040, .030)[i % 2] * size, .013 * size))
    p.add(*o.teeth(spots, .5, 4))


def face(h, j, form, m, size=1.0, fine=True):
    """The head on pen h and the jaw on pen j. `m` scales it up for Jarvis."""
    back = m.inverted()
    paint = hide(form)
    dark = rgb(GUM)

    def color(co):
        v = back @ Vector(co)
        c = paint(v)
        # Inside of the mouth.
        return blend(c, dark, smoothstep(.034, .022, v.y - .024 * smoothstep(.1, .2, v.z)) * smoothstep(1.0, .86, max(abs(v.x) / .10, (v.z - .03) / .15)))
    h.add(vm.moved(head_mesh(fine), m), color)
    h.add(vm.ellipsoid(.085, .040, .115, 10, 5), "4A1822", m @ tr(0, .010, .030))
    spots = []
    for q in (-1, 1):
        for i in range(8):
            v = lip(q, .10 + .122 * i, .006, -.006)
            spots.append((m @ v, m.to_3x3() @ Vector((.14 * q, -1, .12)), (.034, .046)[i % 2] * size, .015 * size))
    h.add(*o.teeth(spots, .5, 4))
    for q in (-1, 1):
        # A black eye with a ring of light, under a heavy brow.
        hit = k.on_field(skull, (0, .118, .095), 90 * q, 0, 0, .3)
        e = m @ k.place(hit[0], Vector((q, .22, .42)))
        h.add(vm.ellipsoid(.028, .026, .012, 12, 5), "0C1014n", e)
        h.add(vm.ellipsoid(.021, .017, .016, 10, 5), EYE[form], e)
        h.add(vm.ellipsoid(.006, .017, .019, 6, 4), "080A0Cn", e)
        h.add(vm.tube([m @ Vector((q * x, y, z)) for x, y, z in ((.108, .142, .030), (.106, .152, .080), (.088, .140, .130), (.066, .120, .165))], .013 * size, 6, [.006 * size, .015 * size, .014 * size, .004 * size]), HIDE[form][0])
        h.add(vm.ellipsoid(.008, .005, .012, 6, 4), HIDE[form][3] + "n", m @ tr(.030 * q, .112, .262) @ rot(y=30 * q))
        for i in range(3):
            z = -.055 - .030 * i
            hit = k.on_field(skull, (0, .075, z), 90 * q, 0, .001, .3)[0]
            h.add(k.bar(.008, .062 - .006 * i, .007), HIDE[form][3] + "n", m @ k.place(hit, Vector((q, .05, -.15))) @ rot(z=10 * q))
    if form == 3:
        scars = [[(-.02, .20), (.03, .165), (.055, .12)], [(.06, .06), (.085, .02), (.075, -.03)], [(-.05, .10), (-.075, .06), (-.09, .02), (-.08, -.02)]]
        for pts in scars:
            line = [m @ Vector(k.on_field(skull, (x * .5, .08, z), 90 if x > 0 else -90, 60, .001, .4)[0]) for x, z in pts]
            h.add(vm.tube(line, .005 * size, 4, [.002 * size] + [.006 * size] * (len(line) - 2) + [.002 * size]), "E9B9A8n")
        for x, z, r in ((.07, .19, .014), (.05, .215, .010), (-.085, -.05, .017), (-.10, -.02, .012), (.10, -.07, .013)):
            pt, n = k.on_field(skull, (0, .08, z), 90 if x > 0 else -90, 38, 0, .4)[:2]
            bm, c = sea.barnacle(r, 1, 6)
            b_ = m @ k.place(pt, Vector(n) if len(n) == 3 else Vector((x, 1, 0))) @ rot(x=90)
            h.add(bm, c, b_)


def war_helm(h, form, m, size):
    """Bronze over the brow, a comb and a nose guard."""
    grid = []
    for a in range(-70, 71, 14):
        row = []
        for z in (-.135, -.06, .0, .060, .115):
            hit = k.on_field(skull, (0, .070, z), 90, 90 - a, .012 + .004 * (z > .1), .4)[0]
            row.append(Vector(hit))
        grid.append(row)
    for part in k.shell(grid, .012):
        metal(h, vm.moved(part, m), plate_paint(1))
    nose = [Vector(k.on_field(skull, (0, .08, z), 90, 90, .010, .4)[0]) for z in (.10, .15, .20, .245)]
    metal(h, vm.tube([m @ v for v in nose], .018 * size, 6, [.024 * size, .019 * size, .015 * size, .008 * size]), plate_paint(2))
    for i in range(5):
        z = .10 - .055 * i
        v = Vector(k.on_field(skull, (0, .07, z), 90, 90, .010, .4)[0])
        h.add(vm.lathe([(.016, 0), (.012, .02), (0, .050 + .012 * math.sin(i))], 6), "FFF1D2", m @ tr(*v) @ rot(x=-28))
    h.add(vm.tube([m @ g[-1] for g in grid], .010 * size, 6), "team")


# ------------------------------------------------------------------ the wrecks

def wreck(i):
    """One wreck of the crown, standing at the origin, his size: (bm, paint) list."""
    wood = lambda q, ax=2: w.planked(("6A5838", "A88C58", "E8D09A"), 34, q, ax)
    out = []
    if i == 0:     # a prow, climbing
        for q in (-1, 1):
            grid = []
            for t in (0, .25, .5, .75, 1):
                y = lerp(-.02, .170, t)
                grid.append([Vector((q * (.060 * (1 - s ** 2) * (1 - .35 * (1 - v)) + .004), y - .035 * (1 - s) * t, lerp(-.045, .055, s) + .055 * t * s)) for s, v in ((0, 1), (.3, 1), (.6, 1), (.85, 1), (1, 1))])
            for part in k.shell(grid, .010):
                out.append((part, wood(q)))
        out.append((vm.tube([(0, -.02, .055), (0, .08, .080), (0, .185, .118), (0, .215, .112)], .010, 6), "8A7A56"))
        out.append((vm.tube([(0, .135, .03), (0, .205, .155)], .007, 5), "8A7A56"))
        for q in (-1, 1):
            out.append((vm.tube([(q * .058, .135, -.045), (q * .046, .148, .02), (0, .180, .110)], .008, 5), "C08A3Cm"))
            out.append((vm.ellipsoid(.013, .013, .010, 8, 4), "8CFFF0g", tr(q * .048, .075, .000)))
    elif i in (1, 2):   # masts with yards and rags
        q = 1 if i == 1 else -1
        tall = .300 if i == 1 else .235
        lean = Vector((q * .070, tall, -.030))
        out.append((vm.tube([(0, -.03, 0), lean * .5, lean], .012, 6, [.015, .012, .006]), wood(3 + i, 1)))
        out.append((vm.lathe([(.024, 0), (.030, .020), (.026, .020), (.020, .004)], 8), "8A7A56", tr(*(lean * .72))))
        c = lean * .60
        yard = [c + Vector((-.030 * q, .012, -.085)), c, c + Vector((.030 * q, -.012, .085))]
        out.append((vm.tube(yard, .006, 5), wood(5 + i)))
        rows = []
        for a in range(7):
            u = a / 6
            top = yard[0].lerp(yard[2], u)
            rows.append([top + Vector((q * .022 * math.sin(math.pi * t), -t * (.115 if a % 2 else .080), 0)) for t in (0, .5, 1)])
        for part in k.shell(rows, .004):
            out.append((part, "D8CFAE"))
        for z in (-.035, .040):
            out.append((vm.tube([(0, -.02, z), lean * .72], .0028, 4), "4A4434n"))
    else:        # the stern: a transom with lit windows, and broken ribs
        out.append((k.plate([(-.070, -.02), (.070, -.02), (.085, .090), (.060, .135), (.018, .125), (0, .165), (-.030, .120), (-.066, .140), (-.085, .090)], .018, .004), wood(9, 0), tr(0, 0, 0) @ rot(x=-14)))
        for x in (-.045, 0, .045):
            out.append((k.block(.026, .036, .030, .004), "8CFFF0g", tr(x, .062, -.016) @ rot(x=-14)))
        for y in (.030, .096):
            out.append((k.block(.165, .010, .030, .003), "C08A3Cm", tr(0, y, -.012 - .004 * (y > .05)) @ rot(x=-14)))
        for q in (-1, 1):
            for j in range(2):
                out.append((o.along([(q * .02, -.03, .02 + .03 * j), (q * (.095 + .015 * j), .02, .02 + .04 * j), (q * (.115 + .015 * j), .110, .01 + .04 * j), (q * .085, .185 - .05 * j, .02 + .04 * j)], [.010, .011, .008, .003], 5), wood(q + j, 1)))
    return out


def crown(s, big):
    size = 2.6 if big else 1.0
    m = scl(size, size, size)
    ring = s.on("_big_crown" if big else "_crown")
    r = .122
    # A twisted hawser and a gunwale of gold, the ring they all stand in.
    pts = [Vector((math.sin(a) * r, .010 + .008 * math.sin(3 * a), math.cos(a) * r * 1.12 - .02)) * size for a in [2 * math.pi * i / 24 for i in range(25)]]
    ring.add(vm.tube(pts, .016 * size, 6), "E8B840m")
    ring.add(vm.tube([p + Vector((0, -.022 * size, 0)) for p in pts], .012 * size, 6), "C8B07A")
    ring.add(vm.tube([Vector((p.x * 1.07, p.y - .004 * size, p.z * 1.07)) for p in pts], .012 * size, 5), "team")
    names = ("_big_bits", "_crown_bits")[not big]
    for i in range(4):
        pen = s.on("%s[%d]" % (names, i))
        for bm, paint, *local in wreck(i):
            q = m @ local[0] if local else m
            if callable(paint):
                fn = paint
                bm = vm.moved(bm, q)
                pen.add(bm, lambda co, fn=fn: fn(Vector(co) / size))
            else:
                pen.add(bm, paint, q)


# ------------------------------------------------------------------ cloth

def war_flag(s, big):
    """A swallowtail in deep red violet with a gold jaw on it."""
    z = 1.75 if big else 1.0
    name = "_big_banner" if big else "_banner"
    a, b_ = s.b.bone(name), s.b.bone(name + "_end")
    drop = .42 if big else .26

    def rule(co):
        f = smoothstep(-drop * .75, -drop * 1.25, co[1])
        return {q: v for q, v in ((a, 1 - f), (b_, f)) if v > 0}
    p = s.on(name, rule)

    def at(u, t):
        cut = 1 - .22 * (1 - abs(2 * u - 1))
        return Vector(((u - .5) * .42 * (1 - .06 * t), -.015 - .54 * t * cut, -.018 * math.sin(math.pi * 2 * t) - .020 * math.cos(math.pi * 3 * u) * t)) * z
    us, ts = [i / 14 for i in range(15)], [0, .06, .14, .24, .34, .44, .54, .64, .74, .84, .93, 1]
    cloth = lambda u, t: "F0B848" if t < .06 or t > .93 or u < .072 or u > .928 else ("3A2E86" if (t < .14) else "4C3CA8")
    d.sheet(p, at, us, ts, cloth, lining="3A2E86", thick=.006 * z, out=(0, 0, -1))
    # The jaw: two arcs of teeth, on both faces.
    for side in (-1, 1):
        for up in (-1, 1):
            arc = []
            for i in range(9):
                an = math.radians(lerp(-62, 62, i / 8))
                u, t = .5 + math.sin(an) * .30, .42 - up * (.16 * math.cos(an) - .02)
                arc.append(at(u, t) + Vector((0, 0, side * .010 * z + (-.003 * z if side < 0 else 0))))
            p.add(vm.tube(arc, .010 * z, 5), "FFE9B0")
            for i in range(1, 8):
                p.add(vm.slab([(-.017 * z, 0), (.017 * z, 0), (0, .050 * z)], .006 * z, .001, 1), "FFF6DC", tr(*arc[i]) @ rot(z=(180 if up > 0 else 0) - up * (i - 4) * 6), flat=True)
    # Pole, crossbar and rings of team light.
    t = s.on("_body" if big else "torso")
    at_ = Vector((0, 1.30, -.50)) if big else Vector((0, 1.02, -.26))
    foot = Vector((0, .30, -.56)) if big else Vector((0, .30, -.17))
    top = at_ + Vector((0, .10 * z, .0))
    t.add(vm.tube([foot, at_ + Vector((0, 0, .030 * z)), top + Vector((0, 0, .030 * z))], .015 * z, 7), "8A5A2C")
    t.add(vm.tube([at_ + Vector((-.24 * z, 0, 0)), at_ + Vector((.24 * z, 0, 0))], .011 * z, 6), "E8B048m")
    for q in (-1, 1):
        t.add(vm.ellipsoid(.020 * z, .020 * z, .020 * z, 8, 5), "team", tr(*(at_ + Vector((.25 * z * q, 0, 0)))))
    t.add(*o.teeth([(top + Vector((0, 0, .030 * z)), (0, 1, 0), .085 * z, .026 * z)], .5, 6))


def cloak(s):
    """An old mainsail, patched, its hem in rags and hung with nets."""
    a, b_ = s.b.bone("_cape"), s.b.bone("_cape_end")

    def rule(co):
        f = smoothstep(-.38, -.62, co[1])
        return {q: v for q, v in ((a, 1 - f), (b_, f)) if v > 0}
    p = s.on("_cape", rule)

    def at(u, t):
        x = 2 * u - 1
        torn = 1 - .15 * abs(math.sin(u * 17 + .5)) - .05 * abs(math.sin(u * 41))
        wide = lerp(.185, .345, t ** .8)
        return Vector((x * wide, .075 * (1 - x * x) - .055 * abs(x) - 1.02 * t * (torn if t > .7 else 1), .095 * abs(x) ** 2.2 * (1 - .4 * t) - .19 * t + .020 * math.cos(x * 9) * t))
    us, ts = [i / 16 for i in range(17)], [0, .1, .2, .3, .4, .5, .6, .7, .8, .9, 1]
    tone = w.mottled(("8E8468", "CBBF98", "EFE6C6"), 6, 2)

    def color(co):
        c = tone(co)
        c = blend(c, rgb("7A6E50"), .8 * smoothstep(.012, .004, abs((co[1] + .02) % .21 - .10)))
        return blend(c, rgb("3E7A6C"), .85 * smoothstep(-.50, -1.0, co[1] + .08 * math.sin(co[0] * 21)))
    d.sheet(p, at, us, ts, color, lining="6E6A54", thick=.010, out=(0, 0, -1), by_point=True)
    p.add(vm.tube([at(u, .845) + Vector((0, 0, -.012)) for u in us], .010, 5), "team")
    p.add(vm.tube([at(u, .0) for u in us], .018, 6), "C8B07A")
    for u, t in ((.2, .35), (.78, .22), (.66, .62)):
        q = at(u, t)
        bm, c = sea.starfish(.050, ("F2A66A", "D8683A"))
        p.add(bm, c, tr(q.x, q.y, q.z - .018) @ rot(y=180) @ rot(z=40 * u))


# ------------------------------------------------------------------ on foot

RINGS = [(.700, .070, .070), (.668, .125, .098), (.610, .196, .128), (.520, .212, .150), (.420, .200, .148), (.330, .174, .132), (.255, .150, .116)]


def fin(form, rays, curl=(0, 0, 0), thick=.022, nv=6, sub=2):
    back, side, _, tip = HIDE[form]
    stops = (side, side, side, tip, tip) if form == 1 else ((side, back, back, tip) if form == 2 else (side, side, back, tip))
    return sea.fin(rays, stops, curl, nv, .05, .002, 0, thick, None, sub)


def dorsal(root_y, root_z, tall, long, form, torn=False):
    """Rays of a shark's back fin, swept, in the YZ plane."""
    n = 5
    rays = []
    for i in range(n):
        u = i / (n - 1)
        a = Vector((0, root_y - .25 * long * u * 0, root_z - long * u))
        b = Vector((0, root_y + tall * (1 - .80 * u ** 1.3) * (1 if not (torn and i == 2) else .72), root_z - long * (.72 + .52 * u)))
        rays.append((a, b))
    return rays


def trunk(s, form):
    t = s.on("torso")
    B = k.Skin(RINGS)
    base = hide(form, 1.0, .0, 3)
    back, side, belly = [rgb(c) for c in HIDE[form][:3]]
    nz = w.mottled(("000000", "FFFFFF"), 9, 4)

    def color(co):
        f = smoothstep(.030, .062, co[2] + .10 * abs(co[0]) * 0 - .35 * max(0, abs(co[0]) - .10) + .008 * math.sin(co[1] * 40))
        c = blend(blend(side, back, smoothstep(.03, -.08, co[2])), belly, f)
        return blend(c, belly, .5 * smoothstep(.55, .85, nz(co)[0])) if form == 3 else c
    t.add(B.mesh(28, .2), color)
    # Gills on the flanks, three to a side.
    for q in (-1, 1):
        for i in range(3):
            p, n = B.around((66 + 13 * i) * q, .545, .002)
            t.add(k.bar(.010, .105 - .014 * i, .010), HIDE[form][3] + "n", k.place(p, n) @ rot(z=8 * q))
    # Back fin, on every form.
    t.add(*fin(form, [(Vector((0, .640 - .30 * i / 4, -.100 - .030 * math.sin(math.pi * i / 4))), Vector((0, .800 - .30 * (i / 4) ** 1.2, -.300 - .050 * math.sin(math.pi * i / 4)))) for i in range(5)] if form != 2 else [(Vector((0, .640 - .24 * i / 4, -.100 - .030 * math.sin(math.pi * i / 4))), Vector((0, .700 - .24 * i / 4, -.215))) for i in range(5)], thick=.030))
    s.band("torso", (0, .245, .004), .152, (1, .80), thick=.017)
    if form == 1:
        sash(s, t, B)
    elif form == 2:
        for q in (-1, 1):
            for i, (y0, y1) in enumerate(((.600, .480), (.488, .385), (.392, .300))):
                rows = [[B.around(a * q, y + .012 * math.sin(math.radians(a) * 2), .020 + .004 * i)[0] for a in range(4, 95, 13)] for y in (y0, (y0 + y1) / 2, y1)]
                for part in k.shell(rows, .012):
                    metal(t, part, plate_paint(i + q))
        # A jaw of real teeth round the collar.
        spots = []
        for i in range(11):
            p, n = B.around(-75 + 15 * i, .612, .030)
            spots.append((p, (n.x * .3, -1, .1), .070 - .004 * abs(i - 5), .018))
        t.add(*o.teeth(spots, .5, 5))
        t.add(k.sweep([B.around(a, .618, .030)[0] for a in range(0, 360, 15)], (0, 1, 0), k.ring_pts(.014, .014, 6), close=True), "E8B048m")
        war_flag(s, False)
    else:
        # Anchor chain across the chest, barnacles, old harpoon ends.
        loop = [B.around(a, y, .024)[0] for a, y in ((-140, .62), (-60, .60), (-25, .50), (10, .40), (50, .31), (110, .30), (170, .42), (-160, .55), (-140, .62))]
        t.add(o.chain(loop, .056, .034, .0105, 5, 7, 3, lambda p: Vector((p.x, 0, p.z))), "C8A860m")
        for a, y, r in ((35, .56, .024), (47, .53, .016), (28, .59, .015), (-72, .40, .024), (-60, .37, .016), (-84, .44, .014), (75, .47, .018)):
            p, n = B.around(a, y, 0)
            bm, c = sea.barnacle(r, 1, 7)
            t.add(bm, c, k.place(p, n) @ rot(x=90))
        cloak(s)
        p, n = B.around(-18, .47, .030)
        t.add(vm.torus(.040, .010, 14, 5), "E8B840m", k.place(p, n) @ rot(x=90))
        t.add(vm.ellipsoid(.030, .030, .016, 10, 5), "8CFFF0g", k.place(p, n))


def sash(s, t, B):
    """A yellow kerchief and a rope belt with a spyglass in it."""
    pts = [B.around(a, .640 - .050 * max(0, math.cos(math.radians(a))), .016)[0] for a in range(0, 360, 15)]
    t.add(k.sweep(pts, (0, 1, 0), k.ring_pts(.020, .030, 6), close=True), "FFC23A")
    p, n = B.around(0, .575, .030)
    for q in (-1, 1):
        t.add(vm.slab([(-.018, .01), (.018, .01), (.034 * q + .018, -.105), (.034 * q - .022, -.090)], .014, .004, 1), "FFC23A" if q > 0 else "F2A422", k.place(p, n) @ tr(0, 0, .010 * q), flat=True)
    t.add(vm.ellipsoid(.026, .024, .020, 8, 5), "FFD25C", k.place(p, n))
    for y in (.285, .310):
        t.add(k.sweep([B.around(a, y, .012)[0] for a in range(0, 360, 15)], (0, 1, 0), k.ring_pts(.013, .013, 5), close=True), "E0C48A")
    p, n = B.around(58, .29, .035)
    m = k.place(p, n) @ rot(z=24)
    t.add(vm.lathe([(.022, -.11), (.022, -.02), (.018, -.02), (.018, .07), (.023, .07), (.023, .09)], 10), "C88A38m", m)
    # A string of shells.
    for i in range(7):
        p, n = B.around(-42 + 14 * i, .545 - .035 * math.cos(math.radians(-42 + 14 * i) * 2), .014)
        bm, c = sea.scallop(.030 if i != 3 else .044, 5, 70, .3, ("F79A7A", "FFF1E2"), 3, .008)
        t.add(bm, c, k.place(p, n) @ rot(z=180))


def tail(s, form):
    way = smooth([Vector(p) for p in ((0, .010, -.060), (0, -.050, -.210), (0, -.110, -.380), (0, -.060, -.560), (0, .010, -.660))], 3)
    # Points of `_tail_a` and `_tail_b` are both given in the hips' space.
    a, b_ = s.b.bone("_tail_a"), s.b.bone("_tail_b")

    def rule(co):
        f = smoothstep(-.33, -.47, co[2])
        return {q: v for q, v in ((a, 1 - f), (b_, f)) if v > 0}
    p = s.on("_tail_a", rule, like="hips")
    n = len(way)
    back, side, belly = [rgb(c) for c in HIDE[form][:3]]
    bm = vm.tube(way, .08, 12, [lerp(.092, .024, (i / (n - 1)) ** .8) for i in range(n)])

    def color(co):
        i = min(range(n), key=lambda j: (way[j] - Vector(co)).length)
        up = (co[1] - way[i].y) / .06
        return blend(blend(belly, side, smoothstep(-.55, -.15, up)), back, smoothstep(.2, .9, up))
    p.add(bm, color)
    e = way[-1]
    rays = [(e + Vector((0, .02 - .015 * i, .03 - .02 * i)), e + Vector((0, .270 - .085 * i, -.170 - .010 * i + .04 * (i == 3)))) for i in range(4)] + \
           [(e + Vector((0, -.03 - .005 * i, -.03 + .02 * i)), e + Vector((0, -.060 - .050 * i, -.120 + .005 * i))) for i in range(3)]
    p.add(*fin(form, rays, thick=.024))
    dr = (way[5] - way[3]).normalized()
    p.add(vm.torus(lerp(.092, .024, (4 / (n - 1)) ** .8) + .004, .013, 14, 5), "team", tr(*way[4]) @ dr.to_track_quat("Y", "X").to_matrix().to_4x4())
    if form == 2:
        for i in (3, 5, 7):
            dr = (way[i + 1] - way[i - 1]).normalized()
            r = lerp(.092, .024, (i / (n - 1)) ** .8)
            metal(p, vm.lathe([(r + .004, -.028), (r + .016, -.020), (r + .012, .028)], 12), plate_paint(i), tr(*way[i]) @ dr.to_track_quat("Y", "X").to_matrix().to_4x4())
            p.add(vm.lathe([(.016, 0), (0, .055)], 6), "FFF1D2", tr(*(way[i] + Vector((0, r + .008, 0)))) @ rot(x=-20))
    if form == 3:
        for i in (2, 4, 6):
            bm, c = sea.barnacle(.020, 1, 6)
            p.add(bm, c, tr(.03, way[i].y + lerp(.080, .02, i / n), way[i].z) @ rot(z=-22))


def limbs(s, form):
    for q, a in ((1, "arm_l"), (-1, "arm_r")):
        p = s.on(a)
        m = tr(.028 * q, .020, 0) @ rot(z=-20 * q)
        if form == 2:
            for i in range(3):
                metal(p, vm.ellipsoid(.112 - .012 * i, .062, .125 - .014 * i, 14, 6), plate_paint(i + q), m @ tr(.026 * i * q, -.050 * i, 0))
            for i in range(3):
                p.add(vm.lathe([(.020, 0), (.014, .03), (0, .085)], 6), "FFF1D2", m @ tr((.02 + .03 * i) * q, .050 - .022 * i, .0) @ rot(z=-(10 + 28 * i) * q))
            p.add(vm.moved(vm.torus(.108, .009, 18, 5), scl(1, 1, 1.12)), "team", m @ tr(0, -.010, 0))
        else:
            c = hide(form, 1.0, -.02, q)
            p.add(vm.ellipsoid(.092, .078, .100, 14, 7), c, m)
        # A fin off the forearm, black at the end.
        rays = [(Vector((.040 * q, -.255 - .045 * i, -.030)), Vector(((.075 + .01 * i) * q, -.205 - .062 * i, -.175 + .012 * i))) for i in range(4)]
        p.add(*fin(form, rays, thick=.018, nv=5))
        if form != 2:
            p.add(vm.moved(vm.torus(.070, .012, 14, 5), scl(1, 1.3, 1)), "team", tr(.006 * q, -.085, 0))
        if form == 1 and q > 0:
            p.add(vm.moved(vm.torus(.066, .016, 14, 5), scl(1, 1.4, 1)), "FFC23A", tr(.01, -.150, 0))
        if form == 3:
            for i, (x, y, z) in enumerate(((.05, .07, .05), (.07, .055, .0), (.03, .085, -.02))):
                bm, c = sea.barnacle((.024, .017, .014)[i], 1, 6)
                p.add(bm, c, tr(x * q + .02 * q, y, z) @ rot(z=-30 * q))
    s.light("torso", (0, .345, -.170), .13)


# ------------------------------------------------------------------ the crew

def crew(s, form):
    """Two small sharks, nose along +Z, dressed like him."""
    for i in range(2):
        p = s.on("_crew[%d]" % i)
        t = s.on("_crew_tails[%d]" % i)
        z = 1.0 if i == 0 else .86
        prof = [(0, .185), (.022, .165), (.044, .115), (.056, .050), (.052, -.020), (.034, -.090), (.018, -.140)]
        m = scl(z, z, z)
        body = vm.moved(vm.lathe(prof[::-1], 12), m @ scl(.92, 1, 1) @ rot(x=90))
        p.add(body, hide(form, .40, -.02, i))
        paint = fin(form, dorsal(.045, .030, .075, .055, form), thick=.012, nv=4)
        p.add(paint[0], paint[1], m)
        for q in (-1, 1):
            bm, c = fin(form, [(Vector((.040 * q, -.012, .055 - .022 * j)), Vector(((.125 - .022 * j) * q, -.045, .000 - .028 * j))) for j in range(3)], thick=.012, nv=4)
            p.add(bm, c, m)
            p.add(vm.ellipsoid(.010, .010, .010, 7, 4), EYE[form], m @ tr(.038 * q, .020, .112))
        # A grin.
        p.add(*o.teeth([(m @ Vector((math.sin(a) * .040, -.012, .115 + math.cos(a) * .038)), (0, -1, 0), .016 * z, .008 * z) for a in [math.radians(-70 + 28 * j) for j in range(6)]], .5, 4))
        rays = [(Vector((0, .008 - .005 * j, 0)), Vector((0, .085 - .040 * j, -.085 + .018 * (j == 2)))) for j in range(3)] + [(Vector((0, -.006, .004)), Vector((0, -.050, -.065)))]
        bm, c = fin(form, rays, thick=.012, nv=4)
        t.add(bm, c, m)
        if form == 1:
            # Kerchiefs in the team's light.
            p.add(vm.moved(vm.torus(.054, .009, 14, 5), rot(x=90)), "team", m @ tr(0, 0, .060))
            p.add(vm.slab([(-.03, 0), (.03, 0), (0, -.050)], .010, .003, 1), "FFC23A", m @ tr(0, -.050, .062) @ rot(x=30), flat=True)
        elif form == 2:
            for j, (r, zz) in enumerate(((.060, .070), (.062, .020), (.052, -.035))):
                metal(p, vm.lathe([(r - .002, -.022), (r + .004, -.016), (r, .024)], 12), plate_paint(j + i), m @ tr(0, 0, zz) @ rot(x=90))
            metal(p, vm.lathe([(.050, 0), (.042, .035), (.014, .075), (0, .100)], 10), plate_paint(7), m @ tr(0, .006, .100) @ rot(x=78))
            p.add(vm.moved(vm.torus(.066, .006, 14, 5), rot(x=90)), "team", m @ tr(0, 0, .046))
        else:
            for j, (a, zz) in enumerate(((40, .06), (-30, .02), (10, -.04))):
                bm, c = sea.barnacle((.016, .013, .011)[j], 1, 6)
                r = .054 if zz > 0 else .046
                p.add(bm, c, m @ tr(math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * r, zz) @ rot(z=-a))
            p.add(vm.moved(vm.torus(.056, .008, 14, 5), rot(x=90)), "E8B840m", m @ tr(0, 0, .072))
            p.add(vm.moved(vm.torus(.058, .005, 14, 5), rot(x=90)), "team", m @ tr(0, 0, .052))
            p.add(vm.tube([m @ Vector((0, .04, .0)), m @ Vector((.012, .115, -.015))], .006, 5), "8A7A56")


# ---------------------------------------------------------------- Jarvis

def jarvis(s, form):
    b = s.on("_body")
    m = tr(0, -.200, 1.080) @ scl(BIG, BIG, BIG)
    j = s.on("_jaw", like="_body")
    face(b, j, form, m, BIG, fine=False)
    jaw(j, form, m @ rot(x=9), BIG)
    # The trunk, from behind the skull to the root of the tail.
    prof = [(.300, 1.02), (.420, .80), (.500, .50), (.515, .15), (.480, -.25), (.400, -.65), (.285, -1.05), (.170, -1.42)]
    back, side, belly = [rgb(c) for c in HIDE[form][:3]]
    nz = w.mottled(("000000", "FFFFFF"), 3.2, 4)

    def color(co):
        y = co[1] + .03 * math.sin(co[2] * 9)
        c = blend(blend(belly, side, smoothstep(-.10, -.02, y)), back, smoothstep(.10, .34, y))
        return blend(c, belly, .5 * smoothstep(.55, .85, nz(co)[0])) if form == 3 else c
    body = vm.moved(vm.lathe(prof[::-1], 24), tr(0, 0, 0) @ scl(1, .82, 1) @ rot(x=90))
    b.add(body, color)
    for q in (-1, 1):
        for i in range(4):
            z = .66 - .085 * i
            b.add(k.bar(.020, .26 - .02 * i, .016), HIDE[form][3] + "n", k.place(Vector((q * (.462 + .012 * i), .045, z)), Vector((q, .10, .30 - .06 * i))) @ rot(z=8 * q))
        # Rails of team light down both sides.
        b.add(vm.tube([(.510 * q, -.030, .40), (.532 * q, -.030, .15), (.500 * q, -.030, -.25), (.420 * q, -.028, -.65)], .024, 6), "team")
        # Thrusters.
        pod = tr(.43 * q, -.240, -.62) @ rot(x=-90)
        shape = [(.050, -.24), (.095, -.20), (.110, .08), (.085, .16), (.125, .28), (.100, .28), (.060, .18)]
        if form == 1:
            b.add(turned(shape, 12), w.planked(("6A4424", "A8743E", "D8A868"), 16, q, 1), pod)
            for y in (-.15, .02):
                b.add(vm.torus(.108, .012, 14, 5), "C88A38m", pod @ tr(0, y, 0))
        else:
            metal(b, turned(shape, 12), plate_paint(q) if form == 2 else w.mottled(("4A5A50", "7E8A70", "C09A5A"), 8, q), pod)
        b.add(vm.lathe([(.075, .215), (0, .215)], 10), EYE[form], pod)
        # Planks where he stands.
        foot = (.44, .345, .05) if q > 0 else (-.44, .335, -.35)
        for i in range(3):
            b.add(k.block(.078, .035, .34, .006), w.planked(("5A4024", "9A7040", "C8A068") if form < 3 else ("4C4638", "86785A", "C8B88C"), 16, i + q), tr(foot[0] + (i - 1) * .084, foot[1], foot[2]), flat=True)
        b.add(k.block(.24, .060, .040, .006), "8A6A3Cm", tr(foot[0] * .82, foot[1] - .040, foot[2]), flat=True)
        pec = s.on("_pec_l" if q > 0 else "_pec_r")
        rays = [(Vector((0, 0, .16 - .085 * i)), Vector(((.66 - .10 * i) * q, -.215 + .015 * i, -.16 - .115 * i))) for i in range(5)]
        bm, c = fin(form, rays, thick=.055, nv=6)
        pec.add(bm, c)
        if form == 2:
            metal(pec, vm.ellipsoid(.150, .065, .190, 12, 6), plate_paint(5 + q), tr(.070 * q, .0, -.02) @ rot(z=-14 * q))
    # Back fin, with the piece out of it that is on the javelin.
    b.add(*fin(form, [(Vector((0, .36 - .02 * i, .32 - .16 * i)), Vector((0, (1.0, .98, .70, .72, .52)[i], -.02 - .15 * i))) for i in range(5)], thick=.070, nv=7))
    # A torn end off the fin, and the "on loan" tag.
    s.on("_line").add(vm.tube([(0, 0, 0), (0, -.10, -.10), (.02, -.24, -.17), (.02, -.40, -.19)], .014, 5), "E0C48A")
    s.on("_loan_tag").add(k.plate([(-.06, -.21), (.06, -.21), (.06, -.04), (.03, 0), (-.03, 0), (-.06, -.04)], .012, .003), "E8D8A8", rot(y=80), flat=True)
    # Tail and its crescent.
    t = s.on("_tail")
    tb = vm.moved(vm.lathe([(.040, -.90), (.062, -.70), (.105, -.40), (.150, -.10), (.178, .10)], 14), scl(1, .95, 1) @ rot(x=90))

    def tcolor(co):
        up = co[1] / .12
        return blend(blend(belly, side, smoothstep(-.6, -.2, up)), back, smoothstep(.2, .9, up))
    t.add(tb, tcolor)
    rays = [(Vector((0, .05 - .03 * i, .08 - .05 * i)), Vector((0, .82 - .25 * i, -.46 - .02 * i + .15 * (i == 3)))) for i in range(4)] + [(Vector((0, -.04 - .01 * i, -.02 + .05 * i)), Vector((0, -.18 - .16 * i, -.30 - .01 * i))) for i in range(3)]
    s.on("_tail_fin").add(*fin(form, rays, thick=.060, nv=6))
    if form == 1:
        # The same yellow kerchief, a size up.
        ring = [Vector((math.sin(a) * .500, math.cos(a) * .410, .60 + .05 * math.cos(a))) for a in [2 * math.pi * i / 24 for i in range(25)]]
        b.add(vm.tube(ring, .045, 7), "FFC23A")
        for q in (-1, 1):
            b.add(vm.slab([(-.05, 0), (.05, 0), (.10 * q + .05, -.26), (.10 * q - .06, -.22)], .035, .008, 1), "FFC23A" if q > 0 else "F2A422", tr(0, -.42, .64 + .03 * q) @ rot(x=-20), flat=True)
    elif form == 2:
        war_helm(b, form, m, BIG)
        for i, (z, r) in enumerate(((.52, .530), (.18, .545), (-.18, .520), (-.52, .460), (-.86, .370))):
            grid = []
            for a in range(-100, 101, 20):
                if abs(a) < 12:
                    lift = .030
                else:
                    lift = .014
                sn, cs = math.sin(math.radians(a)), math.cos(math.radians(a))
                grid.append([Vector((sn * (r * f + lift), cs * (r * f * .82 + lift), z + dz)) for dz, f in ((.13, 1.0), (0, 1.025), (-.13, .985))])
            for part in k.shell(grid, .026):
                metal(b, part, plate_paint(i))
            for q in (-1, 1):
                b.add(vm.lathe([(.034, 0), (.024, .05), (0, .13)], 6), "FFF1D2", tr(q * r * .72, r * .62, z - .05) @ rot(z=-46 * q, x=-20))
        war_flag(s, True)
    else:
        crown(s, True)
        rnd = random.Random(5)
        for i in range(16):
            a, z = math.radians(rnd.uniform(-85, 85)), rnd.uniform(-1.0, .75)
            r = float(np.interp(z, [p[1] for p in prof[::-1]], [p[0] for p in prof[::-1]]))
            bm, c = sea.barnacle(rnd.uniform(.032, .060), 1, 6)
            b.add(bm, c, tr(math.sin(a) * r, math.cos(a) * r * .82, z) @ rot(z=-math.degrees(a)))
        # Harpoons nobody came back for, and the chain of a ship he kept.
        for x, z, a in ((.22, -.55, 24), (-.26, .10, -30), (-.12, -.90, -10)):
            b.add(vm.tube([(x * .8, .22, z), (x * 1.5, .62, z - .16)], .015, 5), "8A7A56")
            b.add(vm.torus(.030, .010, 8, 4), "C08A3Cm", tr(x * 1.5, .62, z - .16) @ rot(x=60))
        loop = [Vector((math.sin(a) * .515, math.cos(a) * .425, .30 - .30 * math.cos(a) + .16 * math.sin(a))) for a in [2 * math.pi * i / 12 for i in range(13)]]
        b.add(o.chain(loop, .110, .062, .021, 3, 7, 3, lambda p: Vector((p.x, p.y, 0))), "C8A860m")


def javelins(s, form):
    """A reef harpoon, a bronze war lance, then the sharp end of a flagship."""
    for node in ("_javelin", "_sling"):
        j = s.on(node)
        shaft = {1: "9A6A38", 2: "5A2E6A", 3: "8A7A56"}[form]
        j.add(vm.lathe([(.004, -.640), (.022, -.585), (.019, -.56), (.020, 0), (.018, 1.22), (0, 1.23)], 8), shaft)
        j.add(vm.torus(.026, .012, 10, 5), "team", tr(0, 1.08, 0))
        j.add(vm.torus(.026, .010, 10, 5), "team", tr(0, -.42, 0))
        for y in (-.10, .13) if form == 1 else ():
            j.add(vm.lathe([(.026, y - .04), (.028, y), (.026, y + .04)], 8), "E0C48A")
        tooth = lambda co: blend(rgb("C8A878"), rgb("FFFDF2"), smoothstep(1.24, 1.42, co[1]))
        if form == 1:
            j.add(k.plate([(-.055, 0), (.055, 0), (.070, .070), (.052, .190), (0, .420), (-.052, .190), (-.070, .070)], .034, .013), tooth, tr(0, 1.215, 0) @ rot(y=90), flat=True)
            j.add(vm.tube([(math.cos(a) * .030, 1.12 + a * .013, math.sin(a) * .030) for a in [i * .9 for i in range(12)]], .009, 4), "E0C48A")
            bm, c = sea.scallop(.050, 6, 74, .3, ("F79A7A", "FFF1E2"), 4, .010)
            j.add(bm, c, tr(.024, 1.20, 0) @ rot(y=90) @ rot(z=180))
        elif form == 2:
            metal(j, k.plate([(-.075, .02), (-.03, -.02), (.03, -.02), (.075, .02), (.050, .080), (.060, .200), (0, .440), (-.060, .200), (-.050, .080)], .036, .014), plate_paint(3), tr(0, 1.215, 0) @ rot(y=90), flat=True)
            for q in (-1, 1):
                j.add(vm.tube([(0, 1.20, .03 * q), (0, 1.23, .105 * q), (0, 1.33, .118 * q), (0, 1.40, .100 * q)], .012, 5, [.014, .015, .011, .002]), "FFF1D2")
            j.add(vm.lathe([(.024, 1.12), (.032, 1.15), (.032, 1.19), (.024, 1.21)], 10), "E8B048m")
        else:
            j.add(k.plate([(-.040, 0), (.040, 0), (.050, .120), (.036, .260), (0, .440), (-.036, .260), (-.050, .120)], .040, .014), tooth, tr(0, 1.215, 0) @ rot(y=90), flat=True)
            for q in (-1, 1):
                j.add(vm.tube([(0, 1.17, 0), (0, 1.13, .075 * q), (0, 1.17, .130 * q), (0, 1.26, .145 * q)], .014, 6, [.016, .017, .014, .003]), "6E8C84m")
            j.add(vm.torus(.034, .011, 10, 5), "8CFFF0g", tr(0, 1.20, 0))
            j.add(o.chain([(.026, 1.08, 0), (.034, .98, .02), (.030, .88, 0), (.026, .80, .01)], .040, .024, .008, 3, 6, 3), "C8A860m")


def build(b, form):
    s = Skin(b, __file__, form)
    s.body(drop=["head", "forearm_fin", "belt"] + list(range(22, 53)) + list(range(53, 69)) + [125, 126, 127, 128, 129, 130, 131, 162, 163, 164, 165, 166, 167])
    m = scl(.94, .94, .94)
    h, chin = s.on("head"), s.on("_chin", like="head")
    face(h, chin, form, m, .94)
    jaw(chin, form, m, .94)
    if form == 1:
        # His kerchief, tied at the back.
        rows = []
        for a in range(-90, 91, 15):
            rows.append([m @ Vector(k.on_field(skull, (0, .075, z), 90, 90 - a, .010, .4)[0]) for z in (-.140, -.090, -.035, .015)])
        for part in k.shell(rows, .010):
            h.add(part, lambda co: rgb("FFF6D8" if (int((co[2] + 1) * 45) + int((math.atan2(co[0], co[1] - .07) + 9) * 3.2)) % 3 == 0 else "FFC23A"))
        for q in (-1, 1):
            h.add(vm.slab([(-.016, 0), (.016, 0), (.050 * q + .016, -.13), (.050 * q - .020, -.11)], .010, .003, 1), "FFC23A", tr(.012 * q, .070, -.180) @ rot(x=14), flat=True)
    elif form == 2:
        war_helm(h, form, m, .94)
    else:
        crown(s, False)
    # The small fin between his ears that is not there on Jarvis.
    if form == 1:
        h.add(*fin(form, [(Vector((0, .165 - .012 * i, .02 - .035 * i)), Vector((0, .275 - .035 * i, -.085 - .020 * i))) for i in range(4)], thick=.020, nv=5))
    trunk(s, form)
    tail(s, form)
    limbs(s, form)
    crew(s, form)
    jarvis(s, form)
    javelins(s, form)
    d.slim(b, 26500)
