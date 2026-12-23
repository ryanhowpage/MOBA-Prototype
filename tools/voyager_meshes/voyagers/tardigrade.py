"""Tardigrade, Tank (The Star Command): a 400 kg water bear in cargo harness.

Made by Opus 5.6 (Dec 2026) after his approved concept model. One continuous
hide, sculpted from soft distance fields and folded in rings like the real
animal, carries the body, chest, head, four arms and four legs, so nothing
gaps when he bends. Over it: hooked claws, a ring of teeth in a sucker mouth,
the orange harness with its two pannier boxes, the water tank with a hose to
his mouth, a beacon and the mission patch. The rolled-up ball and the dried
husk are two more shapes on their own pivots.

Everything is written in the design's space (he faces -Y, Z up, 2 m tall) and
moved to the model by `G`.
"""

import math

import bmesh
import bpy
import numpy as np
import vm
from vm import Matrix, Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

S, FORWARD = .85, .25  # as in entities/models/tardigrade.gd
G = Matrix(((S, 0, 0, 0), (0, 0, S, 0), (0, -S, 0, FORWARD * S), (0, 0, 0, 1)))
BALL_Y = .53

INKED = "rgb:FFFFFF+ink"
PLAIN = "rgb:FFFFFF"
METAL = "rgb:A9AFB5+ink+metal"
MOSS, DEEP, PALE, LIGHT, NIGHT, PLUM, CLAW, TOOTH, STRAP, CANVAS, IVORY, NAVY, HUSKC = (k.srgb(c) for c in (
    "6F8C34", "4E6A28", "C9C58A", "8AA648", "28351A", "5A2030", "E9DCB4", "EFE6CC", "C4561A", "8D8A78", "D9D4C4", "22406E", "8A8050"))


def flat(c):
    c = tuple(k.srgb(c)) if isinstance(c, str) else tuple(float(v) for v in c)
    return lambda co: c


def put(b, bm, role, weights, color=None, m=None, **kw):
    """Adds a piece written in the design's space, moved by `m` first."""
    b.add(bm, role, weights, local=G if m is None else G @ m, color=color, **kw)


def aim(p, d, up=(0, 0, 1)):
    """Puts a piece built round +Y (tubes, lathes, bands) at p, along d."""
    y = Vector(d).normalized()
    x = y.cross(Vector(up))
    x = x.normalized() if x.length > .05 else Vector((1, 0, 0))
    z = x.cross(y)
    return tr(*p) @ Matrix(((x.x, y.x, z.x, 0), (x.y, y.y, z.y, 0), (x.z, y.z, z.z, 0), (0, 0, 0, 1)))


def lump(x, y, z, w=.02, top=(1, 1)):
    """A bevelled box in the design's axes (Z up)."""
    return vm.moved(k.block(x, z, y, w, top), rot(x=90))


# ---------------------------------------------------------------- the hide

