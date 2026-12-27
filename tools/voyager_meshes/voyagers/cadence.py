"""Cadence, Enchanter (Halcyon): the signal-keeper.

Made by Opus 5.6 (Dec 2026): a slender signal tech dressed for a concert. Her
sealed helmet is a white shell with an opaque visor, and the line across the
visor is the carrier wave she is listening to. Headphone cups, a speaker over
the mouth, and a crescent receiver standing on the headband; her patch cables
are plaited into a braid that hangs from the nape. A white enamel bodice with
a tuning-fork emblem, loudspeakers for shoulders, a pleated skirt under eight
split tuning fins (long behind, like a tailcoat), tall heeled boots, a coil of
patch cord on the belt and a glove that carries the signal. The lyre turns on
a brass ball joint in her left hand; its strings and the carrier-wave rings
stay the model's own parts.
"""

import math

import bmesh
import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

WHITE = "rgb:E8EEF1+ink"
PLAIN = "rgb:E8EEF1"  # the same without the outline, for small and flat pieces
CLOTH = "rgb:1F5160+ink"
CLOTH_FLAT = "rgb:1F5160"
SKY = "rgb:86B4C6+ink"
SKY_FLAT = "rgb:86B4C6"
DARK = "rgb:15252D+ink"
DARK_FLAT = "rgb:15252D"
GLASS = "rgb:0C2029+metal"
BRASS = "rgb:D2A657+metal"
BRASS_INK = "rgb:D2A657+metal+ink"
CROWN = "var:_crown_mat"

BODY = k.Skin([(.745, .058, .056), (.715, .078, .068), (.680, .124, .086), (.640, .163, .102), (.585, .171, .116), (.520, .163, .128), (.450, .144, .116),
               (.375, .122, .097), (.310, .117, .092), (.230, .131, .101), (.140, .155, .116), (.050, .168, .124), (-.02, .166, .122)], 2.25)


def ring(rx, rz, n, y=0.0):
    return [(rx * math.sin(2 * math.pi * i / n), y, rz * math.cos(2 * math.pi * i / n)) for i in range(n)]


# ------------------------------------------------------------------ helmet

C = (0, .005, -.004)


def shell_field(p):
    d = k.ell(p, (0, .024, -.010), (.132, .134, .146))
    return k.su(d, k.ell(p, (0, -.062, .034), (.080, .078, .092)), .075)


def on(yaw, pitch, lift=0.0):
    return k.on_field(shell_field, C, yaw, pitch, lift, .3)


def visor_edge(yaw):
    """The visor's lower and upper pitch at a yaw."""
    a = abs(yaw) / 74
    return lerp(-21, 0, a ** 1.7), lerp(33, 17, a ** 1.8)


def visor(yaw, v, lift=.006):
    lo, hi = visor_edge(yaw)
    return on(yaw, lerp(lo, hi, v), lift)[0]


