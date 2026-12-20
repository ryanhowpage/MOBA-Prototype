"""Prism Koi (river camp, visuals/prism_koi_model.gd): a robotic chrome koi.
A plated, deep-bellied body ringed with scale bands, a swept dorsal fin of
ribbed plate, broad pectoral fins and small pelvic fins, a round mouth ring
with two barbels, a lit prism crest and lenses on its head, and a
segmented tail stock ending in a forked tail of two swept lobes.

Pivots: Body (PrismKoiModel rolls it), Tail (swings to swim; faster while
it flees). The tail stock and fin hang on Tail so the swing reads.
"""

from vm import cylinder, ellipsoid, loft, rot, scl, slab, tr, tube

DARK = "rgb:4A4560"
GLOW = "part:0/4"


def plate(outline, depth, bevel=0.01):
    return slab(outline, depth, bevel=bevel, segs=1)


def along_z(rings, segs=16, cap0=0.4, cap1=0.4):
    """A loft along +Z: rings (z, half width, half height, squareness[, x, y])."""
    out = []
    for r in rings:
        z, rx, ry, n = r[:4]
        cy = r[5] if len(r) > 5 else 0.0
        out.append((z, rx, ry, n, 0.0, -cy))
    return loft(out, segs=segs, cap0=cap0, cap1=cap1), rot(90, 0, 0)


def side_plane(outline, depth, bevel=0.008):
    """An outline (u, v) laid in the YZ plane as (z=u, y=v): dorsal and tail fins."""
    return plate(outline, depth, bevel=bevel), rot(0, -90, 0)


