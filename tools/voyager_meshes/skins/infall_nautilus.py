"""Nautilus (Deep Space): Infall.

A brass diver who lives in a great striped shell. Her long lower body is gone:
a soft neck of ribbed leather goes down into the mouth of the shell, which
coils up in front of her and has a lit porthole in every chamber. Six feelers
hang from her collar, and little fish bones and pearls ride in the disc.

Pivots of its own (entities/models/skins/infall_nautilus.gd): `_shell`,
`_hatch`, `_feelers` with `_feelers_low`, `_lamps`.
"""

import math
import random

import bmesh
import vm
from skinkit import Skin
from skins import _court as court
from skins import _night as night
from skins import _sea_life as sea
from skins import _wild as wild
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

BRASS, DARK_BRASS, TEAL, DEEP = "C98A3Cm", "7E5222m", "1F5A58", "123839"
CREAM, PALE, RUST, WINE = "FFDFAE", "FFEFD2", "C4481C", "6B2412"
LIT = "var:_window_mat"

# The coil: its middle in the shell's own space, its size, where the mouth is
# (degrees up from straight ahead) and how fast it winds in.
MID, SIZE, MOUTH, WIND = Vector((0, -.560, -.095)), .560, 44.0, .178


def coil(turned, lift=0.0):
    """(middle of the tube, outward, along, half height, half width) at
    `turned` degrees in from the mouth."""
    q = math.radians(turned)
    r = SIZE * math.exp(-WIND * q)
    a = math.radians(MOUTH) - q
    out = Vector((0, math.sin(a), math.cos(a)))
    along = Vector((0, math.cos(a), -math.sin(a)))
    return MID + out * r * .655, out, along, r * .350 + lift, r * .505 + lift


def on_shell(turned, side, lift=0.0):
    """A point of the shell and its normal; side in degrees: 0 on the outer
    edge, 90 on her left flank, -90 on her right."""
    c, out, along, h, w = coil(turned)
    s = math.radians(side)
    n = (out * math.cos(s) / h + Vector((1, 0, 0)) * math.sin(s) / w).normalized()
    return c + out * math.cos(s) * h + Vector((math.sin(s) * w, 0, 0)) + n * lift, n