def nets(field, lo, hi, step):
    """A closed skin over a field (naive surface nets): (vertices, quads)."""
    ax = [np.arange(a, b + step, step) for a, b in zip(lo, hi)]
    gx, gy, gz = np.meshgrid(*ax, indexing="ij")
    pts = np.stack([gx, gy, gz], -1).reshape(-1, 3)
    d = np.concatenate([field(p) for p in np.array_split(pts, max(1, len(pts) // 60000))]).reshape(gx.shape)
    inside = d < 0
    total, count = np.zeros(tuple(n - 1 for n in d.shape) + (3,)), np.zeros(tuple(n - 1 for n in d.shape))
    corner = [(i, j, l) for i in (0, 1) for j in (0, 1) for l in (0, 1)]
    cut = lambda o: tuple(slice(o[a], d.shape[a] - 1 + o[a]) for a in range(3))
    for a in corner:
        for axis in range(3):
            if a[axis]:
                continue
            e = tuple(1 if i == axis else a[i] for i in range(3))
            da, de = d[cut(a)], d[cut(e)]
            hit = (da < 0) != (de < 0)
            t = np.where(hit, da / np.where(hit, da - de, 1), 0)
            for i in range(3):
                total[..., i] += np.where(hit, a[i] + (t if i == axis else 0), 0)
            count += hit
    live = count > 0
    index = np.full(live.shape, -1)
    index[live] = np.arange(live.sum())
    cell = np.argwhere(live)
    verts = np.array(lo) + (cell + total[live] / count[live][:, None]) * step
    quads = []
    for axis in range(3):
        u, v = (axis + 1) % 3, (axis + 2) % 3
        a = inside
        s0 = [slice(None)] * 3
        s1 = [slice(None)] * 3
        s0[axis], s1[axis] = slice(0, -1), slice(1, None)
        flips = np.argwhere(a[tuple(s0)] != a[tuple(s1)])
        for c in flips:
            if c[u] == 0 or c[v] == 0:
                continue
            q = []
            for du, dv in ((1, 1), (0, 1), (0, 0), (1, 0)):
                e = c.copy()
                e[u] -= du
                e[v] -= dv
                q.append(int(index[tuple(e)]))
            if min(q) >= 0:
                quads.append(q if a[tuple(c)] else q[::-1])
    return verts, quads


def skin(field, lo, hi, step, tris):
    """The field's surface, thinned to about `tris` triangles. Flat stretches
    give up their points first, so folds stay sharp."""
    verts, quads = nets(field, lo, hi, step)
    me = bpy.data.meshes.new("hide")
    me.from_pydata([tuple(v) for v in verts.tolist()], [], quads)
    ob = bpy.data.objects.new("hide", me)
    bpy.context.scene.collection.objects.link(ob)
    mod = ob.modifiers.new("thin", "DECIMATE")
    mod.ratio = min(1.0, tris / (2.0 * len(quads)))
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    out = bmesh.new()
    out.from_mesh(ev.to_mesh())
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    bmesh.ops.recalc_face_normals(out, faces=out.faces)
    return out


SH = [((.38, -.2, 1.32), (.62, -.42, 1.15), (.62, -.75, 1.25), .135), ((.45, .02, .98), (.74, -.2, .80), (.76, -.52, .82), .145)]
LEG = [((.32, .45, .52), (.56, .40, .13), .215, .15), ((.22, 1.05, .44), (.37, 1.12, .12), .19, .14)]


class Hide:
    """The hide as a field, with which bone and which color each point has."""

    def __init__(self, b):
        self.parts = []  # (bone, field(p), color, how far it melts into the rest)
        body, chest, head = b.bone("_body"), b.bone("_chest"), b.bone("head")
        self.body, self.chest, self.head = body, chest, head
        E = lambda c, r: (lambda p: k.ell(p, c, r))
        C = lambda a, e, ra, rb: (lambda p: k.cap(p, a, e, ra, rb))
        add = lambda *a, m=.09: self.parts.append((*a, m))
        add(body, E((0, 1.05, .52), (.40, .36, .37)), DEEP * .55 + MOSS * .45)
        add(body, E((0, .66, .66), (.52, .36, .47)), MOSS)
        add(body, E((0, .27, .86), (.545, .35, .50)), MOSS * .5 + LIGHT * .5)
        add(body, E((0, .75, .40), (.36, .50, .25)), PALE)
        add(chest, E((0, .05, 1.08), (.53, .35, .46)), MOSS)
        add(chest, E((0, -.20, 1.32), (.44, .32, .38)), LIGHT * .6 + MOSS * .4)
        add(chest, E((0, -.19, 1.05), (.35, .335, .42)), PALE)
        add(head, E((0, -.46, 1.58), (.33, .31, .30)), MOSS)
        add(head, E((0, -.62, 1.55), (.25, .24, .23)), LIGHT * .55 + MOSS * .45)
        add(head, C((0, -.70, 1.50), (0, -.93, 1.45), .17, .125), PALE, m=.06)
        for x in (1, -1):
            add(head, E((.2 * x, -.56, 1.72), (.09, .12, .08)), DEEP)
        for row, (a, e, w, r) in enumerate(SH):
            for i, x in enumerate((1, -1)):
                n = row * 2 + i
                f = lambda q: (q[0] * x, q[1], q[2])
                add(b.bone("_arms[%d]" % n), C(f(a), f(e), r, r * .97), MOSS, m=.08)
                add(b.bone("_fores[%d]" % n), C(f(e), f(w), r * .95, r * .80), LIGHT * .5 + MOSS * .5, m=.05)
                add(b.bone("_fores[%d]" % n), E(f(w), (r * .90,) * 3), DEEP * .6 + MOSS * .4, m=.05)
        for row, (a, e, r0, r1) in enumerate(LEG):
            for i, x in enumerate((1, -1)):
                f = lambda q: (q[0] * x, q[1], q[2])
                add(b.bone("_legs[%d]" % (row * 2 + i)), C(f(a), f(e), r0, r1), MOSS * .6 + DEEP * .4, m=.09)

    def folds(self, p):
        """-1 in a fold, 1 on a roll. Trunk rings lean with the body; limbs
        have their own, closer together."""
        x, y, z = p.T
        trunk = np.sin(y * 31 + z * 24 + .5 * np.sin(x * 5))
        arm = np.clip((np.abs(x) - .50) / .10, 0, 1) * (z < 1.6)
        limb = np.sin(np.abs(x) * 30 - y * 44)
        leg = np.clip((.36 - z) / .12, 0, 1)
        limb = np.where(leg > .5, np.sin(z * 58), limb)
        w = np.maximum(arm, leg)
        smooth = np.clip((-y - .42) / .18, 0, 1) * (z > 1.25) * (np.abs(x) < .4)  # his face has none
        belly = np.exp(-(x / .22) ** 2) * np.clip((-.02 - y) / .15, 0, 1) * (z < 1.35)
        return (trunk * (1 - w) + limb * w) * (1 - smooth) * (1 - .7 * belly)

    def field(self, p, trunk=False):
        """`trunk` leaves the limbs out (for what lies on the body)."""
        d = None
        for bone, f, _, m in self.parts:
            if trunk and bone not in (self.body, self.chest, self.head):
                continue
            d = f(p) if d is None else k.su(d, f(p), m)
        g = self.folds(p)
        d = d - .013 * (1 - np.abs(np.minimum(g, 0)) ** 1.5 * 1.7)
        d = k.ss(d, k.ell(p, (0, -1.06, 1.435), (.088, .16, .088)), .02)  # the throat
        return np.maximum(d, .004 - p[:, 2])  # flat soles

    def shares(self, p, tau):
        w = np.stack([np.exp(-np.maximum(f(p) - .0, -.03) / tau) for _, f, _, _ in self.parts], 1)
        return w / (w.sum(1)[:, None] + 1e-30)

    def weights(self, co):
        p = np.array([[co[0] / S, FORWARD - co[2] / S, co[1] / S]])
        out = {}
        for (bone, *_), w in zip(self.parts, self.shares(p, .030)[0]):
            if w > .02:
                out[bone] = out.get(bone, 0.0) + float(w)
        return out

    def paint(self, co):
        p = np.array([list(co)])
        c = (self.shares(p, .035)[0][:, None] * np.array([q[2] for q in self.parts])).sum(0)
        g = float(self.folds(p)[0])
        c = c * (1 - .34 * max(0.0, -g)) + (c * .5 + LIGHT * .5 - c) * .30 * max(0.0, g)
        # Moss: darker blotches along the back.
        x, y, z = co
        n = math.sin(x * 13 + 2 * math.sin(y * 7)) * math.sin(y * 11 + 1.4 * math.sin(z * 9 + x * 4))
        if n > .45:
            c = c * (1 - .5 * (n - .45)) + DEEP * .5 * (n - .45)
        return tuple(np.clip(c, 0, 1))

    def on(self, center, d, lift=.0):
        """The hide's surface from `center` outward, `lift` above it."""
        c, d = np.array(center, float), np.array(Vector(d).normalized())
        t = .95
        for _ in range(90):
            t -= np.clip(self.field((c + d * t)[None], True)[0], -.01, .03) * .8
        return Vector(c + d * (t + lift))


def claws(b, bone, p, d, s=1.0):
    """Three hooks out of a foot at p, pointing along d."""
    d = Vector(d).normalized()
    u = Vector((0, 0, -1))
    x = d.cross(u).normalized()
    for i in (-1, 0, 1):
        a = Vector(p) + x * i * .078 * s + d * .055 * s
        e = a + d * .13 * s + x * i * .03 * s - u * .025 * s
        t = e + d * .095 * s + u * .075 * s
        m = e.lerp(t, .55) - u * .012 * s
        bm = vm.tube([a, a.lerp(e, .6) - u * .012 * s, e, m, t], .03, 6, [.040 * s, .037 * s, .029 * s, .017 * s, .003])
        put(b, bm, INKED, bone, color=lambda c, a=a, t=t: tuple(lerp(CLAW * .62, CLAW * 1.05, smoothstep(0, .55, (Vector(c) - a).length / (t - a).length)).clip(0, 1)))


def limbs(b):
    for row, (a, e, w, r) in enumerate(SH):
        for i, x in enumerate((1, -1)):
            claws(b, b.bone("_fores[%d]" % (row * 2 + i)), (w[0] * x, w[1], w[2]), (x * .05, -1, .12), 1.12)
    for row, (a, e, r0, r1) in enumerate(LEG):
        for i, x in enumerate((1, -1)):
            claws(b, b.bone("_legs[%d]" % (row * 2 + i)), (e[0] * x, e[1], .105), ((.35, .30)[row] * x, -1, 0), 1.0)


# ---------------------------------------------------------------- the face

def face(b, h):
    snout = b.bone("_snout")
    head = b.bone("head")
    out = Vector((0, -1, -.19)).normalized()
    m = aim((0, -1.005, 1.434), out)
    # The sucker: a thick ring with creases, a darker lip inside, the throat.
    lip = vm.torus(.104, .040, 26, 8)
    vm.deform(lip, lambda v: Vector((v.x * (1 + .035 * math.cos(13 * math.atan2(v.z, v.x))), v.y, v.z * (1 + .035 * math.cos(13 * math.atan2(v.z, v.x))))))
    put(b, lip, INKED, snout, m=m, color=lambda c: tuple(PLUM * (1.25 if c[1] > .012 else .9)))
    put(b, vm.torus(.080, .020, 20, 6), PLAIN, snout, m=m @ tr(0, -.012, 0), color=flat(PLUM * .55))
    put(b, vm.cylinder(.085, .085, .012, 16), PLAIN, snout, m=m @ tr(0, -.050, 0), color=flat("0A0608"))
    for i in range(10):
        a = 2 * math.pi * (i + .5) / 10
        c, s = math.cos(a), math.sin(a)
        put(b, vm.tube([(.088 * c, -.008, .088 * s), (.064 * c, .012, .064 * s), (.038 * c, .010, .038 * s)], .01, 5, [.0155, .011, .002]), PLAIN, snout, m=m, color=flat(TOOTH))
    for x, name in ((1, "_whisker_l"), (-1, "_whisker_r")):
        w = b.bone(name)
        for pts, rad in (([(.11, -.74, 1.60), (.20, -.88, 1.69), (.275, -.95, 1.72), (.35, -.99, 1.70)], [.030, .022, .014, .004]),
                         ([(.12, -.74, 1.49), (.235, -.85, 1.49), (.31, -.91, 1.465), (.38, -.95, 1.415)], [.028, .020, .013, .004])):
            put(b, vm.tube([(p[0] * x, p[1], p[2]) for p in pts], .02, 6, rad), INKED, w, color=flat(PLUM))
        # Small black eyes in a soft socket, with a highlight.
        put(b, vm.ellipsoid(.056, .058, .044, 12, 8), PLAIN, head, m=tr(.236 * x, -.742, 1.685), color=flat("0B0D10"))
        put(b, vm.ellipsoid(.014, .014, .010, 6, 5), PLAIN, head, m=tr(.246 * x, -.782, 1.708), color=flat("F4F1E6"), ao=False)


# ---------------------------------------------------------------- the harness

def belt(b, h, center, normal, weights, width, segs=34, gaps=()):
    """A strap round the hide in the plane through `center` square to `normal`."""
    n = Vector(normal).normalized()
    u = Vector((1, 0, 0))
    v = n.cross(u).normalized()
    pts, out = [], []
    for i in range(segs + 1):
        a = 2 * math.pi * i / segs
        d = u * math.cos(a) + v * math.sin(a)
        near = [h.on(Vector(center) + n * o, d).lerp(Vector(center) + n * o, 0) for o in (-width * .4, 0, width * .4)]
        far = max((q - (Vector(center) + n * o)).length for q, o in zip(near, (-width * .4, 0, width * .4)))
        pts.append(Vector(center) + d * (far + .014))
        out.append(d)
    r = [(p - Vector(center)).length for p in pts]  # pull it taut over the folds
    for _ in range(3):
        r = [max(r[i], (r[(i - 1) % segs] + r[(i + 1) % segs]) / 2 - .002) for i in range(segs)]
        r.append(r[0])
    pts = [Vector(center) + d * q for d, q in zip(out, r)]
    put(b, vm.ribbon(pts, out, width, .026), INKED, weights, color=lambda c: tuple(STRAP * (.92 + .08 * math.sin(c[0] * 40))))
    return pts, out


def harness(b, h):
    body, chest = h.body, h.chest
    belt(b, h, (0, .60, .68), (0, -.90, .42), body, .115)
    belt(b, h, (0, -.03, 1.13), (0, -.75, .66), h.weights, .105)
    for x, name in ((1, "_pack_l"), (-1, "_pack_r")):
        p = b.bone(name)
        at = tr(.600 * x, .56, .80) @ rot(y=8 * x)
        put(b, lump(.155, .31, .27, .022), INKED, p, m=at, color=lambda c: tuple(lerp(CANVAS * .82, CANVAS * 1.05, smoothstep(-.13, .13, c[2]))))
        lid = at @ tr(.006 * x, 0, .142)
        put(b, lump(.185, .34, .065, .018), INKED, p, m=lid, color=flat(STRAP))
        put(b, lump(.024, .055, .10, .006), METAL, p, m=at @ tr(.087 * x, 0, .085))
        put(b, lump(.022, .19, .042, .006), "team", p, m=at @ tr(.082 * x, 0, -.035), ao=False)
        for y in (-.105, .105):
            put(b, lump(.014, .026, .25, .004), PLAIN, p, m=at @ tr(.080 * x, y, 0), color=flat(STRAP * .8))
        # The strap plate that carries the box.
        put(b, lump(.05, .16, .20, .012), INKED, body, m=tr(.520 * x, .58, .82) @ rot(y=8 * x), color=flat(STRAP * .85))
    # The tank lies along his back on a cradle, its lights to either side.
    m = tr(0, .44, 1.375) @ rot(x=38) @ rot(x=90)
    put(b, vm.lathe([(.10, -.305), (.145, -.285), (.166, -.235), (.172, -.06), (.172, .09), (.166, .205), (.135, .265), (.06, .300)], 22), INKED, chest, m=m,
        color=lambda c: tuple(lerp(IVORY * .80, IVORY, smoothstep(-.3, .1, c[1]))))
    put(b, vm.band(-.055, .030, .1765, .1765, 2, .012, 22), "var:_water_mat", chest, m=m, ao=False)
    for y in (-.165, .125):
        put(b, vm.band(y - .018, y + .018, .183, .183, 2, .02, 22), METAL, chest, m=m)
    put(b, vm.lathe([(.055, .285), (.055, .335), (.038, .345), (.038, .395)], 12), METAL, chest, m=m)
    put(b, lump(.32, .46, .07, .02), INKED, chest, m=m @ rot(x=-90) @ tr(0, 0, -.165), color=flat(STRAP * .9))
    for x in (1, -1):
        put(b, lump(.030, .30, .035, .008), "team", chest, m=m @ rot(x=-90) @ tr(.163 * x, 0, -.135), ao=False)
    # The hose: off the valve, over his left shoulder, to the corner of his mouth.
    top = m @ Vector((0, .39, 0))
    pts = [Vector(top), Vector(top) + Vector((.02, -.03, .10)), Vector((.13, .06, 1.90)), Vector((.29, -.10, 1.93)), Vector((.40, -.30, 1.82)), Vector((.41, -.50, 1.64)), Vector((.35, -.66, 1.50)), Vector((.255, -.785, 1.43))]
    fine = []
    for i in range(len(pts) - 1):
        a, p, q, e = pts[max(i - 1, 0)], pts[i], pts[i + 1], pts[min(i + 2, len(pts) - 1)]
        for t in (0, .5):
            fine.append(.5 * (2 * p + (q - a) * t + (2 * a - 5 * p + 4 * q - e) * t * t + (3 * p - a - 3 * q + e) * t ** 3))
    fine.append(pts[-1])

    def along(co):
        y = FORWARD - co[2] / S
        t = smoothstep(.0, -.55, y)
        return {chest: 1 - t, h.head: t}
    put(b, vm.tube(fine, .030, 8), METAL, along)
    end = (pts[-1] - pts[-2]).normalized()
    put(b, vm.cylinder(.040, .050, .10, 10, .008), INKED, h.head, m=aim(pts[-1] - end * .06, end), color=flat(STRAP))
    # Beacon on his right shoulder.
    at = tr(-.215, .02, h.on((-.215, .02, 1.2), (0, 0, 1)).z - .012) @ rot(y=-14) @ rot(x=90)
    put(b, vm.lathe([(.066, 0), (.066, .03), (.052, .045)], 12), METAL, chest, m=at)
    put(b, vm.lathe([(.046, .04), (.047, .085), (.034, .125), (.010, .142)], 12), "var:_beacon_mat", chest, m=at, ao=False)
    # Mission patch at his throat: a navy disc, an ivory rim, an orbit and a star.
    p = h.on((0, -.18, 1.17), (0, -1, 0), -.012)
    at = aim(p, (0, -1, .10))
    put(b, vm.cylinder(.125, .125, .03, 22), INKED, chest, m=at, color=flat(NAVY))
    face_ = at @ tr(0, .031, 0)
    put(b, vm.torus(.113, .011, 22, 5), PLAIN, chest, m=face_, color=flat("F1EAD8"))
    arc = [(.058 * math.cos(a), 0, .058 * math.sin(a)) for a in (math.radians(-60 + 27 * i) for i in range(11))]
    put(b, vm.tube(arc, .012, 5), PLAIN, chest, m=face_, color=flat("F1EAD8"))
    put(b, vm.ellipsoid(.021, .012, .021, 8, 6), PLAIN, chest, m=face_ @ tr(.040, 0, -.050), color=flat(STRAP))
    # Team light on the chest strap and over his tail.
    for x in (1, -1):
        q = h.on((0, -.05, 1.14), (.55 * x, -.80, .10), .012)
        put(b, lump(.115, .026, .038, .008), "team", h.weights, m=tr(*q) @ rot(z=38 * x) @ rot(x=-40), ao=False)
    q = h.on((0, .9, .55), (0, .75, .66), .020)
    put(b, lump(.24, .030, .045, .010), "team", body, m=tr(*q) @ rot(x=-42), ao=False)
    put(b, lump(.30, .024, .085, .010), INKED, body, m=tr(*(q + Vector((0, -.010, -.008)))) @ rot(x=-42), color=flat(STRAP))


# ---------------------------------------------------------------- curled up

def ball(b):
    """The Cannonball: back plates rolled shut, the harness round the middle,
    all eight feet folded in at the two sides."""
    bone, m = b.bone("_ball"), None
    here = tr(0, 0, 0)

    def field(p):
        a = np.arctan2(p[:, 2], p[:, 1])
        d = k.ell(p, (0, 0, 0), (.555, .60, .60))
        g = np.abs(np.sin(a * 4.5)) ** .6
        return d - .030 * g * np.clip(1.25 - np.abs(p[:, 0]) * 1.5, .2, 1)

    def paint(c):
        a = math.atan2(c[2], c[1])
        g = abs(math.sin(a * 4.5)) ** .6
        base = [MOSS, LIGHT, DEEP * .7 + MOSS * .3][int(((a / (2 * math.pi)) % 1) * 9) % 3]
        side = smoothstep(.36, .54, abs(c[0]))
        base = base * (1 - side) + PALE * .85 * side
        return tuple(np.clip(base * (.60 + .42 * g), 0, 1))
    s = 1 / S
    put_ball = lambda bm, role, color=None, m=None, **kw: b.add(bm, role, bone, at="_ball", local=vm.scl(S, S, S) @ rot(x=-90) @ (m if m else tr()), color=color, **kw)
    put_ball(skin(field, (-.66, -.72, -.72), (.66, .72, .72), .040, 2300), INKED, paint)
    pts = [Vector((0, .645 * math.cos(a), .645 * math.sin(a))) for a in (2 * math.pi * i / 30 for i in range(31))]
    put_ball(vm.ribbon(pts, [p.normalized() for p in pts], .115, .03), INKED, flat(STRAP))
    for x in (1, -1):
        for i in range(4):
            a = math.radians(45 + 90 * i)
            c, t = math.cos(a), math.sin(a)
            put_ball(vm.ellipsoid(.10, .13, .13, 10, 7), INKED, flat(LIGHT * .5 + MOSS * .5), tr(.475 * x, .255 * c, .255 * t))
            for j in (-1, 0, 1):
                e = a + j * .27
                put_ball(vm.tube([(.555 * x, .235 * math.cos(e), .235 * math.sin(e)), (.605 * x, .15 * math.cos(e), .15 * math.sin(e)), (.575 * x, .075 * math.cos(e), .075 * math.sin(e))], .02, 5, [.030, .023, .003]), INKED, flat(CLAW))
        put_ball(vm.ellipsoid(.022, .050, .050, 10, 6), "team", None, tr(.578 * x, 0, 0), ao=False)
    del here, m, s


def husk(b):
    """Dry Spell: a shrunken brown tun, pinched into eleven ridges."""
    bone = b.bone("_husk")

    def ridge(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        return np.abs(np.cos(a * 5.5 + .25 * np.sin(p[:, 2] * 9)))

    def field(p):
        d = k.ell(p, (0, 0, 0), (.50, .50, .46))
        r = np.hypot(p[:, 0], p[:, 1])
        near = np.clip(r / .30, 0, 1)
        d = d - (.055 * ridge(p) - .02) * near - .014 * np.sin(p[:, 2] * 30) * near
        return k.ss(d, k.ell(p, (0, 0, .50), (.12, .12, .10)), .08)

    def paint(c):
        g = float(ridge(np.array([list(c)]))[0])
        w = smoothstep(0, .30, math.hypot(c[0], c[1]))
        v = HUSKC * lerp(.62, lerp(.50, 1.12, g), w) * (1 + .07 * math.sin(c[2] * 30))
        return tuple(np.clip(v, 0, 1))
    at = vm.scl(S, S, S) @ rot(x=-90)
    b.add(skin(field, (-.62, -.62, -.56), (.62, .62, .56), .036, 1900), INKED, bone, at="_husk", local=at, color=paint)
    for i in range(11):  # the claw tips still show between the ridges
        if i % 3 == 0:
            a = 2 * math.pi * (i + .5) / 11
            p = Vector((.44 * math.cos(a), .44 * math.sin(a), -.24))
            q = p + Vector((.08 * math.cos(a), .08 * math.sin(a), -.05))
            b.add(vm.tube([p, p.lerp(q, .6) + Vector((0, 0, .015)), q], .02, 5, [.026, .019, .003]), INKED, bone, at="_husk", local=at, color=flat(CLAW * .85))


def build(b):
    h = Hide(b)
    put(b, skin(h.field, (-1.0, -1.16, -.06), (1.0, 1.52, 1.96), .034, 11000), INKED, h.weights, color=h.paint)
    limbs(b)
    face(b, h)
    harness(b, h)
    ball(b)
    husk(b)
