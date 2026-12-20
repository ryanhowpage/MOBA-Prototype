"""Relay Gate: a standing ring portal over a stepped hex dais. The dais is
two beveled hex tiers with corner bollards, radial seams, front steps and
a lit channel round the upper tier. Two tapered buttress pylons (each with
an outer fin, a lit strip on the inner face and a faceted spire cap) hold
the ring: a chamfered band with a stepped inner lip, a lit inner channel
and eight clamp emitters, each with a crystal pointing into the field.

Pivots: Body, Ring, Core (the field). The field's see-through discs and
its pulsing heart keep drawing.
"""

import math

from vm import cylinder, lathe, loft, moved, rbox, rot, slab, torus, tr, tube

# Emitter glow parts round the ring (i * 45 degrees from +X).
EMITTERS = ["part:0/9/%d" % (3 + 2 * i) for i in range(8)]


def _hex(r, rot_deg=0.0):
    return [(r * math.cos(math.radians(60 * k + rot_deg)), r * math.sin(math.radians(60 * k + rot_deg)))
            for k in range(6)]


def _flat(bm, y):
    """A slab built in XY with its thickness along Z, laid flat (thickness
    up) at height y."""
    return moved(bm, tr(0, y, 0) @ rot(-90, 0, 0))


def build(b):
    body = b.bone("Body")

    # -- Dais: two hex tiers (corners to the sides, like the old dais).
    b.add(_flat(slab(_hex(3.45), 0.35, bevel=0.06, segs=2), 0.175), "trim", body, at="Body")
    b.add(_flat(slab(_hex(2.88), 0.22, bevel=0.05, segs=2), 0.45), "paint", body, at="Body")
    # A sunken lit channel round the upper tier.
    b.add(torus(2.32, 0.04, segs=48, minor_segs=5, squash=0.6), "part:0/2", body, at="Body", local=tr(0, 0.565, 0))
    b.add(torus(2.2, 0.03, segs=48, minor_segs=4, squash=0.5), "trim", body, at="Body", local=tr(0, 0.56, 0))
    # Corner bollards on the lower tier and radial seams across its top.
    for k in range(6):
        a = math.radians(60 * k)
        x, z = math.cos(a) * 3.12, -math.sin(a) * 3.12
        b.add(cylinder(0.16, 0.12, 0.26, segs=8, bevel=0.03), "paint", body, at="Body", local=tr(x, 0.35, z))
        b.add(cylinder(0.07, 0.05, 0.05, segs=8), "paint", body, at="Body", local=tr(x, 0.6, z))
        mx, mz = math.cos(a + math.pi / 6), -math.sin(a + math.pi / 6)
        b.add(tube([(mx * 2.56, 0.355, mz * 2.56), (mx * 2.92, 0.355, mz * 2.92)], 0.025, segs=4), "paint", body,
              at="Body")
    # Steps up to the front and back of the ring.
    for sz in (-1, 1):
        for k in range(2):
            b.add(rbox(1.6 - k * 0.3, 0.14, 0.34, bevel=0.2, segs=1), "paint", body, at="Body",
                  local=tr(0, 0.42 + k * 0.12, sz * (2.68 - k * 0.24)))

    # -- Pylons: the old pylons' places and lean (6 degrees in at the top).
    for s, glow in ((-1, "part:0/4"), (1, "part:0/7")):
        # The foot stands on the lower tier, sunk into the upper one.
        lean = tr(s * 2.55, 0.35, 0.0) @ rot(0, 0, s * 6)
        b.add(loft([
            (0.0, 0.46, 0.44, 3.2),
            (0.5, 0.42, 0.42, 3.2),
            (2.2, 0.36, 0.42, 3.2),
            (3.55, 0.3, 0.38, 3.0),
        ], segs=16, cap0=0.0, cap1=0.15), "paint", body, at="Body", local=lean)
        # A collar at the foot and one under the ring.
        for y, r in ((0.1, 1.1), (2.65, 1.08)):
            b.add(loft([(y - 0.08, 0.46 * r, 0.44 * r, 3.2), (y + 0.08, 0.44 * r, 0.43 * r, 3.2)], segs=16,
                       cap0=0.0, cap1=0.0), "trim", body, at="Body", local=lean)
        # Outer buttress fin, standing on the lower tier (toe inside the old
        # silhouette's 3.31 m) and hugging the pylon's leaning outer face.
        out = [(2.88, 0.35), (3.28, 0.35), (3.22, 0.7), (2.98, 2.1), (2.8, 3.1), (2.7, 3.1)]
        fin = slab([(s * x, y) for x, y in (out if s > 0 else list(reversed(out)))], 0.16, bevel=0.03, segs=1)
        b.add(fin, "trim", body, at="Body")
        # Lit strip down the inner front face (the old strip's part).
        b.add(rbox(0.1, 2.6, 0.08, bevel=0.3, segs=1), glow, body, at="Body",
              local=tr(s * 2.27, 2.1, 0.44) @ rot(0, 0, s * 6))
        b.add(rbox(0.1, 2.6, 0.08, bevel=0.3, segs=1), glow, body, at="Body",
              local=tr(s * 2.27, 2.1, -0.44) @ rot(0, 0, s * 6))
        # Spire cap: a faceted four-sided crystal tip, leaning out a little.
        cap = loft([(0.0, 0.34, 0.34, 1.0), (0.25, 0.3, 0.3, 1.0), (1.05, 0.02, 0.02, 1.0)], segs=4,
                   cap0=0.0, cap1=None)
        b.add(cap, "trim", body, at="Body", local=lean @ tr(0, 3.56, 0) @ rot(0, 45, s * -16))

    # -- Ring: a chamfered band with a stepped inner lip, standing upright
    # and facing +Z (lathe round Y, then turned so Y -> Z).
    ring = b.bone("Ring")
    stand = rot(90, 0, 0)
    band = lathe([(2.06, -0.12), (2.06, 0.12), (2.12, 0.17), (2.42, 0.17), (2.53, 0.09), (2.53, -0.09),
                  (2.42, -0.17), (2.12, -0.17), (2.06, -0.12)], segs=56, cap0=False, cap1=False)
    b.add(band, "paint", ring, at="Ring", local=stand)
    # Raised rims on both faces.
    for zf in (-1, 1):
        b.add(torus(2.3, 0.035, segs=56, minor_segs=4), "trim", ring, at="Ring", local=tr(0, 0, zf * 0.17) @ stand)
    # The lit inner channel (the old inner glow ring's part).
    b.add(lathe([(1.97, -0.06), (1.97, 0.06), (2.07, 0.06), (2.07, -0.06), (1.97, -0.06)], segs=56,
                cap0=False, cap1=False), "part:0/9/1", ring, at="Ring", local=stand)
    # Eight clamp emitters, each a bracket over the band with a crystal
    # pointing in toward the field.
    for i, glow in enumerate(EMITTERS):
        a = 45 * i
        place = rot(0, 0, a)
        b.add(rbox(0.6, 0.36, 0.48, bevel=0.2, segs=1), "trim", ring, at="Ring", local=place @ tr(2.32, 0, 0))
        b.add(rbox(0.16, 0.42, 0.52, bevel=0.25, segs=1), "paint", ring, at="Ring", local=place @ tr(2.6, 0, 0))
        crystal = loft([(0.0, 0.07, 0.11, 1.0), (0.12, 0.08, 0.13, 1.0), (0.3, 0.01, 0.02, 1.0)], segs=4,
                       cap0=0.0, cap1=None)
        # Loft runs along +Y: turn it to point inward (-X in emitter space).
        b.add(crystal, glow, ring, at="Ring", local=place @ tr(2.06, 0, 0) @ rot(0, 0, 90))
        for zf in (-1, 1):
            b.add(cylinder(0.035, 0.03, 0.03, segs=6), "paint", ring, at="Ring",
                  local=place @ tr(2.45, 0.1, zf * 0.24) @ rot(zf * 90, 0, 0))

    # The field (see-through spinning discs) and its pulsing heart.
    for path in ("0/9/18/0/0", "0/9/18/1/0", "0/9/18/2/0", "0/9/18/3"):
        b.keep_part(path)
