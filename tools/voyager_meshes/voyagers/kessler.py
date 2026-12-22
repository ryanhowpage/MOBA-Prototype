"""Kessler, Mage (Kestrel): the salvager who rides the debris.

Made by Opus 5.6 (Dec 2026): a lean gunmetal work suit mended with whatever
the wrecks gave her. A sealed helmet whose black glass carries one cyan orbit
line; a broken solar panel for a left pauldron and a debris-orange hull plate
for the right; a torn gold heat blanket down her back; a jet pack with a
salvaged dish. Her right hand is the magnet: a copper-wound gauntlet with a
cyan field disc in the palm. Seven pieces of real wreckage ride the orbit
round her, joined by the field that holds them.
"""

import math

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
DARK = "trim+ink"
ORANGE = "paint2+ink"
# Four white paints, colored per vertex.
PAINT, MARK = "rgb:FFFFFF+ink", "rgb:FFFFFF"
METAL, SHINE = "rgb:FFFFFF+metal+ink", "rgb:FFFFFF+metal"
FIELD = "var:_glove_mat"
HOT = "var:_scrap_mat"

ELBOW, KNEE, ANKLE, FLOOR = -.255, -.43, -.76, -.88

BODY = k.Skin([(.665, .080, .078), (.635, .128, .098), (.585, .166, .114), (.50, .168, .124), (.40, .152, .118), (.29, .130, .104),
               (.20, .124, .100), (.11, .138, .108), (.02, .158, .118), (-.05, .162, .122)], 2.4)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


TITAN, STEEL, COPPER = flat("B4BAC0"), flat("7C838C"), flat("C0713C")
RUBBER, OLIVE = flat("1B1D22"), flat("8A8672")


def ribs(y0, y1, count, r0, r1, deep=.009, n=2.2, depth=1.0):
    """Bellows between two heights, as loft rings."""
    out = []
    for i in range(count):
        for t, d in ((.0, 0.0), (.5, deep)):
            r = lerp(r0, r1, (i + t) / count) + d
            out.append((lerp(y0, y1, (i + t) / count), r, r * depth, n))
    return out + [(y1, r1, r1 * depth, n)]


def crinkle(p, s=1.0):
    """Cheap creases for metal foil."""
    x, y, z = p[0] * s, p[1] * s, p[2] * s
    return (math.sin(x * 61 + math.sin(y * 37) * 2.1) + math.sin(y * 53 + x * 29 + math.sin(z * 41)) + math.sin((x + y) * 97) * .6) / 2.6


def foil_paint():
    """Gold heat foil, lighter on its creases."""
    lo, mid, hi = (k.srgb(c) for c in ("8C6328", "C99A4A", "F0CF86"))

    def fn(co):
        t = crinkle(co) * .5 + .5
        return tuple(lo + (mid - lo) * t * 2 if t < .5 else mid + (hi - mid) * (t * 2 - 1))
    return fn


def patch(b, skin, deg, y, w, h, bone, at, tilt=0, foil=True):
    """A stitched mend: a crumpled square with stitches round its edge."""
    p, n = skin.around(deg, y, .005)
    f = k.place(p, n) @ rot(z=tilt)
    bm = k.block(w, h, .012, .003)
    b.add(bm, SHINE if foil else MARK, bone, at=at, local=f, flat=True, color=foil_paint() if foil else OLIVE)
    for i in range(3):
        x = (i / 2 - .5) * w * .78
        for s in (-1, 1):
            b.add(k.bar(.005, .017, .006), MARK, bone, at=at, local=f @ tr(x, h * .5 * s, .005) @ rot(z=14 * s), color=RUBBER)


def rivets(b, spots, role, bone, at, local, color, r=.006):
    for x, y, z in spots:
        b.add(vm.ellipsoid(r, r, r * .7, 6, 4), role, bone, at=at, local=local @ tr(x, y, z), color=color)


# ------------------------------------------------------------------ helmet

HELM = k.Skin([(.176, .040, .046), (.158, .084, .098), (.118, .124, .142), (.060, .147, .166), (.0, .151, .170), (-.055, .142, .162),
               (-.105, .118, .142), (-.145, .098, .112)], 2.2)


def glass(yaw, t, lift):
    """The faceplate: tall at the brow, tapering to the temples."""
    e = (yaw / 78) ** 2
    return HELM.around(yaw, lerp(-.066 + .026 * e, .084 - .020 * e, t), lift + .010 * math.sin(math.pi * t))[0]


