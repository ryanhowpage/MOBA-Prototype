"""Vigil, Fighter (Halcyon): the breach guard who sealed a hull breach with her
own arm.

Made by Opus 5.6 (Dec 2026): a broad woman in a sealed hull suit whose plate is
built like a pressure door. Two blast leaves with a stepped seam close over her
face and again over her chest, and the light behind the visor has already
turned violet on the side of the glass arm. Her right arm is violet crystal
from the shoulder down, a gauntlet of long shards that ends in a fist of cut
stones; it has burst the medics' clamp and half the pauldron, and its cracks
run past the inch marks they painted across her collar. The left arm is
strapped into a short shield cut from the hull she held, one corner grown over
with the same glass.
"""

import math

import bmesh
import numpy as np

import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

HULL, IVORY = "hull+ink", "paint2+ink"      # deep teal, ivory
SUIT = "rgb:3A444B+ink"
DARK = "rgb:1C2226+ink"
BLACK = "rgb:12161A"
STEEL = "rgb:8E989C+metal+ink"
BRASS = "rgb:C79A4A+metal"
CLOTH = "rgb:D9D2C0+ink"
STRAP = "rgb:5B4636+ink"
GLASS = "rgb:FFFFFF+ink"
GLOW, CRACK = "var:_crystal_mat", "var:_crack_mat"

DEEP, MID, PALE = "4A2A8C", "8A5CE0", "DCC8FF"

BODY = k.Skin([(.76, .175, .135), (.71, .262, .165), (.62, .308, .188), (.48, .312, .196), (.34, .272, .182), (.22, .236, .166),
               (.06, .250, .176), (-.06, .232, .166)], 3.0)
SKULL = k.Skin([(.168, .080, .092), (.150, .122, .134), (.105, .146, .160), (.02, .154, .170), (-.08, .150, .167), (-.150, .128, .146)], 3.1)
HEAD_AT = tr(0, .078, .010)


class Painted:
    """Build, with every plain `rgb:` paint moved into the vertex colors, so
    all of them share a few surfaces."""

    def __init__(self, b):
        self.b = b
        self.bone, self.leg, self.arm = b.bone, b.leg, b.arm

    def add(self, bm, role, *args, **kw):
        if role.startswith("rgb:") and "color" not in kw:
            c = tuple(k.srgb(role[4:10]))
            role = "rgb:FFFFFF" + role[10:]
            kw["color"] = lambda co: c
        return self.b.add(bm, role, *args, **kw)


# ------------------------------------------------------------------ shapes

def panel(skin, angs, top, bottom, lift, thick, rows=4, push=None, level=()):
    """A plate over a Skin between two edges, each a height or fn(angle).
    `level` gives the heights of the rows between, so a stepped edge does not
    crease the whole plate."""
    f = lambda v: v if callable(v) else (lambda a: v)
    top, bottom = f(top), f(bottom)
    grid = []
    for a in angs:
        col = []
        for y in [top(a), *level, bottom(a)] if level else [lerp(top(a), bottom(a), j / (rows - 1)) for j in range(rows)]:
            col.append(skin.around(a, y, lift)[0] + (push(a, y) if push else Vector()))
        grid.append(col)
    return k.shell(grid, thick)[0]


def spread(a0, a1, step, cuts=()):
    """Angles from a0 to a1, with a pair close together at every cut."""
    n = max(1, round((a1 - a0) / step))
    out = {round(lerp(a0, a1, i / n), 2) for i in range(n + 1)}
    for c, w in cuts:
        out = {x for x in out if abs(x - c) > w * 1.5 or x in (a0, a1)} | {c - w, c + w}
    return sorted(out)


def stone(r, seed, n=15, w=.10):
    """A cut lump of glass, radii r = (x, y, z), with bevelled edges."""
    rng = np.random.default_rng(seed)
    i = np.arange(n) + .5
    phi, th = np.arccos(1 - 2 * i / n), math.pi * (1 + 5 ** .5) * i
    d = np.stack([np.cos(th) * np.sin(phi), np.cos(phi), np.sin(th) * np.sin(phi)], -1) + rng.normal(0, .13, (n, 3))
    d = np.sign(d) * np.abs(d) ** .62      # toward a block
    d /= np.abs(d).max(1).mean()
    return k.shard((d * np.array(r)).tolist(), min(r) * w)


def glass(z0, z1, axis=2, low=DEEP, mid=MID, high=PALE):
    """Glass paint: dark at the root, pale at the tip."""
    a, m, c = k.srgb(low), k.srgb(mid), k.srgb(high)

    def fn(co):
        t = smoothstep(z0, z1, co[axis])
        return tuple(a + (m - a) * t * 2 if t < .5 else m + (c - m) * (t * 2 - 1))
    return fn


def aim(p, d):
    """A transform that sends +Z along d from point p."""
    return k.place(p, d) if abs(Vector(d).normalized().y) < .98 else tr(*p) @ rot(x=-90 if d[1] > 0 else 90)


