"""Hush, Assassin (Halcyon): the listener who can't take the headset off.

Made by Opus 5.6 (Dec 2026): a small comms tech in a warm gray linen jacket,
the waist, forearms and shins bound in strips of bone-colored cloth. A sealed
helmet bandaged in the same strips to keep the sound out, one window left open:
a dark scope screen with the whisper running across it as a live trace. Over it
the big headset, each ivory earcup broken open round its lit works, its cable
cut and hanging. A plum scarf that frays into nebula violet, a field recorder
on the chest, a radio on the back, split-toe boots. In each fist a tuning-fork
dagger: two steel tines with the note ringing between them.

Hush always stands in a crouch, so the legs are built bent (see fold()).
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

LINEN = "hull+ink"
CLOTH = "rgb:FFFFFF+ink"        # painted per vertex: cloth, leather, shells
PLAIN = "rgb:FFFFFF"            # the same without an outline: linings, marks
STEEL = "rgb:FFFFFF+metal+ink"
METAL = "rgb:FFFFFF+metal"
GLOW, EDGE, TEAM = "core", "var:_blade_mat", "team"

BONE, BONE_D, GRAY = "EBDDC2", "B5A184", "6C6662"
PANTS, DARK, BLACK = "45404A", "2A2530", "0F0C14"
PLUM, VIOLET, SILVER, IRON = "5D4684", "B48CFF", "DAD8E2", "6A6872"

BODY = k.Skin([(.600, .080, .068), (.565, .122, .084), (.500, .146, .094), (.420, .150, .096), (.330, .138, .091), (.240, .126, .087), (.160, .128, .090),
               (.060, .140, .098), (0, .144, .100), (-.090, .144, .102)], 2.4)
# A leg is drawn straight (knee and ankle down -Y), then bent at the knee.
KNEE, ANKLE = -.395, -.760
UP = rot(x=-21)                                             # the thigh, tipped forward
DOWN = tr(*(UP @ Vector((0, KNEE, 0)))) @ rot(x=22.8) @ tr(0, -KNEE, 0)    # the shin, back under the hips
THIGH = k.Skin([(.05, .046, .054), (-.06, .067, .077), (-.18, .067, .076), (-.30, .056, .063), (-.395, .051, .057)], 2.2)


def fold(bm):
    """Bends a straight piece that spans the knee."""
    def fn(co):
        t = smoothstep(KNEE + .05, KNEE - .05, co.y)
        return (UP @ co) * (1 - t) + (DOWN @ co) * t
    return vm.deform(bm, fn)


def flat(h):
    c = tuple(k.srgb(h))
    return lambda co: c


def worn(h, f=36.0, deep=.15):
    """A cloth paint with soft wear in it."""
    c = k.srgb(h)

    def fn(co):
        x, y, z = co
        n = .5 + .25 * (math.sin(x * f + 1.3 * math.sin(y * f * .7)) + math.sin(y * f * 1.2 + 1.7 * math.sin(z * f * .9 + x * 9)))
        return tuple(c * (1 - deep * n))
    return fn


def trace(turn=1.0):
    """The whisper: a flat line that jumps once and settles, as (x, y) points
    from -1 to 1. One tall jump: a row of even spikes reads as teeth."""
    return [(x * turn, y * turn) for x, y in ((-1, 0), (-.50, 0), (-.40, .16), (-.31, -.14), (-.22, .04), (-.10, .98), (.04, -.86), (.15, .42), (.25, -.20), (.34, .08), (.44, 0), (1, 0))]


# ------------------------------------------------------------------ head

C = np.array((0.0, .004, .0))


def helmet(p):
    q = k.mirror(p)
    d = k.ell(q, (0, .016, -.010), (.122, .130, .134))
    d = k.su(d, k.cap(q, (0, -.070, .050), (.040, -.062, .026), .062, .062), .05)  # jaw
    return k.su(d, k.cap(q, (0, -.084, .082), (.022, -.080, .074), .034, .032), .035)  # chin


def on_dir(d, lift=0.0):
    d = np.array(d, float)
    d /= np.linalg.norm(d)
    t = .32
    for _ in range(80):
        t -= np.clip(helmet(np.array([C + d * t]))[0], -.01, .03) * .8
    return Vector(C + d * (t + lift))


def on(yaw, pitch, lift=0.0):
    a, e = math.radians(yaw), math.radians(pitch)
    return on_dir((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)), lift)


def bandage(pitch, tilt, lean, width, lift, a0=0, a1=360, n=30):
    """A strip of linen round the helmet: the circle at `pitch` round an axis
    tipped `tilt` degrees up in front and `lean` to a side."""
    m = rot(x=-tilt, z=lean).to_3x3()
    g = []
    for i in range(n + 1):
        a = math.radians(lerp(a0, a1, i / n))
        col = []
        for j in range(3):
            e = math.radians(pitch + width * (j / 2 - .5) + 1.2 * math.sin(a * 3 + pitch))
            d = m @ Vector((math.sin(a) * math.cos(e), math.sin(e), math.cos(a) * math.cos(e)))
            col.append(on_dir(d, lift + (.004 if j == 1 else 0) + .0015 * math.sin(a * 5 + pitch)))
        g.append(col)
    return k.shell(g, .008)[0]


def screen(u, v, lift=0.0):
    """A point on the scope window, u and v from -1 to 1."""
    return on(47 * u, 7 + 25 * v - 3 * u * u, lift)


def head(b):
    h, torso = b.bone("head"), b.bone("torso")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=local, **kw)
    neck = [(-.165, .056, .052, 2)]
    for i in range(3):
        neck += [(-.146 + i * .020, .062, .058, 2), (-.136 + i * .020, .054, .050, 2)]
    b.add(vm.loft(neck, 12, cap0=None, cap1=None), PLAIN, vm.split(h, torso, -.120, .05), at="head", color=flat(DARK))
    add(k.sculpt(helmet, C, k.dense_front(10, 8), [-74, -52, -30, -10, 12, 34, 56, 76]), CLOTH, color=worn(BONE_D))

    # The window: dark glass, a frame, and the whisper running across it.
    lo, hi = k.srgb("0B0811"), k.srgb("37305A")
    y0, y1 = screen(0, -1).y, screen(0, 1).y
    g = []
    for i in range(13):
        u = 2 * i / 12 - 1
        r = (1 - abs(u) ** 5) ** .2 if abs(u) < 1 else .45
        g.append([screen(u, (2 * j / 5 - 1) * max(r, .45), .010) for j in range(6)])
    add(k.shell(g, .010)[0], METAL, ao=False, color=lambda co: tuple(lo + (hi - lo) * smoothstep(y0, y1, co[1]) ** 2))
    rim = []
    for i in range(26):
        a = 2 * math.pi * i / 26
        c, s = math.cos(a), math.sin(a)
        rim.append(screen(1.03 * math.copysign(abs(c) ** .5, c), 1.04 * math.copysign(abs(s) ** .5, s), .010))
    add(k.sweep(rim, (0, 1, .2), k.ring_pts(.0095, .0105, 6), close=True), STEEL, color=flat(IRON))
    add(vm.tube([screen(.92 * x, .66 * y, .0145) for x, y in trace()], .0052, 5), GLOW, ao=False)
    add(vm.tube([screen(.92 * x + .10, .50 * y - .04, .0115) for x, y in trace()[1:-1]], .0028, 4), PLAIN, ao=False, color=flat(VIOLET))
    for v in (-.80, .80):   # the scope's ticks
        for u in (-.72, -.36, 0, .36, .72):
            p = screen(u, v, .011)
            add(k.bar(.0035, .012, .004), PLAIN, k.place(p, p - Vector(C)), color=flat("6E6496"), ao=False)

    # Bandaged all round, to keep the sound out.
    for i, (p, tilt, lean, w, lift, a0, a1) in enumerate((
            (-2, 0, -5, 19, .004, 60, 300), (-20, -4, 6, 18, .006, 62, 298), (17, 3, 4, 19, .007, 58, 302),
            (37, 5, 4, 17, .009, 0, 360), (51, 1, -9, 19, .006, 0, 360), (68, 4, 7, 24, .008, 0, 360),
            (-29, -3, -7, 17, .009, 0, 360), (-46, 4, 6, 19, .006, 0, 360))):
        full = a1 - a0 == 360
        add(bandage(p, tilt, lean, w, lift, a0, a1, (24 if p < 60 else 16) if full else 14), CLOTH if full else PLAIN, color=worn(BONE if i % 2 else "D2C1A2", 60))
    add(vm.ellipsoid(.036, .012, .036, 10, 6), CLOTH, tr(*on(0, 88, .004)), color=worn(BONE_D))

    # The headset: a padded band over the crown, a sprung steel hoop on top,
    # steel sliders down to the cups.
    arc = lambda r, h0, a: Vector((r * math.sin(math.radians(a)), .010 + h0 * math.cos(math.radians(a)), -.008))
    add(k.bevel(k.sweep([arc(.162, .166, a) for a in np.linspace(-72, 72, 15)], (0, 0, 1), k.chamfered(.062, .020, .006)), .002), CLOTH, color=flat(DARK), flat=True)
    add(k.sweep([arc(.177, .182, a) for a in np.linspace(-78, 78, 17)], (0, 0, 1), k.chamfered(.040, .012, .003)), CLOTH, color=flat(BONE), flat=True)
    add(k.sweep([arc(.183, .1885, a) for a in np.linspace(-58, 58, 15)], (0, 0, 1), k.chamfered(.020, .010, .002)), TEAM, ao=False, flat=True)
    for s in (-1, 1):
        add(k.block(.024, .060, .058, .006), CLOTH, tr(.171 * s, .083, -.008) @ rot(z=-10 * s), color=flat(DARK), flat=True)
        for z in (-.024, .008):
            add(vm.cylinder(.0055, .0055, .075, 6), METAL, tr(.176 * s, .035, z), color=flat(SILVER))
    for i, s in ((0, -1), (1, 1)):
        cup(b, i, s)


def cup(b, i, s):
    """An earcup, built along +Y (outward), its shell broken open."""
    name = "_cups[%d]" % i
    c = b.bone(name)
    m = rot(z=-90 * s)
    add = lambda bm, role, local=tr(), **kw: b.add(bm, role, c, at=name, local=m @ local, **kw)
    add(vm.torus(.066, .026, 18, 6, .95), CLOTH, tr(0, -.018, 0), color=flat(DARK))
    add(vm.lathe([(.050, -.020), (.050, -.006)], 14), PLAIN, color=flat(BLACK))
    # The lit works under the shell.
    add(vm.lathe([(.082, -.004), (.084, .026), (.072, .040), (.030, .044)], 18), GLOW, ao=False)
    # The shell: one sheet round the cup, its two ends the jagged crack.
    prof = [(.088, -.010), (.099, .000), (.100, .024), (.092, .040), (.074, .050), (.052, .054), (.030, .054)]
    jag = (0, 6, -7, 8, -7, 10, 0)
    # Where the crack opens, as an angle in the cup's plane: up and to the front.
    # In the cup's space local X runs down (left cup) or up (right), Z front.
    mid = 135 if s > 0 else 45
    g = []
    n = 22
    for q in range(n + 1):
        row = []
        for j, (r, y) in enumerate(prof):
            wide = 6 + j * 1.8
            e = jag[j] * (1 if q < n / 2 else .7)
            a = math.radians(lerp(mid + wide + e, mid + 360 - wide + e, q / n))
            row.append((r * math.cos(a), y, r * math.sin(a)))
        g.append(row)
    out, _ = k.shell(g, .010)
    add(out, CLOTH, color=worn(BONE, 50, .10))
    # A second, hairline crack across the other side, and the team's ring.
    a = math.radians(mid + 160)
    line = [(r * math.cos(a + d), y + .0015, r * math.sin(a + d)) for (r, y), d in zip(prof[1:], (.0, .10, -.05, .12, .0, .1))]
    add(vm.tube(line, .0042, 4), GLOW, ao=False)
    ring = [(.0815 * math.cos(math.radians(d)), .049, .0815 * math.sin(math.radians(d))) for d in np.linspace(mid + 40, mid + 320, 24)]
    add(vm.tube(ring, .0070, 5), TEAM, ao=False)
    add(vm.lathe([(.034, .040), (.036, .060), (.028, .066)], 12), STEEL, color=flat(IRON))
    add(k.bar(.040, .006, .008), PLAIN, tr(0, .066, 0) @ rot(y=30), color=flat(VIOLET))
    b_add = lambda bm, role, local=None, **kw: b.add(bm, role, c, at=name, local=local, **kw)
    if s > 0:   # the microphone, on a bent arm in front of the bandages
        b_add(vm.tube([(.030, -.075, .030), (.022, -.104, .070), (-.010, -.118, .120), (-.066, -.112, .152), (-.112, -.102, .160)], .0065, 6), STEEL, color=flat(IRON))
        b_add(vm.ellipsoid(.021, .017, .017, 10, 7), CLOTH, tr(-.120, -.100, .160), color=flat(DARK))
        b_add(vm.ellipsoid(.008, .008, .006, 8, 5), GLOW, tr(-.122, -.100, .176), ao=False)
    else:       # a stub aerial, taped on
        b_add(vm.tube([(-.030, .070, -.030), (-.040, .150, -.052), (-.046, .205, -.066)], .006, 6, [.009, .006, .004]), METAL, color=flat(IRON))
        b_add(vm.ellipsoid(.010, .010, .010, 8, 6), PLAIN, tr(-.047, .208, -.067), color=flat(VIOLET))


def cord(b):
    """The headset's cable: coiled, and cut."""
    c = b.bone("_cord")
    pts, r = [], .0125
    for i in range(46):
        t = i / 45
        y = -.030 - .235 * t
        x, z = .012 + .030 * math.sin(t * 2.2), -.020 - .085 * t ** .8
        a = 2 * math.pi * 6 * t
        w = r * smoothstep(0, .08, t) * smoothstep(1, .92, t)
        pts.append((x + math.cos(a) * w, y, z + math.sin(a) * w))
    b.add(vm.tube([(0, .040, .004), (.004, -.012, -.012)] + pts, .0056, 4), PLAIN, c, at="_cord", color=flat(DARK))
    x, y, z = pts[-1]
    m = tr(x, y, z) @ rot(x=12)
    b.add(vm.cylinder(.0105, .0105, .040, 8, .002), CLOTH, c, at="_cord", local=m @ tr(0, -.036, 0), color=flat(BONE))
    for i, (dx, dz) in enumerate(((-.006, .003), (.005, .005), (.001, -.006))):
        b.add(vm.tube([(0, -.030, 0), (dx, -.050, dz), (dx * 2.6, -.066 - .006 * i, dz * 2.4)], .0030, 4), METAL, c, at="_cord", local=m, color=flat("E0A060"))