def helmet(b):
    h = b.bone("head")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=local, **kw)
    add(HELM.mesh(22, cap0=.3, cap1=0), SUIT)

    # Black glass with her orbit line lit across it.
    yaws = [lerp(-76, 76, i / 16) for i in range(17)]
    out, _ = k.shell([[glass(y, t, .012) for t in (0, .2, .4, .6, .8, 1)] for y in yaws], .008)
    add(out, SHINE, ao=False, color=k.fade("0A1218", "2A3C48", -.04, .08, 1))
    for y0, y1 in ((40, 47), (50, 53)):
        bm = vm.bmesh.new()
        g = [[bm.verts.new(glass(y + 10 * t, t, .0145)) for t in (.62, .78, .93)] for y in (y0, y1)]
        for i in range(2):
            bm.faces.new((g[0][i], g[1][i], g[1][i + 1], g[0][i + 1]))
        add(bm, MARK, ao=False, color=flat("9FB6C2"))

    # Two orbits that cross, and the flash where they met.
    for y0, y1, at, wide, lift in ((-64, 64, lambda y: .47 - .06 * (y / 64) ** 2, .0125, .0128), (-24, 40, lambda y: .12 + .0108 * (y + 24), .0055, .0140)):
        line = [lerp(y0, y1, i / 14) for i in range(15)]
        size = [.003 + (wide - .003) * math.sin(math.pi * i / 14) ** .5 for i in range(15)]
        add(k.sweep([glass(y, at(y), lift) for y in line], (0, 1, 0), [k.ring_pts(w, .005, 6) for w in size]), FIELD, ao=False)
    star = [((.026, .007)[i % 2] * math.cos(math.pi * i / 4), (.026, .007)[i % 2] * math.sin(math.pi * i / 4)) for i in range(8)]
    add(vm.slab(star, .012, 0), "core", k.place(glass(8, .47, .018), HELM.around(8, 0)[1]) @ rot(z=20), ao=False, flat=True)
    edge = [glass(y, 0, .016) for y in yaws] + [glass(y, 1, .016) for y in reversed(yaws)]
    add(k.sweep(edge, (0, 1, 0), k.ring_pts(.011, .012, 5), close=True), METAL, color=TITAN)

    # A hull plate welded over the crown, its bead still showing.
    g = []
    for i in range(8):
        u = i / 7
        row = []
        for j in range(8):
            a = math.radians(lerp(44, 146, j / 7))
            x = lerp(-.062, .062 - .022 * (j / 7), u)
            c = math.cos(a)
            row.append((x, .194 * math.sin(a) * math.sqrt(1 - (x / .17) ** 2), .192 * math.copysign(abs(c) ** .85, c)))
        g.append(row)
    out, _ = k.shell(g, .014)
    add(out, ORANGE)
    for s in (0, 7):
        add(vm.tube([Vector(p) * 1.004 for p in g[s]], .006, 5, [.005 if i % 2 else .0075 for i in range(8)]), SHINE, color=STEEL)
    for i in (1, 6):
        for j in (1, 4, 6):
            p = Vector(g[i][j])
            add(vm.ellipsoid(.007, .007, .005, 6, 4), SHINE, k.place(p * 1.012, p), color=TITAN)
    # A lit strip up the back, and a foil mend beside it.
    pts = [HELM.around(180, y, .008) for y in (-.075, -.03, .02, .07)]
    add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .030, .012), "team", ao=False)
    patch(b, HELM, 138, .010, .070, .080, h, "head", 9)

    # Jaw guard: a titanium shell with vents and one filter can.
    ys = [-.074, -.095, -.118, -.142]
    out, _ = HELM.sheet([-46, -50, -46, -36], [46, 50, 46, 36], ys, .020, .016, 11)
    add(out, METAL, color=TITAN)
    for i in range(3):
        for s in (-1, 1):
            p, n = HELM.around((8 + 9 * i) * s, -.110 - .002 * i, .022)
            add(k.bar(.007, .026, .008), MARK, k.place(p, n) @ rot(z=-8 * s), color=RUBBER)
    p, n = HELM.around(50, -.098, .020)
    can = k.place(p, n) @ rot(x=90)
    add(vm.cylinder(.024, .022, .022, 10, .004), METAL, can, color=STEEL)
    add(vm.cylinder(.015, .013, .008, 8, .002), SHINE, can @ tr(0, .020, 0), color=COPPER)

    # Right temple: the spotter lamp on its bracket. Left: a radio puck.
    add(k.block(.030, .060, .080, .008), DARK, tr(-.160, .022, -.006), flat=True)
    lamp = tr(-.186, .050, -.012) @ rot(x=90)
    add(vm.lathe([(.018, -.030), (.030, -.018), (.031, .040), (.037, .050), (.037, .066), (.024, .066), (.024, .060)], 14), METAL, lamp, color=STEEL)
    add(vm.ellipsoid(.024, .008, .024, 10, 4), "core", lamp @ tr(0, .064, 0), ao=False)
    add(vm.band(.012, .024, .035, .035, 2, .008, 14), ORANGE, lamp)
    puck = tr(.146, .012, -.018) @ rot(z=-90)
    add(vm.cylinder(.046, .040, .032, 14, .006), DARK, puck)
    add(vm.cylinder(.026, .022, .012, 12, .003), SHINE, puck @ tr(0, .030, 0), color=COPPER)
    # A bent aerial she never straightened.
    add(vm.tube([(.170, .020, -.040), (.176, .110, -.066), (.168, .180, -.082), (.192, .245, -.104)], .006, 5), DARK)
    add(vm.ellipsoid(.015, .015, .015, 8, 6), "team", tr(.193, .252, -.106), ao=False)
    # Neck gasket and locking ring.
    add(vm.loft(ribs(-.180, -.130, 2, .098, .100, .008), 16, cap0=0, cap1=None), DARK)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .15)
    b.add(BODY.mesh(20, cap0=.2, cap1=.35), SUIT, waist, at="torso")
    # Soft waist: bellows between the harness and the belt.
    b.add(vm.loft([(y, x * 1.0, x * .81, 2.4) for y, x, _, _ in ribs(.200, .085, 3, .130, .142, .009)], 18, cap0=None, cap1=None), DARK, waist, at="torso")
    # Orange yoke over the shoulders.
    out, _ = BODY.sheet(-180, 180, [.640, .605, .565, .525], .009, .012, 25)
    b.add(out, ORANGE, torso, at="torso")
    # Neck ring the helmet locks into.
    b.add(vm.band(.640, .668, .128, .124, 2, .030, 22), METAL, torso, at="torso", color=TITAN)
    b.add(vm.band(.664, .676, .119, .115, 2, .022, 22), "team", torso, at="torso", ao=False)

    # Sternum plate cut from a hull: six sides, an offset stripe, rivets.
    p, n = BODY.on(0, .455, .014)
    f = k.place(p, n)
    out6 = [(-.062, .050), (-.078, .0), (-.044, -.074), (.044, -.074), (.078, .0), (.062, .050)]
    b.add(k.plate(out6, .026, .006), METAL, torso, at="torso", local=f, flat=True, color=TITAN)
    # The debris scope: a round screen with an orbit and what is on it.
    s = f @ tr(0, -.006, .016)
    b.add(vm.moved(vm.cylinder(.046, .042, .018, 18, .004), rot(x=90)), DARK, torso, at="torso", local=s)
    b.add(vm.ellipsoid(.034, .034, .008, 14, 4), SHINE, torso, at="torso", local=s @ tr(0, 0, .016), ao=False, color=flat("0D2229"))
    b.add(vm.moved(vm.torus(.026, .0022, 16, 4), rot(z=28) @ vm.scl(1, .42, 1) @ rot(x=90)), FIELD, torso, at="torso", local=s @ tr(0, 0, .0235), ao=False)
    for x, y, r in ((.0, .0, .006), (.022, .017, .005)):
        b.add(vm.ellipsoid(r, r, .004, 6, 4), FIELD, torso, at="torso", local=s @ tr(x, y, .024), ao=False)
    rivets(b, [(-.056, .036, .014), (.056, .036, .014), (-.034, -.062, .014), (.034, -.062, .014)], SHINE, torso, "torso", f, STEEL)

    # Harness: webbing from the pack over the yoke and back under the arms.
    for sd in (-1, 1):
        pts, nrm = [], []
        for x, y, z, nn in ((.098, .560, -.120, (0, .3, -1)), (.100, .628, -.070, (0, 1, -.5)), (.100, .646, .0, (0, 1, 0)), (.102, .622, .068, (0, 1, .7))):
            pts.append(Vector((x * sd, y, z)))
            nrm.append(Vector(nn))
        for x, y in ((.104, .560), (.106, .490), (.104, .410), (.106, .330)):
            q, m = BODY.on(x * sd, y, .020)
            pts.append(q)
            nrm.append(m)
        for a, y in ((82, .285), (118, .300)):
            q, m = BODY.around(a * sd, y, .014)
            pts.append(q)
            nrm.append(m)
        b.add(vm.ribbon(pts, nrm, .034, .012), DARK, torso, at="torso")
        q, m = BODY.on(.104 * sd, .395, .026)
        b.add(k.block(.050, .030, .016, .004), METAL, torso, at="torso", local=k.place(q, m), flat=True, color=COPPER)
    # Mends on the suit.
    patch(b, BODY, -40, .300, .078, .070, torso, "torso", -11)
    patch(b, BODY, 62, .330, .060, .072, torso, "torso", 8, foil=False)

    # Trunks, belt of team light, buckle, pouches.
    b.add(vm.loft([(.03, .158, .118, 2.5), (-.05, .162, .122, 2.5), (-.105, .135, .108, 2.5)], 22, cap0=None, cap1=.5), SUIT, hips, at="hips")
    b.add(vm.band(.018, .058, .172, .133, 2.4, .022, 22), "team", hips, at="hips", ao=False)
    b.add(vm.band(.056, .070, .175, .136, 2.4, .024, 22), DARK[:-4], hips, at="hips")
    b.add(vm.band(.004, .018, .175, .136, 2.4, .024, 22), DARK[:-4], hips, at="hips")
    b.add(k.block(.066, .070, .024, .010), METAL, hips, at="hips", local=tr(0, .037, .138), flat=True, color=TITAN)
    b.add(k.block(.030, .032, .018, .006), ORANGE, hips, at="hips", local=tr(0, .037, .150), flat=True)
    for a, w in ((-38, .070), (40, .062)):
        q, m = BODY.around(a, -.020, .034)
        g = k.place(q, m)
        b.add(k.block(w, .078, .046, .010), DARK, hips, at="hips", local=g, flat=True)
        b.add(k.block(w + .006, .026, .052, .006), ORANGE, hips, at="hips", local=g @ tr(0, .030, .001), flat=True)
    # Tether reel on the right hip, wound with orange line.
    r = tr(-.196, -.030, -.020) @ rot(z=90)
    b.add(vm.lathe([(.030, -.026), (.050, -.020), (.054, -.010), (.050, 0), (.054, .010), (.050, .020), (.030, .026)], 14), ORANGE, hips, at="hips", local=r)
    for y in (-.032, .024):
        b.add(vm.cylinder(.066, .066, .010, 14), METAL, hips, at="hips", local=r @ tr(0, y, 0), color=STEEL)
    b.add(vm.cylinder(.020, .018, .016, 8, .003), SHINE, hips, at="hips", local=r @ tr(0, .032, 0), color=COPPER)


