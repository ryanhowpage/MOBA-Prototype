"""Chorus, Enchanter (Halcyon): the station's comms array, unplugged and flying.

Made by Opus 5.6 (Dec 2026): a hover pod built like a signal buoy, with three
swept fins and the team light at its waist. An open lattice mast rises from it
to a voice box (a lit waveform in front, a loudspeaker behind, a trumpet horn
on each side) and on through a stack of ceramic insulators to a yardarm, where
two strings of signal flags spell CHO and RUS. The crown is a stage
microphone: the glowing node in a brass cage, under three dish petals on
hinged yokes. The trunk cable that tied it to the station trails behind, its
plug still on.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

PAINT = "rgb:FFFFFF+ink"
MATTE = "rgb:FFFFFF"
BRASS = "rgb:E3AE4C+metal"
BRASS_INK = "rgb:E3AE4C+metal+ink"
NODE = "var:_node_mat"


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


GREEN, DEEP, CREAM, IRON, INKY = flat("4F8272"), flat("2F5348"), flat("E9EBDD"), flat("303B3A"), flat("171F20")
VIOLET, GOLD, CORD = flat("8A63CF"), flat("F0BE4E"), flat("3A3350")


def ring(r, y, n=24, lift=0.0):
    return [Vector((r * math.sin(2 * math.pi * i / n), y, r * math.cos(2 * math.pi * i / n))) for i in range(n)]


def polar(deg, r, y):
    a = math.radians(deg)
    return Vector((r * math.sin(a), y, r * math.cos(a)))


# ------------------------------------------------------------------ pod

POD = [(.0, -.222), (.060, -.216), (.112, -.188), (.165, -.142), (.212, -.080), (.240, -.030), (.246, .020), (.240, .062),
       (.214, .104), (.170, .142), (.125, .168), (.096, .186), (.088, .206)]


def pod_r(y):
    for (r0, y0), (r1, y1) in zip(POD, POD[1:]):
        if y <= y1:
            return lerp(r0, r1, (y - y0) / (y1 - y0))
    return POD[-1][0]


def pod(b, m):
    b.add(vm.lathe(POD, 32, False, True), PAINT, m, at="_mast", color=lambda co: (GREEN if co[1] > 0 else IRON)(co))
    # The team light in its groove, between two cream rails.
    b.add(vm.band(-.022, .030, .256, .256, 2.0, .03, 40), "team", m, at="_mast", ao=False)
    for y, r in ((-.034, .250), (.043, .254)):
        b.add(k.sweep(ring(r, y, 32), (0, 1, 0), k.ring_pts(.0100, .0085, 5), True), MATTE, m, at="_mast", color=CREAM)
    # Three cream sepals climb the shell toward the mast.
    for j in range(3):
        mid = 120 * j
        g = []
        for i in range(9):
            u = -1 + i / 4
            col = []
            for t in (0, .2, .4, .6, .8, 1):
                y = lerp(.056, .196, t)
                half = 42 * (1 - t ** 1.5) + 7
                p = polar(mid + u * half, pod_r(y) + .010, y + .004)
                col.append(p)
            g.append(col)
        out, _ = k.shell(g, .012)
        b.add(out, PAINT, m, at="_mast", color=CREAM)
        for u in (-1, 1):
            b.add(vm.ellipsoid(.009, .006, .009, 8, 4), BRASS, m, at="_mast", local=tr(*polar(mid + u * 28, pod_r(.080) + .013, .084)))
    # Collar where the lattice bolts on.
    b.add(vm.lathe([(.104, .184), (.112, .190), (.112, .212), (.100, .222), (.060, .224)], 24, False, True), PAINT, m, at="_mast", color=IRON)
    for i in range(9):
        b.add(vm.cylinder(.0085, .0075, .010, 6), BRASS, m, at="_mast", local=tr(*polar(40 * i + 20, .088, .221)))
    # Swept fins, cream with a green root and a lit edge.
    for j in range(3):
        a = 60 + 120 * j
        fin = [(.170, .010, 0), (.255, .070, .012), (.255, .070, -.012), (.262, -.060, .017), (.262, -.060, -.017), (.170, -.150, 0),
               (.355, -.060, .006), (.355, -.060, -.006), (.392, -.190, .003), (.392, -.190, -.003), (.345, -.170, .008), (.345, -.170, -.008)]
        b.add(k.shard(fin, .004), PAINT, m, at="_mast", local=rot(y=a - 90), color=CREAM, flat=True)
        b.add(k.shard([(.200, .030, .024), (.200, .030, -.024), (.272, .050, .017), (.272, .050, -.017), (.280, -.080, .021), (.280, -.080, -.021), (.190, -.110, .024), (.190, -.110, -.024)], .004),
              PAINT, m, at="_mast", local=rot(y=a - 90), color=GREEN, flat=True)
        b.add(vm.tube([(.305, .022, 0), (.360, -.058, 0), (.397, -.186, 0)], .0075, 5, [.004, .0085, .005]), "tint", m, at="_mast", local=rot(y=a - 90), ao=False)
    # Hover emitters: a wide ring under the keel and three bells round it.
    b.add(vm.lathe([(.098, -.200), (.104, -.222), (.092, -.236), (.074, -.232), (.066, -.214)], 24, False, False), PAINT, m, at="_mast", color=GREEN)
    b.add(vm.lathe([(.076, -.226), (.040, -.216), (.0, -.212)], 20, False, True), "tint", m, at="_mast", ao=False)
    for j in range(3):
        q = tr(*polar(120 * j, .160, -.142)) @ rot(y=120 * j) @ rot(x=152)
        b.add(vm.lathe([(.020, -.02), (.024, .012), (.036, .040), (.040, .056), (.034, .056), (.024, .034), (.0, .028)], 14, False, True), BRASS_INK, m, at="_mast", local=q)
        b.add(vm.ellipsoid(.023, .010, .023, 10, 5), "tint", m, at="_mast", local=q @ tr(0, .040, 0), ao=False)


# ------------------------------------------------------------------ mast

def lattice(b, m, y0, y1, r0, r1, bays, bar=.0125, off=0.0):
    """An open mast of three legs, rungs and crossed braces."""
    p = lambda j, t: polar(off + 120 * j, lerp(r0, r1, t), lerp(y0, y1, t))
    for j in range(3):
        b.add(vm.tube([p(j, 0), p(j, .5), p(j, 1)], bar, 6), MATTE, m, at="_mast", color=CREAM)
        for i in range(bays):
            t0, t1 = i / bays, (i + 1) / bays
            b.add(vm.tube([p(j, t0), p(j + 1, t1)], bar * .58, 5), MATTE, m, at="_mast", color=GREEN)
            b.add(vm.tube([p(j + 1, t0), p(j, t1)], bar * .58, 5), MATTE, m, at="_mast", color=GREEN)
            if i:
                b.add(vm.tube([p(j, t0), p(j + 1, t0)], bar * .62, 5), MATTE, m, at="_mast", color=CREAM)


def horn(b, m, s):
    """A trumpet loudspeaker beside the voice box, mouth forward and out."""
    q = tr(.096 * s, .455, .0) @ rot(y=38 * s) @ rot(x=84) @ scl(.90, .96, .90)
    prof = [(.022, -.030), (.024, .020), (.030, .062), (.044, .098), (.070, .124), (.084, .132)]
    b.add(vm.lathe(prof, 20, True, False), PAINT, m, at="_mast", local=q, color=GREEN)
    b.add(vm.torus(.084, .0085, 22, 5), BRASS_INK, m, at="_mast", local=q @ tr(0, .133, 0))
    b.add(vm.lathe([(.080, .132), (.064, .122), (.040, .096), (.024, .066), (.0, .060)], 20, False, True), MATTE, m, at="_mast", local=q,
          color=k.fade("2A1E44", "B79BEA", .062, .130, 1), ao=False)
    b.add(vm.cylinder(.030, .030, .030, 12, .004), BRASS, m, at="_mast", local=q @ tr(0, -.040, 0))


def voice_box(b, m):
    y = .560
    c = tr(0, y, .004)
    # Shell: a cream case with a green frame at each end.
    b.add(k.block(.176, .250, .160, .020), PAINT, m, at="_mast", local=c, color=CREAM, flat=True)
    for s in (1, -1):
        b.add(k.block(.196, .036, .180, .010), PAINT, m, at="_mast", local=c @ tr(0, .124 * s, 0), color=GREEN, flat=True)
        # Side light in the team color.
        b.add(k.block(.012, .120, .030, .003), "team", m, at="_mast", local=c @ tr(.090 * s, .030, -.028), ao=False, flat=True)
        for e in (1, -1):
            b.add(vm.ellipsoid(.008, .008, .005, 8, 4), BRASS, m, at="_mast", local=c @ tr(.080 * s, .124 * e, .091))
    # Front: the screen with its song as a waveform, over two dials and a rank plate.
    b.add(k.block(.150, .118, .018, .006), PAINT, m, at="_mast", local=c @ tr(0, .038, .080), color=INKY, flat=True)
    for i, h in enumerate((.018, .042, .074, .034, .090, .052, .080, .028, .014)):
        b.add(k.bar(.0085, h, .008), "tint", m, at="_mast", local=c @ tr(-.056 + .014 * i, .038, .091), ao=False, flat=True)
    for x in (-.052, -.012):
        b.add(vm.cylinder(.0165, .0140, .016, 12, .002), BRASS, m, at="_mast", local=c @ tr(x, -.062, .078) @ rot(x=90))
        b.add(k.bar(.004, .014, .004), MATTE, m, at="_mast", local=c @ tr(x, -.062, .095) @ rot(z=40 if x < -.03 else -25), color=INKY, flat=True)
    for i in range(3):
        b.add(k.bar(.042, .0085, .006), BRASS, m, at="_mast", local=c @ tr(.044, -.048 - .015 * i, .081), flat=True)
    # Back: the loudspeaker, its cone in rings.
    q = c @ tr(0, .004, -.080) @ rot(x=-90)
    b.add(vm.lathe([(.082, -.006), (.084, .010), (.076, .014), (.070, .008)], 24, False, False), BRASS_INK, m, at="_mast", local=q)
    b.add(vm.lathe([(.071, .009), (.062, .013), (.055, .004), (.026, -.014), (.0, -.015)], 24, False, True), MATTE, m, at="_mast", local=q, color=k.fade("1D2628", "4A5A58", -.014, .010, 1), ao=False)
    b.add(vm.ellipsoid(.024, .014, .024, 12, 6), "tint", m, at="_mast", local=q @ tr(0, -.010, 0), ao=False)


def mast(b, m, crown):
    b.add(vm.cylinder(.030, .030, .245, 12), MATTE, m, at="_mast", local=tr(0, .20, 0), color=IRON)
    for y in (.262, .312, .362):
        b.add(vm.torus(.034, .0110, 18, 6), "tint", m, at="_mast", local=tr(0, y, 0), ao=False)
    lattice(b, m, .215, .440, .094, .080, 1, .0140)
    voice_box(b, m)
    for s in (1, -1):
        horn(b, m, s)
    # Ceramic insulators with coils between them.
    b.add(vm.cylinder(.034, .032, .33, 12), MATTE, m, at="_mast", local=tr(0, .69, 0), color=IRON)
    b.add(vm.lathe([(.074, .696), (.078, .706), (.062, .726), (.040, .732)], 20, False, False), PAINT, m, at="_mast", color=IRON)
    for i in range(5):
        r, y = .070 - .0035 * i, .752 + .056 * i
        b.add(vm.lathe([(.034, y - .010), (r - .006, y - .012), (r, y - .004), (r - .010, y + .010), (.036, y + .018)], 20, False, False), PAINT, m, at="_mast", color=CREAM)
        if i < 4:
            b.add(vm.torus(.040, .0095, 18, 6), "tint", m, at="_mast", local=tr(0, y + .030, 0), ao=False)
    # The yardarm and its brace.
    b.add(vm.lathe([(.040, .996), (.062, 1.004), (.064, 1.060), (.050, 1.072), (.036, 1.074)], 18, False, False), PAINT, m, at="_mast", color=GREEN)
    b.add(vm.tube([(-.262, 1.034, 0), (-.13, 1.034, 0), (0, 1.034, 0), (.13, 1.034, 0), (.262, 1.034, 0)], .015, 8, [.010, .014, .018, .014, .010]), PAINT, m, at="_mast", color=CREAM)
    for s in (1, -1):
        b.add(vm.ellipsoid(.018, .018, .018, 10, 6), BRASS_INK, m, at="_mast", local=tr(.268 * s, 1.034, 0))
        b.add(vm.tube([(.190 * s, 1.040, 0), (.10 * s, 1.104, 0), (.036 * s, 1.150, 0)], .0065, 5), MATTE, m, at="_mast", color=IRON)
        b.add(vm.torus(.020, .0055, 10, 4), BRASS, m, at="_mast", local=tr(.236 * s, 1.034, 0) @ rot(z=90))
    # Telescoping neck: the team light again, then the stalk that stretches with the crown.
    b.add(vm.lathe([(.040, 1.070), (.048, 1.080), (.048, 1.205), (.056, 1.212), (.056, 1.240), (.044, 1.248), (.030, 1.248)], 18, False, False), PAINT, m, at="_mast", color=GREEN)
    b.add(vm.band(1.112, 1.178, .055, .055, 2.0, .012, 22), "team", m, at="_mast", ao=False)
    for y in (1.106, 1.184):
        b.add(vm.torus(.052, .0070, 20, 5), MATTE, m, at="_mast", local=tr(0, y, 0), color=CREAM)
    b.add(vm.loft([(1.23, .031, .031, 2), (1.29, .031, .031, 2), (1.35, .031, .031, 2), (1.42, .031, .031, 2)], 12, cap0=None, cap1=None), PAINT,
          lambda co: {m: 1.0 - smoothstep(1.24, 1.36, co[1]), crown: smoothstep(1.24, 1.36, co[1])}, at="_mast", color=CREAM)


# ------------------------------------------------------------------ crown

def mic(b, c):
    # The cup the microphone stands in, with the petals' hinge ring round it.
    b.add(vm.lathe([(.034, -.170), (.050, -.160), (.066, -.128), (.094, -.092), (.100, -.074), (.088, -.062), (.060, -.066)], 22, True, True), PAINT, c, at="_crown", color=GREEN)
    b.add(vm.torus(.097, .0085, 24, 5), BRASS_INK, c, at="_crown", local=tr(0, -.078, 0))
    b.add(vm.ellipsoid(.086, .104, .086, 18, 12), NODE, c, at="_crown", local=tr(0, .012, 0), ao=False)
    # Cage: eight ribs, a broad band and a cap.
    for i in range(8):
        a = 45 * i + 22.5
        arc = [polar(a, .104 * math.cos(math.radians(t)), .012 + .122 * math.sin(math.radians(t))) for t in (-46, -24, 0, 24, 48, 72)]
        b.add(vm.tube(arc, .0068, 5), BRASS, c, at="_crown")
    b.add(vm.band(-.002, .026, .114, .114, 2.0, .014, 24), BRASS_INK, c, at="_crown")
    b.add(vm.lathe([(.042, .118), (.044, .130), (.028, .146), (.013, .154), (.011, .19)], 16, True, True), BRASS_INK, c, at="_crown")
    # A short whip with two crossbars and a lamp on top.
    b.add(vm.tube([(0, .18, 0), (0, .27, 0), (0, .36, 0)], .0085, 6, [.010, .008, .006]), PAINT, c, at="_crown", color=CREAM)
    for y, w, a in ((.262, .050, 0), (.312, .036, 90)):
        b.add(vm.tube([(-w, y, 0), (0, y, 0), (w, y, 0)], .0058, 5), BRASS, c, at="_crown", local=rot(y=a))
    b.add(vm.ellipsoid(.017, .021, .017, 10, 6), NODE, c, at="_crown", local=tr(0, .374, 0), ao=False)


def petal_r(a):
    """The dish's reach at angle a (0 outward): a petal, narrow at the hinge."""
    return .240 + .040 * math.cos(a) - .012 * math.cos(2 * a) + .006 * math.cos(3 * a)


