"""Retrograde, Assassin (The Scions of Time): a clockwork figure with a planet for a head.

Made by Opus 5.6 (Dec 2026): thin violet plates edged in brass over a near-black
suit, ivory ribs and knees, a clock in the chest and one on each forearm. The
planet sits in a three-clawed brass cradle inside its own tilted ring. A bladed
ring marked like a clock face floats behind his back. Split coat tails with a
lilac lining, and the Lark's orange flight recorder on the belt.
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k
from voyagers.b11kit import PAINT, adder, bolts, flat

SHELL, SHELL_S, SUIT, SUIT_S, IVORY, IVORY_S = "hull+ink", "hull", "trim+ink", "trim", "paint2+ink", "paint2"
BRASS, BRASS_I, GLOW = "rgb:C39A4A+metal", "rgb:C39A4A+metal+ink", "var:_glow_mat"
LINING, RECORDER = "rgb:B9A2E6", "rgb:D9572B"
BANDS = ["5E3492", "CDB0EE", "7D48BE", "4A2780", "F1E4D8", "9A6AD6", "56308E", "D9BFF4", "7440B0", "4A2780"]

BODY = k.Skin([(.610, .072, .066), (.570, .140, .092), (.520, .182, .112), (.430, .184, .120), (.330, .160, .112), (.220, .128, .098), (.100, .114, .090), (-.020, .122, .094)], 2.4)
PELVIS = k.Skin([(.075, .124, .098), (.020, .146, .112), (-.050, .138, .106), (-.110, .090, .078)], 2.5)


def hoop(section, n):
    """A ring round Z from a closed cross-section [(z, r)]."""
    bm = bmesh.new()
    loops = []
    for i in range(n):
        s, c = math.sin(2 * math.pi * i / n), math.cos(2 * math.pi * i / n)
        loops.append([bm.verts.new((s * r, c * r, z)) for z, r in section])
    m = len(section)
    for a, b in zip(loops, loops[1:] + loops[:1]):
        for i in range(m):
            j = (i + 1) % m
            bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def flat_hoop(r0, r1, h, n, c=.003):
    return hoop([(-h + c, r0), (h - c, r0), (h, r0 + c), (h, r1 - c), (h - c, r1), (-h + c, r1), (-h, r1 - c), (-h, r0 + c)], n)


def on_dial(i, r, z=0.0):
    """A place at hour `i` of a dial facing +Z, its +Y pointing outward."""
    return rot(z=-30 * i) @ tr(0, r, z)


def edge(points, r=.0055, sides=5):
    return vm.tube(points, r, sides)


# ------------------------------------------------------------------ head

def head(b, torso):
    # The planet, banded like a gas giant, with one long storm.
    g = b.bone("_globe")

    def bands(co):
        lat, lon = math.asin(max(-1, min(1, co.y / .150))), math.atan2(co.x, co.z)
        v = lat / math.pi + .5 + .012 * math.sin(lon * 3 + lat * 9) + .007 * math.sin(lon * 7 - lat * 5)
        f = v * len(BANDS)
        i = max(0, min(len(BANDS) - 1, int(f)))
        c = k.srgb(BANDS[i])
        q = f - i
        if i + 1 < len(BANDS) and q > .74:
            c = c + (k.srgb(BANDS[i + 1]) - c) * smoothstep(.74, 1.0, q)
        storm = ((math.atan2(math.sin(lon - .55), math.cos(lon - .55))) / .34) ** 2 + ((lat + .30) / .13) ** 2
        if storm < 1.6:
            c = c + (k.srgb("F3E4C4") - c) * (1 - smoothstep(.55, 1.6, storm))
        return tuple(c)
    b.add(vm.ellipsoid(.158, .150, .158, 28, 18), "rgb:FFFFFF+ink", g, at="_globe", color=bands, ao=False)

    # Its ring: an ivory band, a gap, a brass band with hour marks, one moon.
    d = b.bone("_band")
    lay = rot(x=90)
    add = adder(b, d, "_band")
    add(flat_hoop(.198, .254, .0050, 44), IVORY, lay, flat=True)
    add(flat_hoop(.266, .312, .0060, 44), BRASS_I, lay, flat=True)
    add(vm.merge(*[vm.moved(k.bar(.010 if i % 3 else .018, .030, .0165), on_dial(i, .290)) for i in range(12)]), SUIT_S, lay)
    add(vm.merge(*[vm.moved(k.bar(.012, .020, .008), rot(z=-90 * i - 45) @ tr(0, .260, 0)) for i in range(4)]), BRASS, lay)
    add(vm.ellipsoid(.027, .027, .027, 12, 8), GLOW, tr(.260, 0, 0), ao=False)

    # The cradle: a brass post with three claws under the planet.
    h = b.bone("head")
    b.add(vm.lathe([(.020, -.262), (.026, -.205), (.044, -.180), (.052, -.166), (.044, -.156)], 14), BRASS_I, vm.split(h, torso, -.215, .06), at="head")
    for i in range(3):
        a = 60 + 120 * i
        pts = [rot(y=a) @ Vector((0, y, z)) for y, z in ((-.172, .036), (-.160, .086), (-.120, .124), (-.072, .148))]
        b.add(vm.tube(pts, .012, 6, [.013, .013, .011, .006]), BRASS, h, at="head")
    b.add(vm.moved(vm.torus(.031, .007, 14, 5), tr(0, -.236, 0)), SUIT_S, vm.split(h, torso, -.215, .06), at="head")


# ------------------------------------------------------------------ body

def body(b, hips, torso):
    waist = vm.split(torso, hips, .12, .16)
    add = adder(b, torso, "torso")
    b.add(BODY.mesh(26, cap0=.1, cap1=None), SUIT, waist, at="torso")
    b.add(PELVIS.mesh(22, cap0=None, cap1=.3), SHELL, hips, at="torso")

    # Breastplates: two long lapels that leave a dark seam and frame the clock.
    for s in (-1, 1):
        g = []
        for i in range(8):
            t = i / 7
            top, low = .575 - .055 * t ** 1.6, lerp(.205, .400, t ** .8)
            g.append([BODY.around(s * lerp(4, 74, t), lerp(top, low, j / 6), .017 - .004 * t)[0] for j in range(7)])
        out, inner = k.shell(g, .015)
        add(vm.merge(out, inner), SHELL)
        rim = [Vector(c[-1]) for c in g] + [Vector(p) for p in reversed(g[-1][:-1])]
        add(edge(rim, .0060), BRASS)
        # A second, smaller plate on top, stepped like a watch case.
        g2 = [[BODY.around(s * lerp(9, 60, i / 5), lerp(.560 - .040 * (i / 5) ** 1.6, lerp(.300, .430, (i / 5) ** .8), j / 4), .024)[0] for j in range(5)] for i in range(6)]
        out, inner = k.shell(g2, .010)
        add(out, SHELL_S)
        # Ivory ribs below it.
        for n, (y, a1) in enumerate(((.232, 66), (.186, 60), (.142, 52))):
            pts = [BODY.around(s * a, y + .020 * (a / 60) ** 2, .006)[0] for a in (13, 26, 40, a1)]
            b.add(k.sweep(pts, (0, 1, 0), [k.chamfered(.026 - .004 * q, .014, .004) for q in range(4)]), IVORY, waist, at="torso", flat=True)

    # The chest clock.
    f = tr(0, .460, .128)
    round_ = lambda bm: vm.moved(bm, rot(x=90))
    add(round_(vm.cylinder(.104, .098, .030, 28, .004)), SHELL, tr(0, .460, .108))
    add(round_(vm.torus(.103, .0095, 28, 5)), "team", tr(0, .460, .133), ao=False)
    add(round_(vm.cylinder(.086, .084, .014, 24)), IVORY_S, f, ao=False)
    add(round_(vm.torus(.086, .0085, 28, 6)), BRASS, tr(0, .460, .141))
    add(vm.merge(*[vm.moved(k.bar(.006 if i % 3 else .011, .013 if i % 3 else .020, .005), on_dial(i, .067)) for i in range(12)]), SUIT_S, tr(0, .460, .143))
    m = b.bone("_hand_min")
    b.add(vm.slab([(-.0055, -.016), (.0055, -.016), (.0065, .036), (0, .062), (-.0065, .036)], .005, .001, 1), SHELL_S, m, at="_hand_min", flat=True)
    b.add(round_(vm.cylinder(.010, .009, .008, 10)), BRASS, m, at="_hand_min", local=tr(0, 0, -.001))
    h = b.bone("_hand_hour")
    b.add(vm.slab([(-.007, -.012), (.007, -.012), (.010, .022), (0, .042), (-.010, .022)], .005, .001, 1), SHELL_S, h, at="_hand_hour", flat=True)

    # Collar: a brass gimbal seat and a short standing collar open in front.
    add(vm.moved(vm.torus(.074, .015, 24, 7), tr(0, .616, .002)), BRASS_I)
    rows = []
    for i in range(15):
        a = math.radians(lerp(38, 322, i / 14))
        back = (1 - math.cos(a)) / 2
        rows.append([(math.sin(a) * (.098 + .026 * u), .578 + (.050 + .050 * back) * u, math.cos(a) * (.086 + .024 * u) - .012 * u) for u in (0, .5, 1)])
    out, inner = k.shell(rows, .009)
    add(out, SHELL)
    add(inner, LINING)
    add(edge([Vector(r[-1]) for r in rows], .0050), BRASS)

    # Back: ivory vertebrae, a brass yoke that holds the ring, team lights.
    for i in range(6):
        y = .520 - i * .070
        p, n = BODY.on(0, y, .004, True)
        b.add(k.shard(k.slate([(-.030 + .002 * i, -.020), (.030 - .002 * i, -.020), (.042 - .003 * i, .018), (-.042 + .003 * i, .018)], .018, -.006), .003), IVORY_S, waist, at="torso", local=k.place(p, n), flat=True)
    for s in (-1, 1):
        g = [[BODY.around(s * lerp(172, 112, i / 5), lerp(.560, lerp(.360, .450, i / 5), j / 4), .010)[0] for j in range(5)] for i in range(6)]
        out, inner = k.shell(g, .013)
        add(out, SHELL)
        for y, w in ((.500, .030), (.436, .022)):
            p, n = BODY.around(s * 158, y, .014)
            add(k.block(w, .016, .008, .002), "team", k.place(p, n), ao=False)
        add(vm.tube([(.030 * s, .500, -.128), (.052 * s, .505, -.170), (.040 * s, .500, -.200)], .010, 6, [.012, .010, .006]), BRASS)
    add(vm.moved(vm.cylinder(.026, .020, .030, 12, .004), tr(0, .500, -.118) @ rot(x=-90)), BRASS)
    add(vm.ellipsoid(.017, .017, .012, 10, 6), GLOW, tr(0, .500, -.152), ao=False)

    # Belt with an hourglass buckle, team light under it.
    b.add(vm.band(.012, .056, .156, .124, 2.4, .024, 26), BRASS_I, hips, at="torso")
    b.add(vm.band(-.006, .012, .154, .122, 2.4, .022, 26), "team", hips, at="torso", ao=False)
    glass = [(-.032, -.040), (.032, -.040), (.030, -.026), (.007, 0), (.030, .026), (.032, .040), (-.032, .040), (-.030, .026), (-.007, 0), (-.030, -.026)]
    b.add(k.block(.086, .092, .020, .006), SHELL_S, hips, at="torso", local=tr(0, .032, .124), flat=True)
    b.add(vm.slab(glass, .012, .002, 1), IVORY_S, hips, at="torso", local=tr(0, .032, .138), flat=True)
    # The Lark's flight recorder on his left hip.
    r = tr(.118, -.062, .094) @ rot(y=48)
    b.add(k.block(.086, .078, .052, .008), RECORDER, hips, at="torso", local=r, flat=True)
    b.add(vm.merge(*[vm.moved(k.bar(.088, .008, .054), tr(0, y, 0)) for y in (-.020, .020)]), IVORY_S, hips, at="torso", local=r)
    b.add(k.block(.030, .022, .010, .003), SUIT_S, hips, at="torso", local=r @ tr(0, 0, .028), flat=True)
    b.add(vm.tube([(-.030, .030, 0), (-.030, .066, 0), (.030, .066, 0), (.030, .030, 0)], .007, 5), SUIT_S, hips, at="torso", local=r)
    # Two brass weights on the other hip, like a wall clock's.
    for i, (x, z, y) in enumerate(((-.150, .060, -.070), (-.158, .020, -.092))):
        b.add(vm.lathe([(.004, .070 - y - .070), (.004, .030), (.015, .024), (.016, -.030), (.008, -.040)], 10), BRASS, hips, at="torso", local=tr(x, y, z))


# ------------------------------------------------------------------ coat tails

def tail(b, hips, name, thigh, s):
    """One coat tail: `phi` runs from the front edge over his side to the slit."""
    t0 = b.bone(name)

    def cloth(phi, t, off=0.0):
        q = t ** .9
        a = math.radians(phi)
        fold = math.sin(a * 7.5 + .8) + .45 * math.sin(a * 13 + 1.1)
        amp = .030 * t
        rx, rz = .160 + .120 * q, .130 + .165 * q
        front = smoothstep(110, 48, phi)
        drop = lerp(.034, -.660 + .230 * front - .040 * math.sin(math.radians(phi - 90) * 2), t)
        return Vector((s * math.sin(a) * (rx + fold * amp + off), drop, math.cos(a) * (rz + fold * amp + off)))

    def rule(co):
        # Hangs from the hips, swings with its own pivot, and the thigh pushes
        # the side of it out of the way.
        phi = math.degrees(math.atan2(s * co[0], co[2])) % 360
        low = smoothstep(.02, -.20, co[1])
        side = smoothstep(150, 70, phi) * .60 * smoothstep(-.02, -.40, co[1])
        return {hips: 1 - low, t0: low * (1 - side), thigh: low * side}

    a0, a1 = 50, 174
    rows, hem, front, slit = [], [], [], []
    n = 15
    for i in range(n):
        u = i / (n - 1)
        rows.append([cloth(lerp(a0 + 8 * t, a1 - 5 * t, u), t) for t in [j / 8 for j in range(9)]])
        hem.append(cloth(lerp(a0 + 8, a1 - 5, u), .985, .004))
    for j in range(9):
        t = j / 8
        front.append(cloth(a0 + 8 * t, t, .004))
        slit.append(cloth(a1 - 5 * t, t, .004))
    out, _ = k.shell(rows, .011)
    _, inner = k.shell([[c[j] for j in (0, 2, 4, 6, 8)] for c in rows[::2]], .011)
    b.add(out, SHELL, rule, at="hips")
    b.add(inner, LINING, rule, at="hips")
    b.add(k.sweep(hem, (0, 1, 0), k.ring_pts(.016, .008, 6)), BRASS, rule, at="hips")
    for line in (front, slit):
        b.add(vm.tube(line, .0058, 4), BRASS, rule, at="hips")
    # The front edge turned back over the cloth.
    turn = [[cloth(a0 + 8 * t + (5 + 20 * t) * i / 3, t, .007 + .010 * math.sin(math.pi * i / 3) * t) for i in range(4)] for t in [j / 7 for j in range(8)]]
    flap, _ = k.shell(turn, .006)
    b.add(flap, LINING, rule, at="hips")


# ------------------------------------------------------------------ the bladed ring

def ring(b):
    d = b.bone("_halo")
    add = adder(b, d, "_halo")
    add(hoop([(-.014, .352), (.014, .352), (.021, .366), (.021, .424), (.004, .474), (-.004, .474), (-.021, .424), (-.021, .366)], 48), IVORY, flat=True)
    for z in (-1, 1):
        face = tr(0, 0, .021 * z) @ rot(y=0 if z > 0 else 180)
        add(vm.moved(vm.torus(.386, .0085, 48, 4), rot(x=90)), GLOW, tr(0, 0, .0200 * z), ao=False)
        add(vm.merge(*[vm.moved(k.block(.012 if i % 3 else .026, .024 if i % 3 else .034, .012, .002), on_dial(i, .412)) for i in range(12)]), BRASS, face, flat=True)
    # Twelve o'clock: a brass boss, so you can see it turn.
    add(k.shard([(x, y, z) for z in (-.030, .030) for x, y in ((-.034, .352), (.034, .352), (.030, .446), (0, .476), (-.030, .446))], .005), BRASS_I, flat=True)
    add(vm.merge(*[vm.moved(vm.ellipsoid(.013, .013, .008, 10, 5), tr(0, .400, .030 * z)) for z in (-1, 1)]), GLOW, ao=False)
    # Eight hooked blades, all swept the same way.
    blade = [(-.074, -.022), (.052, -.022), (.066, .030), (.112, .142), (.030, .100), (-.030, .050)]
    core = [(-.036, -.004), (.034, -.004), (.046, .038), (.070, .096), (.026, .072), (-.012, .034)]
    for i in range(8):
        f = rot(z=-45 * i - 22.5) @ tr(0, .462, 0)
        add(vm.slab(blade, .022, .005, 1), SHELL, f, flat=True)
        add(vm.slab(core, .030, .002, 1), IVORY_S, f, flat=True)


# ------------------------------------------------------------------ limbs

def arm(b, name, s):
    upper, fore = b.arm(name, -.350)
    # Shoulder: a dark ball under three lapped plates, an ivory fin on top.
    b.add(vm.ellipsoid(.056, .058, .056, 14, 9), SUIT_S, upper, at=name)
    for n, (lift, e0, e1, half) in enumerate(((.000, -52, 6, 96), (.008, -20, 40, 104), (.016, 14, 80, 116))):
        g = []
        for i in range(9):
            q = math.radians(lerp(-half, half, i / 8))
            r = .078 + lift
            g.append([(s * (math.cos(q) * r * math.cos(math.radians(e)) + .006), .010 + (r + .008) * math.sin(math.radians(e)), math.sin(q) * (r + .010) * math.cos(math.radians(e)))
                      for e in (lerp(e1, e0, j / 3) for j in range(4))])
        out, inner = k.shell(g, .009)
        b.add(out, SHELL if n < 2 else SHELL, upper, at=name)
        b.add(edge([c[-1] for c in g], .0052, 4), BRASS, upper, at=name)
    fin = [(-.062, .000), (.050, .000), (.030, .040), (-.020, .066), (-.078, .078)]
    b.add(vm.slab(fin, .016, .004, 1), IVORY, upper, at=name, local=tr(.036 * s, .088, 0) @ rot(z=-22 * s) @ rot(y=-90) , flat=True)
    # Upper arm: a slim suit with ivory at the back, a brass band above the elbow.
    b.add(vm.loft([(-.030, .043, .045, 2), (-.140, .046, .050, 2.1), (-.350, .037, .040, 2)], 14, cap0=0, cap1=.3), SUIT, vm.split(upper, fore, -.350, .06), at=name)
    b.add(vm.band(-.288, -.262, .046, .049, 2, .012, 16), BRASS, upper, at=name)
    b.add(vm.moved(vm.cylinder(.040, .040, .094, 14, .006), tr(-.047, 0, 0) @ rot(z=-90)), IVORY, vm.split(upper, fore, -.350, .02), at=name, local=tr(0, -.350, 0))
    # Forearm: a flared violet gauntlet over the suit.
    b.add(vm.loft([(-.350, .036, .038, 2), (-.420, .038, .040, 2), (-.650, .029, .032, 2)], 12, cap0=None, cap1=None), SUIT_S, fore, at=name)
    b.add(vm.loft([(-.392, .056, .062, 2.4), (-.402, .064, .071, 2.4), (-.470, .058, .064, 2.4), (-.590, .046, .050, 2.4), (-.606, .040, .044, 2.4)], 18, cap0=0, cap1=0), SHELL, fore, at=name)
    b.add(vm.band(-.418, -.398, .068, .075, 2.4, .012, 18), BRASS, fore, at=name)
    b.add(vm.band(-.612, -.592, .048, .052, 2.4, .012, 18), BRASS, fore, at=name)
    # The forearm dial, facing outward; its hand turns on its own pivot.
    face = tr(.050 * s, -.500, 0) @ rot(y=90 * s)
    b.add(vm.moved(vm.cylinder(.054, .052, .018, 16), rot(x=90)), IVORY_S, fore, at=name, local=face, ao=False)
    b.add(vm.moved(vm.torus(.053, .0075, 16, 5), rot(x=90)), BRASS_I, fore, at=name, local=face @ tr(0, 0, .015))
    b.add(vm.merge(*[vm.moved(k.bar(.005, .010, .004), on_dial(i, .040)) for i in range(0, 12, 3)]), SUIT_S, fore, at=name, local=face @ tr(0, 0, .019))
    n = "_dial_" + name[-1]
    d = b.bone(n)
    turn = rot(y=90 * s)
    b.add(vm.slab([(-.005, -.012), (.005, -.012), (.006, .024), (0, .040), (-.006, .024)], .004, .001, 1), SHELL_S, d, at=n, local=turn, flat=True)
    b.add(vm.moved(vm.cylinder(.008, .007, .007, 8), rot(x=90)), BRASS, d, at=n, local=turn)
    # A long gloved hand with an ivory plate on its back.
    b.add(k.open_hand(s, .75, 1.10), SUIT, fore, at=name, local=tr(0, -.660, 0))
    b.add(k.shard(k.slate([(-.028, -.030), (.028, -.030), (.032, .026), (-.032, .026)], .010, -.006), .003), IVORY_S, fore, at=name, local=tr(.024 * s, -.704, .002) @ rot(y=90 * s), flat=True)


def leg(b, name, s):
    thigh, shin = b.leg(name, -.440, -.880)
    knee = vm.split(thigh, shin, -.440, .06)
    b.add(vm.loft([(.020, .070, .074, 2.1), (-.100, .074, .080, 2.1), (-.300, .056, .062, 2.1), (-.440, .046, .052, 2.1), (-.520, .046, .054, 2.1)], 16, cap0=0, cap1=.3), SUIT, knee, at=name)
    # Thigh guard: a long plate round the outside with a brass edge.
    skin = k.Skin([(-.040, .080, .086), (-.120, .080, .087), (-.300, .062, .069), (-.380, .056, .062)], 2.1)
    g = [[skin.around(s * a, y - .030 * math.cos(math.radians(a - 60)), .004)[0] for y in (-.060, -.130, -.220, -.310)] for a in (-30, 0, 30, 60, 90, 120, 146)]
    out, inner = k.shell(g, .010)
    b.add(out, SHELL, thigh, at=name)
    b.add(edge([Vector(c[-1]) for c in g], .0052), BRASS, thigh, at=name)
    # Knee: an ivory shield over a brass hinge.
    b.add(vm.moved(vm.cylinder(.040, .040, .114, 12, .005), tr(-.057, 0, 0) @ rot(z=-90)), BRASS, vm.split(thigh, shin, -.440, .02), at=name, local=tr(0, -.440, 0))
    b.add(k.shard(k.slate([(-.036, -.070), (0, -.092), (.036, -.070), (.050, .010), (.026, .066), (0, .084), (-.026, .066), (-.050, .010)], .024, -.016, (0, .004, .036)), .005), IVORY, shin, at=name,
          local=tr(0, -.440, .056), flat=True)
    # Tall boots with a turned brass top and an ivory blade down the shin.
    b.add(vm.loft([(-.505, .062, .070, 2.2), (-.516, .072, .080, 2.2), (-.590, .066, .078, 2.2, 0, -.006), (-.740, .050, .058, 2.2), (-.850, .050, .062, 2.2, 0, .004), (-.905, .056, .092, 2.5, 0, .026), (-.950, .058, .128, 2.8, 0, .046), (-.962, .054, .124, 2.8, 0, .046)],
                  16, cap0=0, cap1=0), SHELL, shin, at=name)
    b.add(vm.band(-.532, -.508, .077, .085, 2.2, .014, 16), BRASS_I, shin, at=name)
    b.add(vm.band(-.862, -.846, .056, .068, 2.2, .010, 18, 0, .004), BRASS, shin, at=name)
    b.add(k.shard([(-.014, -.560, .066), (.014, -.560, .066), (0, -.560, .086), (-.012, -.790, .050), (.012, -.790, .050), (0, -.800, .064), (0, -.640, .092)], .003), IVORY_S, shin, at=name, flat=True)
    b.add(vm.sphere_patch(.060, -90, 90, 2, 78, 8, 4, ry=.050, rz=.096, center=(0, -.950, .078)), IVORY_S, shin, at=name)
    b.add(vm.loft([(-.980, .058, .134, 3.0, 0, .046), (-.956, .064, .140, 3.0, 0, .046)], 18, cap0=0, cap1=0), SUIT, shin, at=name)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso)
    for s, side in ((1, "l"), (-1, "r")):
        leg(b, "leg_" + side, s)
        arm(b, "arm_" + side, s)
        tail(b, hips, "_tail_" + side, b.bone("leg_" + side, "thigh"), s)
    head(b, torso)
    ring(b)
