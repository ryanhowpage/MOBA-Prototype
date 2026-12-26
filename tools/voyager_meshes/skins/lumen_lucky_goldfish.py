"""Lucky Goldfish (Deep Space): Lumen.

The drone's round hull becomes a goldfish: the big eye keeps its bezel, and
behind the team light the body is scaled, orange over cream, and runs into a
double veil tail that swims on its own pivot (_tail). Side fins ride the old
vanes, belly fins the old tool arms, the sail its own (_dorsal). The nanites
are three small gold fish.
"""

import math

import vm
from skinkit import Skin
from skins import _sea_life as sea
from vm import Vector, lerp, rot, smoothstep, tr
from voyagers import o6kit as k

ORANGE, DEEP, GOLD, CREAM = "FF7A22", "E8520E", "FFB03A", "FFE9C4"
VEIL = ["E84A08", "FF7414", "FF9A30", "FFC670"]
RAY = "FFDC9A"
GILT = "F6BE3C"

# The body behind the eye, (z, radius) from the team band to the tail's root.
BODY = [(.03, .372), (-.06, .378), (-.15, .366), (-.24, .334), (-.33, .280), (-.42, .212), (-.50, .152), (-.57, .108), (-.62, .082)]


def girth(z):
    for (a, r), (b, q) in zip(BODY, BODY[1:]):
        if a >= z >= b:
            return lerp(r, q, smoothstep(0, 1, (a - z) / (a - b)) * .5 + .5 * (a - z) / (a - b))
    return BODY[-1][1]


def around(a, z, lift=0.0):
    """A point on the body at angle a (0 up, 90 its left) and its normal."""
    r = girth(z)
    slope = (girth(z + .02) - girth(z - .02)) / .04
    d = Vector((math.sin(a), math.cos(a), 0))
    n = Vector((d.x, d.y, -slope)).normalized()
    return Vector((d.x * r, d.y * r - .10 * smoothstep(-.2, -.7, z) * 0, z)) + n * lift, n


def tones(a, z):
    """Scale colors: orange back, cream belly, one white saddle."""
    up = math.cos(a) + .18 * math.sin(z * 21) + .10 * math.sin(a * 5)
    if -.27 < z < -.10 and up > .35 and abs(math.sin(a) - .25) < .55:
        return ("FFD9A0", "FFF3DC")
    if up < -.42:
        return ("F7C98A", CREAM)
    if up < -.10:
        return ("F08A34", "FFC878")
    return (DEEP, "FF9434")


def body(s):
    paint = lambda co: sea.blend(sea.rgb("C8480E"), sea.rgb("E8C090"), smoothstep(.10, -.25, co.y))
    ring = vm.lathe([(r - .012, -z) for z, r in BODY], 26, True, True)
    sea.put(s, "_drone", ring, paint, local=rot(x=-90), ink=True)
    spots, z, row = [], -.045, 0
    while z > -.585:
        r = girth(z)
        n = max(9, round(2 * math.pi * r / .098))
        for i in range(n):
            a = 2 * math.pi * (i + .5 * (row % 2)) / n
            p, nr = around(a, z, .002)
            spots.append((p, nr, Vector((0, 0, -1)), tones(a, z)))
        z -= .058
        row += 1
    bm, paint = sea.scales(spots, lambda p: .118 * lerp(1.0, .62, smoothstep(-.35, -.62, p.z)), DEEP, ORANGE, lift=.20)
    sea.put(s, "_drone", bm, paint, ink=False)


def face(s):
    # Round pink lips on a short muzzle, under the eye.
    sea.put(s, "_mouth", vm.lathe([(.108, -.10), (.100, -.03), (.082, .012), (.060, .024)], 18), "FFB066", local=rot(x=90))
    sea.put(s, "_mouth", vm.torus(.054, .027, 20, 8), lambda co: sea.blend(sea.rgb("F0707E"), sea.rgb("FFB4B4"), smoothstep(-.01, .03, co.y)), local=tr(0, 0, .030) @ rot(x=90))
    sea.put(s, "_mouth", vm.ellipsoid(.044, .044, .012, 12, 6), "5A1420", local=tr(0, 0, .024), ink=False)
    # Blushing cheeks, and a gill cover behind each.
    for q in (-1, 1):
        d = Vector((.66 * q, -.36, .66)).normalized()
        sea.put(s, "_drone", vm.ellipsoid(.046, .032, .010, 12, 5), "FF9C9C", local=k.place(d * .404, d), ink=False)
        pts = []
        for i in range(8):
            a = math.radians(lerp(46, 128, i / 7)) * q
            p, n = around(a, -.018 - .055 * math.sin(math.pi * i / 7), .016)
            pts.append(p)
        sea.put(s, "_drone", vm.tube(pts, .016, 6, [.006, .014, .018, .020, .020, .018, .014, .006]), "FFE2B4")


