"""Binary Star (Flagship): Gemini, two stars that circle each other.

Form 1, Two Embers: two suits of rough charcoal with one coal alight in each
chest, gold on the right, pale violet on the left. Form 2, First Light: smooth
suits lit from the chest outward, round suns for helmets, a stream of light
from one to the other. Form 3, Bright Pair: suits of light with rays round the
heads, sun arcs on the shoulders and one thin ring with two planets.
"""

import math

import vm
from skinkit import Skin
from skins._court import blend, sheet
from skins._duo import Put, SIDES, bend, others, patch
from skins._spirit import flat, repaint
from vm import Vector, lerp, rot, scl, smoothstep, tr
from voyagers import gemini as gm, o6kit as k

LAY = vm.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # outline x to Y, y to Z
CHAR, ASH, SOOT = "47434C", "A39CA6", "1E1B22"
# Light at the coal, in the middle, and far from it, for the gold star and the violet one.
WARM = {2: ("FFEDB8", "E2982F", "6E3B1E"), 3: ("FFF6D2", "FFC64A", "E08A22")}
COOL = {2: ("FBEEFF", "B57BD2", "43264F"), 3: ("FFFFFF", "EACBFF", "BC86E2")}
GLOW = {-1: "FFC04Ag", 1: "E0B4FFg"}
PALE = {-1: "FFF1C2g", 1: "F8E8FFg"}


def rock(rings, segs, seed, rough=.10, cap0=.4, cap1=.4):
    """A limb or a block of charcoal: a loft with its corners knocked about."""
    bm = vm.loft(rings, segs, cap0=cap0, cap1=cap1)

    def knock(v):
        n = math.sin(v.x * 61 + seed) * math.sin(v.y * 47 + seed * 1.7) * math.sin(v.z * 53 + seed * 2.3)
        return Vector((v.x * (1 + rough * n), v.y + rough * .10 * math.sin(v.x * 71 + v.z * 57 + seed), v.z * (1 + rough * n)))
    return vm.deform(bm, knock)


def cinder(co):
    """Charcoal, with ash lying on what faces up and catches the edge."""
    n = .5 + .5 * math.sin(co[0] * 37 + co[1] * 23) * math.sin(co[2] * 41 - co[1] * 31)
    return blend(CHAR, ASH, .10 + .75 * n ** 3)


class Star:
    def __init__(self, s, side, form):
        self.s, self.side, self.form = s, side, form
        self.q = "l" if side > 0 else "r"
        self.coal = "var:_coal_mat_" + self.q
        self.glow, self.pale = GLOW[side], PALE[side]
        self.tones = (WARM if side < 0 else COOL).get(form)

    def put(self, node, like=None, limb=False):
        node = node % self.q if "%" in node else node
        return bend(self.s, node) if limb else Put(self.s, node, like=like)

    def skin(self, put, bm, near=.0, far=.42, center=None, m=None, flat_=False):
        """Adds a piece of the suit: charcoal, or cloth lit from the chest."""
        if self.form == 1:
            return put(bm, cinder, m, flat_=True)
        c = Vector(center or (gm.LOBE * self.side, .47, .17))
        a, mid, z = self.tones

        def lit(co):
            d = (Vector(co) - c).length
            t = (d - near) / (far - near)
            return blend(a, mid, smoothstep(0, .45, t)) if t < .45 else blend(mid, z, smoothstep(.45, 1, t))
        if put.pen.place is not None:
            m = put.pen.place @ m if m is not None else put.pen.place
        self.s.b.add(bm, "rgb:FFFFFF+bright+ink" if self.form == 3 else "rgb:FFFFFF+ink", put.pen.w, at=put.pen.at, local=m, color=lit, flat=flat_, ao=self.form < 3)


def rays(n, r0, r1, r2, wide, phase=0.0, deep=.012):
    """A flat crown of rays round Z, long and short by turns."""
    bits = []
    for i in range(n):
        a = 360 / n * i + phase
        long = r1 if i % 2 == 0 else r2
        bits.append(vm.moved(vm.slab([(-wide, r0), (wide, r0), (0, long)], deep, 0), rot(z=-a)))
    return vm.merge(*bits)