def dish_at(a, t, lift=0.0):
    r = petal_r(a) * t
    return Vector((r * math.sin(a), .072 * (r / .25) ** 2 + lift, r * math.cos(a)))


def dish(up, lift, ts, n=30):
    """One side of the dish as a sheet that faces up (the bowl) or down."""
    bm = bmesh.new()
    rows = [[bm.verts.new(dish_at(2 * math.pi * i / n, t, lift)) for i in range(n)] for t in ts]
    mid = bm.verts.new((0, lift, 0))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((mid, rows[0][i], rows[0][j]))
        for a, c in zip(rows, rows[1:]):
            bm.faces.new((a[i], c[i], c[j], a[j]))
    bm.normal_update()
    if (sum(f.normal.y for f in bm.faces) > 0) != up:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def petal(b, name):
    p = b.bone(name)
    d = tr(0, .12, .24) @ rot(x=40)
    pale, mint, plum = k.srgb("EEF3E6"), k.srgb("A9D9C6"), k.srgb("6E52A8")

    def bowl(co):
        t = math.hypot(co[0], co[2]) / petal_r(math.atan2(co[0], co[2]))
        c = plum + (mint - plum) * smoothstep(.16, .42, t)
        return tuple(c + (pale - c) * smoothstep(.45, .92, t))
    b.add(dish(True, .004, (.14, .28, .44, .60, .78, .97)), MATTE, p, at=name, local=d, color=bowl)
    b.add(dish(False, -.012, (.25, .5, .75, 1.0)), PAINT, p, at=name, local=d, color=GREEN)
    # Lit rim, following the petal.
    n = 36
    rim = [dish_at(2 * math.pi * i / n, 1.0) for i in range(n)]
    b.add(k.sweep(rim, (0, 1, 0), k.ring_pts(.0135, .0105, 6), True), "tint", p, at=name, local=d, ao=False)
    # Panel seams in the bowl, ribs and a hoop on the back.
    for i in range(10):
        a = 2 * math.pi * (i + .5) / 10
        b.add(vm.tube([dish_at(a, t, .004) for t in (.30, .55, .76, .95)], .0034, 4), MATTE, p, at=name, local=d, color=DEEP)
    for i in range(6):
        a = 2 * math.pi * i / 6
        b.add(vm.tube([dish_at(a, t, y) for t, y in ((.12, -.040), (.45, -.032), (.96, -.016))], .010, 5, [.013, .011, .006]), PAINT, p, at=name, local=d, color=CREAM)
    b.add(k.sweep([dish_at(2 * math.pi * i / 24, .62, -.022) for i in range(24)], (0, 1, 0), k.ring_pts(.0065, .0065, 4), True), MATTE, p, at=name, local=d, color=CREAM)
    # Feed horn on a tripod.
    for i in range(3):
        a = 2 * math.pi * (i + .5) / 3
        b.add(vm.tube([dish_at(a, .58, .004), Vector((.018 * math.sin(a), .128, .018 * math.cos(a)))], .0055, 5), MATTE, p, at=name, local=d, color=IRON)
    b.add(vm.lathe([(.016, .150), (.020, .140), (.022, .120), (.034, .098), (.026, .098), (.0, .108)], 14, True, True), BRASS_INK, p, at=name, local=d)
    b.add(vm.ellipsoid(.015, .013, .015, 10, 6), "tint", p, at=name, local=d @ tr(0, .156, 0), ao=False)
    b.add(vm.lathe([(.030, .006), (.026, .016), (.0, .020)], 14, False, True), BRASS, p, at=name, local=d)
    # Hub, yoke and piston from the hinge ring.
    b.add(vm.cylinder(.050, .040, .044, 16, .005), PAINT, p, at=name, local=d @ tr(0, -.056, 0), color=IRON)
    for s in (1, -1):
        b.add(k.sweep([(.034 * s, -.088, .098), (.036 * s, -.050, .162), (.038 * s, .028, .222), (.030 * s, .076, .264)], (1, 0, 0),
                      [k.chamfered(.014, w, .003) for w in (.030, .038, .034, .024)]), PAINT, p, at=name, color=CREAM, flat=True)
    b.add(vm.cylinder(.020, .020, .104, 12, .003), BRASS_INK, p, at=name, local=tr(.052, -.082, .102) @ rot(z=90))
    b.add(vm.tube([(0, -.082, .104), (0, -.020, .172)], .014, 8), MATTE, p, at=name, color=IRON)
    b.add(vm.tube([(0, -.030, .162), (0, .058, .256)], .0085, 6), BRASS, p, at=name)


