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
## Pivots for the sculpted cloth (tools/voyager_meshes): nothing moves them yet.
var _tails: Node3D
var _canteen: Node3D
var _hood_tip: Node3D

const LANTERN_REST := Vector3(0, 0, 0.04)


func _build() -> void:
	acts_entrance = true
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
	# Swinging pieces of the sculpted mesh, last so no older node is renumbered:
	# the sash tails on her left hip, the canteen on her right, the hood's tip.
	_tails = pivot(Vector3(0.155, 0.09, 0.12), hips)
	_canteen = pivot(Vector3(-0.215, 0.06, 0.03), hips)
	_hood_tip = pivot(Vector3(0, 0.25, -0.145), head)


## Lift the lantern like a guiding star. The two echoes part to open a path.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var lift := smoothstep(0.12, 0.48, t)
	var parting := smoothstep(0.24, 0.61, t)
	var sway := 0.06 * sin((t - 0.5) * 5.0)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.23, 0, 0.25), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.34, 0, -0.22), w)
	hips.position.y = lerpf(hips.position.y, maxf(_leg_reach(leg_l), _leg_reach(leg_r)), w)
	torso.rotation += Vector3(0.15 - 0.23 * lift, 0.32 * lift, 0.15 * lift) * w
	head.rotation += Vector3(-0.32, 0.14, -0.19) * lift * w
	_arm(arm_l, Vector3(-0.61 - 1.97 * lift + sway, 0, 0.85), w)
	_arm(arm_r, Vector3(-1.06 + 1.28 * parting, 0.47, 0.28 - 1.31 * parting), w)
	var rest := _lantern.transform
	_hang(0.65 * (parting - lift) + sway, 0.0)
	_lantern.transform = rest.interpolate_with(_lantern.transform, w)
	_sash.rotation.z -= 0.46 * parting * w
	for i in _decoys.size():
		var side := 1.0 if i == 0 else -1.0
		var echo := _decoys[i]
		echo.position.x = lerpf(echo.position.x, side * (0.52 + 0.25 * parting), w)
		echo.position.y += (0.09 + side * sway) * parting * w


