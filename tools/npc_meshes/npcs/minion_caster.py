"""Caster minion (Lancet): a floating signal lantern shaped like a lance.
Made by Opus 5.6 (Dec 2026).

Four armor petals stand off a lit core, so team light shows through the gaps
on every side; a hooded lens looks out of the front, two swept wings carry
lit edges, and a gyroscope of two rings with three signal pods spins round
its waist.

Pivots: Body (bobs), Ring (spins up to fire), Eye (the lens; pulses and
flashes). The belly thruster disc is kept.
"""

import math

import vm
from vm import lerp, rot, tr
from voyagers import o6kit as k

from npcs._o6 import MINION, flat_tone

STEEL = flat_tone("7E8798", MINION)
OCHRE = flat_tone("A9854A", MINION)


def petal(yaw, half, rings):
    """A curved armor leaf: rings of (height, radius, share of the width)."""
    g = []
    for j in range(7):
        u = j / 3.0 - 1.0
        col = []
        for y, r, w in rings:
            a = math.radians(yaw + half * w * u)
            rr = r * (1.0 - 0.05 * u * u) + (0.02 if j == 3 else 0.0)
            col.append((math.sin(a) * rr, y, math.cos(a) * rr * 0.94))
        g.append(col)
    out, back = k.shell(g, 0.035)
    return vm.merge(out, back)


