"""Minor B (Drift Jelly): a feral deep-space medusa. Made by Opus 5.6 (Dec 2026).

A lobed, see-through bell over a lit nucleus and four glowing loops, striped
like a compass jellyfish, with scowling eyes in a dark mask, a scalloped skirt,
three frilled mouth arms and stinging tendrils. The leader (minor_b_leader)
has eight lobes and tendrils, a helmet of horn plates and the spinning crystal
crown.

Pivots: Body (bob), Core (pulse), Eye, tendril*/tip* (drift, trail, lash),
Halo (spin, leader), Skirt (the bell's edge, pulses), arm*/armtip* (the mouth
arms).
"""

import math

import bmesh
import vm
from vm import lerp, rot, smoothstep, tr
from voyagers import o6kit as k

from npcs._o6 import flat_tone, tone

R, H = 0.74, 0.64          # the bell's radius and height over Body
FLESH = "E4DCF2"           # NpcModels.JELLY_FLESH: the paint under the soft parts
FRONT = math.pi / 2.0      # +Z, the way it faces


def ramp(*stops, by=lambda co: co.y):
    """Paint that runs through (value, color) stops, `by` a coordinate."""
    stops = [(v, tone(c, FLESH)) for v, c in stops]

    def fn(co):
        x = by(co)
        if x <= stops[0][0]:
            return stops[0][1]
        for (a, ca), (b, cb) in zip(stops, stops[1:]):
            if x <= b:
                t = smoothstep(a, b, x)
                return tuple(lerp(p, q, t) for p, q in zip(ca, cb))
        return stops[-1][1]
    return fn


class Bell:
    """The bell's surface: angle `a` round it and height share `t` (0 the
    edge, 1 the crown). Grooves run between the lobes; one lobe faces front."""

    def __init__(self, lobes):
        self.n = lobes

    def groove(self, i):
        return FRONT + 2.0 * math.pi * (i + 0.5) / self.n

    def lobe(self, i):
        return FRONT + 2.0 * math.pi * i / self.n

    def at(self, a, t, lift=0.0):
        # Widest a little above the edge, tucked in under it, fuller than a
        # half ball toward the crown.
        f = lerp(-0.16, 0.5 * math.pi, t)
        r = R * max(math.cos(f), 0.0) ** 0.86
        y = H * (math.sin(f) + 0.16) / 1.16
        puff = abs(math.cos(0.5 * self.n * (a - FRONT))) ** 0.7
        r *= 1.0 - 0.085 * (1.0 - puff) * (1.0 - t ** 2.2)
        y -= 0.025 * (1.0 - puff) * (1.0 - t)
        # Lift along a rough normal.
        r += lift * math.cos(f)
        y += lift * math.sin(f)
        return (math.cos(a) * r, y, math.sin(a) * r)

    def mesh(self, segs, rings):
        bm = bmesh.new()
        rows = [[bm.verts.new(self.at(FRONT + 2.0 * math.pi * i / segs, 0.985 * j / rings)) for i in range(segs)]
                for j in range(rings + 1)]
        for p, q in zip(rows, rows[1:]):
            for i in range(segs):
                j = (i + 1) % segs
                bm.faces.new((p[i], p[j], q[j], q[i]))
        top = bm.verts.new((0.0, self.at(0.0, 1.0)[1], 0.0))
        low = bm.verts.new((0.0, 0.14, 0.0))
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((rows[-1][i], rows[-1][j], top))
            bm.faces.new((rows[0][j], rows[0][i], low))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return bm


def ruffle(length, w0, w1, waves, amp, turn, steps):
    """A frilled ribbon hanging down -Y, wavy at both edges, closed."""
    g = []
    for s in (-1.0, -0.4, 0.4, 1.0):
        row = []
        for j in range(steps + 1):
            u = j / steps
            w = lerp(w0, w1, u ** 1.3)
            a = math.radians(turn * u)
            z = amp * abs(s) ** 1.5 * math.sin(waves * 2.0 * math.pi * u + (0.0 if s < 0 else 1.9)) * (0.5 + w / w0 * 0.5)
            x = s * w
            row.append((x * math.cos(a) - z * math.sin(a), -length * u, x * math.sin(a) + z * math.cos(a)))
        g.append(row)
    return vm.merge(*k.shell(g, 0.012))


