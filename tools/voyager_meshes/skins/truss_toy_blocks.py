"""Toy Blocks (Deep Space): Truss, built out of studded toy bricks.

The hull is laid brick by brick in nine courses, with a dark hole where the
eye sits. His skirt plates are brick panels, his arms bent like a toy
figure's, and the girder on his back is a tower of four loose bricks, each on
its own pivot.
"""

import math
import random

import vm
from skinkit import Skin
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k
from voyagers import truss as t

RED, YELLOW, BLUE, GREEN, NAVY, WHITE = "E0352D", "FFCB2E", "2A66D9", "2FA24C", "1D2A4A", "F4F1E8"
GREY = "8C98AC"

U, H = .100, .082  # one stud's width and one brick's height on the hull


def stud(r, h, segs=10):
    return vm.cylinder(r, r * .94, h, segs, r * .14)


def brick(p, n, d, u, h, color, m, studs=True, lit=None):
    """A brick of n by d studs, standing on y 0. `lit` names other studs' role."""
    p.add(k.block(n * u - u * .035, h - u * .03, d * u - u * .035, u * .055), color, m @ tr(0, h / 2, 0), flat=True)
    if studs:
        for i in range(n):
            for j in range(d):
                at = m @ tr((i - (n - 1) / 2) * u, h - u * .02, (j - (d - 1) / 2) * u)
                p.add(stud(u * .30, u * .20), lit(i, j) if lit is not None and lit(i, j) else color, at)


def under(p, n, d, u, color, m):
    """What shows when a loose brick tips over: a dark hollow and its tubes."""
    p.add(k.bar(n * u - u * .30, .004, d * u - u * .30), NAVY + "n", m @ tr(0, -.0005, 0))
    for i in range(n - 1):
        p.add(vm.torus(u * .26, u * .055, 12, 4), color + "n", m @ tr((i - (n - 2) / 2) * u, -.002, 0))


# ------------------------------------------------------------------ hull

def hull(s):
    p = s.on("_hull")
    p.add(vm.ellipsoid(.33, .30, .33, 18, 10), "141B30n")
    rng = random.Random(4)
    cells, half = {}, 5
    for j in range(9):
        y = (j - 4) * H
        r = .435 * math.sqrt(max(0.0, 1 - (y / .405) ** 2))
        for i in range(-half, half):
            for q in range(-half, half):
                x, z = (i + .5) * U, (q + .5) * U
                if math.hypot(x, z) > r + .012:
                    continue
                if z > .10 and math.hypot(x, y - .06) < .225:
                    continue  # the eye
                cells[(i, j, q)] = True

    def color(i, j, q):
        if j == 4:
            return "team" if (i + q) % 4 < 2 and math.hypot(i + .5, q + .5) > 3.4 else NAVY
        if j > 4:
            if i in (-1, 0):
                return YELLOW
            return GREEN if i < -1 and q < -1 else RED
        return NAVY if j == 0 else BLUE
    beside = ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1), (0, 1, 0), (0, -1, 0))
    seen = {c for c in cells if any((c[0] + a, c[1] + e, c[2] + g) not in cells for a, e, g in beside)}
    left = set(seen)
    for c in sorted(seen, key=lambda c: (c[1], c[2] if c[1] % 2 else c[0], c[0] if c[1] % 2 else c[2])):
        if c not in left:
            continue
        i, j, q = c
        paint = color(*c)
        step = (1, 0) if j % 2 else (0, 1)
        n, most = 1, rng.choice((2, 2, 3, 4))
        while n < most:
            e = (i + step[0] * n, j, q + step[1] * n)
            if e not in left or color(*e) != paint:
                break
            n += 1
        left -= {(i + step[0] * a, j, q + step[1] * a) for a in range(n)}
        x, z = (i + .5 + step[0] * (n - 1) / 2) * U, (q + .5 + step[1] * (n - 1) / 2) * U
        size = (n * U - .003, U - .003) if step[0] else (U - .003, n * U - .003)
        p.add(k.block(size[0], H - .002, size[1], .006), paint, tr(x, (j - 4) * H, z), flat=True)
    for i, j, q in seen:
        if (i, j + 1, q) in cells or j < 4:
            continue
        paint = color(i, j, q)
        # Lit studs down both sides of the crest show his team from above.
        if j > 4 and i in (-1, 0) and q % 2 == 0:
            paint = "team"
        p.add(stud(.031, .024), NAVY if paint == "team" and j == 4 else paint, tr((i + .5) * U, (j - 3.5) * H - .001, (q + .5) * U))
    # The round brick under the beacon.
    q, n = t.surf((.18, .36, -.15), .0)
    p.add(vm.cylinder(.072, .072, .060, 16, .006), NAVY, k.place(q, n) @ rot(x=90) @ tr(0, -.022, 0))


def plates(s):
    for i in range(4):
        p = s.on("_plates[%d]" % i)
        for x, n, paint in ((-.150, 1, RED), (.150, 1, RED)):
            brick(p, n, 1, U, H, paint, tr(x, -.176, .418))
        p.add(k.block(.196, H - .003, U - .006, .008), "var:_amber_mat", tr(0, -.135, .416), flat=True)
        for x in (-.05, .05):
            p.add(stud(.031, .024), WHITE, tr(x, -.135, .466) @ rot(x=90) @ tr(0, -.004, 0))
        p.add(k.block(.296, H - .003, U, .007), YELLOW, tr(0, -.217, .388), flat=True)
        for x in (-.10, 0, .10):
            p.add(stud(.029, .022), YELLOW, tr(x, -.217, .436) @ rot(x=90))
        p.add(k.block(.196, H - .003, U, .007), RED, tr(0, -.299, .318), flat=True)


