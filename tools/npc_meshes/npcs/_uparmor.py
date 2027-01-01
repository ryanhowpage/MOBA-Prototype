"""The heavier looks lane minions wear as a match goes on (Minion.look).

Each look is the minion of minute zero plus more: "armored" (steel plates
over the joints, a bigger weapon), "heavy" (gunmetal slabs, a second weapon)
and "super" (the heavy look under an ochre crest and lit banners, worn by
super minions only). Made by Opus 5.6 (Jan 2027).

Everything here is painted on the surfaces the minion already draws ("paint"
and the team light), so no look costs a draw call more than another. All of
it stays above the blades' sweep, inside about the old footprint, and on the
old pivots, so CreepAnim's moves fit every look.
"""

import math

import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs._o6 import MINION, flat_tone

STEEL = flat_tone("7E8798", MINION)
DARK = flat_tone("4B5160", MINION)
GUN = flat_tone("363B47", MINION)
BLACK = flat_tone("23262E", MINION)
OCHRE = flat_tone("A9854A", MINION)


class Kit:
    """Adds painted and lit pieces to a minion's nodes."""

    def __init__(self, b, team):
        self.b, self.team = b, team

    def on(self, node, bm, local=None, color=None, at=None):
        self.b.add(bm, "paint", self.b.bone(node), at=at or node, local=local, color=color, flat=True)

    def lit(self, node, bm, local=None, at=None, role=None):
        self.b.add(bm, role or self.team, self.b.bone(node), at=at or node, local=local, ao=False, flat=True)


def flip(outline, s):
    """A right-side outline, mirrored for the left (s = -1)."""
    return outline if s > 0 else [(-x, y) for x, y in outline][::-1]


def lapped(a0, a1, rx, ry, z0, z1, flare=0.05, thick=0.05, y=-0.04):
    """A curved plate over a hull along Z, from angle a0 to a1 off the top."""
    g = []
    for j in range(7):
        a = math.radians(lerp(a0, a1, j / 6))
        g.append([((rx + flare * t) * math.sin(a), y + (ry + flare * t) * math.cos(a), lerp(z0, z1, t)) for t in (0.0, 0.5, 1.0)])
    out, back = k.shell(g, thick)
    return vm.merge(out, back)


def horn(points, r):
    """A tapering spike through `points`."""
    n = len(points)
    return vm.tube(points, r, 6, [r * (1.0 - 0.9 * i / (n - 1)) for i in range(n)])


def banner(kit, node, foot, height, s, size=1.0, lean=-0.18):
    """A dark pole with an ochre cap and a tall lit team flag."""
    x, y, z = foot
    top = (x + s * 0.06, y + height, z + lean)
    kit.on(node, vm.tube([foot, top], 0.030, 6), color=GUN)
    kit.on(node, vm.ellipsoid(0.060, 0.075, 0.060, 6, 4), local=tr(*top), color=OCHRE)
    flag = [(0, 0), (0, 0.46), (-0.30, 0.40), (-0.20, 0.25), (-0.34, 0.08)]
    kit.lit(node, k.plate([(u * size, v * size) for u, v in flag], 0.03, 0.006),
            tr(x + s * 0.045, y + height - 0.52 * size, z + lean * 0.85) @ rot(0, -90 + s * 14, 0))


# ---------------------------------------------------------------- melee

