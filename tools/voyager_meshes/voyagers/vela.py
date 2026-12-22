"""Vela, Marksman (Halcyon): the last sailor, with the skiff's sails on her back.

Made by Opus 5.6 (Dec 2026): a white pressure suit cut like a deck jacket, with
gold buttons, a slate sailor collar and a gold neckerchief; a sealed helmet with
a dark sea-blue visor under her navigator's cap, goggles pushed up on it and two
cap ribbons flying behind. On her back a mast step carries two light-sails: foil
gores between gold battens on real spars, a sun on each, a lamp at every
masthead. Her left hand works the sheet line off a brass winch on her belt; her
right holds the long rifle, with a spyglass for a scope, a sail for a stock and
a little jib under the barrel. A sextant swings from her right hip and the
skiff's logbook rides behind it.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
SLATE = "trim+ink"
NAVY = "rgb:2C4361+ink"
BLUE = "rgb:2C4361"  # the same paint for small marks, no outline
GOLD = "rgb:E3AE45+metal"
CLOTH = "rgb:EDB945+ink"
STEEL = "rgb:B4C0C9+metal+ink"
SPAR = "rgb:CBD5DB+metal"
RUBBER = "rgb:1E2731"
LINE = "rgb:F1E6CB"
FOIL = "tint+ink"
SEAM = "var:_seam_mat"

BODY = k.Skin([(.665, .080, .076), (.640, .128, .094), (.600, .168, .112), (.545, .178, .124), (.480, .174, .130), (.410, .158, .122),
               (.340, .138, .108), (.270, .134, .104), (.200, .148, .113), (.120, .166, .124), (.030, .172, .128)], 2.4)


def adder(b, bone, at):
    """Shorthand for adding pieces to one bone in one node's space."""
    return lambda bm, role, local=None, bone=bone, **kw: b.add(bm, role, bone, at=at, local=local, **kw)


def rod(bm, z, x=0.0, y=0.0):
    """A shape built up along +Y, laid along +Z from (x, y, z)."""
    return vm.moved(bm, tr(x, y, z) @ rot(x=90))


def along(p, q):
    """A transform taking +Y onto the way from p to q."""
    d = (Vector(q) - Vector(p)).normalized()
    return tr(*p) @ Vector((0, 1, 0)).rotation_difference(d).to_matrix().to_4x4()


def on(deg, y, lift=0.0):
    p, n = BODY.around(deg, y, lift)
    return k.place(p, n)


def open_sheet(grid):
    """A single sheet through rows of points (its material draws both sides)."""
    import bmesh
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in row] for row in grid]
    for a, c in zip(vs, vs[1:]):
        for j in range(len(a) - 1):
            bm.faces.new((a[j], c[j], c[j + 1], a[j + 1]))
    bm.normal_update()
    return bm


# ------------------------------------------------------------------ head

R = (.146, .150, .158)


def dome(yaw, pitch, lift=0.0):
    """A point on the helmet's shell and its outward direction."""
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
    n = Vector([d[i] / R[i] for i in range(3)]).normalized()
    return Vector([d[i] * R[i] for i in range(3)]) + n * lift, n


def shell_plate(yaws, rows, thick=.012):
    """A plate on the helmet: `rows` of (pitch, lift, share of the width)."""
    return k.shell([[dome(y * w, p, lift)[0] for p, lift, w in rows] for y in yaws], thick)[0]


def visor_paint(p):
    """Dark glass that mirrors a bright horizon over a deep sea."""
    y = p[:, 1]
    c = k.mix(k.srgb("16283F")[None].repeat(len(p), 0), k.srgb("3F86AE"), k.step(.060, -.012, y))
    return k.mix(c, k.srgb("101D30"), k.step(-.014, -.020, y))


