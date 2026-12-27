"""Falling Star (Flagship): Drogue, a drop pod that comes down as something else.

Burnt Pod: he wears the pod. A cream capsule nose over the sealed helmet, a
round window on his chest, and the two halves of the shell at his back, tiled,
burnt black from the bottom up. Black Wings: the halves have opened (_wing_l,
_tip_l and the right ones) into wings of black pod plates with hot edges.
Meteor Knight: a great helm, a breastplate cracked by the landing, wings of
volcanic glass that glow at the points, plates trailing behind his hips and a
crown of embers (_crown). The heat shield and the chute pack are gone.
"""

import math
import random

import vm
from skinkit import Skin, turned
from skins import _burning as f
from skins import _court as court
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import drogue as dg
from voyagers import o6kit as k

HOT, FIRE, EMBER = "FFE2A0g", "FF9A2Eg", "FF7A1Eg"
CREAM, CHAR, COAL = "F2DDB0", "2A2422", "16141A"
GOLD, STEEL = "D9A441", "B9BEC8"
BODY = dg.BODY


def build(b, form):
    s = Skin(b, __file__, form)
    s.swap = lambda c: c  # repaint() below does it all
    tables = [
        {"hull": "8A3F1C", "4C4A4F": CREAM, "74717A": "F4DFB4", "B79B68": "4A3A30", "C2C6CC": "C9CDD4m", "6B6F78": "6E7078m", "1D1D22": "231E1E", "B4532E": "E0661E",
         "E6DFCD": "F6EFDC", "6E4A30": "5A3520", "CF9A35": "F0A82E", "5C7F80": "3E5668", "6B5442": "3A2A24", "F07A2C": "F0A82E", "F3D9B8": "FFF0D0"},
        {"hull": "1C1A24", "4C4A4F": "2A2834", "74717A": "3A3746", "B79B68": "121016", "C2C6CC": "8C90A0m", "6B6F78": "4A4C5Am", "1D1D22": "0C0B10", "B4532E": "B8481A",
         "E6DFCD": "6A6478", "6E4A30": "1A1418", "CF9A35": "D06A1E", "5C7F80": "2E2C3C", "6B5442": "17141C", "F07A2C": "E87A1E", "F3D9B8": "FFC890"},
        {"hull": "120F18", "4C4A4F": "2C2434", "74717A": "3E3148", "B79B68": "B07E2Em", "C2C6CC": "E8B850m", "6B6F78": "B8862Em", "1D1D22": "0D0A10", "B4532E": "FF8A24",
         "E6DFCD": "E0A840", "6E4A30": "241A20", "CF9A35": "F0B848", "5C7F80": "3A2A44", "6B5442": "2A2028", "F07A2C": "FFA030", "F3D9B8": "FFE0A8"}]
    gone = ["shield", "chute", "canopy", "canisters", "@_canisters[0]", "@_canisters[1]", 35, 36, 233, 234, 235, 260, 261, 262, 205, 206, 207, 306, 307, 308]
    if form == 1:
        gone += [3, 4, 7, 8, 11, 32, 33, 34, 26, 27, 30, 31, 304, 305, 303] + list(range(222, 227))
    if form > 1:
        gone += ["sash", "strap", "buckle"] + list(range(222, 227)) + list(range(241, 252)) + [303, 304, 305, 300, 301, 194, 195, 196]
    if form == 3:
        gone += ["helmet"] + [3, 4, 5, 6, 7, 8, 9, 10, 11, 32, 33, 34, 228, 229, 230, 231, 232, 255, 256, 257, 258, 259, 179, 180, 204, 208, 177, 202] + list(range(268, 289))
    s.body(drop=gone, change=f.repaint(tables[form - 1]))
    (pod, black_wings, knight)[form - 1](s)


# ------------------------------------------------------------------ 1: the pod

