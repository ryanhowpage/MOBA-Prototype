extends ChampionModel
## Lodestar, Enchanter: Halcyon's navigation beacon in a body. Tall and calm,
## in white-and-gold Halcyon plating, with a slowly turning four-pointed star
## where a face would be and a long tabard of gold light lines. Her right hand
## gathers starlight while an attack winds up. Each spell has its own
## hand-made pose:
##   Q Starline: an archer's draw and loose, side-on, the left arm straight
##               at the target and the glowing right hand springing back.
##   W Guiding Link: the glowing hand reaches out level to her side toward
##                   the ally, head turned to follow, left hand on her core.
##   E Polaris Ward: forearms crossed overhead in an X, braced wide.
##   R North Star: rises on her toes, lifts the star off her own shoulders
##                 with both hands and pushes it up and out ahead, stepping
##                 into it; the star swells as it leaves her.

var _star: Node3D
var _star_mat: StandardMaterial3D
var _hand_mat: StandardMaterial3D
var _halo: MeshInstance3D
# Loose pieces of the sculpted mesh: the tabard's two halves and the plumb
# line at her left hip. They hang still until an animation moves them.
var _tabard_f: Node3D
var _tabard_b: Node3D
var _plumb: Node3D

const STAR_REST := Vector3(0, 0.08, 0)


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	death_side = -1.0
	var plate := DarkRelay.hull_mat(Color(0.92, 0.9, 0.84))
	plate.roughness = 0.35
	plate.emission_enabled = true
	plate.emission = Color(0.95, 0.9, 0.8)
	plate.emission_energy_multiplier = 0.15
	DarkRelay.add_rim(plate, team_color, 0.04, 2.0)
	mat_hull = plate
	humanoid({"hip": 1.0, "hip_w": 0.13, "leg_w": 0.15, "torso_w": 0.42, "torso_h": 0.62, "torso_d": 0.28, "head_r": 0.0, "arm_w": 0.12, "arm_len": 0.66})
	stride = 0.4
	arm_swing = 0.2
	# Motion: a calm, tall glide with no bounce, the star held level; deep
	# slow breaths, and at rest one long sigh as the star brightens and
	# slows. Her shots push her back a touch; every spell lifts her tall and
	# she holds it long.
	motion_style({
		"breath_rate": 1.8, "breath": 1.4, "sway_rate": 0.65, "sway": 1.1,
		"fidget": "sigh", "fidget_every": 9.0, "fidget_len": 3.2,
		"hip_roll": 0.35, "swagger": 0.9, "nod": -0.5,
		"atk_lean": 0.1, "atk_twist": 0.3, "atk_recoil": 0.3, "atk_follow": 3.8,
		"cast_snap": 1.6, "cast_accent": "rise", "cast_amp": 1.3,
	})
	var gold := DarkRelay.glow_mat(Color(1.0, 0.82, 0.4), 1.2)
	# Gold trim at the joints and a long tabard front and back.
	for leg in [leg_l, leg_r]:
		part(torus(0.07, 0.1, 12), gold, Vector3(0, -0.5, 0), Vector3.ZERO, Vector3(1, 0.5, 1), leg)
		part(box(0.17, 0.12, 0.26), mat_trim, Vector3(0, -0.94, 0.04), Vector3.ZERO, Vector3.ONE, leg)
	part(box(0.3, 0.7, 0.03), gold, Vector3(0, -0.1, 0.16), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.3, 0.7, 0.03), gold, Vector3(0, -0.1, -0.16), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.44, 0.05, 0.3), mat_team, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Shoulder fins like compass needles.
	for s in [-1.0, 1.0]:
		part(prism(0.06, 0.34, 0.16), gold, Vector3(0.28 * s, 0.78, 0), Vector3(0, 0, -30 * s), Vector3.ONE, torso)
	part(sphere(0.09, 10), mat_trim, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	_hand_mat = DarkRelay.glow_mat(Color(1.0, 0.88, 0.5), 1.0)
	part(sphere(0.1, 10), _hand_mat, Vector3(0, -0.04, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	# The head: a slim neck collar and the turning four-pointed star.
	head = pivot(Vector3(0, 0.9, 0), torso)
	part(cyl(0.1, 0.13, 0.12, 12), mat_trim, Vector3(0, -0.16, 0), Vector3.ZERO, Vector3.ONE, head)
	_star = pivot(STAR_REST, head)
	_star_mat = DarkRelay.glow_mat(Color(1.0, 0.92, 0.6), 3.0)
	for i in 4:
		var ray := part(prism(0.09, 0.32, 0.05), _star_mat, Vector3.ZERO, Vector3(0, 0, 90.0 * i), Vector3.ONE, _star)
		ray.position = Vector3(sin(deg_to_rad(90.0 * i)) * -0.14, cos(deg_to_rad(90.0 * i)) * 0.14, 0)
	part(sphere(0.07, 10), DarkRelay.glow_mat(Color.WHITE, 4.0), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _star)
	_halo = part(torus(0.24, 0.27, 20), DarkRelay.glow_mat(team_color, 1.4), Vector3(0, 0.08, -0.06), Vector3(90, 0, 0), Vector3.ONE, head)
	_tabard_f = pivot(Vector3(0, 0.14, 0.14), hips)
	_tabard_b = pivot(Vector3(0, 0.14, -0.14), hips)
	_plumb = pivot(Vector3(0.19, 0.1, 0.03), hips)


var _star_at_fall := 0.0


func _pose(_delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-windup_blend * 1.3 - attack_kick * 0.3 + step * 0.2, 0, -0.08)
	_hand_mat.emission_energy_multiplier = 1.0 + windup_blend * 4.0 + attack_kick * 5.0
	_star.position = STAR_REST
	_star.scale = Vector3.ONE
	var spin := 0.0
	var kick := attack_kick
	var gather := windup_blend * (1.0 - kick)
	if time > 0.0:
		var scan := sin(time * 0.92) * idle_weight()
		var drift := sin(time * 1.6) * idle_weight()
		head.rotation.y += 0.26 * scan
		torso.rotation.y += 0.1 * scan + 0.26 * gather - 0.28 * kick
		arm_l.rotation.x -= 0.42 + 0.11 * drift + 0.52 * gather
		arm_l.rotation.z += 0.22 + 0.34 * kick
		arm_r.rotation.x = step * 0.22 - 0.32 - 0.14 * drift - 0.68 * gather - 1.41 * kick
		arm_r.rotation.z = -0.19 + 0.54 * gather - 0.39 * sin(PI * kick)
		torso.rotation.x += 0.15 * kick - 0.09 * gather
		_hand_mat.emission_energy_multiplier = 1.0 + 4.0 * gather + 5.0 * kick
	var glow := 3.0
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		var settle := sin(PI * ease01((t - 0.16) / 0.55))
		var arrive := ease01(t / 0.15) * w
		match cast_key:
			"Q":
				# Starline: an archer's draw, side-on with the left shoulder
				# leading; the left arm locks straight at the target (its yaw
				# undoes the turn) and the right hand, drawn to her chin,
				# springs back open on the loose.
				var draw := ease01(t / 0.085)
				var loose := ease01((t - 0.078) / 0.105)
				hips.rotation.y -= 0.27 * draw * w
				torso.rotation.y -= (0.5 - 0.14 * loose) * draw * w
				head.rotation.y += 0.54 * draw * w
				torso.rotation.z += 0.13 * loose * w
				_arm(arm_l, Vector3(-1.57, 0.7, 0.0), draw * w)
				_arm(arm_r, Vector3(lerpf(-1.4, -0.55 + 0.29 * settle, loose), 0.0, lerpf(0.6, -1.04, loose)), draw * w)
				leg_l.rotation.x -= 0.3 * draw * w
				leg_r.rotation.x += 0.25 * draw * w
				glow += 3.0 * arrive
				_hand_mat.emission_energy_multiplier += 4.0 * (1.0 - loose) * draw * w
			"W":
				# Guiding Link: the glowing hand reaches out level to her side
				# toward the ally, head turned after it, leaning in; the left
				# hand rests over her core.
				var reach := ease01(t / 0.16)
				_arm(arm_r, Vector3(-0.28 - 0.24 * settle, 0.0, -1.62 + 0.12 * settle), reach * w)
				_arm(arm_l, Vector3(-1.2, 0.0, -0.75), reach * w)
				head.rotation.y -= 0.7 * reach * w
				torso.rotation.z += (0.17 + 0.06 * settle) * arrive
				leg_r.rotation.z = -0.12 * reach * w
				hips.position.x -= 0.075 * reach * w
				_hand_mat.emission_energy_multiplier += 4.0 * reach * w
				spin = 0.38 * arrive
			"E":
				# Polaris Ward: forearms crossed overhead in an X, feet braced
				# wide, the star ducked a little under them.
				var brace := ease01(t / 0.17)
				var fan := sin(PI * clampf(t / 0.17, 0.0, 1.0))
				arm_l.rotation.z += 1.08 * fan
				arm_r.rotation.z -= 1.08 * fan
				_arm(arm_l, Vector3(-2.7 + 0.2 * settle, 0.0, -0.55), brace * w)
				_arm(arm_r, Vector3(-2.7 + 0.2 * settle, 0.0, 0.55), brace * w)
				hips.position.y -= 0.052 * brace * w
				leg_l.rotation.z = 0.34 * brace * w
				leg_r.rotation.z = -0.34 * brace * w
				torso.rotation.x += 0.08 * brace * w
				head.rotation.x += 0.2 * brace * w
				glow += 2.0 * arrive
			"R":
				# North Star: up on her toes, both hands lift the star off her
				# shoulders, then push it up and out ahead as she steps into
				# it; the star rises from her collar and swells.
				var lift := ease01(t / 0.09)
				var push := ease01((t - 0.07) / 0.12)
				var x := lerpf(lerpf(-1.0, -2.95, lift), -2.25 + 0.32 * settle, push)
				_arm(arm_l, Vector3(x, 0.0, lerpf(-0.45, 0.61, push)), lift * w)
				_arm(arm_r, Vector3(x, 0.0, lerpf(0.45, -0.61, push)), lift * w)
				hips.position.y += 0.042 * lift * (1.0 - push) * w
				torso.rotation.x += lerpf(-0.15 * lift, 0.15, push) * w
				leg_l.rotation.x -= 0.35 * push * w
				leg_r.rotation.x += 0.3 * push * w
				_star.position = STAR_REST.lerp(Vector3(0.0, 0.49 + 0.12 * settle, 0.58 + 0.26 * settle), push * w)
				_star.scale = Vector3.ONE * (1.0 + 0.7 * push * w)
				spin = TAU * ease01(t / 0.84)
				glow += 5.0 * arrive
	# Her sigh at rest: the star swells and brightens on the breath.
	var sigh := _flourish()
	_star.scale *= 1.0 + 0.15 * sigh
	glow += 1.5 * sigh
	if not dying:
		_star.rotation.z = time * 0.6 + spin
		_star_at_fall = _star.rotation.z
	if time > 0.0:
		var swing := sin(gait_phase - 0.63)
		var sway := swing * minf(stride_scale, 1.0)
		var wave := sin(TAU * cast_t()) * cast_env()
		_tabard_f.rotation = Vector3(-0.08 * swing * sway - 0.065 * absf(wave), 0, 0.045 * sway)
		_tabard_b.rotation = Vector3(0.13 * move_blend + 0.06 * absf(wave), 0.04 * sway, -0.07 * sway)
		_plumb.rotation = Vector3(0.33 * sway + 0.18 * wave, 0, -0.31 * torso.rotation.z - 0.16 * sin(PI * kick) + 0.06 * sin(time * 1.6 - 0.4))
	_star_mat.emission_energy_multiplier = glow + sin(time * 1.3) * 0.3
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


## Strength of the idle flourish for this model's own idle touch: the same
## calm gate ChampionModel._motion() uses (standing, not winding up,
## attacking or casting), so the touch never fights an attack or cast pose.
func _flourish() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	var calm := idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)
	return motion.fidget_env(time) * calm


func _death_extra(d: float) -> void:
	var quiet := ease01(d / 0.54)
	hips.position.y = lerpf(hips.position.y, 0.55, quiet)
	# Let both knees trail the fall so the thigh-weighted hem follows the
	# legs behind her instead of folding forward under the belt.
	var kneel := ease01(d / 0.4)
	head.rotation.y *= 1.0 - kneel
	torso.rotation.y *= 1.0 - kneel
	_star.scale = _star.scale.lerp(Vector3.ONE, kneel)
	var fall := ease01((d - 0.44) / 0.43)
	var rest := ease01((d - 0.8) / 0.2)
	var landing := sin(PI * clampf((d - 0.72) / 0.22, 0.0, 1.0))
	leg_l.rotation.x = -1.02 * kneel + 1.31 * fall
	leg_r.rotation.x = -0.95 * kneel + 1.23 * fall
	rotation.x = 1.34 * fall - 0.045 * landing
	position.y = 0.10 * fall - 0.025 * rest
	torso.rotation.x = 0.32 * kneel - 0.19 * fall
	head.rotation.x = 0.42 * kneel - 0.37 * fall
	_arm(arm_l, Vector3(-0.51, 0, 1.23), fall)
	_arm(arm_r, Vector3(-0.37, 0, -0.91), fall)
	_tabard_b.rotation = Vector3(0.21 * kneel + 0.16 * landing, 0, 0.04 * fall)
	_tabard_f.rotation = Vector3(-0.13 * kneel + 0.25 * fall, 0, 0)
	_plumb.rotation = Vector3(-0.44 * fall + 0.18 * landing, 0, 0.22 * fall)
	_star.rotation.z = _star_at_fall + 0.48 * (2.0 * d - d * d)


## Take a bow, then trace true north with one hand as the star finds its heading.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var bow := sin(PI * ease01(t / 0.44))
	var north := ease01((t - 0.18) / 0.38)
	var glint := sin(PI * ease01((t - 0.35) / 0.34))
	leg_l.rotation.z += 0.17 * w
	leg_l.rotation.x += 0.29 * w
	leg_r.rotation.z -= 0.35 * w
	hips.position.y -= 0.024 * w
	hips.position.x += 0.085 * north * w
	torso.rotation += Vector3(0.41 * bow - 0.09 * north, 0.34 * north, -0.12 * north) * w
	head.rotation += Vector3(0.16 * bow - 0.14 * north, -0.39 * north, 0.12 * north) * w
	_arm(arm_r, Vector3(-1.19 - 1.79 * north, 0.0, 0.58 - 0.97 * north - 0.63 * sin(PI * north)), w)
	_arm(arm_l, Vector3(0.29 - 0.69 * north, 0.0, 0.32 + 0.76 * north), w)
	_star.rotation.z += (1.57 * north + 0.12 * glint) * w
	_star.scale *= 1.0 + (0.19 * north + 0.15 * glint) * w
	_plumb.rotation.z += (0.32 * bow - 0.17 * glint) * w