def head(b):
    h = b.bone("head")
    add = adder(b, h, "head")

    def span(deg, n):
        return [lerp(-deg, deg, i / n) for i in range(n + 1)]
    # A closed white shell on a ribbed neck seal and a gold lock ring.
    add(vm.ellipsoid(*R, 22, 13), SUIT)
    add(vm.loft([(-.158, .096, .094, 2), (-.140, .104, .102, 2), (-.126, .095, .094, 2), (-.110, .106, .106, 2), (-.085, .100, .104, 2)], 18, cap0=None, cap1=None), RUBBER)
    add(vm.band(-.128, -.104, .118, .120, 2, .020, 20), GOLD)
    # Visor in a raised slate frame.
    lo, hi, half = -24, 25, 60
    glass = vm.sphere_patch(1.0, -half, half, lo, hi, 18, 9)
    for v in glass.verts:
        v.co = Vector([v.co[i] * (R[i] + .010) for i in range(3)])
    add(glass, "rgb:FFFFFF+metal", color=k.paint(visor_paint), ao=False)
    rim = []
    for i in range(30):
        a = 2 * math.pi * i / 30
        c, s = math.cos(a), math.sin(a)
        rim.append(dome(half * math.copysign(abs(c) ** .6, c), (lo + hi) / 2 + (hi - lo) / 2 * math.copysign(abs(s) ** .6, s), .010)[0])
    add(k.sweep(rim, (0, 0, 1), k.ring_pts(.013, .012, 6), close=True), SLATE)
    # The sun low on that horizon, and two streaks of light.
    for y0, y1, role in ((-37, -28, LINE), (-24, -20.5, LINE)):
        s = vm.sphere_patch(1.0, y0, y1, -8, 19, 2, 5)
        for v in s.verts:
            v.co = Vector(((v.co.x + v.co.y * .35) * (R[0] + .0118), v.co.y * (R[1] + .0118), v.co.z * (R[2] + .0118)))
        add(s, role, ao=False)
    # Jaw guard: a rounded chin with a breather and a gold edge.
    g = []
    for y in span(70, 14):
        f = math.cos(math.radians(y * 1.28)) ** 2
        g.append([dome(y * w, p, lift + push * f)[0] for p, lift, push, w in ((-25, .012, .006, 1), (-31, .014, .012, .96), (-43, .010, .016, .84), (-54, .002, .008, .66))])
    add(k.shell(g, .012)[0], SUIT)
    add(vm.tube([c[0] for c in g], .0055, 5), GOLD)
    q, n = dome(0, -39, .024)
    m = k.place(q, n)
    add(k.block(.070, .034, .018, .006), SLATE, m, flat=True)
    for i in range(3):
        add(k.bar(.010, .020, .008), RUBBER, m @ tr(-.020 + .020 * i, 0, .007))
    # Ear cups with gold hubs, and the team light over the nape.
    for s in (-1, 1):
        e = tr(.136 * s, -.006, -.012) @ rot(z=-90 * s)
        add(vm.cylinder(.050, .043, .034, 14, .006), SLATE, e)
        add(vm.cylinder(.028, .022, .012, 12), GOLD, e @ tr(0, .032, 0))
    add(k.sweep([dome(y, -14, .003)[0] for y in range(128, 235, 13)], (0, 1, 0), k.chamfered(.022, .014, .003)), "team", ao=False, flat=True)
    cap(b, h)


