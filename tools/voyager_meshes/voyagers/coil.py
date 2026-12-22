"""Coil, Fighter (Drifters): a dock hand who became a walking magnet.

Made by Opus 5.6 (Dec 2026): a squat sealed helmet with a scowling light slit
behind a horseshoe-shaped copper guard; a padded plum work suit under a copper
chest plate and graphite bands; the horseshoe magnet of a docking clamp on the
back, its pale poles standing over the shoulders. Both arms are wound in copper
wire and end in caged containment coils with huge pale steel fists, a plus on
the left and a minus on the right. Loose metal sticks everywhere: a spanner,
gears, nuts, a buoy's number plate and somebody's enamel mug.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

HULL = "hull+ink"
COPPER = "paint2+ink"
SUIT = "rgb:4F4257+ink"
STEEL = "rgb:B9B5AB+metal+ink"
IRON = "rgb:3B3C42+metal+ink"
BLACK = "rgb:1A191E"
CLOTH = "rgb:9A5C86+ink"
LINING = "rgb:5E3752"
MIXED = "rgb:FFFFFF+metal"      # scrap and small fittings, painted per vertex
GLOW = "var:_coil_mat"

BODY = k.Skin([(.725, .165, .120), (.675, .270, .165), (.60, .312, .190), (.46, .315, .205), (.32, .286, .192), (.18, .264, .182),
               (.04, .264, .184), (-.05, .250, .176)], 2.7)
HELM = k.Skin([(.140, .062, .070), (.112, .112, .122), (.055, .148, .160), (-.020, .160, .172), (-.090, .152, .164), (-.150, .126, .134),
               (-.190, .108, .112)], 2.4)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def strip(pts, nrm, sec, close=False):
    """Carries a section along `pts` lying on a surface: a runs along the
    surface, b out along the normals. `sec` is one section or one per point."""
    pts = [Vector(p) for p in pts]
    n = len(pts)
    secs = sec if isinstance(sec[0], list) else [sec] * n
    bm = bmesh.new()
    loops = []
    for i, p in enumerate(pts):
        a, c = (pts[i - 1], pts[(i + 1) % n]) if close else (pts[max(i - 1, 0)], pts[min(i + 1, n - 1)])
        t = (c - a).normalized()
        u = Vector(nrm[i])
        u = (u - t * u.dot(t)).normalized()
        s = t.cross(u)
        loops.append([bm.verts.new(p + s * x + u * y) for x, y in secs[i]])
    m = len(secs[0])
    for a, c in list(zip(loops, loops[1:])) + ([(loops[-1], loops[0])] if close else []):
        for j in range(m):
            q = (j + 1) % m
            bm.faces.new((a[j], a[q], c[q], c[j]))
    if not close:
        bm.faces.new(loops[0])
        bm.faces.new(list(reversed(loops[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def raised(w, h, c):
    """A strip section: w wide, h high, its two outer corners cut."""
    w *= .5
    return [(-w, 0), (w, 0), (w, h - c), (w - c, h), (-w + c, h), (-w, h - c)]


def patch(skin, cols, lift, thick):
    """A plate on a Skin from columns of (degrees, y) points."""
    return k.shell([[skin.around(d, y, lift)[0] for d, y in col] for col in cols], thick)


def ribbed(y0, y1, r, wire, segs=16):
    """A wound coil from y0 up to y1: round wires side by side."""
    n = max(1, round((y1 - y0) / (2 * wire)))
    prof = []
    for i in range(n):
        y = lerp(y0, y1, (i + .5) / n)
        prof += [(y - wire * .95, r - wire * .9, r - wire * .9, 2), (y - wire * .45, r, r, 2), (y + wire * .45, r, r, 2)]
    prof.append((y1, r - wire * .9, r - wire * .9, 2))
    return vm.loft(prof, segs, cap0=0, cap1=0)


# ------------------------------------------------------------------ scrap

def nut(r, h):
    """A hexagon nut standing on +Z."""
    a = [(r * math.cos(math.pi * i / 3), r * math.sin(math.pi * i / 3)) for i in range(6)]
    q = [(x * .5, y * .5) for x, y in a]
    bm = bmesh.new()
    loops = [[bm.verts.new((x, y, z)) for x, y in o] for o, z in ((a, 0), (a, h), (q, h), (q, h * .3))]
    for u, v in zip(loops, loops[1:]):
        for i in range(6):
            j = (i + 1) % 6
            bm.faces.new((u[i], u[j], v[j], v[i]))
    bm.faces.new(loops[-1])
    bm.faces.new(list(reversed(loops[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def cog(r, hole, teeth, h):
    """A stamped gear lying on z = 0 (no underside)."""
    pts = []
    for i in range(teeth):
        for f, q in ((0, .78), (.14, 1.0), (.40, 1.0), (.54, .78)):
            a = 2 * math.pi * (i + f) / teeth
            pts.append((math.sin(a), math.cos(a), r * q))
    bm = bmesh.new()
    loops = [[bm.verts.new((x * w, y * w, z)) for x, y, w in o] for o, z in (
        (pts, 0), (pts, h), ([(x, y, hole) for x, y, _ in pts], h), ([(x, y, hole) for x, y, _ in pts], h * .3))]
    n = len(pts)
    for a, c in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], c[i], c[j], a[j]))
    return bm


def bolt(r, h):
    """A bolt lying along +Y, head at the origin."""
    return vm.merge(vm.moved(vm.cylinder(r, r, h * .24, 6), tr(0, 0, 0)), vm.moved(vm.cylinder(r * .5, r * .5, h, 6), tr(0, 0, 0)))


def spanner(s=1.0):
    """An open-ended spanner lying in XY, about 0.24 m long."""
    jaw = [(-.024, -.014), (.024, -.014), (.036, .012), (.028, .040), (.013, .046), (.013, .016), (-.013, .016), (-.013, .046), (-.028, .040), (-.036, .012)]
    top = vm.moved(vm.slab(jaw, .018, .003, 1), tr(0, .095, 0) @ rot(z=-14))
    end = vm.moved(k.gear(.028, .015, 6, .018, .003), tr(0, -.105, 0))
    return vm.moved(vm.merge(top, end, vm.moved(k.block(.022, .190, .013, .003), tr(0, -.003, 0))), vm.scl(s, s, s))


def scrap(b, bone, at, spot, items):
    """Sticks scrap on a surface. `spot(u, v, lift)` gives (point, normal);
    items are (shape, color, u, v, turn, lift)."""
    for bm, color, u, v, turn, lift in items:
        p, n = spot(u, v, lift)
        b.add(bm, MIXED, bone, at=at, local=k.place(p, n) @ rot(z=turn), color=flat(color), flat=True)


# ------------------------------------------------------------------ head

def head(b):
    h = b.bone("head")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=local, **kw)
    add(HELM.mesh(26, cap0=.35, cap1=0), HULL)
    # The window: near-black plum glass with a scowling slit of light.
    cols = []
    for i in range(12):
        u = lerp(-1, 1, i / 11)
        e = abs(u) ** 3
        cols.append([(u * 58, lerp(.060 - .018 * e, -.072 + .030 * e, j / 4)) for j in range(5)])
    glass, back = patch(HELM, cols, .008, .012)
    add(vm.merge(glass, back), "rgb:2C1B34+metal", ao=False)
    for s in (-1, 1):
        slit = []
        for i in range(7):
            u = i / 6
            y = lerp(-.010, .030, u)
            w = lerp(.010, .017, min(1, u * 1.6)) * (1 if u < .99 else .55)
            slit.append([(s * lerp(3.0, 47, u), y + w), (s * lerp(3.0, 47, u), y - w)])
        a, c = patch(HELM, slit, .0125, .006)
        add(vm.merge(a, c), "core", ao=False)
    # Two scratches of reflected light on the glass.
    for d, ln in ((-35, .040), (-28, .026)):
        p, n = HELM.around(d, -.034, .0105)
        add(k.bar(.007, ln, .003), "rgb:8D7BA0", k.place(p, n) @ rot(z=-28), ao=False)
    # The horseshoe guard, pale tips up at the brow.
    path = [(-61, .090), (-63, .045), (-64, -.010), (-61, -.060), (-50, -.100), (-32, -.122), (-12, -.130), (12, -.130), (32, -.122), (50, -.100),
            (61, -.060), (64, -.010), (63, .045), (61, .090)]
    q = [HELM.around(d, y, .000) for d, y in path]
    add(strip([p for p, _ in q], [n for _, n in q], raised(.050, .034, .010)), COPPER, flat=True)
    for s in (-1, 1):
        q = [HELM.around(s * d, y, .000) for d, y in ((62, .060), (60, .092), (56, .122))]
        add(strip([p for p, _ in q], [n for _, n in q], raised(.058, .042, .010)), STEEL, flat=True)
    # Brow ridge and a crest plate from brow to nape.
    q = [HELM.around(d, .074 - .010 * abs(d) / 50, .000) for d in range(-50, 51, 20)]
    add(strip([p for p, _ in q], [n for _, n in q], raised(.026, .026, .008)), IRON, flat=True)
    top = []
    for i in range(9):
        a = math.radians(lerp(38, 168, i / 8))
        d = Vector((0, math.sin(a), math.cos(a)))
        top.append((Vector((0, -.008, -.004)) + Vector((0, d.y * .176, d.z * .176)), d))
    add(strip([p for p, _ in top], [n for _, n in top], raised(.060, .020, .008)), COPPER, flat=True)
    # Breather: a dark grille with three bars under the window.
    a, c = patch(HELM, [[(d, -.086), (d, -.110)] for d in range(-24, 25, 12)], .006, .008)
    add(vm.merge(a, c), BLACK)
    # Ear drums: bolted copper-wound discs.
    for s in (-1, 1):
        e = tr(.150 * s, -.010, -.030) @ rot(z=-90 * s)
        add(vm.cylinder(.052, .050, .026, 14, .005), IRON, e)
        add(ribbed(.024, .040, .043, .004, 12), COPPER, e)
        add(nut(.024, .012), MIXED, e @ tr(0, .040, 0) @ rot(x=-90), color=flat("C9C4B8"), flat=True)
    # Neck lock.
    add(vm.band(-.206, -.168, .128, .134, 2.2, .030, 24), STEEL)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .13, .20)
    add = lambda bm, role, w=waist, local=None, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    add(BODY.mesh(24), SUIT)
    add(vm.loft([(.06, .244, .172, 2.7), (-.05, .244, .172, 2.7), (-.11, .20, .155, 2.7)], 20, cap0=None, cap1=.45), SUIT, hips)

    # Graphite bands round the belly, a copper plate over the chest.
    for i, (y, a) in enumerate(((.395, 68), (.330, 64), (.265, 58))):
        out, _ = BODY.sheet(-a, a, [y + .040, y + .012, y - .020], .016 - .002 * i, .014, 13)
        add(out, HULL)
    ys = [.665, .635, .56, .47, .425]
    half = [30, 42, 50, 47, 34]
    out, _ = BODY.sheet([-a for a in half], half, ys, .034, .030, 13)
    add(out, COPPER, torso)
    rim = [(-a, y) for a, y in zip(half, ys)] + [(d, .425) for d in (-17, 0, 17)] + [(a, y) for a, y in reversed(list(zip(half, ys)))] + [(d, .665) for d in (15, 0, -15)]
    q = [BODY.around(d, y, .030) for d, y in rim]
    add(strip([p for p, _ in q], [n for _, n in q], raised(.022, .014, .004), close=True), IRON, torso, flat=True)
    for d, y in ((-43, .600), (43, .600), (-43, .490), (43, .490)):
        p, n = BODY.around(d, y, .034)
        add(vm.ellipsoid(.014, .014, .010, 8, 5), MIXED, torso, k.place(p, n), color=flat("D8D2C4"))
    # Hazard chevrons, worn off the lower left corner of the plate.
    for i in range(3):
        for s in (-1, 1):
            x0, y0 = 0, .468 + i * .034
            q = [BODY.around(s * d, y0 + abs(d) * .0011, .0365) for d in (1, 8, 15)]
            add(strip([p for p, _ in q], [n for _, n in q], raised(.016, .004, .001)), "rgb:E9E0CC", torso, ao=False)
    # Loose metal stuck to the front.
    spot = lambda d, y, lift: BODY.around(d, y, lift)
    scrap(b, torso, "torso", spot, [
        (spanner(1.06), "C9C6BE", 27, .560, 34, .046),
        (cog(.052, .024, 8, .020), "8E8F95", -30, .600, 10, .046),
        (nut(.021, .016), "D9A84E", -14, .628, 12, .036),
        (nut(.017, .014), "B9B5AB", -41, .520, 40, .036),
        (bolt(.013, .055), "B9B5AB", 8, .628, 70, .044),
        (k.block(.062, .040, .010, .003), "8C5A3A", -36, .372, 24, .022),
        (nut(.018, .014), "C9C6BE", 30, .345, 0, .018),
        (bolt(.012, .050), "D9A84E", 44, .392, -40, .026)])

    # Sash, belt with the team light, and a lifting magnet for a buckle.
    ring = []
    for y, r in ((.232, .000), (.222, .014), (.196, .022), (.176, .014), (.158, .022), (.132, .012), (.122, .0)):
        rx, rz = BODY.section(y)
        ring.append((y, rx + r + .004, rz + r + .004, 2.6, .0, .0))
    add(vm.deform(vm.loft(ring, 24, cap0=None, cap1=None), lambda v: v + Vector((0, .012 * math.sin(v.x * 11 + 1), 0))), CLOTH)
    add(vm.band(.078, .120, .288, .208, 2.7, .026, 24), "team", ao=False)
    add(vm.band(.040, .078, .286, .206, 2.7, .026, 24), IRON, hips)
    disc = tr(.0, .100, .206) @ rot(x=90)
    add(vm.cylinder(.066, .062, .030, 16, .006), STEEL, waist, disc)
    add(ribbed(.026, .042, .050, .004, 16), COPPER, waist, disc)
    add(vm.cylinder(.026, .024, .022, 12, .004), IRON, waist, disc @ tr(0, .026, 0))
    # Pouch on the left, a buoy's number plate on the right.
    p, n = BODY.around(84, .020, .044)
    add(k.block(.120, .120, .062, .012), IRON, hips, k.place(p, n), flat=True)
    add(k.block(.128, .048, .072, .010), COPPER, hips, k.place(p + Vector((0, .046, 0)), n), flat=True)

    # Collar: a high ring round the helmet, open and lower at the front.
    pts, nrm = [], []
    for i in range(18):
        a = 2 * math.pi * i / 18
        back = .5 - .5 * math.cos(a)
        pts.append((.212 * math.sin(a), .700 + .050 * back, .205 * math.cos(a) - .004))
        nrm.append((math.sin(a) * .9, .35, math.cos(a) * .9))
    sec = [(-.052, -.012), (-.044, .020), (.034, .024), (.046, .014), (.046, -.012)]
    ring = strip(pts, nrm, sec, close=True)
    add(ring, HULL, torso, flat=True)
    lip = [Vector(p) + Vector(n).normalized() * .004 + Vector((0, .052, 0)) - Vector((p[0], 0, p[2])) * .10 for p, n in zip(pts, nrm)]
    add(strip(lip, nrm, k.chamfered(.022, .030, .006), close=True), STEEL, torso, flat=True)
    # Harness straps down from the collar into the belly bands.
    for s in (-1, 1):
        q = [BODY.around(s * d, y, .020) for d, y in ((60, .640), (62, .56), (62, .47), (58, .36), (54, .26))]
        add(strip([p for p, _ in q], [n for _, n in q], raised(.040, .010, .003)), BLACK, waist)
        p, n = BODY.around(s * 62, .500, .030)
        add(k.block(.056, .036, .016, .004), STEEL, torso, k.place(p, n), flat=True)


def clamp(b, torso):
    """The docking clamp's horseshoe magnet and its power pack on the back."""
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=local, **kw)
    z = -.292
    side = []
    for i in range(13):
        a = math.radians(lerp(180, 360, i / 12))
        side.append((.178 * math.cos(a), .405 + .178 * math.sin(a), z))
    left = [(-.196, .800, z + .020), (-.190, .690, z + .008), (-.182, .55, z)]
    path = left + side + [(-x, y, q) for x, y, q in reversed(left)]
    nrm = [(0, 0, -1)] * len(path)
    add(strip(path, nrm, k.chamfered(.112, .108, .024)), COPPER, flat=True)
    for s in (-1, 1):
        # Pale pole piece with a dark seam under it.
        tip = [(s * .1965, .795, z + .021), (s * .205, .925, z + .040), (s * .2085, .972, z + .050), (s * .2092, .982, z + .052)]
        add(strip(tip, nrm[:4], [k.chamfered(w, w * .97, .024) for w in (.126, .126, .126, .104)]), STEEL, flat=True)
        groove = [(s * .2025, .870, z + .031), (s * .2045, .896, z + .036)]
        add(strip(groove, nrm[:2], k.chamfered(.130, .126, .025)), IRON, flat=True)
        seam = [(s * .1955, .770, z + .017), (s * .1970, .800, z + .021)]
        add(strip(seam, nrm[:2], k.chamfered(.130, .126, .026)), IRON, flat=True)
        # Two windings on each leg, a glowing gap between them.
        for y0 in (.520, .632):
            for i in range(3):
                y = y0 + .004 + i * .027
                x = s * lerp(.180, .192, (y - .5) / .2)
                add(strip([(x, y - .012, z + .004), (x, y + .012, z + .004)], nrm[:2], k.chamfered(.136, .132, .030)), "rgb:2A2630")
        x = s * .1865
        add(strip([(x, .600, z + .004), (x, .626, z + .005)], nrm[:2], k.chamfered(.128, .124, .028)), "tint", ao=False)
    # Power pack: a graphite block with the team bar, a gauge and cooling fins.
    add(k.block(.236, .330, .090, .014), HULL, tr(0, .560, -.250), flat=True)
    add(k.block(.190, .044, .020, .006), "team", tr(0, .655, -.298), ao=False, flat=True)
    for i in range(4):
        add(k.block(.170, .016, .030, .003), IRON, tr(0, .600 - i * .030, -.298), flat=True)
    add(vm.cylinder(.034, .032, .020, 14, .004), STEEL, tr(.0, .450, -.296) @ rot(x=-90))
    add(k.block(.150, .190, .050, .010), IRON, tr(0, .400, -.225), flat=True)
    # Cables from the pack over the horseshoe's foot.
    for s in (-1, 1):
        add(vm.tube([(s * .085, .470, -.285), (s * .080, .400, -.340), (s * .072, .300, -.362), (s * .070, .215, -.340), (s * .085, .170, -.250)], .015, 6), BLACK)
        for y, q in ((.335, -.358), (.262, -.356)):
            add(vm.cylinder(.021, .021, .018, 8), MIXED, tr(s * .071, y, q), color=flat("C9A24A"))


