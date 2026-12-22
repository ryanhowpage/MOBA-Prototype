"""Photon, Marksman (Halcyon): the lighthouse keeper.

Made by Opus 5.6 (Dec 2026): ivory enamel plates with brass rims over a quilted
sea-blue suit. Her sealed helmet is a lantern room: a stepped lighthouse lens
for a visor, a storm lid over it, and a small caged lamp behind a gallery rail
on the crown. A storm collar and an oilskin cape carry the lighthouse in brass.
The rifle is navy, braced on her forearm, with a beaded glass barrel in a brass
cage and a lamp room for a muzzle. The two mirrors still sit in the yokes she
unbolted from the masts. On her belt: a case of spare panes, the lamp keys and
the cloth she polishes everything with.
"""

import math

import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

IVORY = "hull+ink"
BLUE = "trim+ink"
BRASS = "rgb:D9A83C+metal"
BRASS_INK = "rgb:D9A83C+metal+ink"
AMBER = "rgb:9A6A1C"
NAVY = "rgb:22384C+ink"
DARK = "rgb:18222D"
LINING = "rgb:E9C668"
CREAM = "rgb:F1ECDC"
LENS = "var:_visor_mat"

BODY = k.Skin([(.70, .088, .080), (.665, .132, .100), (.61, .176, .120), (.53, .180, .138), (.45, .164, .130), (.36, .140, .114),
               (.27, .128, .106), (.17, .142, .114), (.07, .160, .126), (.0, .164, .128)], 2.4)


def spread(a, b, n):
    return [lerp(a, b, i / n) for i in range(n + 1)]


def bent(points, radius, segs=6, radii=None, steps=4):
    """A tube on a smooth curve through `points`."""
    pts = [Vector(p) for p in points]
    out, rr = [pts[0]], [radii[0] if radii else radius]
    for i in range(len(pts) - 1):
        a, p, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for j in range(1, steps + 1):
            t = j / steps
            out.append(.5 * (2 * p + (c - a) * t + (2 * a - 5 * p + 4 * c - d) * t * t + (3 * p - a - 3 * c + d) * t ** 3))
            rr.append(lerp(radii[i], radii[i + 1], t) if radii else radius)
    return vm.tube(out, radius, segs, rr)


# ------------------------------------------------------------------ helmet

HC, HR = Vector((0, .082, -.004)), Vector((.150, .154, .163))


