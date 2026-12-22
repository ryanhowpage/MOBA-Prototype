"""Scrap hound (minor camp C): a feral junkyard guard dog welded together out
of whatever it could find. Made by Opus 5.6 (Dec 2026).

A deep chest cage over a starved, open waist, a wedge of a muzzle with a
cracked visor above it, a jaw cut like an excavator bucket, digitigrade legs
on salvaged gears, and no two plates that match. Its spine fins and the bulb
on its whip aerial carry the camp's glow. The leader (minor_c_leader) wears a
ruff of saw blades, spiked shoulder plates and tusks.

Pivots: Body (bob), Head (sway), Jaw (gape and bite), Eye (visor), leg_* and
knee_* (gait), tail. New with this model: paw_*, ear_l / ear_r, hackle0..2
(the fins, front to back), tail_tip and chain (the snapped lead).
"""

import math

import bmesh
import vm
from vm import Vector, lerp, rot, tr
from voyagers import o6kit as k

INK = "rgb:FFFFFF"  # painted per vertex, ink outlined
TAN, BONE, OCHRE, RUST = "A0967F", "B9AE94", "B4873A", "8E5434"
STEEL, IRON, SOOT, TOOTH = "7C7F85", "4A4B50", "2B2B2F", "FFFFFF"


def flat(hexa):
    c = tuple(k.srgb(hexa))
    return lambda co: c


def worn(hexa, amount=0.55, scale=9.0):
    """Paint with rust creeping in by patches."""
    a, r = k.srgb(hexa), k.srgb(RUST)

    def fn(co):
        n = (math.sin(co.x * scale * 1.7 + 1.3) + math.sin(co.y * scale * 2.1 + co.z * 5.0) + math.sin(co.z * scale * 1.3 - co.x * 7.0)) / 3
        return tuple(k.srgb(hexa) if n < 0.1 else a + (r - a) * min(1.0, (n - 0.1) * 2.2) * amount)
    return fn


def stripe(co, pitch=0.13):
    return (co.y * 0.8 + co.z) / pitch


def hazard(co):
    return tuple(k.srgb(OCHRE if math.floor(stripe(co) * 2) % 2 else SOOT))


def striped(bm, pitch=0.13):
    """Cuts a piece along hazard()'s stripes, so each stripe has crisp edges."""
    n = Vector((0, 0.8, 1.0))
    at = [stripe(v.co) * 2 for v in bm.verts]
    for i in range(math.ceil(min(at)), math.floor(max(at)) + 1):
        cut = bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=n * (i * pitch / 2 / n.dot(n)), plane_no=n)
        bmesh.ops.split_edges(bm, edges=[e for e in cut["geom_cut"] if isinstance(e, bmesh.types.BMEdge)])
    bm.verts.ensure_lookup_table()
    for v in bm.verts:   # a hair to its own side of the cut
        c = sum((f.calc_center_median() for f in v.link_faces), Vector()) / max(1, len(v.link_faces))
        v.co += n * (0.0004 if stripe(c) > stripe(v.co) else -0.0004)
    return bm


def strut(points, sizes, c=0.25, side=(1, 0, 0)):
    """A chamfered beam through `points`, (width, depth) at each."""
    return k.sweep(points, side, [k.chamfered(w, d, min(w, d) * c) for w, d in sizes])


def disc(r, w, segs=10, x=0.0):
    """A drum across X, centered on x."""
    return vm.moved(vm.cylinder(r, r, w, segs), tr(x, 0, 0) @ rot(0, 0, 90) @ tr(0, -w * 0.5, 0))


def tooth(h, w, d=None):
    """A saw tooth pointing up (+Y) from the origin."""
    d = d or w * 0.6
    return k.shard([(-w / 2, 0, -d / 2), (w / 2, 0, -d / 2), (w / 2, 0, d / 2), (-w / 2, 0, d / 2), (0, h, 0)], 0)


def facing(outline, thick, w=0.01):
    """A plate drawn as (z, y) seen from the side, `thick` across X."""
    return vm.moved(k.plate(outline, thick, w), rot(0, -90, 0))


