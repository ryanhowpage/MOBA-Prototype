extends ChampionModel
## Mirage, Enchanter: a desert relay keeper. A hooded sand-dark robe over
## light legs, a lilac glass veil, a sash that streams behind her, a lantern
## of heat-light in her left hand, and two faint shimmer copies of her that
## drift at her sides. Each spell has its own hand-made pose:
##   Q Heat Haze: swings the lantern in a rising arc across her body, low
##                right to high left, her free hand at her veil; it flares.
##   W Double: sways off to one side as a copy peels away from where she
##             stood, the lantern held out after it.
##   E Heat Fade: ducks into a forward sprint start, one hand pulling the
##                hood down, lantern tucked in; she thins and the copies
##                fold into her.
##   R Oasis: feet wide, head bowed, both arms spread low, palms smoothing
##            the heat out like water; the copies rise and circle.
## Death: the lantern slips from her hand and gutters on the floor, and the
## copies drift apart and fade.

## Leg width passed to humanoid(); _leg_reach() sizes the foot block from it.
const FOOT_LEG_W := 0.1

var _decoys: Array[Node3D] = []
var _decoy_mats: Array[StandardMaterial3D] = []
var _lantern_mat: StandardMaterial3D
var _veil_mat: StandardMaterial3D
var _sash: Node3D
var _robe: Node3D
var _lantern: Node3D

const LANTERN_REST := Vector3(0, 0, 0.04)


func _build() -> void:
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "crumple"
	humanoid({"hip": 1.0, "hip_w": 0.09, "leg_w": 0.1, "torso_w": 0.38, "torso_h": 0.52, "torso_d": 0.24, "head_r": 0.0, "arm_w": 0.1})
	stride = 0.42
	# She drifts rather than walks: a slow, loose sway of the hips under the robe,
	# the lantern hand leading, and every spell leans gently in after it.
	motion_style({
		"breath_rate": 1.9, "breath": 1.3, "sway_rate": 0.9, "sway": 1.6,
		"fidget": "sway", "fidget_every": 7.5, "fidget_len": 2.4,
		"bounce": 0.15, "hip_roll": 0.7, "swagger": 0.8, "nod": -0.2, "tilt": 0.2,
		"atk_lean": 0.25, "atk_twist": -0.3, "atk_recoil": 0.1, "atk_follow": 3.2,
		"cast_snap": 2.2, "cast_accent": "lean", "cast_amp": 1.1,
	})
	var sand := DarkRelay.hull_mat(Color(0.42, 0.32, 0.26))
	DarkRelay.add_rim(sand, team_color, 0.04, 2.0)
	var gold := DarkRelay.glow_mat(Color(1.0, 0.82, 0.5), 1.2)
	# Robe skirt hanging from the hips (the legs show below it as she walks).
	_robe = pivot(Vector3.ZERO, hips)
	robe = _robe
	part(cyl(0.2, 0.36, 0.62, 12), sand, Vector3(0, -0.28, 0), Vector3.ZERO, Vector3.ONE, _robe)
	part(cyl(0.365, 0.365, 0.035, 12), mat_team, Vector3(0, -0.58, 0), Vector3.ZERO, Vector3.ONE, _robe)
	# Over-robe on the chest with a gold clasp.
	part(box(0.4, 0.46, 0.26), sand, Vector3(0, 0.46, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(sphere(0.045, 8), gold, Vector3(0, 0.6, 0.14), Vector3.ZERO, Vector3.ONE, torso)
	# The sash streaming behind.
	_sash = pivot(Vector3(0, 0.3, -0.13), torso)
	part(box(0.1, 0.55, 0.02), mat_tint, Vector3(0, -0.27, 0), Vector3.ZERO, Vector3.ONE, _sash)
	# Hood and glass veil.
	part(sphere(0.15, 12), sand, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.05, 1.1), head)
	part(cyl(0.04, 0.2, 0.32, 10), sand, Vector3(0, 0.1, -0.05), Vector3(-14, 0, 0), Vector3.ONE, head)
	_veil_mat = glass_mat(tint, 0.6, 1.6)
	part(box(0.2, 0.18, 0.02), _veil_mat, Vector3(0, -0.02, 0.15), Vector3.ZERO, Vector3.ONE, head)
	# Wide sleeves.
	for arm in [arm_l, arm_r]:
		part(cyl(0.07, 0.14, 0.34, 8), sand, Vector3(0, -0.45, 0), Vector3.ZERO, Vector3.ONE, arm)
	# Lantern of heat-light in the left hand.
	_lantern_mat = DarkRelay.glow_mat(Color(1.0, 0.86, 0.6).lerp(tint, 0.3), 2.4)
	_lantern = pivot(LANTERN_REST, hand_l)
	part(cyl(0.02, 0.02, 0.12, 6), gold, Vector3(0, -0.08, 0), Vector3.ZERO, Vector3.ONE, _lantern)
	part(sphere(0.08, 10), _lantern_mat, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, _lantern)
	part(torus(0.07, 0.095, 10), gold, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, _lantern)
	# Two shimmer copies of her drifting at her sides.
	for i in 2:
		var g := pivot(Vector3.ZERO)
		var m := glass_mat(tint, 0.22, 1.0)
		part(cyl(0.18, 0.34, 0.85, 10), m, Vector3(0, 0.5, 0), Vector3.ZERO, Vector3.ONE, g)
		part(box(0.34, 0.46, 0.2), m, Vector3(0, 1.28, 0), Vector3.ZERO, Vector3.ONE, g)
		part(sphere(0.14, 10), m, Vector3(0, 1.66, 0), Vector3.ZERO, Vector3.ONE, g)
		_decoys.append(g)
		_decoy_mats.append(m)


func _pose(_delta: float) -> void:
	pose_humanoid()
	# Lantern carried low in front, the right hand open at her side.
	arm_l.rotation = Vector3(-0.9 - windup_blend * 0.4, 0, 0.25)
	arm_r.rotation.x -= windup_blend * 1.0 - attack_kick * 0.4
	_sash.rotation.x = 0.2 + move_blend * 0.6 + sin(time * 2.4) * 0.08
	_robe.rotation.x = -move_blend * 0.08
	_lantern.position = LANTERN_REST
	_lantern.rotation = Vector3.ZERO
	# Idle flourish: the lantern swings on its handle as she sways.
	_lantern.rotation.z = 0.35 * sin(TAU * _ft()) * _fw()
	var spread := 0.75
	var lift := 0.0
	var ghost_a := 0.22
	var self_fade := 0.0
	var peel := 0.0
	var circle := false
	var flare := windup_blend * 1.5 + attack_kick * 2.0
	var veil := cast_pulse
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Heat Haze: the lantern swung in a rising arc across her
				# body, from low by her right hip up high to her left, the
				# body turning with it; the right hand drawn up to her veil.
				var arc := ease01(t / 0.14)
				var k := ease01(t / 0.05) * w
				_arm(arm_l, Vector3(lerpf(-0.45, -2.3, arc), 0.0, lerpf(-0.55, 0.6, arc)), k)
				_arm(arm_r, Vector3(-2.15, 0.0, 0.55), k)
				torso.rotation.y += lerpf(-0.3, 0.4, arc) * k
				hips.rotation.y += lerpf(-0.1, 0.2, arc) * k
				head.rotation.x -= 0.3 * arc * k
				hips.position.y += 0.05 * arc * k
				flare = 5.0 * w
			"W":
				# Double: she sways off to the right as a copy peels away to
				# the left from where she stood, the lantern held out after it.
				var sway := ease01(t / 0.08)
				hips.position.x -= 0.18 * sway * w
				torso.rotation.z -= 0.22 * sway * w
				leg_r.rotation.z = -0.22 * sway * w
				leg_l.rotation.z = -0.12 * sway * w
				_arm(arm_l, Vector3(-1.1, 0.0, 1.25), sway * w)
				_arm(arm_r, Vector3(-0.2, 0.0, -0.6), sway * w)
				head.rotation.y += 0.5 * sway * w
				peel = ease01(t / 0.2)
				ghost_a = 0.22 + 0.3 * w
			"E":
				# Heat Fade: a forward sprint start, the right hand pulling the
				# hood down over her face, the lantern tucked to her chest; she
				# thins out and the copies fold into her.
				var duck := ease01(t / 0.07)
				torso.rotation.x += 0.45 * duck * w
				head.rotation.x += 0.3 * duck * w
				_arm(arm_r, Vector3(-2.65, 0.0, 0.55), duck * w)
				_arm(arm_l, Vector3(-1.35, 0.0, -0.75), duck * w)
				leg_l.rotation.x -= 0.4 * duck * w
				leg_r.rotation.x += 0.35 * duck * w
				self_fade = w
				spread = lerpf(0.75, 0.1, duck * w)
				ghost_a = 0.35 * w + 0.22 * (1.0 - w)
				veil = 3.0 * w
			"R":
				# Oasis: feet set wide, head bowed, both arms spread low and
				# palms down, smoothing the heat out over the sand like water
				# while the copies rise and circle her.
				var spread_out := ease01(t / 0.12)
				var smooth := sin(clampf(t / 0.6, 0.0, 1.0) * PI) * 0.15
				leg_l.rotation.z = 0.22 * spread_out * w
				leg_r.rotation.z = -0.22 * spread_out * w
				hips.position.y -= 0.1 * spread_out * w
				torso.rotation.x += 0.1 * spread_out * w
				head.rotation.x += 0.4 * spread_out * w
				_arm(arm_l, Vector3(-0.45 - smooth, 0.0, 0.95), spread_out * w)
				_arm(arm_r, Vector3(-0.45 - smooth, 0.0, -0.95), spread_out * w)
				_lantern.rotation.x = 0.3 * spread_out * w
				flare = 6.0 * w
				lift = 0.45 * w
				circle = true
		_plant_feet()
	_lantern_mat.emission_energy_multiplier = 2.4 + flare
	_veil_mat.emission_energy_multiplier = 1.6 + veil
	for i in _decoys.size():
		var s := 1.0 if i == 0 else -1.0
		var g := _decoys[i]
		if circle:
			var ang := time * 3.0 + i * PI
			g.position = Vector3(sin(ang) * 1.0, lift + sin(time * 4.0 + i) * 0.05, cos(ang) * 1.0)
		else:
			var sp := spread + sin(time * 1.1 + i) * 0.1
			g.position = Vector3(sp * s, sin(time * 1.8 + 1.0 + i) * 0.04 + lift, -0.2)
			if i == 0 and peel > 0.0:
				# The copy starts where she stood and slides off to the left.
				g.position = Vector3(lerpf(0.0, 1.35, peel), g.position.y, lerpf(0.0, -0.1, peel))
		g.rotation.y = sin(time * 0.7 + i) * 0.2
		g.scale = Vector3.ONE * (0.85 + sin(time * 7.0 + i * 3.0) * 0.015)
		_decoy_mats[i].albedo_color.a = ghost_a * (0.85 + 0.15 * sin(time * 5.0 + i))
	# Fade: her own body goes see-through for the cast.
	scale = Vector3.ONE * (1.0 - 0.06 * self_fade)


## Death: the lantern slips from her hand and gutters on the floor in front
## of her, and the two copies drift apart, sink and fade out.
func _death_extra(d: float) -> void:
	var drop := ease01((d - 0.1) / 0.35)
	if is_inside_tree() and drop > 0.0:
		var from := hand_l.global_transform * LANTERN_REST
		var floor_at := global_transform * Vector3(0.25, 0.28, 0.45)
		floor_at.y = global_position.y + 0.28
		var p := from.lerp(floor_at, drop)
		p.y = lerpf(from.y, floor_at.y, drop * drop)
		_lantern.global_position = p
		_lantern.rotation = Vector3(0.0, 0.0, 1.3 * drop)
	var fade := ease01(d / 0.7)
	for i in _decoys.size():
		var s := 1.0 if i == 0 else -1.0
		_decoys[i].position = Vector3((0.75 + 0.9 * fade) * s, 0.35 * fade, -0.2 - 0.3 * fade)
		_decoy_mats[i].albedo_color.a = 0.22 * (1.0 - fade)


## Keeps both feet on or above the floor: the legs have no knees, so a
## crouch has to come from spreading them; this lifts the hips back up by
## however far the lowest straight leg would reach below the ground.
func _plant_feet() -> void:
	hips.position.y = maxf(hips.position.y, maxf(_leg_reach(leg_l), _leg_reach(leg_r)))


## The hip height that keeps this leg's whole foot block on or above the
## floor: every corner of it (toe, heel and both sides, from the humanoid()
## foot size), not just the ankle, so a leg swung forward or out never
## sinks its toe into the floor.
func _leg_reach(leg: Node3D) -> float:
	var b := leg.basis
	var lowest := 0.0
	for i in 4:
		var c := Vector3((0.525 if i & 1 else -0.525) * FOOT_LEG_W, -hip_height, (1.25 if i & 2 else -0.55) * FOOT_LEG_W)
		lowest = minf(lowest, (b * c).y)
	return -lowest - leg.position.y


## Idle flourish weight (0 with no motion style, and while moving, winding
## up, attacking or casting, like the layer's own flourish) and how far
## through it the model is; for the bespoke touch in _pose().
func _fw() -> float:
	if motion == null:
		return 0.0
	var cast_w := cast_env() if cast_pulse > 0.0 else 0.0
	return motion.fidget_env(time) * idle_weight() * (1.0 - windup_blend) * (1.0 - cast_w) * (1.0 - attack_kick)


func _ft() -> float:
	return motion.fidget_t(time) if motion != null else 0.0