def cap(b, h):
    """Her navigator's cap, pulled down over the helmet, and its ribbons."""
    hat = tr(0, .064, -.006) @ rot(x=-9, z=-3)
    add = adder(b, h, "head")
    n = 24
    add(vm.loft([(-.004, .152, .160, 2.05), (.050, .152, .160, 2.05)], n, cap0=None, cap1=None), NAVY, hat)
    # A soft crown, wider than the band, pressed flat on top.
    add(vm.loft([(.042, .150, .158, 2.05), (.058, .168, .178, 2.05), (.074, .177, .189, 2.05, 0, -.003), (.090, .173, .184, 2.05, 0, -.005), (.104, .150, .160, 2.05, 0, -.006),
                 (.108, .100, .108, 2.0, 0, -.006)], n, cap0=None, cap1=.05), SLATE, hat)
    add(vm.moved(vm.torus(1, .0075 / .19, n, 5), tr(0, .075, -.003) @ scl(.178, .19, .190)), GOLD, hat)
    add(vm.cylinder(.020, .016, .014, 10), GOLD, hat @ tr(0, .108, -.006))
    for y in (.004, .040):
        add(vm.band(y - .005, y + .005, .157, .165, 2.05, .008, n), GOLD, hat)
    # The short brim.
    g = []
    for i in range(13):
        a = math.radians(lerp(-62, 62, i / 12))
        f = math.cos(a * 1.45) ** .8 if abs(a * 1.45) < math.pi / 2 else 0.0
        g.append([(math.sin(a) * (.150 + r * f), .004 - d * f, math.cos(a) * (.158 + r * f)) for r, d in ((0, 0), (.034, .010), (.066, .028))])
    out, back = k.shell(g, .010)
    add(vm.merge(out, back), NAVY, hat)
    add(vm.tube([c[-1] for c in g], .0055, 5), GOLD, hat)
    # Goggles pushed up on the crown, strapped round the band.
    add(vm.band(.014, .032, .1585, .1665, 2.05, .010, n), RUBBER, hat)
    for s in (-1, 1):
        m = hat @ tr(.052 * s, .048, .160) @ rot(y=17 * s) @ rot(x=66)
        add(vm.cylinder(.044, .040, .036, 14), RUBBER, m)
        add(vm.moved(vm.torus(.036, .0085, 14, 5), tr(0, .036, 0)), GOLD, m)
        add(vm.ellipsoid(.030, .010, .030, 12, 4), "var:_goggle_mat", m @ tr(0, .035, 0), ao=False)
    add(k.block(.030, .014, .020, .004), GOLD, hat @ tr(0, .052, .178) @ rot(x=-22), flat=True)

    # Two ribbon tails from a bow at the back of the band.
    r = b.bone("_ribbons")
    tail = adder(b, r, "_ribbons")
    for s in (-1, 1):
        tail(vm.ellipsoid(.030, .017, .012, 8, 6), CLOTH, tr(.024 * s, .018, -.022) @ rot(z=24 * s))
        ln = .40 if s < 0 else .34
        g = []
        for i in range(5):
            u = i / 4 * 2 - 1
            col = []
            for j in range(10):
                t = j / 9
                wave = math.sin(t * 6.5 + (0 if s < 0 else 1.4))
                w = lerp(.016, .034, t)
                fork = .030 * (1 - abs(u)) * smoothstep(.8, 1, t)
                col.append((s * (.012 + .085 * t ** 1.2) + u * w, .012 - ln * t + fork, -.026 - .125 * smoothstep(0, .55, t) - .030 * wave * t - .010 * u * s))
            g.append(col)
        out, back = k.shell(g, .007)
        tail(vm.merge(out, back), CLOTH)
        for j in (7, 8):
            tail(k.sweep([(c[j][0], c[j][1], c[j][2]) for c in g], (0, 1, 0), k.ring_pts(.0062, .0075, 4)), BLUE)
    tail(vm.ellipsoid(.013, .013, .012, 8, 5), GOLD, tr(0, .016, -.030))


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .15, .14)
    add = adder(b, torso, "torso")
    add(vm.loft([(-.105, .118, .092, 2.5, 0, .004), (-.040, .164, .122, 2.5), (.040, .171, .127, 2.4), (.10, .166, .123, 2.4)], 22, cap0=.4, cap1=None), SUIT, bone=hips)
    add(BODY.mesh(24, cap0=None), SUIT, bone=waist)
    # Slate side panels, seamed in gold.
    for s in (-1, 1):
        out, _ = BODY.sheet([s * a for a in (70, 62, 64, 72)], [s * a for a in (116, 122, 120, 112)], [.53, .44, .34, .275], .005, .009, 5)
        add(out, "trim", bone=waist)
        for a in ((70, 62, 64, 72), (116, 122, 120, 112)):
            add(vm.tube([BODY.around(s * d, y, .006)[0] for d, y in zip(a, (.53, .44, .34, .275))], .0055, 4), GOLD, bone=waist)
    # The jacket's lapped front: an edge down her left and two rows of buttons.
    edge = [BODY.on(x, y, .004) for x, y in ((.030, .475), (.046, .42), (.054, .34), (.054, .272))]
    add(vm.ribbon([p for p, _ in edge], [n for _, n in edge], .016, .010), BLUE, bone=waist)
    for y, x in ((.415, .068), (.350, .060), (.288, .056)):
        for s in (-1, 1):
            p, n = BODY.on(s * x - .004, y, .010)
            add(vm.cylinder(.0125, .0095, .010, 8), GOLD, k.place(p, n) @ rot(x=90), bone=waist)
    # Its skirt: two flared panels, slashed at the front and back.
    for lo, hi in ((16, 168), (192, 344)):
        g = []
        for i in range(13):
            a = lerp(lo, hi, i / 12)
            p0, n0 = BODY.around(a, .215, .010)
            fold = .010 * math.sin(i * 1.9)
            g.append([p0 + n0 * (d + fold * t) + Vector((0, -.150 * t - .018 * t * math.cos(math.radians(a - 180)) ** 2, 0)) for t, d in ((0, 0), (.35, .020), (.7, .042), (1, .060))])
        out, lining = k.shell(g, .010)
        add(out, SUIT, bone=hips)
        add(lining, BLUE, bone=hips)
        add(vm.tube([g[0][j] for j in range(4)] + [c[-1] for c in g[1:-1]] + [g[-1][j] for j in (3, 2, 1, 0)], .0065, 5), GOLD, bone=hips)
    # Belt: team light all the way round between two slate rails.
    add(vm.band(.205, .262, .148, .118, 2.4, .020, 24), SLATE, bone=waist)
    add(vm.band(.219, .248, .153, .123, 2.4, .020, 24), "team", bone=waist, ao=False)
    add(k.block(.066, .062, .022, .008), GOLD, tr(0, .233, .122), bone=waist, flat=True)
    add(k.block(.036, .032, .016, .004), BLUE, tr(0, .233, .130), bone=waist, flat=True)
    collar(b, torso)
    # Harness: a strap across her ribs that holds the mast step.
    pts = [BODY.around(a, .392, .012) for a in range(24, 158, 14)]
    for s in (-1, 1):
        add(vm.ribbon([(p.x * s, p.y, p.z) for p, _ in pts][::s], [(n.x * s, n.y, n.z) for _, n in pts][::s], .028, .010), RUBBER)
        p, n = BODY.around(52 * s, .392, .016)
        add(k.block(.040, .040, .014, .004), GOLD, k.place(p, n), flat=True)
    # Neck ring.
    add(vm.band(.630, .672, .112, .110, 2, .022, 22), SLATE)


