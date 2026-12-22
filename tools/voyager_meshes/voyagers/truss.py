"""Truss, Mage (Halcyon): the last construction drone still on shift.

Made by Opus 5.6 (Dec 2026): a round work drone built like a hard hat with an
eye. White shell plates over a dark core, an amber ribbed crest with black
chevrons from brow to back, one plate swapped for a teal patch with a rough
weld; a camera eye in a deep socket with shutter blades and a flip-up welding
shade; a steel bumper with team lights round the waist and a speaker under
the eye that hums his work-shift tone. Four heavy skirt plates on pistons
(they burst out on Blast Wall) hide three thruster bells. On his back the
folding lattice girder with a pulley and crane hook; the left hand is a
welding claw, the right a rivet driver with a bolt drum. His lost crew's tool
tags hang from the bumper.
"""

import math

import bmesh
import vm
from vm import Matrix, Vector, lerp, rot, tr
from voyagers import o6kit as k

R, RY = .42, .386
WHITE, STEEL, DARK, AMBER, TEAL = "hull+ink", "paint2+ink", "trim+ink", "rgb:FFB21E+ink", "tint+ink"
BRIGHT = "rgb:C9D0D3+metal+ink"
PIT = "rgb:17191C"
HOSE = "rgb:D9612B+ink"
LAMP, EYE, JET = "var:_amber_mat", "var:_lens_mat", "var:_thrust_mat"


# ------------------------------------------------------------------ the hull's surface

def surf(d, lift=0.0):
    """Where direction `d` meets the hull, and the normal there."""
    d = Vector(d).normalized()
    p = d / math.sqrt((d.x / R) ** 2 + (d.y / RY) ** 2 + (d.z / R) ** 2)
    n = Vector((p.x / R ** 2, p.y / RY ** 2, p.z / R ** 2)).normalized()
    return p + n * lift, n


def crown(lat, phi, lift=0.0):
    """Hard-hat coordinates: `lat` out from the middle toward his side,
    `phi` from the front (0) over the top (90) to the back (180)."""
    a, f = math.radians(lat), math.radians(phi)
    return surf((math.sin(a), math.cos(a) * math.sin(f), math.cos(a) * math.cos(f)), lift)


def globe(yaw, pitch, lift=0.0):
    a, q = math.radians(yaw), math.radians(pitch)
    return surf((math.sin(a) * math.cos(q), math.sin(q), math.cos(a) * math.cos(q)), lift)