def cloths(b):
    """Flap, sash ends and dock chain, each on its own pivot."""
    flap, tails, chain = b.bone("_flap"), b.bone("_tails"), b.bone("_chain")

    def cloth(w0, w1, length, folds, belly, n=11, m=8):
        g = []
        for i in range(n):
            u = lerp(-1, 1, i / (n - 1))
            g.append([(u * lerp(w0, w1, j / (m - 1)), -length * j / (m - 1) * (1 - .06 * abs(u)) + .012 * math.sin(u * 5) * j / (m - 1),
                       belly * math.sin(j / (m - 1) * 2.2) + folds * (j / (m - 1)) * math.cos(u * 8) - .05 * u * u) for j in range(m)])
        return g
    g = [[(x, y, -z) for x, y, z in row] for row in cloth(.165, .200, .440, .014, .040)]
    out, back = k.shell(g, .012)
    b.add(out, CLOTH, flap, at="_flap")
    b.add(back, LINING, flap, at="_flap")
    at = lambda i, j: Vector(g[i][j])
    # A dark hem and two patches with stitches.
    hem = [Vector(r[-1]) + Vector((0, .010, -.002)) for r in g]
    b.add(strip(hem, [(0, 0, -1)] * len(hem), raised(.030, .006, .002)), LINING, flap, at="_flap")
    for i, j, w, h, c, a in ((3, 4, .105, .100, "C49A5B", 8), (7, 2, .080, .070, "6A7B80", -10)):
        p = at(i, j)
        m = k.place(p + Vector((0, 0, -.006)), (p.x * .5, 0, -1)) @ rot(z=a)
        b.add(k.block(w, h, .010, .003), MIXED, flap, at="_flap", local=m, color=flat(c), flat=True)
    # Sash ends over the left thigh, with a knot.
    b.add(vm.ellipsoid(.046, .038, .034, 10, 7), CLOTH, tails, at="_tails", local=tr(0, -.005, .012))
    for dx, w, ln, a in ((-.030, .036, .300, -7), (.032, .032, .230, 9)):
        g2 = cloth(w * .7, w * 1.25, ln, .006, .018, 5, 7)
        out, back = k.shell(g2, .010)
        m = tr(dx, -.010, .006 + .010 * (dx > 0)) @ rot(z=a)
        b.add(vm.merge(out, back), CLOTH, tails, at="_tails", local=m)
        end = [Vector(r[-2]) + Vector((0, 0, .003)) for r in g2]
        b.add(strip(end, [(0, 0, 1)] * 5, raised(.018, .005, .001)), "rgb:E9E0CC", tails, at="_tails", local=m)
    # Dock chain: links, a shackle and what it caught.
    add = lambda bm, local, c: b.add(bm, MIXED, chain, at="_chain", local=local, color=flat(c), flat=False)
    for i in range(6):
        link = vm.moved(vm.torus(.017, .0055, 7, 4), rot(x=90) @ vm.scl(1, 1, 1.35))
        add(link, tr(-.030, -.030 - .034 * i, .0) @ rot(y=90 * (i % 2)), "A5A3A0")
    y = -.236
    b.add(vm.tube([(-.030 - .030, y - .012, 0), (-.062, y + .012, 0), (-.030, y + .032, 0), (.002, y + .012, 0), (.0, y - .012, 0)], .009, 6), STEEL, chain, at="_chain")
    b.add(k.block(.086, .108, .014, .004), COPPER, chain, at="_chain", local=tr(-.030, y - .064, .0) @ rot(y=-62, z=6), flat=True)
    for j in range(3):
        b.add(k.bar(.050 - .012 * j, .010, .018), "rgb:E9E0CC", chain, at="_chain", local=tr(-.030, y - .064, .0) @ rot(y=-62, z=6) @ tr(0, .026 - .024 * j, 0), ao=False)