def shards(b, bone, at, items, base=None, lit=()):
    """Long crystals: (root, direction, length, radius[, sides]). The ones
    numbered in `lit` are light all through, and flare with her fist."""
    for i, it in enumerate(items):
        p, d, ln, r = it[:4]
        if i in lit:
            b.add(k.crystal(ln, r, 5, 0, 0), GLOW, bone, at=at, local=(base or tr()) @ aim(p, d) @ rot(z=37 * i), ao=False, flat=True)
            continue
        bm = k.crystal(ln, r, it[4] if len(it) > 4 else 5, 0, .09)
        b.add(bm, GLASS, bone, at=at, local=(base or tr()) @ aim(p, d) @ rot(z=37 * i), color=glass(-.05 * ln, ln), ao=False, flat=True)


def crack(skin, path, lift, r=.008):
    """A crack along (angle, height) points on a Skin, thin at its end."""
    pts = [skin.around(a, y, lift)[0] for a, y in path]
    n = len(pts) - 1
    return vm.tube(pts, r, 4, [r * lerp(1.0, .30, i / n) * (1.25 if i % 2 else .85) for i in range(n + 1)])


def bolt(b, bone, at, local, r=.013, role=BRASS):
    b.add(vm.cylinder(r, r * .72, r * .8, 6), role, bone, at=at, local=local @ rot(x=90))


# ------------------------------------------------------------------ helmet

def seam(a):
    """The height of the visor slot: it steps down round the nose."""
    return lerp(-.036, .026, smoothstep(9, 13, abs(a)))


def helm(b):
    h = b.bone("head")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="head", local=HEAD_AT @ (local or tr()), **kw)
    add(SKULL.mesh(24, cap0=.12, cap1=0), HULL)
    cuts = ((-11, 2), (11, 2))
    face = spread(-74, 74, 12.4, cuts)
    # The dark slot, and the light in it: hers on the left, the glass's on the right.
    add(panel(SKULL, face, lambda a: seam(a) + .034, lambda a: seam(a) - .034, .003, .004, 2), BLACK, ao=False)
    left, right = [a for a in face if a > 12], [a for a in face if a < -12]
    for angs, role in ((left[:-1], "core"), (right[1:], GLOW)):
        add(panel(SKULL, angs, lambda a: seam(a) + .0105, lambda a: seam(a) - .0105, .0065, .003, 2), role, ao=False)
    # The upper blast leaf, with its tooth over the nose.
    wide = spread(-98, 98, 12.25, cuts)
    brow = lambda a, y: Vector((0, 0, .018 * smoothstep(.10, .04, y) * math.cos(math.radians(a)) ** 2))
    add(panel(SKULL, wide, lambda a: .132 - .02 * abs(a / 98) ** 3, lambda a: seam(a) + .023, .017, .017, 5, brow, (.108, .080, .058)), IVORY)
    # The lower leaf: a jaw like a ram, with breather slots.
    jaw = lambda a, y: Vector((0, 0, .030 * math.cos(math.radians(a)) ** 4 * smoothstep(-.02, -.09, y)))
    add(panel(SKULL, wide, lambda a: seam(a) - .023, lambda a: -.158 + .022 * abs(a / 98) ** 2, .017, .017, 5, jaw, (-.068, -.090, -.118)), HULL)
    for s in (-1, 1):
        for i in range(3):
            a = s * (21 + 11 * i)
            p, n = SKULL.around(a, -.088, .020)
            add(k.bar(.010, .054 - .007 * i, .010), BLACK, k.place(p + jaw(a, -.088), n), ao=False)
        # Hinges: the leaves turn on these.
        hinge = tr(.166 * s, .010, -.026) @ rot(z=-90 * s)
        add(vm.cylinder(.050, .046, .026, 14, .006), STEEL, hinge)
        add(vm.cylinder(.024, .020, .016, 6, .003), BRASS, hinge @ tr(0, .022, 0))
    # A low spine over the crown.
    ridge = [(0, .142, .150), (0, .172, .100), (0, .186, .030), (0, .180, -.060), (0, .140, -.135), (0, .070, -.172)]
    add(k.sweep(ridge, (1, 0, 0), k.chamfered(.046, .030, .009)), IVORY, flat=True)
    p, n = SKULL.around(180, -.06, .008)
    add(k.block(.130, .070, .024, .007), DARK, k.place(p, n), flat=True)
    # Glass breaking out at her right temple.
    shards(b, h, "head", [((-.128, .085, -.045), (-.75, .75, -.55), .135, .026), ((-.140, .050, -.075), (-.85, .25, -.75), .105, .022),
                          ((-.105, .125, -.030), (-.40, 1, -.35), .085, .019), ((-.138, .100, .000), (-.8, .8, .1), .060, .015)], HEAD_AT)
    for path in ([(-96, .06), (-84, .078), (-73, .062), (-61, .082), (-50, .066), (-40, .074)], [(-73, .062), (-66, .100), (-54, .108)],
                 [(-97, -.03), (-86, -.055), (-76, -.040), (-66, -.075), (-58, -.066)]):
        add(crack(SKULL, path, .021), CRACK, ao=False)


# ------------------------------------------------------------------ body