def build(b):
    body, eye, ring = b.bone("Body"), b.bone("Eye"), b.bone("Ring")
    rp = b.path("Ring")
    team, pod_glow = b.node(rp + "/0")["role"], b.node(rp + "/1")["role"]

    # The lit core and the dark frame that holds it.
    b.add(vm.loft([(-0.40, 0.15, 0.15, 2.0), (-0.1, 0.27, 0.26, 2.0), (0.3, 0.25, 0.24, 2.0), (0.72, 0.10, 0.10, 2.0)], 12, cap0=0.0, cap1=0.0), team, body, at="Body", ao=False)
    b.add(vm.lathe([(0.34, -0.16), (0.47, -0.14), (0.50, -0.08), (0.47, -0.02), (0.34, 0.0)], 24, True, True), "trim+metal", body, at="Body")
    for i in range(12):
        a = 30 * i + 15
        b.add(k.bar(0.05, 0.05, 0.03), "paint", body, at="Body", local=rot(0, a, 0) @ tr(0, -0.08, 0.495), color=OCHRE)
    # Upper petals: tall mitre leaves. Lower petals: a tapering lance.
    for yaw in (45, 135, 225, 315):
        b.add(petal(yaw, 37, [(-0.02, 0.44, 0.96), (0.14, 0.455, 1.0), (0.34, 0.41, 1.0), (0.58, 0.30, 0.98), (0.84, 0.165, 0.92), (1.06, 0.045, 0.9)]), "paint", body, at="Body")
        b.add(petal(yaw, 36, [(-0.16, 0.43, 1.0), (-0.32, 0.36, 1.0), (-0.52, 0.235, 0.95), (-0.70, 0.13, 0.8)]), "paint", body, at="Body")
        m = rot(0, yaw, 0)
        b.add(k.block(0.09, 0.20, 0.035, 0.012), "trim", body, at="Body", local=m @ tr(0, 0.26, 0.415) @ rot(-14, 0, 0), flat=True)
        for y, z in ((0.06, 0.452), (-0.24, 0.392)):
            b.add(vm.ellipsoid(0.024, 0.024, 0.018, 6, 4), "trim+metal", body, at="Body", local=m @ tr(0, y, z))
    # Finial on top, thruster bell below.
    b.add(vm.lathe([(0.075, 0.93), (0.095, 0.97), (0.06, 1.02), (0.028, 1.10), (0.012, 1.26)], 10, True, True), "trim+metal", body, at="Body")
    b.add(vm.ellipsoid(0.045, 0.045, 0.045, 8, 6), team, body, at="Body", local=tr(0, 1.12, 0), ao=False)
    b.add(vm.lathe([(0.10, -0.62), (0.15, -0.70), (0.13, -0.78), (0.19, -0.92), (0.15, -0.93), (0.08, -0.80)], 14, True, True), "trim+metal", body, at="Body")

    # The lens: a deep hood, a bezel with shutter blades, a brow visor.
    f = tr(0, 0.10, 0.36) @ rot(90, 0, 0)
    b.add(vm.lathe([(0.20, -0.14), (0.29, -0.10), (0.30, 0.02), (0.27, 0.09), (0.225, 0.10), (0.205, 0.02)], 20, True, True), "trim", body, at="Body", local=f)
    b.add(vm.torus(0.262, 0.022, 20, 5), "trim+metal", body, at="Body", local=f @ tr(0, 0.09, 0))
    for i in range(6):
        b.add(k.plate([(-0.055, 0.0), (0.055, 0.0), (0.0, 0.075)], 0.02, 0.004), "trim+metal", body, at="Body", local=tr(0, 0.10, 0.455) @ rot(0, 0, 60 * i + 30) @ tr(0, -0.245, 0), flat=True)
    g = []
    for j in range(9):
        a = math.radians(lerp(-78, 78, j / 8))
        g.append([(math.sin(a) * r, 0.10 + math.cos(a) * r * 0.98, z) for r, z in ((0.315, 0.24), (0.335, 0.40), (0.315, 0.53))])
    out, back = k.shell(g, 0.03)
    b.add(vm.merge(out, back), "paint", body, at="Body")
    b.add(vm.ellipsoid(0.2, 0.2, 0.14, 18, 10), "part:Eye", eye, at="Eye", ao=False)

    # Swept wings: a shoulder block, a dark blade, a pale leading plate and
    # a lit trailing edge.
    for s in (-1, 1):
        m = tr(s * 0.42, 0.02, -0.18) @ rot(0, s * 28, 0) @ rot(0, 0, s * 20)
        b.add(k.block(0.20, 0.17, 0.24, 0.03), "trim", body, at="Body", local=m, flat=True)
        flat = m @ rot(90, 0, 0)
        wing = [(0.05, 0.14), (0.42, 0.10), (0.86, -0.16), (0.98, -0.36), (0.62, -0.20), (0.30, -0.16), (0.05, -0.16)]
        lead = [(0.10, 0.17), (0.43, 0.13), (0.80, -0.08), (0.62, -0.06), (0.36, 0.02), (0.10, 0.04)]
        for o, d, role, up in ((wing, 0.045, "trim+metal", 0.0), (lead, 0.085, "paint", 0.0)):
            o = o[::-1] if s > 0 else [(-x, y) for x, y in o]
            b.add(vm.slab(o, d, 0.012, 1), role, body, at="Body", local=flat @ tr(0, 0, up), flat=True)
        b.add(vm.tube([(s * x, 0, y) for x, y in ((0.10, -0.165), (0.32, -0.165), (0.62, -0.205), (0.95, -0.35))], 0.022, 5, [0.018, 0.022, 0.02, 0.006]), team, body, at="Body", local=m, ao=False)

    # The gyroscope: a lit upright ring in a metal gimbal, and a level ring
    # carrying the pods.
    r0 = rp + "/0"
    b.add(vm.torus(0.70, 0.032, 40, 6), team, ring, at=r0, ao=False)
    b.add(vm.band(-0.05, 0.05, 0.775, 0.775, 2.0, 0.045, 40), "trim+metal", ring, at=r0)
    for i in range(8):
        b.add(k.block(0.07, 0.13, 0.07, 0.012), "trim+metal", ring, at=r0, local=rot(0, 45 * i + 22, 0) @ tr(0, 0, 0.755), flat=True)
    for i in range(3):
        pod = rp + "/%d" % (i + 1)
        b.add(k.crystal(0.26, 0.075, 6), pod_glow, ring, at=pod, local=tr(0, -0.09, 0) @ rot(-90, 0, 0), ao=False, flat=True)
        b.add(vm.lathe([(0.05, -0.17), (0.095, -0.13), (0.095, -0.06), (0.075, -0.05)], 10, True, True), "trim+metal", ring, at=pod)
        for t in range(3):
            b.add(vm.tube([(0.085, -0.08, 0), (0.115, 0.03, 0), (0.07, 0.14, 0)], 0.014, 5), "trim+metal", ring, at=pod, local=rot(0, 120 * t, 0))
    b.keep_part(b.path("Body") + "/6")   # belly thruster glow
