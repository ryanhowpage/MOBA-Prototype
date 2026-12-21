"""Rivet, Fighter (Kestrel industry): a broad, top-heavy dockworker.

Made by Opus 5.6 (Dec 2026): a weathered face with a walrus mustache and
stubble under a battered yellow hard hat with one lamp, goggles and ear
defenders; a barrel chest in a steel-gray work shirt, a leather apron past the
knees, yellow braces and twin air tanks; powered steel gauntlets bigger than
his head, one patched with Bloom's moss; wide work trousers in steel-toe
boots. The pneumatic rivet driver is as big as a door: a finned steel body
with a yellow cowl, glowing piston windows and a stepped die.
"""

import math

import numpy as np
import vm
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

SHIRT = "hull+ink"
PANTS = "rgb:4B4640+ink"
YELLOW = "accent+ink"
STEEL = "rgb:A7A9A4+metal+ink"
IRON = "rgb:4A4C4C+metal+ink"
LEATHER = "rgb:6B452B+ink"
STRAP = "rgb:A9733F"
BOOT = "rgb:3A2C22+ink"
BLACK = "rgb:1B1A19"
BRASS = "rgb:C08A3E+metal"
MOSS = "rgb:6F9A45"

BODY = k.Skin([(.715, .165, .115), (.665, .285, .165), (.59, .335, .200), (.47, .335, .215), (.33, .300, .212), (.19, .272, .202),
               (.05, .268, .196), (-.05, .255, .186)], 2.6)


# ------------------------------------------------------------------ head

def _mustache(q):
    """A walrus mustache that hangs over the lip and down past its corners."""
    a = k.cap(q, (.003, -.1135, -.056), (.034, -.097, -.069), .0155, .0150)
    return k.su(a, k.cap(q, (.034, -.097, -.069), (.047, -.080, -.104), .0145, .0075), .008)


def _extra(d, q):
    d = k.su(d, _mustache(q) + np.sin(q[:, 0] * 520) * .0009, .004)
    # A broken nose: a bump on the bridge.
    return k.su(d, k.ell(q, (0, -.1045, .002), (.0095, .009, .011)), .008)


def _stubble(c, q, p):
    x, y, z = q.T
    beard = k.step(-.030, -.055, z + .03 * k.step(.01, -.07, y)) * k.step(.06, .02, y)
    beard = np.maximum(beard, k.step(.050, .064, x) * k.step(-.05, -.03, y) * k.step(.05, .03, z) * k.step(.03, .01, y))
    lip = np.sqrt((x / .021) ** 2 + ((z + .0775) / .0085) ** 2) + (y > -.05) * 9
    c = k.mix(c, k.srgb("6A4A38"), .62 * beard * k.step(.8, 1.2, lip))
    hair = k.step(-.012, .004, y) * k.step(-.075, -.05, z)
    c = k.mix(c, k.srgb("5B3524"), hair)
    # A smear of grease on one cheek and a scar through the brow.
    c = k.mix(c, k.srgb("3A2A22"), .55 * np.exp(-((p[:, 0] - .05) ** 2 / .00012 + (z + .018) ** 2 / .00003)) * (y < -.04))
    c = k.mix(c, k.srgb("E3B79A"), .9 * (np.abs(p[:, 0] + .040 - .25 * (z - .02)) < .0022) * (np.abs(z - .018) < .022) * (y < -.05))
    shade = .5 + .5 * np.sin(x * 520)
    hair = np.outer(1 - shade, k.srgb("7A3E20")) + np.outer(shade, k.srgb("B4642F"))
    return k.mix(c, hair, (_mustache(q) < .0045).astype(float))


