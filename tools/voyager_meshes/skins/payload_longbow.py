"""Longbow (Deep Space): Payload.

The spotter as a forest scout. A long gray-green cloak (_cape) and a deep hood
(_hood is its tip) over the sealed helmet, a leaf clasp, a leather quiver full
of red fletching (_quiver), and in place of the designator a war bow of pale
steel: limbs on _limb_u and _limb_d, the string held at _nock, and an arrow
(_arrow) whose head carries the lens she marks her targets with.
"""

import math

import vm
from skinkit import Skin, curve, turned
from skins import _court as c
from skins._court import blend
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

MOSS, PINE, DEEP, LINING = "55705E", "34483E", "1C2824", "7A3428"
LEATHER, HIDE, STRAP = "6A4428", "3E2818", "8A5C36"
PALE, STEEL, GOLD = "E4E8EE", "AEB8C6", "D8B060"
RED, RED_D, SHAFT = "E8503C", "A82C24", "C9A070"


def hood(s):
    tip = s.b.bone("_hood")
    head = s.b.bone("head")
    here = s.b.mat("head").inverted() @ s.b.mat("_hood")
    pen = s.on("_hood", lambda co: (lambda w: {head: 1 - w, tip: w})(smoothstep(-.10, -.30, (here @ Vector(co)).z)), like="head")
    # Hoops from the face back to the drooping point: (z, y middle, half width, up, down)
    hoops = [(.150, .070, .150, .165, .215), (.128, .072, .176, .186, .235), (.060, .078, .192, .200, .250), (-.030, .082, .196, .198, .255), (-.120, .078, .172, .176, .225),
             (-.200, .070, .122, .140, .150), (-.275, .046, .072, .092, .080), (-.345, .008, .032, .044, .036), (-.385, -.022, .006, .010, .008)]
    n = 24

    def ring(z, y, w, up, dn, off=0.0):
        out = []
        for i in range(n):
            a = 2 * math.pi * i / n
            q = math.cos(a)  # 1 on top
            peak = .028 * max(0, q) ** 10
            out.append(Vector((math.sin(a) * (w + off) * (1 if q > -.3 else 1 - .30 * (-.3 - q)), y + (q * (up + off) + peak if q > 0 else q * (dn + off)), z + (.040 * max(0, q) ** 2 - .050 * max(0, -q)) * (1 if z > .05 else 0))))
        return out
    rows = [ring(*h) for h in hoops]
    lo = lambda co: blend(MOSS, PINE, smoothstep(.10, -.30, co.z) * .8 + .5 * smoothstep(0, -.15, co.y))
    skin = c._skin([ring(*hoops[2], -.016), ring(*hoops[1], -.016), ring(*hoops[0], -.014)] + rows)
    # The inner hoop closes the hood behind her face, in the dark.
    pen.add(skin, lambda co: DEEP_RGB if co.z > .02 and math.hypot(co.x / .180, (co.y - .07) / .20) < .985 else lo(co))
    pen.add(vm.tube([p + Vector((0, 0, .004)) for p in rows[0]] + [rows[0][0] + Vector((0, 0, .004))], .012, 6), GOLD + "n")
    pen.add(vm.tube([r[0] + Vector((0, .003, 0)) for r in rows[1:8]], .006, 4), PINE)


DEEP_RGB = tuple(int(DEEP[i:i + 2], 16) / 255 for i in (0, 2, 4))