def collar(b, torso):
    """The sailor collar: a square flap behind, a V in front, a gold kerchief."""
    add = adder(b, torso, "torso")
    angs = [(10, .500, .448), (20, .555, .458), (32, .600, .478), (48, .640, .515), (68, .662, .560), (90, .668, .588), (114, .668, .566), (138, .668, .535), (160, .668, .515), (180, .668, .512)]
    angs += [(360 - a, t, e) for a, t, e in reversed(angs[:-1])]
    g, trim = [], []
    for a, top, end in angs:
        lift = .016
        g.append([BODY.around(a, lerp(top, end, j / 4), lift + .006 * (j == 4))[0] for j in range(5)])
        trim.append((BODY.around(a, lerp(top, end, .66), lift + .0035)[0], BODY.around(a, lerp(top, end, .84), lift + .0055)[0]))
    out, _ = k.shell(g, .012)
    add(out, NAVY)
    for i in (0, 1):
        add(vm.tube([t[i] for t in trim], .0042, 4), LINE)
    # Kerchief: a roll under the V, a knot and two tails.
    for s in (-1, 1):
        add(vm.tube([BODY.around(s * a, y, .020)[0] for a, y in ((38, .622), (24, .562), (12, .500), (2, .462))], .013, 6, [.007, .012, .015, .015]), CLOTH)
    p, n = BODY.on(0, .458, .026)
    add(k.block(.040, .038, .030, .010), CLOTH, k.place(p, n), flat=True)
    for s in (-1, 1):
        t = [(-.012, 0), (.012, 0), (.030, -.088), (.004, -.108), (-.020, -.080)]
        add(vm.slab(t if s > 0 else [(-x, y) for x, y in reversed(t)], .010, .003, 1), CLOTH, k.place(p, n) @ tr(.007 * s, -.012, .004 + .003 * s) @ rot(z=12 * s, x=6), flat=True)
    # Shoulder boards, each with a strip of team light.
    for s in (-1, 1):
        m = tr(.152 * s, .652, -.004) @ rot(z=-17 * s)
        add(k.block(.118, .022, .092, .007), NAVY, m, flat=True)
        add(k.block(.090, .012, .036, .003), "team", m @ tr(.004 * s, .011, 0), ao=False, flat=True)
        for z in (-.036, .036):
            add(k.bar(.106, .008, .008), GOLD, m @ tr(0, .011, z))
        for i in range(6):
            add(vm.cylinder(.0055, .0075, .032, 5), GOLD, m @ tr(.060 * s, -.024, -.038 + i * .0152) @ rot(z=14 * s))


def gear(b, hips, torso):
    """The mast step on her back, the winch, the logbook and the sextant."""
    add = adder(b, torso, "torso")
    c = tr(0, .415, -.166)
    add(vm.rbox(.206, .262, .096, .30, 2), SUIT, c)
    add(k.block(.224, .030, .106, .006), "team", tr(0, .500, -.166), ao=False, flat=True)
    # Solar cells: a dark panel with a gold grid.
    add(k.block(.150, .150, .020, .005), NAVY, tr(0, .392, -.216), flat=True)
    for i in (-1, 0, 1):
        add(k.bar(.140, .004, .006), GOLD, tr(0, .392 + i * .036, -.2265))
        add(k.bar(.004, .140, .006), GOLD, tr(i * .036, .392, -.2265))
    # Side bottles, the yoke between the hinges, and the stub mast.
    for s in (-1, 1):
        add(vm.lathe([(.012, 0), (.027, .014), (.027, .150), (.014, .168), (.010, .185)], 10), SLATE, tr(.122 * s, .305, -.160))
        for y in (.335, .425):
            add(vm.band(y, y + .014, .030, .030, 2, .006, 10), GOLD, tr(.122 * s, 0, -.160))
    add(k.block(.190, .050, .052, .012), SLATE, tr(0, .575, -.165), flat=True)
    add(vm.tube([(0, .53, -.212), (0, .70, -.220), (0, .875, -.232)], .016, 8, [.018, .015, .011]), STEEL)
    for y in (.565, .72):
        add(vm.cylinder(.023, .023, .022, 10, .004), GOLD, tr(0, y, -.213 - (y - .53) * .05))
    add(vm.tube([(-.070, .795, -.226), (.070, .795, -.226)], .0065, 5), GOLD)
    for s in (-1, 1):
        add(vm.tube([(0, .868, -.232), (.070 * s, .795, -.226), (.092 * s, .535, -.196)], .0032, 3), LINE)
    add(vm.cylinder(.020, .024, .014, 10), GOLD, tr(0, .872, -.232))
    add(vm.ellipsoid(.024, .028, .024, 10, 7), "team", tr(0, .908, -.232), ao=False)
    add(vm.cylinder(.018, .008, .014, 10), GOLD, tr(0, .930, -.232))

    # The winch on her left hip; the line leaves its top for her hand.
    w = tr(.196, .160, .040) @ rot(z=-90) @ rot(y=0)
    low = adder(b, hips, "torso")
    low(k.block(.030, .100, .092, .008), SLATE, tr(.186, .165, .040), flat=True)
    low(vm.lathe([(.040, 0), (.040, .010), (.026, .016), (.024, .036), (.034, .046), (.034, .056)], 14), GOLD, w)
    low(vm.lathe([(.030, .017), (.034, .024), (.030, .031), (.033, .037)], 12, cap0=False, cap1=False), LINE, w)
    low(vm.tube([(0, .056, 0), (0, .070, 0), (.052, .072, .018)], .0075, 5), GOLD, w)
    low(vm.cylinder(.011, .011, .032, 8, .003), RUBBER, w @ tr(.052, .070, .018))
    # The skiff's logbook behind her right hip.
    m = on(222, .135, .062) @ rot(z=-5)
    low(k.block(.092, .124, .030, .004), NAVY, m, flat=True)
    low(k.block(.084, .114, .024, .003), LINE, m @ tr(-.008, 0, 0), flat=True)
    low(k.bar(.012, .128, .036), GOLD, m @ tr(.018, 0, 0))
    low(k.block(.034, .034, .036, .006), GOLD, m @ tr(-.014, .004, 0) @ rot(z=45), flat=True)
    # A pouch behind her left hip.
    m = on(142, .135, .060)
    low(k.block(.086, .088, .044, .010), SLATE, m, flat=True)
    low(k.block(.091, .034, .050, .007), SUIT, m @ tr(0, .032, .001), flat=True)
    low(vm.ellipsoid(.008, .008, .007, 8, 4), GOLD, m @ tr(0, .022, .027))

    # The sextant on a short chain: an arc, a frame, an arm and a mirror.
    sx = adder(b, b.bone("_sextant"), "_sextant")
    f = tr(-.066, -.052, .010) @ rot(y=-90) @ rot(z=-8)
    sx(vm.tube([(0, .010, 0), (-.040, .006, .004), (-.064, -.046, .010)], .0065, 5), GOLD)
    r = .150
    arc = [(r * math.sin(math.radians(a)), -r * math.cos(math.radians(a)), 0) for a in range(-34, 35, 8)]
    sx(k.sweep(arc, (0, 0, 1), k.chamfered(.014, .028, .003)), GOLD, f, flat=True)
    for a in (-32, 32):
        sx(vm.tube([(0, 0, 0), (r * math.sin(math.radians(a)), -r * math.cos(math.radians(a)), 0)], .0075, 5), GOLD, f)
    sx(vm.tube([(-.050, -.080, 0), (.050, -.080, 0)], .006, 5), GOLD, f)
    sx(vm.tube([(0, .006, .008), (.030, -.156, .008)], .006, 5), LINE, f)
    sx(vm.cylinder(.015, .015, .022, 10, .003), LINE, f @ tr(0, 0, -.010) @ rot(x=90) @ tr(0, -.011, 0))
    sx(vm.cylinder(.013, .016, .060, 8), RUBBER, f @ tr(-.068, -.060, .012) @ rot(z=-68))