def dome(yaw, pitch, lift=0.0):
    """A point on the helmet's shell and its outward direction (head space)."""
    a, p = math.radians(yaw), math.radians(pitch)
    d = Vector((math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
    n = Vector((d.x / HR.x, d.y / HR.y, d.z / HR.z)).normalized()
    return HC + Vector((d.x * HR.x, d.y * HR.y, d.z * HR.z)) + n * lift, n


def eye(u, a, lift=0.0):
    """A point on the lens: u 0 at its center to 1 at its rim, at angle a."""
    c, s = math.cos(a), math.sin(a)
    yaw = 55 * u * math.copysign(abs(c) ** .86, c)
    pitch = 1 + 29 * u * math.copysign(abs(s) ** .86, s)
    return dome(yaw, pitch, .010 + .022 * (1 - u * u) + lift)[0]


def helmet(b):
    h = b.bone("head")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=local, **kw)
    add(vm.moved(vm.ellipsoid(*HR, 24, 13), tr(*HC)), IVORY)

    # The lens: a deep bowl of glass in steps, like the lamps she kept.
    n = 26
    ring = lambda u, lift: [eye(u, 2 * math.pi * i / n, lift) for i in range(n)]
    g = [ring(u, l) for u, l in ((1.0, -.008), (.99, .000), (.80, .004), (.785, -.004), (.58, .003), (.565, -.005), (.34, .003), (.17, .006))]
    bm = vm.bmesh.new()
    vs = [[bm.verts.new(p) for p in row] for row in g]
    mid = bm.verts.new(eye(0, 0, .007))
    for r0, r1 in zip(vs, vs[1:]):
        for i in range(n):
            bm.faces.new((r0[i], r0[(i + 1) % n], r1[(i + 1) % n], r1[i]))
    for i in range(n):
        bm.faces.new((vs[-1][i], vs[-1][(i + 1) % n], mid))
    bm.normal_update()
    if list(bm.faces)[-1].normal.z < 0:
        vm.bmesh.ops.reverse_faces(bm, faces=bm.faces)
    add(bm, LENS, ao=False)
    for u, w in ((.79, .0052), (.572, .0050), (.335, .0044)):
        add(k.sweep(ring(u, .0015), (0, 0, 1), k.ring_pts(w, w, 4), close=True), AMBER, ao=False)
    # Brass bezel, bolted on.
    add(k.sweep(ring(1.02, .000), (0, 0, 1), k.ring_pts(.017, .015, 6), close=True), BRASS_INK)
    for i in range(8):
        p = eye(1.02, 2 * math.pi * (i + .5) / 8, .013)
        add(vm.ellipsoid(.0085, .0085, .0085, 5, 3), DARK, tr(*p))

    # Storm lid over the lens, with a brass lip.
    lid = [[dome(y * w, p + 7 * (1 - (y / 70) ** 2) - 6, l)[0] for p, l, w in ((33, .052, 1.0), (40, .036, 1.0), (50, .020, .96), (61, .008, .86))] for y in spread(-70, 70, 12)]
    out, under = k.shell(lid, .012)
    add(out, IVORY)
    add(under, DARK)
    add(vm.tube([c[0] for c in lid], .0085, 6), BRASS)

    # Chin guard: a blunt ivory jaw with a grille of louvers.
    jaw = []
    for y in spread(-78, 78, 12):
        f = math.cos(math.radians(y * 1.15)) ** 2
        jaw.append([dome(y * w, p, l + push * f)[0] for p, l, push, w in ((-27, .010, .012, 1), (-34, .015, .020, 1), (-48, .013, .022, .92), (-60, .004, .010, .84))])
    add(k.shell(jaw, .012)[0], IVORY)
    for i, (p, w) in enumerate(((-37, 18), (-43, 16), (-49, 13))):
        add(vm.tube([dome(y, p, .036)[0] for y in spread(-w, w, 4)], .0052, 5), NAVY.replace("+ink", ""))
    for s in (-1, 1):
        q, nr = dome(44 * s, -42, .024)
        m = k.place(q, nr) @ rot(x=90)
        add(vm.cylinder(.028, .024, .022, 12), BRASS, m)
        add(vm.cylinder(.018, .016, .007, 10), DARK, m @ tr(0, .021, 0))
    # Neck seal under it.
    add(vm.loft([(-.110, .096, .090, 2), (-.092, .106, .100, 2), (-.076, .095, .090, 2), (-.058, .106, .100, 2), (-.030, .100, .096, 2)], 14, cap0=None, cap1=None), NAVY)

    # Ear hubs: the pivots a great lens turns on.
    for s in (-1, 1):
        e = tr(.137 * s, HC.y - .010, -.022) @ rot(z=-90 * s)
        add(vm.cylinder(.058, .052, .030, 14), NAVY, e)
        add(vm.torus(.043, .008, 12, 4), BRASS, e @ tr(0, .030, 0))
        add(vm.cylinder(.020, .012, .022, 8), BRASS, e @ tr(0, .026, 0))
    # A blue crest, and a team light down the back of the skull.
    ridge = [dome(180, p, .003)[0] for p in (62, 46, 30, 14, -2, -14)]
    add(k.sweep(ridge, (1, 0, 0), k.chamfered(.058, .018, .006)), BLUE, flat=True)
    add(k.sweep([dome(180, p, .012)[0] for p in (52, 40, 28, 16, 6)], (1, 0, 0), k.chamfered(.022, .010, .003)), "team", ao=False, flat=True)
    for s in (-1, 1):
        add(vm.tube([dome(180 - s * a, p, .001)[0] for a, p in ((34, 58), (43, 36), (46, 12), (44, -12))], .0045, 3), DARK)

    # The lamp room on the crown: gallery, rail, caged lamp, roof.
    t = tr(0, HC.y + HR.y - .012, -.012)
    add(vm.lathe([(.074, 0), (.080, .012), (.066, .020)], 14), NAVY, t)
    add(vm.torus(.074, .0056, 14, 4), BRASS, t @ tr(0, .040, 0))
    for i in range(6):
        a = 2 * math.pi * i / 6
        add(vm.cylinder(.0046, .0046, .026, 3), BRASS, t @ tr(.074 * math.cos(a), .014, .074 * math.sin(a)))
    add(vm.lathe([(.030, .016), (.036, .032), (.036, .058), (.030, .072)], 10), "tint", t, ao=False)
    for i in range(6):
        a = 2 * math.pi * (i + .5) / 6
        add(vm.cylinder(.0050, .0050, .060, 3), DARK, t @ tr(.038 * math.cos(a), .016, .038 * math.sin(a)))
    add(vm.lathe([(.050, .072), (.052, .080), (.030, .098), (.012, .108), (.008, .122)], 10), BRASS_INK, t)
    add(vm.ellipsoid(.012, .012, .012, 6, 4), BRASS, t @ tr(0, .128, 0))


# ------------------------------------------------------------------ body

def on(deg, y, lift=0.0):
    p, n = BODY.around(deg, y, lift)
    return k.place(p, n)


def rim(b, grid, bone, at, row=-1, r=.0062, role=BRASS, segs=3, **kw):
    """A rounded edge along one row of a plate's grid."""
    b.add(vm.tube([c[row] for c in grid], r, segs), role, bone, at=at, **kw)


def plate(b, skin, deg, ys, lift, thick, bone, at, role=IVORY, cols=9, rims=(0, -1), r=.0060):
    """An enamel plate on a skin: `deg` half-widths per row, brass on `rims`."""
    c0, deg = deg
    lift = lift if isinstance(lift, (list, tuple)) else [lift] * len(ys)
    g = [[skin.around(c0 + d * u, y, l)[0] for d, y, l in zip(deg, ys, lift)] for u in spread(-1, 1, cols - 1)]
    b.add(k.shell(g, thick)[0], role, bone, at=at)
    for j in rims:
        rim(b, g, bone, at, j, r)
    return g


def body(b, hips, torso):
    waist = vm.split(torso, hips, .15, .14)
    add = lambda bm, role, local=None, bone=torso, **kw: b.add(bm, role, bone, at="torso", local=local, **kw)
    add(BODY.mesh(20, cap0=None), BLUE, bone=waist)
    b.add(vm.loft([(-.115, .120, .092, 2.4, 0, .004), (-.05, .160, .122, 2.5), (.02, .165, .129, 2.4), (.05, .162, .126, 2.4)], 18, cap0=.4, cap1=None), BLUE, hips, at="hips")
    # Quilting round the waist.
    for y in (.300, .262, .224):
        add(k.sweep([BODY.around(360 * i / 18, y, .001)[0] for i in range(18)], (0, 1, 0), k.ring_pts(.019, .012, 4), close=True), BLUE, bone=waist)

    # Breastplate with a keel down the middle, two lames under it, back plate.
    ys = [.655, .625, .570, .510, .450, .405, .375]
    g = []
    for u in spread(-1, 1, 12):
        col = []
        for d, y, l in zip((26, 44, 58, 64, 62, 52, 34), ys, (.012, .018, .024, .026, .022, .018, .014)):
            p, n = BODY.around(d * u, y, l)
            col.append(p + Vector((0, 0, .012 * max(0, 1 - abs(u) * 3.0) * smoothstep(.66, .55, y))))
        g.append(col)
    add(k.shell(g, .016)[0], IVORY)
    rim(b, g, torso, "torso", 0, .0075)
    rim(b, g, torso, "torso", -1, .0075)
    plate(b, BODY, (0, (44, 50, 40)), [.372, .345, .316], .012, .012, torso, "torso", rims=(-1,), r=.005)
    plate(b, BODY, (180, (34, 52, 58, 56, 40)), [.650, .60, .52, .43, .365], .016, .016, torso, "torso", rims=(0, -1))
    # Side straps.
    for y in (.500, .430):
        for s in (-1, 1):
            pts = [BODY.around(s * a, y, .012) for a in range(56, 130, 12)]
            add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .026, .010), NAVY)
            add(k.block(.030, .036, .012, .003), BRASS, on(s * 90, y, .018), flat=True)

    # The seam of light, and the signal lamp it feeds.
    for y0, y1 in ((.482, .392),):
        seam = [BODY.around(0, y, .037)[0] for y in spread(y0, y1, 4)]
        add(k.sweep(seam, (1, 0, 0), k.chamfered(.020, .014, .004)), "tint", ao=False, flat=True)
    q, nr = BODY.around(0, .553, .032)
    m = k.place(q, nr)
    add(vm.lathe([(.056, 0), (.056, .012), (.048, .020), (.040, .016)], 14, cap1=False), BRASS_INK, m @ rot(x=90))
    add(vm.lathe([(.043, .008), (.038, .018), (.026, .020), (.022, .026), (.010, .029)], 12), "tint", m @ rot(x=90), ao=False)
    add(vm.torus(.0275, .0034, 12, 3), AMBER, m @ rot(x=90) @ tr(0, .021, 0), ao=False)
    for i in range(4):
        a = math.pi / 4 + math.pi / 2 * i
        add(k.block(.016, .024, .012, .003), BRASS, m @ rot(z=math.degrees(a) - 90) @ tr(0, .060, .008), flat=True)
    # Rays engraved either side of it.
    for s in (-1, 1):
        for d0, y0, d1, y1 in ((26, .570, 50, .592), (27, .553, 53, .553), (26, .536, 50, .514)):
            pts = [BODY.around(s * lerp(d0, d1, t), lerp(y0, y1, t), .0255)[0] for t in (0, .5, 1)]
            add(vm.tube(pts, .0042, 3, [.0060, .0046, .0024]), BRASS)

    # Neck ring, and the storm collar standing round the back of the helmet.
    add(vm.band(.672, .700, .110, .102, 2.0, .018, 16), BRASS)
    g = []
    for i in range(17):
        a = lerp(62, 298, i / 16)
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        back = .5 - .5 * c
        w = .004 * math.sin(i * 1.4)
        e = smoothstep(62, 120, min(a, 360 - a))
        g.append([Vector((s * (rx + w * t), lerp(.640, y + up * back, lerp(.35, 1, e)), -.006 + c * lerp(.118, rz, lerp(.4, 1, e))))
                  for rx, rz, y, up, t in ((.150, .118, .640, .0, 0), (.166, .148, .680, .010, .4), (.182, .176, .735, .035, .8), (.196, .200, .770, .055, 1))])
    out, lin = k.shell(g, .012)
    add(out, BLUE)
    add(lin, LINING)
    rim(b, g, torso, "torso", -1, .0085)

    # Belt: navy leather over the team light.
    add(vm.band(.166, .200, .156, .128, 2.4, .022, 18), NAVY, bone=waist)
    add(vm.band(.130, .164, .163, .134, 2.4, .024, 18), "team", bone=waist, ao=False)
    add(vm.cylinder(.036, .032, .018, 6, .003), BRASS_INK, tr(0, .180, .128) @ rot(x=90) @ rot(y=30), bone=waist, flat=True)
    add(vm.cylinder(.020, .018, .008, 6), NAVY.replace("+ink", ""), tr(0, .180, .145) @ rot(x=90) @ rot(y=30), bone=waist, flat=True)
    # Tassets: a short skirt of enamel plates.
    for a, w, l in ((0, 19, .105), (39, 18, .120), (-39, 18, .120), (78, 19, .135), (-78, 19, .135), (120, 20, .125), (-120, 20, .125), (162, 20, .115), (-162, 20, .115)):
        g = []
        for u in spread(-1, 1, 4):
            col = []
            for t in (0, .35, .75, 1):
                p, n = BODY.around(a + w * u * (1 - .12 * t), max(.130 - l * t, .0), .010 + .046 * t + (.006 if a % 78 else 0))
                p.y = .130 - l * t * (1 - .20 * abs(u) ** 2)
                col.append(p)
            g.append(col)
        add(k.shell(g, .010)[0], IVORY, bone=hips)
        add(vm.tube([c[-1] for c in g], .0058, 3), BRASS, bone=hips)