def head(t):
    put, form, side = t.put("_helm_%s"), t.form, t.side
    c = tr(0, .040, 0)
    visor = "var:_visor_" + t.q
    if form == 1:
        t.skin(put, rock([(-.118, .070, .070, 2.4), (-.080, .128, .130, 2.6), (.010, .152, .156, 2.6), (.090, .140, .142, 2.5), (.150, .078, .080, 2.3)], 11, side * 3.1, .13), m=c @ tr(0, -.010, 0))
        low, top = lambda u: (lerp(-50, 50, u), -8 - 5 * math.sin(math.pi * u)), lambda u: (lerp(-50, 50, u), 17 + 3 * math.sin(math.pi * u))
        put(patch(low, top, .026, 9, 1, .012), visor)
        rim = [gm.ball(*low(i / 7), .026)[0] for i in range(8)] + [gm.ball(*top(1 - i / 7), .026)[0] for i in range(8)]
        put(vm.tube(rim + rim[:1], .013, 5), SOOT, flat_=True)
        # Splinters standing up out of the crown, the longest burnt at the tip.
        for x, z, h, lean in ((-.050, -.02, .10, 14), (.020, -.05, .13, -4), (.075, .00, .075, -24), (-.015, .055, .065, 4)):
            m = tr(x, .165, z) @ rot(z=lean, x=-8)
            put(vm.lathe([(.034, 0), (.026, h * .5), (0, h)], 5, True, False), cinder, m, flat_=True)
            if h > .09:
                put(vm.lathe([(.013, h * .74), (0, h * 1.04)], 5, True, False), t.coal, m)
        return
    # A round sun: bright, brighter spots, and a band of glass to look out of.
    ball = vm.ellipsoid(gm.R * 1.03, gm.R * 1.03, gm.R * 1.03, 18, 12)
    near, mid, far = t.tones
    hot = lambda co: blend(near, mid, .6 + .6 * math.sin(co[0] * 29 + side) * math.sin(co[1] * 33) * math.cos(co[2] * 27)) if form == 3 else blend(mid, near, .05 + .8 * smoothstep(-.4, .9, math.sin(co[0] * 25 + side) * math.sin(co[1] * 29 + 1) * math.cos(co[2] * 23)))
    t.s.b.add(ball, "rgb:FFFFFF+bright+ink", put.pen.w, at=put.pen.at, local=c, color=hot, ao=False)
    for y, p, r in ((-72, 44, .030), (64, -30, .026), (150, 30, .034), (-140, -8, .030), (28, 62, .024), (178, -34, .026), (110, 6, .022)):
        put(vm.ellipsoid(r, r, .006, 10, 4), t.pale, k.place(*gm.ball(y, p, .004)))
    low, top = lambda u: (lerp(-58, 58, u), -14 + 8 * abs(2 * u - 1) ** 2), lambda u: (lerp(-58, 58, u), 24 - 12 * abs(2 * u - 1) ** 2)
    put(patch(low, top, .012, 10, 2, .008), visor)
    rim = [gm.ball(*low(i / 8), .012)[0] for i in range(9)] + [gm.ball(*top(1 - i / 8), .012)[0] for i in range(9)]
    put(vm.tube(rim + rim[:1], .0085, 5), "8A4E14" if side < 0 else "5E3570")
    # The corona behind it.
    back = c @ tr(0, 0, -.045)
    if form == 2:
        put(vm.moved(vm.torus(.182, .007, 26, 4), rot(x=90)), t.glow, back)
        put(rays(16, .150, .178, .178, .016), t.pale, back)
    else:
        put(rays(16, .145, .250, .200, .021), t.glow, back)
        put(rays(16, .145, .196, .226, .014, 11.25, .008), t.pale, back @ tr(0, 0, -.014))
        put(vm.moved(vm.torus(.170, .008, 26, 4), rot(x=90)), t.pale, back)