# ------------------------------------------------------------------ the sails

GORES = 4
TACK, PEAK, CLEW, ROACH = Vector((.078, -.050, 0)), Vector((.440, .600, 0)), Vector((.400, -.270, 0)), Vector((.610, .150, 0))


def sail_at(u, v):
    """A point on her left sail in its hinge's space: u from the boom up to the
    peak, v from the spar out to the free edge."""
    q = min(max(u, 0.0), 1.0)
    spar = TACK.lerp(PEAK, q) + Vector((.014, -.008, 0)) * math.sin(math.pi * q)
    edge = CLEW.lerp(ROACH, q).lerp(ROACH.lerp(PEAK, q), q)
    puff = abs(math.sin(math.pi * GORES * q))
    p = spar.lerp(edge, v * (1 - .012 * puff * v))
    belly = math.sin(math.pi * min(v, 1)) * (.35 + .65 * math.sin(math.pi * min(q * .9 + .05, 1)))
    return Vector((p.x, p.y, -.060 * belly - .012 * puff * math.sin(math.pi * v)))


def sail(b, i, side):
    name = "_sails[%d]" % i
    add = adder(b, b.bone(name), name)

    def at(u, v, z=0.0):
        p = sail_at(u, v)
        return Vector((p.x * side, p.y, p.z + z))

    def patch(u0, u1, v0, v1, nu, nv, z=0.0):
        return open_sheet([[at(lerp(u0, u1, a / nu), lerp(v0, v1, c / nv), z) for c in range(nv + 1)] for a in range(nu + 1)])
    # The foil itself, in the material the script lights.
    add(patch(0, 1, 0, 1, GORES * 4, 8), "var:_sail_mats[%d]" % i, ao=False)
    # Painted sailcloth on both faces: a sleeve along the spar, corner patches.
    # (cut on the foil's own grid, so the faces stay parallel to it).
    for u0, u1, v0, v1, nu, nv in ((0, 1, 0, .125, 16, 1), (0, .125, .75, 1, 2, 2), (.875, 1, .125, 1, 2, 7)):
        for z in (.004, -.004):
            bm = patch(u0, u1, v0, v1, nu, nv, z)
            bm.normal_update()
            for f in bm.faces:
                if f.normal.z * z < 0:
                    f.normal_flip()
            add(bm, "trim", ao=False)
    # Gold battens and edges, lit like the seam on her rifle.
    for g in range(1, GORES):
        add(vm.tube([at(g / GORES, v / 6) for v in range(7)], .0072, 5), SEAM, ao=False)
    add(vm.tube([at(u / 16, 1) for u in range(17)], .0085, 5), SEAM, ao=False)
    # Spars: the yard along the front edge, the boom along the foot.
    add(vm.tube([at(-.0, 0) - Vector((.022 * side, .040, 0))] + [at(u / 6, 0) for u in range(7)] + [at(1, 0) + Vector((.020 * side, .035, 0))], .015, 8,
                [.017, .017, .017, .016, .015, .014, .012, .010, .008]), SPAR)
    add(vm.tube([at(0, v / 4) for v in range(5)] + [at(0, 1) + Vector((.022 * side, -.018, 0))], .012, 7, [.015, .014, .013, .012, .011, .009]), SPAR)
    for u in (.02, .25, .5, .75):
        p, q = at(max(u - .02, 0), 0), at(u + .02, 0)
        add(vm.cylinder(.021, .021, .020, 8), GOLD, along(p, q))
    # Gooseneck from the hinge to the foot of the yard, a lamp at the peak.
    add(vm.cylinder(.030, .030, .085, 12, .006), SLATE, tr(0, -.050, 0))
    for y in (-.056, .026):
        add(vm.cylinder(.035, .035, .012, 12), GOLD, tr(0, y, 0))
    add(vm.tube([(0, -.010, 0), (.045 * side, -.030, 0), tuple(at(0, 0))], .015, 7), GOLD)
    top = at(1, 0) + Vector((.024 * side, .048, 0))
    add(vm.ellipsoid(.019, .022, .019, 10, 7), "team", tr(*top), ao=False)
    add(vm.cylinder(.015, .017, .012, 8), GOLD, tr(top.x, top.y - .026, top.z))
    # The Halcyon sun on both faces, laid on the foil's own curve.
    c = sail_at(.44, .52)
    net = np.array([sail_at(u, v) for u in np.linspace(.2, .7, 41) for v in np.linspace(.1, .95, 41)])

    def lay(x, y, z):
        near = net[np.argmin((net[:, 0] - c.x - x) ** 2 + (net[:, 1] - c.y - y) ** 2)]
        return Vector(((c.x + x) * side, c.y + y, near[2] + z))
    for z in (.007, -.007):
        for rings, role, lift in ((((0, 0), (.046, .046), (.088, .050)), GOLD, 1.0), (((0, 0), (.036, .036)), SEAM, 1.6)):
            grid = [[lay(r[a % 2] * math.sin(math.pi * a / 10), r[a % 2] * math.cos(math.pi * a / 10), z * lift) for r in rings] for a in range(21)]
            bm = open_sheet(grid)
            for f in bm.faces:
                f.normal_update()
                if f.normal.z * z < 0:
                    f.normal_flip()
            add(bm, role, ao=False)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.43, -.79)
    knee = vm.split(thigh, shin, -.43, .13)
    rings = [(.055, .074, .084), (-.04, .083, .094), (-.12, .082, .092), (-.20, .075, .083), (-.29, .066, .073), (-.345, .066, .071), (-.375, .061, .066), (-.43, .060, .066),
             (-.485, .061, .065), (-.52, .064, .068), (-.60, .060, .064)]
    add = adder(b, thigh, name)
    add(vm.loft([(y, x, z, 2.2) for y, x, z in rings], 14, cap0=.5, cap1=None), SUIT, bone=knee)
    # A slate stripe down the outside, piped in gold.
    sk = k.Skin(rings, 2.2)
    ys = [-.03, -.12, -.21, -.30, -.36]
    out, _ = sk.sheet(90 * side - 24, 90 * side + 24, ys, .005, .008, 4)
    add(out, "trim", bone=thigh)
    for d in (-24, 24):
        add(vm.tube([sk.around(90 * side + d, y, .006)[0] for y in ys], .005, 4), GOLD, bone=thigh)
    # Kneepad.
    g, _ = sk.sheet([-30, -52, -58, -52, -28], [30, 52, 58, 52, 28], [-.355, -.385, -.43, -.475, -.505], .012, .014, 9)
    add(g, SLATE, bone=vm.split(thigh, shin, -.43, .15))
    add(vm.ellipsoid(.032, .038, .014, 10, 6), GOLD, tr(0, -.43, .078), bone=vm.split(thigh, shin, -.43, .05))
    # Sea boots with a turned-down cuff on pale deck soles.
    k.boot(b, name, shin, -.86, NAVY, sole="rgb:E4DAC3+ink", w=.90, length=.92, top=.285, shaft=1.02, segs=14)
    low = adder(b, shin, name)
    low(vm.loft([(-.628, .080, .083, 2.2), (-.600, .083, .086, 2.2), (-.552, .079, .082, 2.2), (-.548, .066, .069, 2.2)], 14, cap0=None, cap1=None), SUIT)
    low(vm.band(-.638, -.624, .083, .086, 2.2, .012, 14), GOLD)
    if side > 0:  # a rolled chart strapped to her left thigh
        p, n = sk.around(48, -.21, .026)
        m = k.place(p, n) @ rot(z=-6)
        add(vm.cylinder(.024, .024, .170, 10), LINE, m @ tr(0, -.085, 0))
        for y in (-.092, .078):
            add(vm.cylinder(.028, .028, .016, 10), GOLD, m @ tr(0, y, 0))
        for y in (-.165, -.262):
            add(vm.band(y - .011, y + .011, .090, .098, 2.2, .010, 14), BLUE)
            q, n = sk.around(48, y, .052)
            add(k.block(.026, .026, .012, .003), GOLD, k.place(q, n), flat=True)


