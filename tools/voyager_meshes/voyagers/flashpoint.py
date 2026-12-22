"""Flashpoint, Mage (Kestrel reactor crew): the reactor technician.

Made by Opus 5.6 (Dec 2026): a wide, quilted heat suit scorched by six years
in the vent chamber. A furnace mouth is set into the belly, a copper-lined
bowl with a glowing nozzle that the plasma ball floats in front of; ceramic
heat tiles cover the shoulders; a squat hard hood has a black visor band with
one bright, scowling slit over a twin-canister respirator. On the back, a
regulator box with the hand wheel that vents the reactor, two tall exhaust
stacks wrapped in burnt lagging, and the coolant hoses that were cut in the
Long Shutdown. Furnace gauntlets with copper coils cup the plasma.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SUIT = "hull+ink"
DARK = "trim+ink"
AMBER = "accent+ink"
TILE = "rgb:DEC596+ink"
COPPER = "rgb:BC6E3C+metal+ink"
STEEL = "rgb:8F8C87+metal+ink"
BLACK = "rgb:1C1917"
SOOT = (.20, .17, .15)

BODY = k.Skin([(.90, .150, .135), (.84, .225, .190), (.76, .305, .250), (.66, .365, .300), (.54, .400, .330), (.42, .405, .335),
               (.30, .385, .320), (.18, .335, .285), (.08, .275, .240)], 2.2)
# The furnace mouth: the plasma ball floats at its center.
MOUTH = Vector((0, .45, .38))


def quilt(rings, rows, cols, n=2.2, deep=.014, per=4, ends=(None, None), soot=None):
    """A padded sleeve: baffles between the heights in `rows` (top first),
    each gathered a little at `cols` stitches round. `rings` are
    (y, rx, rz[, cz]). Returns (mesh, color): the stitch lines are darker."""
    sk = sorted(rings, key=lambda r: -r[0])
    ys = [-r[0] for r in sk]
    at = lambda y, i: float(np.interp(-y, ys, [(list(r) + [0.0])[i] for r in sk]))
    segs = cols * per
    bm = bmesh.new()
    shade, loops = {}, []

    def ring(y, bulge):
        rx, rz, cz = at(y, 1), at(y, 2), at(y, 3)
        loop = []
        for i, (x, z) in enumerate(vm.superellipse(rx, rz, n, segs)):
            c = .78 + .22 * math.sin(math.pi * (i % per) / per)
            f = bulge * c
            r = math.hypot(x, z)
            v = bm.verts.new((x * (1 + deep * f / r), y, z * (1 + deep * f / r) + cz))
            shade[tuple(round(q, 4) for q in v.co)] = .42 + .58 * min(1.0, f * 1.35)
            loop.append(v)
        loops.append(loop)
    for a, b in zip(rows, rows[1:]):
        for t in (0, .14, .5, .86):
            ring(lerp(a, b, t), math.sin(math.pi * t) ** .5)
    ring(rows[-1], 0.0)
    for a, b in zip(loops, loops[1:]):
        for i in range(segs):
            m = (i + 1) % segs
            bm.faces.new((a[i], a[m], b[m], b[i]))
    for loop, cap in ((loops[0], ends[0]), (loops[-1], ends[1])):
        if cap is not None:
            c = sum((v.co for v in loop), Vector()) / segs
            pole = bm.verts.new(c + Vector((0, cap, 0)))
            for i in range(segs):
                bm.faces.new((loop[i], loop[(i + 1) % segs], pole))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    def color(co):
        s = shade.get(tuple(round(q, 4) for q in co), 1.0)
        burnt = soot(co) if soot else 0.0
        return tuple(s * lerp(1.0, q, burnt) for q in SOOT)
    return bm, color


def scorch(axis, a, b, lo=0.0, hi=.85, wave=0.0):
    """Paint for a pale tile: clean at `a`, burnt black at `b`."""
    def color(co):
        t = smoothstep(a, b, co[axis] + wave * math.sin(co[(axis + 1) % 3] * 60) * math.cos(co[(axis + 2) % 3] * 47))
        t = lerp(lo, hi, t)
        return tuple(lerp(1.0, q, t) for q in SOOT)
    return color


def glow_ring(rz0, rz1, r0, r1, segs=16):
    """A closed ring round +Z between depths rz0 and rz1."""
    pts = [(math.cos(2 * math.pi * i / segs), math.sin(2 * math.pi * i / segs)) for i in range(segs)]
    bm = bmesh.new()
    loops = [[bm.verts.new((x * r, y * r, z)) for x, y in pts] for r, z in ((r0, rz0), (r1, rz0), (r1, rz1), (r0, rz1))]
    for a, b in zip(loops, loops[1:] + loops[:1]):
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .14, .16)
    b.add(vm.loft([(-.13, .19, .155, 2.5), (-.04, .245, .200, 2.5), (.10, .275, .235, 2.5)], 16, cap0=.4, cap1=None), SUIT, hips, at="hips")

    def soot(co):
        mouth = smoothstep(.40, .24, (Vector(co) - MOUTH).length)
        back = smoothstep(-.12, -.26, co[2]) * smoothstep(.45, .75, co[1])
        return max(.75 * mouth, .6 * back)
    bm, color = quilt(BODY.rings, [.86, .76, .655, .55, .445, .34, .24, .15, .09], 8, 2.2, .026, ends=(.03, None), soot=soot)
    for v in bm.verts:  # room for the furnace mouth
        d = v.co - MOUTH
        if d.length < .232:
            v.co = MOUTH + d.normalized() * .232
    b.add(bm, SUIT, waist, at="torso", color=lambda co: color(co) if (co - MOUTH).length > .2325 else SOOT)
    mouth(b, torso)

    # Belt with the team light all the way round, a buckle and a pouch.
    b.add(vm.band(.095, .185, .338, .290, 2.3, .034, 32), DARK, hips, at="torso")
    b.add(vm.band(.126, .153, .364, .316, 2.3, .040, 32), "team", hips, at="torso", ao=False)
    b.add(k.block(.120, .104, .036, .010), STEEL, hips, at="torso", local=tr(0, .140, .306), flat=True)
    b.add(k.block(.066, .050, .024, .006), AMBER, hips, at="torso", local=tr(0, .140, .322), flat=True)

    # Heat tiles round the neck and over the chest, burnt at their lower edge.
    for a0, a1, low in ((-52, -19, .720), (-16, 16, .748), (19, 52, .720), (56, 84, .765), (-84, -56, .765), (88, 124, .72), (-124, -88, .72)):
        ys = [.822, .795, .755, low] if low < .75 else [.822, .795, .755]
        out, back = BODY.sheet(a0, a1, ys, .040, .030, 5)
        b.add(vm.merge(out, back), TILE, torso, at="torso", color=scorch(1, .775, min(low, .735) - .015, .0, .72, .02))
    # Collar: a dark gasket with a team light that shows from every side.
    b.add(vm.lathe([(.246, .785), (.250, .815), (.226, .845), (.165, .848), (.160, .80)], 18), DARK, torso, at="torso")
    b.add(vm.torus(.240, .013, 28, 5), "team", torso, at="torso", local=tr(0, .838, 0), ao=False)
    # A pressure gauge and three status lamps on the upper chest.
    p, n = BODY.on(.275, .625, .012)
    g = k.place(p, n)
    b.add(vm.cylinder(.048, .044, .030, 13, .006), COPPER, torso, at="torso", local=g @ rot(x=90))
    b.add(vm.cylinder(.036, .036, .006, 14), "rgb:DDCFB4+ink", torso, at="torso", local=g @ tr(0, 0, .028) @ rot(x=90), ao=False)
    b.add(k.bar(.007, .030, .006), "rgb:C8351C", torso, at="torso", local=g @ tr(.006, .008, .037) @ rot(z=-42), ao=False)
    p, n = BODY.on(-.275, .625, .012)
    g = k.place(p, n)
    b.add(k.block(.066, .112, .032, .008), DARK, torso, at="torso", local=g, flat=True)
    for i in range(3):
        b.add(k.block(.036, .020, .016, .004), ("team", "team", AMBER)[i], torso, at="torso", local=g @ tr(0, .031 - .031 * i, .016), ao=i == 2, flat=True)


def mouth(b, torso):
    """The furnace mouth: a tiled collar, a sooty bowl and its nozzle."""
    c = tr(*MOUTH)
    bowl = vm.sphere_patch(.222, 0, 360, -90, -8, 24, 7)
    bmesh.ops.reverse_faces(bowl, faces=bowl.faces)
    heat = k.fade("C2582A", "2A211D", -.222, -.150)
    b.add(vm.moved(bowl, rot(x=90)), "rgb:FFFFFF", torso, at="torso", local=c, color=lambda co: heat((co[0], co[1], co[2])))
    for i in range(8):  # copper ribs down the bowl
        a = 2 * math.pi * (i + .5) / 8
        arc = []
        for j in range(5):
            t = math.radians(lerp(22, 80, j / 4))
            arc.append((.214 * math.sin(t) * math.cos(a), .214 * math.sin(t) * math.sin(a), -.214 * math.cos(t)))
        b.add(vm.tube(arc, .011, 4), COPPER, torso, at="torso", local=c)
    b.add(vm.cylinder(.066, .052, .030, 16, .006), STEEL, torso, at="torso", local=c @ tr(0, 0, -.218) @ rot(x=90))
    b.add(vm.ellipsoid(.042, .042, .014, 14, 6), "var:_vent_mat", torso, at="torso", local=c @ tr(0, 0, -.188), ao=False)
    # Collar: a steel ring that carries eight heat tiles and their bolts.
    b.add(glow_ring(-.165, -.046, .217, .262, 32), STEEL, torso, at="torso", local=c)
    b.add(vm.torus(.219, .013, 28, 5), COPPER, torso, at="torso", local=c @ tr(0, 0, -.040) @ rot(x=90))
    for i in range(8):
        a0, a1 = 2 * math.pi * (i + .06) / 8, 2 * math.pi * (i + .94) / 8
        o = [(.286 * math.cos(lerp(a0, a1, t / 3)), .286 * math.sin(lerp(a0, a1, t / 3))) for t in range(4)]
        o += [(.232 * math.cos(lerp(a1, a0, t / 3)), .232 * math.sin(lerp(a1, a0, t / 3))) for t in range(4)]
        burn = lambda co: tuple(lerp(1.0, q, .8 * smoothstep(.278, .232, math.hypot(co[0], co[1]))) for q in SOOT)
        b.add(k.plate(o, .062, .007), TILE, torso, at="torso", local=c @ tr(0, 0, -.058), color=burn, flat=True)
        m = (a0 + a1) / 2
        b.add(k.bar(.015, .015, .010), BLACK, torso, at="torso", local=c @ tr(.264 * math.cos(m), .264 * math.sin(m), -.026))


def flap(b, name, side, hips, thigh):
    """A quilted heat flap hanging over one hip, its hem burnt ragged."""
    bone = b.bone(name)
    cols, rows = 13, 10

    def rule(co):
        t = smoothstep(.0, -.36, co[1])
        return {bone: 1.0 - .55 * t, thigh: .55 * t}
    g = []
    for i in range(cols):
        u = i / (cols - 1)
        a = math.radians(lerp(40, 142, u))
        ragged = .022 * math.sin(i * 2.4) + .014 * math.sin(i * 5.1)
        col = []
        for j in range(rows):
            t = j / (rows - 1)
            seam = i % 3 == 0 or j % 3 == 0
            puff = 0.0 if seam else .013
            r = 1.0 + .16 * t + .020 * t * math.cos(u * 14)
            x, z = math.sin(a) * (.352 * r + puff), math.cos(a) * (.305 * r + puff)
            col.append((x * side - .3 * side, .0 - (.36 + ragged) * t, z))
        g.append(col)
    out, back = k.shell(g, .020)
    burn = scorch(1, -.17, -.335, .06, .94, .018)
    seams = {tuple(round(q, 4) for q in g[i][j]) for i in range(cols) for j in range(rows) if i % 3 == 0 or j % 3 == 0}

    def cloth(co):
        f = .55 if tuple(round(q, 4) for q in co) in seams else 1.0
        return tuple(f * q for q in burn(co))
    b.add(vm.merge(out, back), TILE, rule, at=name, color=cloth)
    b.add(vm.tube([Vector(c[0]) + Vector((0, .004, 0)) for c in g], .016, 5), DARK, rule, at=name)
    for i in (2, 6, 10):
        q = Vector(g[i][1])
        nr = Vector((q.x + .3 * side, 0, q.z)).normalized()
        b.add(k.bar(.030, .085, .014), DARK, rule, at=name, local=k.place(q + nr * .008, nr) @ tr(0, .014, 0), flat=True)
        b.add(vm.ellipsoid(.011, .011, .008, 6, 3), COPPER, rule, at=name, local=k.place(q + nr * .016, nr) @ tr(0, -.012, 0))


# ------------------------------------------------------------------ the pack

def pack(b, torso):
    m = tr(0, .515, -.365)
    b.add(k.block(.330, .420, .150, .026), DARK, torso, at="torso", local=m, flat=True)
    b.add(k.block(.270, .350, .040, .014), SUIT, torso, at="torso", local=m @ tr(0, -.005, -.068), flat=True)
    # The hand wheel that vents the reactor, on a copper gland.
    w = m @ tr(0, .050, -.090) @ rot(x=90)
    b.add(vm.cylinder(.046, .036, .052, 14, .008), COPPER, torso, at="torso", local=w @ rot(x=180))
    b.add(vm.torus(.104, .0165, 20, 6), AMBER, torso, at="torso", local=w @ tr(0, -.050, 0))
    for i in range(5):
        a = 2 * math.pi * i / 5
        b.add(vm.tube([(.018 * math.cos(a), -.056, .018 * math.sin(a)), (.100 * math.cos(a), -.050, .100 * math.sin(a))], .010, 5), AMBER, torso, at="torso", local=w)
    b.add(vm.cylinder(.026, .022, .022, 8, .004), STEEL, torso, at="torso", local=w @ tr(0, -.046, 0) @ rot(x=180))
    # Three tally marks: one for each time the vents caught fire.
    for i in range(3):
        b.add(k.bar(.014, .062, .008), AMBER, torso, at="torso", local=m @ tr(-.030 + i * .030, -.125, -.089) @ rot(z=-9 + i * 3))
    b.add(k.block(.300, .026, .160, .006), AMBER, torso, at="torso", local=m @ tr(0, .216, 0), flat=True)
    # Copper feed pipes from the stacks round to the furnace mouth.
    for s in (-1, 1):
        pts = [Vector((.155 * s, .420, -.365)), Vector((.235 * s, .400, -.330))]
        for a, y in ((128, .385), (106, .375), (84, .375), (64, .385), (50, .405)):
            pts.append(BODY.around(a * s, y, .040)[0])
        pts.append(MOUTH + Vector((.262 * s, -.030, -.100)))
        b.add(vm.tube(pts, .026, 7), COPPER, torso, at="torso")
        for a, y in ((117, .38), (74, .38)):
            q, n = BODY.around(a * s, y, .040)
            t = BODY.around((a + 4) * s, y, .040)[0] - BODY.around((a - 4) * s, y, .040)[0]
            b.add(vm.moved(vm.cylinder(.036, .036, .026, 9), tr(0, -.013, 0)), BLACK, torso, at="torso",
                  local=tr(*q) @ rot(y=math.degrees(math.atan2(t.x, t.z))) @ rot(x=90))


def stack(b, torso, s):
    """One exhaust stack: lagging burnt black toward a flared, sooty bell."""
    f = tr(.16 * s, .85, -.28) @ rot(x=-8)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=f if local is None else f @ local, **kw)
    add(vm.lathe([(.070, -.440), (.112, -.425), (.116, -.375), (.098, -.345), (.090, -.320)], 12), STEEL)
    wrap = []
    for i in range(7):
        y = lerp(-.330, .215, i / 7)
        wrap += [(y + .003, .081, .081, 2), (y + .020, .092, .092, 2), (y + .062, .090, .090, 2)]
    wrap.append((.215, .083, .083, 2))
    add(vm.loft(wrap, 12, cap0=None, cap1=None), TILE, color=scorch(1, -.22, .20, .10, .90, .03))
    # Bell: steel turned black by the flame, open at the top, glowing inside.
    bell = [(.080, .195), (.096, .215), (.096, .245), (.086, .265), (.090, .315), (.110, .365), (.116, .390), (.106, .398), (.092, .380), (.078, .345)]
    add(vm.lathe(bell, 15, cap0=True, cap1=False), "rgb:4A423C+metal+ink")
    add(vm.lathe([(.0, .352), (.080, .352), (.080, .366), (.0, .372)], 14), "var:_vent_mat", ao=False)
    add(vm.torus(.111, .0085, 16, 4), COPPER, tr(0, .388, 0))
    # Clamps, and the team light round each stack.
    for y in (-.200, .130):
        add(vm.band(y - .014, y + .014, .108, .108, 2, .024, 14), DARK)
        add(k.bar(.034, .040, .030), STEEL, rot(y=-125 * s) @ tr(0, y, .106), flat=True)
    add(vm.band(.150, .182, .115, .115, 2, .032, 16), "team", ao=False)
    # A slotted heat guard on the outer back, hot behind its slots.
    g = []
    for i in range(7):
        a = math.radians(lerp(100, 196, i / 6)) * s
        g.append([(math.sin(a) * .112, y, math.cos(a) * .112) for y in (.090, -.030, -.160)])
    out, back = k.shell(g, .010)
    add(vm.merge(out, back), DARK)
    for i in range(4):
        add(k.bar(.070, .014, .012), "var:_vent_mat", rot(y=148 * s) @ tr(0, .060 - i * .050, .112), ao=False, flat=True)


def hoses(b, torso):
    """The two coolant hoses, cut in the Long Shutdown and never replaced."""
    h = b.bone("_hoses")
    for x, ln, sway in ((-.095, .30, -.03), (.085, .40, .045)):
        b.add(vm.cylinder(.034, .034, .050, 10), COPPER, h, at="_hoses", local=tr(x, -.025, 0))
        pts, radii, n = [], [], 13
        for i in range(n + 1):
            t = i / n
            pts.append((x + sway * math.sin(t * 2.6), -.015 - ln * t, -.030 * math.sin(t * 3.1) - .015 * t))
            radii.append(.0245 if i % 2 else .0195)
        b.add(vm.tube(pts, .024, 7, radii), BLACK + "+ink", h, at="_hoses")
        end = Vector(pts[-1])
        b.add(vm.band(-.012, .016, .030, .030, 2, .008, 10), STEEL, h, at="_hoses", local=tr(*(end + Vector((0, .030, 0)))))
        b.add(vm.ellipsoid(.017, .008, .017, 8, 4), "rgb:6FA9B0", h, at="_hoses", local=tr(*end), ao=False)


# ------------------------------------------------------------------ limbs

def leg(b, name):
    thigh, shin = b.leg(name, -.41, -.755)
    knee = vm.split(thigh, shin, -.41, .13)
    bm, color = quilt([(.06, .125, .135), (-.08, .138, .146), (-.24, .128, .134), (-.37, .108, .114)], [.05, -.06, -.17, -.275, -.37], 4, 2.2, .020, ends=(.02, None))
    b.add(bm, SUIT, knee, at=name, color=color)
    b.add(vm.loft([(-.34, .100, .104, 2.2), (-.41, .098, .104, 2.2), (-.47, .100, .104, 2.2)], 14, cap0=None, cap1=None), DARK, knee, at=name)
    bm, color = quilt([(-.44, .110, .114), (-.52, .122, .126), (-.61, .116, .120)], [-.45, -.53, -.61], 4, 2.2, .018)
    b.add(bm, SUIT, shin, at=name, color=color)
    # Knee tile on a steel cup.
    pad = vm.split(thigh, shin, -.41, .05)
    b.add(vm.ellipsoid(.084, .088, .046, 10, 5), STEEL, pad, at=name, local=tr(0, -.405, .084))
    b.add(k.plate([(-.046, -.040), (0, -.066), (.046, -.040), (.052, .030), (.030, .058), (-.030, .058), (-.052, .030)], .030, .008), TILE, pad, at=name,
          local=tr(0, -.402, .124), flat=True, color=scorch(1, .02, -.07, 0, .6))
    # Vent-chamber boots: ceramic toe, amber strap, tall cuff.
    k.boot(b, name, shin, -.82, DARK, sole="rgb:1C1917+ink", w=1.36, length=1.16, top=.235, shaft=1.24)
    b.add(vm.sphere_patch(.108, -88, 88, 4, 82, 10, 5, ry=.074, rz=.106, center=(0, -.796, .104)), TILE, shin, at=name, color=scorch(2, .13, .22, 0, .75, .01))
    b.add(vm.band(-.628, -.586, .134, .138, 2.2, .026, 16), DARK, shin, at=name)
    b.add(vm.band(-.700, -.668, .108, .116, 2.3, .016, 14), AMBER, shin, at=name)


def arm(b, name, side):
    upper, fore = b.arm(name, -.26)
    elbow = vm.split(upper, fore, -.26, .12)
    bm, color = quilt([(.09, .070, .070), (.04, .100, .102), (-.05, .116, .118), (-.15, .114, .116), (-.24, .098, .100)], [.075, -.015, -.095, -.17, -.235], 4, 2.1, .020,
                      ends=(.02, None))
    b.add(bm, SUIT, elbow, at=name, color=color)
    b.add(vm.loft([(-.21, .088, .090, 2.1), (-.26, .084, .086, 2.1), (-.32, .088, .090, 2.1)], 14, cap0=None, cap1=None), DARK, elbow, at=name)
    # Shoulder: three overlapping heat tiles strapped over the sleeve.
    cap = tr(.004 * side, 0, 0) @ k.place((0, 0, 0), (.74 * side, .16, .62))
    for (y0, r0), (y1, r1), half in (((-.030, .176), (-.125, .172), 58), ((.050, .176), (-.045, .186), 66), ((.128, .118), (.036, .190), 74)):
        g = []
        for i in range(9):
            a = math.radians(lerp(-half, half, i / 8))
            row = []
            for t in (0, .45, 1):
                q = lerp(r0, r1, t ** .6) + .010 * math.cos(a * 1.4)
                row.append((math.sin(a) * q, lerp(y0, y1, t) + .014 * math.cos(a) * t, math.cos(a) * q))
            g.append(row)
        out, back = k.shell(g, .022)
        b.add(vm.merge(out, back), TILE, upper, at=name, local=cap, color=scorch(1, lerp(y0, y1, .45), y1 - .02, 0, .8, .012))
        for x in (g[1][1], g[7][1]):
            b.add(k.bar(.020, .034, .014), DARK, upper, at=name, local=cap @ k.place((x[0] * .985, x[1], x[2] * .985), (x[0], 0, x[2])), flat=True)
    b.add(vm.tube([Vector(c[2]) * 1.005 for c in g], .012, 5), AMBER, upper, at=name, local=cap)
    # Furnace gauntlet: a flared cuff, copper coils and a team light.
    b.add(vm.loft([(-.285, .098, .098, 2.2), (-.290, .128, .128, 2.2), (-.310, .132, .132, 2.2), (-.375, .112, .112, 2.2), (-.440, .092, .094, 2.2), (-.475, .078, .082, 2.2)],
                  14, cap0=0, cap1=None), DARK, fore, at=name)
    b.add(vm.torus(.138, .013, 16, 4), AMBER, fore, at=name, local=tr(0, -.300, 0))
    b.add(vm.band(-.356, -.328, .148, .148, 2.2, .034, 16), "team", fore, at=name, ao=False)
    for i in range(3):
        b.add(vm.torus(.112 - .008 * i, .0125, 13, 4), COPPER, fore, at=name, local=tr(0, -.392 - i * .029, 0))
    # Tile on the back of the forearm.
    b.add(k.plate([(-.046, -.080), (.046, -.080), (.062, .050), (.040, .076), (-.040, .076), (-.062, .050)], .026, .007), TILE, fore, at=name,
          local=tr(.112 * side, -.395, 0) @ rot(z=-13 * side) @ rot(y=90 * side), flat=True, color=scorch(1, -.01, -.09, 0, .8))
    # The glove, with a glowing coil in the palm.
    hand = tr(0, -.468, 0)
    b.add(k.open_hand(side, 1.25, 1.55), DARK, fore, at=name, local=hand)
    b.add(k.block(.026, .070, .104, .008), STEEL, fore, at=name, local=hand @ tr(.034 * side, -.078, .003), flat=True)
    palm = hand @ tr(-.030 * side, -.078, .003) @ rot(z=90 * side)
    b.add(vm.torus(.032, .008, 14, 5), COPPER, fore, at=name, local=palm)
    b.add(vm.ellipsoid(.024, .010, .024, 10, 5), "var:_vent_mat", fore, at=name, local=palm, ao=False)


# ------------------------------------------------------------------ head

def head(b):
    h = b.bone("head")
    up = tr(0, .062, 0)  # clear of the collar, so the respirator shows
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=up if local is None else up @ local, **kw)
    sk = k.Skin([(.178, .050, .056), (.160, .098, .106), (.120, .150, .158), (.060, .182, .190), (-.030, .190, .198), (-.095, .172, .182), (-.160, .130, .140)], 2.15)
    add(sk.mesh(24, cap0=.2, cap1=.2), SUIT)
    # A tiled crest over the hood from brow to nape, a steel rib either side.
    ys = (.070, .120, .158, .184)
    line = lambda x, lift: ([sk.on(x, y, lift)[0] for y in ys[:3]] + [Vector((x, ys[3] + lift, 0))] + [sk.on(x, y, lift, True)[0] for y in ys[2::-1]] +
                            [sk.on(x, 0, lift, True)[0]])
    add(k.sweep([tuple(p) for p in line(0, .006)], (1, 0, 0), k.chamfered(.066, .040, .010)), TILE, flat=True, color=scorch(2, .06, -.16, .0, .8, .02))
    for s in (-1, 1):
        add(k.sweep([tuple(p) for p in line(.072 * s, .002)[:-1]], (1, 0, 0), k.chamfered(.020, .022, .005)), STEEL, flat=True)
    # Visor: a black band, one bright scowling slit, a heavy brow in a V.
    band = []
    for i in range(19):
        a = lerp(-112, 112, i / 18)
        lift = .024 * smoothstep(60, 112, abs(a))
        band.append([sk.around(a, y, d)[0] for y, d in ((.070 - lift, .004), (.058 - lift, .024), (-.040 + lift, .026), (-.052 + lift, .004))])
    out, back = k.shell(band, .010)
    add(vm.merge(out, back), "rgb:1C1917+ink")
    g = []
    for a in (-50, -42, -33, -22, -11, 0, 11, 22, 33, 42, 50):
        t = abs(a) / 50
        low, high = -.024 + .030 * max(0.0, t - .62) / .38, .002 + .034 * t
        g.append([sk.around(a, y, .030)[0] for y in (max(high - .024 * max(0.0, t - .8) / .2, low + .003), low)])
    add(k.shell(g, .008)[0], "core", ao=False)
    brow = [sk.around(a, .020 + .052 * abs(a) / 66, .034)[0] for a in (-66, -44, -22, 0, 22, 44, 66)]
    size = (.022, .036, .044, .050, .044, .036, .022)
    add(k.sweep([tuple(p) for p in brow], (0, 1, 0), [k.chamfered(w, .034, .009) for w in size]), AMBER, flat=True)
    for s in (-1, 1):  # hinge knobs
        p, n = sk.around(97 * s, .012, .016)
        add(vm.cylinder(.046, .040, .030, 10, .007), STEEL, k.place(p, n) @ rot(x=90))
        add(vm.cylinder(.022, .020, .014, 6), AMBER, k.place(p + n * .026, n) @ rot(x=90))
        # Respirator canisters.
        c = tr(.092 * s, -.094, .178) @ rot(x=14) @ rot(y=38 * s)
        add(vm.moved(vm.cylinder(.047, .047, .064, 11, .008), rot(x=90)), STEEL, c)
        add(vm.torus(.047, .007, 12, 4), COPPER, c @ tr(0, 0, .044) @ rot(x=90))
        for i in range(3):
            add(k.bar(.056, .008, .006), BLACK, c @ tr(0, -.019 + i * .019, .064))
    add(k.block(.096, .092, .080, .016), DARK, tr(0, -.090, .190) @ rot(x=10), flat=True)
    for i in range(3):
        add(k.bar(.052, .009, .010), COPPER, tr(0, -.068 - i * .020, .230 - i * .003) @ rot(x=10))
    # Neck gasket.
    add(vm.torus(.146, .030, 20, 6, .8), DARK, tr(0, -.158, 0))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    for path in ("0/2/9/0", "0/2/12/0"):  # the flame jets stay the model's own
        b.keep.append(path)
    body(b, hips, torso)
    leg(b, "leg_l")
    leg(b, "leg_r")
    flap(b, "_flap_l", 1, hips, b.leg("leg_l", -.41, -.755)[0])
    flap(b, "_flap_r", -1, hips, b.leg("leg_r", -.41, -.755)[0])
    pack(b, torso)
    stack(b, torso, 1)
    stack(b, torso, -1)
    hoses(b, torso)
    arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    head(b)
    b.add(vm.ellipsoid(.13, .13, .13, 16, 10), "var:_ball_mat", b.bone("_ball"), at="_ball", ao=False)
    b.add(vm.torus(.185, .015, 40, 5), "tint", b.bone("_halo"), at="_halo", ao=False)