# ------------------------------------------------------------------ body

def jacket_at(a, y, off=0.0):
    return BODY.around(a, y, .011 + .044 * smoothstep(.12, -.08, y) + .0035 * math.cos(math.radians(a) * 9) * smoothstep(.12, -.05, y) + off)[0]


def body(b, hips, torso):
    waist = vm.split(torso, hips, .10, .12)
    add = lambda bm, role, w=torso, local=None, **kw: b.add(bm, role, w, at="torso", local=local, **kw)
    add(BODY.mesh(14, cap0=.2, cap1=.3), PLAIN, waist, color=flat(PANTS))
    # The jacket: one wrapped sheet, the left side over the right.
    ys = [.575, .53, .46, .39, .32, .25, .18, .11, .04, -.02, -.070]
    e0 = [44, 36, 24, 12, 2, -7, -13, -17, -20, -23, -26]
    n = 30
    g = [[jacket_at(lerp(a - 10, a + 362, i / n), y, .009 * smoothstep(.80, 1.0, i / n)) for a, y in zip(e0, ys)] for i in range(n + 1)]
    out, _ = k.shell(g, .010)
    _, lining = k.shell([c[-4:] for c in g[::2]], .010)
    add(out, LINEN, waist)
    add(lining, PLAIN, waist, color=flat(DARK))
    # Broad bone lapels crossing over the chest, and the hem.
    for turn, off, part in ((1, .020, slice(0, 6)), (1, .013, slice(7, 11)), (-1, .010, slice(0, 5))):
        q = [(jacket_at((a + 4) * turn, y, off), jacket_at((a + 4) * turn, y, off + .02)) for a, y in list(zip(e0, ys))[part]]
        add(vm.ribbon([p for p, _ in q], [Vector(e) - Vector(p) for p, e in q], .034, .012), CLOTH, waist, color=worn(BONE))
    add(k.sweep([jacket_at(lerp(-36, 336, i / 28), -.068, .003) for i in range(29)], (0, 1, 0), k.ring_pts(.011, .007, 5)), CLOTH, waist, color=flat(BONE_D))
    # The waist, bound tight: strips of linen, each at its own slant.
    for i, (y, z, w) in enumerate(((.292, 5, .042), (.262, -6, .040), (.234, 4, .038), (.150, -5, .040), (.124, 5, .036))):
        rx, rz = BODY.section(y)
        add(vm.band(-w / 2, w / 2, rx + .026 + .003 * (i % 2), rz + .026 + .003 * (i % 2), 2.4, .014, 18), CLOTH, waist, tr(0, y, 0) @ rot(z=z), color=worn(BONE if i % 2 else "D2C1A2", 60))
    # The team's light, tied over them.
    add(vm.band(.176, .208, .160, .122, 2.4, .016, 24), TEAM, waist, ao=False)
    for y0, y1 in ((.166, .179), (.205, .217)):
        add(vm.band(y0, y1, .163, .125, 2.4, .022, 24), PLAIN, waist, color=flat(DARK))
    p, nn = BODY.around(-24, .191, .040)
    add(k.plate(k.chamfered(.056, .062, .014), .016, .004), STEEL, waist, k.place(p, nn), flat=True, color=flat(SILVER))
    add(k.plate(k.chamfered(.030, .034, .008), .020, .002), PLAIN, waist, k.place(p, nn), flat=True, color=flat(DARK))
    # Pouches.
    for a, w, c in ((64, .062, DARK), (100, .052, PLUM), (-78, .070, DARK)):
        p, nn = BODY.around(a, .110, .062)
        m = k.place(p, nn)
        add(k.block(w, .076, .040, .009), CLOTH, waist, m, color=worn(c), flat=True)
        add(k.block(w + .006, .032, .046, .007), CLOTH, waist, m @ tr(0, .028, .002), color=flat(BONE_D), flat=True)
        add(k.bar(.013, .014, .008), METAL, waist, m @ tr(0, .012, .025), color=flat(SILVER))

    # The strap, and the field recorder that caught the whisper.
    f = [BODY.around(a, y, .026) for a, y in zip(np.linspace(-58, 78, 12), np.linspace(.560, .325, 12))]
    add(vm.ribbon([p for p, _ in f], [q for _, q in f], .034, .009), CLOTH, color=flat(DARK))
    f = [BODY.around(a, y, .026) for a, y in zip(np.linspace(78, 302, 15), np.linspace(.325, .560, 15))]
    add(vm.ribbon([p for p, _ in f], [q for _, q in f], .034, .009), CLOTH, color=flat(DARK))
    p, nn = BODY.around(40, .392, .034)
    m = k.place(p, nn) @ rot(z=-24)
    add(k.block(.094, .066, .026, .006), CLOTH, local=m, flat=True, color=flat(IRON))
    add(k.block(.080, .040, .010, .003), PLAIN, local=m @ tr(0, .006, .012), flat=True, color=flat(BLACK))
    for x in (-.021, .021):
        add(vm.lathe([(.0165, 0), (.0165, .005), (.006, .006)], 10), METAL, local=m @ tr(x, .007, .015) @ rot(x=90), color=flat(SILVER))
        for q in range(3):
            add(k.bar(.004, .012, .003), PLAIN, local=m @ tr(x, .007, .0215) @ rot(z=120 * q + 20) @ tr(0, .009, 0), color=flat(BLACK))
    add(k.bar(.012, .008, .008), GLOW, local=m @ tr(.032, -.023, .013), ao=False)
    add(k.bar(.034, .008, .006), PLAIN, local=m @ tr(-.016, -.023, .012), color=flat(VIOLET))


