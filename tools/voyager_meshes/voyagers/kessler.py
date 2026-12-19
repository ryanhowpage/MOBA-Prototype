"""Kessler, Mage (Kestrel salvage crew): a lean orbital scrap hunter.

A fitted work suit in two-tone livery (second paint on the shoulders, thighs
and bands), scorched gold foil patches, a dark round helmet with a cyan
visor slit and a side lamp, a little thruster pack with a tether reel and
the team belt low on the hips. Her right hand is the magnetic glove: an
oversized gauntlet with field coils and a glowing emitter in the palm. The
scrap ring she drags round her is real junk: bent hull plates, a gear, a
bolt, pipe ends, each riding its own piece of the ring.
"""

import math

import vm
from vm import rot, tr
from voyagers import kestrel_kit as kk

HIP = 0.88
FOIL = "rgb:C9A15E"
DARK = "rgb:24272E"


def build(b: vm.Build):
    hips = b.bone("hips")
    torso = b.bone("torso")
    head = b.bone("head")

    # --- legs: fitted suit, livery thighs, knee pads, work boots.
    lg = kk.legs(b, HIP, 0.11, role="hull+ink", boot="trim+ink", bulk=1.15, boot_top=0.3, knee_pad="trim+ink")
    for name, (thigh, shin, knee) in lg.items():
        b.add(vm.band(-0.36, -0.06, 0.071, 0.074, 2.4, 0.016), "paint2", thigh, at=name)
        b.add(vm.band(-0.62, -0.595, 0.06, 0.062, 2.4, 0.012), "paint2", shin, at=name)
        # Thigh pocket.
        side = 1.0 if name == "leg_l" else -1.0
        b.add(vm.rbox(0.03, 0.09, 0.07, 0.3), "trim", thigh, at=name, local=tr(0.068 * side, -0.26, 0.0))

    # --- pelvis and torso.
    b.add(vm.loft([(-0.1, 0.13, 0.1, 2.6), (0.0, 0.16, 0.115, 2.8), (0.1, 0.16, 0.115, 2.8)], 20, cap0=0.4, cap1=None),
          "hull+ink", hips, at="hips")
    rings = [(0.05, 0.15, 0.108, 2.8), (0.2, 0.152, 0.106, 2.8), (0.36, 0.17, 0.115, 3.0), (0.52, 0.18, 0.12, 3.0),
             (0.6, 0.17, 0.112, 2.8), (0.66, 0.12, 0.09, 2.4)]
    body = vm.split(torso, hips, 0.1, 0.14)
    b.add(vm.loft(rings, 26, cap0=None, cap1=0.35), "hull+ink", body, at="torso")
    # Livery: shoulder yoke and a chest band.
    yoke = [(0.5, 0.184, 0.124, 3.0), (0.6, 0.176, 0.118, 2.8), (0.66, 0.126, 0.096, 2.4)]
    b.add(vm.loft(yoke, 26, cap0=None, cap1=0.3), "paint2+ink", torso, at="torso")
    b.add(vm.band(0.27, 0.31, 0.164, 0.112, 3.0, 0.014), "paint2", body, at="torso")
    # Team belt low on the hips, buckle and a pouch.
    b.add(vm.band(-0.01, 0.05, 0.164, 0.122, 2.8, 0.025), "team", vm.split(torso, hips, 0.05, 0.1), at="torso")
    b.add(vm.rbox(0.06, 0.05, 0.025, 0.3), "trim", torso, at="torso", local=tr(0, 0.02, 0.122))
    b.add(vm.rbox(0.07, 0.07, 0.05, 0.3), "trim+ink", hips, at="hips", local=tr(0.13, -0.02, 0.07) @ rot(y=30))
    # Scorched foil patches (front left, back right), riveted.
    kk.plate(b, rings, -0.07, 0.42, 0.1, 0.09, FOIL, torso, "torso", depth=0.012, tilt=12)
    kk.plate(b, rings, 0.08, 0.26, 0.08, 0.07, FOIL, torso, "torso", depth=0.012, tilt=-8, back=True)
    # Chest seam and zip line.
    kk.strap(b, rings, (0.025, 0.6), (0.025, 0.08), DARK, body, "torso", width=0.012, thick=0.006, lift=0.003)
    # Thruster pack, tether reel.
    b.add(vm.rbox(0.24, 0.3, 0.1, 0.3, 3), "trim+ink", torso, at="torso", local=tr(0, 0.42, -0.15))
    for sx in (-0.07, 0.07):
        b.add(vm.cylinder(0.035, 0.045, 0.06, 12, 0.008), DARK, torso, at="torso", local=tr(sx, 0.26, -0.16) @ rot(x=180))
    b.add(vm.rbox(0.22, 0.03, 0.105, 0.3), "paint2", torso, at="torso", local=tr(0, 0.52, -0.15))
    reel = vm.cylinder(0.06, 0.06, 0.04, 16, 0.006)
    b.add(reel, "trim", hips, at="hips", local=tr(-0.17, 0.0, 0.0) @ rot(z=90) @ tr(0, -0.02, 0))
    b.add(vm.torus(0.045, 0.012, 16, 6), "paint2", hips, at="hips", local=tr(-0.19, 0.0, 0.0) @ rot(z=90))
    # Antenna stub off the pack.
    b.add(vm.tube([(0.08, 0.55, -0.17), (0.09, 0.72, -0.2)], 0.007, 6), DARK, torso, at="torso")
    b.add(vm.ellipsoid(0.016, 0.016, 0.016, 8, 6), "team", torso, at="torso", local=tr(0.09, 0.725, -0.2))

    # --- arms: suit sleeves, livery shoulder caps.
    def cap(b, name, side, upper):
        b.add(vm.sphere_patch(0.068, -180, 180, 0, 90, 18, 5, ry=0.06, rz=0.068), "paint2+ink", upper, at=name,
              local=tr(0.008 * side, 0.0, 0))
    arms = kk.sleeves(b, 0.52, 0.08, role="hull+ink", bulk=1.3, cuff="trim", cuff_at=0.82, shoulder=cap)
    up_l, fore_l, el_l, s_l = arms["arm_l"]
    kk.glove(b, "arm_l", "hand_l", fore_l, s_l, role="trim+ink", size=0.85)
    # The magnetic glove (right): a big gauntlet with coils and a palm emitter.
    up_r, fore_r, el_r, s_r = arms["arm_r"]
    hy = kk.local_y(b, "arm_r", "hand_r")
    gaunt = [(hy + 0.13, 0.05, 0.05, 2.4), (hy + 0.06, 0.07, 0.075, 2.6), (hy - 0.02, 0.09, 0.1, 3.0, 0.0, 0.015),
             (hy - 0.09, 0.085, 0.1, 3.0, 0.0, 0.02), (hy - 0.12, 0.06, 0.075, 2.8, 0.0, 0.02)]
    b.add(vm.loft(gaunt, 20, cap0=None, cap1=0.4), "hull+ink+metal", fore_r, at="arm_r")
    for y in (hy + 0.05, hy + 0.09):
        b.add(vm.torus(0.074, 0.012, 20, 6), "paint2", fore_r, at="arm_r", local=tr(0, y, 0.0))
    # Palm emitter disc facing forward (the old glove's disc).
    b.add(vm.cylinder(0.072, 0.072, 0.03, 20, 0.006), DARK, fore_r, at="hand_r", local=tr(0, -0.03, 0.115) @ rot(x=90))
    b.add(vm.cylinder(0.058, 0.058, 0.02, 20, 0.004), "var:_glove_mat", fore_r, at="hand_r",
          local=tr(0, -0.03, 0.14) @ rot(x=90), ao=False)
    b.add(vm.torus(0.075, 0.01, 24, 6), "var:_glove_mat", fore_r, at="hand_r", local=tr(0, -0.03, 0.128) @ rot(x=90),
          ao=False)
    # Stubby fingers round the emitter.
    for k, a in enumerate((-50, -15, 20, 55)):
        b.add(vm.loft([(0.0, 0.018, 0.018, 2.0), (-0.06, 0.016, 0.016, 2.0)], 8, cap0=0.5, cap1=0.8), "trim", fore_r,
              at="hand_r", local=tr(0.07 * math.sin(math.radians(a)), -0.03 - 0.07 * math.cos(math.radians(a)), 0.09) @ rot(z=a))

    # --- helmet: a dark shell over a suit hood, cyan visor slit, side lamp.
    b.add(vm.ellipsoid(0.168, 0.165, 0.168, 26, 14), "trim+ink", head, at="head", local=tr(0, 0.01, 0))
    b.add(vm.sphere_patch(0.173, -50, 50, -3, 7, 18, 2, center=(0, 0.01, 0)), "core", head, at="head", ao=False)
    b.add(vm.sphere_patch(0.176, -62, 62, -9, -4, 18, 1, center=(0, 0.01, 0)), "paint2", head, at="head")
    b.add(vm.sphere_patch(0.176, -62, 62, 9, 14, 18, 1, center=(0, 0.01, 0)), "paint2", head, at="head")
    b.add(vm.torus(0.13, 0.03, 24, 8, 0.8), "hull+ink", head, at="head", local=tr(0, -0.14, 0))
    b.add(vm.rbox(0.05, 0.07, 0.09, 0.35), "hull+ink", head, at="head", local=tr(-0.17, 0.02, 0.0))
    b.add(vm.cylinder(0.022, 0.022, 0.015, 12, 0.004), "core", head, at="head", local=tr(-0.17, 0.02, 0.045) @ rot(x=90),
          ao=False)

    # --- scrap ring: each scrap rides its own node (they scatter apart).
    for i in range(7):
        name = "_scraps[%d]" % i
        bone = b.bone(name)
        role = "var:_scrap_mat" if i % 2 == 0 else "hull+ink+metal"
        s = 0.07 + 0.03 * (i % 3)
        kind = i % 4
        if kind == 0:
            # Bent hull plate with rivets.
            pl = vm.slab([(-s, -0.03), (s * 0.7, -0.04), (s, 0.0), (s * 0.6, 0.04), (-s * 0.8, 0.035)], 0.02, 0.006)
            b.add(vm.deform(pl, lambda co: co + vm.Vector((0, 0, -0.3 * co.x * co.x))), role, bone, at=name,
                  local=rot(x=90), ao=False)
        elif kind == 1:
            # A small gear.
            g = vm.cylinder(s * 0.55, s * 0.55, 0.035, 16, 0.006)
            b.add(g, role, bone, at=name, local=tr(0, -0.017, 0), ao=False)
            for k in range(8):
                a = 360.0 * k / 8
                b.add(vm.rbox(0.025, 0.035, 0.03, 0.2), role, bone, at=name,
                      local=rot(y=a) @ tr(0, 0, s * 0.6), ao=False)
        elif kind == 2:
            # Pipe end with a flange.
            b.add(vm.cylinder(0.025, 0.025, s * 1.4, 12, 0.005), role, bone, at=name, local=rot(z=90) @ tr(0, -s * 0.7, 0),
                  ao=False)
            b.add(vm.cylinder(0.045, 0.045, 0.02, 14, 0.004), role, bone, at=name, local=tr(s * 0.7, 0, 0) @ rot(z=90),
                  ao=False)
        else:
            # A bolt.
            b.add(vm.cylinder(0.018, 0.018, s * 1.2, 10, 0.004), role, bone, at=name, local=rot(z=90) @ tr(0, -s * 0.6, 0),
                  ao=False)
            b.add(vm.cylinder(0.04, 0.04, 0.03, 6, 0.004), role, bone, at=name, local=tr(s * 0.6, 0, 0) @ rot(z=90),
                  ao=False)