def body(b, hips, torso, legs):
    waist = vm.split(torso, hips, .12, .20)
    # Undersuit with bellows at the waist.
    rings = [(r[0], r[1], r[2], 3.0) for r in BODY.rings if r[0] > .30]
    for i in range(9):
        y = .30 - i * .022
        rx, rz = BODY.section(y)
        rings.append((y, rx + (.006 if i % 2 else -.006), rz + (.006 if i % 2 else -.006), 2.8))
    b.add(vm.loft(rings, 24, cap0=.2, cap1=None), SUIT, waist, at="torso")
    b.add(vm.loft([(.13, .240, .170, 2.8), (.02, .246, .176, 2.8), (-.07, .225, .164, 2.8), (-.13, .175, .14, 2.6)], 22, cap0=None, cap1=.4), SUIT, hips, at="hips")

    # Chest: the ivory yoke, a groove for the team light, two leaves below it.
    b.add(panel(BODY, spread(-84, 84, 14), .705, .600, .024, .020, 4), IVORY, torso, at="torso")
    b.add(vm.band(.553, .592, .324, .208, 3.0, .020, 32), "team", torso, at="torso", ao=False)
    for y in (.546, .599):
        b.add(vm.band(y - .007, y + .007, .331, .215, 3.0, .024, 32), "rgb:1C2226", torso, at="torso")
    door = lambda y: 9 if y > .445 else -9          # the stepped seam
    ys = [.540, .492, .448, .442, .380, .315]
    for s in (-1, 1):
        grid = []
        for i in range(9):
            col = []
            for y in ys:
                a = lerp(door(y) + 1.6 * s, 86 * s, i / 8)
                low = .030 * smoothstep(.42, .315, y) * (1 - abs(a) / 86)
                col.append(BODY.around(a, y - low, .024)[0])
            grid.append(col)
        b.add(k.shell(grid, .020)[0], HULL, torso, at="torso")
    b.add(panel(BODY, spread(-26, 26, 13), .545, .28, .008, .006, 4), BLACK, torso, at="torso")
    for a, y in ((30, .505), (30, .360), (-30, .360), (66, .505), (66, .370), (-66, .370)):
        p, n = BODY.around(a, y, .025)
        bolt(b, torso, "torso", k.place(p, n))
    # A dog lever locks the two leaves.
    p, n = BODY.around(0, .444, .026)
    lock = k.place(p, n)
    b.add(vm.cylinder(.040, .036, .022, 14, .005), STEEL, torso, at="torso", local=lock @ rot(x=90))
    b.add(k.block(.150, .026, .020, .006), IVORY, torso, at="torso", local=lock @ tr(0, 0, .026) @ rot(z=-38), flat=True)
    b.add(vm.cylinder(.017, .014, .014, 6, .003), BRASS, torso, at="torso", local=lock @ tr(0, 0, .034) @ rot(x=90))

    # The medics' inch marks across the yoke; the cracks are past the seventh.
    for i in range(12):
        p, n = BODY.around(lerp(-66, 40, i / 11), .621 + (.006 if i % 3 == 0 else 0), .0255)
        b.add(k.bar(.007, .036 if i % 3 == 0 else .022, .004), "rgb:1C2226", torso, at="torso", local=k.place(p, n), ao=False)
    for path in ([(-80, .690), (-68, .665), (-59, .682), (-47, .655), (-36, .672), (-24, .650), (-13, .663), (-4, .652)], [(-59, .682), (-52, .700), (-42, .702)],
                 [(-47, .655), (-42, .632), (-33, .628)], [(-84, .52), (-73, .498), (-66, .515), (-54, .478), (-47, .490), (-36, .452)],
                 [(-66, .515), (-62, .470), (-52, .430), (-54, .395), (-46, .360)]):
        b.add(crack(BODY, path, .027), CRACK, torso, at="torso", ao=False)
    shards(b, torso, "torso", [((-.262, .668, .110), (-.55, .55, .7), .095, .021), ((-.232, .690, .125), (-.3, .8, .6), .070, .016),
                               ((-.292, .625, .120), (-.7, .1, .7), .075, .018), ((-.285, .52, .150), (-.6, -.1, .8), .055, .014),
                               ((-.235, .705, -.110), (-.45, .8, -.6), .090, .020), ((-.285, .655, -.130), (-.8, .3, -.6), .080, .018)])

    # Gorget: a collar the helmet turns in, ivory lipped.
    ring = [2 * math.pi * i / 24 for i in range(24)]
    b.add(k.sweep([(math.sin(a) * .204, .724 - .026 * math.cos(a), math.cos(a) * .200 + .012) for a in ring], (0, 1, 0),
                  [(-.022, -.026), (.040, -.014), (.050, .000), (.040, .014), (-.022, .014)], close=True), "rgb:1C2226", torso, at="torso")
    b.add(k.sweep([(math.sin(a) * .210, .768 - .038 * math.cos(a), math.cos(a) * .208 + .016) for a in ring], (0, 1, 0),
                  k.chamfered(.020, .024, .006), close=True), IVORY, torso, at="torso")
    pts = [(-.175, .715, .140), (-.158, .740, .163), (-.142, .722, .180), (-.120, .742, .193), (-.100, .728, .203)]
    b.add(vm.tube(pts, .007, 4, [.008, .009, .006, .007, .003]), CRACK, torso, at="torso", ao=False)
    pack(b, torso)

    # Belt, buckle, sealant charges on the left.
    b.add(vm.band(.128, .186, .272, .198, 2.9, .030, 28), STRAP, waist, at="torso")
    b.add(k.plate([(-.060, -.034), (-.038, -.050), (.038, -.050), (.060, -.034), (.060, .034), (.038, .050), (-.038, .050), (-.060, .034)], .030, .007),
          IVORY, waist, at="torso", local=tr(0, .156, .204), flat=True)
    b.add(vm.cylinder(.024, .021, .014, 6, .003), BRASS, waist, at="torso", local=tr(0, .156, .218) @ rot(x=90))
    for a in (42, 62):
        p, n = BODY.around(a, .110, .052)
        c = k.place(p, n)
        b.add(vm.cylinder(.027, .027, .096, 10, .006), IVORY, torso, at="torso", local=c @ tr(0, -.052, 0))
        b.add(vm.cylinder(.029, .029, .020, 10, .004), DARK, torso, at="torso", local=c @ tr(0, -.022, 0))
        b.add(vm.cylinder(.014, .012, .022, 8, .003), BRASS, torso, at="torso", local=c @ tr(0, .044, 0))
    p, n = BODY.around(-52, .095, .040)
    b.add(k.block(.105, .110, .056, .010), STRAP, torso, at="torso", local=k.place(p, n), flat=True)
    b.add(k.block(.112, .042, .064, .008), DARK, torso, at="torso", local=k.place(p + Vector((0, .036, 0)), n), flat=True)
    skirts(b, hips, legs)
    loose(b)