def hook(b):
    """A grapple she fishes wrecks with, on a short strop."""
    h = b.bone("_hook")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="_hook", local=local, **kw)
    add(vm.tube([(-.004, .040, 0), (.018, .010, .002), (.022, -.050, .004), (.022, -.095, .004)], .0085, 6), ORANGE)
    add(k.block(.030, .040, .030, .006), METAL, tr(.022, -.105, .004), flat=True, color=COPPER)
    arc = [math.radians(lerp(100, -130, i / 10)) for i in range(11)]
    pts = [(0, -.168 + .040 * math.sin(a), .040 * math.cos(a)) for a in arc]
    add(vm.tube(pts, .011, 6, [.012] * 8 + [.011, .008, .002]), METAL, tr(.022, 0, .002), color=TITAN)


def pack(b, torso):
    """Jet pack: a gunmetal case, two tanks, corner jets, a salvaged dish."""
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=local, **kw)
    m = tr(-.010, .400, -.172)
    add(k.block(.225, .290, .105, .022), DARK, m, flat=True)
    add(k.block(.200, .070, .118, .012), ORANGE, m @ tr(0, .118, 0), flat=True)
    add(k.block(.205, .018, .126, .004), "team", m @ tr(0, .072, 0), ao=False, flat=True)
    # Louvres and a lit status bar.
    for i in range(4):
        add(k.block(.090, .012, .016, .003), METAL, m @ tr(.036, .036 - i * .026, -.054) @ rot(x=-24), flat=True, color=STEEL)
    add(k.block(.024, .120, .016, .004), "team", m @ tr(-.066, -.030, -.054), ao=False, flat=True)
    # Tanks slung low, copper-strapped, over the main jets.
    for s in (-1, 1):
        t = tr(-.010 + .066 * s, .200, -.182)
        add(vm.lathe([(.020, -.014), (.044, .010), (.047, .030), (.047, .095), (.040, .110)], 14), METAL, t, color=TITAN)
        add(vm.band(.046, .062, .051, .051, 2, .008, 14), SHINE, t, color=COPPER)
        add(vm.lathe([(.022, -.008), (.020, -.020), (.036, -.058), (.030, -.058), (.016, -.024)], 12, cap0=True, cap1=False), METAL, t, color=STEEL)
        # Corner jets: a cube with three small bells.
        q = tr(-.010 + .138 * s, .500, -.178)
        add(k.block(.048, .048, .048, .008), METAL, q, flat=True, color=TITAN)
        for a in (rot(z=-90 * s), rot(x=180), tr()):
            add(vm.lathe([(.009, .022), (.018, .046), (.014, .046)], 8, cap0=False, cap1=True), SHINE, q @ a, color=STEEL)
    # The dish, off some dead satellite: a bite out of its rim.
    d = tr(-.118, .660, -.225)
    add(vm.tube([(-.085, .520, -.200), (-.100, .600, -.218), (-.118, .652, -.224)], .011, 6), METAL, color=STEEL)
    dish = vm.bmesh.new()
    rows = []
    n = 18
    for r, z in ((.0, .0), (.028, .003), (.054, .012), (.076, .026)):
        rows.append([dish.verts.new(((r - (.020 if r > .07 and i in (3, 4) else 0)) * math.cos(2 * math.pi * i / n), (r - (.020 if r > .07 and i in (3, 4) else 0)) * math.sin(2 * math.pi * i / n), z))
                     for i in range(n)] if r else [dish.verts.new((0, 0, 0))])
    for i in range(n):
        dish.faces.new((rows[0][0], rows[1][i], rows[1][(i + 1) % n]))
        for a, c in zip(rows[1:], rows[2:]):
            dish.faces.new((a[i], c[i], c[(i + 1) % n], a[(i + 1) % n]))
    g = vm.bmesh.ops.extrude_face_region(dish, geom=dish.faces[:])
    for v in g['geom']:
        if isinstance(v, vm.bmesh.types.BMVert):
            v.co.z -= .009
    vm.bmesh.ops.recalc_face_normals(dish, faces=dish.faces)
    e = d @ rot(x=-38, y=0) @ rot(y=-20)
    add(dish, METAL, e, color=flat("C9CDD0"))
    add(vm.tube([(0, 0, 0), (0, 0, .056)], .005, 5), SHINE, e, color=COPPER)
    add(vm.ellipsoid(.011, .011, .011, 8, 6), "core", e @ tr(0, 0, .060), ao=False)