def build(b):
    leader = b.id.endswith("_leader")
    raw = "part:%s/1" % b.path("Jaw")          # plain paint, no outline (small details)
    fin_glow = "part:%s/2" % b.path("Body")
    bulb = "part:%s/1" % b.path("tail")
    body(b, b.bone("Body"))
    for i in range(3):
        hackle(b, i, fin_glow)
    head(b, raw)
    jaw(b, raw, leader)
    for key in ("fl", "fr", "bl", "br"):
        (front_leg if key[0] == "f" else hind_leg)(b, key)
        paw(b, key)
    tail(b, bulb)
    chain(b)
    if leader:
        armor(b, "part:%s/12" % b.path("Body"))


# ---------------------------------------------------------------- body

def body(b, n):
    def add(bm, color, local=None, role=INK, **kw):
        b.add(bm, role, n, at="Body", local=local, color=color if callable(color) else flat(color), **kw)

    # Chest: a deep keel, dark inside, that stops short at the ribs.
    add(vm.loft([(-0.10, 0.15, 0.15, 2.6, 0, -0.03), (0.06, 0.20, 0.21, 2.8, 0, -0.01), (0.24, 0.235, 0.26, 3.0, 0, 0.0),
                 (0.42, 0.23, 0.25, 3.0, 0, -0.02), (0.56, 0.16, 0.17, 2.6, 0, -0.06)], 14, cap0=0.1, cap1=0.25),
        IRON, rot(90, 0, 0) @ vm.scl(1, 1, -1))
    # Open waist: a bare spine, a drive belt of cables, one gut hose.
    spine = [(0, 0.13, 0.05), (0, 0.135, -0.14), (0, 0.11, -0.34), (0, 0.09, -0.50)]
    add(vm.tube(spine, 0.055, 7), SOOT)
    for i in range(3):
        add(k.block(0.15 - i * 0.008, 0.11, 0.055, 0.012, (0.6, 1.0)), STEEL, tr(0, 0.15 - i * 0.012, -0.11 - i * 0.105) @ rot(8, 0, 0), flat=True)
    for s in (-1, 1):
        add(vm.tube([(s * 0.10, 0.0, 0.02), (s * 0.12, -0.02, -0.14), (s * 0.10, 0.03, -0.34)], 0.035, 6), RUST if s > 0 else SOOT)
    # Haunch.
    add(vm.loft([(-0.30, 0.14, 0.13, 2.8, 0, 0.03), (-0.40, 0.20, 0.17, 3.0, 0, 0.03), (-0.54, 0.19, 0.16, 3.0, 0, 0.02),
                 (-0.64, 0.12, 0.10, 2.6, 0, 0.03)], 12, cap0=0.1, cap1=0.2), IRON, rot(90, 0, 0) @ vm.scl(1, 1, -1))
    # Ribs: flat iron hoops bent round the chest, open at the breastbone.
    for s in (-1, 1):
        for i in range(3):
            z, g = 0.13 - i * 0.105, 1.0 - i * 0.11
            pts = [(s * 0.09 * g, 0.225 * g, z), (s * 0.225 * g, 0.15 * g, z + 0.01), (s * 0.255 * g, -0.03, z + 0.02),
                   (s * 0.20 * g, -0.18 * g, z + 0.05), (s * 0.08 * g, -0.265 * g, z + 0.07)]
            add(k.sweep(pts, (0, 0, 1), [k.chamfered(w, 0.034, 0.008) for w in (0.06, 0.064, 0.06, 0.05, 0.03)]), worn(BONE, 0.8), flat=True)
    # Shoulder shells: two plates that never matched.
    for s in (-1, 1):
        o = [(0.16, 0.05), (0.20, -0.09), (0.36, -0.16), (0.51, -0.10), (0.56, 0.06), (0.47, 0.19), (0.26, 0.21)]
        shell = facing(o, 0.06, 0.014)
        add(striped(shell) if s < 0 else shell, hazard if s < 0 else worn(TAN), tr(s * 0.235, 0.0, 0.0) @ rot(0, s * -3, s * 9), flat=True)
        # Hip plate.
        o = [(-0.62, 0.02), (-0.55, -0.10), (-0.40, -0.10), (-0.33, 0.02), (-0.38, 0.095), (-0.56, 0.10)]
        add(facing(o, 0.05, 0.012), worn(OCHRE if s > 0 else TAN, 0.7), tr(s * 0.20, 0.02, 0.0) @ rot(0, s * 4, s * 10), flat=True)
    # Lapped roof plates along the back, with a slot for the fins.
    for z, y, w, d, c, yaw in ((0.39, 0.268, 0.50, 0.25, TAN, 2), (0.16, 0.266, 0.54, 0.25, BONE, -2), (-0.10, 0.232, 0.40, 0.26, TAN, 2), (-0.42, 0.212, 0.46, 0.35, BONE, -2)):
        for s in (-1, 1):
            o = [(0.028, -d / 2), (w * 0.42, -d / 2), (w * 0.5, -d * 0.2), (w * 0.47, d / 2), (0.028, d / 2)]
            o = o if s > 0 else [(-x, q) for x, q in o][::-1]
            add(vm.moved(k.plate(o, 0.045, 0.01), rot(90, 0, 0)), worn(c, 0.65), tr(0, y, z) @ rot(-7, yaw, s * -14), flat=True)
    # Neck: a bellows with four cables, up to the skull.
    neck = [Vector((0, 0.05, 0.46)), Vector((0, 0.13, 0.60)), Vector((0, 0.17, 0.70))]
    add(vm.tube(neck, 0.13, 10, [0.155, 0.13, 0.125]), SOOT)
    for t, r in ((0.35, 0.165), (0.75, 0.15)):
        p = neck[0].lerp(neck[1], t)
        add(vm.torus(r, 0.022, 12, 4), STEEL, tr(*p) @ rot(60, 0, 0))
    for s in (-1, 1):
        add(vm.tube([(s * 0.13, 0.17, 0.44), (s * 0.16, 0.24, 0.57), (s * 0.11, 0.26, 0.68)], 0.026, 5), RUST)
    # Collar the chain hangs from.
    add(vm.torus(0.165, 0.035, 14, 5, 1.5), OCHRE, tr(0, 0.11, 0.60) @ rot(62, 0, 0))
    # Breast plate and a scratch or two.
    add(k.shard(k.slate([(-0.13, 0.08), (0.13, 0.08), (0.10, -0.12), (0, -0.20), (-0.10, -0.12)], 0.05, -0.02), 0.01), worn(TAN), tr(0, -0.05, 0.57) @ rot(14, 0, 0), flat=True)
    # Left flank: a crooked exhaust. Right flank: a battery on a strap.
    m = tr(-0.17, 0.15, -0.30) @ rot(-42, 0, 22)
    add(vm.lathe([(0.045, 0), (0.045, 0.20), (0.062, 0.21), (0.062, 0.27), (0.04, 0.275), (0.035, 0.20)], 9), k.fade(STEEL, SOOT, 0.12, 0.24, 1), m)
    add(k.block(0.10, 0.17, 0.17, 0.014), OCHRE, tr(0.155, 0.02, -0.20) @ rot(0, 0, -6), flat=True)