def chest(t):
    form, side = t.form, t.side
    put = t.put("torso")
    waist = vm.split(t.s.b.bone("torso"), t.s.b.bone("hips"), .10, .20)
    body = Put(t.s, "torso", waist)
    o = tr(gm.LOBE * side, 0, 0)
    if form == 1:
        t.skin(body, rock([(.725, .110, .108, 2.5), (.690, .176, .165, 2.6), (.600, .208, .196, 2.6), (.470, .214, .200, 2.7), (.330, .200, .190, 2.6), (.160, .172, .162, 2.5)], 12, side * 1.3, .09, .2, 0), m=o)
        # Slabs that have split off the crust, and the cracks between them.
        for deg, y, w, h, z in ((-22, .610, .130, .110, 12), (36, .600, .150, .120, -10), (62, .440, .130, .150, 8), (30, .300, .150, .110, 4), (-24, .310, .110, .120, -9), (125, .560, .170, .150, 6), (118, .350, .170, .170, -8), (165, .600, .140, .140, -4)):
            p, n = gm.HULL.around(deg * side, y, .004)
            t.skin(put, k.shard(k.slate([(-w / 2, -h * .42), (w * .36, -h / 2), (w / 2, h * .22), (w * .18, h / 2), (-w * .42, h * .34)], .030, -.020), .005), m=o @ k.place(p, n) @ rot(z=z))
        for a, ln in ((68, .150), (140, .130), (205, .150), (268, .140), (330, .150), (20, .100)):
            pts, d = [], math.radians(a)
            for i in range(5):
                r = .050 + ln * i / 4
                wob = .22 * (1 if i % 2 else -1) * (i > 0)
                x, y = math.cos(d + wob) * r, .47 + math.sin(d + wob) * r
                pts.append(o @ gm.HULL.on(x, y, .006)[0])
            put(vm.tube(pts, .008, 4, [.009, .008, .006, .004, .002]), t.coal)
    else:
        t.skin(body, gm.HULL.mesh(20, cap0=.15, cap1=0), m=o)
        # Bands of light that lie round the chest like orbits.
        for y0, tilt, r in (((.600, 10, .0060), (.330, -8, .0060)) if form == 2 else ((.620, 14, .0075), (.400, -4, .006), (.290, -14, .0075))):
            ring = [o @ gm.HULL.around(a, y0 + .0022 * tilt * math.sin(math.radians(a)) * 1.6, .006)[0] for a in range(0, 361, 20)]
            put(vm.tube(ring, r, 4), t.glow)
        if form == 3:
            put(vm.moved(rays(12, .050, .150, .105, .015, 0, .008), rot(x=0)), t.pale, o @ k.place(*gm.HULL.on(0, .47, .010)))
    # The light in the chest, on its own pivot, in a setting that stays.
    c = Vector((.17 * side, .47, .2))
    r = {1: .050, 2: .056, 3: .062}[form]
    seat = tr(c.x, c.y, c.z)
    if form == 1:
        put(vm.moved(vm.torus(r * 1.35, .014, 9, 4), rot(x=90)), SOOT, seat @ tr(0, 0, .002), flat_=True)
    else:
        put(vm.moved(vm.torus(r * 1.35, .011, 18, 5), rot(x=90)), ("FFE3A0m" if side < 0 else "E9DFFFm"), seat)
    coal = t.put("_coal_%s", like="torso")
    lump = vm.ellipsoid(r, r, r * .72, 7 if form == 1 else 14, 5 if form == 1 else 8)
    coal(lump, t.coal, seat, flat_=form == 1)