def blanket(b):
    """The torn heat blanket off a dead satellite, clamped behind the left
    shoulder: crumpled gold outside, dull lining, a burnt, ragged hem."""
    f = b.bone("_foil")
    o = Vector((.12, .58, -.14))
    nu, nv = 21, 13
    tear = [0, .05, .01, .06, -.01, .03, .075, .02, -.02, .035, .0, .06, .015, -.025, .03, .07, .0, .04, -.01, .055, .02]

    def fold(u, t):
        return math.sin(u * 17.0 + .8 + 1.2 * t) * (.25 + .75 * t)
    g = []
    for i in range(nu):
        u = i / (nu - 1)
        col = []
        for j in range(nv):
            t = j / (nv - 1)
            # Over the pack, then round behind the arm; it flares as it falls.
            a = smoothstep(.66, 1.0, u)
            x = lerp(lerp(-.010, .205, u), lerp(-.090, .335, u), t ** .85)
            z = lerp(-.274, -.088, a) - lerp(.050, .085, a) * math.sin(math.pi * .5 * min(t * 1.25, 1)) - .020 * fold(u, t)
            y = lerp(.602, -.02 - .17 * math.sin(math.pi * min(u * .85 + .08, 1)) + tear[i], t)
            c = math.sin(i * 2.7 + j * 1.9) * math.sin(j * 2.3 - i * 1.3) * .006
            col.append(Vector((x + c, y, z + c)) - o)
        g.append(col)
    lo, mid, hi, burn = (k.srgb(c) for c in ("7E5522", "C6934A", "F6D893", "2E211A"))

    def gold(co):
        # Bright on each ridge and crease, deep in the folds, burnt at the hem.
        i, j = min(((i, j) for i in range(nu) for j in range(nv)), key=lambda q: (g[q[0]][q[1]] - co).length_squared)
        t = .5 + .42 * fold(i / (nu - 1), j / (nv - 1)) + .30 * math.sin(i * 2.7 + j * 1.9) * math.sin(j * 2.3 - i * 1.3)
        t = min(max(t, 0), 1)
        c = lo + (mid - lo) * t * 2 if t < .5 else mid + (hi - mid) * (t * 2 - 1)
        w = {nv - 1: .92, nv - 2: .45}.get(j, 0.0)
        return tuple(c * (1 - w) + burn * w)
    out, back = k.shell(g, .007)
    b.add(out, SHINE, f, at="_foil", color=gold)
    b.add(back, MARK, f, at="_foil", color=k.fade("3A3028", "8D7F66", -.62, -.40, 1))
    # The bar it is bolted to.
    bar = [Vector(g[i][0]) + Vector((.004, .002, -.004)) for i in range(0, nu, 4)]
    b.add(k.sweep(bar, (0, 1, 0), k.chamfered(.030, .020, .005)), METAL, f, at="_foil", flat=True, color=TITAN)
    b.add(k.sweep([p + Vector((.001, -.020, -.004)) for p in bar], (0, 1, 0), k.chamfered(.012, .016, .003)), "team", f, at="_foil", ao=False, flat=True)
    for i in (0, 2, 4):
        b.add(vm.ellipsoid(.009, .009, .009, 6, 5), SHINE, f, at="_foil", local=tr(*(bar[i] + Vector((.004, 0, -.011)))), color=COPPER)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, KNEE, ANKLE)
    knee = vm.split(thigh, shin, KNEE, .13)
    add = lambda bm, role, bone, local=None, **kw: b.add(bm, role, bone, at=name, local=local, **kw)
    add(vm.loft([(.05, .078, .088, 2.3), (-.05, .086, .096, 2.3), (-.16, .082, .091, 2.3), (-.27, .070, .078, 2.3), (-.36, .061, .067, 2.3)], 16, cap0=.5, cap1=None), SUIT, knee)
    add(vm.loft(ribs(-.350, -.500, 4, .060, .057, .009, 2.2, 1.06), 14, cap0=None, cap1=None), DARK, knee)
    add(vm.loft([(-.490, .062, .068, 2.2), (-.55, .069, .077, 2.2, 0, -.006), (-.63, .061, .068, 2.2, 0, -.004)], 14, cap0=None, cap1=None), SUIT, shin)
    # Thigh plate in debris orange, a strap round it, a mend below.
    sk = k.Skin([(.0, .084, .094), (-.05, .086, .096), (-.16, .082, .091), (-.27, .070, .078), (-.36, .061, .067)], 2.3)
    lo, hi = (-8, 122) if side > 0 else (-122, 8)
    out, _ = sk.sheet([lo + 12, lo, lo + 4, lo + 22], [hi - 12, hi, hi - 4, hi - 22], [-.065, -.105, -.195, -.245], .010, .014, 8)
    add(out, ORANGE, thigh)
    for y in (-.092, -.215):
        r = sk.section(y)
        add(vm.band(y - .009, y + .009, r[0] + .014, r[1] + .014, 2.3, .012, 12), DARK, thigh)
    patch(b, sk, -46 if side > 0 else 46, -.300, .054, .050, thigh, name, 10 * side, foil=side > 0)
    sn = k.Skin([(-.49, .062, .068), (-.55, .069, .079), (-.63, .061, .070), (-.70, .060, .068)], 2.2)
    out, _ = sn.sheet([-34, -44, -40, -26], [34, 44, 40, 26], [-.500, -.530, -.600, -.660], .014, .012, 7)
    add(out, METAL, shin, color=TITAN)
    out, _ = sn.sheet(-9, 9, [-.512, -.575, -.640], .021, .010, 3)
    add(out, ORANGE, shin)
    # Knee cap.
    pad = vm.split(thigh, shin, KNEE, .05)
    add(k.shard(k.slate([(-.044, .038), (-.050, -.008), (-.026, -.056), (.026, -.056), (.050, -.008), (.044, .038)], .034, .0, (0, -.004, .040)), .004), METAL, pad,
        tr(0, KNEE + .006, .055), flat=True, color=TITAN)
    # Magnet boots: a heavy cuff, straps, a lit field pad in heel and toe.
    k.boot(b, name, shin, FLOOR, DARK, sole="rgb:FFFFFF+ink", w=1.10, length=.98, top=.205, shaft=1.0, segs=14)
    b.pieces[-1]["color"] = RUBBER
    add(vm.sphere_patch(.086, -88, 88, 4, 78, 10, 5, ry=.062, rz=.096, center=(0, FLOOR + .020, .092)), METAL, shin, color=TITAN)
    add(vm.loft([(-.645, .074, .080, 2.3), (-.662, .080, .086, 2.3), (-.705, .076, .082, 2.3), (-.722, .070, .076, 2.3)], 14, cap0=0, cap1=0), METAL, shin, color=STEEL)
    add(vm.band(-.692, -.674, .083, .089, 2.3, .010, 12), ORANGE, shin)
    add(vm.band(-.795, -.773, .078, .100, 2.4, .014, 14, cz=.012), DARK, shin)
    add(k.block(.026, .030, .014, .004), SHINE, shin, tr(.079 * side, -.784, .012) @ rot(y=90 * side), flat=True, color=COPPER)
    add(k.block(.060, .016, .012, .003), FIELD, shin, tr(0, FLOOR + .044, -.101), ao=False, flat=True)


