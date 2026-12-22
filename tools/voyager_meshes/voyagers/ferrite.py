"""Ferrite, Engage (Kestrel): an iron seam that pulled itself together.

Made by Opus 5.6 (Dec 2026): a golem of cut boulders, every one striped with
the layers of the seam he came from (rust, gray hematite, ochre). The stones
do not touch: his core burns in the gaps, at the elbows and knees and between
the six chest plates, which are pieces of one broken slab round his heart.
He has the long stone face of a carved idol and a beard of iron filings that
stands toward the magnet. The fingers of his fists are cast ingots. From the
miners he has the horseshoe magnet with its copper windings, a chain harness,
two marker lamps, a claim tag, and the drill bit that woke him, still stuck in
his right shoulder where it snapped.
"""

import itertools
import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

INKED = "rgb:FFFFFF+ink"     # painted per vertex, like the next three
PLAIN = "rgb:FFFFFF"
METAL = "rgb:FFFFFF+metal"
STEELY = "rgb:FFFFFF+metal+ink"
SEAM = "var:_seam_mat"

DARK = "37302E"
BLACK = "1E1917"
STEEL = "B7B9BC"
IRON = "7C7D84"
YELLOW = "D09A34"
COPPER = "C0713F"
CREAM = "E6DCC6"

# What the stones are made of: (body, thick layer, thin layer, chipped edge, dust on top).
RUST = ("A2502F", "5A5762", "D09A50", "DDA27A", "C98658")
HEMATITE = ("5C5964", "8E4629", "B9793F", "A5A3AE", "85818C")


def tone(h):
    c = tuple(k.srgb(h))
    return lambda co: c


class Rock:
    """A boulder: flat faces cut round radii `r`, crossed by a layer or two of
    the seam that tilt a little. Extra faces are (normal, distance) pairs."""

    def __init__(self, seed, r, faces=13, rough=.16, extra=(), tilt=14, w=.008, of=RUST, layers=1):
        rng = np.random.default_rng(seed)
        i = np.arange(faces) + .5
        phi, th = np.arccos(1 - 2 * i / faces), math.pi * (1 + 5 ** .5) * i + rng.uniform(0, 6.28)
        d = np.stack([np.cos(th) * np.sin(phi), np.cos(phi), np.sin(th) * np.sin(phi)], -1) + rng.normal(0, .20, (faces, 3))
        d /= np.linalg.norm(d, axis=1)[:, None]
        reach = np.linalg.norm(d * np.array(r, float), axis=1) * (1 - rng.uniform(0, rough, faces))
        for n, c in extra:
            n = np.array(n, float)
            d = np.vstack([d, n / np.linalg.norm(n)])
            reach = np.append(reach, c)
        self.d, self.reach, self.w = d, reach, w
        self.body, self.thick, self.thin, self.chip, self.dust = (k.srgb(c) for c in of)
        self.shade = rng.uniform(.84, 1.12, len(d))  # every face takes the light a little differently
        self.axis = (rot(x=rng.uniform(-tilt, tilt), z=rng.uniform(-tilt, tilt)) @ Vector((0, 1, 0))).normalized()
        self.bands = seam(rng, r[1], layers)

    def corners(self):
        out = []
        for a in itertools.combinations(range(len(self.d)), 3):
            m = self.d[list(a)]
            if abs(np.linalg.det(m)) < .02:
                continue
            p = np.linalg.solve(m, self.reach[list(a)])
            if (self.d @ p <= self.reach + 1e-5).all():
                out.append(tuple(p))
        return out

    def mesh(self):
        return stripe(k.shard(self.corners(), self.w), self.axis, self.bands)

    def color(self, co):
        e = self.reach - self.d @ np.array(co)
        i = int(e.argmin())
        band = layer(self.bands, co.dot(self.axis))
        c = self.body if band is None else (self.thick, self.thin)[band]
        c = c + (self.dust - c) * .45 * max(0.0, self.d[i][1]) ** 2
        c = c * self.shade[i]
        # The edges are chipped lighter.
        c = c + (self.chip - c) * .45 * (1 - vm.smoothstep(.002, .010, float(np.sort(e)[1])))
        return tuple(np.clip(c, 0, 1))

    def on(self, direction, lift=0.0):
        """Where a ray from the middle leaves the stone, and that face's normal."""
        v = np.array(direction, float)
        v /= np.linalg.norm(v)
        s = self.d @ v
        t = np.where(s > 1e-6, self.reach / np.maximum(s, 1e-6), 9e9)
        i = int(t.argmin())
        n = Vector(self.d[i])
        return Vector(v * t[i]) + n * lift, n