def back(t):
    """A disk on the back of each half: the star's light in a ring of the team's."""
    form, side = t.form, t.side
    put = t.put("torso")
    m = tr(gm.LOBE * side, .500, -.205) @ rot(y=180)
    dark = SOOT if form == 1 else ("6A3F1C" if side < 0 else "4E2C5C")
    put(vm.moved(vm.cylinder(.110, .100, .034, 9 if form == 1 else 18, .006), rot(x=90)), cinder if form == 1 else dark, m, flat_=form == 1)
    put(vm.moved(vm.torus(.082, .0115, 18, 5), rot(x=90)), "team", m @ tr(0, 0, .036))
    put(vm.ellipsoid(.046, .046, .024, 7 if form == 1 else 12, 5), t.coal, m @ tr(0, 0, .030), flat_=form == 1)
    if form == 3:
        put(rays(12, .100, .190, .150, .018, 0, .008), t.glow, m @ tr(0, 0, .006))
    if form > 1:
        # Long streamers of light down the back.
        for i, (x, ln, w) in enumerate((((.040, .52, .050), (.150, .44, .040)) if form == 2 else ((.030, .82, .058), (.115, .92, .050), (.195, .70, .044)))):
            g = [[Vector((side * (x + w * (1 - v) ** .6 * e + .05 * v * v + .014 * math.sin(5 * v + i)), .400 - ln * v, -.215 - .11 * v - .03 * math.sin(4 * v + i))) for v in [j / 7 for j in range(8)]] for e in (-1, 0, 1)]
            put(sheet(g, .008), t.glow[:6] + ("a" if i % 2 else "b"))


def limbs(t):
    form, side = t.form, t.side
    arm = t.put("arm_%s", limb=True)
    at = (0, .02, 0)
    if form == 1:
        t.skin(arm, rock([(.130, .060, .060, 2.3), (.095, .128, .126, 2.5), (.010, .146, .146, 2.5), (-.070, .120, .120, 2.4)], 9, side * 5.0, .15))
        t.skin(arm, rock([(-.060, .086, .088, 2.4), (-.190, .082, .086, 2.4), (-.290, .068, .072, 2.4), (-.350, .094, .098, 2.5), (-.460, .090, .094, 2.5), (-.520, .062, .066, 2.3)], 9, side * 7.0, .13))
        for a in (0, 1, 2):
            m = tr(side * (.10 - .045 * a), .085 + .02 * a, -.03 + .05 * a) @ rot(z=-side * (50 - 18 * a), x=(a - 1) * 20)
            arm(vm.lathe([(.036, 0), (.028, .05), (0, .105)], 5, True, False), cinder, m, flat_=True)
        arm(vm.tube([Vector((side * .150, .03, .02)), Vector((side * .140, -.01, .06)), Vector((side * .148, -.04, .035))], .007, 4), t.coal)
    else:
        t.skin(arm, vm.lathe([(0, .145), (.070, .134), (.120, .090), (.138, .020), (.128, -.050), (.112, -.075)][::-1], 16, False, False), 0, .30, (0, .12, 0))
        t.skin(arm, vm.loft([(-.040, .088, .092, 2.1), (-.180, .078, .082, 2.1), (-.290, .068, .072, 2.1), (-.350, .080, .084, 2.1), (-.440, .092, .096, 2.1), (-.515, .100, .104, 2.1)], 14, cap0=None, cap1=.6), 0, .62, (0, -.55, 0))
        for y, r in ((-.150, .088), (-.225, .082), (-.400, .096)) if form == 3 else ((-.190, .086), (-.400, .096)):
            arm(vm.torus(r, .0085, 16, 4), t.glow, tr(0, y, 0) @ rot(z=8 * side))
        arm(vm.torus(.102, .010, 16, 5), t.pale, tr(0, -.512, 0))
    leg = t.put("leg_%s", limb=True)
    if form == 1:
        t.skin(leg, rock([(.040, .098, .104, 2.4), (-.080, .122, .128, 2.6), (-.260, .118, .124, 2.6), (-.370, .092, .098, 2.4)], 9, side * 2.0, .14))
        t.skin(leg, rock([(-.360, .084, .090, 2.4), (-.440, .098, .108, 2.5), (-.500, .088, .096, 2.4), (-.560, .118, .124, 2.6), (-.700, .110, .116, 2.6), (-.790, .088, .094, 2.4)], 9, side * 2.6, .14))
        leg(vm.tube([Vector((side * .060, -.10, .115)), Vector((side * .030, -.17, .125)), Vector((side * .062, -.23, .118)), Vector((side * .040, -.30, .112))], .007, 4, [.003, .008, .007, .002]), t.coal)
    else:
        t.skin(leg, vm.loft([(.040, .100, .108, 2.2), (-.120, .112, .120, 2.2), (-.320, .098, .106, 2.2), (-.440, .088, .096, 2.2), (-.580, .102, .108, 2.2), (-.720, .094, .102, 2.2), (-.800, .086, .094, 2.2)], 14, cap0=0, cap1=None), 0, .75, (0, -.92, .04))
        for y, r in ((-.200, .118), (-.330, .108), (-.600, .112), (-.720, .104)) if form == 3 else ((-.250, .114), (-.640, .110)):
            leg(vm.torus(r, .0085, 16, 4), t.glow, tr(0, y, 0) @ rot(z=7 * side, x=5) @ scl(1, 1, 1.05))
        gem = rays(8, .020, .070, .045, .014, 0, .010) if form == 3 else None
        leg(vm.ellipsoid(.034, .034, .018, 12, 5), t.pale, tr(0, -.440, .100))
        if gem:
            leg(gem, t.glow, tr(0, -.440, .100))
    # Points round the hips: slag, then cloth, then rays.
    hips = Put(t.s, "hips")
    n = {1: 4, 2: 4, 3: 5}[form]
    for i in range(n):
        a = math.radians(lerp(16, 164, i / (n - 1))) * side
        d = Vector((math.sin(a), 0, math.cos(a)))
        p = Vector((d.x * .300 + .045 * side * 0, .085, d.z * .185))
        ln = {1: .15, 2: .22, 3: .30}[form] * (1 if i % 2 == 0 else .78)
        w = {1: .060, 2: .058, 3: .046}[form]
        m = k.place(p, (d.x * .7, .16, d.z)) @ rot(x=-14)
        pts = [(-w, 0), (w, 0), (w * .9, -ln * .45), (0, -ln), (-w * .9, -ln * .45)][::-1]
        if form == 1:
            hips(vm.slab(pts, .030, .005, 1), cinder, m, flat_=True)
        else:
            t.skin(hips, vm.slab(pts, .016, .004, 1), 0, .50, (p.x, .05, p.z), m, True)
            hips(vm.slab([(x * .45, y * .8 - .012) for x, y in pts], .022, 0), t.glow if form == 3 else t.pale, m, flat_=True)


