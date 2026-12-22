extends ChampionModel
## Ansible, Enchanter: a Drifter comms rig in a body. A slim violet comms
## suit with a ribbed collar, a visor slit, a folding dish antenna on her
## back and two paired orbs that circle her shoulders, always facing each
## other along a thin line of light. Her right hand charges a ping while an
## attack winds up. Each spell has its own pose: a two-finger point that
## fires the ping (Q), arms spread to cast the shield over both of them (W),
## a crossed-arm blink-turn as she trades places (E), and both hands clasped
## overhead as the pair entangles (R). On death the orbs drift apart.

var _orbs: Node3D
var _orb_l: MeshInstance3D
var _orb_r: MeshInstance3D
var _orb_line: MeshInstance3D
var _dish: Node3D
var _dish_mat: StandardMaterial3D
var _hand_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
# Free to swing (the sculpted mesh hangs on them): the Drifter cloth round
# her left hip and the old call handset on its cord over her right thigh.
var _wrap: Node3D
var _handset: Node3D


func _build() -> void:
	# Each ability has its own pose in _pose() (by cast_key), and the death
	# its own fall (ChampionModel death styles) with a flourish below.
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "spin"
	var suit := DarkRelay.hull_mat(Color(0.2, 0.16, 0.3))
	DarkRelay.add_rim(suit, team_color, 0.04, 2.0)
	mat_hull = suit
	humanoid({"hip": 0.98, "hip_w": 0.12, "leg_w": 0.13, "torso_w": 0.4, "torso_h": 0.54, "torso_d": 0.25, "head_r": 0.15, "arm_w": 0.1, "arm_len": 0.6})
	stride = 0.48
	arm_swing = 0.3
	# Light and quick on her feet, listening more than looking: short
	# breaths, a loose easy sway, head cocked now and then as the dish tunes
	# in. The ping hand flicks out and back; every spell snaps her forward.
	motion_style({
		"breath_rate": 2.6, "breath": 0.8, "sway_rate": 1.3, "sway": 0.6,
		"fidget": "tilt", "fidget_every": 6.0, "fidget_len": 1.4,
		"bounce": 0.2, "hip_roll": 0.3, "swagger": 0.6, "nod": -0.2, "tilt": 0.15,
		"atk_lean": 0.15, "atk_twist": 0.25, "atk_recoil": 0.2, "atk_follow": 4.5,
		"cast_snap": 3.2, "cast_accent": "snap", "cast_amp": 0.9,
	})
	var violet := DarkRelay.glow_mat(tint, 1.6)
	# Ribbed collar and a visor slit across the face.
	for i in 3:
		part(torus(0.12 + i * 0.012, 0.15 + i * 0.012, 14), mat_trim, Vector3(0, -0.12 + i * 0.035, 0), Vector3.ZERO, Vector3(1, 0.5, 1), head)
	_visor_mat = DarkRelay.glow_mat(tint.lightened(0.3), 2.5)
	part(box(0.26, 0.05, 0.06), _visor_mat, Vector3(0, 0.02, 0.12), Vector3.ZERO, Vector3.ONE, head)
	# A whip antenna off the helmet with a team-colored tip.
	part(cyl(0.008, 0.012, 0.3, 6), mat_trim, Vector3(0.09, 0.22, -0.02), Vector3(0, 0, -12), Vector3.ONE, head)
	part(sphere(0.028, 6), mat_team, Vector3(0.12, 0.37, -0.02), Vector3.ZERO, Vector3.ONE, head)
	# Signal lines down the chest and legs.
	part(box(0.04, 0.5, 0.02), violet, Vector3(0, 0.42, 0.13), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.41, 0.04, 0.26), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	for leg in [leg_l, leg_r]:
		part(box(0.03, 0.4, 0.02), violet, Vector3(0, -0.5, 0.075), Vector3.ZERO, Vector3.ONE, leg)
	# Backpack and the folding dish.
	part(box(0.3, 0.32, 0.12), mat_trim, Vector3(0, 0.48, -0.18), Vector3.ZERO, Vector3.ONE, torso)
	_dish = pivot(Vector3(0, 0.72, -0.24), torso)
	_dish_mat = DarkRelay.glow_mat(tint, 1.2)
	part(cyl(0.3, 0.08, 0.06, 18), mat_trim, Vector3.ZERO, Vector3(-70, 0, 0), Vector3.ONE, _dish)
	part(torus(0.27, 0.3, 18), _dish_mat, Vector3(0, 0.0, 0.0), Vector3(20, 0, 0), Vector3.ONE, _dish)
	part(cyl(0.01, 0.01, 0.22, 6), mat_trim, Vector3(0, 0.05, -0.1), Vector3(-70, 0, 0), Vector3.ONE, _dish)
	part(sphere(0.045, 8), violet, Vector3(0, 0.09, -0.19), Vector3.ZERO, Vector3.ONE, _dish)
	# Hands: a plain left glove, a charging right one.
	part(sphere(0.07, 8), mat_trim, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	_hand_mat = DarkRelay.glow_mat(tint.lightened(0.2), 1.0)
	part(sphere(0.075, 8), _hand_mat, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# The paired orbs, joined by a line of light.
	_orbs = pivot(Vector3(0, 0.62, 0), torso)
	_orb_l = part(sphere(0.085, 12), DarkRelay.glow_mat(tint.lightened(0.35), 3.0), Vector3(0.5, 0, 0), Vector3.ZERO, Vector3.ONE, _orbs)
	_orb_r = part(sphere(0.085, 12), DarkRelay.glow_mat(tint.lightened(0.35), 3.0), Vector3(-0.5, 0, 0), Vector3.ZERO, Vector3.ONE, _orbs)
	for o in [_orb_l, _orb_r]:
		part(torus(0.1, 0.12, 12), mat_trim, Vector3.ZERO, Vector3(90, 0, 0), Vector3(1, 0.3, 1), o)
	_orb_line = part(box(1.0, 0.012, 0.012), DarkRelay.glow_mat(tint, 1.5), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _orbs)
	_wrap = pivot(Vector3(0.1, 0.12, 0), hips)
	_handset = pivot(Vector3(-0.045, -0.03, 0.115), leg_r)


func _pose(delta: float) -> void:
	pose_humanoid()
	arm_r.rotation.x -= windup_blend * 1.15 + attack_kick * 0.3
	_hand_mat.emission_energy_multiplier = 1.0 + windup_blend * 4.0 + attack_kick * 5.0
	var cast := cast_pulse
	var t := 1.0 - cast
	var env := ease01(cast * 2.5)
	var orb_speed := 1.2
	var orb_gap := 0.5
	var dish_tilt := 0.0
	var glow := 2.5
	if cast > 0.0:
		match cast_key:
			"Q":
				# Ping: a straight two-finger point, the dish snapping forward.
				arm_r.rotation = Vector3(-1.55 * env, 0, -0.05)
				torso.rotation.y = -0.3 * ease01(t * 4.0) * env
				dish_tilt = 0.6 * env
				glow += 3.0 * env
			"W":
				# Split Shield: both arms spread wide, the orbs flung out.
				arm_l.rotation = Vector3(-0.4 * env, 0, 1.3 * env)
				arm_r.rotation = Vector3(-0.4 * env, 0, -1.3 * env)
				orb_gap = 0.5 + 0.35 * env
				glow += 2.0 * env
			"E":
				# Swap: arms crossed over the chest and a sharp half turn.
				arm_l.rotation = Vector3(-1.4 * env, 0, -0.8 * env)
				arm_r.rotation = Vector3(-1.4 * env, 0, 0.8 * env)
				torso.rotation.y += PI * ease01(t * 3.0) * env
				orb_speed = 8.0
			"R":
				# Quantum Pair: hands clasped overhead, orbs spinning tight.
				var lift := ease01(t * 2.0)
				arm_l.rotation = Vector3(-2.9 * lift * env, 0, -0.25)
				arm_r.rotation = Vector3(-2.9 * lift * env, 0, 0.25)
				hips.position.y += 0.05 * env
				orb_gap = 0.5 - 0.25 * env
				orb_speed = 10.0
				glow += 5.0 * env
	_orbs.rotation.y += delta * orb_speed
	_orb_l.position = Vector3(orb_gap, 0, 0)
	_orb_r.position = Vector3(-orb_gap, 0, 0)
	_orb_line.visible = true
	_orb_line.scale.x = orb_gap * 2.0
	_orbs.position.y = 0.62 + sin(time * 1.6) * 0.04
	_dish.rotation.x = -dish_tilt + sin(time * 0.7) * 0.05
	_dish.rotation.y = sin(time * 0.4) * 0.4
	# Tilt flourish: as she cocks her head to listen, the dish swings round
	# with it, tuning in, and the visor brightens.
	var tune := (motion.fidget_env(time) if motion != null else 0.0) * idle_weight() * (1.0 - minf(cast_pulse * 3.0, 1.0)) * (1.0 - windup_blend)
	_dish.rotation.y += 0.7 * tune
	glow += 1.5 * tune
	_visor_mat.emission_energy_multiplier = glow + sin(time * 3.0) * 0.4
	_dish_mat.emission_energy_multiplier = 1.0 + glow * 0.3
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


## Death: the paired orbs drift apart and the line between them goes dark.
func _death_extra(d: float) -> void:
	var gap := 0.5 + d * 1.2
	_orb_l.position = Vector3(gap, -d * 0.5, 0)
	_orb_r.position = Vector3(-gap, -d * 0.5, 0)
	_orb_line.visible = d < 0.3
