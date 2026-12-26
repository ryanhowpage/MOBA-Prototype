"""Shattered Moon (Deep Space): Kessler.

She took a piece of the moon and it came with her. A helmet, shoulders and shins
of broken moon crust with craters in it, a cracked breastplate over cold blue
light, a crescent in two halves behind her head (_moon) and chips of gray stone
on her own ring (_scraps). A torn cloak of night sky hangs from her shoulders
(_cape).
"""

import math

import numpy as np
import skinkit
import vm
from skinkit import Skin
from skins import _stones as st
from skins._fur import blend, put, rgb, smooth
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import o6kit as k

PALE, SHADE, DUST = "EEF0F6", "9AA2B8", "C6CBDA"
COLD = "8AC4FF"


def craters(rows):
    """Height of the ground round craters (middle, radius)."""
    def height(p):
        h = np.zeros(len(p))
        for c, r in rows:
            x = np.linalg.norm(p - np.array(c, float), axis=1) / r
            h += .24 * r * np.exp(-((x - 1) / .24) ** 2) - np.where(x < 1, .34 * r * (1 - x * x), 0)
        return h
    return height


def ground(rows, seed=1, scale=1.0):
    """The paint that goes with them: dark floors, bright rims, gray seas."""
    sea = st.wobble(seed, .5, scale)

    def tint(p):
        c = k.mix(np.tile(k.srgb(PALE), (len(p), 1)), k.srgb(DUST), np.clip(.35 + 1.4 * sea(p), 0, 1))
        for at, r in rows:
            x = np.linalg.norm(p - np.array(at, float), axis=1) / r
            c = k.mix(c, k.srgb(SHADE), k.step(1.0, .55, x) * .85)
            c = k.mix(c, k.srgb("FFFFFF"), np.exp(-((x - 1.05) / .18) ** 2) * .7)
        return c
    return k.paint(tint)


def crack(s, node, pts, r=.008, local=None):
    """A line of cold light in the crust."""
    s.on(node).add(vm.tube([Vector(p) for p in pts], r, 4, [r * (.4 if i in (0, len(pts) - 1) else 1) for i in range(len(pts))]), COLD + "g", local=local)


def helmet(s):
    ctr = np.array((0, .015, 0))
    on = lambda yaw, up, r=.186: tuple(ctr + r * np.array((math.sin(math.radians(yaw)) * math.cos(math.radians(up)), math.sin(math.radians(up)), math.cos(math.radians(yaw)) * math.cos(math.radians(up)))))
    pits = [(on(-62, 34), .062), (on(48, 52), .040), (on(105, 12), .070), (on(170, 30), .078), (on(-128, 6), .050), (on(-160, 62), .042), (on(140, -22), .038), (on(-28, 66), .030)]
    dent = craters(pits)

    def field(p):
        d = k.ell(p, tuple(ctr), (.186, .188, .186)) - dent(p)
        return k.ss(d, k.ell(p, (0, .005, .200), (.128, .088, .100)), .016)
    yaws = [360.0 * i / 30 for i in range(30)]
    bm = k.sculpt(field, tuple(ctr), yaws, [-72, -52, -36, -24, -15, -7, 0, 7, 15, 24, 34, 45, 57, 72], .4)
    put(s, "head", bm, ground(pits, 3))
    visor = vm.sphere_patch(.176, -56, 56, -31, 29, 16, 8, center=(0, .012, -.004))
    put(s, "head", visor, lambda co: blend(rgb("0E1834"), rgb("3A5AA8"), smoothstep(-.02, .10, co.y)), metal=True)
    # A few stars and one thin light in the dark glass.
    for x, y, r in ((-.055, .030, .0065), (-.028, .052, .0045), (.040, .040, .0055), (.064, .012, .0040), (-.074, -.012, .0040)):
        z = math.sqrt(max(.177 ** 2 - x * x - y * y, 0)) - .003
        s.on("head").add(vm.ellipsoid(r, r, .003, 6, 3), "E8F2FFg", local=tr(x, y + .012, z))
    arc = [Vector((math.sin(math.radians(a)) * .177, -.036 - .012 * math.cos(math.radians(a * 2)), math.cos(math.radians(a)) * .177 - .004)) for a in range(-34, 35, 8)]
    s.on("head").add(vm.tube(arc, .0055, 5), "core")
    crack(s, "head", [on(8, 28, .192), on(2, 40, .192), on(12, 49, .193), on(4, 62, .193), on(16, 74, .192)], .007)
    crack(s, "head", [on(12, 49, .192), on(26, 55, .192), on(34, 50, .191)], .005)
    # Seal and collar.
    put(s, "head", vm.torus(.118, .024, 20, 6), "4A5070", metal=True, local=tr(0, -.150, 0))
    put(s, "head", vm.torus(.132, .010, 20, 4), SHADE, metal=True, local=tr(0, -.166, 0), ink=False)