def arcs(t):
    """Form 3: loops of light that stand on the shoulder."""
    put = t.put("_arc_%s", like="arm_%s" % t.q)
    for yaw, r, h, w in ((0, .105, .205, .013), (38, .085, .160, .009), (-38, .085, .160, .009)):
        pts = [rot(y=yaw + 90) @ Vector((math.cos(a) * r, .075 + math.sin(a) * h, 0)) for a in (math.pi * i / 10 for i in range(11))]
        put(vm.tube([p + Vector((t.side * .02, 0, 0)) for p in pts], w, 5, [w * (1.25 - .55 * math.sin(math.pi * i / 10)) for i in range(11)]), t.pale if yaw == 0 else t.glow)


def sword(s, form):
    put = Put(s, "_blade")
    edge = "var:_blade_mat"
    if form == 1:
        big = [(-.050, .140), (.040, .140), (.072, .260), (.058, .420), (.074, .560), (.040, .740), (0, .880), (-.034, .700), (-.066, .540), (-.050, .380), (-.070, .250)]
        put(vm.slab([(x * 1.0, z) for x, z in big], .014, .004, 1), edge, LAY, flat_=True)
        put(vm.slab([(x * .74, lerp(.14, .80, (z - .14) / .74)) for x, z in big], .040, .012, 1), cinder, LAY, flat_=True)
        put(k.block(.080, .200, .060, .016), cinder, tr(0, 0, .125), flat_=True)
        for i in range(3):
            put(k.bar(.048, .034, .010), edge, tr(0, .006 * (-1) ** i, .270 + .12 * i) @ rot(x=22 * (-1) ** i))
        return
    n = 16
    wave = .010 if form == 2 else .020
    left, right = [], []
    for i in range(n + 1):
        u = i / n
        w = lerp(.062, .050, u) * (1 - u ** 5) if form == 2 else .066 * (1 - u ** 2.2) + .004
        off = wave * math.sin(u * math.pi * (2 if form == 2 else 5)) * (1 - u)
        z = lerp(.150, .880, u)
        left.append((off - w, z))
        right.append((off + w, z))
    line = right + left[::-1][1:]
    put(vm.slab(line, .012, .003, 1), edge, LAY, flat_=True)
    put(vm.slab([(x * .62, lerp(.15, .82, (z - .15) / .73)) for x, z in line], .026, .006, 1), "FFF4D0b", LAY, flat_=True)
    put(vm.moved(vm.cylinder(.044, .038, .050, 12, .008), rot(x=90)), "C97F22m", tr(0, 0, .095))
    if form == 2:
        arc = [Vector((0, math.sin(a) * .115, .165 - math.cos(a) * .050)) for a in (lerp(-1.6, 1.6, i / 10) for i in range(11))]
        put(vm.tube(arc, .015, 6, [.004] + [.015] * 9 + [.004]), "E9A93Cm")
    else:
        put(rays(12, .035, .125, .085, .015, 0, .016), "FFD366g", tr(0, 0, .138))
        put(vm.moved(vm.torus(.060, .009, 16, 5), rot(x=90)), "FFF1C2g", tr(0, 0, .146))