def nose(s):
    """The capsule's nose, worn over the helmet like a hood."""
    h = s.on("head")
    prof = [(.196, .070), (.200, .098), (.186, .150), (.150, .215), (.100, .268), (.074, .284)]

    def soot(co):
        a = math.atan2(co[0], co[2])
        w = smoothstep(.16, .05, co[1] + .030 * math.sin(a * 5) + .018 * math.sin(a * 11 + 1))
        return f.mix(CREAM, CHAR, w * .9)
    h.add(turned(prof, 26), soot, tr(0, 0, -.012))
    h.add(vm.torus(.198, .011, 28, 6), "E0661E", tr(0, .076, -.012))
    for i in range(8):
        a = math.radians(45 * i + 22)
        seam = [Vector((math.sin(a) * (r + .002), y, math.cos(a) * (r + .002) - .012)) for r, y in prof[1:5]]
        h.add(vm.tube(seam, .0045, 4), "6A5C50n")
        h.add(vm.ellipsoid(.010, .010, .008, 6, 4), STEEL + "m", tr(math.sin(a + .39) * .197, .112, math.cos(a + .39) * .197 - .012))
    # The docking ring, and the stub of a parachute line.
    h.add(turned([(.062, .270), (.078, .278), (.078, .304), (.060, .310), (.052, .292)], 18), STEEL + "m", tr(0, 0, -.012))
    h.add(turned([(.0, .296), (.050, .296)], 14), CHAR, tr(0, 0, -.012))
    h.add(vm.torus(.030, .008, 14, 5), "E0661E", tr(0, .322, -.012) @ rot(x=90))
    # A stripe, and the pod's number in dots.
    for i in range(3):
        h.add(vm.ellipsoid(.012, .012, .006, 8, 4), "2A3A50n", k.place((.034 * (i - 1), .172, .164 - .012), (0, .45, 1)))


def window(s):
    """A thick round window on the chest: he is the one passenger."""
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .14))
    plate = f.tube_of([(.700, .150, .118), (.62, .212, .152), (.50, .216, .156), (.36, .190, .142), (.255, .172, .130)], -78, 78, 2.5)
    out = court.sheet([[plate(i / 12, j / 6) for j in range(7)] for i in range(13)], .016)
    t.add(out, f.ramp([(.25, CHAR), (.38, "8A6E54"), (.52, CREAM), (.7, "F4EBD6")]))
    for d in (-1, 1):
        for y in (.62, .50, .38):
            q = plate(.5 + .36 * d, (.70 - y) / .445)
            t.add(vm.ellipsoid(.011, .011, .008, 6, 4), STEEL + "m", k.place(q, (q.x, 0, q.z)))
    m = tr(0, .500, .160)
    t.add(vm.torus(.098, .021, 28, 8), STEEL + "m", m @ rot(x=90))
    t.add(f.disc(.090, .014, 24), "3A1C12", m)
    t.add(f.disc(.080, .012, 24), "FFB04Ag", m @ tr(0, 0, .006))
    t.add(vm.moved(turned([(.084, .0), (.070, .018), (.040, .028), (0, .031)], 22), rot(x=90)), "FFE8C0c", m @ tr(0, 0, .008))
    for i in range(8):
        a = math.radians(45 * i)
        t.add(vm.ellipsoid(.009, .009, .007, 6, 4), "8A8E98m", m @ tr(math.cos(a) * .100, math.sin(a) * .100, .019))
    # The crack across it, and the hazard-orange handle under it.
    t.add(f.crack([(-.066, .036, .040), (-.022, .010, .046), (.004, .020, .047), (.030, -.026, .044), (.058, -.040, .038)], .010), "FFF4D8g", m)
    t.add(k.block(.120, .026, .022, .006), "E0661E", tr(0, .330, .152), flat=True)


def shell_at(side, grow=0.0):
    """One half of the pod's shell, in torso space: u from the front edge to
    the back seam, v from the top to the heat shield."""
    rings = [(.94, .13, .12), (.90, .22, .19), (.82, .295, .25), (.66, .345, .295), (.40, .372, .318), (.10, .380, .325), (-.16, .372, .318), (-.27, .350, .300)]
    rings = [(y, rx + grow, rz + grow, 0, -.055) for y, rx, rz in rings]
    return f.tube_of(rings, 82 * side, 174 * side)


