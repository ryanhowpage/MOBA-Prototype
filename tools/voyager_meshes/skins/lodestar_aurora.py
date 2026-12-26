"""Aurora (Deep Space): Lodestar.

A sealed white helm with two lit eyes behind violet glass, and her own star
(_star) opened out into a halo behind it. White fur round the shoulders, a
night-sky cloak painted with the lights, and four real curtains of light
(_veil[0..3], outer halves on _veil_end) spread behind her.
"""

import math

import bmesh
import vm
from skinkit import Skin
from skins import _sky as sky
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SNOW, FROST, SILVER = "F6F7FF", "C9C8EC", "D9DEF2m"
NIGHT, INDIGO, VIOLET = "151043", "3A2A9C", "9A6BFF"


def patch(rx, ry, rz, az, el, nu=14, nv=7, power=.42):
    """A rounded window on an ellipsoid facing +Z, half as wide as `az` and as
    high as `el` degrees."""
    bm, rows = bmesh.new(), []
    for i in range(nu + 1):
        u = i / nu * 2 - 1
        h = max(1 - u * u, 0) ** power
        col = []
        for j in range(nv + 1):
            v = (j / nv * 2 - 1) * h
            a, e = math.radians(u * az), math.radians(v * el)
            col.append(bm.verts.new((math.sin(a) * math.cos(e) * rx, math.sin(e) * ry, math.cos(a) * math.cos(e) * rz)))
        rows.append(col)
    for a, c in zip(rows, rows[1:]):
        for j in range(nv):
            bm.faces.new((a[j], c[j], c[j + 1], a[j + 1]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0004)
    rim = [r[-1].co.copy() for r in rows if r[-1].is_valid] + [r[0].co.copy() for r in reversed(rows) if r[0].is_valid]
    return bm, rim


def helm(s):
    pen = s.on("head")
    c = Vector((0, .070, .004))
    at = tr(*c)
    pen.add(vm.ellipsoid(.156, .170, .160, 24, 14), lambda co: sky.mix(FROST, SNOW, smoothstep(-.16, .02, co[1])), at)
    glass, rim = patch(.1615, .1755, .1665, 47, 27)
    pen.add(glass, "2A1466m", at @ rot(x=-5))
    pen.add(vm.tube(rim, .0085, 5), SILVER, at @ rot(x=-5))
    for e in (-1, 1):
        # Two calm eyes, wide apart, lit from inside.
        eye, _ = patch(.166, .180, .1715, 7.5, 10.5, 8, 4)
        pen.add(eye, "F2F6FFg", at @ rot(x=-5) @ rot(y=19 * e))
        pen.add(vm.cylinder(.050, .046, .030, 16, .006), SILVER, at @ tr(.156 * e, 0, -.010) @ rot(z=-90 * e))
        pen.add(vm.cylinder(.028, .028, .012, 12, .003), "A884FFg", at @ tr(.173 * e, 0, -.010) @ rot(z=-90 * e))
    pen.add(vm.moved(sky.star(.040, .28, 4, .014, 1.5), tr(0, 0, 0)), "FFFFFFg", at @ tr(0, .142, .100) @ rot(x=-54), flat=True)
    # A neck ring, tucked into the fur.
    pen.add(vm.lathe([(.082, -.150), (.092, -.128), (.096, -.100), (.088, -.080)], 18), "4B3C9A")
    pen.add(vm.moved(vm.torus(.094, .010, 18, 5), tr(0, -.108, 0)), SILVER)


def halo(s):
    """The star itself: eight long points round an open ring, behind her head."""
    pen = s.on("_star")
    ring = vm.moved(vm.torus(.196, .0100, 26, 5), rot(x=90))
    pen.add(ring, "var:_star_mat", tr(0, 0, -.100))
    pen.add(vm.moved(vm.torus(.212, .0070, 26, 4), rot(x=90)), SILVER, tr(0, 0, -.100))
    for i in range(16):
        long = (.330 if i % 4 == 0 else .205) if i % 2 == 0 else .110
        w = .036 if i % 4 == 0 else .027 if i % 2 == 0 else .014
        m = rot(z=22.5 * i) @ tr(0, .205, -.100)
        pen.add(vm.moved(vm.tube([(0, 0, 0), (0, long * .5, 0), (0, long, 0)], w, 4, [w, w * .5, .001]), rot(y=45)), "var:_star_mat" if i % 2 == 0 else SILVER, m, flat=True)


def fur(s):
    """A thick ruff over the shoulders, in three rows of locks."""
    pen = s.on("torso")
    pen.add(vm.deform(vm.torus(1, .30, 24, 6), lambda co: Vector((co.x * (.232 + .02 * co.y), .745 + co.y * .20 - .030 * co.x * co.x - (.030 if co.z > 0 else 0) * co.z, co.z * .165 - .008))), SNOW)
    for row, (n, y, rx, rz, tilt, l, r) in enumerate(((19, .700, .255, .190, 126, .125, .038), (19, .748, .250, .185, 100, .115, .038), (15, .795, .205, .148, 62, .085, .034))):
        for i in range(n):
            a = 360 * (i + .5 * (row % 2)) / n
            w = math.radians(a)
            jig = .5 + .5 * math.sin(i * 7.3 + row * 2.1)
            p = Vector((math.sin(w) * rx, y - .030 * abs(math.sin(w)) ** 2 - .020 * max(0, math.cos(w)), math.cos(w) * rz - .008))
            m = tr(*p) @ rot(y=a + 14 * (jig - .5)) @ rot(x=tilt + 14 * (jig - .5)) @ tr(0, -.012, 0)
            length = l * (.85 + .35 * jig)
            pen.add(sky.tuft(length, r, .22), ("FAFAFFn", "FAFAFFn", "D6CCFFn")[(i + row) % 3], m)
    pen.add(vm.cylinder(.040, .038, .020, 16, .004), SILVER, tr(0, .690, .205) @ rot(x=78))
    pen.add(sky.star(.046, .30, 4, .014, 1.2), "FFFFFFg", tr(0, .692, .222) @ rot(x=-12), flat=True)


def cloak(s):
    pen = s.on("_cloak", like="torso")

    def at(u, t, lift=0.0):
        a = u * 2 - 1
        w = lerp(.250, .440, t ** .85)
        wave = .024 * math.cos(a * math.pi * 4) * smoothstep(0, .5, t)
        return Vector((a * w, .755 - 1.56 * t, -.185 - .060 * smoothstep(0, .12, t) - .210 * t + .215 * a * a * (1 - .25 * t) - wave - lift))

    def paint(co):
        # The lights as painted on the cloth: three slow waves over the night.
        y = (.755 - co[1]) / 1.56
        c = sky.mix(NIGHT, INDIGO, smoothstep(.15, 1.0, y))
        for low, amp, f, ph, hue, wide in ((.36, .060, 9, 0.4, "FF8AE0", .085), (.47, .070, 8, 1.6, "8F6BFF", .11), (.60, .060, 10, 3.0, "58B8FF", .10)):
            d = (y - low - amp * math.sin(co[0] * f + ph)) / wide
            c = sky.mix(c, hue, .85 * math.exp(-d * d * 2.2) if d > 0 else .85 * math.exp(-d * d * .9))
        return c
    grid_out = [[at(i / 22, j / 15) for j in range(16)] for i in range(23)]
    out, _ = k.shell(grid_out, .014)
    pen.add(out, paint)
    low = [[at(i / 11, j / 6, -.012) for j in range(7)] for i in range(12)]
    _, lining = k.shell(low, .004)
    pen.add(lining, "DAD6F6")
    pen.add(sky.strip(at, .02, .98, .845, .872, 24, .004, .009), "team")
    for u, t, size in ((.22, .16, .030), (.40, .24, .022), (.62, .15, .034), (.80, .26, .024), (.33, .74, .026), (.70, .76, .030), (.52, .80, .020)):
        pen.add(sky.star(size, .28, 4, .010, 1.3), "FFFFFFg", k.place(at(u, t, .012), Vector((u - .5, .12, -1))), flat=True)
    # Fur along the hem.
    for i in range(16):
        u = (i + .5) / 16
        jig = .5 + .5 * math.sin(i * 5.7)
        m = tr(*at(u, .965)) @ rot(z=180 - 40 * (u - .5)) @ rot(x=12 + 18 * jig)
        pen.add(sky.tuft(.090 + .02 * jig, .044, .2), ("FAFAFFn", "D6CCFFn")[i % 2], m)


def veils(s):
    """Curtains of light: tall folds, brightest along the lower edge, torn at
    the top. Violet, blue and rose."""
    for i in range(4):
        side = 1 if i < 2 else -1
        high = i % 2 == 0
        root, end = "_veil[%d]" % i, "_veil_end[%d]" % i
        pen = s.on(root, sky.bend(s.b, root, end, .36, .12, 0, side))
        reach = .80 if high else .72

        def at(u, t, lift=0.0, side=side, high=high, reach=reach):
            x = u * reach
            tall = (.46 if high else .36) * (.55 + .45 * math.sin(math.pi * min(u * 1.1 + .12, 1)) ** .7) * (1 + .13 * math.sin(u * 23 + (0 if high else 2)))
            z = -.030 * math.sin(u * 17) - .045 * t * math.sin(u * 9 + 1)
            y = -.04 + .10 * math.sin(u * 4.2) + t * tall
            return Vector((side * x, y, z - lift))
        bands = ((0, .10, "F3E9FFg"), (.10, .42, "8E63FFa" if high else "4FA8FFa"), (.42, .72, "5FB0FFa" if high else "9A6BFFa"), (.72, 1.0, "FF9BE6a"))
        for t0, t1, c in bands:
            grid = [[at(a / 22, lerp(t0, t1, b / (1 if t1 < .2 else 2))) for b in range(2 if t1 < .2 else 3)] for a in range(23)]
            if c.endswith("g"):
                pen.add(vm.tube([g[0] for g in grid], .010, 5, [.004] + [.010] * 21 + [.002]), c)
                continue
            front, _ = k.shell(grid, .003)
            pen.add(front, c)
        for a in range(3, 22, 4):
            u = a / 22
            top = .70 + .28 * math.sin(a * 2.2) ** 2
            pen.add(vm.tube([at(u, 0), at(u, top * .5), at(u, top)], .005, 4, [.006, .004, .001]), "E4D6FFg")
        # Held by a silver star at the shoulder blade.
        s.on(root).add(sky.star(.046, .34, 4, .018), SILVER, tr(0, 0, 0), flat=True)


def apron(s):
    pen = s.on("_apron", sky.follow(s.b, "_apron", "hips", -.66, -.10, .35), like="hips")

    def at(u, t, lift=0.0):
        a = u * 2 - 1
        w = lerp(.082, .128, t)
        y = .110 - .74 * t - (.075 * (1 - abs(a)) * smoothstep(.8, 1, t))
        return Vector((a * w, y, .168 + .060 * t - .030 * a * a + .006 * math.cos(a * 9) * t + lift))
    sky.cloth(pen, at, 10, 10, sky.fade("8A5BF0", "241A74", -.62, .06), "DAD6F6", SILVER, bead=.0075, sides=True)
    for i, (u, t) in enumerate(((.5, .16), (.36, .33), (.62, .50), (.42, .68))):
        pen.add(sky.star(.038 + .005 * i, .27, 4, .011, 1.35), "FFFFFFg", sky.pin(at, u, t, .012), flat=True)
    pen.add(sky.strip(at, .05, .95, .84, .872, 8), "team")


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["@_star", "tabard", 105, 108, 111, 114] + list(range(22, 42)) + list(range(71, 100)) + list(range(379, 404)))
    helm(s)
    halo(s)
    fur(s)
    cloak(s)
    veils(s)
    apron(s)