def gun(s, form):
    put = Put(s, "_launcher")
    fwd, m = rot(x=90), tr(0, .172, 0)
    light = "var:_barrel_mat"
    put(k.block(.046, .170, .052, .010), SOOT if form == 1 else "5E3570", tr(0, .012, 0), flat_=True)
    if form == 1:
        put(rock([(-.250, .052, .052, 2.4), (-.210, .084, .084, 2.6), (-.060, .092, .092, 2.6), (.120, .082, .082, 2.6), (.172, .066, .066, 2.4)], 8, 4.4, .07), cinder, m @ fwd, flat_=True)
        put(vm.lathe([(.046, .286), (.072, .286), (.092, .330), (.086, .400), (.070, .412), (.050, .412)], 8, False, False), cinder, m @ fwd, flat_=True)
        for a in range(45, 400, 90):
            put(k.block(.022, .022, .150, .005), cinder, m @ rot(z=a) @ tr(0, .066, .228), flat_=True)
        for z, a in ((-.13, 0), (.0, 120), (.06, 240), (-.05, 200)):
            put(k.bar(.012, .012, .075), light, m @ rot(z=a) @ tr(0, .090, z) @ rot(y=20))
    else:
        dark, mid = ("4E2C5C", "B57BD2") if form == 2 else ("BC86E2", "F6E6FF")
        paint = lambda co: blend(mid, dark, smoothstep(.12, -.20, co[2]))
        put(vm.lathe([(.018, -.260), (.050, -.236), (.074, -.180), (.082, -.080), (.076, .060), (.060, .150), (.044, .176)], 14, True, True), paint, m @ fwd)
        put(vm.lathe([(.046, .290), (.060, .290), (.082, .350), (.092, .400), (.084, .412), (.056, .412), (.046, .350)], 16, False, False), dark if form == 2 else "EACBFFb", m @ fwd)
        for a in ((30, 150, 270) if form == 2 else (90, 210, 330)):
            bow = [Vector((0, r, z)) for r, z in ((.060, .120), (.098, .180), (.104, .235), (.092, .290), (.076, .330))]
            put(vm.moved(vm.tube(bow, .010, 5), rot(z=a)), "E9DFFFm", m)
        for z, r in ((-.150, .084), (-.020, .086)) if form == 2 else ((-.170, .084), (-.090, .088), (-.010, .086), (.070, .080)):
            put(vm.moved(vm.torus(r, .008, 16, 4), fwd), "E0B4FFg", m @ tr(0, 0, z))
        if form == 3:
            for x, y in ((62, 0), (-62, 40)):
                put(vm.moved(vm.torus(.112, .005, 22, 4), rot(x=x, y=y)), "F4ECFFg", m @ tr(0, 0, .232))
            put(rays(10, .080, .135, .110, .014, 0, .008), "E0B4FFg", m @ tr(0, 0, .392))
    put(vm.moved(vm.torus(.068, .012, 8 if form == 1 else 18, 5), fwd), light, m @ tr(0, 0, .412))
    put(vm.moved(vm.cylinder(.034, .034, .004, 12), fwd), light, m @ tr(0, 0, .182))


