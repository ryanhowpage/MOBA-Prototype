"""Higher tier skins: a Voyager's own body with pieces taken off, repainted or
added. See "Higher tier skins" in README.md.

    from skinkit import Skin

    def build(b):
        s = Skin(b, __file__)
        s.body(drop=["cab:head", "tags"])     # the Voyager, in the skin's colors
        s.draft()                             # the approved design's own parts
        s.on("head").add(shape, "FFD62A")     # and what you model

A skin's colors ("swap" in data/voyager_skins.json) work as they do for a basic
skin: painted pieces are swapped here, and named paints (hull, trim, paint2,
rgb:..., parts the model draws itself) in the game, by VoyagerSkins.wear().
"""

import importlib
import json
import math
import os
import sys

import bmesh
import vm
from mathutils.bvhtree import BVHTree
from vm import Matrix, Vector, rot, tr
from voyagers import o6kit as k

HERE = os.path.dirname(os.path.abspath(__file__))
WHITE = "rgb:FFFFFF"


def rgb(h):
    return tuple(int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4))


class Swap:
    """VoyagerSkins.recolor(), for (r, g, b) in sRGB."""

    def __init__(self, rows):
        self.rows = [(self.place(rgb(a)), max(max(rgb(a)), .02), rgb(c)) for a, c in rows.items()]

    @staticmethod
    def place(c):
        m = max(max(c), .02)
        return (c[0] / m, c[1] / m, c[2] / m, m ** .8 * .75)

    def __call__(self, c):
        if not self.rows:
            return c
        p, out, total = self.place(c), [0.0, 0.0, 0.0], 0.0
        for at, v, to in self.rows:
            w = 1.0 / (sum((x - y) ** 2 for x, y in zip(p, at)) + .0004) ** 2
            for i in range(3):
                out[i] += to[i] * w * min(max(c) / v, 1.5)
            total += w
        return tuple(min(x / total, 1.0) for x in out)