def sleeve(b, name, side, upper, elbow):
    b.add(vm.loft([(.045, .046, .048, 2.1), (.015, .064, .068, 2.1), (-.05, .064, .068, 2.1), (-.13, .055, .058, 2.1), (-.195, .049, .052, 2.1)], 14, cap0=.6, cap1=None), SUIT, elbow, at=name)
    b.add(vm.loft(ribs(-.185, -.315, 4, .049, .046, .008, 2.1), 12, cap0=None, cap1=None), DARK, elbow, at=name)


def left_arm(b):
    name = "arm_l"
    upper, fore = b.arm(name, ELBOW)
    elbow = vm.split(upper, fore, ELBOW, .11)
    sleeve(b, name, 1, upper, elbow)
    add = lambda bm, role, bone, local=None, **kw: b.add(bm, role, bone, at=name, local=local, **kw)
    add(vm.loft([(-.300, .050, .052, 2.1), (-.35, .054, .057, 2.1), (-.42, .046, .049, 2.1), (-.455, .040, .044, 2.1)], 14, cap0=None, cap1=None), SUIT, fore)
    add(vm.band(-.352, -.328, .063, .066, 2.1, .014, 14), "team", fore, ao=False)
    # Forearm slate, taped on.
    add(k.block(.022, .078, .062, .006), DARK, fore, tr(.060, -.392, .006), flat=True)
    add(k.block(.010, .050, .040, .003), "core", fore, tr(.071, -.388, .006), ao=False, flat=True)
    # Work glove.
    add(vm.loft([(-.435, .053, .057, 2.1), (-.448, .056, .060, 2.1), (-.485, .046, .050, 2.1), (-.505, .038, .043, 2.1)], 14, cap0=0, cap1=0), ORANGE, fore)
    add(k.open_hand(1, 1.2, .98), DARK, fore, tr(0, -.500, .004))
    add(k.block(.014, .034, .064, .004), METAL, fore, tr(.022, -.555, .004), flat=True, color=TITAN)

    # The pauldron: a corner broken off a solar wing, cells and all.
    m = tr(.060, .032, .004) @ rot(y=-24) @ rot(z=-44) @ rot(x=10) @ vm.scl(1.08, 1.08, 1.08)
    edge = [(-.112, -.052), (.106, -.052), (.112, .030), (.070, .058), (.050, .096), (.006, .082), (-.040, .110), (-.112, .104)]
    lay = m @ rot(x=-90)   # outline x runs front to back, y up over the shoulder
    turn = lay @ rot(z=90)
    add(k.plate(edge, .020, .005), METAL, upper, turn, flat=True, color=TITAN)
    for i in range(4):
        for j in range(3):
            x, y = -.078 + i * .051, -.026 + j * .044
            if (i, j) in ((3, 2), (3, 1), (1, 2)):
                continue
            blue = flat(("27365F", "31457A", "222E52")[(i + 2 * j) % 3])
            add(k.bar(.045, .038, .010), SHINE, upper, turn @ tr(x, y, .010), flat=True, color=blue)
            add(k.bar(.003, .038, .002), MARK, upper, turn @ tr(x, y, .0158), color=TITAN)
    # Its lit edge, and the strap that holds it on.
    add(k.bar(.200, .012, .014), "team", upper, turn @ tr(-.003, -.058, 0), ao=False)
    add(vm.band(-.082, -.056, .070, .074, 2.1, .010, 14), DARK, upper)