def pauldrons(b, torso):
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=local, **kw)
    for s in (-1, 1):
        o = Vector((.226 * s, .660, 0))
        for j, (rows, r) in enumerate((((72, 48, 22, 4), .104), ((14, -8, -26), .112))):
            g = []
            for y in spread(-108, 108, 10):
                a = math.radians(y)
                col = []
                for p in rows:
                    q = math.radians(p)
                    rr = r + (.010 * j if p < -20 else 0)
                    col.append(o + Vector((s * math.cos(a) * rr * math.cos(q), rr * .92 * math.sin(q), math.sin(a) * rr * math.cos(q))))
                g.append(col)
            add(k.shell(g, .012)[0], IVORY)
            add(vm.tube([c[-1] for c in g], .0085 if j else .0070, 4), "team" if j else BRASS, ao=not j)
        add(vm.ellipsoid(.060, .032, .060, 10, 6), IVORY, tr(*o) @ tr(-.004 * s, .086, 0))
        # Channel marker lamp: a caged light under a brass cap.
        t = tr(o.x + .012 * s, .762, 0) @ rot(z=-12 * s)
        add(vm.lathe([(.040, -.006), (.040, .006), (.030, .012)], 10), NAVY, t)
        add(vm.lathe([(.024, .008), (.027, .022), (.024, .044)], 8), "tint", t, ao=False)
        for i in range(4):
            a = math.pi / 4 + math.pi / 2 * i
            add(vm.cylinder(.0048, .0048, .040, 3), BRASS, t @ tr(.029 * math.cos(a), .008, .029 * math.sin(a)))
        add(vm.lathe([(.037, .044), (.036, .051), (.014, .064), (.006, .072)], 8), BRASS_INK, t)


