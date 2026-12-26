class_name RaiderModel
extends RefCounted
## The Raider pack's creature (model id "raider"): a lean, hunched bipedal
## scavenger robot in a tattered plate cloak, a hot ember-orange slit visor,
## a jagged scrap cleaver on its right arm and a hook claw on its left. The
## captain (the camp's lead) is broader, with spiked pauldrons, a horned
## helm, a scrap buckler and a salvage banner on its back.
##
## Built at radius 1.0 like every jungle model (Monster scales it). Registers
## the parts RaiderAnim poses: body, head, arm_r, arm_l, leg_r, leg_l, cloak,
## visor, banner. More joints are there for the animators: torso, fore_r,
## fore_l, knee_r, knee_l, foot_r, foot_l, jaw, cloak_l, cloak_r, tabard; a
## plain raider's antenna and claw; the captain's flag. Presentation only.

## The pack's ember accent: visor, cleaver edge and frenzy glow.
const EMBER := Color("FF6A2B")


static func build(leader: bool) -> Node3D:
	var rig := NpcModels.Rig.new()
	var nc := DarkRelay.NEBULA
	var hull := NpcModels._hull(NpcModels.WILD_HULL, nc, 0.04, 2.2)
	var dark := NpcModels._hull(DarkRelay.HULL, nc, 0.035, 1.8)
	var rust := NpcModels._hull(Color("3A2622"), EMBER, 0.03, 1.4)
	var ember := DarkRelay.glow_mat(EMBER, 3.2)
	var w := 1.18 if leader else 1.0
	# Hips: everything above the legs hangs off Body.
	var body := NpcModels._pivot(rig, "Body", Vector3(0, 0.95, 0))
	rig.anim(body, "bob", 0.025, 3.0)
	rig.pose_part("body", body)
	NpcModels._mi(body, NpcModels._box(0.42 * w, 0.18, 0.3), dark, Vector3(0, 0.0, 0))
	# Torso, hunched forward, with a lit reactor slot in the chest.
	var torso := NpcModels._pivot(body, "", Vector3(0, 0.12, 0.02))
	torso.rotation_degrees.x = 18.0
	NpcModels._mi(torso, NpcModels._box(0.5 * w, 0.55, 0.34), hull, Vector3(0, 0.3, 0))
	NpcModels._mi(torso, NpcModels._box(0.56 * w, 0.2, 0.38), rust, Vector3(0, 0.5, 0))
	NpcModels._mi(torso, NpcModels._box(0.16, 0.1, 0.04), ember, Vector3(0, 0.3, 0.18))
	# Cloak: ragged plate strips hanging down the back.
	var cloak := NpcModels._pivot(torso, "Cloak", Vector3(0, 0.58, -0.2))
	rig.anim(cloak, "sway_x", 0.06, 2.0)
	rig.pose_part("cloak", cloak)
	for i in 4:
		var x := (-0.21 + i * 0.14) * w
		var h := 0.62 - 0.1 * float(i % 2) + (0.12 if leader else 0.0)
		NpcModels._mi(cloak, NpcModels._box(0.12, h, 0.03), rust, Vector3(x, -h * 0.5, -0.02 * i), Vector3(-6.0 + 4.0 * i, 0, (i - 1.5) * 4.0))
	# Head: a wedge helm with a slit visor.
	var head := NpcModels._pivot(torso, "Head", Vector3(0, 0.68, 0.1))
	rig.anim(head, "sway", 0.18, 1.1)
	rig.pose_part("head", head)
	NpcModels._mi(head, NpcModels._box(0.28, 0.24, 0.3), hull, Vector3(0, 0.08, 0))
	NpcModels._mi(head, NpcModels._cyl(0.0, 0.14, 0.22, 4), dark, Vector3(0, 0.06, 0.2), Vector3(90, 45, 0))
	var visor := NpcModels._mi(head, NpcModels._box(0.24, 0.05, 0.04), DarkRelay.glow_mat(EMBER, 4.5), Vector3(0, 0.12, 0.16))
	visor.name = "Visor"
	rig.pose_part("visor", visor)
	if leader:
		for s in [-1.0, 1.0]:
			NpcModels._mi(head, NpcModels._cyl(0.0, 0.06, 0.32, 4), rust, Vector3(s * 0.15, 0.26, -0.02), Vector3(-25, 0, s * -35.0))
	else:
		NpcModels._mi(head, NpcModels._cyl(0.01, 0.02, 0.3, 4), dark, Vector3(0.1, 0.3, -0.08), Vector3(-15, 0, -10))
		NpcModels._mi(head, NpcModels._sph(0.03), ember, Vector3(0.13, 0.45, -0.12))
	# Shoulders.
	for s in [-1.0, 1.0]:
		NpcModels._mi(torso, NpcModels._sph(0.12 * w), dark, Vector3(s * 0.31 * w, 0.52, 0))
		if leader:
			NpcModels._mi(torso, NpcModels._box(0.22, 0.08, 0.26), rust, Vector3(s * 0.34 * w, 0.62, 0), Vector3(0, 0, s * -20.0))
			NpcModels._mi(torso, NpcModels._cyl(0.0, 0.05, 0.22, 4), ember, Vector3(s * 0.4 * w, 0.74, 0), Vector3(0, 0, s * -25.0))
	# Right arm: the cleaver.
	var arm_r := NpcModels._pivot(torso, "ArmR", Vector3(0.33 * w, 0.5, 0))
	rig.pose_part("arm_r", arm_r)
	NpcModels._mi(arm_r, NpcModels._box(0.1, 0.36, 0.1), dark, Vector3(0.02, -0.18, 0))
	var fore_r := NpcModels._pivot(arm_r, "", Vector3(0.02, -0.36, 0))
	fore_r.rotation_degrees.x = -50.0
	NpcModels._mi(fore_r, NpcModels._box(0.11, 0.3, 0.11), hull, Vector3(0, -0.14, 0))
	var blade_len := 0.62 if leader else 0.52
	NpcModels._mi(fore_r, NpcModels._box(0.04, blade_len, 0.2), rust, Vector3(0, -0.28 - blade_len * 0.5, 0.06))
	NpcModels._mi(fore_r, NpcModels._box(0.045, blade_len * 0.92, 0.035), ember, Vector3(0, -0.28 - blade_len * 0.5, 0.17))
	# Left arm: hook claw, or the captain's buckler.
	var arm_l := NpcModels._pivot(torso, "ArmL", Vector3(-0.33 * w, 0.5, 0))
	rig.pose_part("arm_l", arm_l)
	NpcModels._mi(arm_l, NpcModels._box(0.1, 0.36, 0.1), dark, Vector3(-0.02, -0.18, 0))
	var fore_l := NpcModels._pivot(arm_l, "", Vector3(-0.02, -0.36, 0))
	fore_l.rotation_degrees.x = -35.0
	NpcModels._mi(fore_l, NpcModels._box(0.1, 0.28, 0.1), hull, Vector3(0, -0.13, 0))
	if leader:
		NpcModels._mi(fore_l, NpcModels._cyl(0.26, 0.26, 0.05, 7), rust, Vector3(-0.06, -0.2, 0.05), Vector3(0, 0, 90))
		NpcModels._mi(fore_l, NpcModels._sph(0.06), ember, Vector3(-0.1, -0.2, 0.05))
	else:
		for s in [-1.0, 1.0]:
			NpcModels._mi(fore_l, NpcModels._cyl(0.0, 0.035, 0.22, 4), dark, Vector3(0, -0.34, s * 0.05), Vector3(s * 30.0, 0, 0))
	# Captain's salvage banner on its back.
	if leader:
		var banner := NpcModels._pivot(torso, "Banner", Vector3(0.12, 0.55, -0.22))
		rig.pose_part("banner", banner)
		rig.anim(banner, "sway_z", 0.08, 1.6)
		NpcModels._mi(banner, NpcModels._cyl(0.015, 0.02, 0.9, 5), dark, Vector3(0, 0.45, 0))
		NpcModels._mi(banner, NpcModels._box(0.02, 0.3, 0.26), rust, Vector3(0, 0.72, -0.14))
		NpcModels._mi(banner, NpcModels._box(0.025, 0.08, 0.2), ember, Vector3(0, 0.72, -0.14))
	# Legs: digitigrade, thigh then shin then a two-toed foot.
	for s in [-1.0, 1.0]:
		var key := "leg_r" if s > 0 else "leg_l"
		var leg := NpcModels._pivot(rig, "Leg" + ("R" if s > 0 else "L"), Vector3(s * 0.15 * w, 0.92, 0))
		rig.pose_part(key, leg)
		NpcModels._mi(leg, NpcModels._box(0.12, 0.42, 0.13), dark, Vector3(0, -0.2, 0.06), Vector3(-15, 0, 0))
		NpcModels._mi(leg, NpcModels._box(0.1, 0.44, 0.1), hull, Vector3(0, -0.6, -0.02), Vector3(18, 0, 0))
		NpcModels._mi(leg, NpcModels._box(0.14, 0.05, 0.24), rust, Vector3(0, -0.88, 0.07))
	# Ember motes off the chest slot (the SFX/visuals thread may add more).
	var mote := NpcModels._mi(torso, NpcModels._sph(0.025), ember, Vector3(0, 0.34, 0.22))
	rig.anim(mote, "pulse", 0.4, 5.0)
	# Joints and loose parts the sculpted mesh hangs on. They come last, so the
	# nodes above keep their places in the tree.
	rig.pose_part("torso", torso)
	rig.pose_part("fore_r", fore_r)
	rig.pose_part("fore_l", fore_l)
	for side in ["R", "L"]:
		var knee := NpcModels._pivot(rig.parts["leg_" + side.to_lower()], "Knee" + side, Vector3(0, -0.32, 0.2))
		rig.pose_part("knee_" + side.to_lower(), knee)
		rig.pose_part("foot_" + side.to_lower(), NpcModels._pivot(knee, "Foot" + side, Vector3(0, -0.3, -0.26)))
	rig.pose_part("jaw", NpcModels._pivot(head, "Jaw", Vector3(0, 0.0, 0.03)))
	rig.pose_part("cloak_r", NpcModels._pivot(cloak, "CloakR", Vector3(0.15 * w, -0.01, 0.0)))
	rig.pose_part("cloak_l", NpcModels._pivot(cloak, "CloakL", Vector3(-0.15 * w, -0.01, 0.0)))
	rig.pose_part("tabard", NpcModels._pivot(body, "Tabard", Vector3(0, -0.02, 0.16)))
	if leader:
		rig.pose_part("flag", NpcModels._pivot(rig.parts["banner"], "Flag", Vector3(0, 0.86, -0.03)))
	else:
		rig.pose_part("antenna", NpcModels._pivot(head, "Antenna", Vector3(0.1, 0.17, -0.08)))
		rig.pose_part("claw", NpcModels._pivot(fore_l, "Claw", Vector3(0, -0.27, 0.05)))
	rig.add_child(RaiderAnim.new())
	return rig