def cloak(s):
    pen = s.on("_cape", c.cloak_rule(s.b, "_cape"), like="torso")
    rag = lambda u: 1 - .055 * abs(math.sin(u * 7.3 + .6)) - .035 * abs(math.sin(u * 17))
    cl = c.Cloak(top=.665, length=1.38, w0=.225, w1=.520, back=.185, sweep=.23, wrap=.170, folds=4, deep=.026, hem=rag)
    out, lining = cl.cloth(36, 10)
    here = s.b.mat("torso").inverted() @ s.b.mat("_cape")
    pen.add(out, lambda co: blend(blend(MOSS, PINE, smoothstep(.55, -.15, (here @ Vector(co)).y)), DEEP, smoothstep(-.30, -.74, (here @ Vector(co)).y) * .7))
    pen.add(lining, LINING)
    pen.add(cl.strip(.78, .806), "team")
    vine = [cl.at(u / 16 - 1, .885 + .022 * math.sin(u * 1.35), .010) for u in range(1, 32)]
    pen.add(vm.tube(vine, .006, 4), GOLD + "n")
    # The shoulder cape over it, front and back.
    t = s.on("torso")

    def at(a, v, off=0.0):
        r = math.radians(a)
        f = math.cos(r * 9) * .010 * v
        point = .060 * max(0, math.cos(r)) ** 6 * v
        return Vector((math.sin(r) * (lerp(.120, .300, v ** .72) + f + off), lerp(.735, .500, v ** 1.25) - point - .035 * max(0, -math.cos(r)) * v, math.cos(r) * (lerp(.110, .218, v ** .72) + f + off) - .012))
    grid = [[at(360 * i / 36, j / 5) for j in range(6)] for i in range(37)]
    t.add(c.sheet(grid, .014), lambda co: blend(MOSS, PINE, smoothstep(.72, .46, co.y)))
    t.add(vm.tube([at(360 * i / 36, 1.0, .002) for i in range(37)], .008, 4), GOLD + "n")
    for q in (-1, 1):  # the team's light along both shoulders, seen from the side and above
        t.add(c.sheet([[at(q * lerp(58, 122, i / 8), v, .010) for v in (.60, .70)] for i in range(9)], .010), "team")
    # The clasp: a leaf of silver.
    m = tr(0, .598, .176) @ rot(x=-34)
    leaf = [(0, -.066), (.030, -.030), (.040, .008), (.024, .044), (0, .070), (-.024, .044), (-.040, .008), (-.030, -.030)]
    t.add(k.plate(leaf, .018, .006), PALE + "m", m, flat=True)
    t.add(vm.tube([(0, -.085, .008), (0, 0, .014), (0, .060, .010)], .006, 4), GOLD + "m", m)
    for q in (-1, 1):
        for y in (-.022, .012):
            t.add(vm.tube([(0, y, .013), (q * .026, y + .020, .010)], .004, 3), GOLD + "mn", m)


def fletch(pen, m, r=.013, ln=.17, h=.046, nock=True):
    """Three red vanes at the end of an arrow; the shaft runs along -Y."""
    for a in (0, 120, 240):
        pen.add(vm.slab([(r * .5, -.020), (r * .5, -.020 - ln), (h * .75, -.020 - ln * .80), (h, -.045), (h * .9, -.020)][::-1], .007, 0), RED if a else "FFE9DC", m @ rot(y=a))
    if nock:
        pen.add(vm.lathe([(r * 1.2, -.022), (r * 1.3, 0), (r * .8, .012)], 7), GOLD + "m", m)


def quiver(s):
    pen = s.on("_quiver")
    m = rot(z=17) @ rot(x=-7)
    pen.add(turned([(0, -.52), (.060, -.515), (.082, -.44), (.095, -.02), (.108, .040), (.098, .050), (.082, .036), (.076, -.05), (0, -.05)], 16), lambda co: blend(LEATHER, HIDE, smoothstep(-.10, -.50, co.y)), m)
    for y, r in ((-.45, .086), (-.24, .094), (.036, .106)):
        pen.add(vm.torus(r, .010, 16, 4), GOLD + "m" if y > 0 else HIDE, m @ tr(0, y, 0))
    pen.add(vm.tube([Vector((math.sin(i * .9) * .098, -.05 - .046 * i, math.cos(i * .9) * .098)) for i in range(9)], .006, 4), STRAP, m)
    for i, (x, z, up, lean) in enumerate(((0, .035, .30, 0), (.045, -.015, .25, -6), (-.045, -.012, .27, 6), (.030, .040, .21, -8), (-.022, -.045, .22, 3), (-.040, .036, .24, 9))):
        a = m @ tr(x, up, z) @ rot(z=lean, y=i * 40)
        pen.add(vm.cylinder(.010, .010, up + .06, 5), SHAFT, a @ tr(0, -(up + .06), 0))
        fletch(pen, a, .010, .15, .040)
    # The strap across her chest.
    t = s.on("torso")
    line = curve([Vector((-.200, .640, .070)), Vector((-.110, .520, .185)), Vector((.030, .390, .192)), Vector((.150, .275, .150)), Vector((.205, .215, .040))], 3)
    t.add(vm.ribbon(line, [Vector((p.x * .8, .15, max(.05, p.z))) for p in line], .046, .014), LEATHER)
    t.add(k.block(.060, .062, .020, .006), GOLD + "m", tr(.030, .390, .198) @ rot(z=-46), flat=True)


GRIP, LONG = -.40, .92


def limb_line(q, n=14):
    """From the grip out to the tip, in the bow's own space (z along the limb,
    y toward the archer): a slow bend with the tip turned forward again."""
    out = []
    for i in range(n + 1):
        t = i / n
        y = .325 * t ** 1.9 - .150 * smoothstep(.76, 1.05, t) - .055 * math.sin(math.pi * min(1, t * 2.6)) * (t < .385)
        out.append(Vector((0, y, q * LONG * (t - .05 * t ** 4))))
    return out