def shell(s, side):
    wing = "_wing_l" if side > 0 else "_wing_r"
    p = s.on(wing, like="torso")
    at = shell_at(side)
    out = lambda u, v: Vector((at(u, v).x, .5 * smoothstep(.12, 0, v), at(u, v).z + .055))
    grid = [[at(i / 10, j / 12) for j in range(13)] for i in range(11)]
    # Inside: a padded couch. Under the tiles: the hot skin of the pod.
    p.add(court.sheet(grid, .012), f.ramp([(-.3, "FF8A24"), (.05, "D9541A"), (.35, "4A2A20"), (.95, "3A2C28")]))
    pad = f.tube_of([(.78, .262, .222, 0, -.055), (.5, .322, .272, 0, -.055), (.1, .345, .292, 0, -.055), (-.18, .338, .286, 0, -.055)], 92 * side, 166 * side)
    for i in range(4):
        rows = [[pad((i + .06 + .88 * a / 4) / 4, c / 6) for c in range(7)] for a in range(5)]
        p.add(court.sheet(rows, .010), "C8571E")
    rnd = random.Random(5 + side)
    nx, ny = 4, 8
    for j in range(ny):
        for i in range(nx):
            shift = .5 if j % 2 else 0
            u0, u1 = max((i + shift - (.0 if i or not shift else .5)) / nx, 0), min((i + 1 + shift) / nx, 1)
            if u1 - u0 < .06:
                continue
            v0, v1 = j / ny, (j + 1) / ny
            if (j, i) in ((6, 1), (5, 3)):   # burned out: the hot skin shows
                continue
            g = .10
            uu = [lerp(u0, u1, g * .6 + (1 - 1.2 * g) * q / 2) for q in range(3)]
            vv = [lerp(v0, v1, g * .8 + (1 - 1.6 * g) * q / 2) for q in range(3)]
            lift = .020
            rows = [[at(u, v) + out(u, v).normalized() * lift for v in vv] for u in uu]
            y = at(.5, (v0 + v1) / 2).y
            burn = smoothstep(.55, .02, y + rnd.uniform(-.12, .12))
            tone = f.mix(f.mix(CREAM, "D9CBAE", rnd.random()), CHAR, burn)
            low = f.mix(tone, "120E0E", .5)
            top, foot = rows[0][0].y, rows[0][2].y
            p.add(court.sheet(rows, .018), lambda co, a=tone, c=low, t0=top, t1=foot: f.mix(c, a, smoothstep(t1, t1 + .06, co[1])))
    # The rim of each door in steel, with its latches, and the heat shield's lip.
    for u in (0, 1):
        p.add(vm.tube([at(u, j / 12) * 1.0 + out(u, j / 12).normalized() * .006 for j in range(13)], .013, 5), "7A7C86m")
    foot = [at(i / 10, 1.0) + Vector((0, -.012, 0)) for i in range(11)]
    p.add(vm.tube(foot, .026, 6), "120F10")
    p.add(vm.tube([q + Vector((0, -.022, 0)) for q in foot], .012, 5), FIRE)
    for v in (.30, .62):
        q = at(0.02, v)
        p.add(k.block(.034, .070, .030, .006), "E0661E", k.place(q + out(0, v).normalized() * .024, out(0, v)), flat=True)
    # His team: a band round the shoulders of the pod, and a lamp low on each half.
    band = [at(i / 12, .262) + out(i / 12, .262).normalized() * .030 for i in range(13)]
    p.add(vm.ribbon(band, [out(i / 12, .262).normalized() for i in range(13)], .036, .016), "team")
    lamp = at(.62, .80) + out(.62, .80).normalized() * .026
    p.add(k.block(.120, .030, .020, .004), "team", k.place(lamp, out(.62, .80)), flat=True)


def pod(s):
    nose(s)
    window(s)
    shell(s, 1)
    shell(s, -1)
    # A hinge at each shoulder blade, and small landing feet on the boots.
    t = s.on("torso")
    for d in (-1, 1):
        t.add(k.block(.060, .22, .10, .010), "7A7C86m", tr(.10 * d, .56, -.185), flat=True)
        leg = "leg_l" if d > 0 else "leg_r"
        g = s.on(leg)
        for a in (-50, 50, 180):
            q = tr(0, -.70, -.01) @ rot(y=a)
            g.add(vm.tube([Vector((0, .05, .085)), Vector((0, -.05, .125)), Vector((0, -.19, .150))], .012, 6), STEEL + "m", q)
            g.add(turned([(.034, -.012), (.038, .0), (.020, .012), (0, .014)], 10), "E0661E", q @ tr(0, -.198, .150))


# ------------------------------------------------------------------ 2 and 3: wings