class Skin:
    def __init__(self, b, file, form=1):
        self.b, self.form = b, form
        self.id = os.path.splitext(os.path.basename(file))[0]
        with open(os.path.join(HERE, "../../data/voyager_skins.json"), encoding="utf-8") as f:
            self.entry = json.load(f)["skins"][self.id]
        self.voyager = self.entry["voyager"]
        self.swap = Swap(self.entry.get("swap%d" % form, self.entry.get("swap", {})))
        path = os.path.join(HERE, "skins/designs", self.id + ("_%d" % form if self.entry["tier"] == 4 else "") + ".json")
        with open(path, encoding="utf-8") as f:
            self.design = json.load(f)
        with open(os.path.join(HERE, "skins/designs/hang.json"), encoding="utf-8") as f:
            hang = json.load(f).get(self.id, {})
        # Part number -> the pivots of entities/models/skins/<skin>.gd it swings on (left and right for a mirrored one).
        self.hang = {i: pivot.split("|") for pivot, parts in hang.get(str(form), hang).items() if isinstance(parts, list) for i in parts}

    # ---------------------------------------------------------------- the Voyager's own pieces
    def body(self, drop=(), keep=None, change=None):
        """Builds the Voyager's default body. `drop` and `keep` list pieces as
        pieces.py names them: "cab" (everything that function adds), "cab@head"
        (what it hangs on that node), "@head", or a piece's number. What the
        design hides is dropped as well. `change(p)`
        may edit a piece ("role", "color") or return False to drop it."""
        mod = importlib.import_module("voyagers." + self.voyager)
        b, first, add = self.b, len(self.b.pieces), self.b.add
        here = os.path.abspath(mod.__file__)

        def noted(bm, role, weights, at="", **kw):
            f, by = sys._getframe(1), []
            while f is not None:
                if os.path.abspath(f.f_code.co_filename) == here and not f.f_code.co_name.startswith("__"):
                    by.append((f.f_code.co_name, f.f_lineno))
                f = f.f_back
            add(bm, role, weights, at, **kw)
            b.pieces[-1].update(i=len(b.pieces) - 1 - first, by=[n for n, _ in by], line=by[0][1] if by else 0, node=at)
            return bm

        def positional(bm, role, weights, at="", local=None, ao=True, color=None, flat=False):
            return noted(bm, role, weights, at, local=local, ao=ao, color=color, flat=flat)

        b.add = positional
        try:
            mod.build(b)
        finally:
            del b.add
        paint = self.swap
        off = ["@" + named(n) for n in self.design["hide"]]
        drop = list(drop) + off
        gone = [b.path(n[1:]) for n in drop if isinstance(n, str) and n.startswith("@")]
        b.keep = [q for q in b.keep if not any(q == g or q.startswith(g + "/") for g in gone)]
        kept = []
        for p in b.pieces[first:]:
            if self._named(p, drop) or (keep is not None and not self._named(p, keep)):
                continue
            if p["color"] is not None and p["role"].startswith(WHITE):
                p["color"] = (lambda was: lambda co: paint(tuple(was(co))))(p["color"])
            if change is not None and change(p) is False:
                continue
            kept.append(p)
        b.pieces[first:] = kept
        return kept

    def _named(self, p, names):
        for n in names:
            if isinstance(n, int):
                hit = p["i"] == n
            else:
                fn, _, node = n.partition("@")
                hit = (not fn or fn in p["by"]) and (not node or p["node"] != "" and self.b.path(p["node"]) == self.b.path(node))
            if hit:
                return True
        return False

    # ---------------------------------------------------------------- new pieces
    def on(self, node, weights=None, like=None):
        """Where to add pieces: `node`'s own space, moving with it (and bending
        with its knee or elbow). `like` names another node to place them by:
        s.on("_cape", like="torso") takes torso coordinates and swings with the
        cape's pivot. like="root" takes the place on the standing Voyager."""
        pen = Pen(self.b, node, weights if weights is not None else self.moves(node))
        if like is not None:
            pen.place = self.b.mat(node).inverted() @ (Matrix.Identity(4) if like == "root" else self.b.mat(like))
        return pen

    def moves(self, node):
        path = self.b.path(node)
        for lower, upper in (("shin", "thigh"), ("fore", "upper")):
            for i, bone in enumerate(self.b.bones):
                if bone["path"] == path and bone["kind"] == lower:
                    at = self.b.mat(node).inverted() @ Vector(bone["at"])
                    return vm.split(self.b._bone_index[(path, upper)], i, at.y, .05)
        return self.b.bone(node)

    def draft(self, skip=(), only=None, change=None):
        """Adds the parts of the approved design (designs/<skin id>.json), as
        drawn on its picture. `skip` and `only` pick them by number. Those that
        only dressed the picture (on "root") are left out."""
        for i, p in enumerate(self.design["parts"]):
            if p["on"] == "root" or i in skip or (only is not None and i not in only):
                continue
            if change is not None and change(i, p) is False:
                continue
            self.part(p, self.hang.get(i, ()))

    def bring(self, node, parts=None, shift=(0, 0, 0), held=None):
        """Parts drawn beside the Voyager on "root" (by number, or all of them),
        kept: they move with `node`. For a hand that is raised in the picture,
        `held` is where it was there: its x, y and z axes and its place."""
        was = Matrix([(*row, o) for row, o in zip(zip(*held[:3]), held[3])] + [(0, 0, 0, 1)]) if held else None
        for i, p in enumerate(self.design["parts"]):
            if p["on"] == "root" and (parts is None or i in parts):
                p = dict(p, p=[a + d for a, d in zip(p["p"], shift)])
                self.part(p, [node], was)

    def light(self, node, at, wide, turn=(0, 0, 0), high=.045):
        """A team light on a dark plate, facing back (-Z) before `turn`: for a
        skin whose gear covers the one on the Voyager's own back."""
        m = tr(*at) @ rot(*turn)
        self.on(node).add(vm.moved(k.block(wide + .05, high + .04, .03, .008), m), "20242C", flat=True)
        self.on(node).add(vm.moved(k.block(wide, high, .03, .008), m @ tr(0, 0, -.012)), "team", flat=True)

    def band(self, node, at, r, squash=(1, 1), turn=(0, 0, 0), thick=.02):
        """A hoop of team light, `r` wide, round whatever hides the Voyager's own."""
        m = tr(*at) @ rot(*turn) @ vm.scl(squash[0], 1, squash[1])
        self.on(node).add(vm.moved(vm.torus(r, thick, 24, 6), m), "team")

    def part(self, p, pivots=(), held=None):
        """One part as the designs write them: {on, s: shape, a: sizes, c: color,
        p: place, r: turn, k: scale, mir, ring, at, axis, arc, from, fine: under 1
        for fewer triangles}."""
        at = named(p["on"])
        pivots = [q for q in pivots if q in self.b.joints or at == "root"]
        pens = [self.on(q, like=at) for q in pivots] or [self.on(at)]
        if held is not None:
            pens[0].place = held.inverted()
        scale = p.get("k", 1.0)
        scale = scale if isinstance(scale, list) else [scale] * 3
        r = [math.radians(x) for x in p["r"]]
        # Godot turns Y, then X, then Z.
        turn = Matrix.Rotation(r[1], 4, "Y") @ Matrix.Rotation(r[0], 4, "X") @ Matrix.Rotation(r[2], 4, "Z")
        local = tr(*p["p"]) @ turn @ vm.scl(*scale)
        n = int(p.get("ring", 1))
        arc = float(p.get("arc", 360.0))
        for i in range(n):
            m = local
            if n > 1:
                a = math.radians(p.get("from", 0.0) + arc / (n if arc >= 360.0 else n - 1) * i)
                m = tr(*p.get("at", (0, 0, 0))) @ Matrix.Rotation(a, 4, p.get("axis", "y").upper()) @ local
            for side in (1, -1) if p.get("mir") else (1,):
                m1 = (vm.scl(-1, 1, 1) if side < 0 else Matrix.Identity(4)) @ m
                bm, flat = shape(p["s"], p["a"], p["c"], p.get("fine", 1.0))
                pen = pens[-1 if side < 0 else 0]
                pen.add(vm.moved(bm, m1), p["c"], flat=flat)
                if p["s"] == "cape":
                    pen.add(vm.moved(cape_light(*p["a"]), m1), "team")


