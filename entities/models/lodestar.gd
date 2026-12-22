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


func _pose(delta: float) -> void:
	pose_humanoid()
	arm_r.rotation = Vector3(-windup_blend * 1.3 - attack_kick * 0.3 + step * 0.2, 0, -0.08)
	_hand_mat.emission_energy_multiplier = 1.0 + windup_blend * 4.0 + attack_kick * 5.0
	_star.position = STAR_REST
	_star.scale = Vector3.ONE
	var spin := 0.6
	var glow := 3.0
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Starline: an archer's draw, side-on with the left shoulder
				# leading; the left arm locks straight at the target (its yaw
				# undoes the turn) and the right hand, drawn to her chin,
				# springs back open on the loose.
				var draw := ease01(t / 0.05)
				var loose := ease01((t - 0.06) / 0.06)
				torso.rotation.y -= 0.7 * draw * w
				_arm(arm_l, Vector3(-1.57, 0.7, 0.0), draw * w)
				_arm(arm_r, Vector3(lerpf(-1.4, -0.9, loose), 0.0, lerpf(0.6, -0.7, loose)), draw * w)
				leg_l.rotation.x -= 0.3 * w
				leg_r.rotation.x += 0.25 * w
				glow += 3.0 * w
				_hand_mat.emission_energy_multiplier += 4.0 * (1.0 - loose) * w
			"W":
				# Guiding Link: the glowing hand reaches out level to her side
				# toward the ally, head turned after it, leaning in; the left
				# hand rests over her core.
				var reach := ease01(t / 0.1)
				_arm(arm_r, Vector3(-0.3, 0.0, -1.45), reach * w)
				_arm(arm_l, Vector3(-1.2, 0.0, -0.75), reach * w)
				head.rotation.y -= 0.7 * reach * w
				torso.rotation.z += 0.1 * reach * w
				leg_r.rotation.z = -0.12 * reach * w
				hips.position.x -= 0.04 * reach * w
				_hand_mat.emission_energy_multiplier += 4.0 * reach * w
				spin = 3.0
			"E":
				# Polaris Ward: forearms crossed overhead in an X, feet braced
				# wide, the star ducked a little under them.
				var brace := ease01(t / 0.08)
				_arm(arm_l, Vector3(-2.7, 0.0, -0.45), brace * w)
				_arm(arm_r, Vector3(-2.7, 0.0, 0.45), brace * w)
				hips.position.y -= 0.1 * brace * w
				leg_l.rotation.z = 0.12 * brace * w
				leg_r.rotation.z = -0.12 * brace * w
				torso.rotation.x += 0.08 * brace * w
				head.rotation.x += 0.2 * brace * w
				glow += 2.0 * w
			"R":
				# North Star: up on her toes, both hands lift the star off her
				# shoulders, then push it up and out ahead as she steps into
				# it; the star rises from her collar and swells.
				var lift := ease01(t / 0.06)
				var push := ease01((t - 0.06) / 0.1)
				var x := lerpf(lerpf(-1.0, -2.95, lift), -2.25, push)
				_arm(arm_l, Vector3(x, 0.0, lerpf(-0.45, 0.3, push)), w)
				_arm(arm_r, Vector3(x, 0.0, lerpf(0.45, -0.3, push)), w)
				hips.position.y += 0.08 * lift * w
				torso.rotation.x += lerpf(-0.15 * lift, 0.15, push) * w
				leg_l.rotation.x -= 0.35 * push * w
				leg_r.rotation.x += 0.3 * push * w
				_star.position = STAR_REST.lerp(Vector3(0.0, 0.35, 0.35), push * w)
				_star.scale = Vector3.ONE * (1.0 + 0.7 * push * w)
				spin = 6.0
				glow += 5.0 * w
	# Her sigh at rest: the star swells and brightens on the breath.
	var sigh := _flourish()
	_star.scale *= 1.0 + 0.15 * sigh
	glow += 1.5 * sigh
	_star.rotation.z += delta * spin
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