def melee(b, look):
    kit = Kit(b, b.node(b.path("blade_l") + "/1")["role"])
    heavy = look != "armored"
    plate = DARK if heavy else STEEL
    shield = tr(0, 0.05, 0.66) @ rot(-14, 0, 0)
    for s in (-1, 1):
        # Shoulder guards: two lapped plates over each flank, ochre lipped.
        for i, (z0, z1) in enumerate(((0.36, -0.06), (0.00, -0.44))):
            r = (0.76, 0.70)[i] + (0.02 if heavy else 0.0)
            bm = lapped(s * 30, s * 98, r, r, z0, z1)
            kit.on("Body", bm, color=plate)
            rim = [((r + 0.055) * math.sin(math.radians(s * a)), -0.04 + (r + 0.055) * math.cos(math.radians(a)), z1 - 0.005) for a in (32, 54, 76, 96)]
            kit.on("Body", vm.tube(rim, 0.030, 5), color=OCHRE)
        # Wings widen the shield; the lit edge still shows between them.
        o = flip([(0.0, 0.50), (0.0, -0.20), (0.13, -0.06), (0.20, 0.22), (0.16, 0.46), (0.06, 0.62)], s)
        kit.on("Body", k.plate(o, 0.12, 0.025), local=shield @ tr(s * 0.79, 0.0, -0.26) @ rot(0, s * 38, 0), color=plate)
        # A broad cleaver plate over each blade's spine.
        key = "blade_r" if s > 0 else "blade_l"
        yaw = rot(0, s * -8, 0)
        cleaver = [(0.10, -0.10), (0.62, -0.08), (1.10, 0.02), (0.96, 0.20), (0.52, 0.27), (0.10, 0.20)]
        kit.on(key, k.plate(cleaver, 0.15, 0.03), local=yaw @ tr(0, 0.02, 0.10) @ rot(0, -90, 0), color=plate)
        kit.on(key, k.block(0.17, 0.10, 0.14, 0.02), local=yaw @ tr(0, 0.16, 0.62), color=OCHRE)
    if not heavy:
        # Short ram studs where the heavy look grows tusks.
        for s in (-1, 1):
            kit.on("Body", vm.ellipsoid(0.15, 0.13, 0.15, 8, 5), local=tr(s * 0.56, 0.68, 0.52), color=STEEL)
            kit.on("Body", horn([(s * 0.56, 0.70, 0.54), (s * 0.68, 0.84, 0.66), (s * 0.72, 0.92, 0.84)], 0.095), color=OCHRE)
        return
    for s in (-1, 1):
        # Slabs along the back, either side of the lit spine.
        for z, h in ((0.14, 0.60), (-0.20, 0.55), (-0.52, 0.40)):
            kit.on("Body", k.shard([(s * 0.13, h, z + 0.16), (s * 0.42, h - 0.12, z + 0.16), (s * 0.13, h - 0.04, z - 0.16), (s * 0.40, h - 0.16, z - 0.16),
                                    (s * 0.17, h + 0.17, z - 0.08), (s * 0.36, h + 0.06, z - 0.10)], 0.018), color=GUN)
        # Ram tusks on the shield's shoulders.
        kit.on("Body", horn([(s * 0.52, 0.66, 0.50), (s * 0.70, 0.84, 0.66), (s * 0.70, 0.90, 0.92), (s * 0.58, 0.84, 1.14)], 0.105), color=OCHRE)
        kit.on("Body", vm.ellipsoid(0.15, 0.13, 0.15, 8, 5), local=tr(s * 0.52, 0.66, 0.50), color=GUN)
        # A second blade over the first.
        key = "blade_r" if s > 0 else "blade_l"
        yaw = rot(0, s * -2, 0)
        upper = [(0.0, 0.0), (0.46, -0.02), (0.84, 0.05), (1.16, -0.05), (1.00, 0.15), (0.56, 0.19), (0.0, 0.14)]
        kit.on(key, k.plate(upper, 0.07, 0.022), local=yaw @ tr(s * 0.05, 0.26, 0.04) @ rot(0, -90, 0), color=STEEL)
        kit.lit(key, vm.tube([(s * 0.05, y, z) for z, y in ((0.40, 0.235), (0.80, 0.295), (1.14, 0.20))], 0.022, 5, [0.012, 0.024, 0.006]), yaw, role=b.node(b.path(key) + "/1")["role"])
    # A thick brow over the slit.
    kit.on("Body", k.shard([(-0.60, 0.46, 0.10), (0.60, 0.46, 0.10), (-0.70, 0.62, 0.02), (0.70, 0.62, 0.02), (-0.50, 0.92, -0.02), (0.50, 0.92, -0.02),
                            (-0.40, 0.56, 0.22), (0.40, 0.56, 0.22), (-0.26, 0.88, 0.12), (0.26, 0.88, 0.12)], 0.022), local=shield, color=DARK)
    if look != "super":
        return
    # The crest: an ochre fan over the brow with a lit blade in the middle.
    crest = shield @ tr(0, 0.86, 0.02) @ rot(-12, 0, 0)
    for a, h in ((-52, 0.40), (-27, 0.54), (27, 0.54), (52, 0.40)):
        kit.on("Body", k.plate([(-0.075, 0.0), (0.075, 0.0), (0.095, h * 0.6), (0.0, h), (-0.095, h * 0.6)], 0.07, 0.016), local=crest @ rot(0, 0, -a) @ tr(0, 0.06, 0), color=OCHRE)
    kit.lit("Body", k.plate([(-0.07, 0.0), (0.07, 0.0), (0.09, 0.40), (0.0, 0.68), (-0.09, 0.40)], 0.09, 0.016), crest)
    for s in (-1, 1):
        banner(kit, "Body", (s * 0.44, 0.30, -0.46), 1.05, s, 1.15)


# ---------------------------------------------------------------- caster

def wing(kit, m, s, outline, lead, color, edge, light):
    flat = m @ rot(90, 0, 0)
    kit.on("Body", vm.slab(flip(outline, s), 0.075, 0.016, 1), local=flat, color=color)
    kit.on("Body", vm.slab(flip(lead, s), 0.120, 0.018, 1), local=flat, color=edge)
    kit.lit("Body", vm.tube([(s * x, 0, y) for x, y in light], 0.024, 5, [0.016, 0.026, 0.008]), m)