def wing(s, side, form):
    flip = vm.scl(side, 1, 1)
    inner = s.on("_wing_l" if side > 0 else "_wing_r")
    outer = s.on("_tip_l" if side > 0 else "_tip_r", like="_wing_l" if side > 0 else "_wing_r")
    elbow, wrist, hand = Vector((.17, .26, -.09)), Vector((.36, .20, -.04)) + Vector((-.02, .12, -.06)), Vector((.44, .25, -.08))
    big = form == 3
    dark = ("1B1924", "17111E")[big]
    pale = ("3E3B50", "4A3050")[big]
    rnd = random.Random(3)

    def lay(pen, p, ln, w, deg, tilt=0.0, z=0.0, bend=.0, edge=True, small=False):
        m = flip @ tr(*(p + Vector((0, 0, z)))) @ rot(z=deg - 90) @ rot(x=tilt)
        if big:
            # Volcanic glass: black at the root, alight at the point.
            paint = f.ramp([(ln * .30, dark), (ln * .62, "5A2030"), (ln * .82, "E8661E"), (ln * .98, "FFD070")]) if not small else f.ramp([(0, dark), (ln, pale)])
            pen.add(f.blade(ln, w, .015, .42, bend, .45, 6), paint, m, flat=True)
            if edge:
                pen.add(vm.tube([Vector((0, ln * .12, .015)), Vector((bend * .25, ln * .5, .012)), Vector((bend * .8, ln * .90, .005))], .0075, 4, [.004, .008, .002]), HOT, m)
        else:
            # A plate off the pod: square-shouldered, riveted, hot down one side.
            o = [(-w * .55, 0), (w * .55, 0), (w, ln * .30), (w * .92, ln * .80), (w * .30, ln), (-w * .50, ln * .93), (-w, ln * .62), (-w * .9, ln * .25)]
            pen.add(k.plate(o, .018, .005), f.ramp([(0, dark), (ln, pale)]), m, flat=True)
            if edge:
                pen.add(vm.tube([Vector((w * .99, ln * .31, 0)), Vector((w * .92, ln * .80, 0)), Vector((w * .30, ln * 1.0, 0)), Vector((-w * .5, ln * .93, 0))], .0085, 4), FIRE, m)
                for y in (.40, .62):
                    for z_ in (-1, 1):
                        pen.add(vm.ellipsoid(.008, .008, .005, 5, 3), "7A7488m", m @ tr(-w * .45, ln * y, .010 * z_))
    n = 7
    for i in range(n):
        t = i / (n - 1)
        ln = lerp(.60, .84, t) if big else lerp(.50, .76, t)
        lay(outer, hand.lerp(wrist, t), ln, (.050, .058)[big], lerp((-40, -30)[big], -80, t), z=-.013 * i, bend=-.05 if big else 0)
    n = 6
    for i in range(n):
        t = i / (n - 1)
        p = wrist.lerp(elbow, min(1, t * 1.6)).lerp(Vector((.04, .05, -.03)), max(0, t * 1.6 - 1) / .6)
        lay(inner, p, lerp(.80, .52, t), (.052, .058)[big], lerp(-82, -100, t), z=-.012 * i - .01, bend=-.03 if big else 0)
    # Coverts, front and back.
    for z, tl in ((.022, -6), (-.095, 6)):
        for i in range(8):
            t = i / 7
            pen, p, d = (outer, hand.lerp(wrist, t / .45), lerp(-44, -76, t / .45)) if t < .45 else (inner, wrist.lerp(Vector((.05, .07, -.03)), (t - .45) / .55), lerp(-78, -98, (t - .45) / .55))
            lay(pen, p, .235, .054, d, tl, z, edge=False, small=True)
    bone = ("2A2836", "D9A441m")[big]
    for pen, a, c_, r0, r1 in ((inner, Vector((-.03, -.02, -.02)), elbow, .040, .034), (inner, elbow, wrist, .034, .030), (outer, wrist, hand + Vector((.06, .05, .01)), .030, .010)):
        pen.add(vm.moved(vm.tube([a, a.lerp(c_, .5) + Vector((0, .008, 0)), c_], r0, 7, [r0, (r0 + r1) / 2, r1]), flip), bone)
    for pen, q in ((inner, elbow), (inner, wrist)):
        pen.add(vm.ellipsoid(.044, .044, .044, 10, 7), ("4A4C5Am", "B8862Em")[big], flip @ tr(*q))
        pen.add(vm.ellipsoid(.024, .024, .050, 8, 5), FIRE, flip @ tr(*q))
    # A claw at the wrist, and his team's light along the arm.
    pen = outer
    pen.add(vm.moved(vm.tube([wrist + Vector(q) for q in ((0, .02, .01), (-.005, .10, .03), (.03, .16, .035))], .020, 6, [.020, .015, .002]), flip), ("7A7488m", "F0C868m")[big])
    for pen, pts in ((inner, (elbow, elbow.lerp(wrist, .5), wrist)), (outer, (wrist, wrist.lerp(hand, .6), hand))):
        for z in (.030, -.034):
            pen.add(vm.moved(vm.tube([p + Vector((0, .024, z)) for p in pts], .013, 5), flip), "team")