def hackle(b, i, glow):
    """One spine fin: a lit blade in an iron foot (the foot is on the body)."""
    key = "hackle%d" % i
    h = (0.29, 0.26, 0.20)[i]
    o = [(0.12, 0.0), (0.10, 0.06), (-0.02, h * 0.72), (-0.13, h), (-0.10, h * 0.55), (-0.13, 0.05), (-0.11, 0.0)]
    b.add(facing(o, 0.045, 0.012), glow, b.bone(key), at=key, ao=False, flat=True)
    b.add(k.block(0.085, 0.11, 0.27, 0.014, (0.7, 0.88)), INK, b.bone("Body"), at="Body", local=tr(0, 0.262 - i * 0.03, 0.27 - i * 0.29), color=flat(IRON), flat=True)


# ---------------------------------------------------------------- head

def head(b, raw):
    n = b.bone("Head")

    def add(bm, color, local=None, role=INK, **kw):
        b.add(bm, role, n, at="Head", local=local, color=color if callable(color) else flat(color), **kw)

    # Skull and muzzle: one dark core, plated over.
    add(vm.loft([(-0.13, 0.13, 0.11, 3.0), (-0.04, 0.18, 0.14, 3.4), (0.10, 0.175, 0.135, 3.6, 0, 0.0), (0.20, 0.13, 0.10, 3.4, 0, 0.03),
                 (0.40, 0.085, 0.065, 3.2, 0, 0.045)], 12, cap0=0.2, cap1=0.1), IRON, rot(90, 0, 0))
    # Brow: a heavy hood that shades the visor, dented on one side.
    add(k.shard([(-0.20, 0.10, -0.10), (0.20, 0.10, -0.10), (-0.15, 0.17, -0.12), (0.15, 0.17, -0.12), (-0.21, 0.085, 0.10), (0.21, 0.10, 0.10),
                 (-0.05, 0.115, 0.245), (0.05, 0.115, 0.245), (-0.13, 0.185, 0.03), (0.13, 0.18, 0.03), (0, 0.16, 0.19)], 0.012), worn(TAN, 0.6), flat=True)
    # Cheeks: the jaw's hinge plates.
    for s in (-1, 1):
        o = [(-0.12, 0.03), (-0.13, -0.10), (-0.05, -0.20), (0.04, -0.17), (0.10, -0.05), (0.08, 0.03)]
        add(facing(o, 0.045, 0.01), worn(BONE if s > 0 else OCHRE, 0.6), tr(s * 0.185, 0, 0), flat=True)
        add(disc(0.045, 0.035, 8, s * 0.215), SOOT, tr(0, -0.15, -0.045), raw)
        add(disc(0.02, 0.05, 6, s * 0.22), BONE, tr(0, -0.15, -0.045), raw)
    # Muzzle roof: a folded plate with a ridge, and a riveted patch.
    add(k.shard([(-0.135, 0.015, 0.16), (0.135, 0.015, 0.16), (-0.135, -0.07, 0.16), (0.135, -0.07, 0.16), (-0.045, 0.075, 0.19), (0.045, 0.075, 0.19),
                 (-0.095, -0.03, 0.42), (0.095, -0.03, 0.42), (-0.095, -0.075, 0.41), (0.095, -0.075, 0.41), (-0.035, 0.02, 0.42), (0.035, 0.02, 0.42)], 0.012),
        worn(BONE, 0.6), flat=True)
    # Nose: a dark breather block with two vents.
    add(k.block(0.115, 0.07, 0.05, 0.012, (0.7, 0.8)), SOOT, tr(0, -0.012, 0.425) @ rot(-12, 0, 0), flat=True)
    # Upper teeth: a saw edge down each lip and two long fangs in front.
    for s in (-1, 1):
        for i in range(4):
            z = 0.355 - i * 0.055
            add(tooth(0.055, 0.05), TOOTH, tr(s * lerp(0.088, 0.125, i / 3), -0.068, z) @ rot(180, 90, 0), raw, flat=True)
        add(vm.tube([(s * 0.066, -0.05, 0.40), (s * 0.070, -0.12, 0.425), (s * 0.066, -0.175, 0.405)], 0.02, 5, [0.026, 0.02, 0.004]), TOOTH, None, raw)
    # Visor: a dark slot across the brow with the lit band in it, cracked.
    add(k.sweep([(-0.186, 0.055, 0.02), (-0.165, 0.055, 0.14), (0, 0.062, 0.215), (0.165, 0.055, 0.14), (0.186, 0.055, 0.02)], (0, 1, 0),
                k.chamfered(0.10, 0.05, 0.012)), SOOT, None, raw, flat=True)
    eye = b.bone("Eye")
    to_eye = b.mat("Eye").inverted() @ b.mat("Head")
    for pts, w in (([(-0.215, 0.055, 0.03), (-0.19, 0.055, 0.155), (-0.02, 0.062, 0.243)], (0.045, 0.058, 0.05)),
                   ([(0.022, 0.050, 0.242), (0.10, 0.058, 0.203)], (0.03, 0.058)), ([(0.125, 0.052, 0.19), (0.19, 0.055, 0.155), (0.212, 0.055, 0.05)], (0.035, 0.05, 0.04))):
        b.add(k.sweep([to_eye @ Vector(p) for p in pts], (0, 1, 0), [k.chamfered(q, 0.022, 0.006) for q in w]), "part:Eye", eye, at="Eye", ao=False, flat=True)
    # Ears: bent sheet metal, the right one torn.
    for key, s in (("ear_l", -1), ("ear_r", 1)):
        o = ([(-0.075, 0), (0.075, 0), (0.07, 0.13), (0.0, 0.33), (-0.05, 0.20)] if s < 0 else
             [(-0.075, 0), (0.075, 0), (0.07, 0.14), (0.045, 0.22), (0.01, 0.15), (-0.02, 0.25), (-0.055, 0.17)])
        m = rot(-24, s * 24, s * -14)
        ear = k.plate(o, 0.034, 0.009)
        vm.deform(ear, lambda co: Vector((co.x, co.y, co.z - 5.0 * co.x * co.x)))
        b.add(ear, INK, b.bone(key), at=key, local=m, color=worn(TAN if s < 0 else RUST, 0.8), flat=True)
        b.add(disc(0.032, 0.13, 7), INK, b.bone(key), at=key, color=flat(IRON))


