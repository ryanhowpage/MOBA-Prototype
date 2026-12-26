"""Bell Founder (Deep Space): Crucible.

She wears the bell she cast. The great bell is her armor, with arched windows
to the fire inside, a frieze of flames and two cracks still molten; a small one
with a slit is her helmet; one swings from each shoulder (_bell_l, _bell_r) and
five more hang from the ring round her (_chimes). Her right hand holds the
striker (_striker), her left still pours. A lit band round the great bell shows her team.
"""

import math

import vm
from skinkit import Skin, turned
from skins import _fire_rock as f
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import crucible, o6kit as k

PATINA, BRONZE, BRIGHT = "7A4A20", "DDA04A", "FFE09A"
BRASS = "F0C878"
FIRE = "var:_grill_mat"
LAVA = "var:_ladle_mat"
DEEP = .88  # the bell is a little flatter front to back

# (height, radius) of the great bell, from the lip up.
BELL = [(-.175, .560), (-.150, .578), (-.110, .556), (-.040, .492), (.060, .438), (.180, .408), (.320, .388), (.450, .372), (.560, .348), (.640, .306), (.700, .236), (.735, .165)]


def bell_at(deg, y, lift=0.0):
    rows = sorted(BELL)
    y = min(max(y, rows[0][0]), rows[-1][0])
    for (a, ra), (c, rc) in zip(rows, rows[1:]):
        if y <= c:
            r, slope = lerp(ra, rc, (y - a) / (c - a)), (rc - ra) / (c - a)
            break
    q = math.radians(deg)
    n = Vector((math.sin(q), -slope, math.cos(q) / DEEP)).normalized()
    return Vector((math.sin(q) * r, y, math.cos(q) * r * DEEP)) + n * lift, n


def cast(y0, y1, seed=0.0):
    """Bronze: dark where hands never reach, bright on what sticks out."""
    dark, mid, hi = f.rgb(PATINA), f.rgb(BRONZE), f.rgb(BRIGHT)

    def paint(co):
        t = smoothstep(y0, y1, co[1]) * .55 + .45 * f.noise(co, 8.0, seed)
        c = f.blend(dark, mid, .35 + t)
        return f.blend(c, hi, max(0, t - .72) * 1.6)
    return paint


def small_bell(pen, r, h, m, seed=0.0, segs=16, loop=True, lit=True, team=False):
    """A bell hanging from the origin of `m`, its mouth `h` below."""
    p = [(.10, 0), (.34, -.02), (.52, -.12), (.60, -.32), (.68, -.60), (.82, -.84), (1.0, -.97), (.98, -1.0), (.86, -.96), (.66, -.72), (.50, -.30), (.0, -.10)]
    if segs < 16:
        p = [p[i] for i in (0, 1, 2, 4, 5, 7, 9, 11)]
    f.metal(pen, turned([(x * r, y * h) for x, y in p], segs), cast(-h, 0, seed), m)
    for y, w in ((-.36, .635), (-.80, .815)):
        f.metal(pen, vm.torus(w * r, r * .035, segs, 4), BRASS, m @ tr(0, y * h, 0), ink=False)
    if loop:
        f.metal(pen, vm.torus(r * .17, r * .055, 8, 5), BRASS, m @ tr(0, r * .14, 0) @ rot(x=90))
    if lit:
        pen.add(vm.ellipsoid(r * .20, r * .24, r * .20, 8, 6), LAVA, local=m @ tr(0, -h * .98, 0))
    if team:
        pen.add(vm.torus(r * .955, r * .045, segs + 4, 6), "team", local=m @ tr(0, -h * .885, 0))


