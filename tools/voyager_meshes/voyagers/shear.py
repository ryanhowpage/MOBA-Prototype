"""Shear, Fighter (Kestrel industry): a lean hull-cutter with a plasma saw for
a right forearm.

Made by Opus 5.6 (Dec 2026): a sealed leather-wrapped helmet with a dark glass
window, and over it a faceted welding mask on a brow hinge with one glowing
slit; a leather jacket under a tan canvas cape, a split apron with scorched
hems, short jacket tails, and a ring of tags cut from hulls at the hip. A
plasma cell and an air bottle ride on the back. The left hand wears a flared
welding gauntlet. The saw is an eight-sided housing with a drive disk, a
checked cowl and a broad clipped blade: dark teeth on the back, heat colors
behind the glowing teeth on the edge. The sparks stay as effects.

The splash art is turned to show the flat of the blade: redraw it with
portraits.tscn -- splash only=shear yaw=-12
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

JACKET = "hull+ink"
PANTS = "trim+ink"
TAN = "paint2+ink"
STEEL = "rgb:B4B2AC+metal+ink"
IRON = "rgb:4A4A4C+metal+ink"
BRIGHT = "rgb:B4B2AC+metal"  # steel for small teeth and fins, which an outline would fill in
BRASS = "rgb:C08A3E+metal"
PAINT = "rgb:FFFFFF+ink"  # painted per vertex, with an outline
PLAIN = "rgb:FFFFFF"  # painted per vertex, for small marks
BLADE = "var:_blade_mat"
APRON, CHAR, BLACK, STITCH, CANVAS = "94683C", "2A1C14", "1E1A18", "D8BE8E", "C2A578"
MASK, OCHRE = "3A393B", "C98A2B"


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


BODY = k.Skin([(.700, .118, .102), (.655, .192, .132), (.600, .230, .150), (.520, .234, .158), (.420, .216, .152), (.330, .194, .142),
               (.285, .196, .145), (.245, .186, .136), (.200, .192, .141), (.150, .186, .137), (.060, .194, .142), (-.020, .190, .140)], 2.5)
HELM = k.Skin([(.176, .076, .090), (.150, .106, .124), (.105, .128, .148), (.040, .136, .156), (-.025, .134, .152), (-.080, .121, .137),
               (-.125, .100, .114)], 2.3)
# The helmet sits a little behind the head joint, to leave room for the mask.
AT = tr(0, .020, -.018)


def solid(grid, thick):
    """A closed plate from a grid of points facing away from the head, `thick`
    deep toward it."""
    nu, nv = len(grid), len(grid[0])
    mid = Vector((0, 0, 0))
    bm = vm.bmesh.new()
    a = [[bm.verts.new(p) for p in row] for row in grid]
    b = []
    for row in grid:
        b.append([bm.verts.new(Vector(p) - (Vector((p[0], 0, p[2])) - mid).normalized() * thick) for p in row])
    for i in range(nu - 1):
        for j in range(nv - 1):
            bm.faces.new((a[i][j], a[i + 1][j], a[i + 1][j + 1], a[i][j + 1]))
            bm.faces.new((b[i][j], b[i][j + 1], b[i + 1][j + 1], b[i + 1][j]))
    loop = [(i, 0) for i in range(nu)] + [(nu - 1, j) for j in range(1, nv)] + [(i, nv - 1) for i in range(nu - 2, -1, -1)] + [(0, j) for j in range(nv - 2, 0, -1)]
    for q in range(len(loop)):
        (i, j), (m, n) = loop[q], loop[(q + 1) % len(loop)]
        bm.faces.new((a[i][j], b[i][j], b[m][n], a[m][n]))
    vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ head

def helmet(b, h):
    """The sealed helmet: what shows when the mask flips up."""
    b.add(HELM.mesh(28, cap0=.30, cap1=0), JACKET, h, at="head", local=AT)
    ys, half = (.098, .070, .030, -.012, -.036), (50, 60, 64, 58, 44)
    glass, back = HELM.sheet([-a for a in half], list(half), list(ys), .007, .010, 11)
    b.add(vm.merge(glass, back), PAINT, h, at="head", local=AT, ao=False, color=k.fade("20282C", "6E8790", -.03, .09, 1))
    edge = [HELM.around(-a, y, .008)[0] for a, y in zip(half, ys)] + [HELM.around(d, -.038, .008)[0] for d in (-22, 0, 22)]
    edge += [HELM.around(a, y, .008)[0] for a, y in reversed(list(zip(half, ys)))] + [HELM.around(d, .100, .008)[0] for d in (25, 0, -25)]
    b.add(vm.tube(edge + edge[:1], .0080, 6), STEEL, h, at="head", local=AT)
    for deg, w in ((-34, .012), (-24, .006)):
        p, n = HELM.around(deg, .034, .010)
        b.add(k.bar(w, .056, .003), PLAIN, h, at="head", local=AT @ k.place(p, n) @ rot(z=-22), ao=False, color=flat("D8E6E8"))
    # A canvas strip over the crown, stitched down both sides.
    top = [(math.radians(a), r) for a, r in ((62, .0), (42, .0), (20, .0), (0, .0), (-20, .0), (-42, .0), (-62, .0), (-84, .0))]
    strip, normals = [], []
    for a, _ in top:
        d = Vector((0, math.cos(a), math.sin(a)))
        r = 1.0 / math.sqrt((d.y / .176) ** 2 + (d.z / .162) ** 2)
        strip.append(Vector((0, .034, 0)) + d * (r + .006))
        normals.append(d)
    b.add(vm.ribbon(strip, normals, .074, .014), TAN, h, at="head", local=AT)
    for s in (-1, 1):
        b.add(vm.tube([p + n * .001 + Vector((.029 * s, 0, 0)) for p, n in zip(strip, normals)], .0032, 4), PLAIN, h, at="head", local=AT, color=flat("6B4B2E"))
        # Ear cups, and the seam of the leather wrap.
        e = AT @ tr(.126 * s, .022, -.046) @ rot(z=-90 * s)
        b.add(vm.cylinder(.044, .038, .026, 14, .006), IRON, h, at="head", local=e)
        b.add(vm.cylinder(.018, .016, .012, 10, .003), "team", h, at="head", local=e @ tr(0, .024, 0), ao=False)
        b.add(vm.tube([HELM.around(s * a, -.052, .002)[0] for a in range(84, 181, 16)], .0045, 5), PLAIN, h, at="head", local=AT, color=flat("2E2019"))
    # Breather under the glass, and the neck lock.
    p, n = HELM.around(0, -.080, .006)
    b.add(k.block(.086, .050, .036, .008), IRON, h, at="head", local=AT @ k.place(p, n), flat=True)
    b.add(vm.band(-.146, -.108, .116, .128, 2.2, .026, 22), STEEL, h, at="head", local=AT)


# Mask outline per height: the side edge, the turn of the cheek, the front edge.
MASK_ROWS = [(.134, (.126, .030), (.112, .102), (.062, .148)), (.084, (.163, .000), (.138, .104), (.082, .167)),
             (.000, (.166, -.008), (.141, .102), (.085, .175)), (-.074, (.146, .008), (.122, .106), (.069, .180)),
             (-.142, (.074, .070), (.064, .122), (.040, .172))]


def mask(b, h):
    """The welding mask: six flat faces round one framed slit."""
    m = b.bone("_mask")
    at = tr(0, -.112, -.13)
    cols = [[(-r[c][0], r[0], r[c][1]) for r in MASK_ROWS] for c in (1, 2, 3)] + [[(r[c][0], r[0], r[c][1]) for r in MASK_ROWS] for c in (3, 2, 1)]
    b.add(k.bevel(solid(cols, .012), .0035), PAINT, m, at="_mask", local=at, flat=True, color=k.fade("2A2624", MASK, -.14, -.02, 1))
    front = at @ tr(0, .043, .1710) @ rot(x=-7.5)
    b.add(k.plate([(-.078, -.026), (-.066, -.038), (.066, -.038), (.078, -.026), (.074, .034), (.062, .040), (-.062, .040), (-.074, .034)], .026, .006),
          STEEL, m, at="_mask", local=front, flat=True)
    b.add(k.block(.128, .052, .030, .004), PLAIN, m, at="_mask", local=front @ tr(0, .001, .001), flat=True, color=flat("120F0E"))
    b.add(k.block(.112, .023, .036, .004), "core", m, at="_mask", local=front @ tr(0, .001, .001), ao=False, flat=True)
    for x in (-1, 1):
        for y in (-.029, .031):
            b.add(vm.ellipsoid(.0052, .0052, .005, 6, 4), BRASS, m, at="_mask", local=front @ tr(.069 * x, y, .013))
    # Brow plate with a checked strip, and the hinge.
    b.add(k.block(.150, .026, .022, .005), PLAIN, m, at="_mask", local=at @ tr(0, .106, .154) @ rot(x=-22), flat=True, color=flat(CANVAS))
    for i in range(6):
        b.add(k.bar(.0215, .0125, .003), PLAIN, m, at="_mask", local=at @ tr(0, .106, .154) @ rot(x=-22) @ tr(-.0585 + i * .0234, .0062 * (1 if i % 2 else -1), .0110),
              color=flat("2A2624"))
    # Chin: a raised guard with air slots, worn edges.
    chin = at @ tr(0, -.076, .181) @ rot(x=4)
    b.add(k.plate([(-.052, .028), (-.034, -.052), (.034, -.052), (.052, .028)], .018, .005), PAINT, m, at="_mask", local=chin, flat=True, color=flat("55524F"))
    for i in range(3):
        b.add(k.bar(.060 - .010 * i, .0075, .004), PLAIN, m, at="_mask", local=chin @ tr(0, .010 - .019 * i, .009), color=flat("120F0E"))
    for s in (-1, 1):
        for y, x, z in ((.052, .1535, .062), (-.040, .1490, .058)):
            b.add(vm.ellipsoid(.0075, .0075, .0045, 6, 4), BRASS, m, at="_mask", local=at @ tr(x * s, y, z) @ rot(y=76 * s))
        # A long scratch down to bright metal on one cheek.
    b.add(k.bar(.006, .074, .003), PLAIN, m, at="_mask", local=at @ tr(.1155, .006, .1405) @ rot(y=52) @ rot(z=-24), color=flat("A9A49C"))
    b.add(vm.cylinder(.0125, .0125, .108, 8, .003), STEEL, m, at="_mask", local=tr(.054, .022, .010) @ rot(z=90))
    for s in (-1, 1):
        b.add(k.block(.026, .036, .040, .006), IRON, h, at="head", local=tr(.068 * s, .156, .122) @ rot(x=-14), flat=True)


# ------------------------------------------------------------------ body

def leaf(s, u, t, off=0.0):
    """One leaf of the split apron (s: its side): u from the split to the hip,
    t down."""
    a = math.radians(lerp(3 + 3 * t, 60 + 4 * t, u)) * s
    r = 1.0 + .20 * t + .045 * t * math.sin(u * 8.0 + .7 + (1.1 if s < 0 else 0))
    hem = .035 * math.sin(u * 11 + s * 2.1) + .022 * math.sin(u * 23 + s)
    y = lerp(.135, -.375 + hem, t) + .10 * u * u * t
    return (math.sin(a) * (.206 * r + off), y, math.cos(a) * (.158 * r + .030 * t + off))


def tail(s, u, t, off=0.0):
    """One jacket tail: u from the side to the slit at the back."""
    a = math.radians(lerp(82 - 6 * t, 176 - 7 * t, u)) * s
    r = 1.0 + .30 * t + .06 * t * math.sin(u * 12.5 + .4)
    return (math.sin(a) * (.200 * r + off), lerp(.135, -.27 - .06 * u, t), math.cos(a) * (.150 * r + .02 * t + off))


def body(b, hips, torso, legs):
    waist = vm.split(torso, hips, .12, .16)
    b.add(BODY.mesh(28), JACKET, waist, at="torso")
    b.add(vm.loft([(.10, .182, .134, 2.5), (.0, .192, .142, 2.5), (-.075, .165, .130, 2.5)], 20, cap0=None, cap1=.45), PANTS, hips, at="torso")

    # Cape: tan canvas over the shoulders and upper back, open at the throat.
    ys = [.690, .655, .610, .560, .512]
    cape, under = BODY.sheet([16, 17, 20, 25, 33], [344, 343, 340, 335, 327], ys, .020, .014, 27)
    b.add(vm.merge(cape, under), TAN, torso, at="torso")
    hem = [BODY.around(lerp(33, 327, i / 24), .518, .022)[0] for i in range(25)]
    b.add(vm.tube(hem, .0065, 5), PLAIN, torso, at="torso", color=flat("6B4B2E"))
    b.add(vm.tube([BODY.around(lerp(32, 328, i / 24), .538, .021)[0] for i in range(25)], .0032, 4), PLAIN, torso, at="torso", color=flat("6B4B2E"))
    for s in (-1, 1):
        b.add(vm.tube([BODY.around(a * s, y, .022)[0] for a, y in zip((16, 17, 20, 25, 33), ys)], .0065, 5), PLAIN, torso, at="torso", color=flat("6B4B2E"))
    # High collar: leather, lined in canvas, over a sealed neck.
    rows, rim = [], []
    for i in range(19):
        a = lerp(.50, 2 * math.pi - .50, i / 18)
        bk = (1 - math.cos(a)) / 2
        row = [(math.sin(a) * (.118 + .040 * q), .672 + .010 * bk + (.050 + .050 * bk) * q, math.cos(a) * (.106 + .044 * q) - .004) for q in (0, .5, 1)]
        rows.append(row)
        rim.append(row[-1])
    out, lining = k.shell(rows, .012)
    b.add(out, JACKET, torso, at="torso")
    b.add(lining, TAN, torso, at="torso")
    b.add(vm.tube(rim, .0065, 5), PLAIN, torso, at="torso", color=flat("2E2019"))
    b.add(vm.loft([(.60, .110, .100, 2.2), (.66, .106, .098, 2.2), (.69, .100, .094, 2.2)], 16, cap0=None, cap1=None), PAINT, torso, at="torso", color=flat(BLACK))

    # Bib, its straps, a pocket with chalk, and an air gauge.
    ys, ang = [.545, .47, .38, .29, .205], [30, 39, 47, 54, 58]
    bib, _ = BODY.sheet([-a for a in ang], ang, ys, .012, .014, 11)
    b.add(bib, PAINT, waist, at="torso", color=flat(APRON))
    for s in (-1, 1):
        b.add(vm.tube([BODY.around(s * (a - 3), y, .0135)[0] for a, y in zip(ang, ys)], .0034, 4), PLAIN, waist, at="torso", color=flat(STITCH))
        pts, nrm = [], []
        for x, y in ((.105, .505), (.122, .570), (.138, .630), (.142, .668)):
            q, m = BODY.on(s * x, y, .030)
            pts.append(q)
            nrm.append(m)
        b.add(vm.ribbon(pts, nrm, .036, .012), PAINT, torso, at="torso", color=flat(APRON))
        q, m = BODY.on(s * .112, .528, .034)
        b.add(k.block(.050, .036, .014, .005), STEEL, torso, at="torso", local=k.place(q, m), flat=True)
        b.add(k.bar(.026, .014, .006), PLAIN, torso, at="torso", local=k.place(q + m * .006, m), color=flat(BLACK))
    b.add(vm.tube([BODY.around(a, .537, .0135)[0] for a in (-28, -14, 0, 14, 28)], .0034, 4), PLAIN, torso, at="torso", color=flat(STITCH))
    q, m = BODY.on(-.066, .335, .020)
    pocket = k.place(q, m)
    b.add(k.block(.108, .100, .024, .007), PAINT, waist, at="torso", local=pocket, flat=True, color=flat("6A4633"))
    b.add(k.block(.114, .024, .030, .005), PAINT, waist, at="torso", local=pocket @ tr(0, .040, .001), flat=True, color=flat("7B5540"))
    b.add(k.block(.017, .085, .013, .003), PLAIN, waist, at="torso", local=pocket @ tr(-.026, .072, .004) @ rot(z=5), flat=True, color=flat("F2EEE2"))
    b.add(vm.cylinder(.0075, .0075, .085, 7, .002), BRASS, waist, at="torso", local=pocket @ tr(.022, .035, .004) @ rot(z=-6))
    q, m = BODY.on(.080, .400, .016)
    gauge = k.place(q, m)
    b.add(vm.cylinder(.044, .040, .024, 16, .005), STEEL, torso, at="torso", local=gauge @ rot(x=90))
    b.add(vm.cylinder(.031, .031, .003, 14), PLAIN, torso, at="torso", local=gauge @ tr(0, 0, .024) @ rot(x=90), color=flat("EFE8D6"))
    b.add(k.bar(.006, .030, .004), "core", torso, at="torso", local=gauge @ tr(-.008, -.004, .028) @ rot(z=52), ao=False)
    # Two breather hoses from the jaw to the chest.
    head = b.bone("head")
    up = (b.mat("torso").inverted() @ b.mat("head") @ AT)
    for s in (-1, 1):
        start = up @ HELM.around(s * 50, -.106, .004)[0]
        end = BODY.on(s * .052, .560, .018)[0]
        mid = (start + end) * .5 + Vector((.030 * s, -.004, .046))
        pts = [start.lerp(mid, t).lerp(mid.lerp(end, t), t) for t in [i / 8 for i in range(9)]]

        def bend(co, y0=start.y, y1=end.y):
            t = smoothstep(y1, y0, co[1])
            return {head: t, torso: 1.0 - t}
        b.add(vm.tube(pts, .015, 7, [.0165 if i % 2 else .0130 for i in range(9)]), PLAIN, bend, at="torso", color=flat("35302D"))
        b.add(vm.ellipsoid(.021, .021, .014, 9, 5), BRASS, torso, at="torso", local=k.place(end, BODY.on(s * .052, .560)[1]))

    # Belt: leather, with the team light all the way round under it.
    b.add(vm.band(.160, .204, .214, .163, 2.5, .024, 28), PAINT, waist, at="torso", color=flat("33231B"))
    b.add(vm.band(.120, .160, .217, .166, 2.5, .026, 28), "team", waist, at="torso", ao=False)
    b.add(k.block(.076, .074, .026, .009), STEEL, waist, at="torso", local=tr(0, .166, .168), flat=True)
    b.add(k.block(.040, .036, .016, .005), PLAIN, waist, at="torso", local=tr(0, .166, .178), flat=True, color=flat(OCHRE))

    # The split apron: one leaf on each thigh, scorched along the hem.
    def cloth(own, thigh, share, y0, y1):
        def rule(co):
            u = smoothstep(.06, .17, co[1])
            leg = smoothstep(y0, y1, co[1]) * share
            c = smoothstep(.12, -.10, co[1]) * (1 - u) * (1 - leg)
            return {torso: u, hips: (1 - u) * (1 - leg) - c, own: c, thigh: (1 - u) * leg}
        return rule
    burn = k.fade(CHAR, APRON, -.40, -.23, 1)
    for s, name, thigh in ((1, "l", legs[0]), (-1, "r", legs[1])):
        rule = cloth(b.bone("_apron_" + name), thigh, .62, .02, -.36)
        rows = [[leaf(s, i / 9, j / 7) for j in range(8)] for i in range(10)]
        out, back = k.shell(rows, .012)
        b.add(vm.merge(out, back), PAINT, rule, at="torso", color=burn)
        side = [leaf(s, .06, t, .003) for t in (.05, .25, .45, .65, .85)]
        b.add(vm.tube(side, .0034, 4), PLAIN, rule, at="torso", color=flat("A98A5E"))
        b.add(vm.tube([leaf(s, .94, t, .003) for t in (.05, .25, .45, .65, .85)], .0034, 4), PLAIN, rule, at="torso", color=flat("A98A5E"))
        for u in (.14, .86):
            q = Vector(leaf(s, u, .10, .005))
            b.add(vm.ellipsoid(.012, .012, .008, 7, 4), BRASS, rule, at="torso", local=k.place(q, (q.x, 0, q.z)))
        # Patch over an old burn.
        if s > 0:
            q = Vector(leaf(s, .50, .52, .005))
            patch = k.place(q, (q.x, .10, q.z)) @ rot(z=11)
            b.add(k.block(.086, .098, .012, .003), PLAIN, rule, at="torso", local=patch, flat=True, color=flat(CANVAS))
            for x, y in ((-.034, .040), (.034, .040), (-.034, -.040), (.034, -.040)):
                b.add(k.bar(.013, .004, .004), PLAIN, rule, at="torso", local=patch @ tr(x, y, .0065) @ rot(z=45), color=flat("3A2A20"))
        # Jacket tails.
        rule = cloth(b.bone("_tail_" + name), thigh, .35, -.02, -.30)
        rows = [[tail(s, i / 10, j / 5) for j in range(6)] for i in range(11)]
        out, back = k.shell(rows, .012)
        b.add(out, JACKET, rule, at="torso")
        b.add(back, TAN, rule, at="torso")
        b.add(vm.tube([tail(s, i / 10, .985, .003) for i in range(11)], .0075, 5), TAN, rule, at="torso")

    # Pouch on the left hip; a ring of tags cut from hulls on the right.
    q, m = BODY.around(98, .075, .052)
    pouch = k.place(q, m)
    b.add(k.block(.104, .116, .056, .011), PAINT, vm.pinned(waist, .162), at="torso", local=pouch, flat=True, color=flat("6A4633"))
    b.add(k.block(.110, .050, .064, .009), PAINT, vm.pinned(waist, .162), at="torso", local=pouch @ tr(0, .036, 0), flat=True, color=flat("7B5540"))
    b.add(k.bar(.020, .026, .008), BRASS, vm.pinned(waist, .162), at="torso", local=pouch @ tr(0, .012, .033))
    tags = b.bone("_tags")
    ring = [(-.012, -.026 + .026 * math.cos(a), .026 * math.sin(a)) for a in [2 * math.pi * i / 12 for i in range(13)]]
    b.add(vm.tube(ring, .0055, 5), BRASS, tags, at="_tags")
    for i, (c, ln, w, z) in enumerate((("E0B030", .135, .058, -.026), ("8FA0A6", .165, .064, .004), ("B5512E", .115, .054, .034))):
        o = [(-w * .5, -ln), (w * .30, -ln * .86), (w * .5, -ln * .80), (w * .42, 0), (-w * .34, 0)]
        b.add(k.plate(o, .010, .0025), PAINT, tags, at="_tags", flat=True, color=flat(c), local=tr(-.022 - .010 * i, -.046, z) @ rot(x=(i - 1) * -9) @ rot(y=-90) @ rot(z=2))


def backpack(b, torso):
    """A frame with the saw's plasma cell and a slim air bottle."""
    b.add(k.block(.250, .290, .030, .012), IRON, torso, at="torso", local=tr(0, .405, -.186), flat=True)
    for y in (.315, .470):
        b.add(k.block(.300, .030, .044, .008), PAINT, torso, at="torso", local=tr(0, y, -.190), flat=True, color=flat("33231B"))
    cell = tr(-.052, .235, -.262) @ rot(z=5)
    b.add(vm.lathe([(.046, 0), (.074, .020), (.076, .050), (.076, .285), (.066, .325), (.036, .350), (.030, .372)], 16), PAINT, torso, at="torso",
          local=cell, color=flat(OCHRE))
    for y in (.052, .262):
        b.add(vm.band(y, y + .026, .081, .081, 2, .010, 16), IRON, torso, at="torso", local=cell)
    b.add(vm.band(.155, .185, .080, .080, 2, .008, 16), "team", torso, at="torso", local=cell, ao=False)
    b.add(k.block(.044, .100, .020, .006), IRON, torso, at="torso", local=cell @ tr(.012, .170, -.076), flat=True)
    b.add(k.block(.018, .072, .020, .004), "tint", torso, at="torso", local=cell @ tr(.012, .170, -.082), ao=False, flat=True)
    b.add(vm.cylinder(.027, .027, .034, 8, .005), BRASS, torso, at="torso", local=cell @ tr(0, .366, 0))
    b.add(vm.torus(.034, .0075, 12, 5), IRON, torso, at="torso", local=cell @ tr(0, .412, 0))
    b.add(vm.cylinder(.008, .008, .024, 6), BRASS, torso, at="torso", local=cell @ tr(0, .395, 0))
    air = tr(.078, .255, -.246) @ rot(z=-4)
    b.add(vm.lathe([(.030, 0), (.048, .016), (.048, .235), (.036, .268), (.018, .280), (.018, .300)], 13), PAINT, torso, at="torso", local=air, color=flat("D9D3C6"))
    for y in (.045, .190):
        b.add(vm.band(y, y + .020, .052, .052, 2, .008, 13), IRON, torso, at="torso", local=air)
    b.add(vm.cylinder(.021, .021, .022, 8, .004), BRASS, torso, at="torso", local=air @ tr(0, .295, 0))
    # The saw's feed hose, from the cell to a socket on the right shoulder.
    sock = Vector((-.176, .672, -.080))
    b.add(vm.tube([(-.090, .625, -.262), (-.112, .690, -.262), (-.152, .735, -.215), (-.178, .728, -.140), sock], .0165, 8), PLAIN, torso, at="torso", color=flat("35302D"))
    b.add(vm.cylinder(.026, .023, .030, 8, .005), BRASS, torso, at="torso", local=tr(*sock) @ rot(x=-28) @ tr(0, -.012, 0))
    b.add(vm.tube([(.095, .570, -.246), (.105, .612, -.232), (.098, .650, -.190), (.074, .668, -.130)], .0125, 7), PLAIN, torso, at="torso", color=flat("35302D"))


