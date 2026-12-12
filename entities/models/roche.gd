extends ChampionModel
## Roche, Enchanter: a slender figure in a moon-gray suit with a smooth
## round helm, a broken ring of moon debris orbiting at the waist. The
## debris chips fill with silver-teal light as Roche's Tidal Mass grows,
## the ring spins faster on casts. She walks with a light, gliding step.
## Each spell has its own hand-made pose:
##   Q Fracture Line: the right hand rises high and chops straight down
##                    along the line, the ring flipping upright to slice
##                    along it.
##   W Turn the Tide: palms turned up, both arms lift from low at her sides
##                    to overhead, the ring rising up her body to crown her
##                    head.
##   E Tidebind: the left palm thrust out at the target, then clenched and
##               dragged back to her chest as she leans away, the ring
##               tipping toward the target.
##   R Roche Limit: rises onto her toes with both arms up in a wide V, then
##                  pulls them down together to her chest as if hauling a
##                  moon in; the ring flies out wide and sinks to her knees.
## Death: the ring collapses and the chips fall like rubble.

var _ring: Node3D
var _chips: Array[MeshInstance3D] = []
var _chip_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _spin := 0.0

const SILVER := Color("E8F0F2")
const TIDE := Color("9FD4CF")
const CHIPS := 9


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	humanoid({"hip": 0.88, "hip_w": 0.12, "leg_w": 0.12, "torso_w": 0.36, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.155, "arm_w": 0.09, "arm_len": 0.55})
	# A light, gliding step: low feet, a soft arm swing, barely leaning.
	stride = 0.5
	foot_lift = 0.05
	arm_swing = 0.22
	lean = 0.08
	# Smooth round helm with a crescent visor.
	_visor_mat = DarkRelay.glow_mat(TIDE, 1.8)
	part(box(0.22, 0.05, 0.03), _visor_mat, Vector3(0, 0.02, 0.15), Vector3(0, 0, 0), Vector3.ONE, head)
	part(box(0.14, 0.025, 0.03), _visor_mat, Vector3(0, -0.035, 0.15), Vector3(0, 0, 0), Vector3.ONE, head)
	part(sphere(0.17, 16), mat_trim, Vector3(0, 0.0, -0.01), Vector3.ZERO, Vector3(1, 1, 0.95), head)
	part(box(0.36, 0.035, 0.23), mat_team, Vector3(0, 0.26, 0), Vector3.ZERO, Vector3.ONE, torso)
	# A soft collar and a long tabard panel, moon-gray.
	part(cyl(0.16, 0.2, 0.08, 14), mat_tint, Vector3(0, 0.52, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.2, 0.42, 0.02), mat_tint, Vector3(0, -0.08, 0.125), Vector3.ZERO, Vector3.ONE, torso)
	# The broken debris ring: chips on a tilted orbit, one gap left open.
	_ring = pivot(Vector3(0, 1.0, 0))
	_chip_mat = DarkRelay.glow_mat(TIDE, 1.0)
	for i in CHIPS:
		var ang := TAU * float(i) / float(CHIPS + 2)
		var chip := part(box(0.13, 0.08, 0.1), _chip_mat if i % 3 != 1 else mat_hull,
			Vector3(cos(ang) * 0.65, 0, sin(ang) * 0.65), Vector3(randf() * 40.0, ang * 57.3, randf() * 40.0), Vector3.ONE * (0.8 + 0.1 * (i % 3)), _ring)
		_chips.append(chip)
	# Silver bracers.
	for hand in [hand_l, hand_r]:
		part(cyl(0.06, 0.06, 0.1, 10), DarkRelay.glow_mat(SILVER, 1.0), Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, hand)


