"""Shared pieces of the Flagship set 14 skins (North Star, Thirteenth Moon,
Nightmare, Thing In The Walls, Smoke And Mirrors): repainting a whole default
body, cloth that follows the shoulders, and small shapes."""

import math

import bmesh
import vm
from skinkit import Swap, look, rgb
from skins import _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

PLAIN = "rgb:FFFFFF"


def repaint(s, rows, roles=None, drop=()):
    """A `change` for Skin.body(): every painted piece takes the row (default
    color -> new color, as the pens write them, or a paint function) nearest
    to its own color; `roles` does the same for named materials ("hull",
    "rgb:C99C52"). Turns the skin's color swap off, so that what the script
    says is what comes out."""
    s.swap = Swap({})
    keys = [(rgb(a), c) for a, c in rows.items()]

    def put(p, new):
        role, paint = look(new)
        if role.startswith(PLAIN) and "+ink" in role and "+ink" not in p["role"]:
            role = role.replace("+ink", "")
        p["role"], p["color"] = role, paint

    def change(p):
        if any(f(p) for f in drop):
            return False
        role = p["role"]
        if p["color"] is not None and role.startswith(PLAIN):
            c = p["color"](next(iter(p["bm"].verts)).co)
            put(p, min(keys, key=lambda q: sum((x - y) ** 2 for x, y in zip(q[0], c)))[1])
        elif roles:
            new = roles.get(role.split("+")[0])
            if new is not None:
                put(p, new)
        return True
    return change


def shoulders(b, share=.55, lo=.15, hi=.34):
    """Weights for a short cape in torso coordinates that lifts with the arms."""
    torso, arms = b.bone("torso"), (b.bone("arm_l", "upper"), b.bone("arm_r", "upper"))

    def rule(co):
        w = smoothstep(lo, hi, abs(co[0])) * share
        return {torso: 1 - w, arms[0 if co[0] > 0 else 1]: w} if w > 0 else {torso: 1}
    return rule


def capelet(s, y0, y1, top, foot, out, lining, edge, a0=-180, a1=180, folds=9, deep=.012, nu=40, nv=5, curve=.75, team=None, share=.55, hem=None):
    """A short cape over the shoulders. `team` (0..1 down it) sews a band of
    team light round it."""
    at = sky.hang(a0, a1, y0, y1, top, foot, folds, deep, hem, curve)
    pen = s.on("torso", weights=shoulders(s.b, share))
    sky.cloth(pen, at, nu, nv, out, lining, edge, sides=a1 - a0 < 359)
    if team is not None:
        pen.add(sky.strip(at, .0, 1, team - .035, team + .035, nu, .006, .010), "team", ao=False)
    return at


def skirt(s, y0, y1, top, foot, out, lining, edge, a0=-180, a1=180, folds=9, deep=.02, nu=44, nv=8, hem=None, curve=1.1, team=None, weights=None):
    """A skirt or coat tails in hips coordinates whose hem goes with the legs."""
    from skins import _court as court
    at = sky.hang(a0, a1, y0, y1, top, foot, folds, deep, hem, curve)
    pen = s.on("hips", weights=weights or court.legs(s.b))
    sky.cloth(pen, at, nu, nv, out, lining, edge, sides=a1 - a0 < 359)
    if team is not None:
        pen.add(sky.strip(at, .0, 1, team - .012, team + .012, nu, .006, .010), "team", ao=False)
    return at, pen


def disc(r, thick=.012, n=20):
    """A flat round plate facing +Z."""
    return vm.moved(vm.cylinder(r, r, thick, n), rot(x=90) @ tr(0, 0, 0))


def almond(w, h, thick=.006, n=8, bow=1.0):
    """The shape of an eye facing +Z, w and h in full."""
    pts = [(w / 2 * math.cos(math.pi * i / n), h / 2 * math.sin(math.pi * i / n) ** bow) for i in range(n + 1)]
    pts += [(-w / 2 * math.cos(math.pi * i / n), -h / 2 * math.sin(math.pi * i / n) ** bow) for i in range(1, n)]
    return vm.slab(pts, thick, 0)