def shell(s):
    pen = s.on("_shell")
    whole, rows, segs = 440, 84, 20
    bm, paint = bmesh.new(), sea.Paint()
    rust, wine, cream, pale = (sea.rgb(c) for c in (RUST, WINE, CREAM, PALE))

    def color(q, side):
        # Flames of rust that start at the outer edge and run out toward the
        # flank; the last chamber, by the mouth, is plain cream.
        edge = abs(side)
        wave = math.sin(math.radians(q * 9.0 + 26 * math.sin(math.radians(edge * 2.4))))
        reach = 1 - smoothstep(84, 170, edge + 18 * math.sin(math.radians(q * 13)))
        much = smoothstep(-.02, .12, wave) * smoothstep(.10, .40, reach) * smoothstep(8, 24, q + edge * .10)
        base = sea.blend(cream, pale, smoothstep(60, 150, edge))
        # A dark spot at the heart of the coil.
        base = sea.blend(base, wine, smoothstep(330, 470, q) * .8)
        return sea.blend(base, sea.blend(rust, wine, smoothstep(.55, 1.0, wave) * .7 + .2 * smoothstep(200, 420, q)), much)
    grid = []
    for i in range(rows + 1):
        q = whole * (i / rows) ** .92
        flare = 1 + .13 * math.exp(-q / 9.0)
        grow = 1 + .012 * math.sin(math.radians(q * 24))
        c, out, along, h, w = coil(q)
        ring = []
        for j in range(segs):
            side = 360 * j / segs - 180
            a = math.radians(side)
            p = c + out * math.cos(a) * h * flare * grow + Vector((math.sin(a) * w * flare * grow, 0, 0))
            ring.append(paint.vert(bm, p, color(q, side)))
        grid.append(ring)
    for a, b in zip(grid, grid[1:]):
        for j in range(segs):
            m = (j + 1) % segs
            bm.faces.new((a[j], a[m], b[m], b[j]))
    bm.faces.new(grid[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    pen.add(bm, paint)
    # Pearl inside the mouth.
    c, out, along, h, w = coil(0)
    turn = vm.Matrix(((1, 0, 0, 0), (0, out.y, along.y, 0), (0, out.z, along.z, 0), (0, 0, 0, 1)))
    face = tr(*c) @ turn  # +Z out of the mouth, +Y to the outer edge
    # turn has to stay a rotation: x is flipped when it is not.
    if turn.determinant() < 0:
        face = face @ scl(-1, 1, 1)
    pen.add(vm.moved(vm.lathe([(.98, -.004), (.90, -.030), (.62, -.075), (.0, -.10)], 24, cap0=False), rot(x=90) @ scl(w * 1.1, 1, -h * 1.1)), "E9C7B4", face)
    lip = lambda f, z: [face @ Vector((math.sin(a) * w * f, math.cos(a) * h * f, z)) for a in (math.tau * i / 28 for i in range(28))]
    side = tuple(along)
    pen.add(k.sweep(lip(1.135, -.006), side, k.ring_pts(.017, .014, 7), close=True), BRASS)
    pen.add(k.sweep(lip(1.145, -.040), side, k.ring_pts(.011, .010, 6), close=True), "team", ao=False)
    # A brass strap round the coil at each old wall, and a lit window behind it.
    for i, q in enumerate((66, 116, 164, 210)):
        pts = [on_shell(q, a, .002)[0] for a in range(-128, 129, 16)]
        pen.add(k.sweep(pts, tuple(coil(q)[2]), [(-.013, -.004), (.013, -.004), (.013, .007), (-.013, .007)]), "team" if i == 1 else BRASS, ao=i != 1)
    for i, q in enumerate((40, 91, 140, 187, 232, 276)):
        r = .046 * math.exp(-WIND * math.radians(q)) * 1.18
        for sd in (68, -68):
            p, n = on_shell(q, sd, .004)
            m = k.place(p, n)
            pen.add(vm.moved(vm.torus(r, r * .30, 14, 6), rot(x=90)), DARK_BRASS if i % 2 else BRASS, m)
            pen.add(night.dome(r * .92, .30, 12, 2), LIT, m, ao=False)
    # The heart of the coil: a small brass boss on each flank.
    for sd in (1, -1):
        p = MID + Vector((SIZE * math.exp(-WIND * math.radians(360)) * .505 * sd * .96, 0, 0))
        pen.add(vm.moved(vm.lathe([(.0, .022), (.018, .020), (.034, .010), (.040, -.012)], 14), rot(z=-90 * sd)), BRASS, tr(*p))


def neck(s):
    """The soft ribbed neck between her belt and the shell."""
    b = s.b
    c, out, along, h, w = coil(0)
    rest = Vector((0, 1.0, 0))  # _shell stands at (0, 1.0, 0)
    end = rest + c - along * .07
    pts = sea.smooth([Vector((0, 1.055, 0)), Vector((0, .955, .004)), Vector((0, .865, .050)), rest + c + along * .055, end], 5)
    n = len(pts) - 1
    secs = []
    for i in range(n + 1):
        t = i / n
        puff = .014 * abs(math.sin(math.pi * t * 7))
        rx, rz = lerp(.176, w * .92, t) + puff, lerp(.138, h * .92, t) + puff
        secs.append(k.ring_pts(rx, rz, 20))
    torso, sh = b.bone("torso"), b.bone("_shell")

    def rule(co):
        t = smoothstep(1.02, .78, co[1])
        return {torso: 1 - t, sh: t} if 0 < t < 1 else {sh if t >= 1 else torso: 1.0}
    leather = lambda co: sea.blend(sea.rgb("8C4A3A"), sea.rgb("D98F6A"), .5 + .5 * math.sin(co[1] * 70 + co[2] * 22))
    b.add(k.sweep(pts, (1, 0, 0), secs), "rgb:FFFFFF+ink", rule, color=leather)
    # The hood that shuts the mouth: a leathery plate standing open behind her.
    hood = s.on("_hatch")
    grid = []
    for i in range(13):
        u = i / 6 - 1
        col = []
        for j in range(8):
            t = j / 7
            wide = .185 * math.sqrt(max(1 - (t * .98) ** 2.6, 0)) * (1 - .15 * (1 - t))
            col.append(Vector((u * wide, .245 * t - .02 * u * u, -.030 - .085 * t - .045 * math.sin(t * math.pi) + .060 * u * u)))
        grid.append(col)
    out_, lin = k.shell(grid, .020)
    spots = lambda co: sea.blend(sea.rgb("A5482A"), sea.rgb("F0C79A"), smoothstep(.35, .85, .5 + .5 * math.sin(co[0] * 58) * math.sin(co[1] * 52 + 1)))
    hood.add(out_, spots)
    hood.add(lin, "F0C79A")
    hood.add(vm.tube([g[-1] + Vector((0, .002, .010)) for g in grid], .011, 6), BRASS)
    hood.add(vm.tube([Vector((g[3].x * .94, g[3].y, g[3].z - .008)) for g in grid], .0085, 5), "team", ao=False)
    hood.add(vm.moved(vm.cylinder(.016, .016, .24, 10), rot(z=90) @ tr(0, -.12, 0)), BRASS)


def feelers(s):
    for i in range(6):
        up, low = s.on("_feelers[%d]" % i), s.on("_feelers_low[%d]" % i, like="_feelers[%d]" % i)
        both = vm.split(s.b.bone("_feelers[%d]" % i), s.b.bone("_feelers_low[%d]" % i), -.17, .10)
        pen = s.on("_feelers[%d]" % i, weights=both)
        long = (1.0, 1.08, .92)[min(i, 5 - i)]
        pts = [(0, .012, -.030), (0, -.020, .028), (0, -.095, .066), (0, -.17, .075), (0, -.255 * long, .068), (.006, -.325 * long, .092), (.010, -.345 * long, .135), (.006, -.318 * long, .152)]
        bm, paint, line, radii = sea.tentacle(pts, .030, .0085, ("A83C1E", "E2703A", "FFC98A"), 6, 2)
        pen.add(bm, paint)
        cups = sea.suckers(line, radii, (0, .1, 1), .22, .82, 2, .50, 5)
        if cups:
            pen.add(cups, "FFE2B8n")
        pen.add(vm.ellipsoid(.0145, .0145, .0145, 8, 6), "FFE9B8g", tr(*line[-1]), ao=False)


def lamps(s):
    for i, sd in enumerate((1, -1)):
        pen = s.on("_lamps[%d]" % i)
        can = [(.0, -.062), (.022, -.060), (.030, -.044), (.032, .010), (.044, .040), (.047, .054), (.040, .056), (.036, .040), (.0, .036)]
        pen.add(vm.moved(vm.lathe(can, 14), rot(x=90)), BRASS)
        pen.add(night.dome(.037, .35, 14, 3), LIT, tr(0, 0, .040), ao=False)
        for a in (45, 135):
            pen.add(vm.moved(k.bar(.088, .006, .006), rot(z=a)), DARK_BRASS, tr(0, 0, .058))
        pen.add(vm.tube([(0, -.02, -.010), (-.012 * sd, -.052, -.018), (-.040 * sd, -.068, -.030)], .010, 6), DARK_BRASS)


def suit(s):
    """Rivets, portholes and team light on the brass."""
    t = s.on("torso")
    chest = k.Skin([(.548, .150, .140), (.520, .200, .165), (.480, .243, .188), (.425, .262, .203), (.365, .256, .196), (.335, .250, .190)], 2.5)
    heads = []
    for i in range(22):
        p, n = chest.around(360 * i / 22 + 8, .372, .004)
        heads.append(k.place(p, n))
    t.add(vm.merge(*[vm.moved(vm.ellipsoid(.0105, .0105, .007, 6, 4), m) for m in heads]), "F0C070m")
    s.band("torso", (0, .305, 0), .247, (1, .765), thick=.013)
    # A porthole on the belly, over the bellows.
    m = tr(0, .195, .180) @ rot(x=4)
    t.add(vm.moved(vm.lathe([(.050, -.020), (.066, -.010), (.066, .010), (.054, .018), (.046, .010)], 20, cap1=False), rot(x=90)), BRASS, m)
    t.add(night.dome(.048, .22, 16, 2), LIT, m @ tr(0, 0, .006), ao=False)
    t.add(vm.merge(*[vm.moved(vm.ellipsoid(.008, .008, .006, 6, 4), rot(z=60 * i) @ tr(0, .058, .014)) for i in range(6)]), "F0C070m", m)
    # One big ribbed air bottle in place of the two tanks' hoses, a team light on it.
    s.light("torso", (0, .345, -.300), .16)
    # A crest of coral and barnacles grown over one shoulder and the crown.
    h = s.on("head")
    bm, paint = sea.coral((.085, .215, -.075), (.35, 1, -.25), .125, ("8E3A28", "E2744A", "FFD0A0"), 5, 3, .016)
    wild.bare(h, bm, paint)
    for x, y, z, r, a in ((-.105, .185, -.085, .024, 24), (-.070, .222, -.070, .018, 14), (-.130, .150, -.095, .017, 38), (.118, .185, -.03, .016, -30)):
        bm, paint = sea.barnacle(r, 1.0, 8)
        wild.bare(h, bm, paint, k.place((x, y, z), (x, y - .055, z)) @ rot(x=90))
    bm, paint = sea.starfish(.050, ("FFD98A", "E8743C"))
    p, n = chest.around(-34, .43, .008)
    t.add(bm, paint, k.place(p, n) @ rot(z=20))


def fishbone(ln):
    """A little fish's bones along +X, lying flat."""
    parts = [vm.tube([(-ln * .42, 0, 0), (0, .004, 0), (ln * .30, 0, 0)], ln * .030, 4)]
    for i in range(5):
        x, w = ln * (-.26 + .115 * i), ln * (.10 + .05 * math.sin(math.pi * (i + 1) / 6) * 2.2)
        parts.append(vm.tube([(x - ln * .06, 0, w), (x + ln * .01, .003, 0), (x - ln * .06, 0, -w)], ln * .020, 3))
    parts.append(vm.moved(vm.ellipsoid(ln * .15, ln * .075, ln * .115, 8, 6), tr(ln * .40, 0, 0)))
    for z in (-1, 1):
        parts.append(vm.tube([(-ln * .40, 0, 0), (-ln * .56, 0, z * ln * .17)], ln * .032, 4, [ln * .024, ln * .040]))
    return vm.merge(*parts)


def drift(s):
    pen, rnd = s.on("_rocks"), random.Random(5)
    for i in range(7):
        a, d = math.tau * i / 7 + rnd.uniform(-.2, .2), rnd.uniform(.44, .68)
        ln = rnd.uniform(.105, .150)
        pen.add(fishbone(ln), "FFF3DAbn", tr(math.sin(a) * d, rnd.uniform(-.01, .03), math.cos(a) * d) @ rot(y=math.degrees(a)) @ rot(x=rnd.uniform(20, 70), z=rnd.uniform(-20, 20)))
    for i in range(13):
        a, d, r = rnd.uniform(0, math.tau), rnd.uniform(.40, .74), rnd.uniform(.010, .020)
        pen.add(vm.ellipsoid(r, r, r, 7, 5), "FFF1E0bn", tr(math.sin(a) * d, rnd.uniform(-.03, .03), math.cos(a) * d))


def build(b):
    s = Skin(b, __file__)
    hoses = [i for i in list(range(54, 62)) + list(range(63, 71)) if i % 2]
    change = night.repaint(s, {"1B1C21": "4A2A1C", "6A6E77": DARK_BRASS, "E9DFC8": "FFF3DA", "B3261E": RUST, "4A3A2A": "7A3A22", "363941": "B4522A", "50545E": BRASS,
                               "2E3038": "7A3A22", "3A3D46": "5A2818"},
                           {"hull": BRASS, "paint2": TEAL, "rgb:A67F4B": "E9B25Am", "rgb:8D959D": "E9B25Am"})
    s.body(drop=["tail", "cable", "rocks", 4, 5, 6, 7, 13, 26, 28, 31, 34, 35, 38, 39, 43, 44, 48, 49, 51, 52, 71, 72, 80, 81, 94, 106] + hoses, change=change)
    neck(s)
    shell(s)
    suit(s)
    feelers(s)
    lamps(s)
    drift(s)
    court.slim(b, .80, 220, skip=("team", "var"))