def helm_sharp(s):
    """Form 2: the helmet has grown a brow and two swept crests."""
    h = s.on("head")
    brow = [(0, .125, .190), (.085, .105, .170), (.160, .110, .085), (.185, .150, -.030), (.10, .155, .10), (0, .175, .125), (.150, .075, .110), (0, .098, .200)]
    h.add(k.shard([(x * d, y, z) for x, y, z in brow for d in (-1, 1)], .005), "26232F", flat=True)
    for d in (-1, 1):
        for j, (x, y, z, ln, up) in enumerate(((.150, .130, -.04, .30, 40), (.165, .060, -.06, .22, 14))):
            h.add(f.blade(ln, .036, .012, .5), f.ramp([(0, "1B1924"), (ln * .6, "3E3B50"), (ln, "E8661E")]), tr(x * d, y, z) @ rot(x=-(90 - up)) @ rot(z=-12 * d) @ rot(y=70 * d), flat=True)
    h.add(f.blade(.24, .030, .014, .5), f.ramp([(0, "1B1924"), (.16, "3E3B50"), (.24, "E8661E")]), tr(0, .150, .06) @ rot(x=-62) @ rot(y=90), flat=True)


def black_wings(s):
    helm_sharp(s)
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .14))
    # The window has broken open: a hot star in the chest.
    m = tr(0, .455, .165)
    t.add(vm.torus(.066, .014, 20, 6), "4A4C5Am", m @ rot(x=90))
    t.add(f.disc(.060, .016, 18), FIRE, m)
    for i, (x, y) in enumerate(((.17, .10), (.14, -.10), (-.17, .10), (-.14, -.10))):
        p0 = Vector((x * .42, y * .5, .006))
        t.add(f.crack([p0, Vector((x * .66, y * .62 + .012, -.002)), Vector((x, y, -.030))], .014, thick=.012), EMBER, m)
    # A half shell of plates on the back, with his team's light down the spine.
    for d in (-1, 1):
        t.add(k.shard([(x * d, y, z) for x, y, z in ((.02, .70, -.150), (.13, .69, -.140), (.17, .52, -.165), (.09, .28, -.150), (.02, .26, -.155), (.02, .50, -.205), (.10, .52, -.195))], .006), "2A2834", flat=True)
    t.add(k.block(.030, .40, .024, .006), "team", tr(0, .470, -.200), flat=True)
    # Spurs on the shoulders and shins.
    for d in (-1, 1):
        a = s.on("arm_l" if d > 0 else "arm_r")
        for ln, y, up in ((.20, .06, 30), (.14, .00, 6)):
            a.add(f.blade(ln, .034, .014, .5), f.ramp([(0, "1B1924"), (ln * .55, "3E3B50"), (ln, "E8661E")]), tr(.055 * d, y, 0) @ rot(z=-(90 - up) * d) @ rot(y=90), flat=True)
        g = s.on("leg_l" if d > 0 else "leg_r")
        g.add(f.blade(.17, .030, .012, .5), f.ramp([(0, "2A2834"), (.10, "3E3B50"), (.17, "E8661E")]), tr(0, -.46, .10) @ rot(x=14), flat=True)
    b_ = s.on("_tabard")
    for i, (x, ln, a) in enumerate(((0, .44, 0), (.085, .38, 10), (-.085, .38, -10))):
        b_.add(k.plate([(-.045, 0), (.045, 0), (.050, -ln * .7), (0, -ln), (-.050, -ln * .7)][::-1], .016, .004), f.ramp([(-ln, "3E3B50"), (0, "1B1924")]), tr(x, .02, -.03 - .012 * (i == 0)) @ rot(x=12) @ rot(z=a), flat=True)
        b_.add(vm.tube([Vector((-.050, -ln * .7, 0)), Vector((0, -ln, 0)), Vector((.050, -ln * .7, 0))], .008, 4), FIRE, tr(x, .02, -.03 - .012 * (i == 0)) @ rot(x=12) @ rot(z=a))
    wing(s, 1, 2)
    wing(s, -1, 2)


