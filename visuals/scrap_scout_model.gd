class_name ScrapScoutModel
extends RefCounted
## Model for the Scrap scouts jungle camp (data/map/scrap_scouts_camp.tres,
## model_id "scrap_scout"): a small, skittish two-legged scavenger drone with
## a bird-like stance. A dish-antenna head with one amber sensor eye sits on a
## short neck, a hooked salvage claw hangs under the chest, and a satchel of
## scrap rides on its back. The lead scout carries a taller mast, a bigger
## satchel and shoulder plating. Neutral like every camp: nebula rims, with the
## amber eye (SENSOR) as the scouts' own accent.
##
## Built like the other NpcModels (radius 1.0, origin, facing +Z). Parts the
## animation poses are registered with Rig.pose_part: "body", "head", "neck",
## "claw", "leg_l", "leg_r", "shin_l", "shin_r", "satchel", "eye", "dish";
## and on the sculpted mesh "tail", "wing_l", "wing_r", "foot_l", "foot_r",
## "flap" (the satchel's), "jaw", "lid" (the eye's shutter), "grip",
## "finger_l", "finger_r", and the lead's "mast" and "pennant".
## ScrapScoutAnim (visuals/scrap_scout_anim.gd) drives them.

## The scouts' amber sensor glow.
const SENSOR := Color("FFA040")
## Rust tint for the scrap plates.
const RUST := Color("4A2E22")