func _pose(_delta: float) -> void:
	pose_humanoid()
	# Lantern carried low in front, the right hand open at her side.
	arm_l.rotation = Vector3(-0.9 - windup_blend * 0.4, 0, 0.25)
	arm_r.rotation.x -= windup_blend * 1.0 - attack_kick * 0.4
	var fl := 0.0 if dying else flourish()
	var free := 1.0 - ease01(death_t / 0.5) if dying else 1.0
	_sash.rotation.x = 0.2 + move_blend * 0.6 + sin(time * 2.4) * 0.08 * free
	_robe.rotation.x = -move_blend * 0.08
	_lantern.position = LANTERN_REST
	_lantern.rotation = Vector3.ZERO
	_lantern.rotation.z = 0.35 * sin(TAU * flourish_t()) * fl
	var t := cast_t()
	var w := cast_env()
	var spread := 0.75
	var lift := 0.0
	var ghost_a := 0.22
	var self_fade := 0.0
	var peel := 0.0
	var circle := 0.0
	var flare := windup_blend * 1.5 + attack_kick * 2.0
	var veil := cast_pulse
	var swing := 0.0
	var pitch := 0.0
	if time > 0.0:
		spread = 1.08
		var step_lag := sin(gait_phase - 0.7) * stride_scale
		var sway := sin(TAU * flourish_t()) * fl
		var hit := ease01(attack_kick / 0.88)
		var draw := ease01(windup_blend) * (1.0 - hit)
		var follow := sin(PI * attack_kick)
		# Sweep the lantern across her sight line, then cast the flash
		# out of the open right palm. The lamp lags the hand.
		arm_l.rotation.x += 0.12 * step_lag - 0.36 * fl
		arm_l.rotation.z += 0.38 * fl + 0.07 * step_lag
		head.rotation.y += 0.42 * sway
		head.rotation.x += 0.18 * fl
		_arm(arm_l, Vector3(-1.6, 0.0, -0.32), draw)
		_arm(arm_l, Vector3(-0.82, 0.0, 0.86), hit)
		_arm(arm_r, Vector3(-1.16, 0.0, -0.9), draw)
		_arm(arm_r, Vector3(-1.68 + 0.32 * follow, 0.0, 0.17), hit)
		torso.rotation.y += 0.38 * hit - 0.32 * draw
		torso.rotation.x += 0.16 * hit
		swing = 0.24 * sway + 0.18 * draw - 0.36 * hit + 0.2 * follow
		pitch = 0.15 * step_lag + 0.055 * sin(time * 2.1)
		_cloth(t, w, step_lag, follow, sway)
	if cast_pulse > 0.0:
		var lead := ease01(t / 0.18) * w
		var trail := sin(PI * ease01((t - 0.15) / 0.6))
		match cast_key:
			"Q":
				# Low across the belt, then high to her left. The cage
				# trails the arc and swings past as the wrist stops.
				var arc := ease01((t - 0.055) / 0.145)
				var k := ease01(t / 0.065) * w
				_arm(arm_l, Vector3(-0.62 - 1.68 * arc + 0.2 * trail, 0.0, -0.62 + 1.42 * arc), k)
				_arm(arm_r, Vector3(-2.28, 0.0, 0.24), lead)
				torso.rotation.y += (-0.44 + 0.94 * arc - 0.16 * trail) * k
				head.rotation.x -= 0.3 * arc * k
				hips.position.y += 0.05 * arc * k
				swing += (0.28 - 0.78 * arc + 0.83 * trail) * k
				flare = 5.0 * lead
			"W":
				# Double: step away from her image and follow it with the lamp.
				var shift := ease01(t / 0.15) * w
				var reach := ease01((t - 0.05) / 0.19) * w
				hips.position.x -= 0.21 * shift
				torso.rotation.z += 0.22 * shift - 0.12 * reach
				leg_r.rotation.z = -0.24 * shift
				leg_l.rotation.z = -0.14 * shift
				_arm(arm_l, Vector3(-1.15 + 0.38 * trail, 0.0, 1.12 + 0.28 * trail), reach)
				_arm(arm_r, Vector3(-0.2, 0.0, -0.7), shift)
				head.rotation.y += 0.62 * lead
				peel = ease01(t / 0.09) * w
				swing += (-0.28 + 0.53 * trail) * reach
				ghost_a += 0.28 * lead
			"E":
				# Heat Fade: pull the hood down first, tuck the light
				# close and drive forward as the images fold away.
				var duck := ease01((t - 0.035) / 0.165) * w
				torso.rotation.x += (0.48 + 0.13 * trail) * duck
				head.rotation.x += 0.32 * lead
				_arm(arm_r, Vector3(-2.65 + 0.36 * trail, 0.0, 0.55), lead)
				_arm(arm_l, Vector3(-1.43, 0.0, -0.32), duck)
				leg_l.rotation.x -= 0.44 * duck
				leg_r.rotation.x += 0.38 * duck
				self_fade = duck
				spread = lerpf(spread, 0.12, duck)
				ghost_a *= 1.0 - 0.94 * duck
				veil = 3.0 * duck
				pitch += 0.29 * duck
			"R":
				# Oasis: draw both hands together, then smooth the air
				# outward as the two figures rise and circle her.
				var wave := ease01((t - 0.04) / 0.16)
				var reach := ease01(t / 0.07) * w
				leg_l.rotation.z = 0.26 * lead
				leg_r.rotation.z = -0.26 * lead
				hips.position.y -= 0.08 * lead
				torso.rotation.x += 0.13 * lead
				head.rotation.x += 0.45 * lead
				var palms := Vector3(-1.35 + 0.86 * wave, 0.0, -0.18 + 1.51 * wave - 0.27 * trail)
				_arm(arm_l, palms, reach)
				_arm(arm_r, Vector3(palms.x, 0.0, -palms.z), reach)
				swing += 0.28 * trail * w
				flare = 6.0 * lead
				lift = (0.28 + 0.15 * trail) * lead
				spread += 0.18 * lead
				circle = TAU * ease01(t)
		_plant_feet()
	if time > 0.0 and not dying:
		_hang(swing, pitch)
	_lantern_mat.emission_energy_multiplier = 2.4 + flare
	_veil_mat.emission_energy_multiplier = 1.6 + veil
	for i in _decoys.size():
		var s := 1.0 if i == 0 else -1.0
		var g := _decoys[i]
		var sp := spread + sin(time * 1.1 + i) * 0.1
		g.position = Vector3(sp * s, sin(time * 1.8 + 1.0 + i) * 0.04 + lift, -0.2)
		g.rotation.y = sin(time * 0.7 + i) * 0.2
		g.scale = Vector3.ONE * (0.85 + sin(time * 7.0 + i * 3.0) * 0.015)
		_decoy_mats[i].albedo_color.a = ghost_a * (0.85 + 0.15 * sin(time * 5.0 + i))
		if time > 0.0:
			g.position.z -= 0.32 * move_blend + 0.1 * sin(time * 1.3 + i)
			if circle > 0.0:
				g.position = g.position.rotated(Vector3.UP, circle)
				g.rotation.y += circle
				# A passing shimmer should not hide the lantern or veil.
				_decoy_mats[i].albedo_color.a *= 1.0 - 0.58 * smoothstep(0.42, 1.1, g.position.z)
			elif i == 0 and peel > 0.0:
				var away := ease01((t - 0.09) / 0.32)
				g.position = g.position.lerp(Vector3(1.34 * away, 0.13 * sin(PI * away), -0.16 * away), peel)
			elif i == 1:
				g.position.x -= 0.20 * peel
	scale = Vector3.ONE * (1.0 - 0.06 * self_fade)