def panel(at, u0, u1, v0, v1, lift, thick, nu=8, nv=6, edge=.05, cut=.12, bulge=0.0):
    """A thick shell plate lying on the hull: `at` is crown or globe, its
    rim bevelled and its corners cut."""
    us = [0, edge] + [lerp(edge, 1 - edge, i / nu) for i in range(1, nu)] + [1 - edge, 1]
    e = edge * abs(u1 - u0) / max(abs(v1 - v0), 1e-6)
    vs = [0, e] + [lerp(e, 1 - e, i / nv) for i in range(1, nv)] + [1 - e, 1]
    bm = bmesh.new()
    grid = []
    for i, u in enumerate(us):
        col = []
        for j, v in enumerate(vs):
            rim = i in (0, len(us) - 1) or j in (0, len(vs) - 1)
            c = cut if j in (0, len(vs) - 1) else cut * .45 if j in (1, len(vs) - 2) else 0.0
            w = c + (1 - 2 * c) * u
            up = lift - (.010 if rim else 0) + bulge * 16 * u * (1 - u) * v * (1 - v)
            col.append(bm.verts.new(at(lerp(u0, u1, w), lerp(v0, v1, v), up)[0]))
        grid.append(col)
    faces = []
    for i in range(len(us) - 1):
        for j in range(len(vs) - 1):
            faces.append(bm.faces.new((grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1])))
    n, m = len(us), len(vs)
    loop = [(i, 0) for i in range(n)] + [(n - 1, j) for j in range(1, m)] + [(i, m - 1) for i in range(n - 2, -1, -1)] + [(0, j) for j in range(m - 2, 0, -1)]
    low = [bm.verts.new(grid[i][j].co - surf(grid[i][j].co)[1] * thick) for i, j in loop]
    for q in range(len(loop)):
        r = (q + 1) % len(loop)
        (i0, j0), (i1, j1) = loop[q], loop[r]
        bm.faces.new((grid[i1][j1], grid[i0][j0], low[q], low[r]))
    bm.normal_update()
    f = faces[len(faces) // 2]
    if f.normal.dot(f.calc_center_median()) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    return bm


def bolt(b, bone, at, p, n, r=.013, role="accent"):
    b.add(vm.cylinder(r, r * .8, r * .7, 6), role, bone, at=at, local=k.place(p, n) @ rot(x=90), flat=True)


def ring(profile, segs=28):
    """A closed ring spun round +Z from (radius, z) points."""
    bm = bmesh.new()
    loops = [[bm.verts.new((r * math.sin(2 * math.pi * i / segs), r * math.cos(2 * math.pi * i / segs), z)) for r, z in profile] for i in range(segs)]
    for a, c in zip(loops, loops[1:] + loops[:1]):
        for i in range(len(profile)):
            j = (i + 1) % len(profile)
            bm.faces.new((a[i], a[j], c[j], c[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def rod(a, c, r, segs=6):
    return vm.tube([a, c], r, segs)


# ------------------------------------------------------------------ body

DIGITS = {"0": "abcdef", "4": "bcfg"}


def stencil(b, h, text, spot, size, role=PIT):
    """Painted unit number, cut like a stencil."""
    s, t = size, size * .24
    bars = {"a": (0, s, 0), "g": (0, 0, 0), "d": (0, -s, 0), "f": (-s * .5, s * .5, 1), "b": (s * .5, s * .5, 1), "e": (-s * .5, -s * .5, 1), "c": (s * .5, -s * .5, 1)}
    for i, ch in enumerate(text):
        x0 = (i - (len(text) - 1) / 2) * s * 1.75
        for seg in DIGITS[ch]:
            x, y, up = bars[seg]
            b.add(k.bar(t, s * .82, .004) if up else k.bar(s * .82, t, .004), role, h, at="_hull", local=spot @ tr(x0 + x, y, 0), ao=False)


def hull(b):
    h = b.bone("_hull")
    # Dark core seen in the seams, and the steel bowl underneath.
    b.add(vm.ellipsoid(R - .012, RY - .012, R - .012, 30, 16), PIT, h, at="_hull")
    b.add(vm.lathe([(.300, -.262), (.315, -.285), (.290, -.318), (.240, -.350), (.120, -.372), (.0, -.375)], 28, cap0=False, cap1=False), STEEL, h, at="_hull")
    # Shell plates: a front and a back pair on each side of the crest.
    for s in (-1, 1):
        dent = crown(-30, 118, .02)[0]
        for lat, phi, patch in (((12.5, 42), (23, 86), 0), ((12.5, 42), (90, 146), 0), ((45, 74), (14, 88), 0), ((45, 74), (92, 166), s < 0)):
            p = panel(crown, lat[0] * s, lat[1] * s, phi[0], phi[1], .020, .026, 6, 7, .055, .07)
            if s < 0 and phi[0] == 90:
                vm.deform(p, lambda co: co - co.normalized() * .034 * (1 - vm.smoothstep(.02, .095, (co - dent).length)))
            b.add(p, TEAL if patch else WHITE, h, at="_hull")
            for la, ph in ((lat[0] + 4.5, phi[0] + 7), (lat[1] - 4.5, phi[0] + 7), (lat[0] + 4.5, phi[1] - 7), (lat[1] - 4.5, phi[1] - 7)):
                q, n = crown(la * s, ph, .018)
                bolt(b, h, "_hull", q, n, .011, "trim")
        # Team light along both sides of the crest.
        pts = [crown(10.3 * s, a, .016) for a in range(44, 141, 12)]
        b.add(vm.ribbon([p for p, _ in pts], [n for _, n in pts], .017, .014), "team", h, at="_hull", ao=False)
        q, n = crown(59 * s, 50, .023)
        stencil(b, h, "04", k.place(q, n), .040)
    # The patch's weld: a bead that wanders round its edge.
    weld = []
    for i in range(37):
        t = i / 36 * 4
        side, f = int(t) % 4, t - int(t)
        la, ph = ((45 + 29 * f, 92), (74, 92 + 74 * f), (74 - 29 * f, 166), (45, 166 - 74 * f))[side]
        weld.append(crown(-la + 1.0 * math.sin(i * 2.4), ph + 1.6 * math.cos(i * 3.1), .012)[0])
    b.add(vm.tube(weld, .009, 5, [.009 + .003 * math.sin(i * 2.9) for i in range(37)]), "rgb:B9C1C6+metal", h, at="_hull")
    # Crest: an amber hard-hat rib with black chevrons and two side ribs.
    path = [crown(0, a, .020)[0] for a in range(33, 151, 9)]
    sec = [(-.062, -.03), (-.062, .004), (-.050, .018), (.050, .018), (.062, .004), (.062, -.03)]
    b.add(k.sweep(path, (1, 0, 0), [(x, -y) for x, y in sec]), AMBER, h, at="_hull", flat=True)
    for a in range(48, 142, 15):
        for s in (-1, 1):
            c = [crown(s * la, a + ph, .0405)[0] for la, ph in ((0, 4.5), (6.3, -2.5))]
            n = crown(0, a, 0)[1]
            b.add(vm.ribbon(c, [n, n], .026, .006), PIT, h, at="_hull", ao=False)
    # Bumper: a chunky rail from one side of the eye round to the frame's mount.
    sec = [(-.052, -.02), (-.052, .020), (-.030, .044), (.030, .044), (.052, .020), (.052, -.02)]
    for s in (-1, 1):
        arc = [math.radians(a * s) for a in [31 + 134 * i / 20 for i in range(21)]]
        b.add(k.sweep([(.425 * math.sin(a), .018, .425 * math.cos(a)) for a in arc], (0, 1, 0), [(x, y * s) for x, y in sec]), DARK, h, at="_hull", flat=True)
        for c, w in ((45, 9), (64, 5), (118, 9), (146, 9)):
            seg = [math.radians((c + w * t) * s) for t in (-1, -.5, 0, .5, 1)]
            b.add(k.sweep([(.468 * math.sin(a), .030, .468 * math.cos(a)) for a in seg], (0, 1, 0), [(-.014, -.006), (-.014, .006), (.014, .006), (.014, -.006)]), "team", h, at="_hull", ao=False)
        for a in (34, 55, 73, 107, 132, 160):
            p = Vector((math.sin(math.radians(a * s)), 0, math.cos(math.radians(a * s))))
            b.add(k.block(.030, .118, .022, .005), STEEL, h, at="_hull", local=tr(p.x * .462, .018, p.z * .462) @ rot(y=a * s), flat=True)
    # Speaker under the eye.
    p, n = globe(0, -26, .012)
    m = k.place(p, n)
    b.add(k.plate([(-.075, -.045), (.075, -.045), (.095, .03), (.075, .05), (-.075, .05), (-.095, .03)], .05, .008), STEEL, h, at="_hull", local=m, flat=True)
    for i in range(4):
        b.add(k.bar(.125 - .008 * i, .010, .006), PIT, h, at="_hull", local=m @ tr(0, .030 - .021 * i, .025), ao=False)
    # Beacon foot, and a work lamp on the other side of the crest.
    p, n = surf((.18, .36, -.15), .02)
    b.add(vm.cylinder(.066, .056, .034, 14, .006), DARK, h, at="_hull", local=k.place(p, n) @ rot(x=90) @ tr(0, -.006, 0))
    p, n = crown(-29, 48, .045)
    m = tr(*p) @ rot(x=-8, y=-10)
    b.add(k.block(.096, .080, .090, .014), STEEL, h, at="_hull", local=m, flat=True)
    b.add(ring([(.038, .040), (.038, .060), (.029, .060), (.029, .040)], 16), DARK, h, at="_hull", local=m)
    b.add(vm.moved(vm.ellipsoid(.031, .012, .031, 14, 6), rot(x=90)), "core", h, at="_hull", local=m @ tr(0, 0, .048), ao=False)


def thrusters(b):
    h = b.bone("_hull")
    for i in range(3):
        a = 2 * math.pi * i / 3
        m = tr(math.sin(a) * .19, 0, math.cos(a) * .19) @ rot(y=math.degrees(a)) @ rot(x=-7)
        b.add(vm.lathe([(.050, -.300), (.058, -.350), (.050, -.362), (.074, -.385), (.098, -.448), (.090, -.448), (.062, -.395)], 16, cap0=False, cap1=False), BRIGHT, h, at="_hull", local=m)
        b.add(vm.ellipsoid(.078, .020, .078, 14, 6), JET, h, at="_hull", local=m @ tr(0, -.432, 0), ao=False)
        b.add(vm.band(-.470, -.444, .093, .093, 2.0, .020, 16), JET, h, at="_hull", local=m, ao=False)
        for j in range(4):
            c = 2 * math.pi * (j + .5) / 4
            b.add(k.block(.024, .070, .016, .004), DARK, h, at="_hull", local=m @ rot(y=math.degrees(c)) @ tr(0, -.405, .092) @ rot(x=-21), flat=True)


def plates(b):
    for i in range(4):
        name = "_plates[%d]" % i
        pb = b.bone(name)
        b.add(panel(globe, -31, 31, -47, -9, .052, .036, 8, 5, .045, .13, .006), WHITE, pb, at=name)
        # A steel wear strip along the foot, a recessed light over it.
        b.add(panel(globe, -21, 21, -46, -38, .062, .016, 6, 2, .05, .10), DARK, pb, at=name)
        seg = [globe(a, -14.5, .060) for a in (-19, -10, 0, 10, 19)]
        b.add(vm.ribbon([p for p, _ in seg], [n for _, n in seg], .044, .012), PIT, pb, at=name, ao=False)
        seg = [globe(a, -14.5, .064) for a in (-17, -9, 0, 9, 17)]
        b.add(vm.ribbon([p for p, _ in seg], [n for _, n in seg], .022, .010), LAMP, pb, at=name, ao=False)
        for j in range(3):
            p, n = globe(-9 + 9 * j, -28, .066)
            b.add(k.bar(.018, .062, .005), PIT, pb, at=name, local=k.place(p, n) @ rot(z=-24), ao=False)
        for y, q in ((-25, -15), (25, -15), (-24, -34), (24, -34)):
            p, n = globe(y, q, .056)
            bolt(b, pb, name, p, n, .014)
        # Piston to the hull, seen when the plate bursts out.
        p, n = globe(0, -27, .03)
        b.add(rod(p, p - n * .20, .028, 8), "rgb:B9C1C6+metal", pb, at=name)


# ------------------------------------------------------------------ the eye

def eye(b):
    h, e, sh = b.bone("_hull"), b.bone("_lens"), b.bone("_shade")
    c = tr(0, .06, .36)
    # Socket on the hull; the eye turns inside it.
    b.add(ring([(.226, -.07), (.226, .010), (.206, .042), (.182, .042), (.172, .020), (.172, -.07)], 32), DARK, h, at="_hull", local=c, flat=True)
    for a in range(30, 360, 60):
        d = Vector((math.sin(math.radians(a)), math.cos(math.radians(a)), 0))
        b.add(k.block(.050, .036, .040, .007), AMBER, h, at="_hull", local=c @ tr(d.x * .214, d.y * .214, .020) @ rot(z=-a), flat=True)
    b.add(vm.ellipsoid(.166, .166, .145, 22, 12), STEEL, e, at="_lens")
    # Barrel, bezel and team ring.
    b.add(ring([(.142, .06), (.142, .115), (.152, .122), (.152, .170), (.140, .182), (.112, .182), (.104, .150), (.104, .06)], 30), WHITE, e, at="_lens")
    b.add(ring([(.150, .104), (.156, .104), (.156, .118), (.150, .118)], 30), DARK, e, at="_lens")
    b.add(ring([(.134, .180), (.134, .190), (.118, .190), (.114, .180)], 30), "team", e, at="_lens", ao=False)
    # The glass: amber behind six shutter blades, a bright ring and a pupil.
    b.add(vm.moved(vm.ellipsoid(.092, .034, .092, 24, 8), rot(x=90)), EYE, e, at="_lens", local=tr(0, 0, .138), ao=False)
    b.add(ring([(.112, .158), (.112, .176), (.090, .170), (.090, .158)], 24), PIT, e, at="_lens", ao=False)
    for i in range(6):
        blade = [(.056, .098), (-.056, .098), (-.048, .083), (.042, .075)]
        b.add(vm.slab(blade, .008, .0, 1), DARK.split("+")[0], e, at="_lens", local=rot(z=60 * i) @ tr(0, 0, .170), flat=True, ao=False)
    b.add(ring([(.038, .160), (.038, .176), (.029, .178), (.029, .160)], 20), PIT, e, at="_lens", ao=False)
    for s in (-1, 1):
        b.add(k.block(.030, .064, .080, .008), DARK, e, at="_lens", local=tr(.158 * s, 0, .130), flat=True)
    # Flip-up welding shade on its hinge, raised like a brow.
    at = "_shade"
    b.add(vm.moved(vm.cylinder(.017, .017, .176, 10, .003), tr(.088, 0, 0) @ rot(z=90)), BRIGHT, sh, at=at)
    tilt = rot(x=-24)
    g = []
    for i in range(9):
        a = lerp(-46, 46, i / 8)
        col = []
        for z in (.0, .040, .085, .120):
            w = 1 - .10 * vm.smoothstep(.07, .12, z)
            col.append(tilt @ Vector((.176 * w * math.sin(math.radians(a)), .182 * math.cos(math.radians(a)) - .160, z - .022 * (abs(a) / 46) ** 2 * (z / .12))))
        g.append(col)
    out, lining = k.shell(g, .014)
    b.add(out, AMBER, sh, at=at)
    b.add(lining, PIT, sh, at=at)
    for x in (-.062, 0, .062):  # hinge straps with a rivet each
        y = math.sqrt(.182 ** 2 - x * x) - .160
        b.add(k.block(.020, .010, .070, .003), DARK, sh, at=at, local=tilt @ tr(x, y + .003, .036) @ rot(z=-math.degrees(math.asin(x / .182))), flat=True)


def beacon(b):
    t = b.bone("_beacon")
    n = surf((.18, .36, -.15))[1]
    m = Matrix(Vector((0, 1, 0)).rotation_difference(n).to_matrix().to_4x4())
    b.add(vm.loft([(.0, .040, .040, 2), (.040, .040, .040, 2), (.062, .030, .030, 2)], 14, cap0=None, cap1=.5), LAMP, t, at="_beacon", local=m, ao=False)
    # The turning shield, open to one side.
    for j in range(5):
        a = math.radians(-100 + 50 * j)
        b.add(k.bar(.040, .050, .006), PIT, t, at="_beacon", local=m @ tr(-.043 * math.cos(a), .026, .043 * math.sin(a)) @ rot(y=math.degrees(a) - 90))
    b.add(vm.cylinder(.030, .020, .012, 10, .003), DARK, t, at="_beacon", local=m @ tr(0, .070, 0))


# ------------------------------------------------------------------ girder and hook

def girder(b):
    h, f, hk = b.bone("_hull"), b.bone("_frame"), b.bone("_hook")
    at = "_frame"
    # Mount on the hull: a bracket and the sleeve the mast slides in.
    b.add(k.block(.250, .150, .110, .014), DARK, h, at="_hull", local=tr(0, .06, -.415), flat=True)
    for s in (-1, 1):
        b.add(k.block(.050, .190, .150, .010), WHITE, h, at="_hull", local=tr(.128 * s, .085, -.430), flat=True)
        b.add(vm.moved(vm.cylinder(.026, .026, .022, 8, .003), tr(.153 * s, .130, -.450) @ rot(z=-90 * s)), "accent", h, at="_hull")
        b.add(rod((.045 * s, -.27, -.065), (.045 * s, .03, -.065), .017, 8), "rgb:B9C1C6+metal", f, at=at)
    b.add(k.block(.19, .055, .012, .003), "team", h, at="_hull", local=tr(0, .045, -.472), ao=False, flat=True)
    # Four chords, laced with teal braces, in two folding halves.
    x, z0, z1 = .118, -.022, -.112
    for s in (-1, 1):
        for z in (z0, z1):
            for y, ln in ((.150, .300), (.480, .290)):
                b.add(k.block(.036, ln, .036, .006), BRIGHT, f, at=at, local=tr(x * s, y, z), flat=True)
        # Hinge between the halves.
        b.add(k.block(.036, .070, .124, .007), DARK, f, at=at, local=tr(x * s, .318, -.067), flat=True)
        b.add(vm.moved(vm.cylinder(.022, .022, .018, 8, .003), tr((x + .014) * s, .318, -.067) @ rot(z=-90 * s)), "accent", f, at=at)
    ys = (.025, .155, .285, .350, .480, .610)
    for i, (y0, y1) in enumerate(zip(ys, ys[1:])):
        if i == 2:
            continue
        d = 1 if i % 2 else -1
        for z, q in ((z0, 1), (z1, -1)):
            b.add(rod((-x * d * q, y0, z), (x * d * q, y1, z), .0145, 6), "tint", f, at=at)
        for s in (-1, 1):
            b.add(rod((x * s, y0, z0 if d > 0 else z1), (x * s, y1, z1 if d > 0 else z0), .0115, 5), "tint", f, at=at)
    for y in (.0, .155, .480):
        for z in (z0, z1):
            b.add(rod((-x, y, z), (x, y, z), .011, 5), STEEL, f, at=at)
    # Head block with hazard marks, light bars and the pulley.
    b.add(k.block(.320, .080, .150, .012), AMBER, f, at=at, local=tr(0, .655, -.067), flat=True)
    for s in (-1, 1):
        for i in (0, 1):
            for z in (.009, -.143):
                b.add(vm.slab([(-.022, -.036), (-.002, -.036), (.022, .036), (.002, .036)], .004, 0, 1), PIT, f, at=at,
                      local=tr(s * (.098 + .036 * i), .655, z), ao=False, flat=True)
        b.add(k.block(.018, .100, .170, .005), DARK, f, at=at, local=tr(.166 * s, .655, -.067), flat=True)
        b.add(k.block(.014, .080, .080, .004), DARK, f, at=at, local=tr(.030 * s, .668, -.160), flat=True)
    b.add(k.block(.110, .030, .012, .004), LAMP, f, at=at, local=tr(0, .655, .010), ao=False, flat=True)
    b.add(k.block(.300, .022, .020, .004), "team", f, at=at, local=tr(0, .698, -.067), ao=False, flat=True)
    b.add(vm.moved(ring([(.020, -.012), (.046, -.012), (.036, 0), (.046, .012), (.020, .012)], 16), rot(y=90)), BRIGHT, f, at=at, local=tr(0, .668, -.170))
    # The hook, on two falls of cable from the pulley.
    for s in (-1, 1):
        b.add(rod((0, .0, .036 * s), (0, -.135, .020 * s), .0085, 5), PIT, hk, at="_hook")
    b.add(k.block(.048, .070, .070, .009), AMBER, hk, at="_hook", local=tr(0, -.160, 0), flat=True)
    pts = [(0, -.190, 0), (0, -.215, 0), (0, -.240, -.022), (0, -.275, -.034), (0, -.310, -.012), (0, -.312, .024), (0, -.285, .046), (0, -.262, .046)]
    b.add(vm.tube(pts, .015, 8, [.016, .018, .020, .023, .024, .022, .016, .008]), BRIGHT, hk, at="_hook")


def tags(b):
    """His crew's tool tags on a ring."""
    t = b.bone("_tags")
    b.add(vm.moved(vm.torus(.026, .0065, 14, 5), rot(z=90)), BRIGHT, t, at="_tags", local=tr(0, -.018, 0))
    tag = [(-.022, -.105), (.022, -.105), (.022, -.018), (.010, 0), (-.010, 0), (-.022, -.018)]
    for i, (role, tilt, ln) in enumerate(((TEAL, 20, 1.05), (AMBER, -4, 1.25), (BRIGHT, -26, .95))):
        m = tr(-.012 + .010 * i, -.040, 0) @ rot(x=tilt) @ rot(y=-90) @ vm.scl(1, ln, 1)
        b.add(k.plate(tag, .009, .002), role, t, at="_tags", local=m, flat=True)
        for j in (-1, 1):
            b.add(k.bar(.022, .007, .002), PIT, t, at="_tags", local=m @ tr(0, -.055 - .018 * j, .0055), ao=False)


# ------------------------------------------------------------------ arms

def arm(b, name, s):
    """Shoulder, link and piston, elbow, forearm. Returns the wrist's place."""
    h, a = b.bone("_hull"), b.bone(name)
    sh = b.mat("_hull").inverted() @ b.mat(name).translation
    b.add(vm.moved(vm.cylinder(.098, .084, .070, 16, .010), tr(sh.x - .035 * s, sh.y, sh.z) @ rot(z=-90 * s)), DARK, h, at="_hull")

    def put(bm, role, m=None, **kw):
        b.add(bm, role, a, at=name, local=m, **kw)
    put(vm.ellipsoid(.066, .066, .066, 14, 9), BRIGHT, tr(.030 * s, 0, 0))
    elbow, wrist = Vector((.060 * s, -.150, .060)), Vector((.062 * s, -.180, .215))
    top = Vector((.050 * s, .0, .0))
    d = elbow - top
    m = tr(*(top + d * .5)) @ rot(x=-math.degrees(math.atan2(d.z, -d.y)))
    put(k.block(.062, d.length + .02, .068, .012, (.9, 1.1)), WHITE, m, flat=True)
    put(k.bar(.064, .018, .070), "accent", m @ tr(0, .035, 0))
    put(rod((.050 * s, .025, .058), (.060 * s, -.105, .125), .013, 7), "rgb:B9C1C6+metal")
    put(vm.moved(vm.cylinder(.048, .048, .090, 14, .007), tr(-.045, 0, 0) @ rot(z=-90)), DARK, tr(*elbow))
    put(vm.moved(vm.cylinder(.022, .022, .100, 6, .003), tr(-.050, 0, 0) @ rot(z=-90)), "accent", tr(*elbow), flat=True)
    f = wrist - elbow
    fm = tr(*(elbow + f * .5)) @ rot(x=math.degrees(math.atan2(-f.y, f.z)))
    put(k.block(.066, .070, f.length, .012), WHITE, fm, flat=True)
    put(k.block(.036, .012, f.length * .7, .003), "team", fm @ tr(0, .036, .004), ao=False, flat=True)
    # Hose from the shoulder to the wrist: one end rides the hull.
    hm = b.mat("_hull").inverted() @ b.mat(name)
    pts = [hm @ Vector(p) for p in ((-.030 * s, .075, -.060), (.050 * s, .095, -.030), (.115 * s, .040, .010), (.128 * s, -.070, .040), (.118 * s, -.140, .110), (.080 * s, -.165, .190))]
    ends = [pts[0] * 2 - pts[1]] + pts + [pts[-1] * 2 - pts[-2]]
    pts = [.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - o) * t * t + (3 * q - p - 3 * r + o) * t ** 3)
           for p, q, r, o in zip(ends, ends[1:], ends[2:], ends[3:]) for t in (0, .33, .67)] + [pts[-1]]
    z0, z1 = pts[0].z, pts[9].z
    b.add(vm.tube(pts, .0135, 7), HOSE, lambda co: {h: 1 - vm.smoothstep(z0, z1, co.z), a: vm.smoothstep(z0, z1, co.z)}, at="_hull")
    return put, tr(*wrist)


def claw(b):
    put, w = arm(b, "_claw", -1)
    put(vm.moved(vm.cylinder(.052, .060, .040, 14, .006), rot(x=90)), DARK, w)
    put(k.block(.130, .092, .056, .012), STEEL, w @ tr(0, 0, .062), flat=True)
    jaw = [(.020, .0), (.062, .004), (.098, .062), (.094, .130), (.052, .196), (.018, .214), (.030, .176), (.054, .124), (.052, .080), (.022, .044)]
    for s in (-1, 1):
        o = [(x * s, y) for x, y in jaw]
        o = o if s > 0 else list(reversed(o))
        m = w @ tr(0, 0, .070) @ rot(x=90)
        put(k.plate(o, .060, .008), AMBER, m, flat=True)
        for i in range(3):
            t = i / 2
            put(k.block(.020, .020, .050, .004), PIT, m @ tr(lerp(.047, .022, t) * s, lerp(.130, .190, t), 0) @ rot(z=-32 * s), flat=True)
        put(vm.cylinder(.018, .018, .078, 8, .003), BRIGHT, w @ tr(.050 * s, -.039, .092))
    # Torch between the jaws.
    put(vm.moved(vm.lathe([(.020, 0), (.020, .050), (.012, .074), (.011, .090)], 10), rot(x=90)), BRIGHT, w @ tr(0, 0, .085))
    put(vm.ellipsoid(.013, .013, .022, 8, 6), "core", w @ tr(0, 0, .186), ao=False)


def driver(b):
    put, w = arm(b, "_driver", 1)
    put(vm.moved(vm.cylinder(.052, .060, .030, 14, .006), rot(x=90)), DARK, w)
    put(k.block(.112, .124, .130, .016), TEAL, w @ tr(0, 0, .090), flat=True)
    put(k.block(.050, .026, .100, .006), DARK, w @ tr(0, .070, .090), flat=True)
    # Finned barrel, amber collar, die with the lit bolt.
    put(vm.moved(vm.lathe([(.046, .150), (.046, .162), (.064, .164), (.064, .176), (.046, .178), (.046, .190), (.064, .192), (.064, .204), (.046, .206), (.046, .218), (.064, .220), (.064, .232), (.046, .234), (.046, .246)], 16), rot(x=90)), BRIGHT, w)
    put(ring([(.066, .244), (.066, .276), (.054, .286), (.026, .286), (.026, .244)], 16), AMBER, w, flat=True)
    put(vm.moved(vm.cylinder(.022, .013, .046, 8, .003), rot(x=90)), "core", w @ tr(0, 0, .268), ao=False)
    # Bolt drum under the body.
    drum = w @ tr(0, -.092, .092)
    put(vm.moved(vm.cylinder(.056, .056, .094, 14, .008), tr(0, 0, -.047) @ rot(x=90)), DARK, drum)
    for i in range(6):
        a = math.radians(60 * i)
        put(vm.moved(vm.cylinder(.012, .009, .012, 6), rot(x=90)), "accent", drum @ tr(.034 * math.sin(a), .034 * math.cos(a), .045), flat=True)


def build(b: vm.Build):
    b.keep_part("0")  # the soft team glow on the deck
    hull(b)
    thrusters(b)
    plates(b)
    eye(b)
    beacon(b)
    girder(b)
    tags(b)
    claw(b)
    driver(b)
