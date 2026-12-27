"""Bulkhead, Warden (Halcyon industry): Oda's door-frame loader, a walking
blast door.

Made by Opus 5.6 (Dec 2026): a cut-cornered door of concrete-gray plate in a
dark steel jamb with safety-orange corner guards; a louvered slat panel that
glows steel blue and swings off a well of pipes and a pressure hatch; the
cockpit near the top, open to the front, where Oda sits in a sealed helmet
with both hands on the levers; a sensor bar on a telescoping mast; two
piston arms on slide rails that end in three-clawed clamps; stubby hydraulic
legs with rubber bellows and wide toed feet; and on the back the hatch's
orange handwheel, eight locking bolts, two sealant tanks and climbing rungs.
"""

import math

import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

PLATE = "hull+ink"
JAMB = "rgb:3A3B3D+metal+ink"
ORANGE = "paint2"
STEEL = "rgb:A3A6A6+metal+ink"
BLACK = "rgb:191A1C"
RUBBER = "rgb:232427+ink"
BONE = "accent+ink"
AMBER = "rgb:E07A2E"  # the same orange without an outline, for small parts
SLAT = "var:_slat_mat"


def octagon(w, h, c):
    return k.chamfered(w, h, c)


def stripes(b, bone, at, local, width, height, count, depth=.012):
    """Black hazard bars leaning right on whatever plate is behind them."""
    step = width / count
    lean = height * .55
    for i in range(count):
        x = -width / 2 + step * (i + .5)
        w = step * .24
        pts = [(x - lean / 2 - w, -height / 2), (x - lean / 2 + w, -height / 2), (x + lean / 2 + w, height / 2), (x + lean / 2 - w, height / 2)]
        b.add(vm.slab(pts, depth, 0, 1), BLACK, bone, at=at, local=local, flat=True)


def digits(b, bone, at, local, text, h, role):
    """Stenciled numbers from short bars (seven segments, cut corners)."""
    w, t = h * .56, h * .17
    seg = {"a": (0, h / 2 - t / 2, 0), "g": (0, 0, 0), "d": (0, -h / 2 + t / 2, 0), "f": (-w / 2 + t / 2, h / 4, 1), "b": (w / 2 - t / 2, h / 4, 1),
           "e": (-w / 2 + t / 2, -h / 4, 1), "c": (w / 2 - t / 2, -h / 4, 1)}
    on = {"0": "abcdef", "4": "fgbc"}
    for i, ch in enumerate(text):
        cx = (i - (len(text) - 1) / 2) * w * 1.35
        for s in on[ch]:
            x, y, up = seg[s]
            size = (t, h / 2 - t * .35) if up else (w - t * 1.1, t)
            b.add(k.bar(size[0], size[1], .006), role, bone, at=at, local=local @ tr(cx + x, y, 0), flat=True, ao=False)


def bolt(b, bone, at, local, r=.016, role=STEEL):
    """A six-sided bolt head facing +Z."""
    b.add(vm.moved(vm.cylinder(r, r * .85, r * .8, 6), rot(x=90)), role, bone, at=at, local=local, flat=True)


# ------------------------------------------------------------------ the door