def head(b):
    h = b.bone("head")
    face = k.Face(size=1.28, skin="CC9168", warm="D07F5E", lip="A85F4E", dark="7A5038", hair_dark="8A4826", hair_light="B4642F", iris="5E8A8C",
                  jaw=1.13, nose=1.2, brow=1.15, extra=_extra, tint=_stubble)
    face.add(b, h, ears=False)
    b.add(vm.loft([(-.21, .098, .092, 2), (-.13, .088, .084, 2), (-.06, .080, .080, 2)], 14, cap0=None, cap1=None), "rgb:B47F5E+ink", h, at="head")
    hat = tr(0, .058, .002) @ rot(x=-7)
    # Hard hat: dome, three ridges, rolled brim and a peak.
    n = 26
    b.add(vm.loft([(.0, .140, .158, 2.1), (.045, .139, .157, 2.1), (.088, .124, .141, 2.1), (.122, .092, .106, 2.1), (.140, .050, .058, 2.0)], n,
                  cap0=None, cap1=.35), YELLOW, h, at="head", local=hat)
    for x, w, top in ((0, .040, .160), (-.058, .022, .142), (.058, .022, .142)):
        pts = []
        for i in range(9):
            a = math.radians(lerp(-68, 68, i / 8))
            pts.append((x, top * math.cos(a) ** .55 - .006, .150 * math.sin(a) * (1 if x == 0 else .92)))
        b.add(k.sweep(pts, (1, 0, 0), k.chamfered(w, .026, .006)), "accent", h, at="head", local=hat, flat=True)
    rim = []
    for i in range(28):
        a = 2 * math.pi * i / 28
        f = max(0.0, math.cos(a)) ** 2
        rim.append(((.156 - .004 * f) * math.sin(a), .004 - .010 * f, (.172 + .046 * f) * math.cos(a)))
    b.add(k.sweep(rim, (0, 1, 0), [(-.008, -.022), (.004, -.022), (.010, .012), (.004, .018), (-.006, .018)], close=True), YELLOW, h, at="head", local=hat)
    # Lamp: a steel housing with a glowing lens.
    lamp = hat @ tr(0, .064, .142) @ rot(x=72)
    b.add(k.block(.088, .040, .074, .010), BLACK, h, at="head", local=hat @ tr(0, .056, .150), flat=True)
    b.add(vm.cylinder(.040, .046, .050, 14, .006), STEEL, h, at="head", local=lamp)
    b.add(vm.ellipsoid(.035, .012, .035, 12, 6), "core", h, at="head", local=lamp @ tr(0, .050, 0), ao=False)
    # Ear defenders on a black band.
    for s in (-1, 1):
        e = tr(.112 * s, -.002, -.012) @ rot(z=-90 * s)
        b.add(vm.cylinder(.050, .046, .020, 14, .005), BLACK, h, at="head", local=e @ tr(0, -.010, 0))
        b.add(vm.cylinder(.050, .038, .034, 14, .010), "rgb:D9612B+ink", h, at="head", local=e @ tr(0, .008, 0))
        b.add(vm.tube([(.140 * s, .03, -.012), (.150 * s, .07, -.012), (.148 * s, .095, -.012)], .009, 6), STEEL, h, at="head")
    # Goggles pushed up under the peak would hide the lamp, so they hang at his neck.
    for s in (-1, 1):
        g = tr(.047 * s, -.205, .122) @ rot(x=58, y=14 * s)
        b.add(vm.cylinder(.040, .037, .030, 12, .006), BRASS, h, at="head", local=g)
        b.add(vm.ellipsoid(.029, .008, .029, 10, 5), "rgb:2F5560", h, at="head", local=g @ tr(0, .029, 0), ao=False)
    b.add(vm.tube([(.076, -.198, .115), (.120, -.175, .04), (.112, -.145, -.06), (0, -.140, -.105), (-.112, -.145, -.06), (-.120, -.175, .04), (-.076, -.198, .115)],
                  .012, 6), BLACK, h, at="head")


# ------------------------------------------------------------------ body