def bow(s):
    rifle = s.b.bone("_rifle")
    for q, name in ((1, "_limb_u"), (-1, "_limb_d")):
        pen = s.on(name)
        line = limb_line(q)
        n = len(line) - 1
        secs = [[(a * lerp(.034, .013, (i / n) ** .8), d * lerp(.021, .011, i / n)) for a, d in ((1, -.4), (.55, -1), (-.55, -1), (-1, -.4), (-.7, 1), (.7, 1))] for i in range(n + 1)]
        pen.add(k.sweep(line, (1, 0, 0), secs), lambda co: blend(STEEL, PALE, smoothstep(.1, .8, abs(co.z))))
        # Leaf-shaped plates and gold bindings on the limb.
        pen.add(k.sweep([p + Vector((0, -.018, 0)) for p in line[1:8]], (1, 0, 0), [[(a * w, d * .010) for a, d in ((1, 0), (0, -1), (-1, 0), (0, 1))] for w in (.004, .028, .034, .030, .022, .012, .003)]), GOLD + "m", flat=True)
        for i in (2, 9, 12):
            pen.add(vm.moved(vm.torus(lerp(.032, .015, i / n), .006, 9, 4), tr(*line[i]) @ (line[i + 1] - line[i - 1]).to_track_quat('Y', 'X').to_matrix().to_4x4() @ vm.scl(1, 1, .8)), GOLD + "m" if i > 2 else LEATHER)
        pen.add(vm.ellipsoid(.017, .017, .020, 7, 5), GOLD + "m", tr(*line[-1]))
        # Half the string: one end on the limb, the other in her fingers.
        nock, me = s.b.bone("_nock"), s.b.bone(name)
        a = line[-2] + Vector((0, .012, 0))
        z = Vector((0, -GRIP, 0))
        pts = [a.lerp(z, i / 6) for i in range(7)]

        def rule(co, a=a, z=z, me=me):
            w = min(max((Vector(co) - a).dot(z - a) / (z - a).length_squared, 0), 1)
            return {me: 1 - w, nock: w} if 0 < w < 1 else ({me: 1.0} if w <= 0 else {nock: 1.0})
        s.on(name, rule).add(vm.tube(pts, .0055, 4), "FFF4E0g")
    pen = s.on("_rifle")
    # The grip, wrapped, with an arrow shelf.
    pen.add(vm.loft([(-.115, .020, .024, 2.4), (-.075, .026, .030, 2.4), (0, .023, .034, 2.4), (.075, .026, .030, 2.4), (.115, .020, .024, 2.4)], 10), HIDE, tr(0, GRIP - .010, .06) @ rot(x=90))
    for i in range(7):
        pen.add(vm.torus(.0275, .006, 9, 4), STRAP, tr(0, GRIP - .010, .06 + .018 * (i - 3)) @ rot(x=90) @ vm.scl(1, 1, 1.1))
    pen.add(k.block(.030, .045, .020, .005), GOLD + "m", tr(.030, GRIP + .005, .100), flat=True)
    # The arrow, with the lens in its head.
    a = s.on("_arrow")
    a.add(vm.cylinder(.011, .011, .70, 7), SHAFT, tr(0, -.700, .044))
    fletch(a, tr(0, .010, .044), .012, .17, .048)
    a.add(vm.torus(.014, .006, 8, 4), GOLD + "m", tr(0, -.665, .044))
    head = [(0, -.90), (.052, -.745), (.026, -.765), (.016, -.680), (-.016, -.680), (-.026, -.765), (-.052, -.745)]
    a.add(k.plate(head[::-1], .020, .006), PALE + "m", tr(0, 0, .044), flat=True)
    a.add(k.plate(head[::-1], .020, .006), PALE + "m", tr(0, 0, .044) @ rot(y=90), flat=True)
    a.add(vm.ellipsoid(.021, .034, .021, 9, 7), "var:_lens_mat", tr(0, -.775, .044))


def bracers(s):
    pen = s.on("arm_l")
    pen.add(vm.loft([(-.44, .062, .064, 2.2), (-.42, .068, .070, 2.2), (-.29, .078, .080, 2.2), (-.27, .074, .076, 2.2)], 14), LEATHER)
    for y in (-.31, -.355, -.40):
        pen.add(vm.torus(.075 - (-.31 - y) * .10, .006, 14, 4), HIDE, tr(0, y, 0))
    pen.add(k.plate([(0, -.070), (.026, -.02), (.020, .040), (0, .066), (-.020, .040), (-.026, -.02)], .014, .004), GOLD + "m", tr(.076, -.350, .020) @ rot(y=76), flat=True)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=list(range(21, 55)) + ["pack"] + list(range(148, 150)) + [151, 152, 153] + list(range(157, 164)) + [165, 166, 168, 169] + list(range(175, 181)) + list(range(193, 203)) + list(range(204, 216)) + ["designator"])
    hood(s)
    cloak(s)
    quiver(s)
    bow(s)
    bracers(s)