def crust(s, node, at, r, seed, pits, yaw0=0, yaw1=360, low=8, high=84, turn=(0, 0, 0), jag=13, cols=18):
    """A piece of shell from a small moon, its edge broken off."""
    rnd = np.random.default_rng(seed)
    edge = rnd.uniform(-jag, jag, cols + 1)
    edge[-1] = edge[0] if yaw1 - yaw0 >= 360 else edge[-1]
    dent = craters(pits)
    g = []
    for i in range(cols + 1):
        y = math.radians(lerp(yaw0, yaw1, i / cols))
        col = []
        for j in range(7):
            e = math.radians(lerp(low + edge[i], high, j / 6))
            d = np.array([math.sin(y) * math.cos(e), math.sin(e), math.cos(y) * math.cos(e)]) * np.array(r)
            u = d / np.linalg.norm(d)
            col.append(tuple(d + u * dent(np.array([d]))[0]))
        g.append(col)
    out, back = k.shell(g, .024)
    m = tr(*at) @ rot(*turn)
    put(s, node, out, ground(pits, seed), local=m)
    s.on(node).add(back, "5A9CFFg", local=m)
    return m


def moon(s):
    """The crescent, in two halves that fit where it cracked."""
    R, open_ = .60, math.radians(52)
    c = Vector((0, .02, 0))
    rng = np.random.default_rng(8)
    jag = rng.uniform(-.055, .055, 12)
    wide = lambda a: .285 * max(.0, .5 - .5 * math.cos(a - open_)) ** .85 + .004
    spots = [(.30, .47, .078, 1), (-.32, .46, .062, 1), (.62, .52, .040, 1), (.80, .43, .056, 1), (1.25, .50, .044, 1), (-.75, .51, .046, 1), (-1.15, .50, .034, 1), (.05, .52, .034, 1), (1.65, .54, .030, 1),
             (.10, .46, .080, -1), (.52, .50, .054, -1), (-.42, .48, .064, -1), (.95, .48, .050, -1), (-.90, .51, .036, -1), (1.40, .51, .036, -1)]
    pits = [((math.sin(open_ + math.pi + a) * r, math.cos(open_ + math.pi + a) * r, .095 * z), size) for a, r, size, z in spots]
    dent = craters(pits)
    mid = open_ + math.pi

    def at(a, q):
        """Point q (0..12) round the section at angle a from the top."""
        t = 2 * math.pi * q / 12
        w = wide(a)
        u, z = .5 - .5 * math.cos(t), math.sin(t)
        r = R - w * u
        deep = (.105 * (w / .285) ** .7) * abs(z) ** .8 * math.copysign(1, z)
        p = np.array([math.sin(a) * r, math.cos(a) * r, deep])
        h = dent(np.array([p]))[0] * abs(z)
        return Vector((p[0], p[1], p[2] + math.copysign(h, z))) + c
    for i, (a0, a1) in enumerate(((mid + .035, mid + 2.86), (mid - 2.86, mid - .035))):
        node = "_moon[%d]" % i
        n = 28
        bm = vm.bmesh.new()
        rows = []
        for j in range(n + 1):
            t = j / n
            a = lerp(a0, a1, t)
            near = (1 - t) if i == 0 else t        # 1 at the break
            pull = max(0, (near - .80) / .20)
            rows.append([bm.verts.new(at(a + jag[q] * pull, q)) for q in range(12)])
        for p, w in zip(rows, rows[1:]):
            for q in range(12):
                r = (q + 1) % 12
                bm.faces.new((p[q], p[r], w[r], w[q]))
        ends = [rows[0], rows[-1]]
        cut = ends[0] if i == 0 else ends[1]
        bm.faces.new(ends[1] if i == 0 else ends[0])
        vm.bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        cap = [v.co.copy() for v in cut]
        lit = vm.bmesh.new()
        o = sum(cap, Vector()) / 12
        push = Vector((math.cos(mid), -math.sin(mid), 0)) * (-.012 if i == 0 else .012)
        vs, m = [lit.verts.new(o.lerp(v, .97)) for v in cap], lit.verts.new(o + push)
        back = lit.verts.new(o - push * 2)
        for q in range(12):
            lit.faces.new((vs[q], vs[(q + 1) % 12], m))
            lit.faces.new((vs[(q + 1) % 12], vs[q], back))
        vm.bmesh.ops.recalc_face_normals(lit, faces=lit.faces)
        s.on(node, like="_halo").add(lit, COLD + "g")
        put(s, node, bm, ground([(tuple(np.array(p) + np.array(c)), r) for p, r in pits], 5, .5), local=s.b.mat(node).inverted() @ s.b.mat("_halo"))
        # The craters: a bright rim round a dark floor, flat on either face.
        for a, r, size, z in spots:
            if (a > 0) != (i == 0) or abs(a) < size:
                continue
            a += mid
            w = wide(a)
            q = Vector((math.sin(a) * r, math.cos(a) * r, 0)) + c
            u = (R - r) / w
            up = (.105 * (w / .285) ** .7) * (max(1 - (2 * u - 1) ** 2, 0) ** .4) - .06 * size
            tilt = Vector((math.sin(a), math.cos(a), 0)) * (.5 - u) * 1.2 + Vector((0, 0, 1))
            m = k.place(q + Vector((0, 0, up * z)), Vector((tilt.x, tilt.y, z)))
            half = s.b.mat(node).inverted() @ s.b.mat("_halo") @ m
            size *= .72
            put(s, node, vm.moved(vm.torus(size, size * .20, 14, 5), rot(x=90)), "FFFFFF", local=half, ink=False)
            put(s, node, vm.ellipsoid(size * .92, size * .92, size * .10, 12, 4), "8088A4", local=half, ink=False)
        # Cracks running away from the break, on both faces.
        for z in (3, 9):
            way = 1 if i == 0 else -1
            line = []
            for a, q in ((.10, 0), (.24, .9), (.36, -.5), (.52, .5), (.66, -.2)):
                p = at(mid + way * a, z + q)
                line.append(p + Vector((0, 0, .004 if z == 3 else -.004)))
            s.on(node, like="_halo").add(vm.tube(line, .008, 4, [.010, .009, .008, .006, .003]), COLD + "g")