# ------------------------------------------------------------------ 3: the knight

def great_helm(s):
    h = s.on("head")
    # A sealed helm: tall, keeled down the front, a cross of fire for eyes.
    rings = [(-.165, .108, .112), (-.10, .142, .150), (.0, .158, .172), (.085, .160, .170), (.150, .138, .146), (.200, .088, .094), (.222, .030, .034)]
    keel = [(math.sin(math.radians(a)) * r, math.cos(math.radians(a)) * q) for a, r, q in ((0, 1, 1.16), (28, 1, .98), (62, 1, .95), (100, 1, 1), (140, 1, 1), (180, 1, 1.02), (220, 1, 1), (260, 1, 1), (298, 1, .95), (332, 1, .98))]
    import bmesh
    bm = bmesh.new()
    loops = [[bm.verts.new((x * rx, y, z * rz)) for x, z in keel] for y, rx, rz in rings]
    for p, q in zip(loops, loops[1:]):
        for i in range(10):
            j = (i + 1) % 10
            bm.faces.new((p[i], p[j], q[j], q[i]))
    bm.faces.new(loops[0])
    bm.faces.new(loops[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    h.add(k.bevel(bm, .007), f.ramp([(-.16, "2A2030"), (.05, "3A2C44"), (.22, "1A141E")]), flat=True)
    # The slit and the breaths under it.
    for d in (-1, 1):
        h.add(k.shard([(x * d, y, z) for x, y, z in ((.004, .012, .196), (.004, .048, .196), (.120, .062, .120), (.120, .030, .122), (.006, .02, .175), (.11, .045, .095))], 0), HOT, flat=True)
        h.add(vm.tube([Vector((x * d, y, z)) for x, y, z in ((.0, .070, .205), (.060, .078, .172), (.128, .086, .110), (.158, .076, .02))], .013, 5), GOLD + "m")
        h.add(vm.tube([Vector((x * d, y, z)) for x, y, z in ((.0, -.006, .205), (.060, .004, .172), (.126, .012, .112), (.156, .010, .02))], .010, 5), GOLD + "m")
        for i in range(3):
            h.add(k.bar(.008, .040, .010), FIRE, tr((.030 + .026 * i) * d, -.070 + .004 * i, .163 - .016 * i) @ rot(y=30 * d))
        # Wings on the helm: three blades swept up and back.
        for i, (ln, up, x, y) in enumerate(((.34, 62, .150, .080), (.27, 40, .158, .050), (.20, 18, .160, .020))):
            h.add(f.blade(ln, .036, .012, .45, .03), f.ramp([(0, "B8862E"), (ln * .45, GOLD), (ln, "FFF0C0")]), tr(x * d, y, -.02 - .02 * i) @ rot(x=-(90 - up)) @ rot(z=-14 * d) @ rot(y=72 * d), flat=True)
        h.add(vm.cylinder(.040, .034, .022, 12, .004), GOLD + "m", tr(.156 * d, .046, -.020) @ rot(z=-90 * d))
        h.add(vm.cylinder(.024, .022, .012, 12), "team", tr(.176 * d, .046, -.020) @ rot(z=-90 * d))
    h.add(vm.tube([Vector((0, y, z)) for y, z in ((-.15, .135), (-.06, .182), (.02, .202), (.10, .198), (.17, .150), (.222, .04))], .011, 5), GOLD + "m")
    # The crown: embers in a tilted ring that trails off behind him.
    c = s.on("_crown")
    n = 11
    for i in range(n):
        a = 2 * math.pi * i / n
        back = .5 - .5 * math.cos(a)
        r = .215 + .030 * back
        q = Vector((math.sin(a) * r, .035 + .075 * back + .012 * (i % 2), math.cos(a) * r - .055 * back))
        size = lerp(.036, .052, back)
        ln = lerp(.105, .19, back) * (1 if i % 2 else .72)
        m = tr(*q) @ rot(y=math.degrees(a)) @ rot(x=lerp(12, 42, back))
        c.add(k.shard([(size * .5, 0, 0), (-size * .5, 0, 0), (0, 0, size * .4), (0, 0, -size * .4), (0, ln, -size * .2), (0, -ln * .35, 0)], 0), FIRE if i % 2 else HOT, m, flat=True)
        c.add(f.chunk(size * .52, i + 40), "2A1E26", m @ tr(0, -ln * .18, 0), flat=True)
    for i, (x, y, z, r) in enumerate(((.05, .16, -.42, .026), (-.07, .20, -.47, .020), (.12, .13, -.38, .018), (-.02, .12, -.55, .016), (-.13, .12, -.36, .022))):
        c.add(f.chunk(r, i + 60), "FF9A2Eg" if i % 2 == 0 else "3A2028", tr(x, y, z), flat=True)


def breastplate(s):
    t = s.on("torso", vm.split(s.b.bone("torso"), s.b.bone("hips"), .10, .14))
    rings = [(.715, .130, .105), (.63, .222, .158), (.50, .232, .178), (.38, .198, .158), (.255, .172, .136)]
    at = f.tube_of(rings, 0, 360, 2.3)
    t.add(vm.loft([(y, rx - .010, rz - .010, 2.3) for y, rx, rz in rings], 24, cap0=None, cap1=None), EMBER)
    far = lambda u, v: Vector((at(u, v).x, 0, at(u, v).z))
    for bm, (u, v) in f.crust(at, 26, 11, 1.25, .46, .014, .024, out=far):
        front = min(u, 1 - u) < .22
        t.add(bm, f.ramp([(.25, "2A2030"), (.60, "4A3850"), (.72, "382A3E")] if front else [(.25, "1E1824"), (.72, "302638")]), flat=True)
    # Where it hit: a star of gold round a white-hot heart.
    m = tr(0, .515, .192)
    for i in range(8):
        ln = .135 if i % 2 == 0 else .078
        t.add(f.blade(ln, .022, .013, .75, 0, .9, 3), GOLD + "m", m @ rot(z=45 * i) @ tr(0, .036, .004), flat=True)
    t.add(vm.ellipsoid(.046, .046, .030, 16, 8), HOT, m @ tr(0, 0, .006))
    t.add(vm.torus(.050, .010, 20, 6), GOLD + "m", m @ rot(x=90) @ tr(0, .008, 0))
    # Gorget and faulds in gold-edged plate.
    t.add(vm.lathe([(.150, .690), (.176, .705), (.170, .745), (.142, .770), (.128, .752)], 20, False, False), GOLD + "m")
    for d in (-1, 1):
        t.add(k.shard([(x * d, y, z) for x, y, z in ((.02, .24, .13), (.10, .24, .13), (.115, .06, .155), (.065, -.02, .165), (.02, .05, .16), (.06, .13, .175))], .005), "3A2C44", flat=True)
        t.add(vm.tube([Vector((x * d, y, z)) for x, y, z in ((.02, .05, .166), (.065, -.02, .172), (.115, .06, .160))], .010, 5), GOLD + "m")
    t.add(k.block(.034, .40, .026, .006), "team", tr(0, .470, -.186), flat=True)
    # Shoulders of the stone he fell with.
    for d in (-1, 1):
        a = s.on("arm_l" if d > 0 else "arm_r")
        dome = f.tube_of([(.150, .020, .020, .030 * d), (.135, .080, .095, .034 * d), (.075, .128, .145, .036 * d), (.0, .136, .155, .034 * d), (-.075, .118, .138, .026 * d)], 0, 360, 2)
        a.add(vm.loft([(.142, .030, .030, 2, .030 * d), (.130, .074, .088, 2, .034 * d), (.072, .118, .134, 2, .036 * d), (.0, .126, .144, 2, .034 * d), (-.070, .108, .128, 2, .026 * d)], 16, cap0=0, cap1=0), EMBER)
        out = lambda u, v, d=d: Vector(dome(u, v)) - Vector((.03 * d, -.03, 0))
        for bm, (u, v) in f.crust(dome, 12, 20 + d, .85, .27, .013, .020, out=out):
            a.add(bm, f.ramp([(-.08, "241C28"), (.14, "4E3C54")]), flat=True)
        for i, (ln, up) in enumerate(((.25, 44), (.19, 20))):
            a.add(f.blade(ln, .040, .016, .5, .02), f.ramp([(0, "2A2030"), (ln * .5, "5A2030"), (ln * .8, "E8661E"), (ln, "FFD070")]), tr(.105 * d, .075 - .05 * i, -.01) @ rot(z=-(90 - up) * d) @ rot(y=90), flat=True)
        a.add(vm.torus(.132, .012, 22, 5), "team", tr(.028 * d, -.082, 0) @ vm.scl(.86, 1, 1.0))
        # Greaves with a knee cop.
        name = "leg_l" if d > 0 else "leg_r"
        g = s.on(name)
        g.add(k.shard([(x, y, z) for x, y, z in ((-.068, -.50, .05), (.068, -.50, .05), (.060, -.76, .06), (-.060, -.76, .06), (0, -.50, .118), (0, -.77, .112), (-.045, -.60, .100), (.045, -.60, .100))], .005), "3A2C44", flat=True)
        g.add(vm.tube([(0, -.50, .122), (0, -.64, .124), (0, -.77, .116)], .009, 5), GOLD + "m")
        g.add(k.shard([(-.070, -.44, .05), (.070, -.44, .05), (0, -.36, .10), (0, -.45, .145), (0, -.52, .11), (.05, -.50, .07), (-.05, -.50, .07)], .005), GOLD + "m", flat=True)
        g.add(vm.band(-.790, -.768, .098, .108, 2.2, .012, 18), "team")


def meteor(s):
    """The piton, now a spike of the meteor itself in a gold cage."""
    p = s.on("_piton")
    X = -.09
    p.add(vm.loft([(.16, .040, .046, 2.6, X), (.10, .058, .066, 2.6, X), (-.08, .056, .064, 2.6, X), (-.13, .046, .054, 2.6, X)], 12, cap0=.2, cap1=.2), "2A2030")
    for y in (.105, -.085):
        p.add(vm.band(y - .013, y + .013, .066, .074, 2.6, .014, 16, X), GOLD + "m")
        p.add(k.block(.110, .024, .100, .004), "241A20", tr(-.020, y, 0), flat=True)
    p.add(vm.tube([(X - .058, .085, 0), (X - .062, .01, 0), (X - .056, -.065, 0)], .010, 5), "team")
    p.add(k.shard([(X + .042, -.12, 0), (X - .042, -.12, 0), (X, -.12, .046), (X, -.12, -.046), (X + .03, -.24, .02), (X - .034, -.22, -.02), (X, -.23, .034), (X, -.40, 0)], .003), f.ramp([(-.40, "FFD070"), (-.32, "E8661E"), (-.20, "4A2030"), (-.10, "241A24")]), flat=True)
    for i in range(3):
        a = math.radians(120 * i + 30)
        o = Vector((X + math.cos(a) * .040, -.13, math.sin(a) * .044))
        p.add(f.crack([o, o + Vector((0, -.06, .008)), Vector((X + math.cos(a) * .014, -.27, math.sin(a) * .016))], .012, [(math.cos(a), 0, math.sin(a))] * 3, .010), HOT)


def trail(s):
    """Plates and torn cloth behind him, burning away at the ends."""
    t = s.on("_tabard")
    for i, (x, ln, a, z) in enumerate(((0, .72, 0, -.050), (.105, .62, 9, -.034), (-.105, .62, -9, -.034), (.19, .46, 18, -.005), (-.19, .46, -18, -.005))):
        m = tr(x, .03, z) @ rot(x=15) @ rot(z=a)
        t.add(vm.moved(f.blade(ln, .066, .012, .40, 0, .75, 5), vm.scl(1, -1, 1)), f.ramp([(-ln, "FFC860"), (-ln * .86, "E8661E"), (-ln * .62, "4A2030"), (0, "241A2A")]), m, flat=True)
        t.add(vm.tube([Vector((0, 0, -.015)), Vector((0, -ln * .5, -.014))], .008, 4, [.010, .003]), GOLD + "m", m)
    t.add(vm.tube([Vector((q * .20, .035, -.02 - .035 * math.cos(q * 1.5))) for q in (-1, -.5, 0, .5, 1)], .016, 6), GOLD + "m")


def knight(s):
    great_helm(s)
    breastplate(s)
    meteor(s)
    trail(s)
    wing(s, 1, 3)
    wing(s, -1, 3)