def scarf(b, torso):
    add = lambda bm, role, w=torso, at="torso", **kw: b.add(bm, role, w, at=at, **kw)
    fray = lambda y0, y1, axis=1: k.fade(VIOLET, PLUM, y1, y0, axis)
    for r, y, w, lean, c in ((.118, .566, .036, -9, PLUM), (.106, .612, .032, 8, "6C5496")):
        loop, secs = [], []
        for i in range(18):
            a = 2 * math.pi * i / 18
            loop.append((math.sin(a) * r, y - .026 * math.cos(a) + math.radians(lean) * math.sin(a) * r, math.cos(a) * r * .92 - .004))
            u = w * (1 + .14 * math.sin(4 * a + y * 40))
            secs.append([(u * (1 + .16 * math.cos(3 * q + 3 * a)) * math.cos(q), u * .80 * math.sin(q)) for q in [2 * math.pi * m / 6 for m in range(6)]])
        add(k.sweep(loop, (0, 1, 0), secs, close=True), CLOTH, color=worn(c, 40, .20))
    # Two long tails, thinning into violet threads.
    t = b.bone("_scarf")
    add(vm.ellipsoid(.036, .032, .030, 10, 7), CLOTH, t, "_scarf", local=tr(0, 0, -.022), color=flat("6C5496"))
    for s, ln, x1, z1, w1 in ((-1, .46, -.085, -.175, .046), (1, .34, -.012, -.200, .040)):
        rows = []
        for i in range(11):
            v = i / 10
            p = Vector((lerp(.010 * s, x1, v ** .9) + .010 * math.sin(v * 5 + s), -ln * v, -.030 + z1 * v ** .55 + .018 * math.sin(v * 7 + s)))
            w = lerp(.020, w1, smoothstep(0, .4, v)) * (1 - .35 * smoothstep(.85, 1, v))
            a = .45 * math.sin(v * 5.5 + s) + .2 * s
            d = Vector((math.cos(a), .10 * s, math.sin(a))) * w
            tear = Vector((0, -.022 * (v == 1), 0))
            rows.append([p - d, p - d * .33 + Vector((0, 0, -.007)) + tear, p + d * .33 + Vector((0, 0, .006)) - tear, p + d])
        out, lin = k.shell(rows, .007)
        for sh in (out, lin):
            add(sh, PLAIN, t, "_scarf", ao=False, color=fray(-ln * .35, -ln))
        for i in range(4):
            q = rows[-1][i]
            add(vm.tube([q, q + Vector((.006 * s, -.030 - .012 * (i % 2), -.004)), q + Vector((.002, -.056 - .016 * (i % 2), .004))], .0030, 4, [.0045, .0035, .0015]), PLAIN, t, "_scarf",
                ao=False, color=flat(VIOLET))