# ------------------------------------------------------------------ limbs

def leg(b, name):
    s = 1 if name == "leg_l" else -1
    thigh, shin = b.leg(name, -.44, -.81)
    knee = vm.split(thigh, shin, -.44, .13)
    rings = [(y, r, r * 1.04, 2.4) for y, r in ((.05, .118), (-.08, .124), (-.17, .120), (-.24, .112), (-.29, .119), (-.35, .108), (-.40, .113), (-.44, .100),
                                                 (-.48, .108), (-.54, .104), (-.59, .114), (-.64, .104))]
    b.add(vm.loft(rings, 14, cap0=.4, cap1=None), SUIT, knee, at=name)
    front = k.Skin([(.0, .122, .128), (-.17, .122, .127), (-.30, .116, .121), (-.38, .112, .116)], 2.4)
    out, _ = front.sheet([-52, -60, -56, -40], [52, 60, 56, 40], [-.085, -.150, -.290, -.350], .014, .016, 9)
    b.add(out, COPPER, thigh, at=name)
    for d in (-44, 44):
        p, n = front.around(d, -.225, .015)
        b.add(vm.ellipsoid(.012, .012, .008, 6, 4), MIXED, thigh, at=name, local=k.place(p, n), color=flat("D8D2C4"))
    if s > 0:
        for x in (-10, 0, 10):
            q = [front.around(x + d, y, .0155) for d, y in ((-5, -.198), (5, -.140))]
            b.add(strip([p for p, _ in q], [n for _, n in q], raised(.012, .003, .001)), "rgb:E9E0CC", thigh, at=name, ao=False)
    p, n = front.around(180 - 14 * s, -.150, .006)
    b.add(k.block(.120, .130, .024, .008), SUIT, thigh, at=name, local=k.place(p, n), flat=True)
    b.add(k.block(.128, .040, .032, .006), CLOTH, thigh, at=name, local=k.place(p, n) @ tr(0, .050, 0), flat=True)
    b.add(vm.band(-.262, -.232, .126, .131, 2.4, .012, 16), BLACK, thigh, at=name)
    # Knee cup, shin guard with a ridge, and the boot.
    b.add(k.shard(k.slate([(-.062, -.058), (0, -.082), (.062, -.058), (.072, .020), (.040, .066), (-.040, .066), (-.072, .020)], .062, .0, (0, -.004, .074)), .006),
          STEEL, vm.split(thigh, shin, -.44, .05), at=name, local=tr(0, -.440, .092), flat=True)
    guard = k.Skin([(-.76, .102, .110), (-.64, .114, .122), (-.50, .118, .126)], 2.3)
    out, _ = guard.sheet([-46, -58, -56], [46, 58, 56], [-.745, -.64, -.530], .012, .016, 9)
    b.add(out, COPPER, shin, at=name)
    q = [guard.around(0, y, .010) for y in (-.745, -.64, -.535)]
    b.add(strip([p for p, _ in q], [n for _, n in q], raised(.034, .016, .006)), IRON, shin, at=name, flat=True)
    k.boot(b, name, shin, -.88, IRON, sole=BLACK, w=1.34, length=1.14, top=.255, shaft=1.10)
    # Dock boots: a pale toe cap and a magnet shoe clamped round the heel.
    b.add(vm.sphere_patch(.104, -84, 84, 2, 78, 10, 5, ry=.078, rz=.105, center=(0, -.862, .098)), STEEL, shin, at=name)
    path = [(-.106, -.852, .050), (-.110, -.852, -.030), (-.080, -.852, -.098), (0, -.852, -.122), (.080, -.852, -.098), (.110, -.852, -.030), (.106, -.852, .050)]
    b.add(strip(path, [(p[0], 0, p[2]) for p in path], raised(.044, .026, .007)), COPPER, shin, at=name, flat=True)
    b.add(vm.band(-.700, -.668, .104, .112, 2.2, .014, 16), BLACK, shin, at=name)
    if s < 0:
        scrap(b, shin, name, lambda d, y, lift: guard.around(d, y, lift), [
            (nut(.022, .016), "B9B5AB", 30, -.600, 10, .013), (cog(.034, .015, 8, .014), "8C5A3A", -34, -.680, 0, .020)])