# ------------------------------------------------------------------ limbs

def leg(b, name, thigh, shin):
    s = 1 if name == "leg_l" else -1
    knee = vm.split(thigh, shin, -.47, .13)
    rings = [(y, r, r * 1.05, 2.3) for y, r in ((.05, .092), (-.08, .096), (-.20, .088), (-.30, .080), (-.36, .084), (-.41, .075), (-.45, .080), (-.50, .073), (-.58, .074))]
    b.add(vm.loft(rings, 14, cap0=.4, cap1=None), PANTS, knee, at=name)
    k.boot(b, name, shin, -.95, PAINT, sole=PAINT, toe=None, w=1.0, length=1.02, top=.30)
    for p in b.pieces[-2:]:
        p["color"] = flat("4A3224" if p is b.pieces[-2] else BLACK)
    b.add(vm.sphere_patch(.082, -88, 88, 3, 80, 12, 6, ry=.062, rz=.097, center=(0, -.928, .098)), STEEL, shin, at=name)
    # Canvas spat: flares over the boot, with three buckled straps outside.
    b.add(vm.loft([(-.862, .086, .116, 2.4, 0, .022), (-.845, .084, .110, 2.4, 0, .020), (-.775, .076, .086, 2.3, 0, .006), (-.69, .080, .086, 2.2),
                   (-.60, .090, .094, 2.2), (-.545, .094, .098, 2.2), (-.535, .086, .090, 2.2)], 16, cap0=0, cap1=0), TAN, shin, at=name)
    for y, r in ((-.590, .096), (-.680, .086), (-.770, .082)):
        b.add(vm.band(y - .012, y + .012, r, r + .008, 2.2, .010, 14, cz=.004), PLAIN, shin, at=name, color=flat("33231B"))
        b.add(k.block(.012, .034, .034, .004), STEEL, shin, at=name, local=tr((r + .002) * s, y, .010), flat=True)
    # Knee cup, and a strap with an offcut plate on the thigh.
    kn = vm.split(thigh, shin, -.47, .05)
    b.add(vm.ellipsoid(.066, .070, .038, 12, 8), PAINT, kn, at=name, local=tr(0, -.468, .066), color=flat("33231B"))
    b.add(k.plate([(-.036, -.030), (0, -.050), (.036, -.030), (.040, .026), (0, .044), (-.040, .026)], .020, .006), STEEL, kn, at=name, local=tr(0, -.466, .100), flat=True)
    if s < 0:
        b.add(vm.band(-.300, -.272, .090, .096, 2.3, .012, 14), PLAIN, thigh, at=name, color=flat("33231B"))
        b.add(k.plate([(-.050, -.085), (.036, -.070), (.052, .010), (.040, .070), (-.044, .076)], .018, .005), STEEL, thigh, at=name,
              local=tr(-.096, -.255, .006) @ rot(y=-90), flat=True)
        for i in range(4):
            b.add(k.bar(.007, .044, .004), PLAIN, thigh, at=name, local=tr(-.096, -.258, .006) @ rot(y=-90) @ tr(-.024 + i * .015, 0, .010), color=flat("3A3634"))


