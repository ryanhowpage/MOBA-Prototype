"""Coral Reef (Deep Space): Matriarch as an old reef that walks. Her hide is
sea-worn stone with coralline crust and barnacles, her ears wide fan coral,
violet to orange, her tusks white branching coral (the right one still broken
short), and an ally rides in a giant clam between two lamps of pearl. Three
schools of small fish swim round her and four anemones sway on her."""

import math
import random

import bmesh
import vm
from skinkit import Skin
from skins import _elephant as e
from skins import _sea_life as sea
from skins._elephant import INKED, PLAIN, S, m
from skins._sea_life import Paint, blend, ramp, rgb, smooth
from vm import Vector, lerp, rot, tr

STONE, PALE, DARK, CRUST, ALGAE = "A8957A", "DCCBA8", "64584E", "A0688E", "8A8650"
FAN = ["5A3A78", "8A4C9C", "C4608C", "F0843C", "FFB46A"]


def stone(p, tone):
    c = blend(rgb(STONE), rgb(PALE), .5 + 1.5 * e.fan_noise(p, 1.7) + .4 * (p[2] - 1.6))
    c = blend(c, rgb(CRUST), (e.fan_noise(p + Vector((7, 0, 0)), 2.6) - .08) * 5.5)
    c = blend(c, rgb(ALGAE), (e.fan_noise(p + Vector((0, 9, 0)), 3.1) - .16) * 5)
    pit = e.fan_noise(p, 11)
    if pit > .28:
        c = blend(c, rgb(DARK), .6)
    t = tone ** 1.7
    return tuple(min(max(x * t, 0), 1) for x in c)


# ---------------------------------------------------------------- her head