def door(b, f):
    add = lambda bm, role, local=None, **kw: b.add(bm, role, f, at="_frame", local=local, **kw)
    flat = lambda bm, role, local=None, **kw: add(bm, role, local, flat=True, **kw)

    # The lower door: a thick back plate, its face the bottom of the well.
    flat(k.plate(octagon(.84, 1.02, .06), .24, .012), PLATE, tr(0, .51, -.08))
    # The upper door: cheeks, roof and back wall round the cockpit.
    for s in (-1, 1):
        flat(k.block(.170, .50, .40, .014), PLATE, tr(.340 * s, 1.235, -.0))
    flat(k.block(.60, .50, .13, .012), PLATE, tr(0, 1.235, -.135))
    flat(k.block(.86, .13, .40, .016, (.97, .90)), PLATE, tr(0, 1.435, 0))
    flat(k.block(.60, .09, .34, .012), PLATE, tr(0, .965, .02))

    # Dark jamb round the whole face: four beams, cut corners.
    y0, y1, x = .045, 1.455, .415
    c = .10
    loop = [(x, y0 + c), (x, y1 - c), (x - c, y1), (-x + c, y1), (-x, y1 - c), (-x, y0 + c), (-x + c, y0), (x - c, y0)]
    sec = [(-.055, -.050), (.055, -.050), (.055, .030), (.035, .048), (-.035, .048), (-.055, .030)]
    # One beam per side so the corners stay crisp under the guards.
    for i in range(8):
        p, q = loop[i], loop[(i + 1) % 8]
        a, d = Vector((p[0], p[1], .185)), Vector((q[0], q[1], .185))
        n = (d - a).normalized()
        side = Vector((0, 0, 1)).cross(n)
        flat(k.sweep([a - n * .018, d + n * .018], side, [(u, -v) if side.cross(n).z < 0 else (u, v) for u, v in sec]), JAMB)
    # Safety-orange guards over the four corners, wrapping the door's depth.
    for sx in (-1, 1):
        for sy, yc in ((-1, y0), (1, y1)):
            o = [(.055, .115), (.055, .200), (-.066, .200), (-.066, .128), (-.128, .066), (-.270, .066), (-.270, -.055), (-.115, -.055)]
            pts = [(px * sx, (py if sy < 0 else -py)) for px, py in o]
            if sx * sy > 0:
                pts.reverse()
            flat(k.plate(pts, .036, .008), ORANGE, tr(x * sx, yc, .244))
            for px, py in ((-.006, .158), (-.215, .006)):
                bolt(b, f, "_frame", tr((x + px) * sx, yc + (py if sy < 0 else -py), .262), .018)
            # The same guard down the side of the door.
            flat(k.block(.030, .200, .400, .008), ORANGE, tr(.437 * sx, yc + .155 * -sy, -.005))
    # Side walls of the well, so it is closed from the side.
    for s in (-1, 1):
        flat(k.block(.045, .84, .150, .006), PLATE, tr(.395 * s, .52, .105))
    # Jamb bolts between the guards.
    for sx in (-1, 1):
        for y in (.41, .58, .75, .92, 1.09):
            bolt(b, f, "_frame", tr(x * sx, y, .232), .015)

    # Door sill: a hazard board, with the team light under it all the way round.
    flat(k.block(.60, .105, .050, .008), ORANGE, tr(0, .128, .205))
    stripes(b, f, "_frame", tr(0, .128, .228), .52, .095, 6)
    flat(k.block(.890, .040, .440, .006), "team", tr(0, .030, .0), ao=False)
    flat(k.block(.270, .040, .030, .006), "team", tr(0, .045, .236), ao=False)
    flat(k.block(.870, .040, .470, .008), JAMB, tr(0, -.008, .0))
    # Pelvis between the legs.
    flat(k.block(.250, .120, .260, .018, (1.15, 1.1)), JAMB, tr(0, -.080, 0))

    # Hinge knuckles on the left jamb, a lock block on the right one.
    for y in (.52, .72):
        add(vm.cylinder(.024, .024, .085, 10, .005), STEEL, tr(.452, y - .04, .225))
    flat(k.block(.070, .170, .055, .010), STEEL, tr(-.440, .60, .222))
    flat(k.block(.030, .085, .020, .004), "tint", tr(-.440, .60, .252), ao=False)

    # A welded patch from the breach on the left cheek, with its weld bead.
    patch = [(-.052, -.070), (.050, -.058), (.058, .040), (.010, .076), (-.056, .058)]
    side = tr(.426, 1.215, -.06) @ rot(y=90)
    flat(k.plate(patch, .018, .004), STEEL, side)
    for px, py in patch:
        bolt(b, f, "_frame", side @ tr(px * .74, py * .74, .009), .009, BLACK)

    # The number over the cockpit: Year 4, the day Oda held the gap.
    digits(b, f, "_frame", tr(0, 1.456, .235), "04", .080, "accent")