# ------------------------------------------------------------------ cape

def cape_at(x, y):
    """The cape's sheet in its own space: x -1..1 across, y 0..1 down."""
    half = lerp(.150, .245, y ** .8)
    fold = math.cos(x * math.pi * 3.0 + .3) * .021 * smoothstep(.05, .7, y)
    wrap = .075 * abs(x) ** 2.2
    hem = .018 * math.cos(x * math.pi * 3.0 + .3) * y ** 3 + .030 * abs(x) ** 2 * y ** 3
    return Vector((x * half, .012 - .66 * y + hem, -.026 + wrap - fold - .040 * y * (1 - y)))


def cape(b):
    w = b.bone("_cape")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, w, at="_cape", local=local, **kw)
    g = [[cape_at(x, y) for y in (0, .14, .30, .48, .66, .84, 1)] for x in spread(-1, 1, 16)]
    out, lin = k.shell(g, .012)
    add(out, BLUE)
    add(lin, LINING)

    def lie(x, y, lift):
        p = cape_at(x, y)
        return p + (cape_at(x, y) - cape_at(x + .01, y)).cross(cape_at(x, y + .01) - p).normalized() * lift

    def line(pts, r, role, lift=.002, **kw):
        q = [lie(x, y, lift) for x, y in pts]
        if q[len(q) // 2].z > cape_at(*pts[len(pts) // 2]).z:
            q = [lie(x, y, -lift) for x, y in pts]
        add(k.sweep(q, (0, 1, 0), k.ring_pts(r, .0065, 4)), role, **kw)
    line([(x, .985) for x in spread(-1, 1, 18)], .013, BRASS)
    line([(x, .90) for x in spread(-1, 1, 18)], .015, "team", ao=False)

    # The lighthouse, sewn on in brass and ivory: tower, lamp, two beams.
    def patch(poly, role, lift, rows=4, cols=3, **kw):
        """A patch lying on the cloth: poly gives (half width, y) per row."""
        g = [[None] * len(poly) for _ in range(cols)]
        for i in range(cols):
            for j, (cx, hw, y) in enumerate(poly):
                x = cx + hw * (2 * i / (cols - 1) - 1)
                p = cape_at(x, y)
                g[i][j] = Vector((p.x, p.y, p.z - lift))
        add(k.shell(g, .006)[0], role, **kw)
    thread = LINING
    patch([(0, .13, .30), (0, .15, .42), (0, .18, .56), (0, .205, .70)], CREAM, .012, cols=5)
    for y0, y1, h0, h1 in ((.38, .44, .145, .157), (.53, .60, .175, .19)):
        patch([(0, h0, y0), (0, h1, y1)], thread, .016, cols=5)
    patch([(0, .19, .275), (0, .19, .305)], thread, .017, cols=5)
    patch([(0, .10, .195), (0, .10, .275)], "tint", .015, cols=3, ao=False)
    patch([(0, .03, .135), (0, .15, .195)], thread, .017, cols=3)
    for s in (-1, 1):
        gg = [[None] * 5 for _ in range(3)]
        for j in range(5):
            x = s * lerp(.18, .86, j / 4)
            for i in range(3):
                y = .235 + lerp(.012, .062, j / 4) * (i - 1)
                p = cape_at(x, y)
                gg[i][j] = Vector((p.x, p.y, p.z - .012))
        add(k.shell(gg, .006)[0], thread)


# ------------------------------------------------------------------ belt gear

def gear(b, hips, torso):
    on_belt = vm.pinned(vm.split(torso, hips, .15, .14), .165)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, on_belt, at="torso", local=local, **kw)
    # Case of spare panes on her left hip, their edges showing.
    m = tr(.212, .045, -.015) @ rot(y=90) @ rot(x=6)
    hexa = lambda r: [(r * math.cos(math.radians(30 + 60 * i)), r * math.sin(math.radians(30 + 60 * i))) for i in range(6)]
    add(vm.slab(hexa(.088), .050, .008, 1), NAVY, m, flat=True)
    add(vm.slab(hexa(.058), .014, .004, 1), BRASS, m @ tr(0, 0, .026), flat=True)
    add(vm.slab(hexa(.036), .010, .003, 1), "tint", m @ tr(0, 0, .033), ao=False, flat=True)
    for i in range(3):
        add(vm.slab(hexa(.072), .007, .002, 1), CREAM, m @ tr(0, .040, -.013 + .013 * i), flat=True)
    add(k.block(.040, .070, .012, .003), BRASS, m @ tr(0, .085, -.020), flat=True)

    # Lamp keys on a ring.
    w = b.bone("_keys")
    put = lambda bm, role, local=None, **kw: b.add(bm, role, w, at="_keys", local=local, **kw)
    put(vm.torus(.024, .0046, 12, 4), BRASS, tr(0, -.020, .016) @ rot(x=90) @ rot(z=10))
    for i, (a, l) in enumerate(((-20, .085), (3, .100), (24, .078))):
        f = tr(0, -.040, .018 + .005 * i) @ rot(z=a)
        put(vm.cylinder(.0052, .0052, l, 5), (BRASS, CREAM, BRASS)[i], f @ tr(0, -l, 0))
        put(vm.torus(.012, .0046, 6, 4), (BRASS, CREAM, BRASS)[i], f @ rot(x=90))
        put(k.bar(.022, .018, .006), (BRASS, CREAM, BRASS)[i], f @ tr(.012, -l + .012, 0))

    # The polishing cloth, tucked through a loop.
    w = b.bone("_cloth")
    put = lambda bm, role, local=None, **kw: b.add(bm, role, w, at="_cloth", local=local, **kw)
    put(vm.torus(.026, .006, 12, 4), BRASS, tr(-.018, 0, 0) @ rot(z=90))
    g = []
    for u in spread(-1, 1, 9):
        col = []
        for t in (0, .10, .25, .45, .70, 1):
            wide = .078 * lerp(.26, 1.0, smoothstep(0, .55, t))
            fold = .016 * math.sin(u * 6.5 + .6) * smoothstep(0, .5, t)
            col.append(Vector((-.030 - .016 * smoothstep(0, .3, t) + fold, .014 - .265 * t - .045 * (1 - abs(u)) * t, u * wide + .010 * t)))
        g.append(col)
    out, lin = k.shell(g, .008)
    put(out, CREAM + "+ink")
    put(lin, CREAM)
    for j, r in ((-1, .0055), (-2, .0050)):
        put(vm.tube([c[j] for c in g], r, 4), LINING)


