"""Shared modeling kit for sculpted Voyager meshes (see README.md).

A build script (one per Voyager, voyagers/<id>.py) loads the Voyager's rig
(export_rig.gd JSON), adds pieces with the shape helpers below, then calls
`Build.save()`. Everything is authored in Godot's axes (X = the Voyager's
left, Y = up, Z = front, meters); a piece is built in the local space of
one of the model's nodes (a joint such as arm_l) and placed by that node's
rest transform, so a piece written as "down the arm" stays down the arm.

Each piece carries a material role (SculptedBody.material) and a weight rule
that maps a vertex (in the piece's local space) to bone weights. Bones are
the model's nodes ("follow"), plus knee/elbow joints ("thigh"/"shin",
"upper"/"fore").

The save step joins the pieces, bakes ambient occlusion into vertex colors
with Cycles, and writes JSON for import_mesh.gd.

Runs on the `bpy` module (Blender as a Python package, 4.x/5.x):
    python build.py <id> <rig.json> <out.json>
"""

import json
import math
import sys

import bpy  # noqa: I001 (bpy first: it provides bmesh and mathutils)
import bmesh
from mathutils import Matrix, Vector


def smoothstep(a, b, x):
    if b == a:
        return 1.0 if x >= b else 0.0
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def xform_matrix(x):
    """Godot Transform3D as exported (basis columns x, y, z then origin)."""
    m = Matrix.Identity(4)
    for c in range(3):
        for r in range(3):
            m[r][c] = x[c * 3 + r]
    m[0][3], m[1][3], m[2][3] = x[9], x[10], x[11]
    return m


def rot(x=0.0, y=0.0, z=0.0):
    """Rotation matrix from degrees, applied X then Y then Z (Godot's YXZ
    order is not needed for these hand-placed parts)."""
    return (Matrix.Rotation(math.radians(z), 4, 'Z') @ Matrix.Rotation(math.radians(y), 4, 'Y')
            @ Matrix.Rotation(math.radians(x), 4, 'X'))


def tr(x=0.0, y=0.0, z=0.0):
    return Matrix.Translation(Vector((x, y, z)))


def scl(x=1.0, y=1.0, z=1.0):
    m = Matrix.Identity(4)
    m[0][0], m[1][1], m[2][2] = x, y, z
    return m


# ---------------------------------------------------------------- shapes
# Each returns a bmesh in its own local space.

def superellipse(rx, rz, n, segs, cx=0.0, cz=0.0, phase=0.0):
    """Points round a rounded rectangle (n=2 ellipse, n~4-6 soft square)."""
    pts = []
    for i in range(segs):
        a = phase + 2.0 * math.pi * i / segs
        c, s = math.cos(a), math.sin(a)
        x = rx * math.copysign(abs(c) ** (2.0 / n), c)
        z = rz * math.copysign(abs(s) ** (2.0 / n), s)
        pts.append((cx + x, cz + z))
    return pts