def fist(side, bone, hand, b):
    """The steel fist: knuckles toward -Y, the back of the hand toward +Z."""
    add = lambda bm, role, local=None, **kw: b.add(bm, role, bone, at=hand, local=local, **kw)
    # Palm block, tapering to the wrist.
    s8 = lambda w, d, c: k.chamfered(w, d, c)
    add(k.sweep([(0, .020, 0), (0, -.030, .004), (0, -.110, .008), (0, -.200, .008)], (1, 0, 0),
                [s8(.200, .180, .05), s8(.262, .216, .05), s8(.286, .230, .045), s8(.286, .230, .045)]), STEEL, flat=True)
    # Four fingers, each a knuckle, a front block and a folded tip.
    for i in range(4):
        x = (-.1065 + .071 * i) * -side
        drop = (.000, .010, .008, -.004)[i]
        add(k.block(.066, .074, .216, .014), STEEL, tr(x, -.226 - drop, .006), flat=True)
        add(k.block(.060, .120, .058, .012), STEEL, tr(x, -.168 - drop, -.118), flat=True)
        add(k.shard(k.slate([(-.031, -.040), (.031, -.040), (.031, .034), (.018, .046), (-.018, .046), (-.031, .034)], .036, .0, (0, -.004, .046)), .005),
            COPPER, tr(x, -.212 - drop, .110) @ rot(x=28), flat=True)
        add(k.bar(.040, .012, .100), IRON, tr(x, -.264 - drop, -.010))
    # Thumb folded along the inner side.
    add(k.block(.056, .130, .084, .014), STEEL, tr(-.158 * side, -.080, .030) @ rot(z=7 * side, x=-10), flat=True)
    add(k.block(.052, .100, .074, .014), STEEL, tr(-.152 * side, -.178, .010) @ rot(z=-12 * side, x=14), flat=True)
    add(vm.cylinder(.022, .022, .062, 10, .004), IRON, tr(-.158 * side - .031, -.128, .024) @ rot(z=-90))
    # Back plate with the pole mark in light: plus left, minus right.
    plate = tr(0, -.088, .124) @ rot(x=2)
    add(k.shard(k.slate([(-.108, -.070), (.108, -.070), (.118, .010), (.080, .074), (-.080, .074), (-.118, .010)], .034, .0, None, .86), .006), COPPER, plate, flat=True)
    add(k.block(.104, .030, .012, .004), GLOW, plate @ tr(0, .002, .036), ao=False, flat=True)
    if side > 0:
        add(k.block(.030, .104, .012, .004), GLOW, plate @ tr(0, .002, .036), ao=False, flat=True)
    # Outer guard on the little finger's side.
    add(k.shard(k.slate([(-.080, -.080), (.080, -.080), (.090, .030), (.055, .080), (-.055, .080), (-.090, .030)], .026, .0, None, .84), .005), HULL,
        tr(.140 * side, -.100, .006) @ rot(y=90 * side), flat=True)