func _cloth(t: float, w: float, lag: float, follow: float, sway: float) -> void:
	var late := sin(gait_phase - 1.17) * stride_scale
	var turn := sin(PI * ease01((t - 0.11) / 0.66)) * w
	var drift := 0.25 * turn + 0.18 * follow
	_sash.rotation.x += drift + 0.12 * late
	_sash.rotation.z = 0.25 * lag - 0.32 * sway + drift
	_robe.rotation.z = 0.07 * lag - 0.08 * turn
	_tails.rotation = Vector3(-0.32 * lag * lag - drift, -0.3 * turn, 0.19 * late + 0.18 * sway)
	_canteen.rotation = Vector3(0.36 * late - drift, 0.0, -0.13 * lag * lag - drift)
	_hood_tip.rotation = Vector3(0.11 * lag + drift, -0.22 * sway, 0.15 * late - drift)


## The sculpted forearm applies its elbow bend after the model is posed.
## Use that same wrist here so the handle stays at the palm, even on release.
func _wrist() -> Transform3D:
	var arm := hips.transform * torso.transform * arm_l.transform
	if sculpted != null:
		var lamp := sculpted.drivers.find(_lantern)
		if lamp >= 0 and sculpted.limb_of[lamp] >= 0:
			arm *= sculpted._bend_local(sculpted.limb_of[lamp], sculpted._elbow(arm_l))
	return arm * hand_l.transform


## The sculpted cage hangs 50 degrees forward in the lantern's local frame.
## Rotate around the brass handle, not the offset origin of the mesh.
func _hang(swing: float, pitch: float, drop := 0.0) -> void:
	var wrist := _wrist()
	var grip := Vector3(0.0, -0.03, -0.04)
	var at := wrist * (LANTERN_REST + grip)
	if drop > 0.0:
		# Drop tip first, roll onto the rim and rock back once. Support
		# the lowest of the finial, base and eaves as the cage tips.
		var fall := minf(1.0, drop / 0.29)
		var roll := ease01((drop - 0.24) / 0.17)
		var bounce := sin(PI * ease01((drop - 0.41) / 0.16))
		swing = 0.28 * fall + (PI * 0.5 - 0.28) * roll - 0.13 * bounce
		var base := 0.342 * cos(swing) + 0.078 * sin(swing)
		var roof := 0.2 * cos(swing) + 0.094 * sin(swing)
		var floor_y := maxf(0.392 * cos(swing), maxf(base, roof)) - position.y
		at.x = lerpf(at.x, 0.93, ease01(fall)) - 0.24 * roll
		at.z = lerpf(at.z, 0.78, ease01(fall))
		at.y = lerpf(at.y, floor_y, fall * fall)
	var cage := Basis(Vector3.BACK, swing) * Basis(Vector3.RIGHT, pitch - deg_to_rad(50.0))
	_lantern.transform = wrist.affine_inverse() * Transform3D(cage, at - cage * grip)


## The lantern slips out of her hand and the two shimmers dissolve.
func _death_extra(d: float) -> void:
	_hang(0.0, 0.0, maxf(0.0, d - 0.08))
	var fade := ease01(d / 0.72)
	for i in _decoys.size():
		var s := 1.0 if i == 0 else -1.0
		var away := Vector3(1.85 * s, -0.12, -0.64)
		_decoys[i].position = _decoys[i].position.lerp(away, fade) + Vector3.UP * 0.3 * sin(PI * fade)
		_decoy_mats[i].albedo_color.a *= 1.0 - fade
	_hood_tip.rotation.x = 0.42 * sin(PI * ease01((d - 0.14) / 0.63))
	_tails.rotation.x = -0.78 * ease01(d / 0.42)
	_canteen.rotation.z = -0.43 * ease01(d / 0.45)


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