def caster(b, look):
    kit = Kit(b, b.node(b.path("Ring") + "/0")["role"])
    heavy = look != "armored"
    plate = DARK if heavy else STEEL
    # Shoulder leaves standing off the petals; the gyroscope clears them.
    for yaw in (45, 135, 225, 315):
        g = []
        for j in range(7):
            a = math.radians(yaw + 33 * (j / 3.0 - 1.0))
            g.append([(math.sin(a) * r, y, math.cos(a) * r) for y, r in ((0.04, 0.535), (0.20, 0.545), (0.38, 0.47))])
        out, back = k.shell(g, 0.045)
        kit.on("Body", vm.merge(out, back), color=plate)
        kit.on("Body", k.block(0.16, 0.07, 0.05, 0.012), local=rot(0, yaw, 0) @ tr(0, 0.06, 0.555), color=OCHRE)
    for s in (-1, 1):
        # Plated wings, broader than the old blades, with ochre tips.
        m = tr(s * 0.42, 0.05, -0.18) @ rot(0, s * 28, 0) @ rot(0, 0, s * 20)
        kit.on("Body", vm.slab(flip([(0.08, 0.24), (0.46, 0.20), (0.88, -0.06), (0.66, -0.16), (0.36, -0.06), (0.08, -0.04)], s), 0.13, 0.022, 1), local=m @ rot(90, 0, 0), color=plate)
        kit.on("Body", vm.slab(flip([(0.74, 0.06), (0.92, -0.04), (1.05, -0.38), (0.84, -0.20), (0.70, -0.12)], s), 0.10, 0.016, 1), local=m @ rot(90, 0, 0), color=OCHRE)
        # Cheeks guard the lens.
        kit.on("Body", k.plate(flip([(-0.05, -0.20), (0.08, -0.14), (0.12, 0.06), (0.02, 0.22), (-0.05, 0.18)], s), 0.16, 0.02), local=tr(s * 0.37, 0.10, 0.40) @ rot(0, s * 34, 0), color=plate)
    if not heavy:
        return
    for s in (-1, 1):
        # A second pair of wings, swept back and up.
        m = tr(s * 0.30, 0.26, -0.30) @ rot(0, s * 56, 0) @ rot(0, 0, s * 34)
        wing(kit, m, s, [(0.0, 0.16), (0.40, 0.14), (0.92, -0.10), (1.02, -0.34), (0.60, -0.18), (0.0, -0.14)],
             [(0.0, 0.19), (0.40, 0.17), (0.78, 0.0), (0.56, -0.01), (0.0, 0.06)], STEEL, GUN, [(0.06, -0.15), (0.56, -0.19), (0.98, -0.33)])
    # Three focusing claws reach out past the lens.
    for a in (0, 120, 240):
        kit.on("Body", horn([(0, 0.27, 0.34), (0, 0.36, 0.56), (0, 0.32, 0.78), (0, 0.17, 0.96)], 0.060), local=tr(0, 0.10, 0) @ rot(0, 0, a), color=GUN)
    # A spiked collar round the tip.
    for i in range(6):
        kit.on("Body", horn([(0, 0.72, 0.16), (0, 0.88, 0.27), (0, 1.08, 0.31)], 0.048), local=rot(0, 60 * i + 30, 0), color=GUN if look != "super" else OCHRE)
    if look != "super":
        return
    # The halo: a level ochre crown with a lit ring inside, read from above.
    kit.on("Body", vm.lathe([(0.37, 1.02), (0.47, 1.02), (0.49, 1.07), (0.47, 1.12), (0.37, 1.12), (0.37, 1.02)], 28, False, False), color=OCHRE)
    kit.lit("Body", vm.torus(0.345, 0.040, 28, 6), tr(0, 1.07, 0))
    for i in range(8):
        kit.on("Body", horn([(0, 1.07, 0.46), (0, 1.12, 0.58), (0, 1.22, 0.68)], 0.062), local=rot(0, 45 * i, 0), color=OCHRE)


# ---------------------------------------------------------------- cannon