def radio(b, torso):
    """The field radio on the back, its face to whoever is behind."""
    m = tr(.034, .372, -.150) @ rot(x=-2, y=180)
    add = lambda bm, role, local=tr(), **kw: b.add(bm, role, torso, at="torso", local=m @ local, **kw)
    w, h, d = .190, .200, .076
    add(k.block(w, h, d, .012), CLOTH, flat=True, color=worn(IRON, 30, .12))
    add(k.block(w - .026, h - .050, .012, .004), CLOTH, tr(0, -.014, d / 2), flat=True, color=flat(BONE))
    # Speaker slots, a scope of its own, three knobs.
    for i in range(4):
        add(k.bar(.060, .007, .006), PLAIN, tr(-.040, -.020 - .015 * i, d / 2 + .006), color=flat(BLACK))
    add(vm.lathe([(.032, 0), (.032, .006), (.026, .007)], 14), STEEL, tr(.040, .018, d / 2 + .006) @ rot(x=90), color=flat(DARK))
    add(vm.tube([(.040 + .021 * x, .018 + .017 * y, d / 2 + .015) for x, y in trace()], .0026, 4), GLOW, ao=False)
    for i, c in enumerate((DARK, DARK, VIOLET)):
        add(vm.cylinder(.011, .009, .014, 8), PLAIN, tr(.012 + .028 * i, -.048, d / 2 + .004) @ rot(x=90), color=flat(c), flat=True)
    add(k.bar(.052, .010, .005), PLAIN, tr(-.044, .034, d / 2 + .006), color=flat(PLUM))
    # Team light along the top, a rail each side.
    add(k.block(w - .030, .020, .026, .005), TEAM, tr(0, h / 2 - .008, d / 2 - .008), flat=True, ao=False)
    for x in (-1, 1):
        add(vm.tube([(x * (w / 2 + .004), -.080, .030), (x * (w / 2 + .016), -.070, .046), (x * (w / 2 + .016), .070, .046), (x * (w / 2 + .004), .080, .030)], .0060, 5), METAL, color=flat(SILVER))
    a = b.bone("_antenna")
    b.add(vm.lathe([(.015, -.010), (.015, .016), (.009, .022)], 8), STEEL, a, at="_antenna", color=flat(DARK))
    b.add(vm.tube([(0, .010, 0), (.006, .13, -.012), (.018, .26, -.034), (.038, .37, -.066)], .004, 5, [.0062, .0052, .0044, .0034]), METAL, a, at="_antenna", color=flat(SILVER))
    b.add(vm.ellipsoid(.0095, .0095, .0095, 8, 6), PLAIN, a, at="_antenna", local=tr(.039, .374, -.067), color=flat(VIOLET))