# ------------------------------------------------------------------ limbs

def leg(b, name, side):
    thigh, shin = b.leg(name, -.50, -.90)
    knee = vm.split(thigh, shin, -.50, .13)
    suit = [(.05, .074, .080), (-.10, .083, .089), (-.34, .067, .073), (-.50, .058, .064), (-.60, .062, .070), (-.70, .058, .066), (-.80, .050, .056)]
    b.add(vm.loft([(y, x, z, 2.2) for y, x, z in suit], 12, cap0=.5, cap1=None), BLUE, knee, at=name)
    skin = k.Skin(suit, 2.2)
    out = 22 * side
    # Thigh plate, knee cop in three pieces, greave.
    plate(b, skin, (out, (48, 66, 72, 66, 50)), [-.105, -.140, -.230, -.330, -.385], (.010, .015, .017, .014, .009), .012, thigh, name, cols=9)
    q = skin.around(90 * side, -.235, .018)[0]
    b.add(vm.band(-.264, -.236, .097, .103, 2.2, .012, 12), NAVY.replace("+ink", ""), thigh, at=name)
    b.add(k.block(.028, .036, .012, .003), BRASS, thigh, at=name, local=tr(q.x + .012 * side, -.249, 0) @ rot(y=90 * side), flat=True)
    both = vm.split(thigh, shin, -.50, .05)
    cop = [[(math.sin(math.radians(a)) * r * .92, y, .006 + math.cos(math.radians(a)) * (r + .012 * max(0, 1 - abs(a) / 40)))
            for y, r in ((-.420, .066), (-.455, .078), (-.500, .086), (-.545, .078), (-.578, .068))] for a in spread(-84, 84, 8)]
    b.add(k.shell(cop, .012)[0], IVORY, both, at=name)
    for j in (0, -1):
        rim(b, cop, both, name, j)
    b.add(vm.cylinder(.020, .016, .012, 10), BRASS, both, at=name, local=tr(0, -.500, .096) @ rot(x=90))
    for s in (-1, 1):
        b.add(vm.cylinder(.026, .022, .014, 8), NAVY, both, at=name, local=tr(.074 * s, -.500, .0) @ rot(z=-90 * s))
    g = plate(b, skin, (0, (52, 70, 74, 66, 46)), [-.592, -.625, -.690, -.765, -.810], (.009, .013, .014, .013, .012), .012, shin, name, cols=10, rims=(0,))
    b.add(k.sweep([Vector(c) for c in (g[4][1] + (g[5][1] - g[4][1]) * .5 + Vector((0, 0, .003)), (g[4][2] + g[5][2]) * .5 + Vector((0, 0, .004)), (g[4][3] + g[5][3]) * .5 + Vector((0, 0, .003)))],
                  (1, 0, 0), k.chamfered(.012, .010, .003)), BRASS, shin, at=name, flat=True)
    plate(b, skin, (180, (44, 58, 60, 44)), [-.575, -.610, -.690, -.755], (.008, .012, .012, .009), .010, shin, name, cols=7, rims=(0,))
    # Sea boots: navy, cuffed, with an enamel toe.
    k.boot(b, name, shin, -1.0, NAVY, sole="rgb:18222D", w=.86, length=.94, top=.225, shaft=.92, segs=14)
    toe = k.Skin([(-.990, .058, .120), (-.965, .064, .129), (-.925, .063, .108), (-.900, .060, .090)], 2.8)
    cap = [[toe.around(a, y, l)[0] for y, l in ((-.984, .006), (-.962, .008), (-.936, .007), (-.918, -.004))] for a in spread(-40, 40, 6)]
    b.add(k.shell(cap, .010)[0], IVORY, shin, at=name, local=tr(0, 0, .040))
    b.add(vm.band(-.800, -.768, .070, .074, 2.2, .014, 12), BRASS_INK, shin, at=name)