def right_arm(b):
    name = "arm_r"
    upper, fore = b.arm(name, ELBOW)
    torso = b.bone("torso")
    elbow = vm.split(upper, fore, ELBOW, .11)
    sleeve(b, name, -1, upper, elbow)
    add = lambda bm, role, bone, local=None, **kw: b.add(bm, role, bone, at=name, local=local, **kw)
    # Two lapped hull plates on the shoulder, the lower one team-lit.
    for r, top, low, role in ((.094, 74, 2, ORANGE), (.088, 10, -34, METAL)):
        g = []
        for i in range(11):
            y = math.radians(lerp(-168, 0, i / 10) - 6)
            g.append([(r * math.cos(math.radians(lerp(low, top, j / 4))) * math.sin(y), r * math.sin(math.radians(lerp(low, top, j / 4))) - .012,
                       r * 1.06 * math.cos(math.radians(lerp(low, top, j / 4))) * math.cos(y)) for j in range(5)])
        out, _ = k.shell(g, .012)
        add(out, role, upper, color=TITAN if role == METAL else None)
        if role == ORANGE:
            add(vm.tube([Vector(c[0]) * 1.03 for c in g], .008, 5), "team", upper, ao=False)

    # Gauntlet: an electromagnet built round the forearm.
    add(vm.loft([(-.285, .058, .060, 2.2), (-.31, .062, .064, 2.2), (-.48, .058, .060, 2.2)], 14, cap0=None, cap1=0), DARK, fore)
    add(vm.cylinder(.076, .080, .022, 8, .004), METAL, fore, tr(0, -.312, 0), color=TITAN)
    for y in (-.352, -.402, -.452):
        wind = []
        for i in range(4):
            wind += [(.070, y - .016 + i * .0085), (.0775, y - .0118 + i * .0085)]
        add(vm.lathe(wind + [(.070, y + .018)], 12, cap0=False, cap1=False), SHINE, fore, color=COPPER)
    for y in (-.377, -.427):
        add(vm.torus(.069, .0085, 14, 5), FIELD, fore, tr(0, y, 0), ao=False)
    add(vm.cylinder(.082, .078, .020, 8, .004), METAL, fore, tr(0, -.492, 0), color=TITAN)
    # Three rails tie the coils together.
    for a in (90, 210, 330):
        x, z = .083 * math.cos(math.radians(a)), .083 * math.sin(math.radians(a))
        add(k.block(.020, .182, .020, .005), ORANGE, fore, tr(x, -.400, z) @ rot(y=-a + 90), flat=True)

    # The hand, bent back at the wrist, so the palm meets what she aims at.
    add(vm.ellipsoid(.056, .050, .056, 12, 8), DARK, fore, tr(0, -.510, 0))
    h = tr(0, -.530, .004) @ rot(x=45)
    hadd = lambda bm, role, local=None, **kw: add(bm, role, fore, h @ (local or tr()), **kw)
    hadd(k.block(.166, .150, .064, .018), SUIT, tr(0, -.058, 0), flat=True)
    hadd(k.block(.130, .110, .026, .008), METAL, tr(0, -.050, -.040), flat=True, color=TITAN)
    hadd(k.block(.034, .116, .012, .003), ORANGE, tr(.030, -.050, -.054), flat=True)
    # Palm disc: a copper coil, a titanium lip and the field between.
    p = tr(0, -.056, .030) @ rot(x=90)
    hadd(vm.cylinder(.078, .074, .020, 20, .004), METAL, p, color=TITAN)
    hadd(vm.torus(.058, .010, 20, 6), SHINE, p @ tr(0, .020, 0), color=COPPER)
    hadd(vm.cylinder(.050, .046, .012, 18, .003), FIELD, p @ tr(0, .014, 0), ao=False)
    hadd(vm.cylinder(.018, .014, .014, 10, .003), SHINE, p @ tr(0, .022, 0), color=STEEL)
    # Four fingers and a thumb: dark joints, titanium backs, field tips.
    digits = [(-.062, -.122, -13, .92), (-.021, -.130, -4, 1.06), (.021, -.130, 4, 1.02), (.062, -.122, 13, .84)]
    for x, y, a, ln in digits:
        digit(hadd, tr(x, y, .004) @ rot(z=a), ln)
    digit(hadd, tr(-.086, -.030, .012) @ rot(z=-58) @ rot(y=30), .84)

    # The power lead: pack to shoulder, then down the back of the arm. The
    # two runs meet under the shoulder plate, so a raised arm cannot tear it.
    def run(pts, count):
        path = []
        for i in range(count):
            u = i / (count - 1) * (len(pts) - 1)
            n = min(int(u), len(pts) - 2)
            path.append(Vector(pts[n]).lerp(Vector(pts[n + 1]), u - n))
        return vm.tube(path, .013, 6, [.0145 if i % 2 else .0115 for i in range(count)])
    add(run([(.002, .010, -.070), (-.006, -.060, -.086), (-.008, -.130, -.078), (.0, -.210, -.070), (.002, -.300, -.078)], 13), DARK, elbow)
    b.add(run([(-.080, .500, -.205), (-.125, .560, -.190), (-.165, .575, -.120), (-.195, .560, -.060)], 7), DARK, torso, at="torso")


