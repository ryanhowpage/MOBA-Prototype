"""Pegasus (Flagship): Wingman.

Form 1 is a fairground horse: carved and painted wood, chipped at the edges, a
brass pole through the saddle, two little flat wings and pop guns. Form 2 is
alive: white coat, feathered wings, silver mane, leather and bronze. Form 3 is
drawn on the night: a dark horse, a star at each joint, thin gold lines between
them and wings of layered gold light. All three share one skeleton of pivots
(entities/models/skins/wingman_pegasus.gd).
"""

import math

import numpy as np
import vm
from skinkit import Skin
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

from skins import _heroes as hero
from skins import _sea_life as sea
from skins import _wingman_kit as wk

GOLD, GOLD_D, BRASS = "D9A441m", "9A6A24m", "D2A24Cm"
WHITE, SHADE, HOOF = "F4F0E6", "BDB6AE", "8C8176"
BRONZE, BRONZE_D, LEATHER, LEATHER_D = "B87E3Em", "754A22m", "7A4A2A", "4A2B19"
STAR, LINE = "FFF2C4", "F2BE55"

# The horse on the standing model: barrel, neck, head (its own space, +Z the nose).
BARREL = [(-.86, .050, .060, 1.02), (-.81, .125, .145, 1.02), (-.68, .192, .210, 1.00), (-.50, .204, .222, .985), (-.27, .184, .205, .970), (0, .178, .205, .962),
          (.20, .184, .225, .970), (.35, .176, .235, .985), (.46, .138, .198, 1.00), (.535, .062, .105, 1.015)]
NECK = [(0, 1.02, .34), (0, 1.17, .47), (0, 1.34, .585), (0, 1.47, .685), (0, 1.52, .745)]
NECK_R = [.175, .140, .108, .090, .080]
SKULL = [(-.075, .040, .045, .0), (-.045, .066, .078, -.004), (.02, .080, .096, -.010), (.09, .082, .100, -.014), (.17, .066, .080, -.008), (.25, .051, .061, .0), (.32, .049, .054, .002),
         (.375, .050, .050, .0), (.415, .040, .038, -.004), (.432, .018, .018, -.006)]
POLL = Vector((0, 1.51, .72))
NOSE_DOWN = 40


def bright(pen, bm, color, local=None, flat=False, ink=False):
    hero.bright(pen, bm, color, local, flat, ink)


def barrel_at(z, a, lift=0.0):
    """A point on the horse's body: a in degrees, 0 at its left side, 90 on top."""
    w, h, y = (float(np.interp(z, [r[0] for r in BARREL], [r[i] for r in BARREL])) for i in (1, 2, 3))
    return Vector(((w + lift) * math.cos(math.radians(a)), y + (h + lift) * math.sin(math.radians(a)), z))


# ------------------------------------------------------------------ coats

def wood(co):
    """Cream paint over pale wood: grain, wear, and chips down to the board."""
    x, y, z = co
    n = math.sin(x * 53 + 3 * math.sin(z * 17)) * math.sin(y * 41 + 2 * math.sin(x * 23 + z * 19))
    c = sea.blend(sea.rgb("F3E6C6"), sea.rgb("DDC79A"), .5 + .5 * math.sin(y * 70 + 4 * math.sin(z * 9)) * .5)
    return sea.blend(c, sea.rgb("8A5B34"), smoothstep(.86, .93, n))


def coat(co):
    x, y, z = co
    c = sea.blend(sea.rgb(WHITE), sea.rgb(SHADE), .55 * smoothstep(.92, .70, y))
    return sea.blend(c, sea.rgb("D8CBC4"), .4 * smoothstep(.55, .95, math.sin(x * 19 + z * 13) * math.sin(y * 21 - z * 7)))


NIGHT = hero.night("0D0A14", "241A38", "43285C", "33223F", 3.4, 2.0)


def night(co):
    return NIGHT(co)


COATS = {1: wood, 2: coat, 3: night}


# ------------------------------------------------------------------ the horse