def stream(s, form):
    """The light that runs from one chest to the other."""
    put = Put(s, "_stream", like="torso")
    n = 14

    def at(u, d=0.0, a=0.0):
        x = lerp(-.150, .150, u)
        bow = math.sin(math.pi * u)
        return Vector((x, .47 - .035 * bow + d * math.sin(a), .215 + .045 * bow + d * math.cos(a)))
    if form == 2:
        put(vm.tube([at(i / n) for i in range(n + 1)], .008, 5, [.018 - .012 * math.sin(math.pi * i / n) for i in range(n + 1)]), "FFEFD8g")
        return
    for ph, c in ((0, "FFC04Ag"), (math.pi, "E0B4FFg")):
        put(vm.tube([at(i / n, .024 * math.sin(math.pi * i / n), ph + i / n * math.pi * 3) for i in range(n + 1)], .009, 5), c)


def ring(s):
    put = Put(s, "_ring", like="torso")
    # The pivot turns; the ring lies in its plane, so nothing seems to jump.
    m = tr(0, .34, 0)
    put(vm.torus(.62, .0065, 56, 4), "FFF3DCg", m)
    put(vm.torus(.595, .0030, 48, 3), "E0B4FFg", m)
    for i, (c, r, sash) in enumerate((("E8A24A", .048, "FFF1C2"), ("BC86E2", .040, "F4ECFF"))):
        p = Put(s, "_planets[%d]" % i, like="_ring")
        base = s.b.mat("_ring").inverted() @ s.b.mat("_planets[%d]" % i)
        band = lambda co, c=c, sash=sash, r=r: blend(c, sash, smoothstep(.1, .7, math.sin(co[1] / r * 6)))
        p(vm.ellipsoid(r, r, r, 14, 9), band, base)
        if i == 1:
            p(vm.torus(r * 1.6, .005, 20, 4), "FFF3DCg", base @ rot(z=18))


def build(b, form=1):
    s = Skin(b, __file__, form)
    keep = {13, 14, 16, 33, 34, 36, 51, 52, 56, 57, 58, 59, 91, 92, 98, 104, 118, 130, 131, 137, 143, 157, 159, 176}
    dark = {-1: SOOT, 1: SOOT} if form == 1 else ({-1: "5A3520", 1: "472850"} if form == 2 else {-1: "E08A22", 1: "BC86E2"})
    boot = {-1: "2A262C", 1: "2A262C"} if form == 1 else ({-1: "8A5A2A", 1: "82509A"} if form == 2 else {-1: "FFE09A", 1: "F6E6FF"})
    s.body(drop=others(keep), change=repaint({
        **{i: boot[-1] if i > 100 else boot[1] for i in (91, 130)}, 92: dark[1], 131: dark[-1], 104: boot[1], 143: boot[-1],
        13: dark[-1], 14: SOOT, 16: SOOT, 33: dark[1], 34: SOOT, 36: SOOT, 51: SOOT if form < 3 else "6A4A7A", (56, 59): SOOT if form == 1 else ("3B2B40" if form == 2 else "8A6A9A"),
        159: boot[-1], 176: boot[1]}))
    for side, _ in SIDES:
        t = Star(s, side, form)
        head(t)
        chest(t)
        back(t)
        limbs(t)
        if form == 3:
            arcs(t)
    if form > 1:
        stream(s, form)
    if form == 3:
        ring(s)
    sword(s, form)
    gun(s, form)