def loft(rings, segs=20, cap0=0.5, cap1=0.5, axis='y'):
    """A smooth body through cross sections stacked along local +Y (or -Y
    when the ring heights fall). `rings`: (y, rx, rz, n[, cx, cz]) with rx
    across X, rz across Z, n the squareness. Ends are closed with a dome that
    bulges by `cap` times the ring's mean radius (0 for flat)."""
    bm = bmesh.new()
    loops = []
    # Extra rings on long spans, so the baked occlusion (per vertex) can
    # change along a long body instead of smearing between distant rings.
    dense = [rings[0]]
    for a, b in zip(rings, rings[1:]):
        steps = int(abs(b[0] - a[0]) / 0.07)
        for k in range(1, steps + 1):
            t = k / (steps + 1)
            ra = list(a) + [0.0] * (6 - len(a))
            rb = list(b) + [0.0] * (6 - len(b))
            dense.append(tuple(lerp(ra[i], rb[i], t) for i in range(6)))
        dense.append(b)
    rings = dense
    for r in rings:
        y, rx, rz, n = r[0], r[1], r[2], r[3]
        cx = r[4] if len(r) > 4 else 0.0
        cz = r[5] if len(r) > 5 else 0.0
        loop = []
        for (x, z) in superellipse(rx, rz, n, segs, cx, cz, phase=math.pi / segs):
            loop.append(bm.verts.new((x, y, z)))
        loops.append(loop)
    for a, b in zip(loops, loops[1:]):
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((a[i], a[j], b[j], b[i]))
    for idx, cap in ((0, cap0), (-1, cap1)):
        r = rings[idx]
        loop = loops[idx]
        if cap is None:
            continue
        direction = -1.0 if idx == 0 else 1.0
        if len(rings) > 1:
            direction *= math.copysign(1.0, rings[-1][0] - rings[0][0])
        mean_r = (r[1] + r[2]) * 0.5
        cx = r[4] if len(r) > 4 else 0.0
        cz = r[5] if len(r) > 5 else 0.0
        if cap > 0.0:
            # Two dome rings then the pole, for a rounded end.
            prev = loop
            for k, (f, h) in enumerate(((0.72, 0.62), (0.36, 0.92))):
                ring = [bm.verts.new((cx + (v.co.x - cx) * f, r[0] + direction * cap * mean_r * h, cz + (v.co.z - cz) * f)) for v in loop]
                for i in range(segs):
                    j = (i + 1) % segs
                    bm.faces.new((prev[i], prev[j], ring[j], ring[i]))
                prev = ring
            pole = bm.verts.new((cx, r[0] + direction * cap * mean_r, cz))
            for i in range(segs):
                bm.faces.new((prev[i], prev[(i + 1) % segs], pole))
        else:
            pole = bm.verts.new((cx, r[0], cz))
            for i in range(segs):
                bm.faces.new((loop[i], loop[(i + 1) % segs], pole))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def rbox(sx, sy, sz, bevel=0.2, segs=3):
    """A box (full sizes) with its edges rounded by `bevel` times its
    smallest side."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * sx, v.co.y * sy, v.co.z * sz))
    if bevel > 0.0:
        w = min(sx, sy, sz) * bevel
        bmesh.ops.bevel(bm, geom=list(bm.edges) + list(bm.verts), offset=w, segments=segs,
                        profile=0.5, affect='EDGES', clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def ellipsoid(rx, ry, rz, segs=20, rings=12):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * rx, v.co.z * ry, v.co.y * rz))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def cylinder(r0, r1, h, segs=16, bevel=0.0, n=2.0):
    """Along +Y from 0 to h, radius r0 at the bottom and r1 at the top, with
    softly rounded rims when `bevel` > 0 (meters)."""
    if bevel <= 0.0:
        steps = max(1, int(h / 0.07))
        return loft([(h * k / steps, lerp(r0, r1, k / steps), lerp(r0, r1, k / steps), n) for k in range(steps + 1)],
                    segs, cap0=0.0, cap1=0.0)
    b = bevel
    mid = []
    # Rings along the length too, so the baked occlusion (per vertex) can
    # change along a long shaft instead of smearing between its ends.
    steps = max(1, int((h - 2 * b) / 0.07))
    for k in range(1, steps):
        t = k / steps
        r = lerp(r0, r1, t)
        mid.append((lerp(b, h - b, t), r, r, n))
    rings = ([(0.0, r0 - b, r0 - b, n), (b * 0.3, r0 - b * 0.3, r0 - b * 0.3, n), (b, r0, r0, n)] + mid +
             [(h - b, r1, r1, n), (h - b * 0.3, r1 - b * 0.3, r1 - b * 0.3, n), (h, r1 - b, r1 - b, n)])
    return loft(rings, segs, cap0=0.0, cap1=0.0)


def torus(major, minor, segs=24, minor_segs=8, squash=1.0):
    """In the XZ plane round the local origin."""
    bm = bmesh.new()
    rings = []
    for i in range(segs):
        a = 2.0 * math.pi * i / segs
        ring = []
        for j in range(minor_segs):
            b = 2.0 * math.pi * j / minor_segs
            r = major + minor * math.cos(b)
            ring.append(bm.verts.new((r * math.cos(a), minor * math.sin(b) * squash, r * math.sin(a))))
        rings.append(ring)
    for i in range(segs):
        a, b = rings[i], rings[(i + 1) % segs]
        for j in range(minor_segs):
            k = (j + 1) % minor_segs
            bm.faces.new((a[j], a[k], b[k], b[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def slab(outline, depth, bevel=0.01, segs=2):
    """A flat shape from a 2D outline (x, y points, counter-clockwise) in
    the XY plane, `depth` thick along Z (centered), edges rounded."""
    bm = bmesh.new()
    front = [bm.verts.new((x, y, depth * 0.5)) for x, y in outline]
    back = [bm.verts.new((x, y, -depth * 0.5)) for x, y in outline]
    n = len(outline)
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((front[i], back[i], back[j], front[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=segs, profile=0.5,
                        affect='EDGES', clamp_overlap=True)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def tube(points, radius, segs=8, radii=None):
    """A round tube through `points` (cables, rails, piping), closed ends."""
    bm = bmesh.new()
    pts = [Vector(p) for p in points]
    loops = []
    prev_side = None
    for i, p in enumerate(pts):
        if i == 0:
            d = (pts[1] - pts[0]).normalized()
        elif i == len(pts) - 1:
            d = (pts[-1] - pts[-2]).normalized()
        else:
            d = ((pts[i + 1] - pts[i]).normalized() + (pts[i] - pts[i - 1]).normalized()).normalized()
        side = prev_side if prev_side is not None else d.orthogonal().normalized()
        side = (side - d * side.dot(d)).normalized()
        prev_side = side
        up = d.cross(side).normalized()
        r = radii[i] if radii else radius
        loop = []
        for k in range(segs):
            a = 2.0 * math.pi * k / segs
            loop.append(bm.verts.new(p + (side * math.cos(a) + up * math.sin(a)) * r))
        loops.append(loop)
    for a, b in zip(loops, loops[1:]):
        for k in range(segs):
            j = (k + 1) % segs
            bm.faces.new((a[k], a[j], b[j], b[k]))
    for loop, p in ((loops[0], pts[0]), (loops[-1], pts[-1])):
        c = bm.verts.new(p)
        for k in range(segs):
            bm.faces.new((loop[k], loop[(k + 1) % segs], c))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def lathe(profile, segs=20, cap0=True, cap1=True):
    """Spins (radius, y) points round the Y axis."""
    return loft([(y, r, r, 2.0) for r, y in profile], segs, cap0=0.0 if cap0 else None, cap1=0.0 if cap1 else None)


def band(y0, y1, rx, rz, n=2.0, thick=0.02, segs=24, cx=0.0, cz=0.0):
    """A closed ring band (belts, collars, cuffs) round the Y axis, from y0
    to y1, outer radii rx/rz, `thick` deep."""
    bm = bmesh.new()
    loops = []
    for (y, k) in ((y0, 0.0), (y1, 0.0), (y1, thick), (y0, thick)):
        loops.append([bm.verts.new((x, y, z)) for (x, z) in superellipse(rx - k, rz - k, n, segs, cx, cz)])
    for a, b in zip(loops, loops[1:] + loops[:1]):
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def ribbon(points, normals, width, thick=0.012, widths=None):
    """A flat strap along `points` lying on a surface with `normals` (one
    per point): straps, stripes, piping. Closed, `thick` deep."""
    bm = bmesh.new()
    pts = [Vector(p) for p in points]
    nrm = [Vector(n).normalized() for n in normals]
    rows = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = d.cross(nrm[i]).normalized()
        w = (widths[i] if widths else width) * 0.5
        rows.append([bm.verts.new(p + side * w), bm.verts.new(p - side * w),
                     bm.verts.new(p - side * w - nrm[i] * thick), bm.verts.new(p + side * w - nrm[i] * thick)])
    for a, b in zip(rows, rows[1:]):
        for k in range(4):
            j = (k + 1) % 4
            bm.faces.new((a[k], a[j], b[j], b[k]))
    bm.faces.new(rows[0])
    bm.faces.new(list(reversed(rows[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def sphere_patch(r, yaw0, yaw1, pitch0, pitch1, segs=16, rings=8, ry=None, rz=None, center=(0.0, 0.0, 0.0)):
    """A one-sided patch of a sphere (visors, lenses, dish faces), angles in
    degrees: yaw round Y from +Z, pitch up from the equator."""
    ry = ry if ry is not None else r
    rz = rz if rz is not None else r
    bm = bmesh.new()
    grid = []
    for i in range(rings + 1):
        p = math.radians(lerp(pitch0, pitch1, i / rings))
        row = []
        for j in range(segs + 1):
            y = math.radians(lerp(yaw0, yaw1, j / segs))
            row.append(bm.verts.new((center[0] + r * math.cos(p) * math.sin(y), center[1] + ry * math.sin(p),
                                     center[2] + rz * math.cos(p) * math.cos(y))))
        grid.append(row)
    for i in range(rings):
        for j in range(segs):
            bm.faces.new((grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]))
    # Outward: away from the center.
    for f in bm.faces:
        f.normal_update()
        if f.normal.dot(f.calc_center_median() - Vector(center)) < 0.0:
            f.normal_flip()
    return bm


def outward(bm):
    """Turns a closed mesh's faces outward (positive volume)."""
    if all(e.is_manifold for e in bm.edges) and bm.calc_volume(signed=True) < 0.0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def merge(*bms):
    """One bmesh from several (to place them as one piece)."""
    out = bmesh.new()
    for b in bms:
        me = bpy.data.meshes.new("tmp")
        b.to_mesh(me)
        out.from_mesh(me)
        bpy.data.meshes.remove(me)
    return out