def armor(s):
    # The breastplate broke in three; the light is what was under it.
    s.on("torso").add(k.shard(k.slate([(-.115, .30), (.0, .235), (.115, .30), (.135, .55), (-.135, .55)], .150, .110, shrink=.8), .004), COLD + "g", flat=True)
    parts = (([(-.150, .335), (-.030, .290), (-.040, .390), (.012, .440), (-.022, .560), (-.120, .610), (-.165, .540)], (-.006, .0, .004), (0, -13, 0)),
             ([(.030, .455), (.145, .470), (.165, .550), (.115, .612), (.0, .575)], (.006, .004, .004), (0, 13, 0)),
             ([(-.012, .280), (.020, .225), (.140, .320), (.152, .450), (.028, .430), (-.022, .380)], (.006, -.006, .004), (0, 12, 0)))
    for i, (o, at, turn) in enumerate(parts):
        m = tr(*at) @ rot(*turn)
        put(s, "torso", k.shard(k.slate(o, .190, .115, shrink=.80), .007), (PALE, DUST, PALE)[i], local=m, flat=True)
    for i, (x, y, r) in enumerate(((-.090, .485, .026), (.085, .375, .022), (.090, .535, .018), (-.095, .385, .014))):
        z = .186 - abs(x) * .22
        put(s, "torso", vm.moved(vm.torus(r, r * .28, 12, 4), rot(x=90)), "FFFFFF", local=tr(x, y, z), ink=False)
        put(s, "torso", vm.ellipsoid(r * .9, r * .9, .004, 10, 3), SHADE, local=tr(x, y, z + .001), ink=False)
    # Shoulders: the wide outer crust, chipped at the bottom.
    for name, q in (("arm_l", 1), ("arm_r", -1)):
        r = (.150, .118, .150)
        pits = [((.105 * q, .060, .070), .042), ((.075 * q, .078, -.075), .036), ((.128 * q, .030, -.030), .026), ((.030 * q, .108, .020), .024)]
        crust(s, name, (.030 * q, .010, 0), r, 12 + q, pits, low=-6, turn=(0, 0, -24 * q))
        s.on(name).add(vm.torus(.082, .013, 18, 5), "team", local=tr(.004 * q, -.105, 0) @ scl(1, 1, 1.05))
    for name, q in (("leg_l", 1), ("leg_r", -1)):
        plate = k.slate([(-.050, -.135), (.052, -.120), (.066, .060), (.020, .125), (-.058, .080)], .040, -.012, shrink=.74)
        put(s, name, k.shard(plate, .006), PALE, local=tr(.004 * q, -.570, .082), flat=True)
        s.on(name).add(k.plate([(-.040, -.150), (.044, -.135), (.052, .080), (.0, .140), (-.046, .090)], .012, 0), COLD + "g", local=tr(.004 * q, -.570, .072), flat=True)
        put(s, name, k.shard(k.slate([(-.045, -.040), (.045, -.050), (.056, .020), (.0, .058), (-.052, .026)], .034, -.010), .005), DUST, local=tr(0, -.405, .078), flat=True)
        put(s, name, k.shard(k.slate([(-.055, -.090), (.050, -.110), (.070, .060), (-.060, .080)], .034, -.012), .006), DUST, local=tr(.084 * q, -.170, .020) @ rot(y=82 * q), flat=True)