def well(b, f):
    """What the slat panel hides: a round pressure hatch, pipes, a gauge."""
    add = lambda bm, role, local=None, **kw: b.add(bm, role, f, at="_frame", local=local, **kw)
    z = .042
    b.add(k.plate(octagon(.720, .720, .05), .012, .003), BLACK, f, at="_frame", local=tr(0, .54, z), flat=True)
    add(vm.moved(vm.lathe([(.205, 0), (.205, .030), (.180, .046), (.150, .046), (.135, .030), (.0, .040)], 20, cap0=False), rot(x=90)), STEEL, tr(0, .545, z))
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        bolt(b, f, "_frame", tr(math.sin(a) * .178, .545 + math.cos(a) * .178, z + .044), .014, JAMB)
    b.add(vm.moved(vm.torus(.082, .012, 16, 5), rot(x=90)), ORANGE, f, at="_frame", local=tr(0, .545, z + .066))
    for i in range(2):
        b.add(k.bar(.150, .018, .012), ORANGE, f, at="_frame", local=tr(0, .545, z + .062) @ rot(z=45 + 90 * i), flat=True)
    for s in (-1, 1):
        add(vm.tube([(.285 * s, .20, z + .04), (.285 * s, .50, z + .04), (.265 * s, .62, z + .04), (.285 * s, .74, z + .04), (.285 * s, .88, z + .04)], .022, 7),
            STEEL if s > 0 else ORANGE)
        for y in (.33, .78):
            add(vm.cylinder(.030, .030, .030, 8), JAMB, tr(.285 * s, y, z + .04))


def cockpit(b, f):
    add = lambda bm, role, local=None, **kw: b.add(bm, role, f, at="_frame", local=local, **kw)
    flat = lambda bm, role, local=None, **kw: add(bm, role, local, flat=True, **kw)
    # Back wall light, so Oda reads as a dark shape against it.
    flat(k.bar(.500, .330, .012), "core", tr(0, 1.180, -.064), ao=False)
    # Window frame: a steel lip with cut corners and a hood.
    x, y0, y1, c = .262, 1.022, 1.352, .045
    loop = [(x, y0 + c), (x, y1 - c), (x - c, y1), (-x + c, y1), (-x, y1 - c), (-x, y0 + c), (-x + c, y0), (x - c, y0)]
    add(k.sweep([(px, py, .212) for px, py in loop], (0, 0, 1), octagon(.050, .036, .009), close=True), STEEL, flat=True)
    flat(vm.moved(k.plate([(-.310, 0), (.310, 0), (.255, .105), (-.255, .105)], .024, .006), rot(x=90)), ORANGE, tr(0, 1.378, .210))
    # Floodlights in the cheeks, a red breach lamp under one of them.
    for s in (-1, 1):
        q = tr(.323 * s, 1.205, .196) @ rot(x=90) @ vm.scl(.78, 1, .78)
        add(vm.lathe([(.040, 0), (.048, .012), (.048, .030), (.042, .036)], 14), JAMB, q)
        add(vm.lathe([(.034, .030), (.034, .040), (.020, .047)], 12), "core", q, ao=False)
        for i in range(3):
            flat(k.bar(.044, .010, .010), BLACK, tr(.323 * s, 1.135 - i * .022, .203))

    # Oda: a sealed work helmet with an opaque visor, seat straps, two levers.
    # No outlines in here: at this size they would swallow the shapes.
    suit, helm = "rgb:6C7C88", "accent"
    c0 = Vector((0, 1.222, .070))
    lit = lambda bm, role, local=None, **kw: add(bm, role, local, ao=False, **kw)
    lit(vm.ellipsoid(.092, .098, .094, 18, 12), helm, tr(*c0))
    lit(vm.sphere_patch(.0955, -62, 62, -32, 24, 12, 6, ry=.1005, rz=.0985, center=tuple(c0)), "rgb:23303C+metal")
    lit(vm.sphere_patch(.0965, -44, -33, -8, 16, 2, 3, ry=.1015, rz=.0995, center=tuple(c0)), "core")
    on = lambda y, p: tuple(c0 + Vector((.0965 * math.cos(math.radians(p)) * math.sin(math.radians(y)), .1010 * math.sin(math.radians(p)), .0990 * math.cos(math.radians(p)) * math.cos(math.radians(y)))))
    rim = [on(lerp(-62, 62, i / 8), 24) for i in range(9)] + [on(64, -4)] + [on(lerp(62, -62, i / 8), -32) for i in range(9)] + [on(-64, -4)]
    lit(vm.tube(rim + rim[:1], .0068, 6), AMBER)
    lit(k.sweep([on(0, p) for p in range(34, 150, 16)], (1, 0, 0), octagon(.030, .018, .004)), AMBER, flat=True)
    for s in (-1, 1):
        lit(vm.moved(vm.cylinder(.034, .028, .022, 12, .004), rot(z=-90 * s)), AMBER, tr(.084 * s, 1.216, .062))
    lit(vm.band(1.112, 1.142, .074, .074, 2, .018, 16, 0, .060), STEEL)
    lit(vm.loft([(.99, .160, .090, 2.6, 0, .02), (1.065, .176, .090, 2.5, 0, .02), (1.105, .135, .074, 2.3, 0, .03), (1.132, .064, .058, 2, 0, .050)], 16, cap0=None, cap1=0), suit)
    for s in (-1, 1):
        lit(vm.ribbon([(.064 * s, 1.124, .086), (.072 * s, 1.090, .112), (.054 * s, 1.040, .118), (.032 * s, 1.0, .118)],
                      [(0, .8, .6), (0, .3, 1), (0, 0, 1), (0, 0, 1)], .028, .008), AMBER)
        lit(vm.tube([(.145 * s, 1.080, .03), (.186 * s, 1.050, .08), (.180 * s, 1.066, .155)], .030, 7), suit)
        lit(vm.ellipsoid(.028, .031, .028, 8, 6), BLACK, tr(.180 * s, 1.076, .164))
        lit(vm.tube([(.180 * s, 1.0, .168), (.180 * s, 1.110, .162)], .009, 6), BLACK)
        lit(vm.ellipsoid(.018, .018, .018, 8, 6), AMBER, tr(.180 * s, 1.118, .162))
    # Dash with three small screens.
    flat(k.block(.250, .050, .050, .008), JAMB, tr(0, 1.030, .165) @ rot(x=-25))
    for i in (-1, 0, 1):
        flat(k.bar(.060, .026, .006), "tint", tr(.075 * i, 1.036, .190) @ rot(x=-25), ao=False)