def crown(s):
    """A small gold crown, tipped with pearls, worn a little to one side."""
    n, pts_in, pts_out = 5, [], []
    cols = []
    for i in range(n * 4 + 1):
        a = 2 * math.pi * i / (n * 4)
        peak = (.5 + .5 * math.cos(a * n)) ** 1.6
        col = []
        for t in (0, .35, .7, 1):
            y = lerp(0, lerp(.058, .142, peak), t)
            r = .098 + .20 * y
            col.append((math.sin(a) * r, y, math.cos(a) * r))
        cols.append(col)
    out, lining = k.shell(cols, .012)
    sea.put(s, "_crown", out, GILT, metal=True)
    sea.put(s, "_crown", lining, "C98A1C", ink=False)
    sea.put(s, "_crown", vm.torus(.103, .015, 24, 6), "FFD66A", metal=True, local=tr(0, .006, 0))
    sea.put(s, "_crown", vm.ellipsoid(.092, .050, .092, 14, 6), "E05A86", ink=False, local=tr(0, .012, 0))
    for i in range(n):
        a = 2 * math.pi * i / n
        r = .098 + .20 * .142
        sea.put(s, "_crown", vm.ellipsoid(.021, .021, .021, 10, 6), "FFF6EA", local=tr(math.sin(a) * r, .150, math.cos(a) * r), ink=False)
        a += math.pi / n
        s.on("_crown").add(vm.ellipsoid(.013, .016, .007, 8, 4), "7AE8FFg", local=k.place((math.sin(a) * .114, .030, math.cos(a) * .114), (math.sin(a), 0, math.cos(a))))


def fins(s):
    # Side fins: wide, soft, swept back and a little down.
    for i in range(2):
        q = 1.0 if s.b.mat("_fins[%d]" % i).translation.x > 0 else -1.0
        rays = sea.fan((-.01, -.03, 0), (.90, -.16, -.42), (.10, .62, .70), lambda u: .42 - .05 * u - .08 * u * u, 48, 7, .045)
        bm, paint = sea.fin(rays, VEIL, curl=(0, -.09, -.03), ruffle=.016, spine=RAY)
        sea.put(s, "_fins[%d]" % i, *((bm, paint) if q > 0 else sea.mirrored(bm, paint)))
        sea.put(s, "_fins[%d]" % i, vm.ellipsoid(.030, .058, .050, 12, 7), ORANGE, local=tr(.004 * q, -.03, 0))
    # Belly fins, on the tool arms' pivots.
    for name, q in (("_tool_l", 1), ("_tool_r", -1)):
        rays = sea.fan((-.03, -.06, -.02), (.34, -.80, -.36), (.0, .25, -1), lambda u: .27 - .05 * u * u + .04 * u, 38, 6, .035)
        bm, paint = sea.fin(rays, VEIL, curl=(.03, -.01, -.07), ruffle=.010, spine=RAY)
        sea.put(s, name, *((bm, paint) if q > 0 else sea.mirrored(bm, paint)))
    # The sail along its back.
    rays, n = [], 9
    for i in range(n):
        u = i / (n - 1)
        z = lerp(-.05, -.42, u)
        p, _ = around(0, z, -.012)
        h = .36 * math.sin(math.pi * lerp(.22, .92, u)) ** .8
        p -= Vector((0, .33, -.10))
        rays.append((p, p + Vector((0, h, -.13 - .16 * u))))
    bm, paint = sea.fin(rays, VEIL, ruffle=.012, spine=RAY, curl=(0, -.02, -.05))
    sea.put(s, "_dorsal", bm, paint)