def body(b, hips, torso, legs):
    waist = vm.split(torso, hips, .12, .22)
    apron = b.bone("_apron")
    b.add(BODY.mesh(28), SHIRT, waist, at="torso")
    b.add(vm.loft([(.08, .245, .182, 2.6), (-.04, .245, .182, 2.6), (-.10, .20, .165, 2.6)], 20, cap0=None, cap1=.5), PANTS, hips, at="torso")

    # Apron: a bib and a skirt past the knees, both with stitched edges.
    ys = [.555, .47, .38, .29, .205]
    ang = [30, 38, 46, 52, 56]
    bib, _ = BODY.sheet([-a for a in ang], ang, ys, .014, .014, 9)
    b.add(bib, LEATHER, waist, at="torso")
    for s in (-1, 1):
        b.add(vm.tube([BODY.around(s * a, y, .016)[0] for a, y in zip(ang, ys)], .008, 5), STRAP, waist, at="torso")
    b.add(vm.tube([BODY.around(a, .555, .017)[0] for a in (-30, -15, 0, 15, 30)], .010, 5), STRAP, waist, at="torso")

    def rule(co):
        up = smoothstep(.06, .20, co[1])
        leg = smoothstep(.02, -.42, co[1]) * .55
        left = smoothstep(-.10, .10, co[0])
        cloth = smoothstep(.12, -.10, co[1]) * (1 - up) * (1 - leg)
        return {torso: up, hips: (1 - up) * (1 - leg) - cloth, apron: cloth, legs[0]: (1 - up) * leg * left, legs[1]: (1 - up) * leg * (1 - left)}

    def skirt(u, t, off=0.0):
        a = math.radians(u * (56 + 3 * t))
        r = 1.0 + .20 * t + .030 * t * math.cos(u * 9.5)
        return (math.sin(a) * (.290 * r + off), lerp(.17, -.50, t) - .02 * abs(u) * t, math.cos(a) * (.222 * r + .035 * t + off))
    rows = [[skirt(lerp(-1, 1, i / 14), j / 6) for j in range(7)] for i in range(15)]
    out, back = k.shell(rows, .014)
    b.add(vm.merge(out, back), LEATHER, rule, at="torso")
    edge = [skirt(-1, j / 6, .004) for j in range(7)] + [skirt(lerp(-1, 1, i / 14), .985, .004) for i in range(1, 14)] + [skirt(1, j / 6, .004) for j in reversed(range(7))]
    b.add(vm.tube(edge, .009, 5), STRAP, rule, at="torso")
    # Pocket with a wrench and a hammer handle, and brass rivets.
    p = Vector(skirt(.42, .30, .010))
    face = k.place(p, (p.x, .15, p.z))
    b.add(k.block(.150, .150, .028, .008), LEATHER, rule, at="torso", local=face, flat=True)
    b.add(k.block(.158, .024, .034, .005), STRAP, rule, at="torso", local=face @ tr(0, .066, .001), flat=True)
    b.add(k.block(.020, .15, .012, .003), STEEL, rule, at="torso", local=face @ tr(-.035, .115, .022) @ rot(z=6), flat=True)
    jaw = [(-.026, -.02), (.026, -.02), (.034, .020), (.016, .034), (.012, .008), (-.012, .008), (-.016, .034), (-.034, .020)]
    b.add(vm.slab(jaw, .014, .002, 1), STEEL, rule, at="torso", local=face @ tr(-.043, .200, .022) @ rot(z=6), flat=True)
    b.add(vm.cylinder(.012, .014, .10, 8), YELLOW, rule, at="torso", local=face @ tr(.035, .06, .022) @ rot(z=-5))
    for u in (-.86, .86):
        for t in (.30, .55, .80):
            q = Vector(skirt(u, t, .008))
            b.add(vm.ellipsoid(.015, .015, .010, 8, 5), BRASS, rule, at="torso", local=k.place(q, (q.x, 0, q.z)))

    # Yellow braces over the shoulders, crossing on the back.
    for s in (-1, 1):
        pts, nrm = [], []
        for x, y, back in ((.165, .50, 0), (.170, .60, 0), (.172, .665, 0)):
            q, m = BODY.on(s * x, y, .022, False)
            pts.append(q); nrm.append(m)
        pts.append(Vector((.172 * s, .728, .06))); nrm.append(Vector((0, 1, .25)))
        pts.append(Vector((.168 * s, .735, -.04))); nrm.append(Vector((0, 1, -.2)))
        for x, y in ((.150, .665), (.100, .56), (.03, .42), (-.04, .28), (-.075, .20)):
            q, m = BODY.on(s * x, y, .018, True)
            pts.append(q); nrm.append(m)
        b.add(vm.ribbon(pts, nrm, .052, .014), YELLOW, waist, at="torso")
        q, m = BODY.on(s * .165, .50, .030)
        b.add(k.block(.070, .046, .018, .005), STEEL, torso, at="torso", local=k.place(q, m), flat=True)
        b.add(vm.ellipsoid(.013, .013, .010, 8, 5), BRASS, torso, at="torso", local=k.place(q + m * .010, m))
    # Bib badge: Kestrel's hull-plate emblem.
    q, m = BODY.on(0, .43, .020)
    b.add(k.plate([(-.050, -.030), (0, -.055), (.050, -.030), (.050, .030), (0, .055), (-.050, .030)], .016, .004), STEEL, torso, at="torso", local=k.place(q, m), flat=True)
    b.add(vm.ellipsoid(.020, .020, .012, 12, 6), "tint", torso, at="torso", local=k.place(q + m * .010, m), ao=False)

    # Belt with the team light all the way round, buckle, punch card, pouch.
    b.add(vm.band(.150, .205, .296, .228, 2.6, .026, 28), "rgb:6B452B+ink", waist, at="torso")
    b.add(vm.band(.112, .150, .298, .230, 2.6, .026, 28), "team", waist, at="torso", ao=False)
    b.add(k.block(.120, .092, .030, .010), STEEL, waist, at="torso", local=tr(0, .165, .242), flat=True)
    b.add(k.block(.066, .046, .020, .006), YELLOW, waist, at="torso", local=tr(0, .165, .256), flat=True)
    q, m = BODY.around(96, .09, .055)
    b.add(k.block(.120, .140, .070, .012), LEATHER, hips, at="torso", local=k.place(q, m), flat=True)
    b.add(k.block(.126, .050, .078, .010), STRAP, hips, at="torso", local=k.place(q + Vector((0, .048, 0)), m), flat=True)
    q, m = BODY.around(-98, .055, .036)
    card = k.place(q, m)
    b.add(k.block(.085, .150, .010, .002), "rgb:EFE6CF", hips, at="torso", local=card, flat=True)
    for i in range(3):
        b.add(k.block(.056, .012, .014, .001), BLACK, hips, at="torso", local=card @ tr(0, .020 - i * .032, 0), flat=True)
    b.add(k.block(.040, .034, .024, .004), STEEL, hips, at="torso", local=card @ tr(0, .072, 0), flat=True)

    # Two air tanks on a steel back plate, with a gauge and a hose.
    b.add(k.block(.330, .300, .036, .012), IRON, torso, at="torso", local=tr(0, .44, -.226), flat=True)
    for s in (-1, 1):
        t = tr(.088 * s, .285, -.302)
        b.add(vm.lathe([(.040, 0), (.076, .030), (.076, .265), (.055, .315), (.026, .335), (.026, .365)], 14), YELLOW, torso, at="torso", local=t)
        for y in (.070, .215):
            b.add(vm.band(y, y + .030, .081, .081, 2, .012, 14), IRON, torso, at="torso", local=t)
        b.add(vm.cylinder(.034, .034, .022, 8, .004), BRASS, torso, at="torso", local=t @ tr(0, .362, 0))
    b.add(vm.tube([(-.088, .655, -.302), (-.03, .690, -.318), (.03, .690, -.318), (.088, .655, -.302)], .014, 6), BRASS, torso, at="torso")
    b.add(vm.cylinder(.042, .042, .024, 14, .005), STEEL, torso, at="torso", local=tr(0, .655, -.330) @ rot(x=-90))
    b.add(vm.ellipsoid(.033, .006, .033, 12, 4), "tint", torso, at="torso", local=tr(0, .655, -.355) @ rot(x=-90), ao=False)
    b.add(vm.tube([(.088, .30, -.30), (.13, .24, -.31), (.22, .22, -.25), (.285, .19, -.12), (.31, .165, .0)], .016, 6), BLACK, waist, at="torso")