def digit(add, m, ln):
    """One finger of the magnet hand, along -Y, curling toward +Z."""
    a, y, z = 0.0, 0.0, 0.0
    for i, (n, r) in enumerate(((.050, .0205), (.042, .0190), (.034, .0170))):
        a += (10, 20, 24)[i]
        f = m @ tr(0, y, z) @ rot(x=-a)
        n *= ln
        add(vm.ellipsoid(r * .95, r * .95, r * .95, 6, 4), DARK, f)
        add(k.block(r * 1.75, n * .92, r * 1.75, .005, (1.0, 1.0)), DARK if i == 1 else SUIT, f @ tr(0, -n * .52, 0), flat=True)
        add(k.bar(r * 1.45, n * .62, .010), METAL, f @ tr(0, -n * .52, -r * .92), flat=True, color=TITAN)
        y -= math.cos(math.radians(a)) * n
        z += math.sin(math.radians(a)) * n
    add(vm.ellipsoid(.012, .012, .012, 6, 4), FIELD, m @ tr(0, y, z), ao=False)


# ------------------------------------------------------------------ the orbit

def scraps(b):
    """Seven pieces of wreckage. Each lies along its orbit, a little tumbled,
    with a hot edge that brightens as the Cascade builds."""
    ring = b.mat("_ring")
    r = b.bone("_ring")
    for i in range(7):
        # The field lines between neighbours.
        a0, a1 = (2 * math.pi * (i + e) / 7 for e in (.27, .73))
        pts = []
        for j in range(5):
            a = lerp(a0, a1, j / 4)
            pts.append((.5 * math.cos(a), .05 * math.sin(a * 3), .5 * math.sin(a)))
        b.add(vm.tube(pts, .005, 4, [.0015, .0045, .006, .0045, .0015]), FIELD, r, at="_ring", ao=False)
    tumble = [(12, 0, 8), (70, 0, 10), (24, 6, -10), (0, 20, 24), (-20, 0, 12), (0, -18, -20), (30, 10, 6)]
    for i, build in enumerate((hull_plate, gear, solar, bolt, tank, pipe, truss)):
        name = "_scraps[%d]" % i
        ang = 2 * math.pi * i / 7
        node = b.mat(name)
        # x along the orbit, y up, z outward.
        out = Vector((math.cos(ang), 0, math.sin(ang)))
        up = Vector((0, 1, 0))
        side = up.cross(out)
        want = vm.Matrix(((side.x, 0, out.x, 0), (side.y, 1, out.y, 0), (side.z, 0, out.z, 0), (0, 0, 0, 1)))
        x, y, z = tumble[i]
        m = node.to_3x3().inverted().to_4x4() @ ring.to_3x3().to_4x4() @ want @ rot(x, y, z)
        bone = b.bone(name)
        build(lambda bm, role, local=None, m=m, bone=bone, name=name, **kw: b.add(bm, role, bone, at=name, local=m @ (local or tr()), **kw))