# ------------------------------------------------------------------ the tower

def digits(p, text, m, size, color):
    c, w = size, size * .30
    bars = {"a": (0, c, 0), "g": (0, 0, 0), "d": (0, -c, 0), "f": (-c * .5, c * .5, 1), "b": (c * .5, c * .5, 1), "e": (-c * .5, -c * .5, 1), "c": (c * .5, -c * .5, 1)}
    for i, ch in enumerate(text):
        x0 = (i - (len(text) - 1) / 2) * c * 1.9
        for seg in t.DIGITS[ch]:
            x, y, up = bars[seg]
            p.add(k.bar(w, c * 1.1, .004) if up else k.bar(c * 1.1, w, .004), color, m @ tr(x0 + x, y, 0))


def tower(s):
    u, h = .140, .172
    rows = ((-.02, 3, YELLOW, 4), (-.06, 3, GREEN, -5), (.02, 3, BLUE, 3), (-.03, 2, RED, -8))
    for i, (x, n, paint, turn) in enumerate(rows):
        p = s.on("_blocks[%d]" % i)
        m = tr(x, .014, 0) @ rot(y=turn)
        lit = (lambda a, b: "team") if i == 3 else (lambda a, b: "team" if a == 0 else None)
        brick(p, n, 2, u, h, paint, m, True, lit)
        under(p, n, 2, u, paint, m)
        z = u - .0005
        if i == 2:
            for back in (0, 180):
                digits(p, "04", m @ rot(y=back) @ tr(0, h / 2, z), .034, WHITE + "n")
        elif i == 1:
            # A window brick: a white frame and glass that glows.
            for back in (0, 180):
                q = m @ rot(y=back) @ tr(.070, h / 2, z)
                p.add(k.block(.130, .112, .016, .004), WHITE, q, flat=True)
                for e in (-1, 1):
                    p.add(k.bar(.046, .086, .004), "var:_amber_mat", q @ tr(.028 * e, 0, .009))
        elif i == 3:
            p.add(k.block(.20, .040, .012, .003), "team", m @ tr(0, h * .5, z), flat=True)
            p.add(k.block(.20, .040, .012, .003), "team", m @ tr(0, h * .5, -z), flat=True)
    p = s.on("_frame")
    p.add(k.block(.34, .030, .22, .006), GREY, tr(-.01, .078, -.10), flat=True)


# ------------------------------------------------------------------ arms

def arms(s):
    for name, e in (("_claw", -1), ("_driver", 1)):
        p = s.on(name)
        path = [Vector((x * e, y, z)) for x, y, z in ((.010, .010, 0), (.050, -.004, .002), (.070, -.050, .012), (.072, -.105, .040), (.068, -.150, .095), (.064, -.174, .160), (.062, -.180, .212))]
        paint = RED if e < 0 else BLUE
        p.add(vm.tube(path, .045, 12, [.060, .064, .060, .054, .050, .046, .044]), paint)
        p.add(stud(.036, .024, 12), YELLOW, tr(.108 * e, -.020, .004) @ rot(z=-90 * e) @ tr(0, .012, 0))
        p.add(vm.torus(.046, .0115, 16, 5), "team", tr(.062 * e, -.180, .206) @ rot(x=90))
        w = tr(.062 * e, -.180, .215)
        if e < 0:
            # A toy figure's hand: an open ring on a peg.
            p.add(vm.cylinder(.030, .030, .050, 12), YELLOW, w @ rot(x=90) @ tr(0, -.002, 0))
            arc = [math.radians(a) for a in range(38, 323, 19)]
            p.add(k.sweep([(math.sin(a) * .066, 0, .104 + math.cos(a) * .066) for a in arc], (0, 1, 0), k.chamfered(.078, .030, .008)), YELLOW, w, flat=True)
        else:
            # The rivet driver: a brick, a barrel of round bricks, a lit tip.
            brick(p, 2, 1, .070, .100, YELLOW, w @ tr(0, -.050, .062) @ rot(y=0))
            p.add(k.block(.136, .096, .064, .006), RED, w @ tr(0, 0, .122), flat=True)
            for j, paint in enumerate((GREY, WHITE, GREY)):
                p.add(vm.moved(vm.cylinder(.056, .056, .036, 16, .005), rot(x=90)), paint, w @ tr(0, 0, .152 + .036 * j))
            p.add(vm.moved(vm.cylinder(.040, .034, .036, 14, .004), rot(x=90)), YELLOW, w @ tr(0, 0, .258))
            for j in (-1, 1):
                p.add(vm.moved(vm.cylinder(.030, .030, .070, 12, .004), rot(x=90)), GREEN, w @ tr(.034 * j, -.078, .066))
    # Three little bricks on the ring at his side, for the crew he lost.
    p = s.on("_tags")
    for i, paint in enumerate((GREEN, YELLOW, BLUE)):
        m = rot(x=26 - 24 * i) @ tr(-.012 + .012 * i, -.105, 0)
        p.add(k.bar(.008, .040, .008), GREY + "n", m @ tr(0, .066, 0))
        brick(p, 1, 1, .044, .036, paint, m)


def build(b):
    s = Skin(b, __file__)
    s.body(drop=["hull", *range(132, 143), *range(144, 155), *range(156, 167), *range(168, 179), 217, 220, *range(223, 277), *range(278, 287),
                 *range(288, 297), *range(297, 309), *range(312, 321), *range(321, 326), *range(327, 334)])
    s.draft(only=(36, 37, 38))
    hull(s)
    plates(s)
    tower(s)
    arms(s)