# ------------------------------------------------------------------ flags, trunk

def flag(b, bone, name, s, top, nx, ny, paint):
    """A signal flag on its halyard, flying to side s: paint(u, v) names the
    color of each little triangle, so every edge in the pattern is sharp."""
    w, h = .150, .112

    def at(u, v, off):
        z = .016 * math.sin(u * 5.2 + top * 9) * (.35 + u) + .010 * v * u - .020 * u
        return Vector((s * (.010 + u * w), top - v * h - .012 * u * u, z + off))
    groups = {}
    for side in (1, -1):
        for i in range(nx):
            for j in range(ny):
                u0, u1, v0, v1 = i / nx, (i + 1) / nx, j / ny, (j + 1) / ny
                for t in (((u0, v0), (u1, v0), (u1, v1)), ((u0, v0), (u1, v1), (u0, v1))):
                    c = paint(sum(q[0] for q in t) / 3, sum(q[1] for q in t) / 3)
                    groups.setdefault((c, side), []).append(t)
    for (c, side), tris in groups.items():
        bm, seen = bmesh.new(), {}
        for t in tris:
            f = bm.faces.new([seen.setdefault(q, None) or seen.__setitem__(q, bm.verts.new(at(*q, .0035 * side))) or seen[q] for q in t])
            f.normal_update()
            if f.normal.z * side < 0:
                f.normal_flip()
        b.add(bm, MATTE, bone, at=name, color=c)
    edge = [at(i / 6, 0, 0) for i in range(7)] + [at(1, j / 3, 0) for j in range(1, 4)] + [at(i / 6, 1, 0) for i in range(5, -1, -1)]
    b.add(vm.tube(edge, .0062, 4), MATTE, bone, at=name, color=CORD)