def tails(b, thighs):
    """The cloth at the back of the belt, the whisper stitched across it."""
    q = b.bone("_tails")

    def at(u, t, off=0.0):
        """u -1..1 from the right to the left, t from the belt down."""
        w = lerp(.112, .150, t ** .8)
        ln = .370 - .045 * u * u + .030 * u
        fold_ = math.cos(u * 8) * .011 * (.25 + .75 * t)
        return Vector((u * w, -t * ln, .046 * u * u - .070 * min(1, t * ln / .16) ** .8 - .026 * t - .012 - fold_ - off))

    def swing(co):
        w = .45 * smoothstep(-.08, -.34, co[1])
        left = smoothstep(-.06, .06, co[0])
        return {i: x for i, x in {q: 1 - w, thighs[0]: w * left, thighs[1]: w * (1 - left)}.items() if x > 0}
    ts = [0, .15, .32, .5, .68, .85, 1]
    out, lin = k.shell([[at(i / 9 - 1, t) for t in ts] for i in range(19)], .009)
    b.add(out, LINEN, swing, at="_tails")
    b.add(lin, PLAIN, swing, at="_tails", color=flat(DARK))
    b.add(vm.tube([at(i / 9 - 1, .980, .002) for i in range(19)], .0085, 5), CLOTH, swing, at="_tails", color=flat(BONE))
    b.add(vm.tube([at(.90 * x, .66 - .20 * y, .006) for x, y in trace(-1)], .0060, 4), PLAIN, swing, at="_tails", color=flat(BONE), ao=False)