def head(b):
    h, torso = b.bone("head"), b.bone("torso")
    # Neck bellows from the collar to the helmet's lining.
    neck = [(-.170, .056, .054, 2)]
    for i in range(3):
        y = -.150 + i * .022
        neck += [(y, .062, .060, 2), (y + .011, .054, .052, 2)]
    b.add(vm.loft(neck + [(-.07, .058, .060, 2)], 14, cap0=None, cap1=None), DARK_FLAT, vm.split(h, torso, -.135, .06), at="head")
    b.add(k.sculpt(shell_field, C, k.dense_front(14, 13), [-72, -58, -46, -34, -22, -10, 2, 15, 28, 42, 56, 72]), WHITE, h, at="head")

    # Visor: one opaque sheet in a brass frame, and the carrier wave across it.
    bm = bmesh.new()
    vs = [[bm.verts.new(visor(lerp(-74, 74, i / 18), j / 5, .007)) for j in range(6)] for i in range(19)]
    for i in range(18):
        for j in range(5):
            bm.faces.new((vs[i][j], vs[i + 1][j], vs[i + 1][j + 1], vs[i][j + 1]))
    b.add(bm, GLASS, h, at="head", ao=False)
    edge = [visor(y, 1, .005) for y in np.linspace(-74, 74, 14)] + [visor(y, 0, .005) for y in np.linspace(74, -74, 14)]
    b.add(k.sweep(edge, (0, 1, .2), k.ring_pts(.0085, .0085, 5), close=True), BRASS, h, at="head")
    wave = []
    for i in range(49):
        yaw = lerp(-66, 66, i / 48)
        amp = .30 * math.exp(-(yaw / 27) ** 2) + .02
        wave.append(visor(yaw, .47 + amp * math.sin(math.radians(yaw) * 15 + math.pi / 2), .010))
    b.add(vm.tube(wave, .0042, 4), "core", h, at="head", ao=False)

    # A raised brow line and a seam from the visor over the crown to the nape.
    for s in (-1, 1):
        plate, _ = k.shell([[on(s * lerp(9, 62, i / 6), visor_edge(lerp(9, 62, i / 6))[1] + lerp(5, lerp(27, 10, i / 6), j / 2), .007)[0] for j in range(3)]
                            for i in range(7)], .008)
        b.add(plate, SKY_FLAT, h, at="head")
        # The back of the shell: a nape plate, and a jack for each ear cup.
        nape, _ = k.shell([[on(s * lerp(112, 160, i / 4), lerp(lerp(-26, -34, i / 4), lerp(8, 30, i / 4), j / 3), .007)[0] for j in range(4)] for i in range(5)], .008)
        b.add(nape, SKY_FLAT, h, at="head")
        p, n = on(s * 132, -4, .008)
        b.add(vm.torus(.0135, .0045, 10, 4), BRASS, h, at="head", local=k.place(p, n) @ rot(x=90))
        b.add(vm.ellipsoid(.0095, .0095, .004, 8, 4), "tint", h, at="head", local=k.place(p, n), ao=False)
        # Cheek vents.
        for i in range(3):
            p, n = on(s * (40 + i * 9), -27 + i * 5, .002)
            b.add(k.bar(.007, .030, .006), DARK_FLAT, h, at="head", local=k.place(p, n) @ rot(z=14 * s), ao=False, flat=True)
    # The speaker over her mouth: a brass ring, a dark mesh, five bars.
    p, n = on(0, -42, -.004)
    q = k.place(p, n)
    b.add(vm.lathe([(.024, -.006), (.036, -.006), (.036, .008), (.029, .013), (.026, .006)], 16, False, False), BRASS, h, at="head", local=q @ rot(x=90))
    b.add(vm.cylinder(.028, .028, .008, 14), DARK_FLAT, h, at="head", local=q @ rot(x=90))
    for i in range(3):
        b.add(k.bar((.036, .044, .036)[i], .0052, .006), PLAIN, h, at="head", local=q @ tr(0, (i - 1) * .0125, .0095), flat=True)

    # Headphones: cups on the ears, a band over the crown.
    for s in (-1, 1):
        e = tr(.126 * s, .004, -.012) @ rot(z=-90 * s)
        b.add(vm.lathe([(.044, -.012), (.058, -.008), (.060, .008), (.052, .016)], 15), DARK, h, at="head", local=e)
        b.add(vm.lathe([(.050, .012), (.053, .020), (.048, .036), (.034, .042)], 16), WHITE, h, at="head", local=e)
        b.add(vm.torus(.0505, .0070, 18, 4), "team", h, at="head", local=e @ tr(0, .029, 0), ao=False)
        b.add(vm.torus(.025, .0050, 14, 4), BRASS, h, at="head", local=e @ tr(0, .042, 0))
        b.add(vm.ellipsoid(.018, .008, .018, 10, 5), "tint", h, at="head", local=e @ tr(0, .042, 0), ao=False)
    band = [(.160 * math.sin(a) * (1 - .05 * math.cos(a)), .004 + .172 * math.cos(a), -.016) for a in np.radians(np.linspace(-84, 84, 13))]
    b.add(k.sweep(band, (0, 0, 1), k.chamfered(.040, .016, .005)), CLOTH, h, at="head", flat=True)
    for z in (-.037, .005):
        b.add(vm.tube([(x, y, z) for x, y, _ in band], .0045, 4), BRASS, h, at="head")

    crescent(b, h)
    braid(b, h)