def named(node):
    """"_sails.0" as the rig writes it: "_sails[0]"."""
    return "%s[%s]" % tuple(node.split(".")) if "." in node else node


class Pen:
    """Adds pieces to one node. A color is "RRGGBB" and what follows it: m
    metal, g glowing, c clear glass, a a see-through glow, n no outline, b
    brighter than paint.
    Or a function of the point, or any material role ("hull+ink", "team")."""

    def __init__(self, b, at, w):
        self.b, self.at, self.w = b, at, w
        self.place = None

    def add(self, bm, color, local=None, flat=False, ao=True):
        role, paint = look(color)
        if self.place is not None:
            local = self.place @ local if local is not None else self.place
        lit = role.split(":")[0] in ("glow", "glass", "ghost") or role in ("team", "tint", "core") or role.startswith("var:")
        self.b.add(bm, role, self.w, at=self.at, local=local, ao=ao and not lit, flat=flat, color=paint)
        return self

    __call__ = add


def look(color):
    """(material role, vertex paint) of a color as the pens take it."""
    if callable(color):
        return WHITE + "+ink", color
    h = color.split(":")[0]
    hexed = len(h) >= 6 and all(x in "0123456789ABCDEFabcdef" for x in h[:6])
    if not hexed:
        return color, None
    flags, base, c = h[6:], h[:6].upper(), rgb(h[:6])
    for f, kind in (("g", "glow:"), ("a", "ghost:"), ("c", "glass:")):
        if f in flags:
            return kind + base, None
    return WHITE + ("+metal" if "m" in flags else "") + ("+bright" if "b" in flags else "") + ("" if "n" in flags else "+ink"), lambda co: c