def moved(bm, m):
    """`bm` transformed by matrix `m` (in place)."""
    bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
    if m.determinant() < 0.0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def deform(bm, fn):
    """Moves every vertex through fn(Vector) -> Vector (bends, tapers)."""
    for v in bm.verts:
        v.co = fn(v.co.copy())
    return bm


def subdivide(bm, levels=1):
    """Catmull-Clark smoothing of a coarse cage (via a temporary object)."""
    me = bpy.data.meshes.new("cage")
    bm.to_mesh(me)
    ob = bpy.data.objects.new("cage", me)
    bpy.context.scene.collection.objects.link(ob)
    mod = ob.modifiers.new("subd", 'SUBSURF')
    mod.levels = levels
    mod.render_levels = levels
    dg = bpy.context.evaluated_depsgraph_get()
    ev = ob.evaluated_get(dg)
    out = bmesh.new()
    out.from_mesh(ev.to_mesh())
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return out


# ---------------------------------------------------------------- weights

def rigid(bone):
    return lambda co: {bone: 1.0}


def split(upper, lower, joint_y, width, axis=1):
    """Upper above `joint_y` (local coordinate on `axis`), lower below, mixed
    over `width` meters (limbs hanging along -Y)."""
    def fn(co):
        t = smoothstep(joint_y + width * 0.5, joint_y - width * 0.5, co[axis])
        return {upper: 1.0 - t, lower: t}
    return fn