def great_bell(s):
    pen = s.on("torso")
    out = [(r, y) for y, r in BELL]
    inner = [(.10, .700), (.33, .440), (.38, .080), (.545, -.172)]
    squash = vm.scl(1, 1, DEEP)
    f.metal(pen, turned(out + inner + [out[0]], 30), cast(-.18, .75), squash)
    for y, w in ((-.118, .013), (-.052, .010), (.205, .010), (.232, .010), (.500, .011), (.655, .012)):
        pts = [bell_at(d, y, .003)[0] for d in range(0, 360, 15)]
        f.metal(pen, k.sweep(pts, (0, 1, 0), [(w * math.cos(q), w * math.sin(q)) for q in (0, 1.57, 3.14, 4.71)], close=True), BRASS, ink=False)
    # Her team, all the way round between two dark gutters.
    for y, w, c, lift in ((.052, .034, "2A1B10", .002), (.052, .019, "team", .010)):
        pts = [bell_at(d, y, lift)[0] for d in range(0, 360, 8)]
        pen.add(k.sweep(pts, (0, 1, 0), [(-w, -.008), (w, -.008), (w, .006), (-w, .006)], close=True), c, flat=True)
    # Arched windows to the fire.
    for i in range(8):
        d = 22.5 + 45 * i
        arch = [(-.036, -.075), (.036, -.075), (.036, .025), (.026, .055), (0, .080), (-.026, .055), (-.036, .025)]
        p, n = bell_at(d, .365)
        m = k.place(p, n)
        pen.add(vm.slab(arch, .012, .002, 1), FIRE, local=m @ tr(0, 0, .000))
        rim = [Vector((x * 1.16, y * 1.10, .008)) for x, y in arch]
        f.metal(pen, k.sweep(rim, (0, 0, 1), [(.008, .008), (-.010, .008), (-.010, -.008), (.008, -.008)], close=True), BRASS, m, flat=True)
        f.metal(pen, k.bar(.008, .150, .014), PATINA, m @ tr(0, 0, .006), ink=False)
    # A frieze of flames above the lip.
    for i in range(16):
        p, n = bell_at(22.5 * i, -.004, .004)
        lick = [(-.026, -.030), (.026, -.030), (.030, -.004), (.014, .012), (.012, .040), (-.006, .018), (-.016, .026), (-.028, .000)]
        f.metal(pen, vm.slab([(x, y * .85) for x, y in lick], .012, 0, 1), BRASS, k.place(p, n), flat=True, ink=False)
    # The sun over her heart, between the bands.
    p, n = bell_at(0, .585, .006)
    star = [((.074 if i % 2 == 0 else .034) * math.sin(i * math.pi / 8), (.074 if i % 2 == 0 else .034) * math.cos(i * math.pi / 8)) for i in range(16)]
    f.metal(pen, vm.slab(list(reversed(star)), .020, .004, 1), BRASS, k.place(p, n), flat=True)
    pen.add(vm.ellipsoid(.024, .024, .012, 10, 5), FIRE, local=k.place(p, n) @ tr(0, 0, .010))
    # Where she cracked in the last pour, and never cooled.
    for rows, r in ((((34, -.172), (38, -.09), (30, -.01), (40, .09), (32, .17), (37, .26)), .021), (((30, -.01), (20, .04), (22, .10)), .014), (((40, .09), (52, .14), (50, .20)), .014),
                    (((-128, -.172), (-122, -.08), (-131, .0), (-120, .11), (-128, .20), (-122, .30)), .021), (((-131, .0), (-142, .06), (-140, .13)), .014), (((164, .48), (170, .56), (160, .62)), .018)):
        pen.add(f.crack([bell_at(d, y, .004)[0] for d, y in rows], r, .35), LAVA)


def helmet(s):
    pen = s.on("head")
    prof = [(-.070, .232), (-.050, .240), (-.020, .222), (.040, .190), (.120, .176), (.190, .158), (.245, .122), (.280, .070), (.292, .0)]
    f.metal(pen, turned([(r, y) for y, r in prof] + [(.10, .20), (.165, .06), (.215, -.066), (.232, -.070)], 24), cast(-.07, .29, 3))
    skull = k.Skin([(y, max(r, .001), max(r, .001)) for y, r in prof], 2.0)
    # The slit she sees through, sealed behind glass.
    for y0, y1, lift, c in ((.128, .046, .004, "20140C"), (.110, .064, .010, "core")):
        out, back = skull.sheet(-56, 56, [y0, lerp(y0, y1, .5), y1], lift, .006, 13)
        pen.add(vm.merge(out, back), c)
    for y in (.132, .042):
        pts = [skull.around(d, y, .010)[0] for d in range(-62, 63, 6)]
        f.metal(pen, vm.tube(pts, .010, 6), BRASS)
    f.metal(pen, k.sweep([skull.around(0, y, .018)[0] for y in (.142, .10, .04, -.03)], (1, 0, 0), k.chamfered(.022, .018, .004)), BRASS, flat=True)
    for x in (-1, 1):
        for i in range(2):
            p, n = skull.around(x * (24 + 13 * i), .008, .004)
            pen.add(k.bar(.014, .040 - .005 * i, .010), FIRE, local=k.place(p, n))
    for y, w in ((-.045, .012), (.200, .009)):
        f.metal(pen, vm.torus(skull.section(y)[0] + .002, w, 22, 5), BRASS, tr(0, y, 0), ink=False)
    # The crown it hangs by.
    f.metal(pen, vm.torus(.040, .015, 14, 7), BRASS, tr(0, .322, 0) @ rot(x=90))
    for a in (0, 90, 180, 270):
        f.metal(pen, vm.tube([(.0, .345, 0), (.050, .335, 0), (.066, .300, 0), (.060, .262, 0)], .011, 6), BRASS, rot(y=a + 45))
    # A chain-mail curtain closes the gap to the great bell.
    pen.add(vm.lathe([(.150, -.150), (.190, -.052)], 20), "3A2A1C")