def pack(b, torso):
    """Life support: a square pack with two bottles and the team light."""
    at = tr(0, .500, -.250)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, torso, at="torso", local=at @ (local or tr()), **kw)
    b.add(panel(BODY, spread(96, 264, 14), .700, .600, .020, .016, 3), IVORY, torso, at="torso")
    b.add(panel(BODY, spread(96, 264, 14), .540, .315, .020, .016, 3), HULL, torso, at="torso")
    add(k.block(.300, .330, .105, .016), HULL, flat=True)
    add(k.block(.210, .200, .030, .010), IVORY, tr(0, .035, -.058), flat=True)
    add(k.block(.120, .028, .020, .005), "team", tr(0, .085, -.074), ao=False, flat=True)
    for i in range(4):
        add(k.bar(.130, .012, .010), BLACK, tr(0, .044 - i * .026, -.073), ao=False)
    add(k.block(.318, .036, .120, .008), DARK, tr(0, -.112, -.004), flat=True)
    for s in (-1, 1):
        t = tr(.190 * s, -.165, -.006)
        add(vm.lathe([(.020, 0), (.044, .018), (.050, .040), (.050, .262), (.040, .290), (.018, .302)], 12), IVORY, t)
        for y in (.060, .215):
            add(vm.band(y, y + .026, .055, .055, 2, .010, 12), DARK, t)
        add(vm.cylinder(.015, .015, .034, 8, .003), BRASS, t @ tr(0, .300, 0))
    # The air line comes over her left shoulder to the collar.
    b.add(vm.tube([(.10, .655, -.235), (.125, .715, -.232), (.150, .760, -.190), (.178, .775, -.110), (.186, .765, -.040)], .017, 8), DARK, torso, at="torso")


def skirts(b, hips, legs):
    """Two lames of plate on each hip, half on the thigh."""
    for s, th in ((1, legs[0]), (-1, legs[1])):
        def rule(co, th=th):
            t = .25 + .55 * smoothstep(.10, -.14, co[1])
            return {hips: 1 - t, th: t}
        for j, (top, low, lift, role) in enumerate(((.120, .015, .030, IVORY), (.030, -.105, .044, HULL))):
            angs = sorted(s * a for a in (17, 30, 45, 60, 76, 92, 108, 122))
            flare = lambda a, y, t0=top, l0=low: BODY.around(a, .06, .040 * smoothstep(t0, l0, y))[1] * (.034 * smoothstep(.12, -.12, y))
            b.add(panel(BODY, angs, top, lambda a, l0=low: l0 + .035 * abs((abs(a) - 62) / 50) ** 2, lift, .016, 4, flare), role, rule, at="hips")
        p, n = BODY.around(62 * s, .062, .044)
        bolt(b, rule, "hips", k.place(p, n), .015)