func _pose(delta: float) -> void:
	pose_humanoid()
	var champ = get_parent()
	var fill := 0.0
	if champ != null and champ.get("roche_bank") != null and champ.has_method("passive_value"):
		var cap: float = champ.passive_value("bank_cap")
		if cap > 0.0:
			fill = clampf(champ.roche_bank / cap, 0.0, 1.0)
	_chip_mat.emission_energy_multiplier = 0.8 + fill * 2.6 + cast_pulse * 2.0
	_visor_mat.emission_energy_multiplier = 1.4 + fill * 1.2
	_spin += delta * (0.9 + cast_pulse * 6.0 + fill * 0.6)
	var tilt_x := 0.28
	var tilt_z := 0.12
	var wide := 1.0 + cast_pulse * 0.3
	var ring_y := 1.0 + sin(time * 1.6) * 0.04
	for i in _chips.size():
		_chips[i].position.y = sin(time * 2.0 + i * 1.3) * 0.05
	# A light, open stance; the right hand flicks shards on attacks.
	arm_l.rotation = Vector3(-0.2 - step * arm_swing, 0, 0.35)
	arm_r.rotation = Vector3(-0.35 + step * arm_swing - windup_blend * 1.0 - attack_kick * 0.6, 0, -0.3)
	var t := cast_t()
	var w := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Fracture Line: a chop from high straight down along the line.
			var raise := ease01(t / 0.05)
			var chop := ease01((t - 0.05) / 0.08)
			_arm(arm_r, Vector3(lerpf(-2.85, -1.2, chop), 0.0, lerpf(-0.15, 0.05, chop)), raise * w)
			_arm(arm_l, Vector3(0.4, 0.0, 0.3), raise * w)
			torso.rotation.x += (-0.15 * raise * (1.0 - chop) + 0.3 * chop) * w
			torso.rotation.y += 0.2 * chop * w
			head.rotation.x += 0.15 * chop * w
			leg_r.rotation.x -= 0.3 * chop * w
			leg_l.rotation.x += 0.25 * chop * w
			tilt_z = lerpf(tilt_z, PI * 0.5, chop * w)
			tilt_x = lerpf(tilt_x, 0.0, chop * w)
		"W":
			# Turn the Tide: palms up, arms lifting overhead; the ring crowns her.
			var lift := ease01(t / 0.16)
			_arm(arm_l, Vector3(lerpf(-0.35, -2.75, lift), 0.0, lerpf(0.9, 0.35, lift)), ease01(t / 0.04) * w)
			_arm(arm_r, Vector3(lerpf(-0.35, -2.75, lift), 0.0, lerpf(-0.9, -0.35, lift)), ease01(t / 0.04) * w)
			head.rotation.x -= 0.35 * lift * w
			torso.rotation.x -= 0.1 * lift * w
			hips.position.y += 0.03 * lift * w
			ring_y = lerpf(ring_y, 1.95, lift * w)
			wide = lerpf(wide, 0.6, lift * w)
			tilt_x = lerpf(tilt_x, 0.0, lift * w)
			tilt_z = lerpf(tilt_z, 0.0, lift * w)
		"E":
			# Tidebind: left palm thrust out, then clenched and dragged back.
			var thrust := ease01(t / 0.07)
			var drag := ease01((t - 0.12) / 0.15)
			_arm(arm_l, Vector3(lerpf(-1.6, -1.0, drag), 0.0, lerpf(0.05, -0.45, drag)), thrust * w)
			torso.rotation.y -= 0.3 * thrust * w
			torso.rotation.x -= 0.18 * drag * w
			hips.position.z -= 0.05 * drag * w
			leg_l.rotation.x -= 0.3 * thrust * w
			leg_r.rotation.x += 0.15 * thrust * w
			_arm(arm_r, Vector3(0.2, 0.0, -0.5), thrust * w)
			tilt_x = lerpf(tilt_x, 0.75, thrust * w)
		"R":
			# Roche Limit: a wide V overhead, hauled down to the chest.
			var up := ease01(t / 0.06)
			var haul := ease01((t - 0.07) / 0.11)
			_arm(arm_l, Vector3(lerpf(-2.6, -1.25, haul), 0.0, lerpf(0.75, -0.45, haul)), up * w)
			_arm(arm_r, Vector3(lerpf(-2.6, -1.25, haul), 0.0, lerpf(-0.75, 0.45, haul)), up * w)
			hips.position.y += (0.06 * up * (1.0 - haul) - 0.12 * haul) * w
			torso.rotation.x += (-0.2 * up * (1.0 - haul) + 0.3 * haul) * w
			head.rotation.x += (-0.4 * up * (1.0 - haul) + 0.2 * haul) * w
			leg_l.rotation.x -= 0.2 * haul * w
			leg_r.rotation.x += 0.2 * haul * w
			wide = 1.0 + 1.3 * ease01(t / 0.12) * w
			ring_y = lerpf(ring_y, 0.45, haul * w)
			tilt_x = lerpf(tilt_x, 0.05, haul * w)
			tilt_z = lerpf(tilt_z, 0.0, haul * w)
	_ring.position = Vector3(0, ring_y, 0)
	_ring.basis = Basis.from_euler(Vector3(tilt_x, 0, tilt_z)) * Basis(Vector3.UP, _spin) * Basis.from_scale(Vector3(wide, 1, wide))
	if cast_pulse > 0.0:
		_feet_on_floor()


## Keeps the soles on the floor when a cast pose sinks the hips: a leg that
## would push its foot through the floor swings out until it fits.
func _feet_on_floor() -> void:
	_foot_fit(leg_l)
	_foot_fit(leg_r)


func _foot_fit(leg: Node3D) -> void:
	var reach := hip_height * cos(leg.rotation.z)
	if reach <= 0.0:
		return
	var side := -1.0 if leg.rotation.x < 0.0 else 1.0
	# A few passes, since the tilted sole needs more room the further it swings.
	for i in 3:
		var room := hips.position.y + leg.position.y + 0.005 - 0.16 * absf(sin(leg.rotation.x)) - 0.1 * absf(sin(leg.rotation.z))
		if room >= reach * cos(leg.rotation.x):
			return
		leg.rotation.x = acos(clampf(room / reach, 0.0, 1.0)) * side


func _death_extra(d: float) -> void:
	# The ring stops and its chips fall to the floor like rubble.
	for i in _chips.size():
		_chips[i].position.y = -minf(d * 1.6, 1.0) * (0.95 + 0.05 * (i % 3))