def rocks(s):
    """Chips of the moon in place of her scrap, each on its own pivot."""
    sizes = (.115, .080, .130, .092, .105, .076, .120)
    for i, r in enumerate(sizes):
        f = k.cut_stone(30 + i, 11, (r, r * .78, r * .92), .20, .007)
        yaws, pitches = k.turn(12, 7)
        bm = k.sculpt(f, (0, 0, 0), yaws, pitches, r * 2)
        node = "_scraps[%d]" % i
        put(s, node, bm, (PALE, DUST, "AEB6C8")[i % 3], flat=True)
        p = [k.on_field(f, (0, 0, 0), a, b, .002, r * 2)[0] for a, b in ((20, 55), (48, 30), (35, 8), (66, -18), (52, -46))]
        s.on(node).add(vm.tube(p, .007, 4, [.003, .008, .008, .007, .003]), COLD + "g")
    for i in range(9):
        a = 2 * math.pi * (i + .5) / 9
        r = (.030, .022, .036, .026)[i % 4]
        put(s, "_ring", k.shard([tuple(Vector(q) * r) for q in np.random.default_rng(i).normal(0, 1, (9, 3)) / 1.6], .003), (DUST, SHADE)[i % 2], local=tr(math.cos(a) * .52, .07 * math.sin(a * 3 + 1), math.sin(a) * .52), flat=True)


def cape(s):
    size = (.36, .84, 1.02, .16)
    put_at = tr(0, .615, -.165)
    bm = skinkit.cloth(*size, nx=14, ny=8)
    for v in bm.verts:       # a torn hem
        if v.co.y < -size[2] * .98:
            v.co.y += .085 * abs(math.sin(v.co.x * 17 + 1)) + .04 * math.sin(v.co.x * 41)
    night = lambda co: blend(rgb("16183C"), rgb("4A6AC8"), smoothstep(-.35, -1.0, co.y)) if co.y < -.35 else rgb("16183C")
    s.on("_cape", like="torso").add(bm, night, local=put_at)
    s.on("_cape", like="torso").add(skinkit.cape_light(*size, t=.70), "team", local=put_at)
    rng = np.random.default_rng(6)
    stars = []
    for i in range(26):
        u, t = rng.uniform(-.86, .86), rng.uniform(.10, .92)
        if .62 < t < .78:
            continue
        p = skinkit.on_cape(*size, u, t) + Vector((0, 0, -.020))
        r = rng.choice([.006, .008, .013])
        stars.append(vm.moved(vm.slab([(r * (1 if q % 2 == 0 else .34) * math.cos(math.pi * q / 4), r * 1.3 * (1 if q % 2 == 0 else .34) * math.sin(math.pi * q / 4)) for q in range(8)], .004, 0), tr(*p)))
    s.on("_cape", like="torso").add(vm.merge(*stars), "E8F0FFg", local=put_at)
    # Two moon chips pin it.
    for q in (-1, 1):
        put(s, "torso", k.shard(k.slate(k.hexagon(.045) if hasattr(k, "hexagon") else [(.045 * math.cos(a), .045 * math.sin(a)) for a in (math.pi * i / 3 for i in range(6))], .024, -.012), .005), PALE, local=tr(.130 * q, .640, -.130) @ rot(y=180 - 20 * q, x=-20), flat=True)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["helmet", "scraps", "pack", "patch", "blanket"] + list(range(5, 15)) + list(range(76, 89)) + list(range(100, 113)) + list(range(149, 156)))
    helmet(s)
    moon(s)
    armor(s)
    rocks(s)
    cape(s)