def arm(b, name, side):
    upper, fore = b.arm(name, -.28)
    elbow = vm.split(upper, fore, -.28, .11)
    add = adder(b, upper, name)
    low = adder(b, fore, name)
    prof = [(.045, .050), (.010, .066), (-.050, .067), (-.090, .061), (-.112, .064), (-.170, .056), (-.225, .057), (-.250, .051), (-.280, .053), (-.310, .050), (-.340, .054),
            (-.400, .052), (-.430, .050)]
    add(vm.loft([(y, r, r, 2.1) for y, r in prof], 13, cap0=.6, cap1=None), SUIT, bone=elbow)
    # Shoulder guard, turned to sit on top while she aims, with a team rim.
    g = []
    for i in range(9):
        a = math.radians(lerp(-78, 100, i / 8))
        g.append([(side * math.cos(a) * math.cos(math.radians(p)) * .086, .004 + math.sin(math.radians(p)) * .088, math.sin(a) * math.cos(math.radians(p)) * .086)
                  for p in (62, 38, 12, -14, -34)])
    out, _ = k.shell(g, .011)
    add(out, SLATE)
    add(vm.tube([c[-1] for c in g], .0075, 5), "team", ao=False)
    add(vm.tube([c[2] for c in g], .0045, 4), GOLD)
    # Elbow patch on the outside.
    add(vm.ellipsoid(.020, .046, .036, 10, 6), SLATE, tr(.044 * side, -.28, -.006), bone=elbow)
    # A long turned-back cuff with two gold rings, then the glove.
    low(vm.loft([(-.385, .058, .058, 2.1), (-.395, .064, .064, 2.1), (-.470, .058, .058, 2.1), (-.476, .046, .046, 2.1)], 13, cap0=None, cap1=None), NAVY)
    for y in (-.415, -.440):
        low(vm.band(y - .0055, y + .0055, .065, .065, 2.1, .008, 13), GOLD)
    low(vm.loft([(-.465, .040, .042, 2.1), (-.530, .036, .040, 2.2)], 10, cap0=None, cap1=.4), SLATE)