def arm(b, name, side, hand):
    upper, fore = b.arm(name, -.32)
    elbow = vm.split(upper, fore, -.32, .12)
    hy = (b.mat(name).inverted() @ b.mat(hand).translation).y
    suit = [(.06, .040, .042), (.04, .062, .066), (-.03, .070, .073), (-.12, .061, .063), (-.17, .063, .064), (-.24, .057, .058),
            (-.32, .050, .050), (-.38, .054, .054), (-.46, .050, .050), (hy + .07, .040, .042)]
    b.add(vm.loft([(y, x, z, 2.1) for y, x, z in suit], 10, cap0=.4, cap1=None), BLUE, elbow, at=name)
    skin = k.Skin(suit, 2.1)
    out = 5 if side > 0 else -58  # what the camera sees of each arm
    plate(b, skin, (out, (64, 82, 82, 62)), [-.105, -.135, -.205, -.245], .011, .010, upper, name, cols=9)
    b.add(vm.ellipsoid(.042, .052, .024, 10, 6), IVORY, elbow, at=name, local=tr(.018 * side, -.32, -.046) @ rot(y=20 * side))
    b.add(vm.ellipsoid(.014, .014, .010, 8, 5), BRASS, elbow, at=name, local=tr(.027 * side, -.32, -.070))
    # Vambrace, wrist ring, glove.
    vy = [(-.385, .062, .062, 2.3), (-.405, .067, .067, 2.3), (-.470, .064, .064, 2.3), (hy + .100, .056, .056, 2.3)]
    b.add(vm.loft(vy, 12, cap0=.1, cap1=.1), IVORY, fore, at=name)
    for y, r in ((-.394, .071), (hy + .104, .0645)):
        b.add(vm.band(y - .008, y + .008, r, r, 2.3, .010, 12), BRASS, fore, at=name)
    b.add(vm.loft([(hy + .100, .048, .050, 2.2), (hy + .062, .043, .048, 2.2), (hy + .030, .036, .046, 2.3)], 12, cap0=None, cap1=.2), NAVY, fore, at=name)
    b.add(k.fist(-side, .021), NAVY, fore, at=name, local=tr(-.004 * side, hy, 0) @ scl(1.02, 1.02, 1.02))
    if side < 0:
        b.add(k.block(.014, .056, .070, .005), IVORY, fore, at=name, local=tr(-.058, hy + .012, 0), flat=True)
        return
    # The hand on the foregrip also steers the mirrors: a lens on the back of
    # the glove and signal shutters down the forearm.
    p = tr(.052, hy + .010, 0) @ rot(y=90)
    b.add(vm.cylinder(.032, .028, .012, 12), BRASS, fore, at=name, local=p @ rot(x=90))
    b.add(vm.ellipsoid(.021, .021, .010, 10, 5), "tint", fore, at=name, local=p @ tr(0, 0, .013), ao=False)
    f = tr(.066, -.448, 0) @ rot(y=90)
    b.add(k.block(.056, .092, .020, .005), NAVY, fore, at=name, local=f, flat=True)
    for i in range(3):
        b.add(k.block(.040, .013, .012, .003), "tint", fore, at=name, local=f @ tr(0, .026 - .026 * i, .008) @ rot(x=-20), ao=False, flat=True)