def hollow(b):
    """Takes out the faces nobody can ever see because pieces that move with
    them close them in on every side: a head inside a duck's head."""
    groups, n = {}, 40
    golden = math.pi * (3 - math.sqrt(5))
    rays = [Vector((math.sqrt(1 - y * y) * math.cos(golden * i), y, math.sqrt(1 - y * y) * math.sin(golden * i))) for i, y in ((i, 1 - 2 * (i + .5) / (2 * n)) for i in range(2 * n))]
    for p in b.pieces:
        bones = {bone for v in p["bm"].verts for bone, w in p["weights"](p["local"] @ v.co).items() if w > 0}
        if len(bones) == 1:
            groups.setdefault(bones.pop(), []).append(p)
    cut = 0
    for pieces in groups.values():
        verts, faces = [], []
        for p in pieces:
            if p["role"].split(":")[0] in ("glass", "ghost", "var"):
                continue
            base = len(verts)
            p["bm"].verts.index_update()
            verts += [p["place"] @ v.co for v in p["bm"].verts]
            faces += [[base + v.index for v in f.verts] for f in p["bm"].faces]
        if not faces:
            continue
        tree = BVHTree.FromPolygons(verts, faces)
        for p in pieces:
            turn = p["place"].to_3x3().inverted().transposed()
            gone = []
            for f in p["bm"].faces:
                f.normal_update()
                out = (turn @ f.normal).normalized()
                spots = [p["place"] @ f.calc_center_median()] + [(p["place"] @ v.co).lerp(p["place"] @ f.calc_center_median(), .1) for v in f.verts]
                if all(tree.ray_cast(at + out * .0015, r)[0] is not None for at in spots for r in rays if r.dot(out) > .05):
                    gone.append(f)
            cut += sum(len(f.verts) - 2 for f in gone)
            bmesh.ops.delete(p["bm"], geom=gone, context="FACES")
    b.pieces = [p for p in b.pieces if p["bm"].faces]
    print("hollow: %d hidden triangles taken out" % cut)


# ---------------------------------------------------------------- shapes, as the designs name them