def crescent(b, h):
    """The crescent receiver: a moon with its tips up, lit along the inside."""
    m = tr(0, .312, -.030) @ rot(x=-16) @ tr(0, 0, 0)
    n = 21
    arc = np.radians(np.linspace(-122, 122, n))
    body, glow = [], []
    secs, gsecs = [], []
    for i, a in enumerate(arc):
        w = math.cos(math.pi / 2 * min(1, abs(a) / arc[-1])) ** .8
        r = .176 + .010 * abs(a)
        thick = .010 + .052 * w
        mid = r - thick / 2 + .010
        body.append((math.sin(a) * mid, -math.cos(a) * mid, 0))
        secs.append(k.chamfered(.012 + .030 * w, thick, .004 + .003 * w))
        g = mid - thick / 2 - .002
        glow.append((math.sin(a) * g, -math.cos(a) * g, 0))
        gsecs.append(k.ring_pts(.0085 + .006 * w, .0065 + .003 * w, 5))
    b.add(k.sweep(body, (0, 0, 1), secs), WHITE, h, at="head", local=m, flat=True)
    b.add(k.sweep(glow, (0, 0, 1), gsecs), CROWN, h, at="head", local=m, ao=False)
    # Lit teeth across the face of the moon, longest in the middle.
    for a in np.radians((-72, -48, -24, 0, 24, 48, 72)):
        w = math.cos(math.pi / 2 * abs(a) / arc[-1]) ** .8
        t = m @ rot(z=math.degrees(a)) @ tr(0, -(.176 + .010 * abs(a) - .021 * w), 0)
        b.add(k.bar(.0085, .036 * w, .046 * w + .004), CROWN, h, at="head", local=t, ao=False, flat=True)
    # The feed: a thin mast to the middle of the moon, with its pickup.
    b.add(vm.lathe([(.013, -.150), (.007, -.120), (.0055, -.040)], 7), BRASS, h, at="head", local=m)
    b.add(vm.torus(.021, .0045, 12, 4), BRASS, h, at="head", local=m @ tr(0, -.022, 0) @ rot(x=90))
    b.add(vm.ellipsoid(.014, .014, .014, 10, 7), CROWN, h, at="head", local=m @ tr(0, -.022, 0), ao=False)
    b.add(k.block(.070, .034, .060, .007, (.7, .8)), BRASS_INK, h, at="head", local=tr(0, .172, -.018) @ rot(x=-10), flat=True)


def braid(b, h):
    """Patch cables plaited from the nape, a brass ferrule and three plugs."""
    p = b.bone("_braid")
    b.add(vm.lathe([(.034, -.020), (.038, -.010), (.036, .016), (.026, .024)], 12), BRASS_INK, h, at="head", local=tr(0, -.052, -.138) @ rot(x=62))
    n = 23
    for i, role in enumerate((CLOTH, WHITE, SKY)):
        pts, rr = [], []
        for j in range(n):
            t = j / (n - 1)
            a = t * 2 * math.pi * 2.6 + i * 2 * math.pi / 3
            w = lerp(.022, .015, t) * smoothstep(-.05, .12, t)
            pts.append((w * math.sin(a), .010 - .405 * t, w * .75 * math.sin(2 * a) - .030 * math.sin(math.pi * min(1, t * 1.2)) + .010))
            rr.append(lerp(.0165, .0115, t))
        b.add(vm.tube(pts, .014, 5, rr), role, p, at="_braid")
    b.add(vm.lathe([(.018, -.420), (.024, -.414), (.024, -.388), (.018, -.380)], 10), BRASS_INK, p, at="_braid", local=tr(0, 0, .002))
    for i, (x, z, ln) in enumerate(((-.022, .004, .060), (.004, -.012, .085), (.024, .006, .050))):
        e = Vector((x * 1.5, -.420 - ln, z * 1.4))
        b.add(vm.tube([(x * .4, -.410, z * .4), (x * 1.1, -.420 - ln * .5, z), e], .0065, 5), CLOTH_FLAT, p, at="_braid")
        b.add(vm.lathe([(.009, 0), (.009, -.026), (.0045, -.030), (.0045, -.046), (.002, -.052)], 7), BRASS, p, at="_braid", local=tr(*e))


# ------------------------------------------------------------------ body

def body(b, hips, torso, thighs):
    waist = vm.split(torso, hips, .17, .14)
    b.add(BODY.mesh(20, cap0=None), CLOTH, waist, at="torso")
    # Ribbing at the waist, where the suit bends.
    for y in (.122, .150, .178, .206):
        rx, rz = BODY.section(y)
        b.add(k.sweep([BODY.around(a, y, .001)[0] for a in range(0, 360, 24)], (0, 1, 0), k.ring_pts(.0105, .0085, 4), close=True), CLOTH_FLAT, waist, at="torso")

    # Bodice: a white enamel shell in four pieces, cut to a point at the waist.
    for s in (-1, 1):
        ys = [.672, .635, .585, .515, .435, .350, .245]
        front, _ = BODY.sheet([s * a for a in (30, 17, 12, 9, 6, 4, 2.5)], [s * a for a in (70, 74, 72, 68, 66, 56, 14)], ys, .012, .014, 8)
        b.add(front, WHITE, torso, at="torso")
        b.add(vm.tube([BODY.around(s * a, y, .014)[0] for a, y in zip((30, 17, 12, 9, 6, 4, 2.5), ys)], .0060, 4), BRASS, torso, at="torso")
        b.add(vm.tube([BODY.around(s * a, y, .014)[0] for a, y in zip((70, 74, 72, 68, 66, 56, 14), ys)], .0060, 4), BRASS, torso, at="torso")
        side, _ = BODY.sheet([s * a for a in (86, 83, 80, 78)], [s * a for a in (118, 122, 124, 122)], [.560, .48, .39, .285], .010, .012, 5)
        b.add(side, SKY, torso, at="torso")
        bys = [.690, .64, .57, .48, .38, .275]
        back, _ = BODY.sheet([s * a for a in (128, 118, 128, 136, 142, 150)], [s * a for a in (171, 168, 166, 166, 168, 171)], bys, .012, .014, 6)
        b.add(back, WHITE, torso, at="torso")
        # Level meters beside the spine, lit in the team's color.
        for i in range(6):
            p, n = BODY.around(s * 157, .425 + i * .036, .016)
            b.add(k.bar(lerp(.026, .046, i / 5), .018, .010), "team", torso, at="torso", local=k.place(p, n), ao=False, flat=True)
        # Quilting lines on the breast plate.
        b.add(vm.tube([BODY.around(s * a, y, .013)[0] for a, y in ((68, .585), (52, .545), (36, .53), (20, .545))], .0040, 4), SKY_FLAT, torso, at="torso")
        # Strap over the shoulder from the breast plate to the back plate.
        pts, nrm = [], []
        for x, y, z in ((.098, .668, .070), (.104, .698, .036), (.106, .706, -.004), (.100, .694, -.044), (.094, .664, -.076)):
            pts.append(Vector((x * s, y, z)))
            nrm.append(Vector((x * s * .3, .9 if abs(z) < .05 else .5, z * 9)))
        b.add(vm.ribbon(pts, nrm, .044, .014), SKY, torso, at="torso")

    # Emblem: a lit tuning fork in a brass ring, where the plates meet.
    p, n = BODY.around(0, .545, .016)
    q = k.place(p, n)
    b.add(vm.lathe([(0, -.010), (.050, -.010), (.053, .004), (.046, .012), (.040, .006), (0, .006)], 18, False, False), BRASS, torso, at="torso", local=q @ rot(x=90))
    b.add(vm.cylinder(.041, .041, .004, 18), GLASS, torso, at="torso", local=q @ rot(x=90) @ tr(0, .005, 0), ao=False)
    fork = [(-.016, .030, .011), (-.016, .002, .011), (-.009, -.008, .011), (0, -.011, .011), (.009, -.008, .011), (.016, .002, .011), (.016, .030, .011)]
    b.add(vm.merge(vm.tube(fork, .0050, 5), vm.tube([(0, -.010, .011), (0, -.032, .011)], .0052, 5)), "tint", torso, at="torso", local=q, ao=False)

    # Collar: a ring on the neck, and two white wings round the jaw. They stop
    # short of the spine, where the braid hangs.
    b.add(k.sweep(ring(.076, .070, 15, .728), (0, 1, 0), k.ring_pts(.017, .012, 5), close=True), DARK, torso, at="torso")
    for s in (-1, 1):
        g = []
        for i in range(10):
            deg = lerp(26, 148, i / 9)
            a, rise = math.radians(deg) * s, lerp(.034, .088, smoothstep(26, 105, deg))
            g.append([(math.sin(a) * (.112 + .048 * v ** .8), .672 + rise * v, math.cos(a) * (.100 + .056 * v ** .8)) for v in (0, .5, 1)])
        wing, lining = k.shell(g, .008)
        b.add(wing, WHITE, torso, at="torso")
        b.add(lining, CLOTH_FLAT, torso, at="torso")
        b.add(vm.tube([c[0] for c in g[:1]] + [c[-1] for c in g], .0050, 4), BRASS, torso, at="torso")


# ------------------------------------------------------------------ skirt

def skirt(b, hips, thighs):
    b.add(vm.loft([(-.115, .090, .080, 2.3), (-.05, .150, .112, 2.3), (.03, .168, .124, 2.3), (.08, .162, .120, 2.3)], 14, cap0=.4, cap1=None), CLOTH, hips, at="hips")

    def rule(co):
        leg = smoothstep(-.02, -.34, co[1]) * .60
        left = smoothstep(-.09, .09, co[0])
        return {q: w for q, w in {hips: 1 - leg, thighs[0]: leg * left, thighs[1]: leg * (1 - left)}.items() if w > 0}
    # Knife pleats: each one a slow ramp out and a quick fold back.
    g, pleats, per = [], 20, 3
    for i in range(pleats * per + 1):
        a = 2 * math.pi * i / (pleats * per) + math.pi
        f = (0.0, .62, 1.0)[i % per]
        col = []
        for t in (0, .22, .48, .75, 1.0):
            r = lerp(.168, .238, t ** .85) + .020 * f * smoothstep(0, .5, t)
            z = lerp(.126, .214, t ** .85) + .020 * f * smoothstep(0, .5, t)
            col.append((math.sin(a) * r, lerp(.060, -.330, t), math.cos(a) * z))
        g.append(col)
    out, _ = k.shell(g, .006)
    b.add(out, CLOTH, rule, at="hips", color=lambda co: (1.0, 1.0, 1.0) if co.y > -.30 else (1.6, 1.5, 1.4))
    _, lining = k.shell([[c[0], c[2], c[4]] for c in g[::2]], .006)
    b.add(lining, DARK_FLAT, rule, at="hips")

    # Eight split tuning fins, short in front and long behind.
    for i in range(8):
        name = "_fins[%d]" % i
        fin = b.bone(name)
        back = (1 - math.cos(math.radians(45 * i))) / 2
        top, low, w = .228, lerp(-.150, -.375, back ** 1.3), lerp(.052, .060, back)
        o = tr(0, 0, .040)
        half = [(.0085, .150), (.0085, low + .030), (.020, low), (w * .80, low + .055), (w * 1.12, lerp(low, .15, .42)), (w * .74, .188)]
        fork = half + [(-x, y) for x, y in reversed(half)]
        b.add(k.plate(fork, .022, .005), WHITE, fin, at=name, local=o, flat=True)
        b.add(k.bar(.011, .150 - low - .070, .012), "tint", fin, at=name, local=o @ tr(0, (.150 + low + .070) / 2, 0), ao=False, flat=True)
        b.add(k.bar(w * 1.3, .024, .034), BRASS_INK, fin, at=name, local=o @ tr(0, .196, 0), flat=True)
        b.add(vm.ellipsoid(.018, .018, .012, 8, 3), BRASS, fin, at=name, local=o @ tr(0, .154, .010))

    # Belt over the fins' hinges: a team light between brass rails.
    b.add(vm.band(.034, .066, .200, .156, 2.25, .030, 22), "team", hips, at="hips", ao=False)
    for y in (.028, .072):
        b.add(vm.band(y - .007, y + .007, .203, .159, 2.25, .036, 22), BRASS, hips, at="hips")
    b.add(vm.band(.076, .108, .190, .147, 2.25, .030, 22), WHITE, hips, at="hips")
    # Buckle: a tuning dial with its needle.
    d = tr(0, .056, .160)
    b.add(vm.lathe([(0, -.012), (.040, -.012), (.043, .004), (.036, .013), (.031, .008), (0, .008)], 18, False, False), WHITE, hips, at="hips", local=d @ rot(x=90))
    b.add(vm.cylinder(.031, .031, .003, 16), GLASS, hips, at="hips", local=d @ rot(x=90) @ tr(0, .007, 0), ao=False)
    for a in range(-120, 121, 40):
        b.add(k.bar(.0035, .008, .003), BRASS, hips, at="hips", local=d @ rot(z=a) @ tr(0, .024, .011), flat=True)
    b.add(k.bar(.0050, .026, .004), "core", hips, at="hips", local=d @ rot(z=-34) @ tr(0, .008, .012), ao=False, flat=True)
    cords(b)


def cords(b):
    """A coil of patch cord on the left of the belt, clear of the arm that swings."""
    c = b.bone("_cords")
    b.add(k.block(.030, .044, .012, .003), BRASS_INK, c, at="_cords", local=tr(0, .004, .006), flat=True)
    for i, (rx, ry, z, role) in enumerate(((.046, .070, .012, CLOTH), (.050, .078, .028, WHITE))):
        pts = [(rx * math.sin(a), -.072 - ry * math.cos(a) * -1 + .004 * i, z + .004 * math.sin(3 * a)) for a in [2 * math.pi * j / 16 for j in range(17)]]
        b.add(vm.tube(pts, .0085, 6), role, c, at="_cords")
    b.add(k.block(.026, .034, .050, .005), BRASS_INK, c, at="_cords", local=tr(0, -.006, .026), flat=True)
    for x, ln in ((-.018, .052), (.020, .030)):
        b.add(vm.tube([(x, -.140, .028), (x * 1.3, -.150 - ln * .5, .034), (x * 1.2, -.150 - ln, .032)], .0065, 5), CLOTH_FLAT, c, at="_cords")
        b.add(vm.lathe([(.010, 0), (.010, -.026), (.005, -.030), (.005, -.048), (.002, -.054)], 7), BRASS, c, at="_cords", local=tr(x * 1.2, -.150 - ln, .032))


# ------------------------------------------------------------------ limbs


def leg(b, name):
    thigh, shin = b.leg(name, -.49, -.90)
    knee = vm.split(thigh, shin, -.49, .12)
    b.add(vm.loft([(.04, .070, .082, 2.1), (-.08, .078, .088, 2.1), (-.22, .070, .078, 2.1), (-.36, .060, .066, 2.1), (-.49, .053, .058, 2.1), (-.58, .050, .054, 2.1)],
                  11, cap0=.5, cap1=None), CLOTH, knee, at=name)
    # Tall boot, narrow at the ankle, on a real heel.
    b.add(vm.loft([(-.952, .036, .080, 2.4, 0, .048), (-.925, .041, .088, 2.4, 0, .038), (-.895, .041, .070, 2.2, 0, .018), (-.850, .038, .046, 2.1, 0, -.002), (-.78, .042, .050, 2.1, 0, -.006),
                   (-.68, .056, .064, 2.1, 0, -.010), (-.60, .059, .066, 2.1, 0, -.004), (-.535, .061, .067, 2.1)], 14, cap0=0, cap1=None), WHITE, shin, at=name)
    b.add(vm.loft([(-1.0, .037, .058, 2.6, 0, .078), (-.978, .042, .070, 2.6, 0, .072), (-.950, .042, .088, 2.5, 0, .050), (-.938, .040, .088, 2.5, 0, .046)], 13, cap0=0, cap1=0), DARK, shin, at=name)
    b.add(vm.loft([(-1.0, .017, .018, 2.4, 0, -.034), (-.955, .021, .024, 2.4, 0, -.032), (-.915, .033, .032, 2.2, 0, -.022)], 9, cap0=0, cap1=0), BRASS_INK, shin, at=name)
    b.add(vm.sphere_patch(.0435, -85, 85, 0, 78, 9, 4, ry=.036, rz=.062, center=(0, -.950, .084)), SKY, shin, at=name)
    # Knee guard rising to a point, brass edge, a lit slot down the shin.
    sk = k.Skin([(-.85, .040, .048), (-.78, .044, .048), (-.68, .058, .058), (-.60, .061, .064), (-.535, .063, .069), (-.44, .062, .070)], 2.1)
    kb = vm.split(thigh, shin, -.485, .05)
    g = []
    for i in range(7):
        u = -1 + i / 3
        col = []
        for t in (0, .33, .66, 1):
            y = lerp(-.555, -.415 - .055 * abs(u) ** 1.3, t)
            q, n = sk.around(u * 62, y, .010 + .012 * math.sin(math.pi * t) * (1 - abs(u)))
            col.append(q)
        g.append(col)
    cup, _ = k.shell(g, .010)
    b.add(cup, WHITE, kb, at=name)
    b.add(vm.tube([c[-1] for c in g], .0050, 4), BRASS, kb, at=name)
    b.add(vm.band(-.572, -.550, .071, .077, 2.1, .014, 16), BRASS, shin, at=name)
    strip = [sk.around(0, y, .000)[0] for y in (-.60, -.66, -.72, -.78)]
    b.add(k.sweep(strip, (1, 0, 0), k.chamfered(.013, .016, .003)), "tint", shin, at=name, ao=False, flat=True)
    for s in (-1, 1):
        b.add(vm.tube([sk.around(s * a, y, -.001)[0] for a, y in ((26, -.585), (32, -.66), (40, -.74), (60, -.82))], .0045, 4), SKY_FLAT, shin, at=name)
    b.add(vm.band(-.862, -.846, .043, .053, 2.1, .010, 14, cz=-.001), BRASS, shin, at=name)

def speaker(b, name, bone, side):
    """A loudspeaker over the shoulder: a white bell, a dark cone, a lit dome."""
    m = tr(.022 * side, .030, 0) @ rot(z=-52 * side)
    paint = lambda co: tuple(k.srgb("E8EEF1" if math.hypot(co.x, co.z) > .0735 or co.y < -.012 else "1A2E37"))
    b.add(vm.lathe([(.050, -.052), (.078, -.030), (.090, -.004), (.091, .012), (.084, .020), (.074, .018), (.070, .008), (.034, -.012)], 17), "rgb:FFFFFF+ink", bone, at=name, local=m, color=paint)
    b.add(vm.torus(.0785, .0064, 18, 4), "team", bone, at=name, local=m @ tr(0, .019, 0), ao=False)
    b.add(vm.torus(.052, .0042, 14, 3), SKY_FLAT, bone, at=name, local=m @ tr(0, .000, 0))
    b.add(vm.ellipsoid(.030, .020, .030, 12, 6), "tint", bone, at=name, local=m @ tr(0, -.010, 0), ao=False)
    b.add(vm.torus(.0885, .0050, 18, 4), BRASS, bone, at=name, local=m @ tr(0, -.010, 0))


def arm(b, name, hand, side):
    upper, fore = b.arm(name, -.30)
    elbow = vm.split(upper, fore, -.30, .10)
    b.add(vm.loft([(.035, .036, .040, 2), (.01, .053, .058, 2), (-.06, .055, .058, 2), (-.15, .046, .049, 2), (-.24, .041, .043, 2), (-.30, .038, .041, 2), (-.38, .040, .042, 2), (-.47, .036, .038, 2)],
                  11, cap0=.5, cap1=None), CLOTH, elbow, at=name)
    speaker(b, name, upper, side)
    b.add(vm.band(-.205, -.165, .053, .056, 2, .012, 16), WHITE, upper, at=name)
    b.add(vm.band(-.213, -.203, .054, .057, 2, .012, 16), BRASS, upper, at=name)
    b.add(vm.ellipsoid(.036, .042, .020, 10, 6), SKY, elbow, at=name, local=tr(0, -.300, -.032))
    # Gauntlet: a white sleeve that flares to a cut edge at the elbow.
    g = []
    for i in range(15):
        a = 2 * math.pi * i / 14
        bk = (1 - math.cos(a)) / 2  # higher at the elbow side
        g.append([(math.sin(a) * r, y + (.030 * bk if j == 0 else 0), math.cos(a) * r * 1.05) for j, (y, r) in enumerate(((-.352, .062), (-.40, .053), (-.47, .046), (-.545, .040)))])
    out, lining = k.shell(g, .007)
    b.add(out, WHITE, fore, at=name)
    b.add(vm.tube([c[0] for c in g], .0055, 4), BRASS, fore, at=name)
    b.add(vm.band(-.562, -.540, .046, .047, 2, .016, 14), BRASS, fore, at=name)
    b.add(vm.band(-.538, -.520, .0455, .0475, 2, .010, 14), "tint", fore, at=name, ao=False)
    # Piano keys down the outside of the forearm: her channel selector.
    for i in range(5):
        y = -.392 - i * .024
        r = float(np.interp(-y, [.352, .40, .47, .545], [.062, .053, .046, .040]))
        dark = i in (1, 3)
        b.add(k.bar(.010, .019, .026 if dark else .042), DARK_FLAT if dark else SKY_FLAT, fore, at=name, local=tr(side * (r + (.005 if dark else .002)), y, .004), flat=True)


def hands(b):
    h = b.bone("hand_l")
    b.add(k.fist(-1, .019), DARK, h, at="hand_l", local=vm.scl(.88, .88, .88))
    # The grip stays in her fist; the lyre turns on the ball at its end.
    b.add(vm.cylinder(.017, .017, .150, 9, .003), CLOTH_FLAT, h, at="hand_l", local=tr(0, 0, -.068) @ rot(x=90))
    b.add(vm.lathe([(.014, -.090), (.023, -.082), (.021, -.064), (.016, -.060)], 10), BRASS_INK, h, at="hand_l", local=rot(x=90))
    b.add(vm.lathe([(.016, .050), (.026, .058), (.028, .078), (.024, .086)], 12), BRASS_INK, h, at="hand_l", local=rot(x=90))
    h = b.bone("hand_r")
    b.add(k.open_hand(-1, .45, .98), DARK, h, at="hand_r", local=tr(0, .030, 0))
    b.add(vm.ellipsoid(.040, .040, .040, 14, 9), "var:_hand_mat", h, at="hand_r", local=tr(.054, -.062, .022), ao=False)
    b.add(vm.lathe([(.020, 0), (.028, .004), (.028, .012), (.018, .016)], 12), BRASS, h, at="hand_r", local=tr(.012, -.044, .010) @ rot(z=-90))
    # A lit emitter on the back of the glove, so the hand glows from outside too.
    q = tr(-.022, -.012, 0) @ rot(z=90)
    b.add(vm.lathe([(.030, 0), (.029, .008), (.022, .011), (.020, .006)], 12), BRASS, h, at="hand_r", local=q)
    b.add(vm.ellipsoid(.021, .009, .021, 10, 5), "var:_hand_mat", h, at="hand_r", local=q @ tr(0, .006, 0), ao=False)


# ------------------------------------------------------------------ lyre

def lyre(b):
    p = b.bone("_lyre")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, p, at="_lyre", local=local, **kw)
    add(vm.ellipsoid(.026, .026, .026, 12, 8), BRASS_INK)
    # Horns: out, in, and out again to lit tips.
    ts = np.linspace(0, 1, 13)
    xs = np.interp(ts, [0, .12, .30, .48, .66, .82, 1], [.080, .135, .170, .163, .143, .160, .222])
    for _ in range(2):
        xs[1:-1] = (xs[:-2] + 2 * xs[1:-1] + xs[2:]) / 4
    for s in (-1, 1):
        pts = [(s * x, .035 + .515 * t, 0) for x, t in zip(xs, ts)]
        add(k.sweep(pts, (0, 0, 1), [k.chamfered(lerp(.056, .026, t), lerp(.044, .020, t), lerp(.010, .005, t)) for t in ts]), WHITE, flat=True)
        for z in (-1, 1):
            add(k.sweep([(x, y, z * lerp(.028, .013, t)) for (x, y, _), t in list(zip(pts, ts))[1:-1]], (0, 0, 1), k.ring_pts(.0050, .0085, 3)), "tint", ao=False)
        for t in (.30, .84):
            i = int(round(t * 12))
            add(k.block(lerp(.056, .032, t), .016, lerp(.066, .036, t), .003), BRASS, tr(*pts[i]) @ rot(z=-s * (0 if t < .5 else 24)), flat=True)
        tip = tr(*pts[-1]) @ rot(z=-s * 34)
        add(vm.lathe([(.014, -.012), (.020, -.004), (.020, .010), (.013, .016)], 10), BRASS_INK, tip)
        add(vm.ellipsoid(.024, .036, .024, 10, 8), "team", tip @ tr(0, .038, 0), ao=False)
    # Soundbox: a white shield with a loudspeaker set in it.
    shield = [(-.060, .012), (-.026, -.004), (.026, -.004), (.060, .012), (.112, .058), (.122, .098), (.080, .116), (0, .104), (-.080, .116), (-.122, .098), (-.112, .058)]
    add(k.plate(shield, .078, .010), WHITE, flat=True)
    for z in (-1, 1):
        q = tr(0, .054, z * .039) @ rot(x=90 * z)
        add(vm.lathe([(0, -.004), (.040, -.004), (.042, .006), (.036, .011), (.031, .006), (0, .000)], 15, False, False), BRASS, q)
        add(vm.cylinder(.032, .032, .003, 14), DARK_FLAT, q @ tr(0, .002, 0))
        add(vm.torus(.022, .0030, 14, 3), "tint", q @ tr(0, .006, 0), ao=False)
        add(vm.ellipsoid(.010, .006, .010, 8, 4), "tint", q @ tr(0, .005, 0), ao=False)
        for s in (-1, 1):
            add(k.bar(.034, .007, .004), CLOTH_FLAT, tr(s * .076, .078, z * .040) @ rot(z=32 * s), flat=True)
    # Bridge, crossbar and tuning pegs for the four strings.
    add(k.block(.196, .020, .026, .005), BRASS, tr(0, .112, 0), flat=True)
    add(vm.cylinder(.0125, .0125, .330, 9, .003), BRASS, tr(-.165, .462, 0) @ rot(z=-90))
    for i in range(4):
        x = -.075 + i * .05
        add(vm.torus(.0135, .0048, 9, 3), DARK_FLAT, tr(x, .462, 0) @ rot(z=90))
        add(vm.lathe([(.0055, .008), (.0055, .030), (.012, .036), (.010, .052), (.005, .056)], 7), BRASS, tr(x, .462, 0))


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    for i in range(4):
        b.keep_part("_strings[%d]" % i)
    for i in range(3):
        b.keep_part("_waves[%d]" % i)
    leg(b, "leg_l")
    leg(b, "leg_r")
    thighs = (b.leg("leg_l", -.49, -.90)[0], b.leg("leg_r", -.49, -.90)[0])
    body(b, hips, torso, thighs)
    skirt(b, hips, thighs)
    arm(b, "arm_l", "hand_l", 1)
    arm(b, "arm_r", "hand_r", -1)
    hands(b)
    lyre(b)
    head(b)
