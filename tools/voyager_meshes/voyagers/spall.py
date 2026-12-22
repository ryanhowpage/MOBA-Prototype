"""Spall, Marksman (Kestrel nebula miners): the crystal-round miner.

Made by Opus 5.6 (Dec 2026): a lanky man in a stone-ochre pressure suit with a
lilac canvas yoke, sealed into a round porthole helmet under a chipped yellow
hard hat. The porthole is fogged violet from the inside, with one arc wiped
clean; nebula crystal has started to grow through the hat and his left shoulder.
He wears his ammunition: crystal rounds in brass cases across the chest. Belt
gear: paid contracts on a ring, an ore sack, a rock hammer and a dust rag. The
rifle is half mining drill: a pale receiver with a clip of raw crystals on top,
a stock on a recoil buffer, a drill's side handle, a long steel barrel and a
three-jawed chuck that grips the round at the muzzle.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT, SUIT_S = "hull+ink", "hull"
DARK, DARK_S = "trim+ink", "trim"
LILAC, LILAC_S = "paint2+ink", "paint2"
PAINT, PAINT_I = "rgb:FFFFFF", "rgb:FFFFFF+ink"  # colored per vertex
STEEL = "rgb:A9A6AC+metal"
YELLOW, YELLOW_D, BLACK, BONE = "DDA52B", "8F661A", "1B1720", "DCD4C2"
BRASS, CREAM, LEATHER = "B98A3C", "EADFC6", "5B3F2C"
DEEP, PALE = "5A3BB0", "E2CEFF"  # raw nebula crystal, root to tip

BODY = k.Skin([(.716, .082, .080), (.684, .142, .100), (.625, .186, .118), (.530, .186, .126), (.410, .164, .120), (.300, .144, .108),
               (.190, .146, .108), (.080, .162, .118), (-.030, .164, .120)], 2.5)
YOKE = k.Skin([(.712, .100, .094), (.688, .154, .112), (.630, .200, .132), (.530, .201, .141), (.440, .184, .137), (.385, .176, .133)], 2.6)


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def stone(length):
    """Crystal paint: deep violet at the root, pale at the tip (along +Z)."""
    return k.fade(DEEP, PALE, length * .05, length * .95)


def frame(o, z, up):
    """A placement at o whose +Z is z and whose +Y is as near `up` as it can be."""
    z = Vector(z).normalized()
    y = Vector(up) - z * Vector(up).dot(z)
    y.normalize()
    x = y.cross(z)
    return tr(*o) @ vm.Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))


def along(o, y):
    """A placement at o whose +Y runs along y (for lathes and cylinders)."""
    return tr(*o) @ Vector(y).to_track_quat('Y', 'X').to_matrix().to_4x4()


def stripes(skin, y0, y1, n, skew, lift, thick=.010, a0=0.0, a1=360.0):
    """Hazard stripes round a Skin: slanted cells, yellow and black in turn.
    Returns (yellow, black)."""
    out = [bmesh.new(), bmesh.new()]
    w = (a1 - a0) / n
    for i in range(n):
        bm = out[i % 2]
        a = a0 + w * i
        quad = [(a, y0), (a + w, y0), (a + w + skew, y1), (a + skew, y1)]
        top = [bm.verts.new(skin.around(q, y, lift)[0]) for q, y in quad]
        low = [bm.verts.new(skin.around(q, y, lift - thick)[0]) for q, y in quad]
        for f in [top, list(reversed(low))] + [[top[j], low[j], low[(j + 1) % 4], top[(j + 1) % 4]] for j in range(4)]:
            bm.faces.new(f)
    for bm in out:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return out


def cluster(add, place, spikes, **kw):
    """Crystals growing out of one spot: (yaw, lean, length, radius) each."""
    for yaw, lean, length, r in spikes:
        add(k.crystal(length, r, 5, w=.12), PAINT, local=place @ rot(z=yaw) @ rot(x=lean) @ tr(0, 0, -length * .12), color=stone(length), flat=True, ao=False, **kw)


# ------------------------------------------------------------------ head

HAT_C = Vector((0, .018, -.006))


def hat(yaw, up):
    """A point on the hard hat: `up` 0 at its rim, 1 at the crown."""
    a = math.radians(yaw)
    p = math.radians(lerp(9, 90, up))
    q = Vector((.182 * math.sin(a) * math.cos(p), .176 * math.sin(p), .186 * math.cos(a) * math.cos(p)))
    q.z, q.y = q.z, q.y + q.z * lerp(.24, .10, up)  # tipped back: high in front, low behind
    return HAT_C + q


def head(b, torso):
    h = b.bone("head")
    add = lambda bm, role, local=None, bone=h, **kw: b.add(bm, role, bone, at="head", local=local, **kw)
    # The sealed bowl, and the bellows into the neck ring.
    add(vm.loft([(-.158, .100, .096, 2, 0, -.004), (-.140, .128, .118, 2, 0, -.010), (-.095, .155, .138, 2, 0, -.018), (-.035, .168, .148, 2, 0, -.020), (.040, .168, .148, 2, 0, -.020),
                 (.090, .150, .140, 2, 0, -.014)], 24, cap0=0, cap1=0), SUIT)
    for i, r in enumerate((.108, .112)):
        add(vm.torus(r, .015, 16, 4), DARK_S, tr(0, -.158 - .020 * i, 0))

    # Porthole: a bolted steel ring round fogged glass.
    R = .112
    face = tr(0, -.034, .112) @ rot(x=-2)
    ring = face @ rot(x=90)
    add(vm.lathe([(R + .020, -.012), (R + .024, .010), (R + .021, .032), (R + .010, .040), (R - .002, .038), (R - .006, .024)], 24, False, False), STEEL, ring)
    add(vm.lathe([(R + .030, -.030), (R + .032, .010), (R + .022, .014)], 24, False, False), DARK, ring)
    for i in range(8):
        a = math.radians(45 * i + 22.5)
        add(vm.cylinder(.0090, .0078, .012, 6), PAINT, face @ tr((R + .0095) * math.sin(a), (R + .0095) * math.cos(a), .036) @ rot(x=90), color=flat(BRASS))

    def glass(x, y, lift=0.0):
        return Vector((x, y, .024 + .044 * (1 - (x * x + y * y) / (R * R)) + lift))
    n = 24
    bm = bmesh.new()
    rings = [[bm.verts.new(glass(R * r * math.sin(2 * math.pi * i / n), R * r * math.cos(2 * math.pi * i / n))) for i in range(n)] for r in (1, .84, .62, .34)]
    mid = bm.verts.new(glass(0, 0))
    for p, q in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((p[i], p[j], q[j], q[i]))
    for i in range(n):
        bm.faces.new((rings[-1][i], rings[-1][(i + 1) % n], mid))
    bm.normal_update()
    if list(bm.faces)[0].normal.z < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)

    def fog(p):
        # Dust on the inside: thickest banked at the bottom and round the rim.
        x, y = p[:, 0] / R, p[:, 1] / R
        t = .75 * k.step(.7, -.8, y + .16 * np.sin(x * 4.5 + 1.0)) + .35 * k.step(.6, 1.0, np.hypot(x, y))
        return k.mix(np.tile(k.srgb("7650C6"), (len(p), 1)), k.srgb("CDB0F8"), np.clip(t, 0, 1))
    add(bm, PAINT, face, color=k.paint(fog), ao=False)

    def stroke(y0, y1, x0, x1, n, lift, bow=.012, tilt=.10):
        """A smear across the glass: rounded where it stops, cut where it
        meets the ring."""
        rows = []
        for i in range(n + 1):
            x = lerp(x0, x1, i / n) * R
            t = min(1.0, max(.04, min(i, n - i) / n * 9)) ** .5
            m, w = (y0 + y1) / 2 + tilt * x + bow * (1 - (x / R) ** 2), (y1 - y0) / 2 * t
            lim = math.sqrt(max(R * R * .985 - x * x, 0))
            rows.append([glass(x, max(-lim, min(lim, y)), lift) for y in (m - w, m, m + w)])
        return k.shell(rows, .002)[0]
    # One pass of his glove wiped the fog off at eye level, fingers trailing.
    clear = k.fade("2E1F63", "171030", -.02, .05, 1)
    for y0, y1, x0, x1, n in ((-.004, .040, -.97, .97, 14), (-.018, -.008, -.80, .55, 8), (-.031, -.023, -.42, .74, 7)):
        add(stroke(y0, y1, x0, x1, n, .0035), PAINT, face, color=clear, ao=False)
    for x0, x1, y in ((.30, .56, .030), (.62, .72, .028)):
        add(stroke(y - .006, y + .006, x0, x1, 4, .0065), PAINT, face, color=flat("F6F0FF"), ao=False)

    # The hard hat: a chipped yellow dome, three ribs, a rolled brim.
    n = 24
    rows = [[hat(360 * i / n, j / 6) if j < 6 else hat(0, 1) for j in range(7)] for i in range(n + 1)]
    add(k.shell(rows, .010)[0], PAINT_I, color=flat(YELLOW))
    for x in (-.060, 0, .060):  # ribs, front to back
        top = math.degrees(math.acos(min(1.0, abs(x) / .182 + .02)))
        pts = []
        for i in range(13):
            t = lerp(-1, 1, i / 12)
            p = lerp(14, min(top, 89.9), 1 - abs(t) ** 1.3)
            yaw = math.degrees(math.asin(max(-1, min(1, x / (.182 * math.cos(math.radians(p)))))))
            q = hat(yaw if t < 0 else 180 - yaw, (p - 9) / 81)
            pts.append(q + (q - HAT_C).normalized() * .004)
        add(k.sweep(pts, (1, 0, 0), [(-.0120, -.012), (.0120, -.012), (.0080, .0080), (-.0080, .0080)]), PAINT, color=flat("F2C552" if x == 0 else "E8B440"))
    brim = []
    for i in range(26):
        a = 360 * i / 26
        f = max(0.0, math.cos(math.radians(a))) ** 2
        p = hat(a, 0)
        d = Vector((math.sin(math.radians(a)), 0, math.cos(math.radians(a))))
        brim.append(p + d * (.010 + .018 * f) + Vector((0, -.004 - .006 * f, 0)))
    add(k.sweep(brim, (0, 1, 0), k.ring_pts(.0085, .024, 6), close=True), PAINT_I, color=flat(YELLOW))
    # A black band round the hat holds the lamp.
    band = [hat(360 * i / 28, .13) + (hat(360 * i / 28, .13) - HAT_C).normalized() * .004 for i in range(24)]
    add(k.sweep(band, (0, 1, 0), [(-.013, -.008), (.013, -.008), (.010, .006), (-.010, .006)], close=True), PAINT, color=flat(BLACK))
    p = hat(0, .34)
    lamp = frame(p + Vector((0, .004, .012)), (0, .10, 1), (0, 1, 0))
    add(k.block(.074, .064, .040, .008), DARK, lamp @ tr(0, 0, -.012), flat=True)
    add(vm.lathe([(.034, 0), (.044, .020), (.046, .034), (.040, .040), (.034, .030)], 16, True, False), STEEL, lamp @ rot(x=90) @ tr(0, .002, 0))
    add(vm.ellipsoid(.035, .035, .014, 14, 6), "core", lamp @ tr(0, 0, .032), ao=False)
    for a in (-1, 1):
        add(k.bar(.006, .084, .006), STEEL, lamp @ tr(.013 * a, 0, .049))

    # Breathers: a filter can on each cheek, its hose down to the scrubber.
    for s in (-1, 1):
        at = Vector((.112 * s, -.108, .092))
        d = Vector((.80 * s, -.42, .62))
        c = along(at, d)
        add(vm.cylinder(.040, .044, .030, 12), DARK, c @ tr(0, -.010, 0))
        add(vm.cylinder(.0455, .0455, .020, 12), PAINT, c @ tr(0, .018, 0), color=flat(YELLOW))
        add(vm.cylinder(.038, .034, .012, 12), DARK_S, c @ tr(0, .036, 0))
        for i in range(3):
            add(k.bar(.052 - .014 * abs(i - 1), .005, .007), STEEL, c @ tr(0, .049, -.014 + .014 * i))
        way = [at + Vector((.020 * s, -.004, -.012)), Vector((.176 * s, -.128, .040)), Vector((.188 * s, -.150, -.045)), Vector((.150 * s, -.185, -.125)), Vector((.085 * s, -.225, -.185))]
        pts, sec = [], []
        for i in range(21):
            u = i / 20 * (len(way) - 1)
            j = min(int(u), len(way) - 2)
            f = u - j
            g = [way[max(j - 1, 0)], way[j], way[j + 1], way[min(j + 2, len(way) - 1)]]
            pts.append(.5 * ((2 * g[1]) + (g[2] - g[0]) * f + (2 * g[0] - 5 * g[1] + 4 * g[2] - g[3]) * f * f + (3 * g[1] - g[0] - 3 * g[2] + g[3]) * f ** 3))
            sec.append(k.ring_pts(*[.0165 if i % 2 else .0125] * 2, 5))
        rule = lambda co: {h: 1 - smoothstep(.06, -.18, co[2]), torso: smoothstep(.06, -.18, co[2])}
        add(k.sweep(pts, (0, 1, .2), sec), DARK_S, bone=rule)

    # Nebula crystal growing out through the hat, back left.
    p = hat(128, .52)
    d = (p - HAT_C).normalized()
    c = frame(p, d + Vector((.15, .25, 0)), (0, 1, 0))
    cluster(add, c, ((0, 4, .205, .032), (70, 34, .130, .025), (175, 30, .150, .026), (-95, 40, .105, .022)))
    for i in range(5):
        a = 72 * i + 20
        add(k.shard([(.018, 0, -.012), (.052, .012, -.016), (.046, -.016, -.016), (.030, .004, .008)], 0), PAINT, c @ rot(z=a), color=flat(YELLOW_D), flat=True)


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .12, .16)
    add = lambda bm, role, w=torso, local=None, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    add(BODY.mesh(20, cap0=0), SUIT, waist)
    add(vm.loft([(.06, .168, .122, 2.5), (-.04, .168, .124, 2.5), (-.095, .138, .104, 2.5)], 22, cap0=None, cap1=.5), SUIT, hips)
    # Bellows at the waist.
    for i in range(4):
        y = .230 + .028 * i
        rx, rz = BODY.section(y)
        add(k.sweep([BODY.around(a, y, .003)[0] for a in range(0, 360, 24)], (0, 1, 0), k.ring_pts(.0125, .0110, 4), close=True), DARK_S, waist)
    # Canvas yoke with a striped hem.
    add(YOKE.mesh(22, cap0=0), LILAC, waist)
    y, d = stripes(YOKE, .376, .418, 24, 8, .009)
    add(y, PAINT, waist, color=flat(YELLOW))
    add(d, PAINT, waist, color=flat(BLACK))
    for yy in (.372, .422):
        add(k.sweep([YOKE.around(a, yy, .004)[0] for a in range(0, 360, 15)], (0, 1, 0), k.ring_pts(.0050, .0070, 4), close=True), DARK_S, waist)
    # Neck ring and its latches.
    add(vm.lathe([(.122, .672), (.132, .684), (.132, .712), (.120, .722), (.104, .722)], 24, False, False), STEEL)
    for a in (40, -40, 140, -140):
        q = math.radians(a)
        add(k.block(.034, .042, .018, .004), DARK_S, torso, tr(.134 * math.sin(q), .698, .134 * math.cos(q)) @ rot(y=a), flat=True)

    # Belt: dark webbing over the team light, a steel buckle.
    add(vm.band(.166, .208, .160, .122, 2.5, .022, 22), DARK, waist)
    add(vm.band(.128, .165, .168, .128, 2.5, .024, 22), "team", waist, ao=False)
    add(k.block(.078, .060, .020, .006), STEEL, waist, tr(0, .180, .124), flat=True)
    add(k.block(.040, .026, .012, .003), PAINT, waist, tr(0, .180, .135), flat=True, color=flat(YELLOW))
    for a, w in ((34, .062), (-36, .066), (-74, .070)):
        p, n = BODY.around(a, .092, .024)
        f = k.place(p, n)
        add(k.block(w, .092, .046, .008), DARK, torso, f, flat=True)
        add(k.block(w + .006, .036, .052, .006), LILAC_S, torso, f @ tr(0, .030, 0), flat=True)
        add(k.bar(.016, .018, .010), STEEL, torso, f @ tr(0, .014, .026))

    # Bandolier: right shoulder to left hip, front and back, with the rounds
    # he cuts himself: brass cases, crystal tips.
    path = [(-.118, .668), (-.070, .590), (-.018, .505), (.036, .420), (.088, .335), (.128, .262)]
    pts, nrm = [], []
    for x, yy in path:
        q, m = (YOKE if yy > .39 else BODY).on(x, yy, .016 if yy > .39 else .026)
        pts.append(q); nrm.append(m)
    add(vm.ribbon(pts, nrm, .058, .012), PAINT, waist, color=flat(LEATHER))
    back = [(-.120, .670), (-.080, .600), (-.02, .505), (.05, .400), (.128, .262)]
    pts2, nrm2 = [], []
    for x, yy in back:
        q, m = (YOKE if yy > .39 else BODY).on(x, yy, .016 if yy > .39 else .026, back=True)
        pts2.append(q); nrm2.append(m)
    add(vm.ribbon(pts2, nrm2, .050, .012), PAINT, waist, color=flat(LEATHER))
    side = [BODY.around(a, .262 - .02 * math.sin(math.radians(a - 60) * 2.2), .024) for a in (58, 78, 98, 118)]
    add(vm.ribbon([p for p, _ in side], [m for _, m in side], .054, .012), PAINT, waist, color=flat(LEATHER))
    for i in range(7):
        u = .35 + i * .70
        j = min(int(u), 4)
        p, m = pts[j].lerp(pts[j + 1], u - j), nrm[j].lerp(nrm[j + 1], u - j).normalized()
        t = (pts[j + 1] - pts[j]).normalized()
        up = m.cross(t).normalized()
        if up.y < 0:
            up = -up
        c = along(p + m * .011 - up * .046, up)
        add(vm.cylinder(.0135, .0135, .062, 7), PAINT, waist, c, color=flat(BRASS))
        add(vm.cylinder(.0128, .0020, .036, 6), PAINT, waist, c @ tr(0, .060, 0), color=k.fade("8A62E0", PALE, .0, .034, 1), ao=False, flat=True)
    # Dust gauge on the left breast, well into the violet.
    p, n = YOKE.on(.108, .572, .010)
    f = k.place(p, n)
    add(vm.lathe([(.040, 0), (.041, .012), (.035, .018)], 16), STEEL, torso, f @ rot(x=90))
    add(vm.cylinder(.033, .033, .004, 14), PAINT, torso, f @ rot(x=90) @ tr(0, .015, 0), color=flat(CREAM), ao=False)
    arc = [[Vector((r * math.sin(math.radians(a)), r * math.cos(math.radians(a)), .0205)) for r in (.019, .029)] for a in (20, 45, 70, 95, 120)]
    add(k.shell(arc, .002)[0], PAINT, torso, f, color=flat("7A4FD6"), ao=False)
    add(k.bar(.004, .026, .004), PAINT, torso, f @ rot(z=-88) @ tr(0, .010, .022), color=flat(BLACK), ao=False)

    # Pack: a yellow air tank and the dust scrubber beside it, crusted over.
    add(k.block(.250, .330, .040, .010), DARK, torso, tr(0, .420, -.156), flat=True)
    tank = tr(-.062, .210, -.236)
    add(vm.lathe([(.040, -.020), (.066, -.004), (.074, .026), (.074, .330), (.066, .362), (.040, .384), (.020, .390)], 15), PAINT_I, torso, tank, color=flat(YELLOW))
    can = k.Skin([(.40, .074, .074), (-.02, .074, .074)], 2.0)
    y, d = stripes(can, .235, .290, 14, 13, .005)
    add(vm.merge(y, d), PAINT, torso, tank, color=flat(BLACK))
    y, d = stripes(can, .235, .290, 14, 13, .0075)
    add(y, PAINT, torso, tank, color=flat("F0BF4A"))
    for yy in (.060, .190):
        add(vm.band(yy, yy + .022, .079, .079, 2, .010, 14), DARK_S, torso, tank)
    add(vm.cylinder(.020, .020, .036, 10), STEEL, torso, tank @ tr(0, .384, 0))
    add(vm.torus(.026, .006, 12, 5), PAINT, torso, tank @ tr(0, .420, 0), color=flat("C24632"))
    scr = tr(.082, .240, -.222)
    add(vm.cylinder(.056, .056, .270, 12), DARK, torso, scr)
    for i in range(5):
        add(vm.torus(.056, .0080, 14, 3), LILAC_S, torso, scr @ tr(0, .045 + .042 * i, 0))
    add(vm.lathe([(.050, .268), (.056, .285), (.044, .306), (.030, .306), (.026, .286)], 14, True, False), STEEL, torso, scr)
    add(vm.tube([(.082, .262, -.268), (.030, .215, -.300), (-.040, .200, -.290)], .011, 6), DARK_S, torso)
    cluster(lambda bm, role, **kw: add(bm, role, torso, **kw), scr @ tr(.026, .200, -.046) @ rot(x=-8, y=150), ((0, 12, .120, .022), (110, 38, .085, .018), (-120, 34, .092, .018)))
    # Team light: a bar down the pack's middle and one across its top.
    add(k.block(.016, .250, .026, .004), "team", torso, tr(.018, .400, -.186), ao=False, flat=True)
    add(k.block(.150, .016, .034, .004), "team", torso, tr(.030, .592, -.166), ao=False, flat=True)
    for s in (-1, 1):
        pts, nrm = [], []
        for x, yy in ((.158, .440), (.150, .530), (.140, .610), (.134, .650)):
            q, m = YOKE.on(s * x, yy, .009)
            pts.append(q); nrm.append(m)
        for yy, z, m in ((.694, .050, (0, 1, .5)), (.704, -.010, (0, 1, 0)), (.680, -.085, (0, 1, -.6)), (.620, -.140, (0, .3, -1))):
            pts.append(Vector((.134 * s, yy, z))); nrm.append(Vector(m))
        add(vm.ribbon(pts, nrm, .036, .012), DARK_S, waist)


def belt_gear(b, torso):
    # Rock hammer through a loop on his right hip.
    f = tr(-.196, .060, -.020) @ rot(z=-5) @ rot(x=6)
    add = lambda bm, role, local=None, bone=torso, at="torso", **kw: b.add(bm, role, bone, at=at, local=local, **kw)
    add(vm.cylinder(.0125, .0150, .260, 8, .003), PAINT, f @ tr(0, -.200, 0), color=flat("9A6B3C"))
    add(vm.cylinder(.0175, .0165, .085, 8, .003), DARK_S, f @ tr(0, -.205, 0))
    add(k.block(.034, .040, .058, .006), STEEL, f @ tr(0, .066, .022), flat=True)
    add(k.shard([(.015, .084, -.005), (-.015, .084, -.005), (.015, .048, -.005), (-.015, .048, -.005), (.004, .052, -.100), (-.004, .052, -.100), (0, .046, -.104)], .003), STEEL, f, flat=True)
    add(vm.torus(.022, .0065, 12, 5), DARK_S, f @ tr(.004, .020, 0))

    # Paid contracts: punched plates on a ring.
    t = b.bone("_tags")
    put = lambda bm, role, local=None, **kw: add(bm, role, local, t, "_tags", **kw)
    put(vm.torus(.020, .0042, 14, 5), STEEL, tr(.012, -.012, .012) @ rot(y=35) @ rot(x=90))
    for i, (a, c, z) in enumerate(((-16, "C9B98E", .000), (-3, CREAM, .008), (11, "BFA4EE", .016), (24, CREAM, .024))):
        g = tr(.012, -.026, .012) @ rot(y=35) @ rot(z=a) @ tr(0, -.052, z - .008)
        put(k.plate([(-.022, -.046), (.022, -.046), (.022, .036), (.012, .048), (-.012, .048), (-.022, .036)], .005, .0012), PAINT, g, flat=True, color=flat(c))
        if i in (1, 3):
            for j in range(3):
                put(k.bar(.028 - .008 * (j == 2), .0045, .002), PAINT, g @ tr(-.004 * (j == 2), .014 - .014 * j, .0032), color=flat(BLACK))
            put(k.bar(.018, .016, .002), PAINT, g @ tr(.004, -.034, .0032) @ rot(z=14), color=flat("7A4FD6"))

    # Ore sack: canvas on a drawstring, crystals sticking out.
    t = b.bone("_sack")
    put2 = lambda bm, role, local=None, **kw: add(bm, role, local, t, "_sack", **kw)
    f = tr(.012, 0, -.028) @ rot(y=20)
    fold = lambda v: Vector((v.x * (1 + .06 * math.sin(math.atan2(v.z, v.x) * 7) * smoothstep(-.12, -.02, v.y)), v.y, v.z * (1 + .06 * math.sin(math.atan2(v.z, v.x) * 7) * smoothstep(-.12, -.02, v.y))))
    put2(vm.deform(vm.loft([(.004, .046, .034, 2.1), (-.018, .034, .026, 2.1), (-.050, .058, .044, 2.2), (-.105, .074, .056, 2.3), (-.150, .066, .050, 2.4)], 14, cap0=None, cap1=.35), fold), PAINT_I, f, color=flat("A08B66"))
    put2(vm.torus(.034, .0065, 14, 5), PAINT, f @ tr(0, -.018, 0) @ vm.scl(1, 1, .80), color=flat(LEATHER))
    put2(k.block(.044, .040, .006, .002), LILAC_S, f @ tr(-.010, -.108, -.054) @ rot(x=4, z=8), flat=True)
    cluster(lambda bm, role, **kw: put2(bm, role, **kw), f @ tr(0, -.012, 0) @ rot(x=-90), ((0, 8, .084, .018), (120, 24, .070, .016)))

    # Dust rag: a square of cloth stuffed in the back of the belt, stained.
    t = b.bone("_rag")

    def cloth(u, v):
        w = lerp(.018, .052, v ** .7)
        return (u * w + .010 * v, -.150 * v - .012 * abs(u) * v, -.014 - .010 * math.sin(u * 4.2) * (.4 + v) - .012 * v)
    out, lining = k.shell([[cloth(lerp(-1, 1, i / 6), j / 5) for j in range(6)] for i in range(7)], .005)
    stain = lambda co: tuple(k.srgb(CREAM) * (1 - (s := smoothstep(.055, .018, math.hypot(co[0] - .012, co[1] + .105)))) + k.srgb("8B5FD8") * s)
    b.add(vm.merge(out, lining), PAINT, t, at="_rag", color=stain)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.50, -.93)
    knee = vm.split(thigh, shin, -.50, .14)
    add = lambda bm, role, w, local=None, **kw: b.add(bm, role, w, at=name, local=local, **kw)
    skin = k.Skin([(.060, .078, .096), (-.080, .086, .102), (-.220, .079, .092), (-.340, .071, .081), (-.430, .068, .076), (-.500, .063, .071), (-.560, .067, .075),
                   (-.640, .073, .080), (-.700, .078, .085), (-.735, .066, .072)], 2.3)
    add(skin.mesh(12, cap0=0), SUIT, knee)
    k.boot(b, name, shin, -1.02, "rgb:453744+ink", toe=STEEL, w=.98, length=1.0, top=.295, segs=12)
    for i in range(2):
        y = -.900 + i * .090
        add(vm.band(y, y + .022, .073, .081, 2.2, .012, 12, cz=.004), DARK_S, shin)
        add(k.block(.030, .032, .014, .003), STEEL, shin, tr(.074 * side, y + .011, .006) @ rot(y=90 * side), flat=True)
    # Lilac thigh panel, stitched down, a pocket outside.
    lo, hi = (-34, 58) if side > 0 else (-58, 34)
    out, _ = skin.sheet(lo, hi, [-.090, -.170, -.260, -.350], .009, .010, 6)
    add(out, LILAC, thigh)
    f = tr(.090 * side, -.215, -.006) @ rot(y=90 * side)
    add(k.block(.098, .125, .030, .008), SUIT, thigh, f, flat=True)
    add(k.block(.104, .038, .036, .006), DARK_S, thigh, f @ tr(0, .048, 0), flat=True)
    # Rubber knee cup with three ribs.
    kb = vm.split(thigh, shin, -.50, .06)
    pad = tr(0, -.505, .052)
    add(vm.ellipsoid(.066, .088, .040, 12, 8), DARK, kb, pad)
    for i in range(3):
        w = .046 - .008 * abs(i - 1)
        add(k.sweep([(-w, .028 * (i - 1), .026), (0, .028 * (i - 1), .044), (w, .028 * (i - 1), .026)], (0, 1, 0), k.chamfered(.012, .012, .003)), PAINT, kb, pad, flat=True, color=flat(YELLOW))
    add(vm.band(-.596, -.576, .074, .082, 2.3, .012, 12), DARK_S, shin)
    # Striped gaiter over the boot top.
    y, d = stripes(skin, -.712, -.660, 14, 13, .010, .012)
    add(y, PAINT, shin, color=flat(YELLOW))
    add(d, PAINT, shin, color=flat(BLACK))


GRIP = {"r": (0, -.115, .12), "l": (0, -.115, .30)}
RAKE = {"r": Vector((0, .985, .174)), "l": Vector((0, 1, 0))}


def bend(a, c, l0, l1, out):
    """The elbow between a and c, off to the side `out`."""
    d = c - a
    r = d.length
    x = (l0 * l0 - l1 * l1 + r * r) / (2 * r)
    h = math.sqrt(max(l0 * l0 - x * x, .0004))
    d.normalize()
    o = Vector(out)
    return a + d * x + (o - d * o.dot(d)).normalized() * h


def arm(b, name, side):
    """Built bent, in the torso's space with the rifle at rest: the script aims
    the whole arm and turns the glove (_hold)."""
    s = "l" if side > 0 else "r"
    bone, fist = b.bone(name), b.bone("_fist_" + s)
    inv = b.mat("torso").inverted()
    S = inv @ b.mat(name).translation
    G = inv @ (b.mat("_gun") @ Vector(GRIP[s]))
    axis = RAKE[s]
    out = (-.80, -.60, -.10) if side < 0 else (.45, -.90, 0)
    l0, l1 = (.285, .262) if side < 0 else (.310, .245)
    W = G.copy()
    for _ in range(6):  # the wrist sits behind the fist, toward the elbow
        E = bend(S, W, l0, l1, out)
        y = E - G
        y = (y - axis * y.dot(axis)).normalized()
        W = G + y * .074 + axis * .004 + y.cross(axis) * (.022 if side < 0 else -.022) * -1
    plane = (E - S).cross(W - E).normalized()
    fd = (W - E).normalized()

    def rule(co):
        t = smoothstep(-.055, .035, (Vector(co) - W).dot(fd))
        return {bone: 1 - t, fist: t}
    add = lambda bm, role, local=None, w=bone, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    # Sleeve: a bent tube with creases on the inside of the elbow.
    pts, sec = [], []
    for i in range(15):
        t = i / 14
        if t < .5:
            p = S.lerp(E, t * 2)
        else:
            p = E.lerp(W, t * 2 - 1)
        q = max(0.0, 1 - abs(t - .5) / .16)
        p = p.lerp((S.lerp(E, .80) + E.lerp(W, .20)) / 2, q * q * .75)
        r = float(np.interp(t, [0, .12, .35, .46, .54, .66, .85, 1], [.060, .064, .057, .055, .055, .057, .048, .038]))
        r += .0035 * (1 if i % 2 else -1) * (t < .9)
        pts.append(p); sec.append(k.ring_pts(r, r, 11))
    add(k.sweep(pts, plane, sec), SUIT)
    # Shoulder cap: lilac canvas over a hard dome, dark rim, a team band.
    up = (Vector((.62 * side, .80, .02)))
    cap = along(S + Vector((.006 * side, -.002, 0)), up)
    add(vm.lathe([(.088, -.020), (.093, .000), (.090, .028), (.074, .056), (.045, .074), (.018, .080)], 18, False, True), LILAC, cap)
    add(vm.torus(.0895, .0085, 18, 4), DARK_S, cap @ tr(0, -.018, 0))
    if side < 0:  # his rank on the job: two yellow chevrons
        n = Vector((-.72, .52, .46)).normalized()
        for i in range(2):
            f = frame(S + Vector((-.006, -.002, 0)) + n * (.093 + .002 * i) + Vector((0, .016 - .026 * i, 0)), n, (0, 1, 0))
            add(k.sweep([(-.026, -.014, -.012), (0, .004, 0), (.026, -.014, -.012)], (0, 0, 1), k.chamfered(.012, .011, .002)), PAINT, f, flat=True, color=flat(YELLOW))
    ua = (E - S).normalized()
    add(vm.cylinder(.0690, .0670, .026, 14), "team", along(S + ua * .125, ua), ao=False)
    # Elbow cup.
    eo = (E - (S + W) / 2).normalized()
    e = along(pts[7] + eo * .043, eo)
    add(vm.lathe([(.050, -.010), (.050, .008), (.036, .024), (.014, .030)], 12, False, True), DARK_S, e)
    # Gauntlet: a flared dark cuff with a striped band.
    cuff = along(W, -fd)
    add(vm.lathe([(.040, -.014), (.043, .012), (.052, .050), (.062, .112), (.064, .124), (.055, .126)], 14, False, False), DARK, cuff)
    # A soft wrist from the cuff to the glove, so a turned wrist never gaps.
    a, c = W - fd * .060, G + y * .034
    n = 9
    add(k.sweep([a.lerp(c, i / (n - 1)) for i in range(n)], axis, [k.ring_pts(*[.0385 if i % 2 else .0350] * 2, 9) for i in range(n)]), DARK_S, w=rule)
    gs = k.Skin([(.130, .0650, .0650), (.112, .0620, .0620), (.050, .0520, .0520)], 2.0)
    y1, d1 = stripes(gs, .070, .106, 12, 15, .005, .010)
    add(y1, PAINT, cuff, color=flat(YELLOW))
    add(d1, PAINT, cuff, color=flat(BLACK))
    # The glove, closed round the grip: thumb up, fingertips on the inside.
    m = frame((0, 0, 0), axis, y)
    put = lambda bm, role, local, **kw: b.add(bm, role, fist, at="_fist_" + s, local=local, **kw)
    put(k.fist(-side, .0195), DARK, m)
    put(k.block(.012, .044, .078, .004), PAINT, m @ tr(.058 * side, .006, -.002), flat=True, color=flat(LEATHER))
    if side > 0:
        # Crystal in his shoulder.
        c = frame(S + up.normalized() * .070 + Vector((.004, 0, -.012)), up + Vector((.1, 0, -.25)), (0, 0, 1))
        cluster(add, c, ((0, 2, .185, .031), (60, 34, .125, .025), (180, 30, .140, .026), (-65, 38, .105, .022)))


# ------------------------------------------------------------------ the rifle
# Its space: +Z to the muzzle, +Y up, the bore at y 0; the stock's pad is at
# his chest (z -.07) and the crystal round at z 1.6.

def rifle(b):
    g, bt, gem = b.bone("_gun"), b.bone("_butt"), b.bone("_crystal")
    add = lambda bm, role, local=None, bone=g, **kw: b.add(bm, role, bone, at="_gun", local=local, **kw)
    prof = rot(y=-90)  # outlines as (forward, up)
    side_on = lambda outline, depth, role, x=0.0, w=.005, **kw: add(k.plate(outline, depth, w), role, prof @ tr(0, 0, x), flat=True, **kw)
    barrel = lambda z: tr(0, 0, z) @ rot(x=90)  # +Y along the bore

    # Stock: a rubber pad on two steel rods with springs round them.
    pad = [(-.070, -.085), (-.044, -.092), (-.040, .052), (-.056, .060), (-.066, .050), (-.060, -.010)]
    side_on(pad, .068, DARK, bone=bt)
    add(k.block(.056, .118, .014, .004), STEEL, tr(0, -.018, -.034), bt, flat=True)
    for y in (-.040, .022):
        add(vm.cylinder(.0095, .0095, .130, 7), STEEL, barrel(-.034) @ tr(0, 0, -y), bt)
        coil = [(.0165 * math.cos(i * math.pi / 3), -.020 + .0036 * i, .0165 * math.sin(i * math.pi / 3)) for i in range(20)]
        add(vm.tube(coil, .0045, 3), PAINT, tr(0, y, 0) @ rot(x=90), bt, color=flat(YELLOW))

    # Receiver: a pale cut shell on a dark frame.
    side_on([(.045, -.058), (.170, -.058), (.200, -.066), (.385, -.066), (.440, -.040), (.440, .044), (.405, .066), (.100, .066), (.045, .048)], .082, PAINT_I, color=flat(BONE))
    side_on([(.060, -.074), (.390, -.074), (.390, -.040), (.060, -.040)], .056, DARK_S)
    for s in (-1, 1):
        x = .0425 * s
        side_on([(.205, -.048), (.375, -.048), (.405, -.028), (.390, -.004), (.205, -.004)], .008, LILAC_S, x, .002)
        add(k.block(.010, .015, .235, .003), "team", tr(x, .030, .240), ao=False, flat=True)
        for i in range(5):  # one notch a contract
            add(k.bar(.004, .024, .0055), PAINT, tr(x * 1.10, -.026, .232 + .024 * i) @ rot(x=-14), color=flat(BLACK))
        add(vm.cylinder(.0125, .0110, .012, 8, .002), STEEL, tr(x, -.020, .082) @ rot(z=-90 * s))
    add(k.bar(.120, .014, .018), STEEL, tr(-.030, .008, .128))
    add(vm.ellipsoid(.013, .013, .013, 8, 5), PAINT, tr(-.092, .008, .128), color=flat(YELLOW))
    # Pistol grip, trigger and guard.
    gr = frame((0, -.115, .12), RAKE["r"], (0, 0, 1))
    add(vm.loft([(-.066, .021, .023, 2.4), (-.050, .0185, .0200, 2.3), (.045, .0185, .0200, 2.3), (.066, .022, .026, 2.4)], 10, cap0=.2, cap1=0), PAINT, gr @ rot(x=90), color=flat("3B3440"))
    add(k.sweep([(0, -.068, .205), (0, -.108, .200), (0, -.118, .176), (0, -.106, .158)], (1, 0, 0), k.chamfered(.014, .007, .002)), STEEL, flat=True)
    add(k.sweep([(0, -.066, .172), (0, -.084, .176), (0, -.098, .168)], (1, 0, 0), k.chamfered(.010, .008, .002)), PAINT, flat=True, color=flat(YELLOW))
    # The drill's side handle: a collar, a ribbed grip, a flared end.
    add(k.block(.060, .024, .058, .005), STEEL, tr(0, -.076, .300), flat=True)
    hs = [(.0245, -.186), (.0250, -.176), (.0190, -.168), (.0190, -.066)]
    add(vm.lathe(hs, 12), PAINT, tr(0, 0, .300), color=flat("3B3440"))
    add(vm.cylinder(.0255, .0255, .010, 12, .002), PAINT, tr(0, -.190, .300), color=flat(YELLOW))

    # The clip on top: raw crystals standing in a steel trough.
    add(k.block(.050, .018, .270, .004), STEEL, tr(0, .072, .245), flat=True)
    for s in (-1, 1):
        add(k.block(.007, .040, .262, .002), DARK_S, tr(.026 * s, .092, .245), flat=True)
    for z in (.110, .380):
        side_on([(z - .008, .066), (z + .008, .066), (z + .008, .146), (z - .008, .138)], .058, DARK)
    for i in range(5):
        ln = (.100, .088, .104, .092, .098)[i]
        add(k.crystal(ln, .0215, 5, w=.12), PAINT, tr(0, .064, .146 + .0495 * i) @ rot(x=-90) @ rot(x=(5, -4, 3, -6, 4)[i]) @ rot(z=17 * i), color=stone(ln), flat=True, ao=False)
    add(vm.tube([(0, .150, .112), (0, .176, .150), (0, .176, .340), (0, .150, .378)], .0060, 5), STEEL)

    # Shroud: a dark core in pale clamps, team light along both sides.
    add(vm.lathe([(.036, 0), (.036, .280), (.036, .560)], 9), DARK, barrel(.420))
    for i in range(5):
        add(vm.lathe([(.034, 0), (.052, .004), (.052, .034), (.034, .038)], 8), PAINT, barrel(.462 + .092 * i) @ rot(y=22.5), flat=True, color=flat(BONE))
    for s in (-1, 1):
        add(k.block(.010, .014, .420, .003), "team", tr(.050 * s, 0, .672), ao=False, flat=True)
        add(k.bar(.010, .010, .430), STEEL, tr(.034 * s, -.036, .672))
    # A stubby scout scope on the shroud.
    for z in (.500, .610):
        add(k.block(.024, .040, .018, .003), STEEL, tr(0, .064, z), flat=True)
    add(vm.lathe([(.022, 0), (.028, .010), (.028, .040), (.021, .056), (.021, .140), (.031, .160), (.031, .184), (.027, .188)], 12), DARK, tr(0, .102, .460) @ rot(x=90))
    add(vm.ellipsoid(.0240, .0240, .009, 10, 4), "tint", tr(0, .102, .648), ao=False)
    add(vm.cylinder(.010, .009, .018, 8, .002), PAINT, tr(0, .126, .555), color=flat(YELLOW))
    # Striped sleeve, long barrel, dust line along its top.
    sl = k.Skin([(.140, .046, .046), (-.010, .046, .046)], 2.0)
    add(vm.cylinder(.046, .046, .120, 14, .004), PAINT_I, barrel(.950), color=flat(YELLOW))
    _, d = stripes(sl, .010, .110, 8, 34, .003, .008)
    add(d, PAINT, barrel(.950), color=flat(BLACK))
    add(vm.lathe([(.034, 0), (.034, .030), (.027, .040), (.025, .330), (.030, .345)], 12), "rgb:A9A6AC+ink", barrel(1.050))
    for z in (1.150, 1.260):
        add(vm.lathe([(.026, 0), (.035, .004), (.035, .020), (.026, .024)], 10), DARK_S, barrel(z), flat=True)
    add(vm.tube([(0, .046, 1.060), (0, .044, 1.100), (0, .042, 1.330), (0, .034, 1.390)], .0085, 6), PAINT, color=flat(BRASS))
    # Folded bipod under the barrel.
    add(k.block(.052, .026, .034, .004), DARK_S, tr(0, -.042, 1.262), flat=True)
    for s in (-1, 1):
        add(vm.tube([(.018 * s, -.050, 1.262), (.020 * s, -.056, 1.150), (.022 * s, -.060, 1.000)], .0080, 6), STEEL)
        add(k.block(.020, .022, .030, .004), DARK_S, tr(.022 * s, -.061, .992), flat=True)

    # The chuck: a stepped, knurled collar and three jaws on the round.
    add(vm.lathe([(.032, 0), (.050, .010), (.060, .024), (.060, .072), (.066, .080), (.066, .116), (.052, .134), (.034, .134)], 18), DARK, barrel(1.385), flat=True)
    for i in range(12):
        add(k.bar(.010, .040, .010), STEEL, barrel(1.385) @ rot(y=30 * i) @ tr(0, .048, .060))
    add(vm.band(.090, .106, .0695, .0695, 2, .008, 18), PAINT, barrel(1.385), color=flat(YELLOW))
    for i in range(3):
        j = k.shard([(-.017, .030, 1.500), (.017, .030, 1.500), (-.017, .066, 1.490), (.017, .066, 1.490), (-.013, .078, 1.545), (.013, .078, 1.545),
                     (-.007, .054, 1.612), (.007, .054, 1.612), (-.009, .046, 1.590), (.009, .046, 1.590)], .003)
        add(j, "rgb:A9A6AC+ink", rot(z=120 * i), flat=True)
    add(k.crystal(.215, .052, 6, w=.10), "var:_crystal_mat", tr(0, 0, 1.500), gem, ao=False, flat=True)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    for i in range(5):
        b.keep_part("_dust[%d]" % i)
    body(b, hips, torso)
    belt_gear(b, torso)
    head(b, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    rifle(b)