# ------------------------------------------------------------------ limbs

def leg_bones(b, name):
    m = b.mat(name)
    at, foot = (m @ (DOWN @ Vector((0, y, 0))) for y in (KNEE, ANKLE))
    return b.bone(name, "thigh"), b.bone(name, "shin", at=at, foot=foot)


def leg(b, name, side):
    thigh, shin = leg_bones(b, name)
    knee_y = (DOWN @ Vector((0, KNEE, 0))).y
    knee = vm.split(thigh, shin, knee_y, .11)
    b.add(fold(vm.loft([(r[0], r[1], r[2], 2.2) for r in THIGH.rings] + [(-.47, .051, .059, 2.2, 0, -.006), (-.56, .047, .054, 2.2, 0, -.007), (-.72, .040, .043, 2.2)], 14, cap0=.3, cap1=None)),
          CLOTH, knee, at=name, color=worn(PANTS))
    if side > 0:    # the left thigh: a pouch of spare tubes
        b.add(vm.band(-.215, -.190, .076, .085, 2.2, .012, 14), CLOTH, thigh, at=name, local=UP, color=flat(DARK))
        p, nn = THIGH.around(84, -.205, .026)
        m = UP @ k.place(p, nn)
        b.add(k.block(.072, .080, .030, .008), CLOTH, thigh, at=name, local=m, flat=True, color=worn(BONE_D))
        for i, c in enumerate((VIOLET, SILVER, VIOLET)):
            b.add(vm.cylinder(.0088, .0088, .046, 7, .002), PLAIN, thigh, at=name, local=m @ tr(-.022 + .022 * i, .018 - .006 * i, .002), color=flat(c))
    else:           # the right one: bound in linen
        for i, (y, z) in enumerate(((-.165, 8), (-.196, -7), (-.227, 6))):
            rx, rz = THIGH.section(y)
            b.add(vm.band(-.020, .020, rx + .010, rz + .010, 2.2, .012, 14), CLOTH, thigh, at=name, local=UP @ tr(0, y, 0) @ rot(z=z), color=worn(BONE if i % 2 else "D2C1A2", 60))
    # Knee pad.
    soft = vm.split(thigh, shin, knee_y, .05)
    kp = tr(*(UP @ Vector((0, KNEE, 0)))) @ tr(0, .004, .040)
    b.add(vm.sphere_patch(.058, -80, 80, -62, 62, 9, 6, ry=.072, rz=.036), CLOTH, soft, at=name, local=kp, color=flat(DARK))
    b.add(k.shard(k.slate([(-.030, .044), (-.040, .006), (0, -.056), (.040, .006), (.030, .044)], .020, -.006, (0, .006, .028)), .005), CLOTH, soft, at=name,
          local=kp @ tr(0, 0, .026), flat=True, color=flat(BONE))
    # Bound shins.
    for i, y in enumerate((-.502, -.546, -.590, -.634, -.678)):
        r = lerp(.056, .046, i / 4)
        b.add(vm.band(-.025, .025, r + .003 * (i % 2), (r + .003 * (i % 2)) * 1.14, 2.2, .012, 12, 0, -.006), CLOTH, shin, at=name, local=DOWN @ tr(0, y, 0) @ rot(x=4, z=(10, -9, 8, -10, 9, -7)[i]),
              color=worn(("D2C1A2", BONE)[i % 2], 60))
    # Split-toe boot, flat on the floor. The ankle stands .06 up.
    a = DOWN @ Vector((0, ANKLE, 0))
    f = -.820
    m = tr(a.x, f, a.z)
    b.add(vm.loft([(.016, .046, .072, 2.7, 0, .012), (.040, .048, .074, 2.6, 0, .012), (.070, .044, .056, 2.3, 0, .004), (.105, .046, .052, 2.1, 0, .006), (.140, .050, .056, 2.1, 0, .012)], 14,
                  cap0=0, cap1=None), CLOTH, shin, at=name, local=m, color=worn(PLUM))
    for x, w, ln in ((.021 * side, .027, .000), (-.027 * side, .020, .010)):    # the big toe is inside
        x = -x
        b.add(vm.loft([(.010, w, .070, 2.6, x, .078 - ln), (.032, w, .068, 2.4, x, .074 - ln), (.052, w * .72, .050, 2.2, x, .058 - ln)], 10, cap0=0, cap1=.35), CLOTH, shin, at=name, local=m,
              color=worn(PLUM))
        b.add(vm.loft([(0, w + .003, .074, 2.8, x, .078 - ln), (.014, w + .004, .075, 2.8, x, .078 - ln)], 10, cap0=0, cap1=0), CLOTH, shin, at=name, local=m, color=flat(DARK))
    b.add(vm.loft([(0, .048, .074, 2.8, 0, .012), (.018, .051, .078, 2.8, 0, .012)], 14, cap0=0, cap1=0), CLOTH, shin, at=name, local=m, color=flat(DARK))
    b.add(vm.band(.118, .142, .056, .062, 2.1, .014, 14, 0, .010), CLOTH, shin, at=name, local=m, color=flat(BONE_D))