def jaw(b, raw, leader):
    n = b.bone("Jaw")

    def add(bm, color, local=None, role=INK, **kw):
        b.add(bm, role, n, at="Jaw", local=local, color=color if callable(color) else flat(color), **kw)

    # An excavator bucket: two rails, a dark floor and a wedge of a chin.
    for s in (-1, 1):
        add(strut([(s * 0.15, 0.015, -0.01), (s * 0.145, -0.045, 0.13), (s * 0.115, -0.05, 0.32), (s * 0.075, -0.035, 0.46)],
                  [(0.045, 0.10), (0.045, 0.105), (0.045, 0.085), (0.05, 0.07)]), worn(STEEL, 0.7), flat=True)
    add(k.shard([(-0.13, -0.07, 0.06), (0.13, -0.07, 0.06), (-0.12, -0.105, 0.10), (0.12, -0.105, 0.10), (-0.10, -0.06, 0.40), (0.10, -0.06, 0.40),
                 (-0.07, -0.115, 0.36), (0.07, -0.115, 0.36)], 0), SOOT, flat=True)
    add(k.shard([(-0.10, -0.01, 0.42), (0.10, -0.01, 0.42), (-0.10, -0.09, 0.38), (0.10, -0.09, 0.38), (-0.06, -0.005, 0.49), (0.06, -0.005, 0.49),
                 (-0.05, -0.11, 0.44), (0.05, -0.11, 0.44)], 0.01), OCHRE, flat=True)
    for s in (-1, 1):
        for i in range(4):
            add(tooth(0.06, 0.055), TOOTH, tr(s * lerp(0.095, 0.135, i / 3), -0.012, 0.36 - i * 0.06) @ rot(0, 90, 0), raw, flat=True)
        if leader:   # tusks
            add(vm.tube([(s * 0.09, -0.03, 0.42), (s * 0.135, 0.03, 0.47), (s * 0.15, 0.13, 0.46), (s * 0.135, 0.20, 0.42)], 0.03, 6, [0.036, 0.034, 0.024, 0.005]), TOOTH, None, raw)
        else:
            add(tooth(0.09, 0.04), TOOTH, tr(s * 0.055, -0.01, 0.46), raw, flat=True)