def hull_plate(add):
    o = [(-.100, -.050), (-.030, -.060), (.050, -.044), (.106, -.056), (.090, .010), (.108, .046), (.030, .040), (-.020, .062), (-.094, .044), (-.078, .0)]
    bend = lambda c: Vector((c.x, c.y, c.z - 3.2 * c.x * c.x))
    add(vm.deform(k.plate(o, .018, .004), bend), ORANGE, flat=True)
    add(vm.deform(k.plate([(x * .55 - .012, y * .5) for x, y in o], .010, .002), bend), MARK, tr(0, 0, .009), flat=True, color=flat("D9D6CC"))
    for x, y in ((-.076, .030), (-.066, -.036), (.074, .026), (.080, -.036)):
        add(vm.ellipsoid(.008, .008, .006, 6, 4), SHINE, tr(x, y, .010 - 3.2 * x * x), color=TITAN)
    add(vm.tube([bend(Vector((x, y, 0))) for x, y in ((.106, -.056), (.090, .010), (.108, .046))], .007, 5), HOT, ao=False)


def gear(add):
    add(k.gear(.082, .012, 8, .026, .020), METAL, flat=True, color=TITAN)
    for z in (-1, 1):
        add(vm.moved(vm.torus(.044, .006, 12, 3), tr(0, 0, .013 * z) @ rot(x=90)), HOT, ao=False)
    add(vm.moved(vm.cylinder(.022, .022, .052, 8, .003), tr(0, 0, -.026) @ rot(x=90)), SHINE, color=COPPER)


def solar(add):
    o = [(-.108, -.058), (.070, -.058), (.112, -.020), (.082, .008), (.104, .058), (-.040, .058), (-.062, .030), (-.108, .044)]
    add(k.plate(o, .014, .003), METAL, flat=True, color=TITAN)
    for i in range(4):
        for j in range(2):
            if (i, j) in ((0, 1),):
                continue
            add(k.bar(.043, .046, .020), SHINE, tr(-.078 + i * .048, -.027 + j * .052, 0), flat=True, color=flat(("27365F", "31457A")[(i + j) % 2]))
    add(vm.tube([(.070, -.058, 0), (.112, -.020, 0), (.082, .008, 0), (.104, .058, 0)], .006, 5), HOT, ao=False)


def bolt(add):
    m = rot(z=90)
    shank = []
    for i in range(5):
        shank += [(.017, -.060 + i * .018), (.022, -.051 + i * .018)]
    add(vm.lathe(shank + [(.018, .034), (.018, .046)], 8), METAL, m, color=STEEL)
    add(vm.cylinder(.044, .044, .034, 6, .005), METAL, m @ tr(0, .044, 0), color=TITAN)
    add(vm.cylinder(.040, .040, .026, 6, .004), METAL, m @ tr(0, -.030, 0) @ rot(y=20), color=COPPER)


def tank(add):
    """A burst propellant ball in half a cage."""
    add(vm.ellipsoid(.056, .056, .056, 14, 9), SHINE, color=foil_paint())
    add(vm.torus(.059, .009, 18, 5), METAL, color=TITAN)
    add(vm.torus(.059, .007, 18, 5), HOT, rot(z=90), ao=False)
    add(vm.cylinder(.018, .015, .034, 8, .003), METAL, tr(0, .048, 0), color=STEEL)


def pipe(add):
    m = rot(z=90)
    add(vm.lathe([(.020, -.090), (.027, -.090), (.027, .062)], 12), METAL, m, color=STEEL)
    add(vm.cylinder(.046, .046, .016, 12, .003), METAL, m @ tr(0, .058, 0), color=COPPER)
    add(vm.band(-.030, -.008, .031, .031, 2, .008, 12), ORANGE, m)
    add(vm.tube([(-.040, .0, 0), (-.030, .050, 0), (.010, .066, 0)], .015, 7), METAL, color=STEEL)


def truss(add):
    for y in (-.032, .032):
        for z in (-.026, .026):
            add(k.bar(.190 - .5 * abs(y + z), .012, .012), METAL, tr(.004 * (1 if y > 0 else -1), y, z), color=TITAN)
    for i in range(4):
        x = -.072 + i * .046
        s = 1 if i % 2 else -1
        for z in (-.026, .026):
            add(k.bar(.008, .080, .008), SHINE, tr(x, 0, z) @ rot(z=36 * s), color=STEEL)
        add(k.bar(.010, .010, .056), SHINE, tr(x, .032 * s, 0), color=STEEL)
    add(k.bar(.010, .076, .012), HOT, tr(.090, 0, .026), ao=False)
    add(k.bar(.010, .076, .012), HOT, tr(.090, 0, -.026), ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    pack(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    left_arm(b)
    right_arm(b)
    helmet(b)
    blanket(b)
    hook(b)
    scraps(b)