# ------------------------------------------------------------------ limbs

def leg(b, name):
    thigh, shin = b.leg(name, -.42, -.785)
    knee = vm.split(thigh, shin, -.42, .13)
    rings = []
    for y, r in ((.06, .118), (-.10, .122), (-.24, .112), (-.33, .106), (-.38, .112), (-.42, .101), (-.46, .108), (-.53, .106), (-.585, .118), (-.62, .108)):
        rings.append((y, r, r * 1.03, 2.3))
    b.add(vm.loft(rings, 14, cap0=.4, cap1=None), PANTS, knee, at=name)
    k.boot(b, name, shin, -.85, BOOT, toe=STEEL, w=1.28, length=1.18, top=.255, shaft=1.12)
    b.add(vm.band(-.612, -.578, .118, .124, 2.2, .020, 16), STRAP, shin, at=name)
    # Shin guard and knee cup.
    guard = k.Skin([(-.75, .096, .102), (-.62, .110, .118), (-.50, .116, .124)], 2.2)
    out, _ = guard.sheet(-52, 52, [-.735, -.62, -.505], .012, .014, 7)
    b.add(out, YELLOW, shin, at=name)
    b.add(vm.ellipsoid(.078, .078, .044, 12, 8), STEEL, vm.split(thigh, shin, -.42, .05), at=name, local=tr(0, -.425, .098))
    b.add(vm.band(-.350, -.320, .112, .115, 2.3, .012, 14), STRAP, thigh, at=name)


def arm(b, name, side):
    left = side > 0
    if left:
        upper, fore = b.arm(name, -.25)
        elbow = vm.split(upper, fore, -.25, .12)
    else:  # he holds the driver: stiff from the shoulder
        upper = fore = elbow = b.bone(name)
    sleeve = [(y, r, r, 2.1) for y, r in ((.07, .070), (.035, .108), (-.03, .116), (-.09, .108), (-.13, .112), (-.155, .106))]
    b.add(vm.loft(sleeve, 14, cap0=.6, cap1=None), SHIRT, upper, at=name)
    b.add(vm.band(-.180, -.135, .114, .114, 2.1, .024, 14), "hull+ink", upper, at=name)
    b.add(vm.loft([(-.13, .092, .092, 2), (-.20, .088, .088, 2), (-.27, .078, .078, 2)], 12, cap0=None, cap1=None), "rgb:B47F5E+ink", elbow, at=name)
    # The gauntlet: a swelling eight-sided steel sleeve.
    g = [(-.235, .176, .170), (-.265, .212, .204), (-.36, .262, .252), (-.45, .262, .252), (-.515, .216, .208)]
    b.add(k.sweep([(0, y, 0) for y, _, _ in g], (1, 0, 0), [k.chamfered(w, d, w * .27) for _, w, d in g]), STEEL, fore, at=name, flat=True)
    for y, w in ((-.252, .206), (-.505, .232)):
        b.add(k.sweep([(0, y + .017, 0), (0, y - .017, 0)], (1, 0, 0), k.chamfered(w, w * .97, w * .27)), IRON, fore, at=name, flat=True)
    # Outer plate in hazard paint, with bolts.
    plate = tr(.137 * side, -.385, 0) @ rot(y=90 * side)
    b.add(k.plate([(-.070, -.095), (.070, -.095), (.092, -.040), (.092, .060), (.060, .100), (-.060, .100), (-.092, .060), (-.092, -.040)], .030, .008),
          YELLOW, fore, at=name, local=plate, flat=True)
    for i in range(3):
        b.add(vm.slab([(-.062, -.034), (-.036, -.034), (.062, .020), (.062, .034), (.036, .034), (-.062, -.020)], .036, .001, 1),
              BLACK, fore, at=name, local=plate @ tr(0, .058 - i * .056, 0), flat=True)
    # A piston each side of the wrist and a glowing vent on top.
    for s in (-1, 1):
        for y0, r, h, role in ((-.355, .021, .110, IRON), (-.250, .012, .060, BRASS)):
            b.add(vm.cylinder(r, r, h, 8, .003), role, fore, at=name, local=tr(.062 * s, y0 - h + .105, .136 if left else -.136))
    for i in range(3):
        b.add(k.block(.075, .012, .020, .002), "tint", fore, at=name, local=tr(0, -.40 - i * .026, .128 if left else -.128), ao=False, flat=True)
    if left:
        # Bloom's moss over a dent.
        for x, y, r in ((.05, -.300, .036), (.018, -.283, .028), (.075, -.325, .026), (.040, -.335, .022)):
            b.add(vm.ellipsoid(r, r * .8, r * .55, 8, 5), MOSS, fore, at=name, local=tr(x, y, .112))
    # Wrist and glove.
    b.add(vm.loft([(-.50, .078, .078, 2), (-.555, .066, .068, 2)], 12, cap0=None, cap1=None), BLACK, fore, at=name)
    y = -.56 if left else -.64
    b.add(k.fist(side, .030), BOOT, fore, at=name, local=tr(.010 * side, y, 0) @ vm.scl(1.5, 1.5, 1.6))
    b.add(k.block(.030, .062, .150, .008), IRON, fore, at=name, local=tr(-.052 * side, y + .012, 0), flat=True)
    return upper


def pads(b, torso, up_l):
    """A capped shoulder pad on the left; a flat rest for the driver on the right."""
    for j, (y, r) in enumerate(((.045, .142), (-.030, .146))):
        g = []
        for i in range(12):
            a = math.radians(lerp(-100, 100, i / 11))
            g.append([(math.cos(a) * r * math.cos(math.radians(q)) - .012, y + r * .80 * math.sin(math.radians(q)), math.sin(a) * r * 1.05 * math.cos(math.radians(q)))
                      for q in ((82, 52, 22, -8) if j == 0 else (20, -4, -26))])
        out, _ = k.shell(g, .014)
        b.add(out, YELLOW if j == 0 else STEEL, up_l, at="arm_l")
        b.add(vm.tube([c[-1] for c in g], .009, 5), "team" if j == 0 else BLACK, up_l, at="arm_l", ao=j != 0)
    rest = tr(-.295, .735, -.01) @ rot(z=17)
    b.add(k.block(.240, .044, .270, .014), LEATHER, torso, at="torso", local=rest, flat=True)
    b.add(k.block(.200, .030, .225, .010), YELLOW, torso, at="torso", local=rest @ tr(0, .030, 0), flat=True)
    b.add(k.block(.252, .018, .282, .005), "team", torso, at="torso", local=rest @ tr(0, -.008, 0), ao=False, flat=True)


# ------------------------------------------------------------------ the rivet driver

def driver(b):
    d = b.bone("_driver")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, d, at="_driver", local=local, **kw)
    # Grip, end handle and trigger.
    wrap = []
    for i in range(10):
        y = .20 - i * .036
        wrap += [(y, .026, .026, 2), (y - .018, .031, .031, 2)]
    add(vm.loft(wrap, 10, cap0=0, cap1=0), "rgb:1B1A19")
    add(vm.cylinder(.024, .024, .56, 10), STEEL, tr(0, -.32, 0))
    add(vm.tube([(-.012, .225, 0), (-.075, .245, 0), (-.085, .310, 0), (-.050, .355, 0), (.050, .355, 0), (.085, .310, 0), (.075, .245, 0), (.012, .225, 0)], .018, 7), YELLOW)
    add(k.block(.062, .046, .056, .008), IRON, tr(0, .222, 0), flat=True)
    # Recoil spring.
    coil = []
    for i in range(41):
        a = i * math.pi / 4
        coil.append((.043 * math.cos(a), -.19 - i * .0030, .043 * math.sin(a)))
    add(vm.tube(coil, .008, 4), BRASS)
    # Body: eight-sided, cowled, finned.
    s8 = lambda w, dep: k.chamfered(w, dep, min(w, dep) * .27)
    add(k.sweep([(0, y, 0) for y in (-.305, -.335, -.375, -.625, -.665)], (1, 0, 0), [s8(.15, .15), s8(.22, .22), s8(.285, .285), s8(.285, .285), s8(.21, .21)]),
        STEEL, flat=True)
    add(k.sweep([(0, -.325, 0), (0, -.350, 0), (0, -.415, 0)], (1, 0, 0), [s8(.225, .225), s8(.300, .300), s8(.312, .312)]), YELLOW, flat=True)
    for i in range(3):
        y = -.455 - i * .036
        add(k.sweep([(0, y + .009, 0), (0, y - .009, 0)], (1, 0, 0), s8(.318, .318)), IRON, flat=True)
    add(k.sweep([(0, -.575, 0), (0, -.632, 0)], (1, 0, 0), s8(.312, .312)), YELLOW, flat=True)
    # Piston windows on all four faces, in steel frames.
    for a in (0, 90, 180, 270):
        f = rot(y=a) @ tr(0, -.487, .150)
        add(k.block(.092, .165, .034, .008), IRON, f, flat=True)
        add(k.block(.050, .128, .046, .008), "var:_piston_mat", f, ao=False, flat=True)
    # Side foregrip, gauge and hose.
    add(vm.tube([(.150, -.600, .05), (.225, -.585, .05), (.235, -.50, .05), (.225, -.415, .05), (.150, -.400, .05)], .020, 7), "rgb:1B1A19")
    add(vm.cylinder(.036, .036, .030, 12, .005), BRASS, tr(-.150, -.385, .075) @ rot(z=90))
    add(vm.ellipsoid(.028, .005, .028, 10, 4), "core", tr(-.182, -.385, .075) @ rot(z=90), ao=False)
    add(vm.tube([(-.09, -.32, -.09), (-.15, -.24, -.12), (-.13, -.10, -.11), (-.07, .02, -.07), (-.065, .14, -.04), (-.03, .21, -.01)], .014, 6), "rgb:1B1A19")
    # Stepped die.
    add(vm.lathe([(.0, -.745), (.034, -.745), (.040, -.735), (.040, -.708), (.066, -.700), (.066, -.678), (.086, -.670), (.086, -.655), (.0, -.655)], 14), IRON)
    add(vm.torus(.068, .008, 14, 5), "tint", tr(0, -.689, 0), ao=False)


def build(b: vm.Build):
    hips, torso = b.bone("hips"), b.bone("torso")
    body(b, hips, torso, (b.leg("leg_l", -.42, -.785)[0], b.leg("leg_r", -.42, -.785)[0]))
    leg(b, "leg_l")
    leg(b, "leg_r")
    up_l = arm(b, "arm_l", 1)
    arm(b, "arm_r", -1)
    pads(b, torso, up_l)
    head(b)
    driver(b)