def roof(b, f):
    """What the match camera sees most: vents, lifting eyes, the team bar."""
    flat = lambda bm, role, local=None, **kw: b.add(bm, role, f, at="_frame", local=local, flat=True, **kw)
    top = 1.500
    flat(k.block(.560, .022, .050, .006), "team", tr(0, top + .008, -.135), ao=False)
    flat(k.block(.600, .014, .086, .005), JAMB, tr(0, top + .002, -.135))
    # Socket of the mast.
    b.add(vm.cylinder(.066, .058, .034, 12, .006), JAMB, f, at="_frame", local=tr(0, top - .006, .10))
    for s in (-1, 1):
        # Hazard-orange roof plates with grip bars.
        flat(k.block(.190, .024, .215, .007), ORANGE, tr(.215 * s, top + .004, .040))
        for i in range(3):
            flat(k.bar(.140, .012, .016), BLACK, tr(.215 * s, top + .018, -.016 + i * .054))
        # Lifting eyes.
        b.add(vm.tube([(.375 * s, top - .02, -.035), (.375 * s, top + .050, -.025), (.375 * s, top + .068, .02), (.375 * s, top + .050, .065), (.375 * s, top - .02, .075)],
                      .015, 6), STEEL, f, at="_frame")
        # Exhaust stacks on the back corners, cut at a slant.
        t = tr(.350 * s, 1.30, -.235)
        b.add(vm.lathe([(.040, 0), (.052, .012), (.052, .180), (.044, .195), (.044, .330), (.034, .330), (.032, .290)], 12, cap1=False), JAMB, f, at="_frame", local=t)
        b.add(vm.band(.075, .115, .058, .058, 2, .010, 12), ORANGE, f, at="_frame", local=t)
        b.add(vm.cylinder(.034, .034, .004, 10), BLACK, f, at="_frame", local=t @ tr(0, .290, 0))