def shape(s, a, color="", fine=1.0):
    """(bmesh, shade it flat) for a design's shape."""
    small = lambda size: max(6, int(min(24, 8 + size * 60) * fine))
    if s == "box":
        return k.block(a[0], a[1], a[2], min(a[:3]) * .16), True
    if s == "sph":
        n = small(a[0]) if a[0] > .035 else 6
        return vm.ellipsoid(a[0], a[0], a[0], n, max(3, n // 2)), False
    if s == "dome":
        h = a[1] if len(a) > 1 else 1.0
        return vm.lathe([(a[0] * math.cos(i * math.pi / 16), a[0] * math.sin(i * math.pi / 16) * h) for i in range(8)] + [(0.0, a[0] * h)], small(a[0])), False
    if s == "cyl":
        e = min(a[2], max(a[0], a[1]) * 2) * .12
        n = small(max(a[0], a[1]))
        return vm.moved(vm.lathe([(max(a[0] - e, .001), 0), (a[0], e), (a[1], a[2] - e), (max(a[1] - e, .001), a[2])], n), tr(0, -a[2] / 2, 0)), n <= 8
    if s == "tor":
        return vm.torus((a[0] + a[1]) / 2, (a[1] - a[0]) / 2, small(a[1]), max(5, int(8 * fine))), False
    if s == "lathe":
        pts, n = [tuple(p) for p in a[0]], int(a[1]) if len(a) > 1 else small(max(p[0] for p in a[0]))
        return turned(pts, n), n <= 8
    if s == "gem":
        return turned([(0, -a[1]), (a[0], 0), (0, a[2] if len(a) > 2 else a[1])], int(a[3]) if len(a) > 3 else 6), True
    if s in ("poly", "star", "gear"):
        if s == "poly":
            pts, d = [tuple(p) for p in a[0]], a[1]
        elif s == "star":
            n = int(a[0])
            pts, d = [((a[1], a[2])[i % 2] * math.cos(math.pi / 2 + i * math.pi / n), (a[1], a[2])[i % 2] * math.sin(math.pi / 2 + i * math.pi / n)) for i in range(n * 2)], a[3]
        else:
            n = int(a[0])
            pts, d = [(r * math.cos(2 * math.pi * (i + q) / n), r * math.sin(2 * math.pi * (i + q) / n)) for i in range(n) for q, r in ((0, a[2]), (.22, a[1]), (.5, a[1]), (.72, a[2]))], a[3]
        if sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(pts, pts[1:] + pts[:1])) < 0:
            pts.reverse()
        return vm.slab(pts, d, min(d * .22, .008), 1), True
    if s == "tube":
        pts = curve([Vector(p) for p in a[0]])
        r1 = a[2] if len(a) > 2 else a[1]
        n = len(pts) - 1
        return vm.tube(pts, a[1], 6 if a[1] < .02 else 8, [a[1] + (r1 - a[1]) * i / n for i in range(n + 1)]), False
    if s == "cape":
        return cloth(*a), False
    raise ValueError(s)


def turned(pts, n):
    """A profile of (radius, height) turned round Y; it may double back on
    itself, so rims and hollows work."""
    bm = bmesh.new()
    rings = []
    for r, y in pts:
        if r < 1e-4:
            rings.append([bm.verts.new((0, y, 0))])
        else:
            rings.append([bm.verts.new((r * math.cos(2 * math.pi * i / n), y, r * math.sin(2 * math.pi * i / n))) for i in range(n)])
    for a, c in zip(rings, rings[1:]):
        for i in range(n):
            j = (i + 1) % n
            f = [a[i % len(a)], a[j % len(a)], c[j % len(c)], c[i % len(c)]]
            f = [v for q, v in enumerate(f) if v not in f[:q]]
            if len(f) > 2:
                bm.faces.new(f)
    if len(rings[0]) > 1 and Vector(pts[0]) != Vector(pts[-1]):
        bm.faces.new(rings[0])
    if len(rings[-1]) > 1 and Vector(pts[0]) != Vector(pts[-1]):
        bm.faces.new(rings[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def curve(pts, per=4):
    """A smooth line through `pts` (Catmull-Rom)."""
    if len(pts) < 3:
        return pts
    out = []
    for i in range(len(pts) - 1):
        a, b, c, d = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for j in range(per):
            t = j / per
            out.append(b * 1.0 + (c - a) * (t / 2) + (a * 2 - b * 5 + c * 4 - d) * (t * t / 2) + (b * 3 - a - c * 3 + d) * (t ** 3 / 2))
    return out + [pts[-1]]


def on_cape(w0, w1, length, blow, u, t):
    """A point of a hanging cape: u -1..1 across, t 0..1 down."""
    w = (w0 + (w1 - w0) * math.sqrt(t)) / 2
    return Vector((u * w, -t * length, -blow * t * t - math.cos(u * math.pi / 2) * .06 + math.sin(u * 9) * .035 * t))


def cape_light(w0, w1, length, blow=.12, t=.86, wide=.03, reach=.8):
    """The team light every cape carries across its back, since it covers the
    one on the body."""
    bm, rows, n = bmesh.new(), [], 18
    for i in range(n + 1):
        u = (i / n * 2 - 1) * reach
        a, c = (on_cape(w0, w1, length, blow, u, t + d / length) for d in (-wide / 2, wide / 2))
        back = Vector((0, 0, -.026))
        rows.append([bm.verts.new(v) for v in (a, a + back, c + back, c)])
    for p, q in zip(rows, rows[1:]):
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((p[i], p[j], q[j], q[i]))
    bm.faces.new(rows[0])
    bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def cloth(w0, w1, length, blow=.12, nx=16, ny=9, thick=.014):
    """A hanging cape: top width, bottom width, length, how far it blows back.
    Folded, with a lining side and a closed edge."""
    bm, sides = bmesh.new(), []
    for o in (0.0, -thick):
        grid = []
        for j in range(ny + 1):
            grid.append([bm.verts.new(on_cape(w0, w1, length, blow, i / nx * 2 - 1, j / ny) + Vector((0, 0, o))) for i in range(nx + 1)])
        sides.append(grid)
    f, g = sides
    for i in range(nx):
        for j in range(ny):
            bm.faces.new((f[j][i], f[j + 1][i], f[j + 1][i + 1], f[j][i + 1]))
            bm.faces.new((g[j][i], g[j][i + 1], g[j + 1][i + 1], g[j + 1][i]))
    rim = [(0, i) for i in range(nx)] + [(j, nx) for j in range(ny)] + [(ny, i) for i in range(nx, 0, -1)] + [(j, 0) for j in range(ny, 0, -1)]
    for (a, i), (c, j) in zip(rim, rim[1:] + rim[:1]):
        bm.faces.new((f[a][i], f[c][j], g[c][j], g[a][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm
