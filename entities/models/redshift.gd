extends ChampionModel
## Redshift, Assassin: a Drifter courier who once outran light. Lean and
## light on her feet, in a close-fitting dark suit striped in her red-shifted
## pink, a swept visor, small shoulder fins like a racing hull and a long
## scarf that streams behind her. A glowing blade of light runs along her
## right forearm. Two faint red afterimages of her trail behind, further back
## the faster she moves. Each spell has its own hand-made pose:
##   Q Slip: a low dashing lunge, the light blade swept flat across and out
##           to her right, the left arm trailing behind.
##   W Blur: frozen mid-sprint, up off the floor, arms pumping, the stripes
##           flaring as the images pull in.
##   E Recall Image: whips round to look back over her left shoulder,
##                   reaching for the image, blade across her chest.
##   R Light Delay: a fencer's lunge, side-on, the blade arm locked straight
##                  at the target, back hand curled high, scarf lifting and
##                  the visor locking on bright.
## She falls forward, still running, when she dies.

var _scarf: Node3D
var _scarf_links: Array = []
var _ghosts: Array[Node3D] = []
var _ghost_mats: Array = []
var _blade_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _stripe_mat: StandardMaterial3D
## The dispatch case at the small of her back and the race tags beside it hang free.
var _case: Node3D
var _tags: Node3D


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "forward"
	var suit := mat_hull
	suit.roughness = 0.4
	suit.metallic = 0.35
	humanoid({"hip": 1.0, "hip_w": 0.11, "leg_w": 0.12, "torso_w": 0.34, "torso_h": 0.5, "torso_d": 0.22, "head_r": 0.0, "arm_w": 0.09, "arm_len": 0.6})
	# Two-tone livery in the own palette's second paint (ArtDirection.OWN).
	livery(["chest", "thighs", "shins"])
	lean = 0.34
	stride = 0.75
	arm_swing = 0.55
	# Never still: quick shallow breaths, an impatient foot tap, a low sprinter's
	# run with the shoulders driving, and spells that snap in and out fast.
	motion_style({
		"breath_rate": 3.2, "breath": 0.8, "sway_rate": 1.7, "sway": 0.6,
		"fidget": "tap", "fidget_every": 5.0, "fidget_len": 1.0,
		"bounce": 0.25, "hip_roll": 0.4, "swagger": 1.6, "nod": -0.3, "crouch": 0.4,
		"atk_lean": 0.7, "atk_twist": 0.9, "atk_follow": 6.5,
		"cast_snap": 3.8, "cast_accent": "lean", "cast_amp": 0.9,
	})
	_stripe_mat = DarkRelay.glow_mat(tint, 1.6)
	# Suit stripes down the torso and legs.
	for s in [-1.0, 1.0]:
		part(box(0.03, 0.46, 0.02), _stripe_mat, Vector3(0.1 * s, 0.28, 0.115), Vector3(0, 0, 6 * s), Vector3.ONE, torso)
	part(box(0.35, 0.04, 0.23), mat_team, Vector3(0, 0.02, 0), Vector3.ZERO, Vector3.ONE, torso)
	for leg in [leg_l, leg_r]:
		part(box(0.025, 0.7, 0.02), _stripe_mat, Vector3(0.065, -0.45, 0.0), Vector3.ZERO, Vector3.ONE, leg)
		part(box(0.12, 0.06, 0.24), mat_trim, Vector3(0, -0.95, 0.05), Vector3(-8, 0, 0), Vector3.ONE, leg)
	# Shoulder fins like a racing hull.
	for s in [-1.0, 1.0]:
		part(prism(0.05, 0.22, 0.16), suit, Vector3(0.2 * s, 0.6, -0.04), Vector3(-30, 0, -60 * s), Vector3.ONE, torso)
	# Swept helmet and visor.
	head = pivot(Vector3(0, 0.76, 0.02), torso)
	part(sphere(0.15, 12), suit, Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1.0, 1.15), head)
	part(prism(0.06, 0.2, 0.1), suit, Vector3(0, 0.08, -0.14), Vector3(-70, 0, 0), Vector3.ONE, head)
	_visor_mat = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.35), 2.6)
	part(box(0.24, 0.035, 0.06), _visor_mat, Vector3(0, 0.02, 0.13), Vector3(0, 0, 0), Vector3.ONE, head)
	# The scarf: a collar and five links that stream behind.
	_scarf = pivot(Vector3(0, 0.7, -0.1), torso)
	part(cyl(0.13, 0.15, 0.08, 10), mat_tint, Vector3(0, 0, 0.1), Vector3.ZERO, Vector3.ONE, _scarf)
	var parent: Node3D = _scarf
	for i in 5:
		var link := pivot(Vector3(0.0, 0.0, -0.08 if i == 0 else -0.17), parent)
		part(box(0.12 - i * 0.015, 0.02, 0.18), mat_tint, Vector3(0.0, 0.0, -0.09), Vector3.ZERO, Vector3.ONE, link)
		_scarf_links.append(link)
		parent = link
	# The blade of light along the right forearm.
	_blade_mat = DarkRelay.glow_mat(tint, 2.2)
	part(box(0.11, 0.024, 0.56), _blade_mat, Vector3(0, -0.05, 0.36), Vector3.ZERO, Vector3.ONE, hand_r)
	part(prism(0.11, 0.22, 0.024), _blade_mat, Vector3(0, -0.05, 0.75), Vector3(90, 0, 0), Vector3.ONE, hand_r)
	part(cyl(0.035, 0.035, 0.12, 8), mat_trim, Vector3(0, -0.05, 0.05), Vector3(90, 0, 0), Vector3.ONE, hand_r)
	part(box(0.22, 0.05, 0.05), mat_trim, Vector3(0, -0.05, 0.08), Vector3(0, 0, 0), Vector3.ONE, hand_r)
	part(sphere(0.06, 8), mat_trim, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_r)
	part(sphere(0.06, 8), mat_trim, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, hand_l)
	# Two fading afterimages that trail behind.
	for i in 2:
		var g := pivot(Vector3.ZERO)
		var m := glass_mat(Color(1.0, 0.2 + i * 0.1, 0.3), 0.2 - i * 0.08, 1.0)
		_ghost_mats.append(m)
		part(box(0.32, 0.5, 0.2), m, Vector3(0, 1.4, 0), Vector3(18, 0, 0), Vector3.ONE, g)
		part(sphere(0.14, 8), m, Vector3(0, 1.82, 0.12), Vector3.ZERO, Vector3.ONE, g)
		part(box(0.28, 0.9, 0.16), m, Vector3(0, 0.5, 0), Vector3(-6, 0, 0), Vector3.ONE, g)
		_ghosts.append(g)
	_case = pivot(Vector3(0.055, 0.10, -0.135), torso)
	_tags = pivot(Vector3(-0.125, 0.09, -0.10), torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var env := cast_env()
	# Basic attack: a fast forearm jab with the light blade.
	arm_r.rotation.x -= windup_blend * 1.5 + attack_kick * 0.7
	var blade := 2.2 + windup_blend * 2.5 + attack_kick * 3.0
	var trail := 0.12 + move_blend * 0.55
	var visor := 2.6
	if cast_pulse > 0.0:
		match cast_key:
			"Q":
				# Slip: her images stretch out behind the dash.
				trail += 0.9 * env
				blade += 4.0 * env
			"W":
				# Blur: the stripes flare and the images pull in tight.
				trail = lerpf(trail, 0.25, env)
				_stripe_mat.emission_energy_multiplier = 1.6 + 4.0 * env
			"E":
				# Recall Image: she flickers almost out as the images flash.
				visor = lerpf(visor, 0.5, env)
				trail += 0.4 * env
			"R":
				# Light Delay: the visor locks on bright.
				visor += 5.0 * env
				blade += 2.0 * env
	if cast_key != "W" or cast_pulse <= 0.0:
		_stripe_mat.emission_energy_multiplier = 1.6 + move_blend * 0.8
	for i in _ghosts.size():
		var d := trail * (i + 1)
		_ghosts[i].position = Vector3(0, 0, -d)
		_ghosts[i].visible = d > 0.2
	# The scarf hangs down her back at rest and streams out behind as she runs
	# (a negative tilt droops the links, which reach back along -Z).
	_scarf.rotation.x = -0.9 + move_blend * 0.75 + sin(time * 5.0) * 0.05
	for i in _scarf_links.size():
		_scarf_links[i].rotation.x = -0.12 * (1.0 - move_blend) + sin(time * 7.0 + i * 0.8) * (0.04 + move_blend * 0.1)
	_blade_mat.emission_energy_multiplier = blade
	_visor_mat.emission_energy_multiplier = visor
	if cast_pulse > 0.0:
		_cast_pose()
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


## The ability poses, over the walk, idle and scarf. The front is +Z and
## arm_l is on +X; a positive arm rotation.y swings a raised arm toward +X.
func _cast_pose() -> void:
	var t := cast_t()
	var w := cast_env()
	match cast_key:
		"Q":
			# Slip: a low dashing lunge, the light blade swept flat across
			# her chest and out to the right; the left arm trails behind.
			var go := ease01(t / 0.1)
			hips.position.y -= 0.2 * go * w
			torso.rotation.x += 0.55 * go * w
			head.rotation.x -= 0.4 * go * w
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.9, go * w)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.7, go * w)
			_arm(arm_r, Vector3(-1.45, lerpf(0.9, -0.9, go), 0.0), w)
			_arm(arm_l, Vector3(0.9, 0.0, 0.3), go * w)
			_scarf.rotation.x += 0.5 * go * w
		"W":
			# Blur: frozen mid-sprint, up off the floor, legs split, left arm
			# pumped high in front and right arm driven back, chest up.
			var pop := ease01(t / 0.08)
			var bounce := absf(sin(time * 18.0)) * 0.04
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.75, pop * w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.55, pop * w)
			_arm(arm_l, Vector3(-1.9, 0.0, 0.15), pop * w)
			_arm(arm_r, Vector3(0.9, 0.0, -0.15), pop * w)
			torso.rotation.x += 0.2 * pop * w
			torso.rotation.y += 0.2 * pop * w
			head.rotation.x -= 0.2 * pop * w
			hips.position.y += (0.07 * pop + bounce) * w
		"E":
			# Recall Image: whips round to look back over her left shoulder,
			# the left hand reaching back for the image, blade across her chest.
			var turn := ease01(t / 0.1)
			hips.rotation.y += 0.35 * turn * w
			torso.rotation.y += 1.0 * turn * w
			head.rotation.y += 0.9 * turn * w
			_arm(arm_l, Vector3(-1.4, 1.2, 0.0), turn * w)
			_arm(arm_r, Vector3(-1.2, 0.0, 0.9), turn * w)
			leg_l.rotation.x += 0.25 * turn * w
			leg_r.rotation.x -= 0.2 * turn * w
		"R":
			# Light Delay: a fencer's lunge, side-on with the right foot
			# leading, the blade arm locked straight at the target (its yaw
			# undoes the body's turn), the back hand curled high over her head.
			var lunge := ease01(t / 0.12)
			hips.rotation.y -= 0.5 * lunge * w
			torso.rotation.y -= 0.7 * lunge * w
			hips.position.y -= 0.18 * lunge * w
			leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.85, lunge * w)
			leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.6, lunge * w)
			_arm(arm_r, Vector3(-1.57, 1.15, 0.0), lunge * w)
			_arm(arm_l, Vector3(-2.6, 0.0, 0.9), lunge * w)
			head.rotation.y += 1.0 * lunge * w
			_scarf.rotation.x += 0.9 * lunge * w


## Her afterimages catch up and fade into her as she falls.
func _death_extra(d: float) -> void:
	for i in _ghosts.size():
		_ghosts[i].position = Vector3(0, 0, -0.3 * (i + 1) * (1.0 - ease01(d)))
		_ghosts[i].visible = d < 0.8