def back(b, f):
    add = lambda bm, role, local=None, **kw: b.add(bm, role, f, at="_frame", local=local, **kw)
    flat = lambda bm, role, local=None, **kw: add(bm, role, local, flat=True, **kw)
    turn = rot(y=180)
    # A raised hatch plate with the handwheel and its locking bars.
    hub = tr(0, .985, -.200) @ turn
    flat(k.plate(octagon(.560, .640, .09), .040, .010), PLATE, hub)
    add(vm.moved(vm.lathe([(.225, 0), (.225, .022), (.205, .034), (.175, .034), (.165, .020), (.0, .024)], 24, cap0=False), rot(x=90)), JAMB, hub @ tr(0, 0, .018))
    for i in range(8):
        a = i * 45 + 22.5
        if i % 2 == 0:
            flat(k.block(.046, .110, .034, .007), STEEL, hub @ rot(z=a) @ tr(0, .235, .034))
        bolt(b, f, "_frame", hub @ rot(z=a + 22.5) @ tr(0, .190, .052), .013)
    add(vm.moved(vm.torus(.142, .0175, 26, 7), rot(x=90)), ORANGE, hub @ tr(0, 0, .110))
    for i in range(5):
        add(vm.tube([(0, .024, .092), (0, .080, .088), (0, .140, .110)], .012, 6), ORANGE, hub @ rot(z=72 * i))
    add(vm.moved(vm.lathe([(.036, 0), (.036, .080), (.044, .084), (.044, .104), (.030, .112)], 12), rot(x=90)), STEEL, hub @ tr(0, 0, .020))

    # Two sealant tanks low on the back, strapped down, with a cross pipe.
    for s in (-1, 1):
        t = tr(.300 * s, .165, -.275)
        add(vm.lathe([(.040, 0), (.084, .030), (.084, .355), (.062, .400), (.030, .412), (.030, .440)], 16), BONE, t)
        for y in (.070, .270):
            add(vm.band(y, y + .034, .090, .090, 2, .014, 16), JAMB, t)
        add(vm.band(.165, .205, .0865, .0865, 2, .008, 16), ORANGE, t)
        add(vm.tube([(.300 * s, .600, -.275), (.300 * s, .650, -.270), (.300 * s, .680, -.200)], .018, 6), STEEL)
    add(vm.tube([(-.300, .215, -.200), (-.300, .150, -.215), (.300, .150, -.215), (.300, .215, -.200)], .018, 6), STEEL)

    # Climbing rungs between them, and a hazard board across the sill.
    for i in range(3):
        y = .270 + i * .130
        add(vm.tube([(-.125, y, -.195), (-.125, y, -.255), (-.105, y, -.268), (.105, y, -.268), (.125, y, -.255), (.125, y, -.195)], .013, 6), STEEL)
    flat(k.block(.640, .085, .030, .006), ORANGE, tr(0, .110, -.205))
    stripes(b, f, "_frame", tr(0, .110, -.220) @ turn, .56, .078, 6)
    # The frame's team mark: a light bar over the wheel.
    flat(k.block(.300, .030, .022, .005), "team", tr(0, 1.355, -.212), ao=False)

    # Slide rails for the arms on both sides, with stop blocks.
    for s in (-1, 1):
        flat(k.block(.024, .150, .330, .006), JAMB, tr(.424 * s, .850, .0))
        for y in (.795, .905):
            flat(k.bar(.018, .020, .320), STEEL, tr(.436 * s, y, .0))
        # A hose from the sealant tank round to the shoulder.
        add(vm.tube([(.360 * s, .560, -.250), (.440 * s, .620, -.235), (.470 * s, .720, -.180), (.452 * s, .800, -.120)], .017, 6), BLACK)


# ------------------------------------------------------------------ moving parts