# ---------------------------------------------------------------- legs

def front_leg(b, key):
    s = 1 if key[1] == "r" else -1
    leg, knee = "leg_" + key, "knee_" + key
    n, m = b.bone(leg), b.bone(knee)

    def add(bone, at, bm, color, local=None, **kw):
        b.add(bm, INK, bone, at=at, local=local, color=color if callable(color) else flat(color), **kw)
    # Shoulder gear, upper arm back to the elbow, forearm forward to the wrist.
    add(n, leg, vm.moved(k.gear(0.115, 0.045, 8, 0.05, 0.022, 0.5), tr(s * 0.035, 0, 0) @ rot(0, 90, 0)), RUST, flat=True)
    add(n, leg, disc(0.05, 0.15, 8), IRON)
    add(n, leg, strut([(0, 0.03, 0.01), (0, -0.15, -0.07)], [(0.10, 0.15), (0.085, 0.11)]), worn(TAN, 0.7), flat=True)
    add(n, leg, disc(0.058, 0.125, 8), IRON, tr(0, -0.165, -0.065))
    add(n, leg, strut([(0, -0.165, -0.065), (0, -0.32, 0.03)], [(0.075, 0.09), (0.07, 0.075)]), STEEL, flat=True)
    # Wrist drum, shank with a guard plate, piston behind.
    add(m, knee, disc(0.055, 0.12, 8), IRON)
    odd = s < 0
    shank = strut([(0, -0.01, 0.0), (0, -0.13, 0.005), (0, -0.26, 0.0)], [(0.085, 0.08), (0.10, 0.095), (0.07, 0.075)])
    add(m, knee, striped(shank) if odd else shank, hazard if odd else worn(BONE, 0.8), flat=True)
    add(m, knee, vm.tube([(0, -0.02, -0.055), (0, -0.24, -0.045)], 0.018, 5), SOOT)