def arm(b, name, side):
    up = b.bone(name)  # stiff: the containment coil has no elbow
    hand = "hand_l" if side > 0 else "hand_r"
    h = b.bone(hand)
    b.add(vm.loft([(y, r, r, 2.1) for y, r in ((.080, .070), (.040, .106), (-.03, .112), (-.075, .104), (-.13, .100))], 16, cap0=.6, cap1=None), SUIT, up, at=name)
    b.add(ribbed(-.128, -.040, .124, .0145, 14), COPPER, up, at=name)
    b.add(vm.band(-.046, -.022, .128, .128, 2, .030, 16), IRON, up, at=name)

    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at=hand, local=local, **kw)
    o8 = lambda w: k.chamfered(w, w, w * .29)
    # The cage: two eight-sided flanges, four rails, and copper wire between the live rings.
    add(k.sweep([(0, y, 0) for y in (.392, .384, .350, .342)], (1, 0, 0), [o8(.318), o8(.336), o8(.336), o8(.318)]), STEEL, flat=True)
    add(k.sweep([(0, y, 0) for y in (.396, .400)], (1, 0, 0), [o8(.250), o8(.250)]), BLACK)
    add(k.sweep([(0, y, 0) for y in (.060, .052, .014, .004)], (1, 0, 0), [o8(.318), o8(.336), o8(.330), o8(.270)]), STEEL, flat=True)
    add(k.sweep([(0, .05, 0), (0, .20, 0), (0, .35, 0)], (1, 0, 0), k.chamfered(.186, .186, .054)), BLACK)
    for y in (.0575, .175, .285):
        add(ribbed(y - (.012 if y < .1 else .022), y + .022, .117, .011, 12), COPPER, tr(0, .008 if y < .1 else 0, 0))
    for a in (45, 135, 225, 315):
        r = rot(y=a)
        add(k.block(.034, .296, .022, .006), HULL, r @ tr(0, .200, .182), flat=True)
        for y in (.074, .326):
            add(vm.ellipsoid(.011, .011, .008, 6, 4), MIXED, r @ tr(0, y, .194), color=flat("D8D2C4"))
    fist(side, h, hand, b)
    # The live rings, each with four clamps.
    for i in range(3):
        n = "_rings[%d]" % (i if side > 0 else 3 + i)
        r = b.bone(n)
        loop = [(.150 * math.sin(2 * math.pi * j / 20), 0, .150 * math.cos(2 * math.pi * j / 20)) for j in range(20)]
        b.add(k.sweep(loop, (0, 1, 0), [(-.031, -.012), (.031, -.012), (.031, .008), (.020, .017), (-.020, .017), (-.031, .008)], close=True), GLOW, r, at=n, ao=False)
        for a in (45, 135, 225, 315):
            b.add(k.bar(.040, .080, .042), IRON, r, at=n, local=rot(y=a) @ tr(0, 0, .150))
    # Scrap crowded round the cuff.
    sc = "_scrap_l" if side > 0 else "_scrap_r"
    q = b.bone(sc)
    spot = lambda d, y, lift: (Vector((math.sin(math.radians(d)) * (.168 + lift), y, math.cos(math.radians(d)) * (.168 + lift))), Vector((math.sin(math.radians(d)), 0, math.cos(math.radians(d)))))
    if side > 0:
        items = [(nut(.026, .020), "D9A84E", 0, .008, 14, .0), (nut(.019, .016), "C9C6BE", 0, .008, 0, .0), (bolt(.014, .070), "C9C6BE", 90, .020, 160, .012),
                 (k.block(.070, .044, .010, .003), "8C5A3A", 180, .006, -18, .006), (cog(.040, .018, 8, .016), "8E8F95", 90, -.012, 0, .008)]
        items[1] = (nut(.019, .016), "C9C6BE", 270, .010, 0, .0)
    else:
        items = [(cog(.044, .020, 8, .018), "8E8F95", 0, .004, 0, .008), (nut(.024, .018), "D9A84E", 270, .010, 20, .0), (nut(.017, .014), "C9C6BE", 180, .000, 0, .0),
                 (bolt(.013, .064), "D9A84E", 270, -.012, 100, .012)]
    scrap(b, q, sc, spot, items)