def grip_frame(b, name, node, at, up):
    """Where a fist closes on a grip of `node`: at `at`, the grip running `up`,
    the wrist back toward the elbow."""
    into = b.mat(name).inverted() @ b.mat(node)
    z = (into.to_3x3() @ Vector(up)).normalized()
    p = into @ Vector(at)
    y = Vector((0, -.28, 0)) - p
    y = (y - z * y.dot(z)).normalized()
    x = y.cross(z)
    return vm.Matrix(((x.x, y.x, z.x, p.x), (x.y, y.y, z.y, p.y), (x.z, y.z, z.z, p.z), (0, 0, 0, 1)))


GRIP, UP = (0, -.066, -.012), (0, 1, .24)
HANDLE = (0, -.562, .004)


def hands(b, hips):
    fore = b.bone("arm_r", "fore")
    f = grip_frame(b, "arm_r", "_rifle", GRIP, UP)
    b.add(k.fist(1, .021), SLATE, fore, at="arm_r", local=f)
    b.add(k.block(.014, .044, .074, .005), SUIT, fore, at="arm_r", local=f @ tr(-.056, .012, 0), flat=True)
    # The left hand on the sheet line's toggle.
    fore = b.bone("arm_l", "fore")
    low = adder(b, fore, "arm_l")
    m = tr(*HANDLE)
    low(k.fist(-1, .019), SLATE, m)
    low(k.block(.014, .044, .074, .005), SUIT, m @ tr(.056, .012, 0), flat=True)
    low(rod(vm.cylinder(.019, .019, .150, 10, .004), -.075, 0, 0), CLOTH, m)
    for z in (-.080, .070):
        low(rod(vm.cylinder(.025, .025, .014, 10, .003), z, 0, 0), GOLD, m)
    # The sheet: from the winch to the toggle, sagging, half hers, half the hip's.
    o = b.mat("torso").inverted() @ b.mat("arm_l")
    a, c = Vector((.228, .190, .050)), o @ Vector((HANDLE[0], HANDLE[1], -.080))
    pts = [a.lerp(c, t / 14) + Vector((.012, -.070, 0)) * math.sin(math.pi * t / 14) for t in range(15)]
    d = c - a

    def rule(co):
        t = min(max((co - a).dot(d) / d.dot(d), 0.0), 1.0)
        return {hips: 1 - t, fore: t}
    b.add(vm.tube(pts, .0075, 6), LINE, rule, at="torso")


# ------------------------------------------------------------------ the rifle