def hind_leg(b, key):
    s = 1 if key[1] == "r" else -1
    leg, knee = "leg_" + key, "knee_" + key
    n, m = b.bone(leg), b.bone(knee)

    def add(bone, at, bm, color, local=None, **kw):
        b.add(bm, INK, bone, at=at, local=local, color=color if callable(color) else flat(color), **kw)
    # A big drumstick of a thigh, stifle forward, shank back to the hock.
    o = [(-0.13, 0.10), (-0.15, -0.02), (-0.04, -0.15), (0.09, -0.21), (0.155, -0.14), (0.12, 0.02), (0.05, 0.12)]
    add(n, leg, facing(o, 0.085, 0.018), worn(TAN if s < 0 else RUST, 0.7), tr(s * 0.01, 0, 0), flat=True)
    add(n, leg, disc(0.06, 0.13, 8), IRON)
    add(n, leg, disc(0.052, 0.12, 8), IRON, tr(0, -0.165, 0.085))
    add(n, leg, strut([(0, -0.165, 0.085), (0, -0.32, -0.03)], [(0.075, 0.10), (0.06, 0.07)]), STEEL, flat=True)
    # Hock, with its heel spur, and a long straight foot bone.
    add(m, knee, disc(0.05, 0.11, 8), IRON)
    add(m, knee, strut([(0, 0.045, -0.055), (0, -0.05, -0.012), (0, -0.26, 0.0)], [(0.045, 0.05), (0.08, 0.085), (0.065, 0.07)]), worn(BONE if s < 0 else STEEL, 0.8), flat=True)


def paw(b, key):
    name = "paw_" + key
    n = b.bone(name)

    def add(bm, color, local=None, **kw):
        b.add(bm, INK, n, at=name, local=local, color=flat(color), **kw)
    add(disc(0.042, 0.105, 7), IRON)
    add(k.block(0.13, 0.06, 0.14, 0.014, (0.75, 0.7)), IRON, tr(0, -0.045, 0.015), flat=True)
    # Three claws cut from plate.
    for t in (-1, 0, 1):
        claw = k.shard([(-0.022, -0.078, 0), (0.022, -0.078, 0), (-0.02, -0.02, 0), (0.02, -0.02, 0), (-0.016, -0.025, 0.07), (0.016, -0.025, 0.07), (0, -0.08, 0.145)], 0)
        add(claw, BONE, tr(t * 0.046, 0, 0.055 - abs(t) * 0.015) @ rot(0, t * 14, 0), flat=True)


# ---------------------------------------------------------------- tail, chain