def arm(b, name, i, side):
    upper, fore = b.arm(name, -.25)
    elbow = vm.split(upper, fore, -.25, .11)
    # The jacket's sleeve, loose to the elbow.
    rows = [(.048, .034, .038), (.024, .054, .058), (-.03, .057, .061), (-.075, .051, .055), (-.115, .057, .061), (-.150, .050, .053), (-.190, .058, .061), (-.222, .052, .055), (-.258, .061, .064)]
    b.add(vm.loft([(y, x, z, 2.1) for y, x, z in rows], 14, cap0=.5, cap1=0), LINEN, elbow, at=name)
    b.add(vm.band(-.272, -.244, .064, .067, 2.1, .016, 14), CLOTH, elbow, at=name, color=flat(BONE_D))
    b.add(vm.loft([(-.23, .042, .044, 2.1), (-.31, .043, .046, 2.1), (-.40, .036, .039, 2.1), (-.455, .033, .036, 2.1)], 12, cap0=None, cap1=None), PLAIN, elbow, at=name, color=flat(PANTS))
    for j, y in enumerate((-.300, -.333, -.366, -.399)):
        r = lerp(.050, .043, j / 3) + .002 * (j % 2)
        b.add(vm.band(-.020, .020, r, r * 1.06, 2.1, .012, 13), CLOTH, fore, at=name, local=tr(0, y, 0) @ rot(x=5, z=(-10, 9, -8, 10)[j] * side), color=worn((BONE, "D2C1A2")[j % 2], 60))
    # Shoulder: two ivory plates, the team's light under the edge.
    m = tr(.014 * side, .012, 0) @ rot(z=-14 * side)
    b.add(vm.sphere_patch(.074, 0, 360, 2, 84, 18, 5, ry=.066, rz=.078), CLOTH, upper, at=name, local=m, color=flat(BONE))
    b.add(vm.torus(.0735, .0075, 18, 5, 1.2), TEAM, upper, at=name, local=m @ vm.scl(1, 1, 1.055), ao=False)
    b.add(vm.band(-.046, -.004, .072, .075, 2.0, .010, 16), CLOTH, upper, at=name, local=m, color=worn(BONE_D))
    # Glove cuff, closed round, so the fist can turn in it.
    b.add(vm.loft([(-.410, .046, .049, 2.2), (-.432, .048, .051, 2.2), (-.455, .040, .043, 2.2), (-.478, .036, .039, 2.1)], 13, cap0=None, cap1=.6), CLOTH, fore, at=name, color=flat(DARK))
    b.add(vm.band(-.428, -.410, .051, .054, 2.2, .010, 13), CLOTH, fore, at=name, color=flat(PLUM))
    h = "_fists[%d]" % i
    q = b.bone(h)
    g = tr(0, -.020, -.010)
    b.add(vm.moved(k.fist(-side, .0175), vm.scl(.90, .90, .90)), CLOTH, q, at=h, local=g, color=flat(DARK))
    b.add(k.block(.012, .044, .064, .004), CLOTH, q, at=h, local=g @ tr(.050 * side, .010, 0), flat=True, color=flat(BONE))
    dagger(b, i, side)