static func build(leader: bool) -> Node3D:
	var rig := NpcModels.Rig.new()
	var nc := DarkRelay.NEBULA
	var hull := NpcModels._hull(NpcModels.WILD_HULL, nc, 0.04, 2.2)
	var dark := NpcModels._hull(DarkRelay.HULL, nc, 0.035, 1.8)
	var rust := NpcModels._hull(RUST, SENSOR.darkened(0.3), 0.03, 1.4)
	var amber := DarkRelay.glow_mat(SENSOR, 3.6)

	# Hips: the legs hang from here; the body leans forward over them.
	var body := NpcModels._pivot(rig, "Body", Vector3(0, 1.0, 0))
	rig.anim(body, "bob", 0.035, 5.0)
	var torso := NpcModels._pivot(body, "Torso", Vector3.ZERO)
	# Egg-shaped chest pod, tipped forward like a running bird.
	NpcModels._mi(torso, NpcModels._sph(0.42), hull, Vector3(0, 0.12, 0.05), Vector3(-18, 0, 0), Vector3(0.85, 0.8, 1.15))
	NpcModels._mi(torso, NpcModels._box(0.5, 0.08, 0.6), dark, Vector3(0, 0.38, 0.02), Vector3(-18, 0, 0))
	# Chest vent strip.
	NpcModels._mi(torso, NpcModels._box(0.28, 0.05, 0.04), DarkRelay.glow_mat(nc, 1.8), Vector3(0, 0.05, 0.5), Vector3(-18, 0, 0))
	# Tail vane for balance.
	NpcModels._mi(torso, NpcModels._box(0.05, 0.22, 0.45), dark, Vector3(0, 0.22, -0.52), Vector3(25, 0, 0))
	NpcModels._mi(torso, NpcModels._sph(0.045), DarkRelay.glow_mat(nc.lightened(0.4), 3.0), Vector3(0, 0.36, -0.74))

	# Scrap satchel on the back: a crate with a loose plate and a pipe stub.
	var satchel := NpcModels._pivot(torso, "Satchel", Vector3(0, 0.42, -0.22))
	var crate := 1.25 if leader else 1.0
	NpcModels._mi(satchel, NpcModels._box(0.36 * crate, 0.26 * crate, 0.3 * crate), rust, Vector3.ZERO, Vector3(-12, 8, 0))
	NpcModels._mi(satchel, NpcModels._box(0.3 * crate, 0.03, 0.22 * crate), dark, Vector3(0.04, 0.15 * crate, -0.02), Vector3(-6, -14, 10))
	NpcModels._mi(satchel, NpcModels._cyl(0.04, 0.04, 0.3, 6), dark, Vector3(-0.18, 0.08, 0.0), Vector3(0, 0, 70))
	NpcModels._mi(satchel, NpcModels._sph(0.04), amber, Vector3(0.12 * crate, 0.12 * crate, 0.14 * crate))

	# Neck and dish head with the single sensor eye.
	var neck := NpcModels._pivot(torso, "Neck", Vector3(0, 0.3, 0.38))
	NpcModels._mi(neck, NpcModels._cyl(0.05, 0.07, 0.34, 6), dark, Vector3(0, 0.12, 0.05), Vector3(28, 0, 0))
	var head := NpcModels._pivot(neck, "Head", Vector3(0, 0.3, 0.16))
	rig.anim(head, "sway", 0.25, 2.1)
	NpcModels._mi(head, NpcModels._box(0.26, 0.2, 0.3), hull, Vector3(0, 0, 0.04))
	# Beak-like scanner snout.
	NpcModels._mi(head, NpcModels._cyl(0.0, 0.08, 0.26, 4), dark, Vector3(0, -0.03, 0.3), Vector3(90, 45, 0))
	var eye := NpcModels._mi(head, NpcModels._sph(0.075), amber, Vector3(0, 0.04, 0.19))
	eye.name = "Eye"
	# Antenna dish, tilted back, with a lit feed horn.
	var dish := NpcModels._pivot(head, "Dish", Vector3(0, 0.14, -0.06))
	rig.anim(dish, "sway", 0.6, 1.4)
	NpcModels._mi(dish, NpcModels._cyl(0.2, 0.03, 0.08, 10), dark, Vector3(0, 0.08, 0), Vector3(-35, 0, 0))
	NpcModels._mi(dish, NpcModels._cyl(0.01, 0.015, 0.18, 4), dark, Vector3(0, 0.14, 0.04), Vector3(-35, 0, 0))
	NpcModels._mi(dish, NpcModels._sph(0.035), DarkRelay.glow_mat(SENSOR.lightened(0.2), 4.0), Vector3(0, 0.22, 0.08))
	if leader:
		# The lead scout's whip mast with two blinking tips.
		var mast := NpcModels._pivot(head, "Mast", Vector3(0.09, 0.12, -0.12))
		NpcModels._mi(mast, NpcModels._cyl(0.008, 0.02, 0.55, 4), dark, Vector3(0, 0.27, -0.05), Vector3(-12, 0, 0))
		NpcModels._mi(mast, NpcModels._sph(0.035), amber, Vector3(0, 0.55, -0.11))
		NpcModels._mi(mast, NpcModels._sph(0.025), amber, Vector3(0, 0.36, -0.08))
		rig.anim(mast, "sway_z", 0.18, 3.3)
		rig.pose_part("mast", mast)

	# Salvage claw under the chest: an upper arm and a hooked two-finger grip.
	var claw := NpcModels._pivot(torso, "Claw", Vector3(0, -0.05, 0.38))
	NpcModels._mi(claw, NpcModels._box(0.08, 0.08, 0.34), dark, Vector3(0, -0.06, 0.15), Vector3(25, 0, 0))
	for s in [-1.0, 1.0]:
		NpcModels._mi(claw, NpcModels._cyl(0.0, 0.035, 0.22, 4), rust, Vector3(s * 0.05, -0.17, 0.32), Vector3(130, 0, s * 12.0))
	NpcModels._mi(claw, NpcModels._sph(0.03), amber, Vector3(0, -0.12, 0.3))

	# Legs: reverse-knee bird legs (thigh back, shin forward, toes splayed).
	for s in [-1.0, 1.0]:
		var key := "l" if s < 0.0 else "r"
		var leg := NpcModels._pivot(body, "Leg_" + key, Vector3(s * 0.2, -0.1, -0.02))
		NpcModels._mi(leg, NpcModels._box(0.1, 0.42, 0.12), dark, Vector3(0, -0.18, -0.08), Vector3(-25, 0, 0))
		var shin := NpcModels._pivot(leg, "Shin_" + key, Vector3(0, -0.36, -0.17))
		NpcModels._mi(shin, NpcModels._box(0.07, 0.5, 0.08), hull, Vector3(0, -0.22, 0.07), Vector3(18, 0, 0))
		# Knee joint glow.
		NpcModels._mi(shin, NpcModels._sph(0.05), DarkRelay.glow_mat(nc.lightened(0.3), 2.4), Vector3.ZERO)
		for t in [-1.0, 0.0, 1.0]:
			NpcModels._mi(shin, NpcModels._box(0.03, 0.03, 0.18), dark, Vector3(t * 0.05, -0.47, 0.18), Vector3(0, t * 22.0, 0))
		rig.pose_part("leg_" + key, leg)
		rig.pose_part("shin_" + key, shin)

	if leader:
		# Shoulder plating over the chest pod.
		for s in [-1.0, 1.0]:
			NpcModels._mi(torso, NpcModels._box(0.12, 0.22, 0.4), rust, Vector3(s * 0.33, 0.26, 0.1), Vector3(-18, 0, s * -22.0))

	# Pivots for the sculpted pieces that move on their own (bare: only the
	# sculpted mesh draws them). They come last, so the parts above keep
	# their places in the model.
	rig.pose_part("tail", NpcModels._pivot(torso, "", Vector3(0, 0.2, -0.4)))
	for s in [-1.0, 1.0]:
		var side := "l" if s < 0.0 else "r"
		rig.pose_part("wing_" + side, NpcModels._pivot(torso, "", Vector3(s * 0.3, 0.27, 0.2)))
		rig.pose_part("foot_" + side, NpcModels._pivot(rig.parts["shin_" + side], "", Vector3(0, -0.45, 0.13)))
	rig.pose_part("flap", NpcModels._pivot(satchel, "", Vector3(0, 0.14, 0.13) * crate))
	rig.pose_part("jaw", NpcModels._pivot(head, "", Vector3(0, -0.06, 0.1)))
	rig.pose_part("lid", NpcModels._pivot(head, "", Vector3(0, 0.04, 0.17)))
	var grip := NpcModels._pivot(claw, "", Vector3(0, -0.15, 0.3))
	rig.pose_part("grip", grip)
	for s in [-1.0, 1.0]:
		rig.pose_part("finger_l" if s < 0.0 else "finger_r", NpcModels._pivot(grip, "", Vector3(s * 0.05, -0.03, 0.02)))
	if leader:
		rig.pose_part("pennant", NpcModels._pivot(rig.parts["mast"], "", Vector3(0, 0.51, -0.1)))

	rig.pose_part("body", torso)
	rig.pose_part("neck", neck)
	rig.pose_part("head", head)
	rig.pose_part("dish", dish)
	rig.pose_part("eye", eye)
	rig.pose_part("claw", claw)
	rig.pose_part("satchel", satchel)
	rig.add_child(ScrapScoutAnim.new())
	return rig