def loose(b):
    # Coat tails: ivory cloth, a teal hem, two watch stripes.
    for s, name in ((1, "_tail_l"), (-1, "_tail_r")):
        bone = b.bone(name)

        def at(u, t, off=0.0):
            w = .118 + .030 * t
            x = u * w + .022 * t * s
            z = -.030 - .080 * t - .012 * math.cos(u * 7 + s) * t + .055 * max(0, u * s) ** 2 - off
            return (x, .03 - (.50 - .10 * max(0, -u * s)) * t, z)
        nu = 10
        grid = [[at(lerp(-1, 1, i / nu), t) for t in (0, .16, .34, .52, .70, .84, .885, 1)] for i in range(nu + 1)]
        out, back = k.shell(grid, .012)
        ivory, teal = k.srgb("DDD6C6"), k.srgb("2F5D67")
        hem = lambda co, s=s: tuple(teal if co[1] < .03 - (.50 - .10 * max(0, -(co[0] - .02 * s) / .14 * s)) * .865 else ivory)
        b.add(vm.merge(out, back), "rgb:FFFFFF+ink", bone, at=name, color=hem)
        for t in (.62, .72):
            pts = [Vector(at(u / 5 * .97, t, .002)) for u in range(-5, 6)]
            b.add(vm.ribbon(pts, [(0, .15, -1)] * 11, .024, .006), "rgb:2F5D67", bone, at=name)
    # The watch lamp.
    n = b.bone("_lamp")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, n, at="_lamp", local=tr(-.030, 0, -.010) @ (local or tr()), **kw)
    add(vm.moved(vm.torus(.026, .007, 12, 5), rot(x=90)), BRASS, tr(0, -.012, 0))
    add(vm.lathe([(.012, -.036), (.040, -.052), (.046, -.066), (.040, -.072)], 10), DARK)
    add(vm.lathe([(.027, -.072), (.031, -.100), (.027, -.138)], 10), "core", ao=False)
    add(vm.lathe([(.040, -.138), (.046, -.146), (.040, -.170), (.020, -.178)], 10), DARK)
    for i in range(4):
        a = math.pi / 2 * i + .4
        add(vm.tube([(.040 * math.cos(a), -.066, .040 * math.sin(a)), (.043 * math.cos(a), -.105, .043 * math.sin(a)), (.040 * math.cos(a), -.146, .040 * math.sin(a))], .0055, 4), BRASS)
    # The medics' tag, wired to her chest.
    n = b.bone("_tag")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, n, at="_tag", local=local or tr(), **kw)
    add(vm.tube([(0, .012, -.012), (.004, -.006, .004), (0, -.026, .006)], .004, 5), BRASS)
    add(k.plate([(-.026, -.100), (.026, -.100), (.026, -.040), (.012, -.024), (-.012, -.024), (-.026, -.040)], .010, .002), IVORY, tr(0, 0, .006), flat=True)
    add(k.bar(.034, .014, .004), CRACK, tr(0, -.050, .012), ao=False)
    for y in (-.068, -.082):
        add(k.bar(.034, .005, .004), BLACK, tr(0, y, .012), ao=False)


# ------------------------------------------------------------------ limbs

THIGH = k.Skin([(.05, .100, .112), (-.10, .108, .118), (-.28, .098, .108), (-.42, .086, .096)], 2.5)
SHIN = k.Skin([(-.52, .086, .094), (-.62, .094, .102), (-.76, .086, .094), (-.88, .080, .092)], 2.7)


def leg(b, name, s):
    thigh, shin = b.leg(name, -.47, -.88)
    knee = vm.split(thigh, shin, -.47, .13)
    b.add(vm.loft([(.05, .098, .108, 2.5), (-.10, .104, .114, 2.5), (-.28, .094, .104, 2.5), (-.40, .082, .090, 2.4), (-.47, .078, .086, 2.4), (-.54, .080, .088, 2.4),
                   (-.70, .082, .088, 2.4)], 16, cap0=.4, cap1=None), SUIT, knee, at=name)
    # Thigh plate, strapped.
    c = 28 * s
    b.add(panel(THIGH, spread(c - 82, c + 82, 16.4), -.115, lambda a: -.365 + .040 * abs((a - c) / 82) ** 2, .018, .016, 4), HULL, thigh, at=name)
    b.add(vm.band(-.300, -.262, .108, .118, 2.5, .016, 16), STRAP, thigh, at=name)
    # Knee: a wedge like a door stop.
    cop = k.slate([(-.052, -.090), (.052, -.090), (.078, -.020), (.062, .070), (-.062, .070), (-.078, -.020)], .056, -.022, (0, -.012, .070), .62)
    b.add(k.shard(cop, .006), IVORY, shin, at=name, local=tr(0, -.468, .082) @ rot(x=4), flat=True)
    b.add(vm.band(-.500, -.440, .094, .098, 2.5, .016, 16), DARK, shin, at=name)
    # Greave: ivory in front, teal calf, a dark hinge line between.
    b.add(panel(SHIN, spread(-92, 92, 18.4), lambda a: -.565 - .025 * abs(a / 92) ** 2, -.870, .020, .018, 5,
                lambda a, y: Vector((0, 0, .014 * math.cos(math.radians(a)) ** 8))), IVORY, shin, at=name)
    b.add(panel(SHIN, spread(102, 258, 19.5), -.585, -.860, .018, .016, 4), HULL, shin, at=name)
    for y in (-.635, -.800):
        p, n = SHIN.around(66 * s, y, .021)
        bolt(b, shin, name, k.place(p, n))
    p, n = SHIN.around(0, -.715, .034)
    b.add(k.block(.030, .120, .012, .004), DARK, shin, at=name, local=k.place(p, n), flat=True)
    # Boots with magnet soles.
    k.boot(b, name, shin, -.98, HULL, "rgb:171B1E+ink", w=1.18, length=1.12, top=.17, shaft=1.12)
    b.add(vm.sphere_patch(.094, -90, 90, 4, 78, 10, 4, ry=.066, rz=.106, center=(0, -.955, .100)), IVORY, shin, at=name)
    b.add(vm.band(-.880, -.846, .092, .108, 2.6, .016, 16, cz=.004), DARK, shin, at=name)
    b.add(k.block(.150, .040, .044, .008), STEEL, shin, at=name, local=tr(0, -.950, -.106), flat=True)