def build(b):
    body = b.bone("Body")
    # -- Body: deep in front, slim at the tail stock; a slightly flat belly.
    hull, turn = along_z([
        (-0.72, 0.15, 0.17, 2.2, 0.0, 0.02),
        (-0.45, 0.25, 0.27, 2.2, 0.0, 0.02),
        (-0.1, 0.36, 0.36, 2.3, 0.0, 0.01),
        (0.25, 0.41, 0.38, 2.4, 0.0, 0.0),
        (0.6, 0.38, 0.34, 2.4, 0.0, -0.01),
        (0.88, 0.28, 0.25, 2.2, 0.0, -0.02),
        (1.0, 0.18, 0.16, 2.0, 0.0, -0.03),
    ], segs=20, cap0=0.2, cap1=0.5)
    b.add(hull, "paint", body, at="Body", local=turn)
    # Scale bands: raised rings round the body, sized to its sections.
    for z, rx, ry in ((-0.5, 0.265, 0.285), (-0.2, 0.345, 0.355), (0.12, 0.4, 0.385), (0.44, 0.405, 0.37)):
        b.add(cylinder(rx + 0.012, rx + 0.012, 0.04, segs=20, n=2.3), DARK, body, at="Body",
              local=tr(0, 0, z) @ rot(90, 0, 0) @ tr(0, -0.02, 0) @ _squash(1.0, 1.0, ry / rx))
    # Gill plates behind the head.
    for s in (-1, 1):
        gill = [(0.0, -0.18), (0.1, -0.2), (0.16, 0.0), (0.1, 0.2), (0.0, 0.22), (0.05, 0.0)]
        b.add(plate(gill, 0.03, bevel=0.008), "paint+metal", body, at="Body",
              local=tr(s * 0.385, -0.01, 0.62) @ rot(0, s * 72, 0))
    # Mouth ring and barbels.
    b.add(cylinder(0.11, 0.09, 0.07, segs=14, bevel=0.015), DARK, body, at="Body",
          local=tr(0, -0.05, 1.0) @ rot(90, 0, 0))
    for s in (-1, 1):
        b.add(tube([(s * 0.08, -0.1, 0.98), (s * 0.16, -0.16, 1.06), (s * 0.24, -0.24, 1.05), (s * 0.3, -0.3, 0.98)],
                   0.012, segs=5, radii=[0.016, 0.012, 0.008, 0.004]), "paint+metal", body, at="Body")
    # Head: a lit prism crest along the brow and two round lenses.
    crest = ellipsoid(0.07, 0.07, 0.3, segs=6, rings=4)
    b.add(crest, GLOW, body, at="Body", local=tr(0, 0.32, 0.62) @ rot(-8, 0, 0))
    b.add(plate([(-0.09, 0.0), (0.09, 0.0), (0.05, 0.03), (-0.05, 0.03)], 0.5, bevel=0.01), DARK, body,
          at="Body", local=tr(0, 0.27, 0.62) @ rot(-8, 0, 0))
    for s in (-1, 1):
        b.add(cylinder(0.075, 0.07, 0.03, segs=12, bevel=0.008), DARK, body, at="Body",
              local=tr(s * 0.3, 0.1, 0.78) @ rot(0, 0, s * -90))
        b.add(ellipsoid(0.055, 0.055, 0.03, segs=10, rings=6), GLOW, body, at="Body",
              local=tr(s * 0.325, 0.1, 0.78) @ rot(0, s * 62, 0))
    # Dorsal fin: a swept ribbed plate along the back.
    dorsal = [(0.0, 0.0), (0.42, 0.0), (0.34, 0.12), (0.18, 0.26), (0.02, 0.22), (-0.12, 0.12)]
    sl, side = side_plane(dorsal, 0.035)
    b.add(sl, "paint+metal", body, at="Body", local=tr(0, 0.34, -0.25) @ side)
    for k in range(4):
        z = -0.1 + k * 0.11
        b.add(tube([(0, 0.36, z), (0, 0.5 + 0.05 * (k < 2), z + 0.02 - 0.03 * k)], 0.012, segs=5,
                   radii=[0.018, 0.006]), DARK, body, at="Body")
    # Pectoral fins: broad swept plates with dark membranes.
    for s in (-1, 1):
        fin = [(0.0, -0.08), (0.3, -0.14), (0.42, -0.04), (0.36, 0.08), (0.12, 0.1), (0.0, 0.08)]
        place = tr(s * 0.36, -0.12, 0.3) @ rot(0, s * 28, 0) @ rot(0, 0, s * -12) @ rot(90, 0, 0)
        b.add(plate(_mx(fin, s), 0.03, bevel=0.008), "paint+metal", body, at="Body", local=place)
        b.add(plate(_mx([(0.06, -0.05), (0.3, -0.1), (0.34, 0.03), (0.1, 0.06)], s), 0.035, bevel=0.006), DARK,
              body, at="Body", local=place)
        # Pelvic fins, swept back and down.
        pel = [(0.0, -0.03), (0.16, -0.06), (0.18, 0.02), (0.0, 0.04)]
        b.add(plate(_mx(pel, s), 0.025, bevel=0.006), "paint+metal", body, at="Body",
              local=tr(s * 0.18, -0.3, -0.1) @ rot(0, s * -40, 0) @ rot(0, 0, s * -40) @ rot(90, 0, 0))

    # -- Tail: a segmented stock and a forked tail of two swept lobes.
    tail = b.bone("Tail")
    stock, turn = along_z([
        (0.06, 0.15, 0.17, 2.2), (-0.12, 0.12, 0.14, 2.2), (-0.28, 0.08, 0.1, 2.0),
    ], segs=14, cap0=0.2, cap1=0.3)
    b.add(stock, "paint", tail, at="Tail", local=turn)
    b.add(cylinder(0.14, 0.14, 0.03, segs=14), DARK, tail, at="Tail",
          local=tr(0, 0, -0.08) @ rot(90, 0, 0) @ _squash(1.0, 1.0, 1.12))
    for s in (-1, 1):
        lobe = [(0.0, 0.0), (-0.2, s * 0.12), (-0.48, s * 0.42), (-0.6, s * 0.48), (-0.5, s * 0.2), (-0.36, s * 0.04)]
        if s < 0:
            lobe = list(reversed(lobe))
        sl, side = side_plane(lobe, 0.035)
        b.add(sl, "paint+metal", tail, at="Tail", local=tr(0, 0, -0.24) @ side)
        b.add(tube([(0, 0, -0.26), (0, s * 0.22, -0.52), (0, s * 0.42, -0.8)], 0.012, segs=5,
                   radii=[0.018, 0.012, 0.005]), DARK, tail, at="Tail")
    b.add(tube([(0, 0, -0.27), (0, 0.0, -0.6)], 0.012, segs=5, radii=[0.016, 0.005]), GLOW, tail, at="Tail")



def _squash(x, y, z):
    return scl(x, y, z)


def _mx(outline, s):
    """An outline mirrored across X for the left side (kept counter-clockwise)."""
    if s > 0:
        return outline
    return [(-u, v) for u, v in reversed(outline)]