def left_arm(b):
    upper, fore = b.arm("arm_l", -.29)
    elbow = vm.split(upper, fore, -.29, .13)
    rings = [(y, r, r, 2.1) for y, r in ((.065, .052), (.03, .078), (-.03, .084), (-.09, .078), (-.14, .080), (-.18, .072), (-.215, .077), (-.25, .069), (-.29, .073),
                                         (-.33, .066), (-.37, .070), (-.43, .060))]
    b.add(vm.loft(rings, 14, cap0=.6, cap1=None), JACKET, elbow, at="arm_l")
    # Welding gauntlet: a flared canvas cuff, a leather palm, a steel back.
    b.add(vm.loft([(-.352, .080, .080, 2.1), (-.345, .098, .098, 2.1), (-.42, .086, .086, 2.1), (-.50, .062, .064, 2.1), (-.545, .050, .056, 2.1)], 16, cap0=0, cap1=0),
          TAN, fore, at="arm_l")
    b.add(vm.torus(.098, .0065, 16, 5), PLAIN, fore, at="arm_l", local=tr(0, -.347, 0), color=flat("6B4B2E"))
    b.add(vm.band(-.505, -.480, .068, .070, 2.1, .010, 14), PLAIN, fore, at="arm_l", color=flat("33231B"))
    b.add(k.open_hand(1, .95, 1.22), PAINT, fore, at="arm_l", local=tr(0, -.535, .002), color=flat("6A4633"))
    b.add(k.block(.026, .078, .088, .008, (.9, .85)), STEEL, fore, at="arm_l", local=tr(.036, -.578, .003) @ rot(z=5), flat=True)
    q = tr(.079, -.425, 0) @ rot(z=14) @ rot(y=90)
    b.add(k.plate([(-.040, -.055), (.040, -.055), (.054, .050), (-.054, .050)], .018, .005), STEEL, fore, at="arm_l", local=q, flat=True)
    return upper