def slats(b):
    """The louvered panel: a cut-corner frame, a backing, four glowing slats
    each under a steel eyelid."""
    n = b.bone("_slats")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, n, at="_slats", local=local, flat=True, **kw)
    cy = .262
    add(k.plate(octagon(.690, .680, .045), .026, .006), RUBBER, tr(0, cy, -.018))
    x, h, c = .335, .330, .050
    loop = [(x, cy - h + c), (x, cy + h - c), (x - c, cy + h), (-x + c, cy + h), (-x, cy + h - c), (-x, cy - h + c), (-x + c, cy - h), (x - c, cy - h)]
    add(k.sweep([(px, py, .006) for px, py in loop], (0, 0, 1), octagon(.052, .046, .012), close=True), PLATE)
    for i in range(4):
        y = i * .150 + .030
        add(k.block(.560, .078, .034, .010), SLAT, tr(0, y - .002, .016) @ rot(x=-26), ao=False)
        add(k.block(.590, .030, .036, .008), STEEL, tr(0, y + .066, .008) @ rot(x=18))
    # The back of the panel, seen when it swings open: a braced lock.
    for a in (-45, 45):
        add(k.block(.760, .046, .018, .005), STEEL, tr(0, cy, -.036) @ rot(z=a))
    for y in (cy - .295, cy + .295):
        add(k.block(.560, .050, .022, .006), PLATE, tr(0, y, -.036))
    b.add(vm.moved(vm.cylinder(.085, .072, .026, 14, .006), rot(x=-90)), ORANGE, n, at="_slats", local=tr(0, cy, -.034))
    # Two pull handles and corner bolts.
    for s in (-1, 1):
        for y in (cy - .245, cy + .245):
            bolt(b, n, "_slats", tr(.335 * s, y, .029), .013, BLACK)
        b.add(vm.tube([(.335 * s, cy - .075, .020), (.335 * s, cy - .068, .055), (.335 * s, cy + .068, .055), (.335 * s, cy + .075, .020)], .011, 6), ORANGE, n, at="_slats")


def sensor(b):
    n = b.bone("_sensor")
    add = lambda bm, role, local=None, **kw: b.add(bm, role, n, at="_sensor", local=local, **kw)
    # Telescoping mast, hidden in the door until the bar pops up.
    add(vm.lathe([(.034, -.53), (.034, -.33), (.029, -.32), (.029, -.14), (.024, -.13), (.024, .02)], 10), STEEL)
    add(vm.cylinder(.042, .036, .036, 12, .006), JAMB, tr(0, .004, 0))
    # The bar: a visor-shaped housing with one long lens.
    top = [(-.270, -.040), (.270, -.040), (.300, .000), (.255, .052), (-.255, .052), (-.300, .000)]
    add(vm.moved(k.plate(top, .088, .010), rot(x=90)), PLATE, tr(0, .084, 0), flat=True)
    add(k.block(.450, .034, .030, .007), "tint", tr(0, .086, .046), ao=False, flat=True)
    add(k.block(.480, .012, .040, .004), JAMB, tr(0, .110, .048), flat=True)
    add(k.block(.480, .012, .040, .004), JAMB, tr(0, .062, .048), flat=True)
    for s in (-1, 1):
        add(k.block(.060, .112, .118, .012), ORANGE, tr(.275 * s, .084, 0), flat=True)
        add(vm.moved(vm.lathe([(.030, 0), (.030, .012), (.022, .018)], 10), rot(z=-90 * s)), JAMB, tr(.304 * s, .084, 0))
        add(vm.tube([(.235 * s, .125, -.028), (.250 * s, .215, -.045), (.255 * s, .285, -.055)], .008, 5, [.011, .008, .006]), JAMB)
        add(vm.ellipsoid(.015, .015, .015, 8, 6), "core", tr(.255 * s, .292, -.056), ao=False)
    # Ridge lens on top: a rotating beacon's dome.
    add(vm.lathe([(.040, .126), (.040, .140), (.034, .162), (.016, .174)], 12), ORANGE)