def pauldron(b, torso):
    """Her left shoulder: a stepped block, its lower edge lit."""
    up = b.bone("arm_l", "upper")
    rule = vm.blend((vm.rigid(up), .8), (vm.rigid(torso), .2))
    at = tr(.030, .010, 0) @ rot(z=-10)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, rule, at="arm_l", local=at @ (local or tr()), **kw)
    add(vm.loft([(-.075, .134, .160, 3.4), (.010, .140, .166, 3.4), (.060, .124, .150, 3.4), (.082, .100, .124, 3.2)], 24, cap0=None, cap1=.10), IVORY)
    add(vm.loft([(.074, .088, .112, 3.4), (.100, .080, .104, 3.4), (.110, .068, .092, 3.4)], 20, cap0=None, cap1=0), HULL)
    add(vm.band(-.100, -.070, .137, .163, 3.4, .024, 24), "team", ao=False)
    add(vm.band(-.150, -.102, .130, .156, 3.2, .026, 24), HULL)
    for z in (-.098, .098):
        bolt(b, rule, "arm_l", at @ tr(.140, -.018, z) @ rot(y=90), .015)
    # Three watch bars.
    for i in range(3):
        add(k.bar(.010, .060, .018), "rgb:2F5D67", tr(.139, -.018, (i - 1) * .036))


def left_arm(b, torso):
    up, fore = b.arm("arm_l", -.31)
    elbow = vm.split(up, fore, -.31, .13)
    b.add(vm.loft([(.02, .078, .082, 2.3), (-.12, .078, .080, 2.3), (-.24, .070, .074, 2.3), (-.31, .066, .070, 2.3), (-.40, .068, .070, 2.3), (-.56, .054, .056, 2.3)], 14, cap0=.3, cap1=None),
          SUIT, elbow, at="arm_l")
    b.add(k.shard(k.slate([(-.044, -.054), (.044, -.054), (.056, .010), (.034, .058), (-.034, .058), (-.056, .010)], .036, -.020, (0, 0, .046), .6), .005), IVORY, fore,
          at="arm_l", local=tr(0, -.318, -.062) @ rot(y=180), flat=True)
    b.add(vm.loft([(-.365, .072, .076, 2.8), (-.385, .080, .084, 2.8), (-.500, .070, .074, 2.8), (-.520, .064, .066, 2.8)], 16, cap0=0, cap1=0), HULL, fore, at="arm_l")
    b.add(vm.band(-.570, -.528, .064, .066, 2.4, .014, 14), DARK, fore, at="arm_l")
    pauldron(b, torso)
    # The fist on the shield's handle.
    f = b.bone("_fist_l")
    b.add(k.fist(-1, .021), "rgb:59666C+ink", f, at="_fist_l")
    b.add(k.block(.018, .050, .092, .006), HULL, f, at="_fist_l", local=tr(.056, .022, 0), flat=True)
    b.add(vm.loft([(.105, .050, .052, 2.4), (.030, .036, .046, 2.4)], 12, cap0=0, cap1=0), "rgb:59666C+ink", f, at="_fist_l")