def tail(s):
    """Two pairs of trailing lobes, like a fancy goldfish's."""
    at = "_tail"
    sea.put(s, at, vm.ellipsoid(.080, .086, .070, 12, 7), "FF8A30")
    for q in (-1, 1):
        for up, ln, tilt, w in ((1, .52, 24, .34), (-1, .46, -30, .32)):
            out = Vector((.40 * q, math.sin(math.radians(tilt)) * 1.0, -1.0))
            rays = sea.fan((.016 * q, .022 * up, -.02), out, (.10 * q, 1, .25 * up), lambda u, ln=ln, up=up: ln * (1 + .16 * u * up - .10 * u * u), 30, 7, .034)
            bm, paint = sea.fin(rays, VEIL, curl=(.05 * q, -.10, .02), nv=6, ruffle=.026, spine=RAY)
            sea.put(s, at, bm, paint)


def small_fish(s):
    """The nanites: gold fish the size of a thumb, swimming the ring."""
    for i in range(3):
        at, m = "_motes[%d]" % i, tr(.60, 0, 0) @ rot(z=10)
        s.on(at).add(vm.ellipsoid(.030, .036, .062, 10, 7), "FFC24Ag", local=m)
        for q in (-1, 1):
            sea.put(s, at, vm.ellipsoid(.011, .011, .011, 7, 4), "2A1408", local=m @ tr(.024 * q, .010, -.036), ink=False)
        rays = sea.fan((0, 0, .050), (0, 0, 1), (0, 1, 0), lambda u: .070 + .035 * abs(u), 44, 5, .010)
        bm, paint = sea.fin(rays, ["FFA024", "FFE7B0"], nv=3, thick=.005, ridge=.002)
        sea.put(s, at, bm, paint, local=m)
        rays = sea.fan((0, .030, .010), (0, .9, .5), (0, 0, 1), .050, 34, 4, .022)
        bm, paint = sea.fin(rays, ["FFA024", "FFE7B0"], nv=3, thick=.005, ridge=.002)
        sea.put(s, at, bm, paint, local=m)


def water_ring(s):
    """The halo runs with water: beads and bubbles caught on it."""
    at = "1/9/0"
    for i in range(26):
        a = 2 * math.pi * i / 26 + .13 * math.sin(i * 2.7)
        r = (.012, .020, .015, .030, .013, .024)[i % 6]
        m = tr(math.cos(a) * (.685 + .012 * math.sin(i * 1.9)), .018 * math.sin(i * 2.3), math.sin(a) * .685)
        s.on(at).add(vm.ellipsoid(r, r, r, 10, 6), "BFF4FFg" if i % 3 else "FFFFFFg", local=m)


def ticket(s):
    """The fairground ticket it was won with, on a string."""
    at = "_tag"
    sea.put(s, at, vm.tube([(0, .02, 0), (-.006, -.03, 0), (0, -.066, .004)], .005, 5), "FFF0D2", ink=False)
    m = tr(0, -.125, .004) @ rot(y=-52, z=6)
    notch = [(-.044, -.062), (-.016, -.062), (0, -.050), (.016, -.062), (.044, -.062), (.044, .062), (.016, .062), (0, .050), (-.016, .062), (-.044, .062)]
    sea.put(s, at, k.plate(notch, .010, .002), "FF8FB0", local=m, flat=True)
    for z in (1, -1):
        bm, _ = sea.starfish(.028, arms=5, h=.10)
        sea.put(s, at, bm, "FFF6EA", ink=False, local=m @ rot(y=0 if z > 0 else 180) @ tr(0, 0, .005))


def build(b):
    s = Skin(b, __file__)
    # The rear hull plates, crosses, vents and stamp go; the eye, the face
    # plates and the team band stay.
    face_plates = lambda p: False if ("hull" in p["by"] and p["node"] == "_drone" and p["i"] >= 11) else None
    s.body(drop=["back", "vanes", "antenna", "tag", "arm", "halo", "motes"], change=face_plates)
    body(s)
    face(s)
    crown(s)
    fins(s)
    tail(s)
    small_fish(s)
    water_ring(s)
    ticket(s)