def pads(b, up_l, up_r):
    """Left: two quilted leather layers. Right: a steel spark guard."""
    def cap(name, bone, side, y, r, rows, role, rim, color=None, deep=1.05, n=13, span=(-112, 112), rim_r=.0070):
        g = []
        for i in range(n):
            a = math.radians(lerp(*span, i / (n - 1)))
            g.append([(side * (math.cos(a) * r * math.cos(math.radians(q)) - .010), y + r * .86 * math.sin(math.radians(q)), math.sin(a) * r * deep * math.cos(math.radians(q)))
                      for q in rows])
        out, under = k.shell(g, .012)
        b.add(vm.merge(out, under), role, bone, at=name, color=color)
        b.add(vm.tube([c[-1] for c in g], rim_r, 5), rim, bone, at=name, ao=rim != "team")
        return g
    cap("arm_l", up_l, 1, -.040, .114, (30, 4, -20), PAINT, BRASS, flat("6A4633"))
    g = cap("arm_l", up_l, 1, .020, .112, (84, 56, 28, 0), TAN, "team")
    for c in g[2:-1:2]:
        b.add(vm.tube([Vector(p) * 1.012 for p in c[1:]], .0034, 4), PLAIN, up_l, at="arm_l", color=flat("6B4B2E"))
    cap("arm_r", up_r, -1, -.045, .126, (24, 0, -26), IRON, BRASS, span=(-92, 92))
    g = cap("arm_r", up_r, -1, .022, .130, (84, 58, 30, 2, -14), STEEL, "team", rim_r=.0085, span=(-94, 94))
    # A checked stripe over the guard.
    for row, c in enumerate(g[4:9]):
        for col in range(3):
            if (row + col) % 2 == 0:
                p, q = Vector(c[col + 1]), Vector(c[col + 2]) if col < 2 else Vector(c[4])
                m = (p + q) * .5
                b.add(k.bar(.036, .038, .006), PLAIN, up_r, at="arm_r", local=k.place(m * 1.008, (m.x, (m.y - .022) * 1.2, m.z)), color=flat("2A2624"))