def shield(b):
    """A short shield cut from the hull. Built facing +Z, then turned out."""
    n = b.bone("_shield")
    face = rot(y=68)              # faces out, and a little ahead
    at = face @ tr(-.030, .030, .112)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, n, at="_shield", local=at @ (local or tr()), **kw)
    bow = lambda co: Vector((co.x, co.y, co.z - .85 * co.x ** 2))
    w, h, c = .225, .315, .070

    def cut(d=0.0):
        """The shield's outline, set in by d on every side."""
        x, y, e, g = w - d, h - d, c - .586 * d, c * 1.5 - .586 * d
        return [(-x, -y + e), (-x + e, -y), (x - e, -y), (x, -y + e), (x, y - g), (x - g, y), (-x + e, y), (-x, y - e)]

    def slab(o, z0, z1, bev, cols=9, rows=9):
        """A plate cut to a convex outline, fine enough to bow."""
        bm = bmesh.new()
        top = [bm.verts.new((x, y, z1)) for x, y in o]
        bot = [bm.verts.new((x, y, z0)) for x, y in o]
        bm.faces.new(top)
        bm.faces.new(list(reversed(bot)))
        for i in range(len(o)):
            j = (i + 1) % len(o)
            bm.faces.new((top[j], top[i], bot[i], bot[j]))
        k.bevel(bm, bev)
        for i in range(1, cols):
            x = lerp(-w, w, i / cols)
            bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(x, 0, 0), plane_no=(1, 0, 0))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return vm.deform(bm, bow)
    add(slab(cut(), -.018, .016, .007), STEEL, flat=True)
    add(slab(cut(.026), .010, .030, .006), IVORY, flat=True)
    add(slab(cut(.062), .024, .038, .005), HULL, flat=True)
    # The light brace: an upright and a bar, crossing under the lock.
    add(vm.deform(k.block(.034, .400, .014, .004), bow), "team", tr(0, 0, .042), ao=False, flat=True)
    for x in (-.106, -.058, .058, .106):
        p = bow(Vector((x, .075, .042)))
        add(k.block(.050, .034, .014, .004), "team", tr(*p) @ rot(y=math.degrees(math.atan(1.7 * x))), ao=False, flat=True)
    add(vm.cylinder(.058, .052, .026, 8, .006), STEEL, tr(0, .075, .036) @ rot(x=90) @ rot(y=22.5), flat=True)
    add(vm.cylinder(.030, .024, .018, 6, .004), BRASS, tr(0, .075, .058) @ rot(x=90))
    for x, y in ((-.196, .20), (-.196, -.20), (.196, -.20), (-.196, 0), (.196, 0), (-.09, .294), (.05, .294), (-.09, -.294), (.09, -.294)):
        p = bow(Vector((x, y, .030)))
        add(vm.cylinder(.012, .009, .010, 6), BRASS, tr(*p) @ rot(y=math.degrees(math.atan(1.7 * x))) @ rot(x=90))
    # Its back is still the inside of a hull: ribs, a pad, an ivory edge.
    for x in (-.135, .135):
        p = bow(Vector((x, 0, -.026)))
        add(k.block(.030, .500, .024, .005), DARK, tr(*p), flat=True)
    for y in (-.205, .215):
        add(vm.deform(k.sweep([(lerp(-.19, .19, i / 6), y, -.024) for i in range(7)], (0, 1, 0), k.chamfered(.030, .020, .005)), bow), IVORY, flat=True)
    add(vm.deform(k.block(.200, .300, .016, .005), bow), STRAP, tr(0, .010, -.026), flat=True)
    # Claw marks from the first night.
    for i in range(3):
        o = i * .026
        pts = [bow(Vector((x, y, .040))) for x, y in ((-.128 + o, -.075), (-.110 + o, -.120), (-.098 + o, -.170), (-.075 + o, -.205))]
        add(vm.tube(pts, .005, 4, [.002, .006, .005, .002]), "rgb:C9D2D4", ao=False)
    # Glass over the cut corner.
    P = lambda x, y, z: bow(Vector((x, y, z)))
    shards(b, n, "_shield", [(P(.165, .235, .0), (.75, 1, .35), .130, .030), (P(.195, .185, .0), (1, .45, .25), .105, .025), (P(.120, .275, .0), (.2, 1, .25), .100, .023),
                             (P(.150, .215, .026), (.35, .5, 1), .070, .024), (P(.190, .235, -.01), (1, .9, -.35), .085, .022)], at)
    add(vm.tube([P(.150, .200, .038), P(.120, .165, .041), P(.128, .130, .041), P(.095, .105, .041)], .006, 4, [.008, .007, .005, .002]), CRACK, ao=False)
    # Behind it: the handle through her fist, its brackets, the forearm strap.
    b.add(vm.moved(vm.cylinder(.021, .021, .150, 10, .004), rot(x=90)), DARK, n, at="_shield", local=tr(0, 0, -.075))
    for z in (-.076, .076):
        reach = (.096 - z * math.cos(math.radians(68))) / math.sin(math.radians(68))
        b.add(k.sweep([(-.016, 0, z), (reach * .5, 0, z), (reach, 0, z)], (0, 1, 0), k.chamfered(.040, .020, .005)), STEEL, n, at="_shield", flat=True)
    b.add(vm.band(.165, .205, .092, .096, 2.8, .012, 16), STRAP, n, at="_shield")


# ------------------------------------------------------------------ the glass arm