def rifle(b):
    """Barrel along +Z, sights up; her fist closes just under the origin."""
    add = adder(b, b.bone("_rifle"), "_rifle")

    def box(secs, role, y=0.0, cut=.28, **kw):
        add(k.sweep([(0, y + dy, z) for z, _, _, dy in secs], (1, 0, 0), [k.chamfered(w, h, min(w, h) * cut) for _, w, h, _ in secs]), role, flat=True, **kw)
    # Receiver, with white cheek plates and a lit seam down each side.
    box(((-.060, .044, .060, .004), (-.040, .056, .080, .004), (.250, .058, .084, .004), (.300, .050, .070, .008)), NAVY)
    for s in (-1, 1):
        p = [(.000, -.026), (.225, -.026), (.255, .004), (.225, .030), (.030, .030)]
        add(vm.slab([(z * -s, y) for z, y in (p if s < 0 else p[::-1])], .008, .002, 1), SUIT, tr(.030 * s, .004, 0) @ rot(y=90 * s), flat=True)
        add(k.bar(.006, .010, .180), SEAM, tr(.036 * s, .006, .120), ao=False)
        add(vm.cylinder(.010, .010, .006, 8), GOLD, tr(.034 * s, -.014, .205) @ rot(z=-90 * s))
    # Grip, trigger and guard.
    lean = math.degrees(math.atan2(UP[2], 1))
    add(k.block(.034, .128, .042, .008), RUBBER, tr(*GRIP) @ rot(x=lean) @ tr(0, -.006, 0), flat=True)
    add(k.block(.040, .014, .050, .004), GOLD, tr(0, -.136, -.029) @ rot(x=lean), flat=True)
    add(vm.tube([(0, -.030, .100), (0, -.082, .094), (0, -.090, .060), (0, -.078, .024)], .0055, 5), GOLD)
    # The stock: a little sail of foil on a gold yard, with battens.
    st = [(-.045, .034), (-.050, -.034), (-.150, -.062), (-.270, -.150), (-.305, -.070), (-.312, .000), (-.300, .062), (-.170, .044)]
    add(vm.slab([(-z, y) for z, y in st], .030, .006, 1), FOIL, rot(y=90), flat=True)
    add(vm.tube([(0, .036, -.040), (0, .048, -.170), (0, .066, -.306)], .0105, 6), GOLD)
    add(vm.tube([(0, .066, -.306), (0, .000, -.320), (0, -.070, -.312), (0, -.152, -.276)], .0105, 6), GOLD)
    for s in (-1, 1):
        for z0, y0, z1, y1 in ((-.085, .036, -.150, -.054), (-.150, .040, -.222, -.106), (-.220, .048, -.284, -.120)):
            add(vm.tube([(.016 * s, y0, z0), (.016 * s, y1, z1)], .0035, 4), GOLD)
    # Spyglass scope: three brass draws, dark ends, two rings.
    sy = .094
    add(rod(vm.lathe([(.017, 0), (.017, .080), (.022, .084), (.022, .185), (.028, .189), (.028, .290), (.034, .300), (.034, .322)], 12, cap1=False), -.090, 0, sy), GOLD)
    add(rod(vm.cylinder(.023, .020, .022, 12, .004), -.108, 0, sy), RUBBER)
    add(rod(vm.cylinder(.029, .029, .006, 12), .222, 0, sy), "var:_goggle_mat", ao=False)
    for z in (-.015, .080, .185):
        add(rod(vm.cylinder(.031, .031, .016, 12), z, 0, sy), BLUE)
    for z in (.015, .150):
        add(k.block(.022, .040, .026, .004), RUBBER, tr(0, .060, z), flat=True)
    # Fore-end: white, ribbed in navy, a lit seam along the top.
    box(((.285, .046, .058, .012), (.310, .056, .066, .012), (.540, .046, .054, .016), (.570, .034, .040, .018)), SUIT)
    for i in range(4):
        z = .345 + i * .052
        box(((z - .008, .061 - i * .0022, .071 - i * .003, .013 + i * .0008), (z + .008, .061 - i * .0022, .071 - i * .003, .013 + i * .0008)), BLUE)
    add(k.bar(.014, .010, .250), SEAM, tr(0, .049, .425) @ rot(x=1.5), ao=False)
    # Barrel, bands, and the jib rigged under it.
    add(vm.tube([(0, .018, .30), (0, .018, .60), (0, .018, .88)], .018, 10, [.022, .020, .017]), STEEL)
    for z in (.585, .700, .800):
        add(rod(vm.cylinder(.026, .026, .016, 10, .003), z, 0, .018), GOLD)
    jib = [(.560, -.004), (.560, -.062), (.700, -.030), (.800, -.002)]
    add(vm.slab([(-z, y) for z, y in reversed(jib)], .010, .0, 1), FOIL, rot(y=90), flat=True)
    add(vm.tube([(0, -.004, .556), (0, -.066, .556), (0, -.034, .700), (0, .004, .812)], .0055, 5), GOLD)
    # Muzzle: a flared bell between three small fins.
    add(rod(vm.lathe([(.022, 0), (.026, .010), (.026, .045), (.034, .078), (.027, .078), (.018, .040)], 12, cap1=False), .850, 0, .018), NAVY)
    add(vm.moved(vm.torus(.031, .0045, 14, 5), tr(0, .018, .928) @ rot(x=90)), SEAM, ao=False)
    for i in range(3):
        fin = vm.slab([(.022, -.030), (.052, -.052), (.058, -.030), (.024, .034)], .009, .002, 1)
        add(fin, SUIT, tr(0, .018, .880) @ rot(z=90 + 120 * i) @ rot(x=90), flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    gear(b, hips, torso)
    sail(b, 0, -1)
    sail(b, 1, 1)
    head(b)
    rifle(b)
    hands(b, hips)