def pinned(rule, y):
    """One fixed mix for a whole piece: what `rule` gives at height `y`. For
    gear on a belt, so it stays on when the body leans, without bending."""
    mix = rule(Vector((0, y, 0)))
    return lambda co: dict(mix)


def blend(*rules):
    """Weighted mix of other rules: blend((rule_a, fn_a), (rule_b, fn_b))
    where fn(co) gives each rule's share."""
    def fn(co):
        out = {}
        for rule, share in rules:
            s = share(co) if callable(share) else share
            if s <= 0.0:
                continue
            for b, w in rule(co).items():
                out[b] = out.get(b, 0.0) + w * s
        return out
    return fn


# ---------------------------------------------------------------- build

class Build:
    def __init__(self, rig_path):
        with open(rig_path) as f:
            self.rig = json.load(f)
        self.id = self.rig["id"]
        self.nodes = {n["path"]: n for n in self.rig["nodes"]}
        self.nodes[""] = {"path": "", "xform": [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0], "class": "Node3D"}
        self.joints = self.rig.get("joints", {})
        self.bones = []
        self._bone_index = {}
        self.pieces = []
        self.keep = []
        bpy.ops.wm.read_factory_settings(use_empty=True)

    # -- rig lookups
    def path(self, name):
        """A joint name ("arm_l", "_anchor") or a raw path ("0/2/8")."""
        if name in self.joints:
            return self.joints[name]
        if name in self.nodes:
            return name
        raise KeyError("no node %r in the %s rig" % (name, self.id))

    def mat(self, name):
        return xform_matrix(self.nodes[self.path(name)]["xform"])

    def pos(self, name, local=(0.0, 0.0, 0.0)):
        return self.mat(name) @ Vector(local)

    def node(self, path):
        return self.nodes[path]

    def bone(self, name, kind="", at=None, foot=None):
        """Index of the bone following node `name` (with a joint kind)."""
        path = self.path(name)
        key = (path, kind)
        if key in self._bone_index:
            return self._bone_index[key]
        b = {"path": path, "kind": kind, "bind": self.nodes[path]["xform"]}
        if at is not None:
            b["at"] = list(at)
        if foot is not None:
            b["foot"] = list(foot)
        self.bones.append(b)
        self._bone_index[key] = len(self.bones) - 1
        return self._bone_index[key]

    def leg(self, name, knee_local_y, ankle_local_y):
        """Thigh and shin bones for leg `name`; returns (thigh, shin)."""
        m = self.mat(name)
        thigh = self.bone(name, "thigh")
        shin = self.bone(name, "shin", at=m @ Vector((0.0, knee_local_y, 0.0)),
                         foot=m @ Vector((0.0, ankle_local_y, 0.0)))
        return thigh, shin

    def arm(self, name, elbow_local_y):
        m = self.mat(name)
        upper = self.bone(name, "upper")
        fore = self.bone(name, "fore", at=m @ Vector((0.0, elbow_local_y, 0.0)))
        return upper, fore

    # -- pieces
    def add(self, bm, role, weights, at="", local=None, ao=True, color=None, flat=False):
        """Adds bmesh `bm` (built in node `at`'s local space, then moved by
        `local`) with material `role` and weight rule `weights` (a bone
        index, or fn(local co) -> {bone: weight}). `color` paints the piece
        per vertex: fn(co in the piece's own space) -> (r, g, b) in sRGB, on
        top of the role's paint (use a white `rgb:FFFFFF` role). `flat` keeps
        big faces flat and puts the shading change on their bevels (plates)."""
        if isinstance(weights, int):
            weights = rigid(weights)
        outward(bm)
        place = self.mat(at) if at != "" else Matrix.Identity(4)
        if local is not None:
            place = place @ local
        loc = local if local is not None else Matrix.Identity(4)
        self.pieces.append({"bm": bm, "role": role, "weights": weights, "place": place, "local": loc, "ao": ao, "color": color, "flat": flat})
        return bm

    def keep_part(self, name):
        """Leaves this mesh part of the model drawing (effects)."""
        self.keep.append(self.path(name))

    # -- output
    def save(self, out_path, ao_distance=0.18, ao_strength=0.75, gradient=(0.82, 1.0), ao_samples=48):
        roles = []
        for p in self.pieces:
            if p["role"] not in roles:
                roles.append(p["role"])
        # Paint first so surface 0 is an opaque body (hover outline reads it).
        order = {"hull": 0}
        first = list(roles)
        roles.sort(key=lambda r: (order.get(r.split("+")[0], 1), first.index(r)))
        # One Blender object of everything, for the occlusion bake.
        me = bpy.data.meshes.new(self.id)
        verts, faces, vinfo = [], [], []
        for p in self.pieces:
            bm = p["bm"]
            bmesh.ops.triangulate(bm, faces=bm.faces)
            bm.verts.ensure_lookup_table()
            base = len(verts)
            nmat = p["place"].to_3x3().inverted().transposed()
            weighted = {}
            if p["flat"]:
                # The largest faces decide a corner's normal.
                for f in bm.faces:
                    a = f.calc_area()
                    for v in f.verts:
                        weighted[v.index] = weighted.get(v.index, Vector()) + f.normal * a * a
            for v in bm.verts:
                lco = p["local"] @ v.co
                w = p["weights"](lco)
                verts.append(p["place"] @ v.co)
                n = (nmat @ weighted[v.index]).normalized() if v.index in weighted else None
                vinfo.append((p["role"], w, p["ao"], p["color"](v.co) if p["color"] else (1.0, 1.0, 1.0), n))
            # A mirrored placement turns the faces inside out: wind them back.
            wind = -1 if p["place"].determinant() < 0.0 else 1
            for f in bm.faces:
                faces.append([base + v.index for v in f.verts][::wind])
        me.from_pydata([tuple(v) for v in verts], [], faces)
        me.update()
        for poly in me.polygons:
            poly.use_smooth = True
        ob = bpy.data.objects.new(self.id, me)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        ao = self._bake_ao(ob, ao_distance, ao_samples)
        me = ob.data
        # Per-corner normals (smooth within each piece; pieces never weld).
        normals = [Vector(n.vector) for n in me.corner_normals] if hasattr(me, "corner_normals") else None
        surf = {r: {"v": [], "n": [], "c": [], "b": [], "w": [], "i": [], "map": {}} for r in roles}
        ys = [v[1] for v in verts]
        y0, y1 = min(ys), max(ys)
        for poly in me.polygons:
            vi = [me.loops[li].vertex_index for li in poly.loop_indices]
            role = vinfo[vi[0]][0]
            s = surf[role]
            idx = []
            for li in poly.loop_indices:
                v = me.loops[li].vertex_index
                n = vinfo[v][4] or (normals[li] if normals else me.vertices[v].normal)
                key = (v, round(n.x, 3), round(n.y, 3), round(n.z, 3))
                if key not in s["map"]:
                    s["map"][key] = len(s["v"]) // 3
                    co = verts[v]
                    s["v"] += [co.x, co.y, co.z]
                    s["n"] += [n.x, n.y, n.z]
                    a = ao[v] if vinfo[v][2] else 1.0
                    shade = lerp(1.0, max(a, 0.3), ao_strength)
                    g = lerp(gradient[0], gradient[1], smoothstep(y0, y1, co.y))
                    c = shade * g
                    r_, g_, b_ = vinfo[v][3]
                    s["c"] += [c * r_, c * g_, c * b_, 1.0]
                    ws = sorted(vinfo[v][1].items(), key=lambda kv: -kv[1])[:4]
                    tot = sum(w for _, w in ws) or 1.0
                    bb = [b for b, _ in ws] + [0] * (4 - len(ws))
                    wl = [w / tot for _, w in ws] + [0.0] * (4 - len(ws))
                    s["b"] += bb
                    s["w"] += wl
                idx.append(s["map"][key])
            # Godot draws clockwise faces as the front.
            s["i"] += [idx[0], idx[2], idx[1]]
        out = {"id": self.id, "bones": self.bones, "keep": self.keep, "surfaces": []}
        tris = 0
        for r in roles:
            s = surf[r]
            if not s["i"]:
                continue
            tris += len(s["i"]) // 3
            out["surfaces"].append({"role": r, "vertex": s["v"], "normal": s["n"], "color": s["c"],
                                    "bones": s["b"], "weights": s["w"], "index": s["i"]})
        with open(out_path, "w") as f:
            json.dump(out, f)
        print("built %s: %d triangles, %d surfaces, %d bones -> %s" % (self.id, tris, len(out["surfaces"]), len(self.bones), out_path))

    def _bake_ao(self, ob, distance, samples):
        """Ambient occlusion per vertex (1 open, 0 enclosed), via Cycles."""
        scene = bpy.context.scene
        scene.render.engine = 'CYCLES'
        scene.cycles.device = 'CPU'
        scene.cycles.samples = samples
        scene.world = bpy.data.worlds.new("w")
        scene.world.light_settings.distance = distance
        me = ob.data
        attr = me.color_attributes.new("ao", 'FLOAT_COLOR', 'POINT')
        me.color_attributes.active_color = attr
        mat = bpy.data.materials.new("bake")
        mat.use_nodes = True
        me.materials.append(mat)
        scene.render.bake.target = 'VERTEX_COLORS'
        scene.render.bake.margin = 0
        bpy.ops.object.bake(type='AO')
        return [attr.data[i].color[0] for i in range(len(me.vertices))]


def main_args():
    argv = sys.argv[1:]
    if "--" in argv:
        argv = argv[argv.index("--") + 1:]
    return argv