def arm(b, i):
    """A piston on a shoulder drum, ending in a three-clawed clamp."""
    s = -1 if i == 0 else 1
    name = "_arms[%d]" % i
    a = b.bone(name)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, a, at=name, local=local, **kw)
    flat = lambda bm, role, local=None, **kw: add(bm, role, local, flat=True, **kw)
    # Shoulder drum along X, with an orange cover and a light ring.
    out = rot(z=-90 * s)
    add(vm.lathe([(.100, -.075), (.118, -.062), (.118, .070), (.106, .082)], 18), JAMB, out)
    add(vm.lathe([(.092, .078), (.092, .100), (.070, .116), (.0, .120)], 16, cap0=False), ORANGE, out)
    add(vm.torus(.099, .009, 20, 5), "team", out @ tr(0, .086, 0), ao=False)
    bolt(b, a, name, tr(.118 * s, 0, 0) @ rot(y=90 * s), .026)
    # A curved cover over the top of the drum.
    g = [[(lerp(-.070, .096, u / 4) * s, .134 * math.sin(math.radians(q)), .134 * math.cos(math.radians(q))) for q in range(20, 171, 25)] for u in range(5)]
    cover, inner = k.shell(g, .016)
    b.add(vm.merge(cover, inner), PLATE, a, at=name)
    for u in (0, 4):
        add(vm.tube(g[u], .010, 5), ORANGE)
    # Cylinder: an eight-sided sleeve in two steps, vents and a stripe.
    sec = lambda w: octagon(w, w, w * .27)
    flat(k.sweep([(0, 0, z) for z in (.080, .105, .285, .305)], (1, 0, 0), [sec(.150), sec(.186), sec(.186), sec(.150)]), PLATE)
    flat(k.sweep([(0, 0, .255), (0, 0, .322)], (1, 0, 0), sec(.198)), ORANGE)
    flat(k.sweep([(0, 0, .120), (0, 0, .140)], (1, 0, 0), sec(.198)), JAMB)
    for j in range(3):
        flat(k.bar(.070, .012, .016), BLACK, tr(0, .094, .165 + j * .028))
        flat(k.bar(.012, .070, .016), BLACK, tr(.094 * s, 0, .165 + j * .028))
    # Rod, glow rings and two guide rods.
    along = rot(x=90)
    add(vm.cylinder(.046, .046, .170, 12), STEEL, tr(0, 0, .310) @ along)
    for z in (.350, .400):
        add(vm.torus(.049, .012, 14, 5), "tint", tr(0, 0, z) @ along, ao=False)
    for sx in (-1, 1):
        add(vm.cylinder(.013, .013, .190, 7), STEEL, tr(.070 * sx, -.030, .290) @ along)
    # Clamp: a thick palm, a rubber face and three hooked claws.
    flat(k.sweep([(0, 0, z) for z in (.445, .465, .510, .525)], (1, 0, 0), [sec(.170), sec(.236), sec(.236), sec(.200)]), JAMB)
    flat(k.block(.140, .140, .026, .010), RUBBER, tr(0, 0, .530))
    for j in range(3):
        flat(k.bar(.120, .014, .012), JAMB, tr(0, -.040 + j * .040, .546))
    claw = [(.082, .440), (.146, .462), (.162, .530), (.146, .590), (.096, .628), (.086, .612), (.112, .566), (.104, .520), (.074, .500)]
    for deg in (-42, 42, 180):
        # Outline in (out, forward); the claw stands on the palm's rim.
        m = rot(z=deg) @ vm.Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
        flat(k.plate(claw, .062, .008), ORANGE, m)
        bolt(b, a, name, rot(z=deg) @ tr(0, .152, .497) @ rot(x=-90), .015)