def tail(b, bulb):
    n, t = b.bone("tail"), b.bone("tail_tip")
    c = flat(IRON)
    b.add(vm.cylinder(0.075, 0.055, 0.07, 9), INK, n, at="tail", local=tr(0, -0.05, 0.02) @ rot(-35, 0, 0), color=flat(RUST))
    b.add(vm.tube([(0, 0, 0), (0, 0.14, -0.06), (0, 0.27, -0.125)], 0.03, 6, [0.04, 0.032, 0.028]), INK, n, at="tail", color=c)
    b.add(vm.cylinder(0.05, 0.05, 0.05, 8), INK, n, at="tail", local=tr(0, 0.11, -0.045) @ rot(-25, 0, 0), color=flat(BONE))
    b.add(disc(0.042, 0.07, 7), INK, t, at="tail_tip", color=flat(STEEL))
    b.add(vm.tube([(0, 0, 0), (0, 0.12, -0.05), (0, 0.21, -0.10)], 0.02, 5, [0.026, 0.02, 0.016]), INK, t, at="tail_tip", color=c)
    # The bulb in a little wire cage.
    m = tr(0, 0.25, -0.12) @ rot(-26, 0, 0)
    b.add(vm.ellipsoid(0.055, 0.07, 0.055, 8, 6), bulb, t, at="tail_tip", local=m, ao=False)
    b.add(vm.cylinder(0.045, 0.045, 0.03, 8), INK, t, at="tail_tip", local=m @ tr(0, -0.085, 0), color=flat(OCHRE))


def chain(b):
    """A few links of the lead it snapped, and a tag."""
    n = b.bone("chain")
    y = -0.02
    for i in range(3):
        link = vm.moved(vm.torus(0.036, 0.013, 8, 4), rot(0, 90 * (i % 2), 0) @ rot(90, 0, 0) @ vm.scl(0.8, 1, 1.25))
        b.add(link, INK, n, at="chain", local=tr(0, y - i * 0.064, 0.01), color=flat(STEEL))
    b.add(k.plate([(-0.035, 0), (0.035, 0), (0.035, -0.06), (0, -0.085), (-0.035, -0.06)], 0.018, 0.004), INK, n, at="chain",
          local=tr(0, y - 3 * 0.064 + 0.022, 0.01) @ rot(0, 20, 0), color=flat(OCHRE), flat=True)


# ---------------------------------------------------------------- leader

def armor(b, spike):
    """What the leader took for itself: a saw blade ruff and spiked shoulders."""
    n = b.bone("Body")

    def add(bm, color, local=None, role=INK, **kw):
        b.add(bm, role, n, at="Body", local=local, color=color if callable(color) else flat(color), **kw)
    # The ruff: blades fanned round the neck, each a broken saw.
    base = tr(0, 0.10, 0.50) @ rot(-22, 0, 0)
    for i in range(7):
        a = lerp(-105, 105, i / 6)
        h = 0.56 - 0.15 * (abs(i - 3) / 3) ** 1.5
        o = [(-0.07, 0.10), (0.07, 0.10), (0.115, h * 0.58), (0.07, h * 0.62), (0.075, h * 0.80), (0.03, h * 0.82), (0.0, h), (-0.07, h * 0.66), (-0.10, h * 0.5)]
        add(k.plate(o, 0.034, 0.009), worn((BONE, STEEL)[i % 2], 0.7), base @ rot(0, 0, -a) @ rot(-10 - 6 * (i % 2), 0, 0), flat=True)
    for s in (-1, 1):
        # Shoulder plate: two lapped shells with a lit spike punched through.
        m = tr(s * 0.39, 0.17, 0.27) @ rot(-6, 0, s * -28)
        for j, (w, d, y, c) in enumerate(((0.30, 0.46, 0.0, OCHRE if s < 0 else TAN), (0.24, 0.36, 0.055, TAN if s < 0 else BONE))):
            add(k.shard([(q * w / 2, y - 0.05, r * d / 2) for q in (-1, 1) for r in (-0.7, 0.7)] + [(q * w * 0.32, y - 0.05, r * d / 2) for q in (-1, 1) for r in (-1, 1)] +
                        [(q * w * 0.25, y + 0.05, r * d * 0.3) for q in (-1, 1) for r in (-1, 1)], 0.014), worn(c, 0.6), m, flat=True)
        for z, h, r in ((0.05, 0.34, 0.062), (-0.13, 0.22, 0.05)):
            add(vm.moved(k.crystal(h, r, 5, w=0), rot(-90, 0, 0)), "FFFFFF", m @ tr(0, 0.08, z) @ rot(-10, 0, 0), spike, ao=False, flat=True)