# ------------------------------------------------------------------ the light rifle

def rifle(b):
    """Muzzle along +Z. Her fist closes round the grip at (0, -.05, -.10) and
    her forearm runs back from it, so the stock is a cradle above the arm."""
    w = b.bone("_rifle")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, w, at="_rifle", local=local, **kw)
    box = lambda secs, role, x=0, cut=.24, **kw: add(k.sweep([(x, y, z) for z, y, _, _ in secs], (1, 0, 0), [k.chamfered(a, h, min(a, h) * cut) for _, _, a, h in secs]), role, flat=True, **kw)
    along = lambda bm, z, x=0.0, y=.02: vm.moved(bm, tr(x, y, z) @ rot(x=90))
    C = .02  # the barrel's height
    # Receiver.
    box(((-.170, .048, .064, .070), (-.135, .036, .086, .104), (.150, .030, .092, .122), (.240, .024, .092, .122), (.300, .020, .110, .112)), NAVY)
    for s in (-1, 1):
        p = [(-.105, .000), (.200, -.020), (.225, .010), (.225, .058), (.020, .066), (-.105, .056)]
        add(vm.slab([(z * -s, y) for z, y in (p if s < 0 else p[::-1])], .012, .003, 1), CREAM + "+ink", tr(.047 * s, 0, 0) @ rot(y=90 * s), flat=True)
        add(k.block(.010, .015, .200, .003), "var:_barrel_mat", tr(.053 * s, .034, .085), ao=False, flat=True)
        for z, y in ((-.085, .020), (.195, .004)):
            add(vm.cylinder(.009, .008, .006, 6), BRASS, tr(.052 * s, y, z) @ rot(z=-90 * s))
    box(((-.120, .096, .030, .016), (.225, .092, .030, .016)), BRASS)
    # Grip and trigger guard.
    add(k.block(.034, .125, .046, .008), CREAM + "+ink", tr(0, -.062, -.100) @ rot(x=6), flat=True)
    add(k.block(.040, .016, .054, .004), BRASS, tr(0, -.128, -.107) @ rot(x=6), flat=True)
    add(bent([(0, -.020, -.028), (0, -.066, -.020), (0, -.072, -.055), (0, -.060, -.070)], .0055, 5), BRASS)
    # Forearm cradle: two brass rails to a padded saddle.
    for s in (-1, 1):
        add(along(vm.cylinder(.0095, .0095, .180, 7), -.335, .026 * s, .062), BRASS)
    sad = [[(math.sin(math.radians(a)) * .074, -.050 + math.cos(math.radians(a)) * r, z) for z, r in ((-.375, .104), (-.350, .112), (-.300, .112), (-.275, .104))] for a in spread(-72, 72, 8)]
    o, l = k.shell(sad, .018)
    add(o, NAVY)
    add(l, DARK)
    add(vm.tube([c[0] for c in sad], .007, 4), BRASS)
    add(vm.tube([c[-1] for c in sad], .007, 4), BRASS)
    add(k.block(.046, .022, .070, .005), NAVY, tr(0, .070, -.325), flat=True)
    # Foregrip for the left hand (GunAim holds it there), under a brass bracket.
    add(k.block(.040, .020, .080, .004), BRASS, tr(0, -.044, .115), flat=True)
    add(k.block(.034, .100, .040, .009, (1.1, 1.2)), CREAM + "+ink", tr(0, -.096, .115), flat=True)

    # Spyglass sight in three draws.
    y = .142
    for z, r, l in ((-.105, .024, .130), (.020, .029, .110), (.125, .035, .110)):
        add(along(vm.cylinder(r, r, l, 10), z, 0, y), NAVY if r != .029 else BRASS_INK)
    for z, r in ((-.112, .030), (.015, .034), (.120, .040), (.228, .042)):
        add(along(vm.cylinder(r, r, .016, 10), z, 0, y), BRASS)
    add(vm.ellipsoid(.034, .034, .012, 12, 5), "tint", tr(0, y, .243), ao=False)
    add(vm.ellipsoid(.021, .021, .006, 10, 4), "tint", tr(0, y, -.112), ao=False)
    for z in (-.040, .160):
        add(k.block(.026, .036, .030, .004), DARK, tr(0, .112, z), flat=True)

    # Beaded glass barrel in a brass cage.
    add(along(vm.cylinder(.054, .054, .520, 14), .300, 0, C), "var:_barrel_mat", ao=False)
    for z in (.362, .412, .530, .584, .698, .744):
        add(along(vm.cylinder(.0565, .0565, .009, 14), z, 0, C), AMBER, ao=False)
    for i in range(3):
        a = math.radians(90 + 120 * i)
        add(along(vm.cylinder(.0085, .0085, .520, 5), .300, .070 * math.cos(a), C + .070 * math.sin(a)), BRASS)
    for z, r in ((.300, .080), (.468, .078), (.640, .078)):
        add(along(vm.lathe([(.060, 0), (r, .003), (r, .025), (.060, .028)], 14, False, False), z, 0, C), BRASS_INK)
    # Muzzle: a lamp room. Gallery plate, cage, open front ring.
    add(along(vm.lathe([(.058, .780), (.076, .786), (.100, .806), (.100, .820), (.060, .824)], 14, False), 0, 0, C), NAVY)
    add(along(vm.torus(.100, .0075, 14, 4), .816, 0, C), BRASS_INK)
    for i in range(6):
        a = math.radians(30 + 60 * i)
        c, s = math.cos(a), math.sin(a)
        add(vm.tube([(c * .084, C + s * .084, .815), (c * .090, C + s * .090, .860), (c * .081, C + s * .081, .902)], .0085, 5), BRASS)
    add(along(vm.torus(.079, .0100, 14, 6), .904, 0, C), BRASS_INK)
    add(vm.ellipsoid(.064, .064, .064, 14, 8), "var:_lamp_mat", tr(0, C, .884), ao=False)