def horse(s, f):
    b, paint = s.b, COATS[f]
    ship, neck, skull = b.bone("_ship"), b.bone("_neck"), b.bone("_muzzle")
    root = b.mat("_ship")
    p = s.on("_ship", like="root")
    fine = 14 if f != 2 else 16
    p.add(hero.along(BARREL, fine), paint)

    def rule(co):
        z, y = (root @ co).z, (root @ co).y
        t = smoothstep(1.02, 1.17, y + (z - .40) * .5)
        u = smoothstep(1.44, 1.52, y) * smoothstep(.60, .70, z)
        return {q: v for q, v in ((ship, 1 - t), (neck, t * (1 - u)), (skull, t * u)) if v > .001}
    s.on("_ship", rule, like="root").add(hero.limb(NECK, NECK_R, fine, 3, .70), paint)

    h = s.on("_muzzle", like="root")
    at = tr(*POLL) @ rot(x=NOSE_DOWN)
    grey = {1: "C9A36C", 2: "A89A98", 3: "1A1326"}[f]

    def face(co, m=at):
        q = m @ co
        return sea.blend(paint(q), sea.rgb(grey), smoothstep(.27, .40, co[2]) * .8)
    h.add(hero.along(SKULL, 14), face, at)
    for q in (-1, 1):
        # Ears, eyes, nostrils, the line of the mouth.
        e = hero.ear([(.040 * q, .062, -.030), (.052 * q, .115, -.045), (.050 * q, .168, -.050), (.044 * q, .200, -.040)], [.022, .027, .018, .002], .012)
        h.add(e, (lambda c: lambda co: c)(paint(Vector((.1, 1.2, .3)))), at)
        m = at @ k.place(Vector((.072 * q, .032, .085)), Vector((q, .28, .12)))
        if f == 3:
            bright(h, vm.ellipsoid(.020, .015, .010, 10, 5), STAR, m)
        else:
            h.add(vm.ellipsoid(.026, .021, .014, 12, 6), "2A1A12n" if f == 2 else "3A2417n", m)
            h.add(vm.ellipsoid(.006, .006, .004, 6, 3), "FFFFFFg", m @ tr(.007, .008, .012))
            lid = [(-.028, .004, .006), (-.012, .021, .012), (.012, .021, .012), (.028, .002, .006)]
            h.add(vm.tube([Vector(v) for v in lid], .006, 5, [.003, .006, .006, .003]), SHADE if f == 2 else GOLD, m)
        h.add(vm.ellipsoid(.012, .015, .008, 8, 4), "2B1C1Cn" if f != 3 else "070510n", at @ k.place(Vector((.036 * q, .012, .392)), Vector((q, .3, .8))))
        h.add(vm.tube([Vector((.050 * q, -.026, .300)), Vector((.046 * q, -.022, .360)), Vector((.022 * q, -.018, .422))], .005, 4, [.002, .005, .003]), "3A2820n" if f != 3 else "070510n", at)
    legs(s, f, paint)


def legs(s, f, paint):
    hoof = {1: GOLD, 2: HOOF, 3: "3A2A50"}[f]
    for n, q in (("l", 1), ("r", -1)):
        a = s.on("_fore_leg_" + n, like="root")
        c = s.on("_cannon_" + n, like="root")
        z = s.on("_hind_" + n, like="root")
        x = .118 * q
        a.add(hero.limb([(x * .92, .930, .33), (x, .845, .47), (x * 1.06, .760, .605)], [.092, .066, .047], 10, 2), paint)
        c.add(vm.ellipsoid(.047, .048, .050, 10, 7), paint, tr(x * 1.06, .755, .608))
        c.add(hero.limb([(x * 1.06, .755, .605), (x * 1.06, .665, .530), (x * 1.06, .590, .470), (x * 1.06, .560, .425)], [.041, .031, .031, .037], 9, 2), paint)
        foot(c, Vector((x * 1.06, .560, .425)), Vector((0, -.55, -.60)), hoof)
        z.add(hero.limb([(x * .95, .930, -.62), (x * 1.10, .800, -.585), (x * 1.14, .705, -.640), (x * 1.12, .665, -.780), (x * 1.10, .650, -.860)], [.120, .098, .066, .046, .043], 10, 2), paint)
        z.add(hero.limb([(x * 1.10, .655, -.855), (x * 1.10, .590, -.930), (x * 1.10, .545, -.985), (x * 1.10, .525, -1.020)], [.043, .032, .031, .036], 9, 2), paint)
        foot(z, Vector((x * 1.10, .525, -1.020)), Vector((0, -.45, -.75)), hoof)
        if f == 2:
            # Feathering over the hooves.
            r = hero.rng(5)
            for pen, at in ((c, Vector((x * 1.06, .575, .435))), (z, Vector((x * 1.10, .535, -1.0)))):
                spots = [(at + Vector((math.cos(t) * .028, .01, math.sin(t) * .028)), (math.cos(t) * .5, -.9, math.sin(t) * .5 - .4), .055 + .02 * r.random(), .012) for t in np.linspace(0, 6.28, 8)[:-1]]
                pen.add(*hero.locks(r, spots, "CFCAC6", "FFFFFF"))


def foot(pen, at, way, color):
    pen.add(vm.lathe([(.034, -.012), (.040, .010), (.050, .052), (.046, .060)], 10), color, k.place(at, way) @ rot(x=90))


# ------------------------------------------------------------------ mane and tail