def glass_arm(b, torso):
    a = b.bone("arm_r")
    rule = vm.blend((vm.rigid(a), .8), (vm.rigid(torso), .2))
    add = lambda bm, role, w=a, local=None, **kw: b.add(bm, role, w, at="arm_r", local=local, **kw)
    # What is left of the shoulder: suit, the medics' clamp, half a pauldron.
    add(vm.loft([(.05, .070, .080, 2.4), (-.02, .090, .096, 2.4), (-.10, .088, .092, 2.4)], 14, cap0=.4, cap1=0), SUIT)
    SH = k.Skin([(.100, .078, .100), (.060, .128, .150), (0, .146, .168), (-.09, .140, .162)], 3.2)
    jag = {i: v for i, v in enumerate((0, .034, .008, .050, .014, .040, .004, .028, 0, .036, .012))}
    angs = [-70 + 17 * i for i in range(11)]
    edge = lambda q: -.085 + jag[max(0, min(10, round((q + 70) / 17)))]
    add(panel(SH, angs, .096, edge, .006, .018, 5), IVORY, rule, tr(-.026, .010, 0) @ rot(z=10))
    add(vm.band(-.132, -.088, .112, .116, 2.5, .024, 20), STEEL)
    for i, deg in enumerate((0, 72, 144, 216, 288)):
        r = math.radians(deg)
        add(k.block(.034, .058, .026, .005), BRASS, a, tr(math.sin(r) * .112, -.110, math.cos(r) * .116) @ rot(y=deg) @ rot(z=0 if i % 2 else 9), flat=True)
    # The lit heart of the arm, seen between the shards.
    add(vm.loft([(-.10, .070, .072, 2), (-.24, .078, .080, 2), (-.36, .066, .070, 2), (-.50, .078, .082, 2), (-.60, .070, .074, 2)], 8, cap0=.3, cap1=.3), GLOW, ao=False)
    items = []
    rng = np.random.default_rng(7)
    for row, (y, n, r0, ln, rad, out) in enumerate(((-.095, 6, .060, .235, .043, .16), (-.235, 7, .062, .225, .042, .12), (-.375, 7, .064, .235, .048, .22))):
        for i in range(n):
            q = 2 * math.pi * (i + .5 * (row % 2)) / n + rng.normal(0, .08)
            d = (math.sin(q) * out, -1, math.cos(q) * out)
            items.append(((math.sin(q) * r0, y + rng.normal(0, .012), math.cos(q) * r0), d, ln * rng.uniform(.88, 1.12), rad * rng.uniform(.9, 1.1)))
    shards(b, a, "arm_r", items, lit=(2, 5, 8, 11, 14, 17))
    # Spines: over the shoulder, off the elbow, off the back of the forearm.
    shards(b, a, "arm_r", [((-.060, .010, -.010), (-.48, 1, -.08), .400, .064, 6), ((-.095, -.010, .045), (-.80, .85, .30), .265, .048), ((-.050, .020, -.085), (-.35, .9, -.60), .270, .048),
                           ((-.105, -.040, -.050), (-1, .42, -.40), .205, .040), ((-.010, .050, .050), (-.1, 1, .40), .150, .034),
                           ((-.030, -.300, -.055), (-.30, .42, -1), .215, .040), ((-.065, -.350, -.030), (-1, .30, -.45), .170, .034), ((-.060, -.450, .020), (-1, .22, .35), .125, .028),
                           ((-.085, .000, .000), (-.85, 1, -.05), .245, .036), ((-.050, -.330, -.050), (-.75, .45, -.85), .130, .024)], lit=(8, 9))
    fist(b)


def fist(b):
    """The fist: cut stones where the knuckles were, light between them.
    Her right hand hangs with the palm in (+X) and the first finger ahead (+Z)."""
    h = b.bone("hand_r")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, h, at="hand_r", local=local, **kw)
    add(vm.moved(vm.rbox(.150, .200, .215, .30, 1), tr(.004, -.075, 0)), GLOW, ao=False)
    back, knuckle, joint, end = (glass(-.06, .06, 1, *c) for c in (("8F62E6", "7448CC", DEEP), ("D8C4FF", "B08AF4", "7E52DA"), ("A67CF0", "8558DE", "6B42C4"),
                                                                    ("7448CC", "6238B4", DEEP)))
    rock = lambda p, r, seed, ang=(0, 0, 0), paint=back: add(stone(r, seed), GLASS, tr(*p) @ rot(*ang), ao=False, flat=True, color=paint)
    rock((-.052, -.030, .058), (.058, .074, .060), 1, (0, 8, 6))      # back of the hand
    rock((-.055, -.034, -.060), (.056, .072, .056), 2, (4, -8, 6))
    rock((-.010, -.045, -.108), (.062, .070, .030), 4)                 # the edge of the hand
    rock((.040, .010, .005), (.050, .055, .090), 3)                   # heel of the palm
    for i, z in enumerate((.090, .031, -.029, -.086)):
        g = (1.0, 1.08, 1.02, .90)[i]
        rock((-.058, -.140, z), (.049 * g, .052 * g, .0235), 10 + i, (0, 0, 8), knuckle)
        rock((.020, -.178, z * .97), (.045 * g, .036 * g, .0230), 20 + i, (0, 0, 0), joint)
        rock((.082, -.125, z * .93), (.030 * g, .048 * g, .0225), 30 + i, (0, 0, -6), end)
    rock((.020, -.055, .128), (.058, .036, .032), 41, (0, 0, -22), knuckle)    # thumb, over the first finger
    rock((.082, -.088, .118), (.040, .030, .030), 42, (0, 25, -35), joint)
    shards(b, h, "hand_r", [((-.085, -.050, .030), (-1, .55, .15), .125, .030), ((-.085, -.030, -.055), (-1, .75, -.40), .150, .033), ((-.082, -.045, -.004), (-1, .30, .05), .115, .026)], lit=(2,))


def build(b):
    b = Painted(b)
    hips, torso = b.bone("hips"), b.bone("torso")
    legs = b.leg("leg_l", -.47, -.88)[0], b.leg("leg_r", -.47, -.88)[0]
    body(b, hips, torso, legs)
    helm(b)
    leg(b, "leg_l", 1)
    leg(b, "leg_r", -1)
    left_arm(b, torso)
    shield(b)
    glass_arm(b, torso)