def seam(rng, half, pairs):
    """Up to two pairs of layers across a stone: a thick one with a thin one beside it."""
    out = []
    for c in ((), (rng.uniform(-.30, .35),), (rng.uniform(-.55, -.25), rng.uniform(.20, .55)))[pairs]:
        y, h = c * half, rng.uniform(.016, .034)
        out.append((y, y + h, 0))
        gap = rng.uniform(.010, .020)
        out.append((y + h + gap, y + h + gap + .009, 1))
    return out


def layer(bands, y):
    """Which layer runs at height y: 0 thick, 1 thin, None between them."""
    for a, b, i in bands:
        if a <= y < b:
            return i
    return None


def stripe(bm, axis, bands):
    """Cuts a shape along its layers, so the paint changes in a clean line."""
    ys = [v.co.dot(axis) for v in bm.verts]
    lo, hi = min(ys) + .004, max(ys) - .004
    for y in (y for a, b, _ in bands for y in (a, b)):
        if lo < y < hi:
            for e in (-.0008, .0008):
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5, plane_co=axis * (y + e), plane_no=axis)
    return bm


class Pen:
    """Adds painted pieces to one node of the rig, on that node's bone or another."""

    def __init__(self, b, at, bone=None):
        self.b, self.at, self.bone = b, at, b.bone(at) if bone is None else bone

    def __call__(self, bm, color, local=None, role=PLAIN, flat=False, ao=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=ao, flat=flat, color=tone(color) if isinstance(color, str) else color)

    def lit(self, bm, role, local=None, flat=True):
        self.b.add(bm, role, self.bone, at=self.at, local=local, ao=False, flat=flat)

    def rock(self, r, local=None):
        self(r.mesh(), r.color, local, INKED, True)
        return r

    def bolts(self, spots, r=.013, color=STEEL, local=None):
        self(vm.merge(*[vm.moved(vm.ellipsoid(r, r, r, 5, 3), tr(*p)) for p in spots]), color, local, METAL)

    def joint(self, rx, ry, rz, local, at=.0):
        """Dark rock between two stones, the core showing through in a line."""
        self(vm.ellipsoid(rx, ry, rz, 10, 7), BLACK, local)
        f = math.sqrt(1 - at * at) * 1.02
        loop = [(rx * f * math.cos(a), ry * (at + .16 * math.sin(a * 3 + rx * 90)), rz * f * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 15)]
        self.lit(vm.tube(loop, .010, 4), SEAM, local, False)

    def crack(self, r, dirs, local=None, thick=.007):
        """A glowing fissure over a rock through the given directions."""
        pts = []
        for a, c in zip(dirs, dirs[1:]):
            for i in range(4):
                pts.append(r.on(Vector(a).lerp(Vector(c), i / 4), .001)[0])
        pts.append(r.on(dirs[-1], .001)[0])
        n = len(pts) - 1
        self.lit(vm.tube(pts, thick, 4, [thick * (1.15 - .85 * abs(2 * i / n - .7) / 1.3) for i in range(n + 1)]), SEAM, local, False)