def dagger(b, i, side):
    """A tuning fork with an edge: the grip and blade run along the pivot's Z."""
    name = "_blades[%d]" % i
    q = b.bone(name)
    add = lambda bm, role, local=tr(), **kw: b.add(bm, role, q, at=name, local=tr(0, -.020, 0) @ local, **kw)
    side_on = rot(y=-90)    # outlines as (forward, up)
    add(vm.cylinder(.0165, .0165, .124, 10, .003), CLOTH, tr(0, 0, -.068) @ rot(x=90), color=flat(PLUM))
    add(vm.lathe([(.012, 0), (.021, .004), (.021, .014), (.012, .020)], 10), STEEL, tr(0, 0, -.060) @ rot(x=-90), color=flat(SILVER))
    # The yoke where the two tines spring from.
    add(k.plate([(.050, -.014), (.060, -.032), (.088, -.036), (.088, .030), (.060, .026), (.050, .014)], .034, .005), STEEL, side_on, flat=True, color=flat(IRON))
    add(k.plate([(.080, -.031), (.380, -.036), (.455, -.026), (.515, -.003), (.445, -.0065), (.100, -.0065)], .017, .004), STEEL, side_on, flat=True, color=flat(SILVER), ao=False)
    add(k.plate([(.080, .008), (.100, .0065), (.430, .0065), (.385, .024), (.080, .026)], .017, .004), STEEL, side_on, flat=True, color=flat(SILVER), ao=False)
    # The note between them, and the lit edge.
    add(k.bar(.011, .018, .315), EDGE, tr(0, 0, .247), ao=False)
    add(vm.tube([(0, -.034, .092), (0, -.038, .380), (0, -.028, .457), (0, -.003, .519)], .006, 5, [.0055, .0068, .0062, .0030]), EDGE, ao=False)


# ------------------------------------------------------------------ after-images

def image(b, i):
    """A bare outline of Hush in mid-step, for the after-images."""
    s = 1 if i else -1
    lean = tr(0, .80, 0) @ rot(x=17)

    def limb(*p):   # through the points, its bends rounded
        q = [np.array(x, float) for x in p]
        out = [q[0]]
        for a, c, e in zip(q, q[1:], q[2:]):
            out += [c + (a - c) * .3, c * .7 + (a + e) * .15, c + (e - c) * .3]
        out.append(q[-1])
        return vm.tube([tuple(x[:3]) for x in out], 1, 5, [x[3] for x in out])
    parts = [vm.moved(vm.loft([(-.08, .13, .10, 2.4), (.10, .125, .09, 2.4), (.30, .135, .095, 2.4), (.50, .165, .10, 2.4), (.58, .10, .08, 2.2)], 12, cap0=.3, cap1=.3), lean),
             vm.moved(vm.ellipsoid(.140, .150, .148, 9, 6), lean @ tr(0, .72, .02))]
    for e in (-1, 1):
        parts.append(vm.moved(vm.cylinder(.098, .090, .062, 10), lean @ tr(.140 * e, .72, .02) @ rot(z=-90 * e)))
        f = .20 * e * s
        parts.append(limb((.09 * e, .80, 0, .078), (.10 * e, .46, f + .10, .054), (.10 * e, .09, f - .06, .040), (.10 * e, .036, f + .05, .034)))
        parts.append(limb((.20 * e, 1.30, .14, .052), (.27 * e, 1.08, .20, .044), (.32 * e, 1.00, .42, .036), (.32 * e, 1.02, .50, .030)))
        parts.append(vm.moved(k.plate([(.04, -.026), (.40, -.034), (.50, -.004), (.40, .022), (.04, .022)], .014, 0), tr(.32 * e, 1.02, .46) @ rot(x=-12) @ rot(y=-90)))
    b.add(vm.merge(*parts), "var:_ghost_mat", b.bone("_ghosts[%d]" % i), at="_ghosts[%d]" % i, ao=False)


def build(b: vm.Build):
    for i in range(6):
        b.keep_part("_static[%d]" % i)
    hips, torso = b.bone("hips"), b.bone("torso")
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    thighs = [leg_bones(b, n)[0] for n in ("leg_l", "leg_r")]
    body(b, hips, torso)
    arm(b, "arm_l", 0, 1)
    arm(b, "arm_r", 1, -1)
    radio(b, torso)
    scarf(b, torso)
    tails(b, thighs)
    head(b)
    cord(b)
    for i in range(2):
        image(b, i)