def cannon(b, look):
    kit = Kit(b, b.node(b.path("Barrel") + "/1")["role"])
    heavy = look != "armored"
    plate = DARK if heavy else STEEL
    for s in (-1, 1):
        # Side skirts hung outside the flanks, over the lit strip.
        side = tr(s * 0.74, 0.05, 0) @ rot(0, s * 90, 0) @ rot(-20, 0, 0)
        kit.on("Body", k.plate([(-0.30, 0.03), (0.30, 0.03), (0.34, 0.16), (0.24, 0.26), (-0.24, 0.26), (-0.34, 0.16)], 0.08, 0.02), local=side, color=plate)
        # The flank's team light moves out onto the skirt.
        kit.lit("Body", k.block(0.44, 0.055, 0.05, 0.012), side @ tr(0, 0.145, 0.045))
        # Turret side armor, standing off the house.
        kit.on("Turret", k.shard([(s * 0.50, -0.06, 0.20), (s * 0.60, -0.06, -0.08), (s * 0.52, -0.06, -0.44), (s * 0.42, 0.30, 0.10), (s * 0.48, 0.30, -0.08), (s * 0.42, 0.28, -0.36),
                                  (s * 0.44, -0.06, 0.18), (s * 0.44, -0.06, -0.42), (s * 0.36, 0.30, 0.08), (s * 0.36, 0.28, -0.34)], 0.02), color=plate)
        # A thick glacis plate either side of the nose.
        kit.on("Body", k.shard([(s * 0.10, 0.27, 0.66), (s * 0.58, 0.23, 0.64), (s * 0.12, 0.22, 1.00), (s * 0.50, 0.16, 0.98), (s * 0.14, 0.34, 0.74), (s * 0.48, 0.31, 0.72), (s * 0.16, 0.28, 0.94), (s * 0.44, 0.24, 0.92)], 0.018), color=plate)
    for key, sx, sz in (("lb", -1, -1), ("lf", -1, 1), ("rb", 1, -1), ("rf", 1, 1)):
        # Hip guards ride on the thighs.
        out = rot(0, math.degrees(math.atan2(0.33 * sx, 0.14 * sz)), 0)
        kit.on("leg_" + key, k.shard([(-0.19, 0.20, 0.02), (0.19, 0.20, 0.02), (-0.17, 0.33, 0.14), (0.17, 0.33, 0.14), (-0.16, 0.34, 0.34), (0.16, 0.34, 0.34),
                                      (-0.19, 0.20, 0.44), (0.19, 0.20, 0.44), (0, 0.24, 0.52)], 0.02), local=out, color=plate)
    # A jacket round the tube and a broad muzzle brake.
    oct_ = lambda d: k.chamfered(d, d, d * 0.28)
    kit.on("Barrel", k.sweep([(0, 0, 1.06), (0, 0, 1.10), (0, 0, 1.24), (0, 0, 1.28)], (1, 0, 0), [oct_(d) for d in (0.24, 0.32, 0.32, 0.24)]), color=plate)
    for s in (-1, 1):
        kit.on("Barrel", k.block(0.09, 0.20, 0.30, 0.02), local=tr(s * 0.185, 0, 1.47), color=plate)
    if not heavy:
        return
    # A second pair of guns under the howitzer's shoulders, and rocket racks.
    for s in (-1, 1):
        kit.on("Barrel", k.sweep([(s * 0.245, -0.06, 0.52), (s * 0.245, -0.06, 0.60), (s * 0.245, -0.06, 1.10), (s * 0.245, -0.06, 1.12), (s * 0.245, -0.06, 1.28)], (1, 0, 0), [oct_(d) for d in (0.17, 0.15, 0.12, 0.17, 0.17)]), color=GUN)
        kit.lit("Barrel", k.block(0.075, 0.075, 0.02, 0.006), tr(s * 0.245, -0.06, 1.285))
        rack = tr(s * 0.60, 0.33, -0.16) @ rot(-10, s * 3, 0)
        kit.on("Turret", k.block(0.34, 0.27, 0.58, 0.035), local=rack, color=GUN)
        kit.on("Turret", k.block(0.37, 0.30, 0.10, 0.025), local=rack @ tr(0, 0, 0.18), color=OCHRE if look == "super" else STEEL)
        for x in (-0.08, 0.08):
            for y in (-0.065, 0.065):
                kit.on("Turret", k.block(0.115, 0.09, 0.10, 0.018), local=rack @ tr(x, y, 0.27), color=OCHRE)
        kit.lit("Turret", k.block(0.06, 0.03, 0.34, 0.008), rack @ tr(0, 0.14, -0.10))
    if look != "super":
        return
    # An ochre prow fin over the turret, and twin banners on the tail.
    for s in (-1, 1):
        kit.on("Turret", k.plate([(-0.42, 0.0), (0.16, 0.0), (0.02, 0.18), (-0.34, 0.46), (-0.52, 0.50), (-0.44, 0.24)], 0.09, 0.02), local=tr(s * 0.25, 0.22, -0.06) @ rot(0, -90, 0) @ rot(s * -14, 0, 0), color=OCHRE)
        banner(kit, "Body", (s * 0.40, 0.22, -0.74), 1.05, s, 1.05)
    kit.on("Body", k.shard([(-0.58, 0.02, 0.96), (0.58, 0.02, 0.96), (-0.46, 0.14, 1.06), (0.46, 0.14, 1.06), (-0.40, -0.16, 1.06), (0.40, -0.16, 1.06), (0, -0.04, 1.34), (0, 0.10, 1.26)], 0.02), color=OCHRE)