def spike(length, r, sides=4, bend=.0):
    """An iron needle along +Y."""
    bm = bmesh.new()
    turn = [2 * math.pi * i / sides for i in range(sides)]
    low, mid = ([bm.verts.new((q * math.cos(a), y, q * math.sin(a) + z)) for a in turn] for q, y, z in ((r, 0, 0), (r * .62, length * .55, bend * .35)))
    tip = bm.verts.new((0, length, bend))
    bm.faces.new(low)
    for i in range(sides):
        j = (i + 1) % sides
        bm.faces.new((low[i], mid[i], mid[j], low[j]))
        bm.faces.new((mid[i], tip, mid[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def aim(p, d):
    """Places a piece built along +Y at p, pointing along d."""
    return tr(*p) @ Vector(d).to_track_quat('Y', 'Z').to_matrix().to_4x4()


def chain(p, path, size=.026, wire=.0085, color=STEEL, local=None):
    """Links along a path of points."""
    pts = [Vector(q) for q in path]
    run = [0.0]
    for a, c in zip(pts, pts[1:]):
        run.append(run[-1] + (c - a).length)
    n = max(2, round(run[-1] / (size * 1.75)))
    links = []
    for i in range(n):
        s = run[-1] * (i + .5) / n
        j = max(j for j in range(len(run) - 1) if run[j] <= s)
        q = pts[j].lerp(pts[j + 1], (s - run[j]) / (run[j + 1] - run[j]))
        m = aim(q, pts[j + 1] - pts[j]) @ rot(y=90 * (i % 2) + 45) @ rot(x=90)
        links.append(vm.moved(vm.moved(vm.torus(size * .72, wire, 8, 3), vm.scl(.82, 1, 1.45)), m))
    p(vm.merge(*links), color, local, METAL)


# ---------------------------------------------------------------- body

EDGE = {  # the broken slab on his chest: shared corners, in torso space
    "a": (-.265, .085), "b": (-.105, .050), "c": (.095, .062), "d": (.265, .085),
    "e": (-.365, .325), "f": (-.150, .300), "g": (.158, .292), "h": (.365, .335),
    "i": (-.330, .560), "j": (-.165, .590), "k": (.150, .585), "l": (.335, .565),
    "ab": (-.180, .058), "cd": (.185, .052), "ef": (-.255, .290), "gh": (.262, .322), "bf": (-.120, .185), "cg": (.138, .170),
    "ae": (-.335, .205), "dh": (.330, .195), "ei": (-.372, .450), "hl": (.374, .460), "fj": (-.176, .440), "gk": (.170, .430), "fg": (.010, .312), "jk": (.0, .604),
}
SLAB = ["a ab b bf f ef e ae", "b c cg g fg f bf", "c cd d dh h gh g cg", "e ef f fj j i ei", "f fg g gk k jk j fj", "g gh h hl l k gk"]


def bulge(x):
    """How far forward the chest plates sit at x."""
    return .232 - .85 * max(0.0, abs(x) - .10) ** 2


def chest(b):
    t = b.bone("torso")
    p = Pen(b, "torso")
    # The dark body inside the stones.
    pts = []
    for y, x, f, g in ((-.02, .22, .14, .13), (.10, .27, .165, .155), (.42, .335, .165, .165), (.60, .32, .150, .165), (.715, .17, .10, .13)):
        pts += [(s * x, y, z) for s in (-1, 1) for z in (f * .55, -g * .55)] + [(s * x * .72, y, z) for s in (-1, 1) for z in (f, -g)]
    b.add(k.shard(pts, .012), "hull+ink", t, at="torso", flat=True)
    # The light behind the chest slab.
    glow = []
    for q in "a ab b c cd d dh h hl l k jk j i ei e ae".split():
        x, y = EDGE[q]
        x, y = x * .95, .33 + (y - .33) * .95
        glow += [(x, y, bulge(x) - .045), (x, y, bulge(x) - .10)]
    p.lit(k.shard(glow, 0), SEAM)
    rng = np.random.default_rng(5)
    axis = (rot(z=13, x=4) @ Vector((0, 1, 0))).normalized()  # the same layers run through all six pieces
    bands = [(.135, .168, 0), (.182, .191, 1), (.505, .545, 0)]
    colors = [k.srgb(c) for c in RUST]

    def paint(m, shade):
        def fn(co):
            q = m @ co
            i = layer(bands, q.dot(axis))
            c = colors[0 if i is None else i + 1] * shade
            return tuple(np.clip(c + (colors[4] - c) * .35 * vm.smoothstep(.30, .62, q.y), 0, 1))
        return fn
    for i, names in enumerate(SLAB):
        name = "_plates[%d]" % i
        o = [Vector(EDGE[q]) for q in names.split()]
        mid = sum(o, Vector((0, 0))) / len(o)
        o = [mid + (q - mid) * (1 - .0095 / max(.02, (q - mid).length)) for q in o]
        if i == 4:
            bm = heart_ring(o)
        else:
            q = [(x, y, bulge(x) - .055) for x, y in o] + [(x, y, bulge(x) - .010) for x, y in o]
            for x, y in o:
                s = rng.uniform(.62, .84)
                x, y = lerp(mid.x, x, s), lerp(mid.y, y, s)
                q.append((x, y, bulge(x) + rng.uniform(.022, .046)))
            bm = k.shard(q, .006)
        stripe(bm, axis, bands)
        m = b.mat(name).inverted() @ b.mat("torso")
        vm.moved(bm, m)
        Pen(b, name)(bm, paint(m.inverted(), (.96, .88, 1.0, 1.04, 1.0, .94)[i]), None, INKED, True)
    # The heart: a cut lodestone, held by six iron studs.
    h = tr(0, .44, .222)
    p.lit(vm.merge(k.shard(Rock(90, (.096, .096, .075), 26, .04).corners(), .004)), "var:_core_mat", h)
    for a in (38, 90, 142, 218, 270, 322):
        p(k.shard([(x, y, z) for y, z, w in ((.138, .026, .020), (.128, .064, .015), (.090, .070, .010), (.092, .030, .014)) for x in (-w, w)], .004), IRON, h @ rot(z=a), METAL, True)
    # Ribs on his sides and three slabs down his back.
    for s in (-1, 1):
        p.rock(Rock(61 + s, (.075, .200, .125), 12, of=HEMATITE, layers=0), tr(.305 * s, .30, -.03) @ rot(z=-9 * s))
    p.rock(Rock(70, (.170, .155, .075), 13, extra=[((0, 0, -1), .062)]), tr(-.165, .245, -.165) @ rot(z=7))
    p.rock(Rock(73, (.165, .165, .075), 13, extra=[((0, 0, -1), .060)]), tr(.170, .235, -.165) @ rot(z=-6))
    for s in (-1, 1):  # the ridge of his back, under the magnet
        p.rock(Rock(80 + s, (.170, .105, .120), 12, of=HEMATITE, layers=0), tr(.165 * s, .645, -.085) @ rot(z=-18 * s))
    # Hackles: filings standing up toward the magnet.
    rng = np.random.default_rng(3)
    spikes = []
    for i in range(22):
        a = lerp(-1.25, 1.25, i / 21) + rng.uniform(-.04, .04)
        q = (.205 * math.sin(a), .665 + .055 * math.cos(a), -.055 - .085 * math.cos(a) + rng.uniform(-.02, .02))
        d = (math.sin(a) * .85, 1.0, -.55 + rng.uniform(-.12, .12))
        spikes.append(vm.moved(spike(rng.uniform(.085, .150), .0125, 4, -.012), aim(q, d)))
    p(vm.merge(*spikes), k.fade("3C3B42", "A9ABB3", .70, .86, 1), None, METAL)


def heart_ring(o):
    """The middle plate: a stone ring round the heart."""
    c = Vector((0, .44))
    n = 14
    bm = bmesh.new()
    loops = []
    outer = []
    for i in range(n):  # the outline, by angle round the heart
        a = 2 * math.pi * i / n
        d = Vector((math.cos(a), math.sin(a)))
        best = .3
        for u, v in zip(o, o[1:] + o[:1]):
            e = v - u
            det = d.x * -e.y + d.y * e.x
            if abs(det) > 1e-9:
                w = u - c
                t = (w.x * -e.y + w.y * e.x) / det
                s = (d.x * w.y - d.y * w.x) / det
                if t > 0 and -.001 <= s <= 1.001:
                    best = min(best, t)
        outer.append((d, best))
    for f, z in ((1.0, -.055), (1.0, .002), (.55, .044), (.10, .050), (0.0, .030), (0.0, -.055)):
        ring = []
        for i, (d, r) in enumerate(outer):
            q = c + d * lerp(.094 + .006 * math.sin(i * 2.4), r, f)
            ring.append(bm.verts.new((q.x, q.y, bulge(q.x) + z + (.006 * math.sin(i * 3.1) if .05 < f < .9 else 0))))
        loops.append(ring)
    for a, e in zip(loops, loops[1:] + loops[:1]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], e[j], e[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return k.bevel(bm, .004)


def harness(b):
    p = Pen(b, "torso")
    # Chains over his shoulders, from eyebolts on the collar to the cradle.
    for s in (-1, 1):
        chain(p, [(.150 * s, .640, .205), (.155 * s, .715, .165), (.150 * s, .765, .06), (.145 * s, .760, -.08), (.130 * s, .700, -.215)], .030, .0095)
        p(k.block(.075, .060, .040, .006), DARK, tr(.150 * s, .605, .178) @ rot(x=-18), INKED, True)
        p(vm.torus(.022, .008, 10, 4), STEEL, tr(.150 * s, .628, .208) @ rot(z=90), METAL)
        p.bolts([(.150 * s + x, .598, .203) for x in (-.024, .024)], .009)
    # The cradle: a riveted plate with saddles for the magnet's legs.
    c = tr(0, .500, -.215)
    p(vm.slab([(-.100, -.150), (.100, -.150), (.130, -.105), (.130, .110), (.075, .185), (-.075, .185), (-.130, .110), (-.130, -.105)], .050, .008, 1), DARK, c, INKED, True)
    p(k.block(.120, .235, .022, .006), YELLOW, c @ tr(0, .005, -.030), INKED, True)
    p.lit(k.block(.062, .170, .016, .004), "team", c @ tr(0, .005, -.040))
    p(vm.merge(*[vm.moved(k.bar(.080, .013, .012), tr(0, y, -.050)) for y in (-.045, .055)]), BLACK, c, PLAIN, True)
    p.bolts([(x, y, -.028) for x in (-.095, .095) for y in (-.095, .100)], .013, STEEL, c)
    for s in (-1, 1):
        p(k.block(.100, .070, .060, .008), DARK, tr(.165 * s, .600, -.232), INKED, True)
        p(k.block(.028, .078, .120, .006), STEEL, tr(.150 * s, .600, -.290), STEELY, True)


def shoulders(b):
    p = Pen(b, "torso")
    big = {}
    for s, seed in ((-1, 104), (1, 117)):
        m = tr(.385 * s, .640, 0) @ rot(z=-8 * s)
        r = p.rock(Rock(seed, (.205, .165, .205), 15, .12, layers=2), m)
        big[s] = (r, m)
        # A smaller stone rides on each, and a marker lamp.
        p.rock(Rock(seed + 1, (.095, .070, .110), 10, .12), m @ tr(-.07 * s, .118, -.075))
        q, n = r.on((.42 * s, .80, .50), .004)
        f = m @ k.place(q, n)
        p(k.block(.135, .088, .024, .006), DARK, f, INKED, True)
        p.lit(k.block(.100, .052, .044, .010), "team", f @ tr(0, 0, .022))
        p(vm.merge(*[vm.moved(k.bar(.011, .080, .058), tr(x, 0, .024)) for x in (-.030, .030)]), STEEL, f, METAL, True)
        p.bolts([(x, y, .012) for x in (-.058, .058) for y in (-.034, .034)], .008, STEEL, f)
    r, m = big[-1]
    p.crack(r, [(-.2, -.35, .9), (-.45, .0, .85), (-.65, -.02, .62), (-.95, .22, .35), (-1, .10, -.1)], m)
    p.crack(r, [(-.45, .0, .85), (-.35, .30, .85)], m, .005)
    # The drill bit that woke him.
    d = m @ aim(r.on((-.45, .85, -.42), .015)[0], (-.62, .95, -.42))
    p(vm.cylinder(.030, .030, .175, 9), IRON, d, METAL)
    helix = [(.036 * math.cos(a), .012 + .150 * a / 12.5, .036 * math.sin(a)) for a in np.linspace(0, 12.5, 26)]
    p(vm.tube(helix, .013, 4), STEEL, d, METAL)
    p(vm.lathe([(.052, .160), (.058, .168), (.058, .222), (.050, .230)], 12), YELLOW, d, INKED)
    p(k.shard([(.034 * math.cos(a), y, .034 * math.sin(a)) for a, y in ((0, .285), (1, .262), (2.1, .300), (3.1, .268), (4.2, .312), (5.2, .275))] + [(.034 * math.cos(a), .225, .034 * math.sin(a)) for a in range(6)], .003), STEEL, d, STEELY, True)
    # On the other side, magnetite grown out of the stone.
    r, m = big[1]
    for v, size, t in (((.62, .72, -.35), .070, 20), ((.85, .42, -.25), .050, 50), ((.40, .92, -.45), .046, 80), ((.92, .30, .30), .038, 10)):
        q, n = r.on(v, .012)
        o = [(size, 0, 0), (-size, 0, 0), (0, size * 1.25, 0), (0, -size, 0), (0, 0, size), (0, 0, -size)]
        p(k.shard(o, size * .07), k.fade("4A4B57", "A3A6B4", -size * .4, size, 1), m @ aim(q, n) @ rot(y=t, z=14), STEELY, True)
    p.crack(r, [(.1, -.30, .95), (.35, .02, .92), (.70, -.10, .70), (.95, .12, .30)], m)


def hips(b):
    p = Pen(b, "hips")
    p.rock(Rock(140, (.265, .150, .190), 14, .10, extra=[((0, 1, 0), .06)]), tr(0, -.055, 0))
    p.rock(Rock(147, (.105, .120, .060), 11, of=HEMATITE), tr(0, -.120, .150) @ rot(x=14))
    # The belt: iron, with a lit bar on every side and a big clasp.
    ring = k.Skin([(-.02, .285, .208), (.075, .285, .208)], 2.8)
    p(vm.band(-.004, .066, .285, .208, 2.8, .030, 28), DARK, None, INKED)
    for y in (.0, .062):
        p(vm.band(y - .006, y + .006, .291, .214, 2.8, .014, 28), IRON, None, METAL)
    for a in (38, 90, 148, 212, 270, 322):
        q, n = ring.around(a, .031, .004)
        p.lit(k.block(.118, .030, .018, .005), "team", k.place(q, n))
    for a in (63, 119, 180, 241, 297):
        q, n = ring.around(a, .031, .004)
        p(k.block(.034, .078, .024, .005), STEEL, k.place(q, n), STEELY, True)
    c = tr(0, .030, .218)
    p(vm.slab([(-.085, -.050), (-.050, -.072), (.050, -.072), (.085, -.050), (.085, .050), (.050, .066), (-.050, .066), (-.085, .050)], .034, .007, 1), YELLOW, c, INKED, True)
    p(k.block(.092, .078, .014, .005), DARK, c @ tr(0, -.002, .020), PLAIN, True)
    # Kestrel's bird, cut from steel.
    p(vm.slab([(0, -.028), (.013, -.004), (.040, .012), (.030, .022), (.008, .014), (0, .026), (-.008, .014), (-.030, .022), (-.040, .012), (-.013, -.004)], .010, 0), CREAM, c @ tr(0, 0, .030), PLAIN, True)
    p.bolts([(x, y, .018) for x in (-.066, .066) for y in (-.036, .034)], .009, STEEL, c)
    p(vm.torus(.026, .009, 10, 4), STEEL, tr(.17, -.012, -.215) @ rot(z=90), METAL)


def loose(b):
    p = Pen(b, "_chain")  # a mooring chain he once pulled out of the rock
    chain(p, [(0, -.012, -.010), (.012, -.12, -.030), (.022, -.26, -.030), (.026, -.375, -.022)], .034, .0110)
    p(vm.tube([(.026, -.375, -.022), (.040, -.400, -.018), (.052, -.418, -.030)], .011, 5), STEEL, None, METAL)
    p = Pen(b, "_tags")  # the miners' claim on him
    p(vm.torus(.018, .006, 10, 4), STEEL, tr(0, -.030, .004) @ rot(z=90), METAL)
    for m, c, w in ((tr(.018, -.100, -.002) @ rot(z=9), IRON, .066), (tr(-.008, -.108, .010) @ rot(z=-5), CREAM, .078)):
        h = .115
        p(vm.slab([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h * .32), (w * .22, h / 2), (-w * .22, h / 2), (-w / 2, h * .32)], .008, .002, 1), c, m, INKED if c == CREAM else METAL, True)
    p(vm.merge(*[vm.moved(k.bar(w, .008, .004), tr(x, y, .005)) for w, x, y in ((.050, 0, .012), (.036, -.007, -.006), (.050, 0, -.024), (.024, -.013, -.041))]), "8A3B25", tr(-.008, -.108, .010) @ rot(z=-5), PLAIN, True)


# ---------------------------------------------------------------- limbs

def legs(b):
    for name, s, seed in (("leg_l", 1, 200), ("leg_r", -1, 230)):
        thigh, shin = b.leg(name, -.44, -.80)
        up, lo = Pen(b, name, thigh), Pen(b, name, shin)
        up.rock(Rock(seed, (.130, .205, .150), 13), tr(.004 * s, -.215, 0))
        up.joint(.084, .085, .088, tr(0, -.440, 0))
        up.rock(Rock(seed + 3, (.092, .096, .058), 10, of=HEMATITE, layers=0), tr(.006 * s, -.420, .118) @ rot(x=-6))
        r = lo.rock(Rock(seed + 5, (.142, .190, .155), 14, layers=2, extra=[((0, 1, 0), .165)]), tr(.008 * s, -.650, .0))
        lo.crack(r, [(.15 * s, .75, .80), (.02 * s, .25, .95), (.35 * s, -.05, .90), (.25 * s, -.55, .85)], tr(.008 * s, -.650, .0), .006)
        # Feet: a heel stone and three blunt toes.
        lo.rock(Rock(seed + 7, (.142, .085, .155), 13, of=HEMATITE, extra=[((0, -1, 0), .060), ((0, 1, 0), .070)]), tr(.008 * s, -.840, -.005))
        for i, (x, w) in enumerate(((-.088, .054), (.006, .060), (.098, .050))):
            lo.rock(Rock(seed + 11 + i, (w, .060, .092), 10, .08, of=HEMATITE, layers=0, extra=[((0, -1, 0), .044)]), tr(x * s, -.856, .150 - .018 * abs(i - 1)) @ rot(y=16 * (i - 1) * s))
        # An iron cuff with a ring, where the mooring chain was.
        if s > 0:
            lo(vm.band(-.755, -.705, .150, .158, 2.4, .022, 16), IRON, tr(.008 * s, 0, 0), STEELY)
            lo(vm.torus(.028, .009, 10, 4), STEEL, tr(.166, -.745, .0) @ rot(x=90), METAL)


def ingot(x, y, z, w=.007):
    """A cast bar: x wide, y deep, z long, narrower on the face (-Y)."""
    pts = []
    for s in (-1, 1):
        for q in (-1, 1):
            pts += [(s * x / 2, y / 2, q * z / 2), (s * x * .36, -y / 2, q * z * .41)]
    return k.shard(pts, w)


def arms(b):
    for name, hand, s, seed in (("arm_l", "hand_l", 1, 300), ("arm_r", "hand_r", -1, 340)):
        upper, fore = b.arm(name, -.30)
        up, lo = Pen(b, name, upper), Pen(b, name, fore)
        up.rock(Rock(seed, (.098, .140, .105), 12), tr(.004 * s, -.160, 0))
        up.joint(.070, .070, .072, tr(.004 * s, -.302, 0))
        up.rock(Rock(seed + 2, (.066, .066, .042), 9, of=HEMATITE, layers=0), tr(.014 * s, -.300, -.080))
        m = tr(.010 * s, -.455, .0)
        r = lo.rock(Rock(seed + 5, (.138, .150, .142), 14, .12, extra=[((0, 1, 0), .130), ((0, -1, 0), .138)]), m)
        lo.crack(r, [(.55 * s, .75, .60), (.70 * s, .25, .65), (.45 * s, -.05, .90), (.62 * s, -.60, .70)], m, .006)
        # The fist: a block of stone with cast ingots for fingers.
        h = Pen(b, hand, fore)
        h.joint(.090, .060, .092, tr(0, .025, 0), .15)
        h.rock(Rock(seed + 9, (.118, .100, .132), 13, .08, of=HEMATITE, extra=[((-s, 0, 0), .095)]), tr(-.012 * s, -.085, 0))
        for i, z in enumerate((.099, .034, -.032, -.095)):
            d = (.0, .008, .006, -.006)[i]
            c = ("8F8F98", "9E9EA6", "94949C", "878790")[i]
            h(ingot(.128, .062, .061), c, tr(.018 * s, -.168 - d, z), STEELY, True)
            h(ingot(.095, .056, .058), c, tr(-.094 * s, -.128 - d, z) @ rot(z=-78 * s), STEELY, True)
        h(ingot(.120, .062, .064), "94949C", tr(-.062 * s, -.070, .138) @ rot(z=-24 * s) @ rot(x=-82), STEELY, True)


# ---------------------------------------------------------------- head

def face(b):
    p = Pen(b, "head")
    up = tr(0, .085, .055)
    skull = Rock(410, (.142, .150, .130), 13, .08, extra=[((0, 0, 1), .098), ((0, -1, 0), .075)])
    p.rock(skull, up)
    # A black hollow with the slit of light in it, a heavy brow over it.
    p(k.block(.215, .070, .030, .008), BLACK, up @ tr(0, .020, .092), PLAIN, True)
    p.lit(k.shard([(x, y, z) for z in (.0, .036) for x, y in ((-.092, .016), (-.080, -.014), (0, -.010), (.080, -.014), (.092, .016), (0, .010))], .003), "core", up @ tr(0, .012, .094))

    def cut(pts, color, w=.007, role=PLAIN):
        p(k.shard(pts, w), color, up, role, True)
    for s in (-1, 1):
        cut([(s * x, y, z) for x, y, z in ((.0, .028, .150), (.0, .074, .140), (.0, .098, .06), (.0, .032, .08), (.128, .052, .112), (.134, .088, .094), (.142, .085, .0), (.146, .045, .0))], k.fade("7E3D25", "C27A4E", .03, .09, 1), .008, INKED)
        # Cheekbones, then the long nose between them.
        cut([(s * x, y, z) for x, y, z in ((.030, -.014, .118), (.125, -.006, .100), (.140, -.020, .02), (.040, -.062, .126), (.120, -.065, .104), (.125, -.070, .02), (.03, -.06, .06), (.03, .0, .06))], k.fade("8A4229", "B4643E", -.06, .0, 1))
    cut([(x, y, z) for x, y, z in ((-.018, -.010, .146), (.018, -.010, .146), (-.034, -.052, .150), (.034, -.052, .150), (-.020, -.044, .184), (.020, -.044, .184), (-.036, -.060, .10), (.036, -.060, .10), (0, -.004, .10))], "B4643E", .005)
    # The jaw and its beard of filings, on their own pivot.
    j = Pen(b, "_jaw")
    m = tr(0, -.020, .072)
    r = Rock(455, (.125, .062, .092), 12, .08, extra=[((0, 1, 0), .036), ((0, 0, 1), .072)])
    j.rock(r, m)
    rng = np.random.default_rng(12)
    spikes = []
    for row, (n, wide, y, z, ln) in enumerate(((9, .108, -.004, .062, .115), (8, .092, -.026, .056, .150), (7, .070, -.040, .034, .165))):
        for i in range(n):
            u = lerp(-1, 1, i / (n - 1))
            q = m @ Vector((wide * u, y + .022 * u * u, z - .045 * u * u))
            d = (u * .60 + rng.uniform(-.06, .06), -1.0, 1.05 - .25 * row - .25 * abs(u))
            spikes.append(vm.moved(spike(ln * (1.10 - .40 * abs(u)) * rng.uniform(.88, 1.12), .0175, 4, -.014), aim(q, d)))
    j(vm.merge(*spikes), k.fade("D2D4DA", "55545E", -.17, -.04, 1), None, METAL)


# ---------------------------------------------------------------- magnet

DIGITS = {"4": [(0, 4, 0, 1.6), (0, 1.6, 2, 1.6), (1.5, 0, 1.5, 4)], "0": [(0, 0, 0, 4), (2, 0, 2, 4), (0, 0, 2, 0), (0, 4, 2, 4)]}


def magnet(b):
    p = Pen(b, "_magnet")
    path = [(-.232, -.125, 0), (-.232, -.06, 0)] + [(.232 * math.sin(a), .232 * math.cos(a), 0) for a in np.radians(np.linspace(-90, 90, 13))] + [(.232, -.06, 0), (.232, -.125, 0)]
    p(k.sweep(path, (0, 0, 1), k.chamfered(.120, .112, .020)), YELLOW, None, INKED, True)
    # Scuffed steel at the crown, the year they met stamped on it.
    crown = [(.233 * math.sin(a), .233 * math.cos(a), 0) for a in np.radians(np.linspace(-27, 27, 7))]
    p(k.sweep(crown, (0, 0, 1), k.chamfered(.136, .128, .022)), DARK, None, INKED, True)
    bars, x = [], 0
    for ch in "40":
        for x0, y0, x1, y1 in DIGITS[ch]:
            n = math.hypot(x1 - x0, y1 - y0)
            bars.append(vm.moved(k.bar((n + .7) * .0165, .0115, .004), tr((x + (x0 + x1) / 2 - 2.6) * .0165, ((y0 + y1) / 2 - 2) * .0165, 0) @ rot(z=math.degrees(math.atan2(y1 - y0, x1 - x0)))))
        x += 3.2
    p(vm.merge(*bars), CREAM, tr(0, .232, -.070) @ rot(y=180), PLAIN, True)
    # Lifting eye.
    p(k.block(.080, .026, .060, .005), STEEL, tr(0, .303, 0), STEELY, True)
    p(vm.torus(.034, .012, 12, 5), STEEL, tr(0, .340, 0) @ rot(x=90), METAL)
    for s in (-1, 1):
        x = .232 * s
        # Copper windings between two flanges.
        for y in (.020, -.105):
            p(k.block(.146, .016, .146, .005), DARK, tr(x, y, 0), INKED, True)
        prof = [(.070, -.097)]
        for i in range(5):
            y = -.097 + .022 * i
            prof += [(.080, y + .006), (.080, y + .016), (.071, y + .022)]
        p(vm.lathe(prof, 12, False, False), COPPER, tr(x, 0, 0), METAL)
        # Pole shoes: steel jaws round a lit block.
        p.lit(k.block(.118, .085, .118, .010), "var:_pole_mats[%d]" % (0 if s < 0 else 1), tr(x, -.165, 0))
        p(vm.merge(*[vm.moved(k.bar(.026, .100, .026), tr(x + u * .055, -.163, v * .055)) for u in (-1, 1) for v in (-1, 1)]), STEEL, None, METAL, True)
        p(k.block(.142, .024, .142, .006), IRON, tr(x, -.214, 0), STEELY, True)
        # Filings hang off the end.
        rng = np.random.default_rng(9 + s)
        spikes = [vm.moved(spike(rng.uniform(.035, .065), .011), aim((x + .052 * math.cos(a), -.222, .052 * math.sin(a)), (math.cos(a) * .6, -1, math.sin(a) * .6))) for a in np.linspace(0, 5.6, 9)]
        p(vm.merge(*spikes), "8C8E96", None, METAL)
    # The six filings that orbit it: bundles of needles.
    f = b.bone("_filings")
    base = b.path("_filings")
    for i in range(6):
        path = "%s/%d" % (base, i)
        kit = [vm.moved(spike(ln, r, 5), tr(x, y, z) @ rot(x=-90 + t)) for ln, r, x, y, z, t in ((.115, .016, 0, 0, .055, 4), (.080, .011, .018, .012, .035, -10), (.075, .011, -.016, -.010, .045, 14))]
        b.add(vm.merge(*kit), METAL, f, at=path, color=k.fade("6E7078", "D5D8DE", .05, -.05, 2))


def build(b: vm.Build):
    hips(b)
    chest(b)
    shoulders(b)
    harness(b)
    legs(b)
    arms(b)
    face(b)
    magnet(b)
    loose(b)
