"""Caster minion (Lancet): a slim hovering spindle with swept fins, a hooded
lens eye and a spinning emitter ring carrying three signal pods.

Pivots: Body (bobs), Ring (spins up to fire), Eye (the lens; pulses and
flashes). The belly thruster disc is kept.
"""

from vm import loft, rbox, slab, tube, cylinder, torus, ellipsoid, sphere_patch, rot, tr


def build(b):
    body = b.bone("Body")
    # Spindle: a soft hexagonal double cone, pinched at a collared waist.
    b.add(loft([
        (-0.9, 0.04, 0.04, 2.0),
        (-0.6, 0.22, 0.2, 2.6),
        (-0.22, 0.42, 0.38, 2.8),
        (0.0, 0.46, 0.42, 2.8),
        (0.3, 0.4, 0.36, 2.8),
        (0.75, 0.2, 0.18, 2.6),
        (1.08, 0.03, 0.03, 2.0),
    ], segs=24, cap0=0.4, cap1=0.4), "paint", body, at="Body")
    b.add(cylinder(0.5, 0.5, 0.1, segs=24, bevel=0.03), "trim", body, at="Body", local=tr(0, -0.12, 0))
    # Dark spine plates up the back and front keel.
    b.add(slab([(-0.05, -0.55), (0.05, -0.55), (0.1, 0.0), (0.04, 0.7), (-0.04, 0.7), (-0.1, 0.0)], 0.06, bevel=0.015),
          "trim", body, at="Body", local=tr(0, 0.05, -0.34) @ rot(-10, 90, 0))
    # Fins: swept and curved, thinning to a point.
    for s in (-1, 1):
        fin = slab([(0.0, 0.16), (0.45, 0.1), (0.78, -0.08), (0.7, -0.14), (0.3, -0.1), (0.0, -0.16)], 0.05, bevel=0.012)
        b.add(fin, "trim", body, at="Body",
              local=tr(s * 0.36, 0.05, -0.18) @ rot(0, s * 25.0, s * -20.0) @ (rot(0, 180, 0) if s < 0 else tr()))
        b.add(rbox(0.12, 0.12, 0.22, bevel=0.4), "paint", body, at="Body", local=tr(s * 0.4, 0.05, -0.16))
    # Lens hood over the eye.
    b.add(sphere_patch(0.27, -70, 70, -10, 70, segs=14, rings=6), "trim", body, at="Body",
          local=tr(0, 0.1, 0.36))
    eye = b.bone("Eye")
    b.add(ellipsoid(0.2, 0.2, 0.14, segs=18, rings=10), "part:Eye", eye, at="Eye")
    b.add(torus(0.2, 0.025, segs=20, minor_segs=6), "trim", body, at="Body", local=tr(0, 0.1, 0.43) @ rot(90, 0, 0))
    # Emitter ring and its pods (on the spinning Ring pivot).
    ring = b.bone("Ring")
    rp = b.path("Ring")
    b.add(torus(0.71, 0.045, segs=40, minor_segs=8), b.node(rp + "/0")["role"], ring, at=rp + "/0")
    b.add(torus(0.71, 0.07, segs=40, minor_segs=8, squash=0.35), "trim", ring, at=rp + "/0", local=tr(0, -0.05, 0))
    for i in (1, 2, 3):
        pod = rp + "/%d" % i
        b.add(ellipsoid(0.08, 0.08, 0.08, segs=12, rings=8), b.node(pod)["role"], ring, at=pod)
        b.add(cylinder(0.075, 0.06, 0.07, segs=12, bevel=0.01), "trim", ring, at=pod, local=tr(0, -0.1, 0))
    b.keep_part(b.path("Body") + "/6")   # belly thruster glow