# ------------------------------------------------------------------ the saw

HAND = -.60
# Turned on the forearm so the edge leads both the slash and the spin, and the
# flat of the blade faces the match camera.
ROLL = rot(y=40)


def saw_edge(pts, pitch, deep, rake):
    """Teeth along a line of (z, y) points: the outer outline, root first."""
    out = []
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        d = Vector((x1 - x0, y1 - y0))
        n = max(1, round(d.length / pitch))
        t = d / n
        side = Vector((-t.y, t.x)).normalized()
        for i in range(n):
            p = Vector((x0, y0)) + t * i
            out += [tuple(p), tuple(p + t * rake + side * deep)]
    return out + [pts[-1]]


def saw(b, a):
    edge = b.bone("_edge")

    def add(bm, role, local=None, bone=a, **kw):
        b.add(bm, role, bone, at="arm_r", local=ROLL @ (local if local is not None else tr()), **kw)
    # Sleeve, then the housing: eight-sided, stepped, open fins on top.
    rings = [(y, r, r, 2.1) for y, r in ((.065, .054), (.03, .082), (-.03, .088), (-.09, .080), (-.14, .082), (-.18, .074), (-.22, .078), (-.27, .070), (-.32, .070))]
    b.add(vm.loft(rings, 14, cap0=.6, cap1=None), JACKET, a, at="arm_r")
    s8 = lambda w, d: k.chamfered(w, d, min(w, d) * .27)
    add(k.sweep([(0, y, 0) for y in (-.262, -.285, -.315, -.560, -.610, -.640)], (1, 0, 0),
                [s8(.150, .150), s8(.178, .178), s8(.186, .196), s8(.186, .206), s8(.160, .190), s8(.110, .170)]), IRON, flat=True)
    for y in (-.292, -.335):
        add(k.sweep([(0, y + .011, 0), (0, y - .011, 0)], (1, 0, 0), s8(.200, .206)), STEEL, flat=True)
    add(k.sweep([(0, -.352, 0), (0, -.378, 0)], (1, 0, 0), s8(.196, .206)), "team", flat=True, ao=False)
    # Cowl over the outside in canvas paint, with a checked strip.
    cowl = tr(-.098, -.470, 0) @ rot(y=-90)
    add(k.plate([(-.092, -.112), (.060, -.112), (.098, -.070), (.098, .062), (.074, .084), (-.092, .084)], .034, .008), PAINT, cowl, flat=True, color=flat(CANVAS))
    # Drive disk: a toothed ring round a glowing hub.
    disk = cowl @ tr(0, -.010, .022)
    add(k.gear(.080, .040, 12, .026, .013), BRIGHT, disk, flat=True)
    add(vm.cylinder(.041, .041, .018, 14), PLAIN, disk @ tr(0, 0, -.010) @ rot(x=90), color=flat(BLACK))
    add(vm.torus(.031, .0070, 16, 5), "tint", disk @ tr(0, 0, .010) @ rot(x=90), ao=False)
    add(vm.cylinder(.015, .013, .024, 8, .003), BRASS, disk @ rot(x=90))
    for i in range(5):
        for j in range(2):
            if (i + j) % 2 == 0:
                add(k.bar(.034, .012, .004), PLAIN, cowl @ tr(-.066 + i * .034, .058 + j * .013, .018), color=flat("2A2624"))
    # Heat fins on the edge side, two feed lines on the other.
    for i in range(4):
        add(k.block(.112, .016, .046, .003), BRIGHT, tr(0, -.420 - i * .034, .106), flat=True)
    add(k.block(.070, .150, .030, .006), IRON, tr(0, -.470, .098), flat=True)
    for x in (-.034, .034):
        add(vm.tube([(x * 1.2, -.070, -.084), (x * 1.5, -.150, -.108), (x * 1.5, -.250, -.122), (x, -.350, -.120), (x, -.410, -.098)], .0145, 7), PLAIN, color=flat("35302D"))
        add(vm.cylinder(.020, .020, .026, 8, .004), BRASS, tr(x, -.420, -.100))
    add(k.block(.118, .024, .026, .005), BRASS, tr(0, -.205, -.112), flat=True)
    # Clamp plates that hold the blade.
    blade_at = tr(0, HAND, 0) @ rot(y=-90)
    add(k.plate([(-.094, -.100), (.030, -.120), (.074, -.060), (.078, .040), (-.094, .040)], .072, .010), STEEL, blade_at, flat=True)
    for x, y in ((-.066, -.066), (.040, -.076), (.048, .004), (-.066, .004)):
        add(vm.cylinder(.012, .012, .082, 6, .002), PLAIN, blade_at @ tr(x, y, -.041) @ rot(x=90), color=flat("3A3634"))
    # The blade: broad, clipped at the point.
    flatside = [(.058, -.690), (.054, .020), (-.092, .020), (-.108, -.280), (-.142, -.640), (-.118, -.735), (.016, -.872)]
    add(k.plate(flatside, .034, .008), STEEL, blade_at, flat=True)
    # Heat colors behind the edge: straw, bronze, blue.
    for x0, x1, c0, c1, dep in ((.012, .044, "A0523A", "F2BC52", .0380), (-.018, .012, "4A62B0", "A0523A", .0372)):
        strip = [(x1, -.690), (x1, -.125), (x0, -.115), (x0, -.690 - (.058 - x0) * .55), (x0 * .55 + .004, -.800), (x1 * .60, -.795)]
        add(vm.slab(strip, dep, .0006, 1), PLAIN, blade_at, flat=True, color=k.fade(c0, c1, x0, x1, 0))
    # Long slot, three weight holes, and a tally of cut hulls.
    for s in (-1, 1):
        side = blade_at @ (tr(0, 0, .0170) if s > 0 else tr(0, 0, -.0170) @ rot(y=180))
        for y, r in ((-.200, .027), (-.300, .024), (-.395, .021)):
            add(vm.cylinder(r, r, .003, 12), PLAIN, side @ tr(-.050 * s, y, -.001) @ rot(x=90), color=flat("2A2827"))
        o = [(-.066, -.660), (-.052, -.672), (-.038, -.650), (-.036, -.460), (-.048, -.448), (-.060, -.460)]
        o = [(x * s, y) for x, y in o]
        add(vm.slab(o if s > 0 else o[::-1], .006, .001, 1), PLAIN, side, color=flat("2A2827"))
        for i in range(5):
            add(k.bar(.026, .0055, .004), PLAIN, side @ tr(-.090 * s, -.480 - i * .022, 0), color=flat("4A4644"))
    # Dark hooked teeth on the back, glowing teeth on the edge.
    spine = saw_edge([(-.088, -.120), (-.106, -.280), (-.140, -.640), (-.118, -.733)], .075, -.036, .70)
    add(vm.slab(spine + [(-.090, -.720), (-.100, -.600), (-.070, -.280), (-.060, -.120)], .022, .002, 1), IRON, blade_at, flat=True)
    hot = saw_edge([(.050, -.105), (.056, -.690), (.040, -.765)], .072, .032, .72) + [(.030, -.830), (.017, -.882)]
    add(vm.slab(hot + [(.006, -.862), (.040, -.690), (.036, -.105)], .043, .003, 1), BLADE, blade_at, bone=edge, ao=False)


def build(b: vm.Build):
    hips, torso, h = b.bone("hips"), b.bone("torso"), b.bone("head")
    for i in range(5):
        b.keep_part("_sparks[%d]" % i)
    legs = {n: b.leg(n, -.47, -.875) for n in ("leg_l", "leg_r")}
    body(b, hips, torso, (legs["leg_l"][0], legs["leg_r"][0]))
    backpack(b, torso)
    for n in legs:
        leg(b, n, *legs[n])
    up_l = left_arm(b)
    arm_r = b.bone("arm_r")
    pads(b, up_l, arm_r)
    saw(b, arm_r)
    helmet(b, h)
    mask(b, h)