def fan_ear(b, side, weights, inner, tip):
    """Fan coral: ribs and side twigs, an uneven web between them."""
    rng = random.Random(4 if side > 0 else 9)
    edge = lambda v: .84 + .05 * math.sin(v * 31 + side) + .04 * math.sin(v * 57)
    pt = lambda u, v: m.ear_point(side, u, v)
    web = m.sheet(lambda u, v: pt(u * edge(v), v), 5, 30, .022)
    spots = [(m.at(pt(i / 14, j / 40)), i / 14, j / 40) for i in range(15) for j in range(41)]

    def near(co):
        return min(spots, key=lambda q: (q[0] - co).length_squared)[1:]

    def paint(co, extra=0.0):
        u, v = near(co)
        c = ramp(FAN, u * .92 - .06 + .22 * e.fan_noise(co, 6))
        return tuple(x * (.92 + .16 * math.sin(v * 95)) for x in c)
    b.add(web, INKED, weights, color=paint)
    ribs, twigs = [], []
    n = 9
    for i in range(n):
        v0, v1 = lerp(.30, .70, i / (n - 1)), lerp(.05, .955, i / (n - 1))
        way = lambda u, v0=v0, v1=v1, w=rng.uniform(0, 6): (u, lerp(v0, v1, min(u * 1.5, 1)) + .012 * math.sin(u * 9 + w))
        line = [m.at(pt(*way(u))) for u in (.05, .29, .53, .77, 1.0)]
        ribs.append(vm.tube(line, .01, 4, [S * r for r in (.036, .030, .024, .018, .007)]))
        for q, u in enumerate((.36, .52, .68, .82)):
            for sgn in ((1, -1) if q % 2 else (1 if (i + q // 2) % 2 else -1,)):
                a = way(u)
                ln = rng.uniform(.13, .19)
                far = (min(u + ln, 1.0), min(max(a[1] + sgn * .052 * (1.25 - .5 * u), .035), .965))
                mid = ((a[0] + far[0]) / 2 - .015, lerp(a[1], far[1], .65))
                twigs.append(vm.tube([m.at(pt(*a)), m.at(pt(*mid)), m.at(pt(*far))], .01, 3, [S * .020, S * .016, S * .006]))
    c0 = [rgb(h) for h in ("6A3C80", "D8703C", "FFC890")]
    glow = lambda co: blend(blend(c0[0], c0[1], near(co)[0] * 2.4 - .3), c0[2], near(co)[0] * 2.2 - 1.1)
    b.add(vm.merge(*ribs), INKED, weights, color=glow)
    b.add(vm.merge(*twigs), PLAIN, weights, color=glow)
    dots = []
    for _ in range(20):  # polyps that shine
        r = rng.choice((.010, .013, .018)) * S
        p = pt(rng.uniform(.35, .82), rng.uniform(.08, .92)) + Vector((0, rng.choice((1, -1)) * .024, 0))
        dots.append(vm.moved(vm.ellipsoid(r, r, r, 4, 2), tr(*m.at(p))))
    b.add(vm.merge(*dots), m.STAR, weights, ao=False)


def branch(b, head, pts, radii, twigs, seed):
    """A tusk of white coral: the default tusk's own curve, with twigs."""
    rng = random.Random(seed)
    white = lambda co: blend(rgb("E8DCCB"), rgb("FFFBF2"), .5 + 3 * e.fan_noise(co, 9))
    b.add(m.tube(pts, radii, 12, 8), INKED, head, color=white)
    line = m.spline(pts, 24)
    for t, d, ln in twigs:
        i = int(t * 24)
        p, d = line[i], Vector(d).normalized()
        r = float(lerp(.040, .022, t))
        elbow = p + d * ln * .55
        fwd = (line[min(i + 1, 24)] - line[max(i - 1, 0)]).normalized()
        end = elbow + (d + fwd * .9).normalized() * ln * .55
        b.add(m.tube([p, elbow, end], (r, r * .8, r * .35), 4, 6), INKED, head, color=white)
        two = elbow + (d - fwd * .5 + Vector((rng.uniform(-.4, .4), 0, .3))).normalized() * ln * .42
        b.add(m.tube([elbow - d * .01, (elbow + two) / 2, two], (r * .75, r * .6, r * .28), 2, 5), INKED, head, color=white)


def tusks(b, head):
    whole = [(.17, -1.30, 1.86), (.24, -1.52, 1.68), (.31, -1.82, 1.60), (.33, -2.12, 1.68), (.27, -2.36, 1.90), (.20, -2.44, 2.08)]
    branch(b, head, whole, (.076, .080, .070, .056, .038, .012), [(.36, (.9, -.1, .5), .19), (.50, (.5, -.3, -.8), .15), (.60, (.8, -.2, .7), .20), (.74, (-.4, -.7, .5), .16), (.84, (.8, -.4, .4), .14)], 1)
    short = [(-.17, -1.30, 1.86), (-.24, -1.52, 1.68), (-.31, -1.80, 1.60), (-.325, -1.96, 1.62)]
    branch(b, head, short, (.076, .080, .074, .066), [(.66, (-.9, -.1, .5), .15), (.97, (-.3, -1, .5), .15), (.97, (.4, -1, -.2), .13), (.94, (-.2, -.8, -.9), .11)], 2)


# ---------------------------------------------------------------- the clam

def valve(b, weights, place, lid):
    """One half of a giant clam, five deep folds, hinge at the back. `place`
    maps a point of the shut clam (concept space, from the seat) to where it is."""
    rx, ry, folds, nu, nv = .50, .46, 7, 4, 42
    paint, bm = Paint(), bmesh.new()

    def spot(u, a, inner):
        # a: 0 at the hinge (back), +-pi at the front.
        front = .5 - .5 * math.cos(a)
        wave = math.cos(a * folds) * min(front * 2.2, 1)
        r = u * (1 + (.075 * wave + .03) * u ** 2) * (.955 if inner else 1.0)
        x, y = math.sin(a) * rx * r, .04 + math.cos(a) * ry * r
        if lid:
            z = .20 + .24 * (1 - u ** 2.4) - (.030 if inner else 0) - .055 * wave * u ** 4
        else:
            z = -.045 + .245 * u ** 2.6 + (.030 if inner else 0) - .055 * wave * u ** 4 * front
        return Vector((x, y, z))
    sides = []
    for inner in (False, True):
        rows = []
        for i in range(nu + 1):
            u = (i / nu) ** .8 if i else 0.0
            row = []
            for j in range(nv if i else 1):
                a = 2 * math.pi * j / nv
                crest = .5 + .5 * math.cos(a * folds)
                if inner:  # the mantle: a violet lip spotted with orange, pearl inside
                    c = blend(rgb("F6E6DC"), rgb("E6C4D6"), u * 1.6)
                    if u > .72:
                        c = blend(rgb("6A3A90"), rgb("B05AB8"), crest) if (j + i) % 4 else rgb("FFB060")
                else:
                    c = blend(rgb("8E5A44"), rgb("FFEFD2"), crest * 1.05 + .22 * (i % 2) - .1)
                row.append(paint.vert(bm, m.at(e.SEAT + place(spot(u, a, inner))), c))
            rows.append(row)
        for j in range(nv):
            q = (j + 1) % nv
            bm.faces.new((rows[0][0], rows[1][j], rows[1][q]))
            for a, c in zip(rows[1:], rows[2:]):
                bm.faces.new((a[j], c[j], c[q], a[q]))
        sides.append(rows)
    for j in range(nv):
        q = (j + 1) % nv
        bm.faces.new((sides[0][-1][j], sides[1][-1][j], sides[1][-1][q], sides[0][-1][q]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    b.add(e.thin(bm, .8), INKED, weights, color=paint)


def clam(b):
    seat, lid = b.bone("_seat"), b.bone("_lid")
    valve(b, seat, lambda p: p, False)
    hinge = Vector((0, .42, .04))
    c, s = math.cos(1.75), math.sin(1.75)

    def open_(p):  # turned back over the hinge, as rotation.x -1.75 would
        q = p - hinge
        return hinge + Vector((q.x, q.y * c + q.z * s, -q.y * s + q.z * c))
    valve(b, lid, open_, True)
    # A cushion of soft mantle, and the clam's foot of coral rubble under it.
    b.add(vm.moved(vm.ellipsoid(.27 * S, .06 * S, .25 * S, 16, 6), tr(*m.at(e.SEAT + Vector((0, 0, .055))))), INKED, seat, color=lambda co: blend(rgb("8A4C9C"), rgb("D88AC0"), .5 + 4 * e.fan_noise(co, 14)))
    rng = random.Random(5)
    for i in range(14):
        a = 2 * math.pi * i / 14
        p = e.SEAT + Vector((math.cos(a) * .36, math.sin(a) * .34, -.085))
        r = rng.uniform(.06, .095) * S
        b.add(vm.moved(vm.ellipsoid(r, r * .8, r, 7, 4), tr(*m.at(p))), INKED, seat, color=m.flat(rng.choice(("938C82", "A87A98", "C4BBA6", "D8804C"))), flat=True)
    # The lamps: a pearl with the team's light in a small shell on a coral arm.
    for sgn, lamp in ((1, b.bone("_lamp_l")), (-1, b.bone("_lamp_r"))):
        z = e.SEAT.z
        b.add(m.tube([(.30 * sgn, .0, z - .04), (.41 * sgn, -.03, z + .02), (.47 * sgn, -.02, z - .01)], (.034, .026, .022), 5, 6), INKED, seat, color=m.flat("F4EDE0"))
        for q in (1,):
            bm, paint = sea.scallop(.135 * S, ribs=5, spread=70, cup=.34, stops=("E0A0A8", "FFF1E2"), nv=4, thick=.007)
            local = tr(*m.at((.47 * sgn, -.02, z - .01))) @ rot(y=90 * q) @ rot(x=38 if q > 0 else 38)
            b.add(bm, INKED, lamp, local=local @ tr(0, -.01, -.03), color=paint)
        b.add(vm.moved(vm.ellipsoid(.062 * S, .062 * S, .062 * S, 12, 8), tr(*m.at((.47 * sgn, -.02, z + .085)))), "team", lamp, ao=False)


# ---------------------------------------------------------------- what lives on her

def anemone(b, node, d, r, seed, stops, foot, n=11):
    """Tentacles round a short stalk, growing along concept direction d."""
    rng = random.Random(seed)
    d = (m.at(Vector(d)) - m.at((0, 0, 0))).normalized()
    turn = d.to_track_quat("Y", "X").to_matrix().to_4x4()
    bone = b.bone(node)
    b.add(vm.lathe([(r * .95, -r * .55), (r * .80, r * .10), (r * .95, r * .42), (r * .5, r * .50), (.001, r * .46)], 12), INKED, bone, at=node, local=turn, color=m.flat(foot))
    for ring, (count, far, up) in enumerate(((n, 1.15, .95), (n // 2, .55, 1.35))):
        for i in range(count):
            a = 2 * math.pi * (i + .5 * ring) / count + rng.uniform(-.12, .12)
            c, s_ = math.cos(a), math.sin(a)
            h, f = up * rng.uniform(.85, 1.15) * r, far * rng.uniform(.85, 1.1) * r
            pts = [(c * r * .62, r * .40, s_ * r * .62), (c * (r * .62 + f * .45), r * .40 + h * .62, s_ * (r * .62 + f * .45)), (c * (r * .62 + f * .75), r * .40 + h, s_ * (r * .62 + f * .75))]
            top = r * .40 + h
            b.add(vm.tube([Vector(p) for p in pts], .01, 4, [r * .19, r * .15, r * .11]), PLAIN, bone, at=node, local=turn, color=lambda co, top=top: ramp(stops, (co[1] - r * .4) / (top - r * .4)))


def sponge(p, n, hide, seed, tone, count=4):
    """Tube sponges in a bunch."""
    rng = random.Random(seed)
    for i in range(count):
        a = 2 * math.pi * i / count + rng.random()
        ln, r = rng.uniform(.10, .21), rng.uniform(.030, .042)
        prof = [(r * .8, -.03), (r, ln * .5), (r * 1.12, ln), (r * .74, ln * 1.01), (r * .60, ln * .72), (.001, ln * .70)]
        local = tr(math.cos(a) * .050, 0, math.sin(a) * .050) @ rot(x=math.sin(a) * 20, z=-math.cos(a) * 20)
        bm = vm.moved(e.thin(vm.lathe(prof, 8), .7), local)
        hide.set(p, n, bm, lambda co, ln=ln: blend(rgb(tone[0]), rgb(tone[1]), co[1] / ln) if (co - Vector((0, ln, 0))).length > .0 else rgb(tone[0]))


def life(b, h):
    rng = random.Random(21)
    # Barnacles: in colonies on the shoulders, flanks, rump, legs and brow.
    rays, size = [], []
    for y, deg, n, spread in ((-.42, 62, 6, .20), (-.30, -100, 7, .20), (.92, 66, 6, .18), (1.02, -52, 6, .16), (.30, 112, 5, .22), (.05, -118, 4, .18)):
        for i in range(n):
            q, w = h.flank(y + rng.gauss(0, spread * .55), deg + rng.gauss(0, spread * 55))
            rays.append((q, w))
            size.append(rng.uniform(.024, .046))
    for x, y in ((1, -.44), (-1, -.44), (1, .74), (-1, .74)):
        for i in range(3):
            a = rng.uniform(-1.2, 1.2)
            rays.append(((.32 * x, y, rng.uniform(.42, .95)), (x * math.cos(a), math.sin(a), 0)))
            size.append(rng.uniform(.016, .032))
    for i in range(5):
        a = rng.uniform(-1.1, 1.1)
        rays.append(((0, -1.06, 2.2), (math.sin(a), -.55 + rng.uniform(-.2, .3), math.cos(a))))
        size.append(rng.uniform(.020, .032))
    pts, nrm = h.land([r[0] for r in rays], [r[1] for r in rays], .12)
    for p, n, r in zip(pts, nrm, size):
        bm, paint = sea.barnacle(r, 1.0, 6)
        h.set(p, n, e.thin(bm, .62), paint, lift=-.008)
    # Starfish.
    for y, deg, r, tone in ((.52, 98, .105, ("FFC878", "F08A3C")), (-.36, -64, .085, ("E8A8D8", "9A5AB0")), (.98, -82, .095, ("FFC878", "E8703C"))):
        (p,), (n,) = h.land(*[[q] for q in h.flank(y, deg)])
        bm, paint = sea.starfish(r, tone)
        h.set(p, n, vm.moved(e.thin(bm, .6), rot(x=-90)), lambda co, paint=paint: paint((co[0], -co[2], co[1])), turn=rng.uniform(0, 70), lift=.004)
    # Shelves of plate coral down each flank.
    for y, deg, r in ((-.20, 78, .15), (-.02, 92, .12), (.66, 84, .16), (-.12, -82, .16), (.80, -88, .15)):
        (p,), (n,) = h.land(*[[q] for q in h.flank(y, deg)])
        bm, paint = sea.scallop(r, ribs=5, spread=88, cup=.12, stops=("7A4A84", "E0885C") if deg > 0 else ("7A4A3A", "F0A860"), nv=4, thick=.016, ripple=.05)
        out = (m.at(Vector(n)) - m.at((0, 0, 0))).normalized()
        flat = Vector((out.x, .28, out.z)).normalized()
        side = flat.cross(Vector((0, 1, 0))).normalized()
        up = side.cross(flat)
        at = m.at(Vector(p) - Vector(n) * .05)
        mat = vm.Matrix(((side.x, flat.x, up.x, at.x), (side.y, flat.y, up.y, at.y), (side.z, flat.z, up.z, at.z), (0, 0, 0, 1)))
        b.add(e.thin(bm, .6), INKED, h.fixed(p), local=mat, color=paint)
    # Branching coral where the default has glass: spine, shoulders, rump.
    white, rose, gold = ["D8C8B8", "FFFBF2"], ["8A4C9C", "E88AA8", "FFD8D0"], ["B0502C", "F0883C", "FFD890"]
    for y, deg, up, size, tone, seed in ((-.56, 6, (0, -.3, 1), .40, gold, 3), (-.62, -22, (-.5, -.2, 1), .28, rose, 4), (-.44, -46, (-.9, -.2, .9), .30, gold, 5), (-.56, 42, (.8, -.4, .9), .22, white, 6),
                                       (1.10, -14, (-.3, .6, 1), .30, rose, 7), (1.02, 36, (.7, .5, .8), .26, gold, 8), (-.30, 20, (.3, 0, 1), .20, rose, 9)):
        (p,), (n,) = h.land(*[[q] for q in h.flank(y, deg)])
        way = m.at(Vector(up)) - m.at((0, 0, 0))
        bm, paint = sea.coral(m.at(Vector(p) - Vector(n) * .02), way, size, tone, seed, 2, .024)
        b.add(e.thin(bm, .55), INKED, h.fixed(p), color=paint)
    for (y, deg), seed, tone in (((-.62, 24), 2, ("C8602C", "FFC860")), ((.98, 60), 6, ("7A4490", "D890D0"))):
        (p,), (n,) = h.land(*[[q] for q in h.flank(y, deg)])
        sponge(p, n, h, seed, tone)
    # A low crown of coral on the brow, round the anemone.
    for x, y, up, size, tone, seed in ((.17, -1.12, (.5, -.3, 1), .20, gold, 11), (-.15, -1.10, (-.5, -.3, 1), .24, rose, 12), (0, -.94, (0, .4, 1), .20, white, 13)):
        (p,), (n,) = h.land([(x * .7, y, 2.25)], [(x * .6, 0, 1)])
        bm, paint = sea.coral(m.at(p), m.at(Vector(up)) - m.at((0, 0, 0)), size, tone, seed, 2, .019)
        b.add(e.thin(bm, .5), INKED, h.head, color=paint)


def carpet(b, h):
    """Soft coral where the riding blanket was, eelgrass along its edge."""
    fn = e.drape(.0, -.10, .78, 6)
    wob = lambda u, v: fn(.5 + (u - .5) * (1 + .05 * math.sin(v * 19)), v + .03 * math.sin(u * 23) * (1 if v > .5 else -1) * abs(2 * v - 1))
    vein = lambda co: blend(rgb("2C5A62"), rgb("6FA6A0"), .5 + .5 * math.sin(28 * co[2] + 9 * e.fan_noise(co, 7) + 20 * co[1]))
    b.add(m.sheet(wob, 18, 5, .045), INKED, h.body, color=vein)
    rng = random.Random(8)
    blades = []
    for x in (0, 1):
        for j in range(15):
            p = Vector(fn(x, .02 + .96 * j / 14)) + Vector((0, 0, .03))
            out = Vector((1 if x else -1, 0, 0))
            ln = rng.uniform(.16, .30)
            sway = rng.uniform(-.06, .06)
            pts = [m.at(p), m.at(p + out * .035 + Vector((sway * .4, sway * .5, -ln * .5))), m.at(p + out * .02 + Vector((0, sway, -ln)))]
            blades.append(vm.moved(vm.tube(pts, .01, 3, [.020 * S, .032 * S, .004 * S]), tr(0, 0, 0)))
    b.add(vm.merge(*blades), PLAIN, h.body, color=lambda co: blend(rgb("C8A84A"), rgb("6E7A3A"), .5 + 5 * e.fan_noise(co, 8)))
    for y in (-.03, .70):  # two ropes hold the clam on
        rope = lambda co, y=y: blend(rgb("7A6242"), rgb("D8C294"), .5 + .5 * math.sin(math.atan2(co[1] - 1.17, co[0]) * 46 + co[2] * 60))
        h.girth(y, .055, .038, rope, n=22)
    # Pearls in the ropes: the team's light on her flanks.
    for y in (-.03, .70):
        for deg in (88, 106, -88, -106):
            (p,), (n,) = h.land(*[[q] for q in h.flank(y, deg)])
            h.set(p, n, vm.lathe([(.050, .0), (.056, .035), (.036, .042)], 7, False, False), "F2E2CC", lift=.015)
            h.set(p, n, vm.moved(vm.ellipsoid(.038, .038, .038, 7, 5), tr(0, .052, 0)), None, "team", lift=.015, ao=False)


def fish(b, i, node, tail):
    """Five small fish, nose to +Z; every other one moves with the fins."""
    rng = random.Random(30 + i)
    kinds = (("F08A2C", "FFF3DE"), ("F2C23C", "FFF8D0"), ("A766D0", "FFC890"))[i]
    for q in range(5):
        on = node if q % 2 == 0 else tail
        p = Vector(((-.07, .05, -.02, .09, -.06)[q], (.02, .09, -.08, -.02, .10)[q], .17 - .085 * q))
        ln = rng.uniform(.060, .074)
        c = lambda co, ln=ln, p=p: rgb(kinds[1]) if abs(co[2] - p.z - ln * .2) < ln * .28 else rgb("2A2030") if co[2] > p.z + ln * .8 else rgb(kinds[0])
        b.add(vm.moved(vm.ellipsoid(ln * .30, ln * .62, ln, 6, 4), tr(*p)), PLAIN, b.bone(on), at=on, color=c)
        fin = vm.slab([(0, 0), (-ln * .85, ln * .75), (-ln * .50, 0), (-ln * .85, -ln * .75)], ln * .16, .001, 1)
        b.add(vm.moved(fin, tr(p.x, p.y, p.z - ln * .75) @ rot(y=-90)), PLAIN, b.bone(on), at=on, color=m.flat(kinds[0]))


def build(b):
    s = Skin(b, __file__)
    e.colors(HIDE="8B8794", DARK="4E4A50", NAIL="EADBC4", STRAP="A88C5E", BRASS="D9A86A", TUFT="7A7A3C", CLOTH="2C5A62")
    h = e.Herd(b)
    e.thinner(h.hide(3700, stone)[1:], .42)
    lids = h.part(m.face, h.head)
    h.drop(lids[6:])  # her glass tusks and their rings
    for p in lids[1:3] + lids[4:6]:
        p["color"] = m.flat("5A4A58")
    tusks(b, h.head)
    nose = h.part(m.trunk, h.nose, h.head)
    e.thinner(nose[:1], .6)
    h.repaint(nose[:1], stone)
    h.repaint(nose[-1:], stone)
    h.ears(lambda *a: fan_ear(b, *a))
    carpet(b, h)
    clam(b)
    e.thinner(h.part(m.collar, h.body, h.neck)[:2], .6)
    e.anklets(b, h, "C8AE7C")
    end = h.part(m.tail, b.bone("_tail[0]"), b.bone("_tail[1]"))
    h.repaint(end[:1], stone)
    life(b, h)
    pink, orange, violet = ["B0486E", "F29AB0", "FFF0D8"], ["C8602C", "F8A84C", "FFF3C8"], ["5E3A8C", "B07AD0", "FFD8B0"]
    anemone(b, "_anemones[0]", (0, -.2, 1), .080, 1, pink, "8A4C5E")
    anemone(b, "_anemones[1]", (.75, -.2, .75), .092, 2, violet, "6A4A7C")
    anemone(b, "_anemones[2]", (-1, 0, .55), .085, 3, orange, "8A5236")
    anemone(b, "_anemones[3]", (.1, .5, 1), .090, 4, pink, "8A4C5E")
    for i in range(3):
        fish(b, i, "_fish[%d]" % i, "_fins[%d]" % i)