def dome(r, flat=.45, n=14, rows=4):
    """A shallow lens facing +Z: r wide, r * flat deep."""
    pts = [(r * math.cos(math.pi / 2 * i / rows), r * flat * math.sin(math.pi / 2 * i / rows)) for i in range(rows + 1)]
    return vm.moved(vm.lathe(pts, n), rot(x=90))


def eye(pen, w, h, iris, m=None, white="F4F0E2", pupil="120A1C", rim="1A1226", lid=None, look_at=(0, 0), slit=.35, glow=True):
    """An open eye facing +Z: rim, white, iris and an upright pupil."""
    m = m or tr()
    pen.add(almond(w * 1.22, h * 1.34, .012), rim, m, flat=True)
    pen.add(almond(w, h, .012), white + ("b" if glow else "") + "n", m @ tr(0, 0, .005), flat=True)
    x, y = look_at[0] * w * .2, look_at[1] * h * .15
    r = h * .42
    pen.add(vm.moved(vm.cylinder(r, r * .9, .010, 14), rot(x=90)), iris, m @ tr(x, y, .006), flat=True)
    pen.add(almond(r * 2 * slit, r * 1.7, .008, 5), pupil, m @ tr(x, y, .019), flat=True)
    if glow:
        pen.add(vm.moved(vm.cylinder(r * .24, r * .24, .006, 8), rot(x=90)), "FFFFFFbn", m @ tr(x - r * .4, y + r * .42, .021), flat=True)
    if lid:
        pen.add(vm.tube([Vector((w * .6 * (i / 8 * 2 - 1), h * .66 * (1 - (i / 8 * 2 - 1) ** 2) + .002, .012)) for i in range(9)], h * .13, 5), lid, m)


def ray(long, wide, deep=None, tail=.0):
    """A faceted needle along +Y from the origin, its foot tail below it."""
    d = deep or wide * .5
    bm = bmesh.new()
    v = [bm.verts.new(p) for p in ((0, long, 0), (wide, long * .12, 0), (0, long * .12, d), (-wide, long * .12, 0), (0, long * .12, -d), (0, -tail, 0))]
    for i in range(4):
        a, c = v[1 + i], v[1 + (i + 1) % 4]
        bm.faces.new((v[0], a, c))
        bm.faces.new((v[5], c, a))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def cuff(s, arm, y0, y1, r0, r1, out, lining, edge, folds=5, deep=.008):
    """A flared sleeve end on the forearm, in arm coordinates."""
    at = sky.hang(-180, 180, y0, y1, (r0, r0), (r1, r1), folds, deep, None, .9)
    sky.cloth(s.on(arm), at, 22, 3, out, lining, edge, thick=.010, bead=.007)


def bones(b, name, joint=None):
    """Weights of a whole arm or leg in its own coordinates."""
    return b.arm(name, -.29) if name.startswith("arm") else b.leg(name, -.46, -.86)[0]


def hangs(b, node, low, like, lo, hi, share=.5, across=.12, soft=.16):
    """sky.follow() for cloth on two pivots: below `low` it swings on that."""
    first, second = b.bone(node), b.bone(low)
    legs = (b.bone("leg_l", "thigh"), b.bone("leg_r", "thigh"))
    here = b.mat(like).inverted() @ b.mat(node)
    y = b.mat(node).inverted() @ b.mat(low).translation

    def rule(co):
        co = here @ co
        at = b.mat(node).inverted() @ (b.mat(like) @ co)
        leg = smoothstep(hi, lo, co[1]) * share
        left = smoothstep(-across, across, co[0])
        down = smoothstep(y.y + soft, y.y - soft, at.y)
        out = {first: (1 - leg) * (1 - down), second: (1 - leg) * down, legs[0]: leg * left, legs[1]: leg * (1 - left)}
        return {q: w for q, w in out.items() if w > 0}
    return rule


def spread(row, n):
    """`row` stretched to n values: widths for a line of n points."""
    out = []
    for i in range(n):
        t = i / max(n - 1, 1) * (len(row) - 1)
        j = min(int(t), len(row) - 2)
        out.append(lerp(row[j], row[j + 1], t - j))
    return out
