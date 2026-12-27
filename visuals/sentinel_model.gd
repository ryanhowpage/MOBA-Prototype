class_name SentinelModel
extends RefCounted
## The Overclock Sentinel buff camp's creature (model id "sentinel"): a
## stocky derelict guard construct running far past its limits. Broad
## armored shoulders, two heavy fists for its ground pulse, a single
## vertical visor, an amber overclock core in an open chest cage with two
## cooling rings spinning around it, and heat vents on its back that glow
## amber over the nebula rim.
##
## Built at radius 1.0 like every jungle model (Monster scales it). Registers
## the parts SentinelAnim poses: body, head, arm_l, arm_r, core, rings, vents,
## and the sculpted body's own joints: pauldron_l/r (z lifts the plates off the
## hot shoulder), cage_l/r (y swings the furnace doors open), fore_l/r
## (elbows), leg_l/r, knee_l/r and foot_l/r.
## Presentation only.

## Hot amber of the overdriven core and vents (and of the buff it gives).
const OVERCLOCK := Color("FF9A3C")


static func build() -> Node3D:
	var rig := NpcModels.Rig.new()
	var nc := DarkRelay.NEBULA
	var oc := OVERCLOCK
	var hull := NpcModels._hull(NpcModels.WILD_HULL, nc, 0.05, 2.4)
	var dark := NpcModels._hull(DarkRelay.HULL, oc, 0.035, 1.6)
	var hot := DarkRelay.glow_mat(oc, 3.2)
	var body := NpcModels._pivot(rig, "Body", Vector3(0, 1.05, 0))
	rig.anim(body, "bob", 0.035, 2.2)
	rig.pose_part("body", body)
	# Torso: a wide armored block, narrower at the waist.
	NpcModels._mi(body, NpcModels._box(1.05, 0.7, 0.7), hull, Vector3(0, 0.2, 0))
	NpcModels._mi(body, NpcModels._box(0.7, 0.4, 0.55), dark, Vector3(0, -0.3, 0))
	# Open chest cage around the core.
	for s in [-1.0, 1.0]:
		NpcModels._mi(body, NpcModels._box(0.12, 0.62, 0.12), dark, Vector3(s * 0.26, 0.2, 0.36), Vector3(0, 0, s * 8.0))
	NpcModels._mi(body, NpcModels._box(0.6, 0.1, 0.12), dark, Vector3(0, 0.5, 0.36))
	var core := NpcModels._mi(body, NpcModels._sph(0.22), DarkRelay.glow_mat(oc.lightened(0.2), 4.2), Vector3(0, 0.2, 0.3))
	core.name = "Core"
	rig.pose_part("core", core)
	# Two cooling rings spinning around the core.
	var rings := NpcModels._pivot(body, "Rings", Vector3(0, 0.2, 0.3))
	rig.pose_part("rings", rings)
	var ring_a := NpcModels._pivot(rings, "", Vector3.ZERO)
	NpcModels._mi(ring_a, NpcModels._torus(0.3, 0.34), DarkRelay.glow_mat(oc, 2.4), Vector3.ZERO, Vector3(90, 0, 0))
	rig.anim(ring_a, "spin", 0.0, 2.6)
	var ring_b := NpcModels._pivot(rings, "", Vector3.ZERO)
	NpcModels._mi(ring_b, NpcModels._torus(0.38, 0.41), DarkRelay.glow_mat(nc.lightened(0.3), 2.0), Vector3.ZERO, Vector3(0, 0, 90))
	rig.anim(ring_b, "spin", 0.0, -1.7)
	# Shoulder plates.
	for s in [-1.0, 1.0]:
		NpcModels._mi(body, NpcModels._box(0.42, 0.22, 0.6), hull, Vector3(s * 0.66, 0.5, 0), Vector3(0, 0, s * -14.0))
		NpcModels._mi(body, NpcModels._box(0.36, 0.05, 0.5), hot, Vector3(s * 0.66, 0.63, 0), Vector3(0, 0, s * -14.0))
	# Head: a squat helm with one tall visor slit.
	var head := NpcModels._pivot(body, "Head", Vector3(0, 0.68, 0.06))
	rig.pose_part("head", head)
	NpcModels._mi(head, NpcModels._box(0.42, 0.34, 0.4), hull, Vector3(0, 0.08, 0))
	NpcModels._mi(head, NpcModels._box(0.5, 0.08, 0.46), dark, Vector3(0, 0.26, 0))
	var eye := NpcModels._mi(head, NpcModels._box(0.07, 0.24, 0.04), DarkRelay.glow_mat(oc.lightened(0.45), 4.5), Vector3(0, 0.08, 0.21))
	eye.name = "Eye"
	for s in [-1.0, 1.0]:
		NpcModels._mi(head, NpcModels._cyl(0.0, 0.04, 0.32, 4), dark, Vector3(s * 0.18, 0.42, -0.08), Vector3(-20, 0, s * -18.0))
		NpcModels._mi(head, NpcModels._sph(0.035), hot, Vector3(s * 0.23, 0.58, -0.14))
	# Arms: shoulder pivots (posed by the animation), each with a heavy fist.
	for s in [-1.0, 1.0]:
		var arm := NpcModels._pivot(body, "ArmL" if s < 0 else "ArmR", Vector3(s * 0.72, 0.38, 0.02))
		rig.pose_part("arm_l" if s < 0 else "arm_r", arm)
		NpcModels._mi(arm, NpcModels._box(0.24, 0.5, 0.26), dark, Vector3(s * 0.06, -0.28, 0), Vector3(0, 0, s * 6.0))
		NpcModels._mi(arm, NpcModels._sph(0.11), hot, Vector3(s * 0.06, -0.55, 0))
		NpcModels._mi(arm, NpcModels._box(0.22, 0.45, 0.24), hull, Vector3(s * 0.08, -0.8, 0.04))
		var fist := NpcModels._mi(arm, NpcModels._box(0.38, 0.3, 0.38), dark, Vector3(s * 0.08, -1.12, 0.06))
		fist.name = "Fist"
		NpcModels._mi(arm, NpcModels._box(0.4, 0.06, 0.4), hot, Vector3(s * 0.08, -1.0, 0.06))
	# Back heat vents: three fins that glow amber.
	var vents := NpcModels._pivot(body, "Vents", Vector3(0, 0.3, -0.38))
	rig.pose_part("vents", vents)
	for i in 3:
		var x := (i - 1) * 0.26
		NpcModels._mi(vents, NpcModels._box(0.1, 0.5 + 0.12 * float(1 - absi(i - 1)), 0.22), dark, Vector3(x, 0.22, -0.06), Vector3(-18, 0, 0))
		NpcModels._mi(vents, NpcModels._box(0.04, 0.42 + 0.12 * float(1 - absi(i - 1)), 0.18), hot, Vector3(x, 0.24, -0.14), Vector3(-18, 0, 0))
	# Short heavy legs on wide feet.
	for s in [-1.0, 1.0]:
		var leg := NpcModels._pivot(body, "", Vector3(s * 0.26, -0.48, 0))
		NpcModels._mi(leg, NpcModels._box(0.24, 0.36, 0.28), hull, Vector3(0, -0.14, 0))
		NpcModels._mi(leg, NpcModels._box(0.32, 0.12, 0.46), dark, Vector3(0, -0.5, 0.06))
		NpcModels._mi(leg, NpcModels._sph(0.06), hot, Vector3(s * 0.13, -0.22, 0.1))
		rig.pose_part("leg_r" if s > 0 else "leg_l", leg)
		rig.anim(leg, "sway_x", 0.05, 2.2, 0.0 if s > 0 else PI)
	# Joints of the sculpted body, for the animations. Last on purpose: the
	# parts above keep their places in the tree.
	for s in [-1.0, 1.0]:
		var side := "r" if s > 0 else "l"
		rig.pose_part("pauldron_" + side, NpcModels._pivot(body, "", Vector3(s * 0.44, 0.56, 0)))
		rig.pose_part("cage_" + side, NpcModels._pivot(body, "", Vector3(s * 0.34, 0.2, 0.32)))
		rig.pose_part("fore_" + side, NpcModels._pivot(rig.parts["arm_" + side], "", Vector3(s * 0.06, -0.55, 0)))
		var knee := NpcModels._pivot(rig.parts["leg_" + side], "", Vector3(0, -0.2, 0.02))
		rig.pose_part("knee_" + side, knee)
		rig.pose_part("foot_" + side, NpcModels._pivot(knee, "", Vector3(0, -0.22, 0)))
	rig.add_child(SentinelAnim.new())
	return rig