def build(b):
    leader = b.id.endswith("_leader")
    n = 8 if leader else 6
    bell = Bell(n)
    body, core, eye, skirt = b.bone("Body"), b.bone("Core"), b.bone("Eye"), b.bone("Skirt")
    glow = "part:" + b.path("tendril0") + "/0"
    flesh = "part:" + b.path("Skirt") + "/0"

    # ---- the bell, its markings and what glows inside it
    b.add(bell.mesh(48, 9), "paint", body, at="Body")
    stripe = ramp((0.05, "3E1C58"), (0.34, "5E2F80"), (0.60, "7C46A4"))
    for i in range(n):
        a = bell.lobe(i)
        half = math.pi / n
        if i:   # the front lobe carries the face
            # A chevron: two broad bars from the edge that meet up the lobe,
            # tapered to points. Raised, so it survives the far mesh detail.
            for s in (-1.0, 1.0):
                g = []
                for c in (-1.0, 1.0):
                    col = []
                    for j in range(9):
                        u = j / 8.0
                        off = s * lerp(0.60, 0.11, u ** 0.85) + c * 0.19 * math.sin(math.pi * lerp(0.03, 0.97, u ** 0.8)) ** 0.6
                        col.append(bell.at(a + off * half, lerp(0.07, 0.74 if not leader else 0.52, u), 0.022))
                    g.append(col)
                b.add(k.shell(g, 0.04)[0], flesh, body, at="Body", color=stripe, ao=False)
            for t, r in ((0.17, 0.03), (0.31, 0.022)):
                p = bell.at(a, t, 0.004)
                b.add(vm.ellipsoid(r, r, r, 5, 3), flesh, body, at="Body", local=tr(*p), color=flat_tone("CDBFEA", FLESH), ao=False)
        # The canal in the groove, forking toward the edge.
        g = bell.groove(i)
        top = 0.78 if not leader else 0.56
        b.add(vm.tube([bell.at(g, lerp(0.24, top, j / 5.0), 0.006) for j in range(6)], 0.018, 4,
                      [0.022, 0.022, 0.02, 0.018, 0.015, 0.008]), glow, body, at="Body", ao=False)
        for s in (-1.0, 1.0):
            b.add(vm.tube([bell.at(g + s * half * x, t, 0.004) for x, t in ((0.0, 0.25), (0.09, 0.17), (0.14, 0.02))], 0.014, 4,
                          [0.018, 0.015, 0.009]), glow, body, at="Body", ao=False)
    # Four glowing loops round the nucleus (a moon jelly's clover).
    for i in range(4):
        a = FRONT + math.pi * (0.25 + 0.5 * i)
        pts = [(0.17 * math.cos(q), 0.0, 0.13 * math.sin(q)) for q in [math.radians(-145 + 290 * j / 7.0) for j in range(8)]]
        b.add(vm.tube(pts, 0.028, 4), glow, body, at="Body", local=rot(0, -math.degrees(a), 0) @ tr(0.40, 0.17, 0) @ rot(0, 0, -20), ao=False)
    # The dark floor under the bell, ribbed, with the mouth stalk.
    b.add(vm.lathe([(0.66, 0.03), (0.60, -0.015), (0.40, 0.01), (0.22, -0.01), (0.16, -0.08), (0.18, -0.13), (0.10, -0.15)], 18), flesh, body, at="Body",
          color=ramp((-0.14, "B07CC8"), (-0.05, "5A2F78"), (0.03, "2E1A44")))
    for i in range(n):
        a = 2.0 * math.pi * i / n
        # A muscle collar where each tendril grows out.
        b.add(vm.lathe([(0.06, -0.13), (0.09, -0.08), (0.06, 0.0)], 8), flesh, body, at="Body",
              local=tr(math.cos(a) * 0.5, 0.01, math.sin(a) * 0.5), color=ramp((-0.13, "B88AD2"), (-0.03, "44245E")))

    # ---- the nucleus: a cut gem in an orbiting hoop
    b.add(vm.ellipsoid(0.23, 0.27, 0.23, 9, 6), "part:Core", core, at="Core", ao=False, flat=True)
    b.add(vm.moved(vm.torus(0.29, 0.018, 18, 4), rot(20, 0, 14)), "part:Core", core, at="Core", ao=False)

    # ---- the face: narrow lit eyes under a heavy brow, in a dark mask
    e0 = b.pos("Eye") - b.pos("Body")
    eg = "part:" + b.path("Eye") + "/0"
    mask = ramp((-0.13, "2A1540"), (0.05, "3A1D54"), (0.15, "6A3A8E"))
    g = []
    for i in range(11):
        s = i / 5.0 - 1.0
        lo = 0.205 + 0.07 * abs(s) ** 1.5 - 0.035 * math.exp(-(s / 0.25) ** 2)
        hi = max(lo + 0.012, 0.345 + 0.07 * abs(s) - 0.02 * math.exp(-(s / 0.2) ** 2) - 0.11 * max(abs(s) - 0.62, 0.0) / 0.38)
        g.append([tuple(q - e for q, e in zip(bell.at(FRONT - s * 0.52, lerp(lo, hi, j / 4.0), 0.014 + 0.012 * math.sin(math.pi * j / 4.0)), e0)) for j in range(5)])
    b.add(vm.merge(*k.shell(g, 0.03)), flesh, eye, at="Eye", color=mask)
    for s in (-1.0, 1.0):
        p = bell.at(FRONT - s * 0.245, 0.285, 0.028)
        place = tr(*[q - e for q, e in zip(p, e0)]) @ rot(-22, s * 14, s * 17)
        b.add(vm.ellipsoid(0.104, 0.062, 0.038, 12, 6), eg, eye, at="Eye", local=place, ao=False)
        lid = [(-0.115, 0.012, 0.012), (-0.06, 0.05, 0.03), (0.0, 0.062, 0.036), (0.07, 0.052, 0.028), (0.135, 0.03, 0.002)]
        b.add(vm.tube([(s * x, y, z) for x, y, z in lid], 0.03, 7, [0.022, 0.034, 0.036, 0.03, 0.012]), flesh, eye, at="Eye", local=place,
              color=flat_tone("8A55AE", FLESH))
        b.add(vm.tube([(s * x, -y * 1.08, z * 0.9) for x, y, z in lid], 0.02, 5, [0.014, 0.022, 0.023, 0.019, 0.008]), flesh, eye, at="Eye", local=place,
              color=flat_tone("532A70", FLESH))

    # ---- the skirt: a rolled edge and scalloped flaps, two to a lobe
    segs = n * 12
    g = []
    for i in range(segs + 1):
        a = FRONT + 2.0 * math.pi * i / segs
        w = abs(math.sin(n * (a - FRONT)))
        drop = 0.055 + 0.115 * w ** 0.75
        flare = 0.035 + 0.03 * w
        x, y, z = bell.at(a, 0.0)
        r0 = math.hypot(x, z)
        col = []
        for j in range(4):
            u = j / 3.0
            r = r0 + 0.012 + flare * math.sin(u * 2.3)
            col.append((math.cos(a) * r, y + 0.045 - drop * u - 0.045 * u, math.sin(a) * r))
        g.append(col)
    out, back = k.shell(g, 0.022)
    b.add(vm.merge(out, back), flesh, skirt, at="Skirt",
          color=ramp((-0.165, "E4D2F0"), (-0.125, "C08CD4"), (-0.075, "6A3690"), (0.0, "54287A"), (0.05, "9A62BE")))
    for i in range(2 * n):
        a = FRONT + math.pi * (i + 0.5) / n
        x, y, z = bell.at(a, 0.0)
        r = math.hypot(x, z) + 0.058
        b.add(vm.ellipsoid(0.028, 0.028, 0.02, 5, 3), flesh, skirt, at="Skirt",
              local=tr(math.cos(a) * r, y - 0.045, math.sin(a) * r), color=flat_tone("E4DCF2", FLESH), ao=False)

    # ---- the mouth arms: frilled ribbons on a fleshy cord
    frill = ramp((-0.36, "E2B4E6"), (-0.15, "D79ADA"), (0.0, "B070C0"))
    fringe = ramp((-0.36, "E4DCF2"), (0.0, "E2B4E6"))
    for i in range(3):
        arm, end = "arm%d" % i, "armtip%d" % i
        ab, eb = b.bone(arm), b.bone(end)
        b.add(vm.merge(ruffle(0.36, 0.115, 0.105, 2.1, 0.055, 50, 11), vm.tube([(0, 0.03, 0), (0, -0.17, 0), (0, -0.35, 0)], 0.04, 5, [0.05, 0.04, 0.034])),
              flesh, ab, at=arm, color=frill, ao=False)
        b.add(vm.merge(ruffle(0.36, 0.088, 0.02, 2.2, 0.05, 60, 11), vm.tube([(0, 0.01, 0), (0, -0.16, 0), (0, -0.33, 0)], 0.03, 5, [0.034, 0.024, 0.008])),
              flesh, eb, at=end, local=rot(0, -50, 0), color=fringe, ao=False)

    # ---- the tendrils: a banded strand, then a lit stinging tip with barbs
    def bands(co):
        t = 0.5 + 0.5 * math.cos(co.y * 2.0 * math.pi / 0.18)
        return tuple(lerp(p, q, t ** 2) for p, q in zip(tone("5E3288", FLESH), tone("C79AE0", FLESH)))
    for i in range(n):
        root, tip = "tendril%d" % i, "tip%d" % i
        rb, tb = b.bone(root), b.bone(tip)
        ys = [-0.09 * j for j in range(7)]
        rad = [(0.056 if j % 2 == 0 else 0.042) * lerp(1.0, 0.8, j / 6.0) for j in range(6)] + [0.03]
        b.add(vm.tube([(0, y, 0) for y in ys], 0.05, 6, rad), flesh, rb, at=root, color=bands)
        b.add(vm.lathe([(0.052, 0.045), (0.066, 0.01), (0.05, -0.035), (0.03, -0.06)], 8), glow, tb, at=tip, ao=False)
        b.add(vm.tube([(0, 0, 0), (0, -0.14, 0.0), (0.015, -0.28, 0.0), (0.05, -0.39, 0.0), (0.105, -0.44, 0.0)], 0.036, 5,
                      [0.034, 0.03, 0.036, 0.026, 0.003]), glow, tb, at=tip, ao=False)
        for y, q in ((-0.12, 0), (-0.21, 180)):
            b.add(vm.tube([(0.02, 0, 0), (0.055, 0.012, 0), (0.085, 0.045, 0)], 0.014, 3, [0.02, 0.013, 0.002]), glow, tb, at=tip,
                  local=tr(0, y, 0) @ rot(0, q, 0), ao=False)

    # ---- the crown of the bell
    if not leader:
        # A soft star of eight bumps round one bright pore.
        b.add(vm.lathe([(0.17, -0.035), (0.15, 0.0), (0.10, 0.015), (0.06, 0.0)], 18), flesh, body, at="Body", local=tr(0, H, 0),
              color=ramp((0.02, "B27CCC"), (0.12, "5E2F80"), by=lambda co: math.hypot(co.x, co.z)))
        b.add(vm.ellipsoid(0.065, 0.035, 0.065, 10, 5), glow, body, at="Body", local=tr(0, H + 0.004, 0), ao=False)
        return
    plate = ramp((0.28, "8C6AA6"), (0.44, "C6A8D4"), (0.62, "E4D2EA"))
    for i in range(n):
        # Horn plates: a pointed leaf on every lobe, a smaller one between.
        a = bell.lobe(i)
        g = []
        for c in range(3):
            s = c - 1.0
            g.append([bell.at(a + math.pi / n * 0.98 * s * w, t, 0.03 + (0.026 if c == 1 else 0.0) + 0.02 * (1.0 - u))
                      for u, t, w in ((0.0, 0.40 if i else 0.47, 0.06), (0.25, 0.49 if i else 0.53, 0.55), (0.55, 0.62, 0.88), (0.8, 0.75, 0.95), (1.0, 0.88, 0.95))])
        b.add(vm.merge(*k.shell(g, 0.045)), flesh, body, at="Body", color=plate, flat=True)
    b.add(vm.lathe([(0.20, -0.06), (0.21, -0.01), (0.16, 0.04), (0.10, 0.05)], 16), flesh, body, at="Body", local=tr(0, H, 0),
          color=ramp((-0.05, "6A4488"), (0.04, "C6A8D4")))
    b.add(k.crystal(0.24, 0.085, 6), glow, body, at="Body", local=tr(0, H + 0.02, 0) @ rot(-90), ao=False, flat=True)

    # The spinning crown: a horn band, four tall crystals in claws, four small.
    halo = b.bone("Halo")
    hg = "part:%s/0" % b.path("Halo")
    b.add(vm.band(-0.032, 0.032, 0.515, 0.515, 2.0, 0.06, 32), flesh, halo, at="Halo", color=flat_tone("6A4488", FLESH), flat=True)
    b.add(vm.torus(0.522, 0.016, 32, 4), hg, halo, at="Halo", ao=False)
    for i in range(8):
        big = i % 2 == 0
        place = rot(0, 45 * i, 0) @ tr(0.485, 0.0, 0)
        b.add(k.crystal(0.32 if big else 0.16, 0.062 if big else 0.042, 5, w=0.1 if big else 0), hg, halo, at="Halo", local=place @ rot(0, 0, -10) @ rot(-90), ao=False, flat=True)
        if big:
            for z in (-1.0, 1.0):
                b.add(vm.tube([(0.02, -0.03, z * 0.075), (0.045, 0.05, z * 0.075), (0.03, 0.13, z * 0.035)], 0.018, 5, [0.022, 0.018, 0.004]), flesh, halo,
                      at="Halo", local=place, color=flat_tone("C6A8D4", FLESH))