def flags(b):
    V, W, G, N = VIOLET, CREAM, GOLD, GREEN
    sets = {"_flags_l": [(4, 5, lambda u, v: (V, W, G, W, V)[int(v * 5)]), (4, 3, lambda u, v: W if u < .5 else V), (4, 4, lambda u, v: G if u < v else V)],
            "_flags_r": [(5, 5, lambda u, v: G if int(u * 5) == 2 or int(v * 5) == 2 else V), (4, 4, lambda u, v: V if (u < .5) == (v < .5) else W),
                         (5, 5, lambda u, v: N if .2 < u < .8 and .2 < v < .8 else W)]}
    for name, three in sets.items():
        s = 1 if name.endswith("l") else -1
        f = b.bone(name)
        b.add(vm.tube([(0, .0, 0), (0, -.14, .002), (0, -.28, 0), (0, -.435, 0)], .0055, 5), MATTE, f, at=name, color=CORD)
        for i, (nx, ny, paint) in enumerate(three):
            flag(b, f, name, s, -.034 - .128 * i, nx, ny, paint)
        b.add(vm.lathe([(.0, -.480), (.013, -.468), (.015, -.448), (.006, -.430), (.0, -.428)], 10, True, True), BRASS_INK, f, at=name)


def trunk(b):
    """The cut trunk cable, trailing between the two rear fins on the right."""
    turn = rot(y=60)
    t = b.bone("_trunk")
    b.add(vm.cylinder(.034, .030, .040, 14, .004), BRASS_INK, t, at="_trunk", local=turn @ rot(x=-80) @ tr(0, -.012, 0))
    path = [(0, .004, -.02), (.004, .010, -.075), (.012, -.012, -.135), (.022, -.062, -.180), (.030, -.120, -.215), (.034, -.150, -.265), (.032, -.140, -.318)]
    b.add(vm.tube(path, .019, 9), PAINT, t, at="_trunk", local=turn, color=flat("5B4A86"))
    for i, j, u in ((1, 2, .3), (2, 3, .5), (3, 4, .6), (4, 5, .5)):
        p, q = Vector(path[i]), Vector(path[j])
        m = turn @ tr(*p.lerp(q, u)) @ (q - p).to_track_quat('Y', 'Z').to_matrix().to_4x4()
        b.add(vm.torus(.0205, .0055, 12, 4), MATTE, t, at="_trunk", local=m, color=CREAM)
    e, d = Vector(path[-1]), Vector(path[-1]) - Vector(path[-2])
    m = turn @ tr(*e) @ d.to_track_quat('Y', 'Z').to_matrix().to_4x4()
    b.add(vm.lathe([(.022, -.030), (.030, -.012), (.036, .012), (.036, .046), (.028, .052), (.026, .040), (.0, .038)], 14, True, True), PAINT, t, at="_trunk", local=m, color=CREAM)
    b.add(vm.torus(.0365, .0055, 14, 4), BRASS, t, at="_trunk", local=m @ tr(0, .020, 0))
    for i in range(3):
        b.add(vm.cylinder(.0052, .0045, .040, 6), BRASS, t, at="_trunk", local=m @ tr(*polar(120 * i, .014, .036)))


def build(b: vm.Build):
    m, c = b.bone("_mast"), b.bone("_crown")
    for p in ("0", "_rings[0]", "_rings[1]", "_rings[2]"):
        b.keep_part(p)
    pod(b, m)
    mast(b, m, c)
    mic(b, c)
    for i in range(3):
        petal(b, "_petals[%d]" % i)
    flags(b)
    trunk(b)