def hair(s, f):
    b = s.b
    crest = sea.smooth([Vector(p) for p in ((0, 1.24, .34), (0, 1.36, .46), (0, 1.47, .575), (0, 1.575, .665), (0, 1.60, .74))], 3)
    root = b.mat("_neck")
    neck, mane = b.bone("_neck"), b.bone("_mane")
    n = len(crest) - 1

    def rule(co):
        q = root @ co
        d = min((q - c).length for c in crest)
        t = smoothstep(.03, .14, d)
        return {i: v for i, v in ((neck, 1 - t), (mane, t)) if v > .001}
    pen = s.on("_neck", rule, like="root")
    r = hero.rng(11)
    if f == 1:
        # Carved waves, a gold edge on every one.
        for i in range(0, n + 1, 2):
            c = crest[i]
            for q in (-1, 1):
                way = [c + Vector((.012 * q, .012, .02)), c + Vector((.075 * q, -.025, -.045)), c + Vector((.105 * q, -.115, -.060)), c + Vector((.085 * q, -.185, -.125))]
                pen.add(vm.tube(way, .03, 6, [.030, .034, .026, .006]), "B9772F" if i % 4 else "D9A441", None)
        s.on("_muzzle", like="root").add(vm.tube([POLL + Vector((0, .085, -.02)), POLL + Vector((.02, .075, .09)), POLL + Vector((-.01, .015, .17))], .03, 6, [.030, .030, .005]), "D9A441")
    else:
        spots, ends = [], []
        for i in range(2 * n + 1):
            c = crest[i // 2].lerp(crest[min(i // 2 + i % 2, n)], .5)
            for j in (range(3) if i % 2 == 0 else ((i // 2) % 2,)):
                q = (-1, 1, .0)[j]
                d = Vector((q * (.42 + .25 * r.random()), -.42 - .35 * abs(q) + .5 * (q == 0), -.62 - .2 * r.random()))
                ln = .20 + .11 * r.random()
                spots.append((c + Vector((.018 * q, .0, 0)), d, ln, .031))
        low, high = ("A9ADB8", "F6F7FB") if f == 2 else ("5A3A86", "F6CE74")
        bm, tone = hero.locks(r, spots, low, high, droop=.35, segs=4)
        if f == 3:
            bright(pen, bm, tone)
        else:
            pen.add(bm, tone)
        # The forelock.
        fore = [(POLL + Vector((.012 * q, .080, -.01)), (.30 * q, .10, 1), .15 + .03 * abs(q), .020) for q in (-1, 0, 1)]
        bm, tone = hero.locks(r, fore, low, high, droop=.75)
        h = s.on("_muzzle", like="root")
        (bright(h, bm, tone) if f == 3 else h.add(bm, tone))
        if f == 3:
            stars = [(c + Vector((q * (.07 + .09 * r.random()), -.05 - .12 * r.random(), -.10 - .12 * r.random())), (q, .3, -.2), .7 + .8 * r.random()) for c in crest[::3] for q in (-1, 1)]
            bright(pen, hero.dots(stars, .017), STAR)
    tail(s, f, r)


def tail(s, f, r):
    b = s.b
    ship, ta, tb = b.bone("_ship"), b.bone("_tail_a"), b.bone("_tail_b")
    root = b.mat("_ship")

    def rule(co):
        q = root @ co
        d = (Vector((0, 1.08, -.80)) - q).length
        t, u = smoothstep(.0, .08, d), smoothstep(.17, .31, d)
        return {i: v for i, v in ((ship, 1 - t), (ta, t * (1 - u)), (tb, t * u)) if v > .001}
    pen = s.on("_ship", rule, like="root")
    base = Vector((0, 1.085, -.815))
    if f == 1:
        for i in range(7):
            a = 2 * math.pi * i / 6
            out = Vector((math.cos(a) * .045, math.sin(a) * .035, 0)) if i < 6 else Vector((0, 0, 0))
            way = [base, base + Vector((0, .025, -.09)) + out * .8, base + Vector((0, -.10, -.20)) + out * 1.3, base + Vector((0, -.29, -.23)) + out * 1.2, base + Vector((.02, -.42, -.30)) + out * .5]
            pen.add(vm.tube(sea.smooth(way, 2), .03, 6, [.020, .026, .030, .032, .032, .030, .026, .017, .005]), "B9772F" if i % 2 else "D9A441")
        return
    low, high = ("A9ADB8", "F6F7FB") if f == 2 else ("5A3A86", "F6CE74")
    parts = []
    for i in range(12):
        a, q = r.random() * 6.28, r.random() ** .5
        out = Vector((math.cos(a) * .075 * q, math.sin(a) * .05 * q, 0))
        ln = .82 + .3 * r.random()
        way = [base, base + Vector((0, .035, -.08)) + out * .6, base + Vector((0, -.09, -.19)) + out * 1.3, base + Vector((0, -.29 * ln, -.24)) + out * 1.8, base + Vector((.03 * math.sin(a), -.47 * ln, -.31 * ln)) + out * 1.4]
        parts.append(vm.tube(sea.smooth(way, 2)[::2] if i % 2 else sea.smooth(way, 2), .02, 5, [.013, .025, .029, .022, .001] if i % 2 else [.013, .020, .025, .028, .029, .026, .022, .013, .001]))
    lo, hi = sea.rgb(low), sea.rgb(high)
    tone = lambda co: sea.blend(lo, hi, .5 + .5 * math.sin(co[0] * 95 + co[1] * 14 + co[2] * 9))
    bm = vm.merge(*parts)
    if f == 3:
        bright(pen, bm, tone)
        stars = [(base + Vector((.11 * (r.random() - .5), -.05 - .42 * t, -.12 - .20 * t)), (r.random() - .5, .2, -1), .7 + .9 * r.random()) for t in np.linspace(0, 1, 7)]
        bright(pen, hero.dots(stars, .020), STAR)
    else:
        pen.add(bm, tone)


# ------------------------------------------------------------------ wings

JOINTS = [Vector((.15, 1.13, .02)), Vector((.49, 1.30, .07)), Vector((.81, 1.32, -.03)), Vector((1.03, 1.22, -.24))]


def quill(root, way, up, length, width, tip=.35, cup=.12, bend=0.0, nv=5, under=True):
    """One feather as a sheet: from `root` along `way`, its face toward `up`."""
    way, up = Vector(way).normalized(), Vector(up)
    side = way.cross(up).normalized()
    up = side.cross(way).normalized()
    g = []
    for u in (-1, 0, 1):
        col = []
        for j in range(nv):
            t = j / (nv - 1)
            w = width * (min(1, .45 + 2.4 * t) if t < .4 else math.sqrt(max(0, 1 - ((t - .4) / .6) ** 2.6)) * (1 - tip * (t - .4)) + .02)
            col.append(Vector(root) + way * length * t + side * (u * w) + up * ((1 - u * u) * width * cup - bend * length * t * t))
        g.append(col)
    out, low = k.shell(g, .007)
    return vm.merge(out, low) if under else out


def feathers(f):
    """Every feather of the left wing: (joint, layer, root, direction, up, length, width, share along the wing)."""
    rows = []
    for layer, count, reach, w, lift in ((0, 15, 1.0, .052, .0), (1, 12, .56, .049, .020), (2, 9, .30, .046, .038)):
        for i in range(count):
            t = (i + .5) / count * 3
            j = min(int(t), 2)
            at = JOINTS[j].lerp(JOINTS[j + 1], t - j) + Vector((0, lift, .012 * layer))
            u = t / 3
            # From straight back at the body to out along the arm at the tip.
            a = math.radians(lerp(4, 62, u ** 1.7))
            way = Vector((math.sin(a), -.16 - .10 * (1 - u) + .06 * layer, -math.cos(a)))
            long = lerp(.36, .52, math.sin(min(1, u * 1.25) * math.pi * .5)) * (1 - .42 * smoothstep(.72, 1.0, u))
            rows.append((j, layer, at, way, Vector((-.10, 1, .10)), long * reach, w * (1.1 - .25 * u), u))
    return rows


def wings(s, f):
    for q, name in ((1, "_pinion_l"), (-1, "_pinion_r")):
        flip = lambda v: Vector((v[0] * q, v[1], v[2]))
        pens = [s.on("%s[%d]" % (name, i), like="root") for i in range(3)]
        if f == 1:
            # Three flat boards with scalloped edges, their feathers painted on.
            for j in range(3):
                a, c = JOINTS[j], JOINTS[j + 1]
                deep = (.30, .27, .19)[j]
                n = 3
                rise = (c - a)
                ln = Vector((rise.x, 0, rise.z)).length
                pts = [(-.012, .035), (ln + (.0 if j < 2 else .02), .035)]
                for i in range(n):
                    mid, half = ln - ln * (i + .5) / n, ln / n * .5
                    d = deep * (1 - .10 * (j + 1 - (i + .5) / n - 1))
                    pts += [(mid + half * math.cos(t), -d * (.84 + .16 * math.sin(t))) for t in np.linspace(.25, math.pi - .25, 5)]
                m = tr(*a) @ rot(z=math.degrees(math.atan2(rise.y, rise.x))) @ rot(y=math.degrees(math.atan2(-rise.z, rise.x))) @ rot(x=90)
                board = vm.moved(vm.slab(list(reversed(pts)) if area(pts) < 0 else pts, .030, .003, 1), m)
                if q < 0:
                    board = mirror(board)
                pens[j].add(board, wood, flat=True)
                # Gold grooves between the feathers, a gold bar along the front.
                for i in range(1, n + 1):
                    x = ln * i / n - ln / n * .5
                    for side in (-1, 1):
                        line = [m @ Vector((x, -deep * .12, .016 * side)), m @ Vector((x, -deep * .86, .016 * side))]
                        pens[j].add(vm.tube([flip(line[0]), flip(line[0].lerp(line[1], .5)), flip(line[1])], .009, 4, [.004, .011, .004]), GOLD)
                bar = [m @ Vector((x, .026, 0)) for x in (-.01, ln * .5, ln + .01)]
                pens[j].add(vm.tube([flip(v) for v in bar], .022, 7), GOLD)
                pens[j].add(vm.ellipsoid(.024, .024, .024, 9, 6), BRASS, tr(*flip(a)))
                for side in (-1, 1):
                    pens[j].add(vm.tube([flip(m @ Vector((x, -.020, .017 * side))) for x in (.03, ln * .35, ln * .65, ln - .03)], .011, 5, [.003, .011, .011, .003]), "team")
            continue
        for j, layer, at, way, up, long, w, u in feathers(f):
            if f == 3 and layer == 2 and u > .75:
                continue
            bm = quill(flip(at), flip(way), flip(up), long, w, bend=.10 * (1 - u), nv=5 if layer == 0 else 4, under=layer == 0)
            if f == 2:
                a, c = ((sea.rgb("FFFFFF"), sea.rgb("BFC0C8")), (sea.rgb("FFFFFF"), sea.rgb("DAD6D2")), (sea.rgb("FFFFFF"), sea.rgb("ECE6DC")))[layer]
                o = flip(at)
                pens[j].add(bm, lambda co, o=o, a=a, c=c, long=long: sea.blend(a, c, smoothstep(.35, 1.0, (Vector(co) - o).length / long)))
            else:
                a, c = ((sea.rgb("FFE7A6"), sea.rgb("B8701C")), (sea.rgb("FFF0C4"), sea.rgb("E0982E")), (sea.rgb("FFF8E2"), sea.rgb("F6C766")))[layer]
                o = flip(at)
                bright(pens[j], bm, lambda co, o=o, a=a, c=c, long=long: sea.blend(a, c, smoothstep(.10, .95, (Vector(co) - o).length / long)), ink=layer == 0)
        # The arm along the front edge, and the team's light on it.
        for j in range(3):
            a, c = JOINTS[j], JOINTS[j + 1]
            line = [a.lerp(c, t) + Vector((0, .020, .012)) for t in (0, .5, 1)]
            r = [.052, .044, .034, .018]
            tone = coat if f == 2 else night
            pens[j].add(vm.tube([flip(v) for v in line], .04, 9, [r[j], (r[j] + r[j + 1]) / 2, r[j + 1]]), tone)
            pens[j].add(vm.ellipsoid(r[j] * 1.03, r[j] * 1.03, r[j] * 1.03, 9, 6), tone, tr(*flip(a + Vector((0, .020, .012)))))
            top = [a.lerp(c, t) + Vector((0, .024 + lerp(r[j], r[j + 1], t), .022)) for t in (.12, .4, .65, .92)]
            pens[j].add(vm.tube([flip(v) for v in top], .011, 6, [.003, .012, .012, .003]), "team")


def area(pts):
    return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1]))


def mirror(bm):
    import bmesh
    vm.moved(bm, scl(-1, 1, 1))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ tack

def harness(s, f):
    p = s.on("_ship", like="root")
    strap, metal, cloth, trim = {1: ("7C3F5E", BRASS, "7C3F5E", GOLD), 2: (LEATHER, BRONZE, "E6D9BE", BRONZE), 3: ("2C2140", GOLD, "3B2A5C", GOLD)}[f]
    # The blanket and the saddle.
    g = [[barrel_at(z, a, .012 + .010 * math.sin(math.pi * i / 6)) for z in np.linspace(-.42, .14, 5)] for i, a in enumerate(np.linspace(18, 162, 13))]
    top, low = k.shell(g, .012)
    p.add(top, cloth)
    p.add(low, strap)
    edge = [r[0] for r in g] + g[-1][1:-1] + [r[-1] for r in reversed(g)] + list(reversed(g[0][1:-1]))
    p.add(vm.tube(edge + edge[:1], .009, 5), trim)
    for q in (0, 180):
        a = 180 - 27 if q else 27
        line = [barrel_at(z, a, .034) for z in np.linspace(-.38, .10, 7)]
        p.add(vm.tube(line, .013, 6, [.004] + [.014] * 5 + [.004]), "team")
    seat = [(-.40, .100, .050, 1.222), (-.36, .135, .062, 1.222), (-.26, .140, .050, 1.200), (-.10, .120, .046, 1.192), (.03, .100, .056, 1.204), (.09, .070, .070, 1.222), (.115, .040, .045, 1.232)]
    p.add(hero.along(seat, 14), {1: "8E4A6C", 2: LEATHER, 3: "4A3570"}[f])
    p.add(vm.tube([Vector((x, 1.262 + .012 * math.cos(x * 12), -.405 + .8 * x * x)) for x in np.linspace(-.12, .12, 7)], .016, 6), trim)
    # Girth, breast strap with the big team light on the chest, a band round the rump.
    for z, wide in ((.17, .045), (-.46, .034)):
        ring = [barrel_at(z, a, .006) for a in np.linspace(0, 360, 21)[:-1]]
        p.add(k.sweep(ring, (0, 0, 1), k.chamfered(wide, .014, .004), close=True), strap, flat=True)
    chest = [barrel_at(lerp(.18, .47, math.sin(math.pi * i / 10)), a, .010) for i, a in enumerate(np.linspace(-8, -172, 11))]
    chest = [Vector((v.x, .965 + (.02 * abs(math.cos(math.pi * i / 10))), v.z)) for i, v in enumerate(chest)]
    p.add(vm.tube(chest, .017, 6), strap)
    m = k.place(Vector((0, 1.075, .600)), Vector((0, .10, 1))) @ rot(x=90)
    p.add(vm.lathe([(.064, -.030), (.068, .006), (.056, .018), (.046, .012)], 18, cap1=False), metal, m)
    p.add(vm.lathe([(.048, .004), (.040, .018), (.018, .025), (.001, .026)], 16), "team", m)
    back = [barrel_at(-.72, a, .010) for a in np.linspace(20, 160, 9)]
    p.add(vm.tube(back, .014, 6, [.005] + [.015] * 7 + [.005]), "team")
    # Brackets that carry the guns, on the pivots the guns hang from.
    for q, n in ((1, "l"), (-1, "r")):
        w = s.on("_wing_" + n, like="root")
        w.add(vm.tube([Vector((.165 * q, .955, .05)), Vector((.33 * q, .930, .04)), Vector((.47 * q, .860, .03)), Vector((.545 * q, .845, .02))], .020, 7, [.026, .022, .020, .018]), metal)
        w.add(vm.ellipsoid(.040, .040, .040, 10, 7), metal, tr(.175 * q, .955, .05))
    # Bridle, on the horse's head.
    h = s.on("_muzzle", like="root")
    at = tr(*POLL) @ rot(x=NOSE_DOWN)

    def skull(z, a, lift=.004):
        w, hh, y = (float(np.interp(z, [r[0] for r in SKULL], [r[i] for r in SKULL])) for i in (1, 2, 3))
        return Vector(((w + lift) * math.cos(math.radians(a)), y + (hh + lift) * math.sin(math.radians(a)), z))
    for z, lean in ((.275, 0), (.0, .05)):
        ring = [skull(z + lean * math.sin(math.radians(a)), a, .005) for a in np.linspace(0, 360, 15)[:-1]]
        h.add(vm.tube(ring + ring[:1], .0085, 5), strap, at)
    for q in (0, 1):
        a = 180 * q
        h.add(vm.tube([skull(.03, a + (18 if not q else -18), .006), skull(.15, a, .006), skull(.275, a, .006)], .008, 5), strap, at)
        h.add(vm.ellipsoid(.017, .017, .010, 10, 5), "team", at @ k.place(skull(.275, a, .010), Vector((1 if not q else -1, 0, 0))))
        h.add(vm.ellipsoid(.017, .017, .010, 10, 5), metal, at @ k.place(skull(.02, a + (25 if not q else -25), .010), Vector((1 if not q else -1, .3, 0))))
    h.add(vm.tube([skull(.02 + .02 * math.sin(math.radians(a)), a, .009) for a in np.linspace(40, 140, 6)], .010, 5), "team", at)
    reins(s, strap, at @ skull(.275, 0, .016), metal)


def reins(s, strap, bit, metal):
    b = s.b
    root = b.mat("_ship")
    skull = b.bone("_muzzle")
    for node, hand, q in (("_throttle", Vector((.225, 1.390, .10)), 1), ("_stick", Vector((-.030, 1.405, .10)), -1)):
        grip = b.bone(node)
        end = Vector((bit.x * q, bit.y, bit.z))
        way = sea.smooth([hand, Vector((.185 * q, 1.335, .34)), Vector((.150 * q, 1.315, .62)), end], 5)
        line = b.mat(node).inverted()

        def rule(co, hand=hand, end=end, grip=grip):
            z = (root @ co).z
            t = smoothstep(hand.z + .02, end.z - .02, z)
            return {i: v for i, v in ((grip, 1 - t), (skull, t)) if v > .001}
        pen = s.on("_ship", rule, like="root")
        pen.add(vm.ribbon(way, [(1, .2, 0)] * len(way), .020, .008), strap)
        p = s.on(node)
        top = .135 if node == "_stick" else .100
        p.add(vm.tube([(0, top - .055, 0), (0, top, 0), (0, top + .055, 0)], .017, 7), strap)
        for d in (-.058, .058):
            p.add(vm.ellipsoid(.021, .012, .021, 9, 5), metal, tr(0, top + d, 0))


def guns(s, f):
    for q, n in ((1, "l"), (-1, "r")):
        p = s.on("_gun_" + n)
        z = rot(x=90)
        if f == 1:
            # A pop gun: a turned wooden barrel, tin rings, a cork on a string.
            p.add(vm.lathe([(.030, -.24), (.048, -.21), (.052, -.10), (.044, -.02), (.044, .22), (.050, .30), (.050, .50), (.058, .54), (.058, .575), (.040, .580), (.036, .52), (.0, .50)], 12, True, False), lambda co: sea.blend(sea.rgb("B5794A"), sea.rgb("D9A873"), .5 + .5 * math.sin(co[1] * 60 + co[0] * 90)), z)
            for y in (.0, .24, .555):
                p.add(vm.torus(.052 if y < .5 else .060, .009, 14, 5), GOLD, z @ tr(0, y, 0))
            p.add(vm.lathe([(.024, .53), (.032, .60), (.030, .635), (.0, .640)], 10), "C99A66", z)
            p.add(vm.tube([(0, .055, .56), (.03 * q, .085, .66), (.02 * q, .055, .72), (0, .010, .640)], .004, 4), "F4EFE2n")
            p.add(vm.lathe([(.047, .08), (.049, .12), (.047, .16)], 14, False, False), "team", z)
        else:
            metal, dark = (BRONZE, BRONZE_D) if f == 2 else (GOLD, "3A2A5C")
            p.add(vm.lathe([(.0, -.25), (.030, -.24), (.050, -.20), (.056, -.10), (.050, .02), (.040, .10), (.036, .40), (.040, .52), (.056, .575), (.060, .605), (.050, .612), (.036, .56), (.0, .52)], 11, True, False), metal, z)
            for y, r in ((-.10, .060), (.04, .053), (.30, .043), (.47, .045)):
                p.add(vm.torus(r, .008, 11, 4), dark, z @ tr(0, y, 0))
            p.add(vm.lathe([(.052, -.055), (.057, -.03), (.055, .0)], 14, False, False), "team", z)
            # Two small wings cast on the breech.
            for t in (-1, 1):
                for i in range(2):
                    way = Vector((.55 * t, .50 - .22 * i, -.9))
                    p.add(quill(Vector((.045 * t, .020, -.03 - .035 * i)), way, Vector((-.6 * t, 1, 0)), .15 - .02 * i, .020, nv=4), metal)
            if f == 3:
                bright(p, hero.star(4, .046, .013, .020), STAR, tr(0, 0, .600))


# ------------------------------------------------------------------ the pilot

def rider(s, f):
    suit, boot, sole = {1: ("F1E4C8", "5A2F45", "2A1822"), 2: ("DCCFB2", LEATHER_D, "2A1A10"), 3: ("F1ECDF", "C08C34", "3A2A1C")}[f]
    q = s.on("_legs", like="root")
    for side in (-1, 1):
        wk.leg(q, (.095 * side, 1.255, -.13), (.250 * side, 1.130, .110), (.262 * side, .850, .000), (.262 * side, .815, .150), suit, boot, sole, .058)
        # Stirrups.
        q.add(vm.tube([Vector((.262 * side + d, y, .075)) for d, y in ((-.052, .775), (-.048, .860), (0, .935), (.048, .860), (.052, .775))], .007, 5), BRASS if f == 1 else BRONZE if f == 2 else GOLD)
        q.add(k.bar(.115, .012, .050), BRASS if f == 1 else BRONZE if f == 2 else GOLD, tr(.262 * side, .772, .075))
    h = s.on("head")
    c = Vector((0, .14, -.02))
    metal = {1: BRASS, 2: BRONZE, 3: GOLD}[f]
    if f == 1:
        # A little fairground cap with a button and a chin strap over the helmet.
        h.add(vm.lathe([(.108, .0), (.116, .010), (.112, .062), (.100, .070), (.0, .074)], 20, False), "7C3F5E", tr(0, .278, -.035) @ rot(x=-10, z=8))
        h.add(vm.torus(.115, .010, 20, 5), GOLD, tr(0, .284, -.035) @ rot(x=-10, z=8))
        h.add(vm.ellipsoid(.018, .014, .018, 9, 5), GOLD, tr(-.012, .354, -.046))
    elif f == 2:
        # The bronze crest: a comb from brow to nape with a brush of white hair.
        way = [c + Vector((0, math.cos(a) * .186, math.sin(a) * .186)) for a in np.linspace(.85, -1.75, 13)]
        h.add(vm.ribbon(way, [(w - c).normalized() for w in way], .040, .026), BRONZE)
        r = hero.rng(3)
        for i in range(12):
            a = way[i].lerp(way[i + 1], .5)
            d = (a - c).normalized()
            h.add(k.block(.036, .075 + .022 * math.sin(math.pi * i / 11), .040, .006, (.75, 1.2)), "F6F2E8" if i % 2 else "E6DECF", k.place(a + d * .046, d) @ rot(x=90), flat=True)
        for t in (-1, 1):
            h.add(vm.ribbon([Vector((.158 * t, .235, .080)), Vector((.176 * t, .150, .085)), Vector((.160 * t, .060, .110))], [(t, 0, .4)] * 3, .050, .014), BRONZE)
        h.add(vm.tube([Vector((x, .262 - .4 * x * x, .128 - 1.2 * x * x)) for x in np.linspace(-.12, .12, 7)], .014, 6), BRONZE)
    else:
        # A thin gold circlet with a star at the brow, small wings at the ears.
        h.add(vm.tube([c + Vector((math.sin(a) * .166, .085 + .02 * math.cos(a), math.cos(a) * .176)) for a in np.linspace(0, 2 * math.pi, 19)], .010, 4), GOLD)
        bright(h, hero.star(4, .060, .017, .022, puff=.008), STAR, k.place(Vector((0, .252, .166)), Vector((0, .35, 1))))
        for t in (-1, 1):
            for i in range(3):
                h.add(quill(Vector((.176 * t, .150 + .018 * i, -.015)), Vector((.35 * t, .55 + .35 * i, -.8)), Vector((t, .2, .2)), .135 + .025 * i, .024, nv=4), "FBF3DC" if i % 2 else "F2D890")
    # The short cape, on its own pivot in every form, with a light on it.
    cloth, lining, edge = {1: ("7C3F5E", "F1E4C8", GOLD), 2: ("EDE4D0", "B9A98A", BRONZE), 3: ("F7F2E6", "3B2A5C", GOLD)}[f]
    p = s.on("_cape")

    def at(x, t):
        half = lerp(.150, .235, t ** .8)
        return Vector((x * half, -.30 * t, -.022 - .085 * t + .055 * x * x * (1 - .5 * t) - .016 * math.cos(x * 9.4) * t))
    g = [[at(x, t) for t in np.linspace(0, 1, 5)] for x in np.linspace(-1, 1, 11)]
    out, low = k.shell(g, .010)
    p.add(out, lining)
    p.add(low, cloth)
    p.add(vm.tube([at(x, 1) for x in np.linspace(-1, 1, 11)], .010, 5), edge)
    p.add(vm.tube([at(x, 0) + Vector((0, .004, 0)) for x in np.linspace(-1, 1, 9)], .016, 6), edge)
    p.add(vm.ribbon([at(x, .72) + Vector((0, 0, -.018)) for x in np.linspace(-.82, .82, 11)], [(0, .2, -1)] * 11, .030, .012), "team")
    if f == 3:
        stars = [(at(x, t) + Vector((0, 0, -.016)), (0, .1, -1), n) for x, t, n in ((-.6, .30, 1.0), (.0, .45, 1.4), (.55, .25, 1.0), (-.25, .2, .8), (.3, .5, .8))]
        bright(p, hero.dots(stars, .017), LINE)


def pole(s):
    """The fairground: a twisted brass pole through the saddle."""
    p = s.on("_ship", like="root")
    p.add(vm.cylinder(.020, .020, 1.32, 10, .003), BRASS, tr(0, .50, .185))
    for i in range(2):
        p.add(vm.tube([(math.cos(t + math.pi * i) * .021, .52 + 1.28 * t / 31.4, .185 + math.sin(t + math.pi * i) * .021) for t in np.linspace(0, 31.4, 46)], .0065, 3), GOLD_D)
    for y in (.50, 1.825):
        p.add(vm.ellipsoid(.034, .030, .034, 12, 7), BRASS, tr(0, y, .185))
    p.add(vm.lathe([(.050, 1.170), (.054, 1.205), (.030, 1.235)], 14, False, False), BRASS, tr(0, 0, .185))
    # Roses and drops of carved gold on the chest strap and the rump.
    for q in (-1, 1):
        for i, (z, a, r) in enumerate(((.30, -2, .034), (-.60, 30, .040), (-.60, -4, .030))):
            v = barrel_at(z, 180 - a if q < 0 else a, .012)
            m = k.place(v, Vector((q, math.sin(math.radians(a)), 0)))
            for j in range(5):
                t = 2 * math.pi * j / 5
                p.add(vm.ellipsoid(r * .55, r * .55, r * .32, 7, 4), "D88FA0" if i != 1 else "F2C5B4", m @ tr(math.cos(t) * r * .62, math.sin(t) * r * .62, 0))
            p.add(vm.ellipsoid(r * .42, r * .42, r * .42, 7, 5), GOLD, m @ tr(0, 0, .006))


def constellation(s):
    """A star at each joint and thin gold lines between them, just off the coat."""
    p = s.on("_ship", like="root")
    for q in (-1, 1):
        a = lambda z, d: barrel_at(z, 180 - d if q < 0 else d, .016)
        knots = [(a(-.74, 40), 1.2), (a(-.56, 8), 1.6), (a(-.50, 62), .8), (a(.34, 34), 1.1), (a(.30, -12), 1.6), (a(.0, -46), .8)]
        for i, j in ((0, 1), (0, 2), (1, 5), (5, 4), (4, 3), (2, 0)):
            u, v = knots[i][0], knots[j][0]
            mid = (u + v) / 2
            zz = mid.z
            deg = math.degrees(math.atan2(mid.y - .975, abs(mid.x)))
            m = barrel_at(zz, 180 - deg if q < 0 else deg, .014)
            bright(p, vm.tube(sea.smooth([u, m, v], 2), .0060, 3), LINE)
        bright(p, hero.dots([(v, (q, .2, 0), n) for v, n in knots], .026), STAR)
        n = "l" if q > 0 else "r"
        x = .118 * q
        for node, pts in (("_fore_leg_" + n, [(x * 1.7, .880, .40), (x * 1.50, .760, .610)]), ("_cannon_" + n, [(x * 1.45, .755, .625), (x * 1.42, .585, .455)]), ("_hind_" + n, [(x * 1.95, .800, -.60), (x * 1.55, .660, -.840), (x * 1.42, .535, -1.000)])):
            pen = s.on(node, like="root")
            bright(pen, vm.tube([Vector(v) for v in pts] if len(pts) > 2 else [Vector(pts[0]), (Vector(pts[0]) + Vector(pts[1])) / 2, Vector(pts[1])], .0060, 3), LINE)
            bright(pen, hero.dots([(Vector(v), (q, 0, 0), 1.0) for v in pts], .024), STAR)
        nk = s.on("_neck", like="root")
        pts = [Vector((.120 * q, 1.13, .47)), Vector((.092 * q, 1.29, .575)), Vector((.074 * q, 1.44, .670))]
        bright(nk, vm.tube(pts, .0060, 3), LINE)
        bright(nk, hero.dots([(v, (q, .1, 0), 1.1) for v in pts], .024), STAR)
        h = s.on("_muzzle", like="root")
        m = tr(*POLL) @ rot(x=NOSE_DOWN)
        pts = [m @ Vector((.092 * q, -.03, .06)), m @ Vector((.070 * q, .010, .20)), m @ Vector((.056 * q, .012, .36))]
        bright(h, vm.tube(pts, .0055, 3), LINE)
        bright(h, hero.dots([(pts[0], (q, 0, 0), .9), (pts[2], (q, 0, 0), .9)], .022), STAR)


def build(b, form=1):
    s = Skin(b, __file__, form)
    s.body(drop=wk.SHIP + ["controls", "scarf"], change=wk.no_hose)
    horse(s, form)
    hair(s, form)
    wings(s, form)
    harness(s, form)
    guns(s, form)
    rider(s, form)
    if form == 1:
        pole(s)
    elif form == 3:
        constellation(s)