# ------------------------------------------------------------------ mirrors

def mirror(b, i):
    name = "_mirrors[%d]" % i
    w = b.bone(name)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, w, at=name, local=local, **kw)
    hexa = lambda r: [(r * math.cos(math.radians(90 + 60 * n)), r * math.sin(math.radians(90 + 60 * n))) for n in range(6)]
    pane = vm.bmesh.new()  # cut glass: a flat face with a bevelled border
    loops = [[pane.verts.new((x, y, z)) for x, y in hexa(r)] for r, z in ((.100, -.012), (.128, -.004), (.128, .004), (.100, .012))]
    for a, c in zip(loops, loops[1:]):
        for n in range(6):
            pane.faces.new((a[n], a[(n + 1) % 6], c[(n + 1) % 6], c[n]))
    pane.faces.new(list(reversed(loops[0])))
    pane.faces.new(loops[-1])
    add(pane, "var:_mirror_mat", ao=False, flat=True)
    for z in (-.0125, .0125):
        add(k.sweep([(x, y, z) for x, y in hexa(.100)], (0, 0, 1), k.ring_pts(.0024, .0034, 3), close=True), AMBER, ao=False)
    add(k.sweep([(x, y, 0) for x, y in hexa(.140)], (0, 0, 1), k.chamfered(.036, .026, .007), close=True), BRASS_INK, flat=True)
    for n in range(6):
        x, y = hexa(.145)[n]
        add(k.bar(.030, .024, .046), NAVY.replace("+ink", "") if n % 3 else BRASS, tr(x, y, 0) @ rot(z=60 * n), flat=True)
    # The yoke it turned in, and the stub of its mast.
    arc = [(-.140, .012), (-.158, -.020), (-.150, -.085), (-.105, -.150), (0, -.186), (.105, -.150), (.150, -.085), (.158, -.020), (.140, .012)]
    add(k.sweep([(x, y, 0) for x, y in arc], (0, 0, 1), k.chamfered(.022, .016, .005)), NAVY, flat=True)
    for s in (-1, 1):
        add(vm.cylinder(.017, .014, .020, 8), BRASS, tr(.142 * s, .004, 0) @ rot(z=-90 * s))
    add(vm.lathe([(.020, -.180), (.024, -.196), (.024, -.214), (.015, -.220), (.015, -.262), (.019, -.268), (.012, -.284)], 8), BRASS, None)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    helmet(b)
    body(b, hips, torso)
    pauldrons(b, torso)
    cape(b)
    gear(b, hips, torso)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    arm(b, "arm_l", 1, "hand_l")
    arm(b, "arm_r", -1, "hand_r")
    rifle(b)
    for i in range(2):
        mirror(b, i)