def pad(b, name, side):
    """Shoulder shells riding the arm: a hull plate with hazard stripes on the
    left, a copper one buried in scrap on the right."""
    up = b.bone(name)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, up, at=name, local=local, **kw)
    wide = 1.14 if side > 0 else 1.0

    def at(a, p, lift=0.0, r=.158):
        r = r * wide + lift
        a, p = math.radians(a), math.radians(p)
        return Vector((side * (math.cos(a) * math.cos(p) * r - .018), .030 + r * .84 * math.sin(p), math.sin(a) * math.cos(p) * r * 1.12))

    def out_at(a, p):
        a, p = math.radians(a), math.radians(p)
        return Vector((side * math.cos(a) * math.cos(p), math.sin(p), math.sin(a) * math.cos(p)))
    cols = [lerp(-108, 108, i / 11) for i in range(12)]
    out, back = k.shell([[at(a, p) for p in (86, 62, 38, 14, -8)] for a in cols], .016)
    add(out, HULL if side > 0 else COPPER)
    add(back, BLACK)
    low, back = k.shell([[at(a, p, -.010) for p in (4, -14, -30)] for a in cols[1:-1]], .014)
    add(low, COPPER if side > 0 else HULL)
    add(back, BLACK)
    rim = [at(a, -8, .002) for a in cols]
    add(strip(rim, [out_at(a, 0) for a in cols], raised(.024, .014, .005)), "team", ao=False)
    if side > 0:
        # Three painted stripes from the buoy it was cut from, and its number plate.
        for a in (-52, -26, 0, 26, 52):
            q = [(at(a + 9 * t, p, .001), out_at(a + 9 * t, p)) for p, t in ((6, 0), (24, .5), (42, 1))]
            add(strip([p for p, _ in q], [n for _, n in q], raised(.026, .004, .001)), "rgb:E9E0CC", ao=False)
        top = k.place(at(0, 70, .006), out_at(0, 70))
        add(k.block(.060, .060, .018, .006), STEEL, top, flat=True)
        add(vm.torus(.026, .007, 12, 5), STEEL, top @ tr(0, 0, .026))
    else:
        scrap(b, up, name, lambda a, p, lift: (at(a, p, lift), out_at(a, p)), [
            (cog(.062, .028, 8, .022), "9A9BA0", -14, 40, 0, .004), (nut(.026, .020), "D9A84E", 30, 16, 12, .0),
            (spanner(.80), "C9C6BE", -52, 30, 60, .012), (nut(.018, .016), "C9C6BE", 8, 8, 0, .0), (bolt(.014, .062), "8C5A3A", 64, 12, 30, .010),
            (k.block(.074, .050, .010, .003), "6A7B80", 82, 30, 30, .004), (nut(.019, .015), "D9A84E", -40, 8, 0, .0)])
        # Somebody's enamel mug.
        m = k.place(at(40, 56, -.004), out_at(40, 56)) @ rot(x=90) @ vm.scl(1.12, 1.12, 1.12)
        mug = vm.merge(vm.loft([(0, .036, .036, 2), (.074, .039, .039, 2), (.078, .042, .042, 2), (.074, .035, .035, 2), (.016, .032, .032, 2)], 14, cap0=0, cap1=0),
                       vm.tube([(.036, .060, 0), (.064, .056, 0), (.066, .026, 0), (.036, .016, 0)], .006, 5))
        cream, blue, dark = k.srgb("EFE8D6"), k.srgb("55406E"), k.srgb("3A3038")
        add(mug, "rgb:FFFFFF+ink", m, color=lambda co: tuple(blue if co.y > .073 else dark if co.x ** 2 + co.z ** 2 < .0345 ** 2 and co.y < .06 and co.y > .002 else cream))


def arc(b):
    """The live arc between the fists: a jagged bolt with a thin second strand."""
    r = b.bone("_arc")
    rng = np.random.default_rng(7)
    for amp, w, n in ((.040, .013, 13), (.066, .006, 11)):
        pts = []
        for i in range(n):
            e = math.sin(math.pi * i / (n - 1)) ** .5
            y, z = rng.uniform(.45, 1.0, 2) * amp * e
            pts.append((lerp(-.5, .5, i / (n - 1)), y * (1 if i % 2 else -1), z * (1 if (i // 2) % 2 else -1)))
        b.add(vm.tube(pts, w, 5), "var:_arc_mat", r, at="_arc", ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    clamp(b, torso)
    cloths(b)
    leg(b, "leg_l")
    leg(b, "leg_r")
    for name, side in (("arm_l", 1), ("arm_r", -1)):
        arm(b, name, side)
        pad(b, name, side)
    head(b)
    arc(b)