def striker(s):
    pen = s.on("_striker")
    lean = tr(0, 0, 0)
    pen.add(k.fist(1, .030), "4A3024", local=rot(x=-90) @ vm.scl(1.45, 1.45, 1.35))
    shaft = lean
    pen.add(vm.cylinder(.030, .027, .86, 8, .006), f.mottled("4A2C18", "8A5A32", 20), local=shaft @ tr(0, -.24, 0))
    for y in (-.20, -.13, .10, .17):
        pen.add(vm.torus(.031, .009, 10, 5), "2E1D12", local=shaft @ tr(0, y, 0))
    f.metal(pen, vm.lathe([(.020, -.30), (.050, -.275), (.050, -.245), (.030, -.225)], 10), BRASS, shaft)
    f.metal(pen, vm.lathe([(.036, .50), (.060, .515), (.052, .560), (.085, .600)], 14), BRASS, shaft)
    ball = [(.0, .585), (.085, .600), (.140, .650), (.162, .725), (.150, .800), (.105, .860), (.045, .892), (.0, .900)]
    f.metal(pen, vm.lathe(ball[1:-1], 18), cast(.58, .90, 5), shaft)
    f.metal(pen, vm.torus(.162, .017, 22, 6), BRASS, shaft @ tr(0, .725, 0))
    for i in range(3):
        q = i * 2.1 + .4
        pts = []
        for y, a in ((.640, 0), (.690, .25), (.740, .05), (.800, .3), (.850, .1)):
            r = lerp(.140, .166, 1 - abs(y - .73) / .11) if abs(y - .73) < .11 else (.132 if y < .7 else .118)
            pts.append((math.cos(q + a) * r, y, math.sin(q + a) * r))
        pen.add(f.crack(pts, .011), LAVA, local=shaft)


def build(b):
    s = Skin(b, __file__)
    s.design["hide"] = ["_tongs"]
    s.body(drop=["helm", "furnace", "heat_sink", "pauldron"] + list(range(2, 9)) + [45, 46, 47, 48, 49, 50] + list(range(134, 142)) + list(range(160, 180)))
    great_bell(s)
    helmet(s)
    striker(s)
    for name, q in (("_bell_l", 1), ("_bell_r", -1)):
        small_bell(s.on(name), .212, .290, tr(0, 0, 0), q, 20, team=True)
        # The bracket on her shoulder it hangs from.
        f.metal(s.on("arm_l" if q > 0 else "arm_r"), vm.tube([(-.06 * q, .10, -.05), (-.02 * q, .24, -.03), (.02 * q, .292, 0)], .020, 7), PATINA)
    ring = s.on("_ring")
    for i in range(5):
        c = i * 72.0
        pts, secs = [], []
        for j in range(12):
            a = math.radians(c + lerp(5, 67, j / 11))
            w = .017 + .006 * math.sin(j * math.pi / 11)
            pts.append((math.cos(a) * .90, 0, math.sin(a) * .90))
            secs.append([(-w, 0), (0, .8 * w), (w, 0), (0, -.8 * w)])
        f.metal(ring, k.sweep(pts, (0, 1, 0), secs), BRASS, flat=True)
        ring.add(vm.ellipsoid(.030, .030, .030, 6, 4), LAVA, local=rot(y=-c) @ tr(.90, 0, 0))
        small_bell(s.on("_chimes[%d]" % i), .088 + .010 * ((i * 2) % 5), .150 + .012 * ((i * 2) % 5), tr(0, -.034, 0), i, 12)