def leg(b, i):
    s = -1 if i == 0 else 1
    name = "_legs[%d]" % i
    n = b.bone(name)
    add = lambda bm, role, local=None, **kw: b.add(bm, role, n, at=name, local=local, **kw)
    flat = lambda bm, role, local=None, **kw: add(bm, role, local, flat=True, **kw)
    # Hip drum along X.
    add(vm.lathe([(.090, -.105), (.104, -.092), (.104, .098), (.090, .112)], 16), JAMB, tr(0, -.045, 0) @ rot(z=-90 * s))
    add(vm.lathe([(.066, .106), (.066, .124), (.048, .132)], 12, cap0=False), ORANGE, tr(0, -.045, 0) @ rot(z=-90 * s))
    # Thigh block over a bellows and a thick ram.
    o = lambda w, d: k.chamfered(w, d, min(w, d) * .24)
    flat(k.sweep([(0, y, .0) for y in (-.060, -.090, -.210, -.240)], (1, 0, 0), [o(.180, .200), o(.220, .240), o(.206, .226), o(.170, .190)]), PLATE)
    rings = []
    for j in range(5):
        y = -.225 - j * .036
        rings += [(y, .066, .070, 2.2), (y - .018, .086, .090, 2.2)]
    add(vm.loft(rings, 14, cap0=None, cap1=None), RUBBER)
    # Shin plate in front, standing on the foot.
    shin = [(-.082, -.075), (.082, -.075), (.098, .020), (.070, .092), (-.070, .092), (-.098, .020)]
    flat(k.plate(shin, .034, .008), ORANGE, tr(0, -.318, .128) @ rot(x=-10))
    stripes(b, n, name, tr(0, -.330, .147) @ rot(x=-10), .125, .060, 2, .008)
    # Rams at the back and outside.
    for x in (-.052, .052):
        add(vm.cylinder(.022, .022, .110, 8), JAMB, tr(x, -.330, -.112))
        add(vm.cylinder(.013, .013, .240, 7), STEEL, tr(x, -.440, -.112))
    # Foot: a stepped block, three toes with orange caps, a heel.
    flat(k.block(.250, .062, .300, .014, (.82, .80)), JAMB, tr(0, -.425, .010))
    flat(k.block(.300, .030, .350, .008), PLATE, tr(0, -.462, .010))
    for x, z in ((-.102, .215), (0, .238), (.102, .215)):
        flat(k.block(.090, .058, .130, .012, (.82, .78)), JAMB, tr(x, -.450, z - .025))
        flat(k.block(.092, .050, .058, .010, (.80, .62)), ORANGE, tr(x, -.455, z + .042))
    flat(k.block(.170, .058, .075, .012, (.85, .7)), JAMB, tr(0, -.450, -.190))
    flat(k.block(.310, .022, .365, .006), BLACK, tr(0, -.489, .010))
    for x, z in ((-.102, .215), (0, .238), (.102, .215)):
        flat(k.bar(.086, .020, .150), BLACK, tr(x, -.489, z - .005))


def hanging(b):
    """Rubber door-seal strips between the legs, and the inspection tags."""
    for name, s in (("_strips_f", 1), ("_strips_b", -1)):
        n = b.bone(name)
        b.add(k.block(.270, .034, .030, .006), STEEL, n, at=name, local=tr(0, -.004, 0), flat=True)
        for j in range(3):
            x = (j - 1) * .086
            ln = (.215, .245, .205)[j]
            rows = [[(x + lerp(-.040, .040, u / 2), -.012 - ln * t / 4, s * (.004 + .014 * math.sin(t / 4 * 2.6 + j)) + (.004 if u == 1 else 0) * s) for t in range(5)] for u in range(3)]
            out, inn = k.shell(rows, .010)
            b.add(vm.merge(out, inn), RUBBER, n, at=name)
            b.add(k.block(.082, .036, .018, .004), ORANGE, n, at=name, local=tr(x, -.004 - ln, s * (.004 + .014 * math.sin(2.6 + j))), flat=True)
    n = b.bone("_tags")
    at = "_tags"
    b.add(vm.tube([(-.030, .010, 0), (.004, .012, 0), (.010, -.012, 0), (-.006, -.022, 0)], .008, 5), STEEL, n, at=at)
    for j in range(4):
        q = tr(.004, -.030 - j * .026, 0) @ rot(y=90 * (j % 2)) @ rot(x=90)
        b.add(vm.moved(vm.torus(.013, .0048, 8, 4), vm.scl(.75, 1, 1.25)), "accent", n, at=at, local=q)
    tag = [(-.030, -.085), (.030, -.085), (.030, .0), (.014, .020), (-.014, .020), (-.030, .0)]
    for j, (role, a) in enumerate((("rgb:4F9A6A+ink", -16), (BONE, 3), (ORANGE, 20))):
        q = tr(.006 + j * .010, -.140, 0) @ rot(x=a) @ rot(y=90)
        b.add(k.plate(tag, .007, 0), role, n, at=at, local=q, flat=True)
        for r in range(2):
            b.add(k.bar(.040, .008, .010), BLACK, n, at=at, local=q @ tr(0, -.030 - r * .022, 0), flat=True)


def build(b: vm.Build):
    f = b.bone("_frame")
    door(b, f)
    well(b, f)
    cockpit(b, f)
    roof(b, f)
    back(b, f)
    slats(b)
    sensor(b)
    for i in range(2):
        arm(b, i)
        leg(b, i)
    hanging(b)
