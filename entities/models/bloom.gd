extends ChampionModel
## Bloom, Enchanter (own palette: linen robe, terracotta work coat, walnut leather,
## pink blossoms): a hooded figure in a respirator carrying a glass
## greenhouse dome on its back, plants glowing inside, with spore puffs
## drifting around. The filters and spores flare on a cast. Bloom walks with
## a short, careful gardener's step, minding the dome. Each spell has its
## own hand-made pose:
##   Q Graft: leans in and reaches out with the right hand as if setting a
##            cutting, and one spore floats off the fingertips toward the
##            ally.
##   W Spore Cloud: bows deep so the dome tips forward and puffs, every spore
##                  bursting up and out, arms swept back for balance.
##   E Bark Weave: crosses the forearms in front of the chest and weaves them
##                 over and under, the spores pulling in close round the
##                 body like bark.
##   R Verdant Ring: drops to one knee and presses both palms to the ground;
##                   the spores sweep out low in a wide ring and the plants
##                   in the dome shoot up.
## Death: the plants wilt in the dome and the spores sink to the ground.

var _dome: Node3D
var _spores: Array[Node3D] = []
var _filter_mat: StandardMaterial3D
var _plant_mat: StandardMaterial3D
var _plants: Array[Node3D] = []
## Loose cloth and gear to swing: the coat's two tails (his left and right),
## the front apron, the tip of the hood and the watering can under the dome.
var _coat_l: Node3D
var _coat_r: Node3D
var _apron: Node3D
var _hood: Node3D
var _can: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	humanoid({"hip": 0.85, "torso_w": 0.44, "torso_h": 0.55, "torso_d": 0.3, "head_r": 0.17, "arm_len": 0.58})
	# A short, careful step that keeps the dome steady.
	stride = 0.42
	foot_lift = 0.05
	arm_swing = 0.34
	lean = 0.08
	# Motion: a careful gardener, light quick breaths behind the respirator,
	# small steps with the head bobbing to keep the dome level; idle, it nods
	# at its plants. Every spell sways the dome off to the side.
	motion_style({
		"breath_rate": 2.4, "breath": 0.9, "sway_rate": 1.3, "sway": 0.7,
		"fidget": "nod", "fidget_every": 6.0, "fidget_len": 1.6, "bounce": 0.1,
		"hip_roll": 0.2, "swagger": 0.5, "nod": 0.3, "crouch": 0.15, "tilt": 0.1,
		"atk_lean": 0.3, "atk_twist": -0.3, "atk_follow": 3.2, "cast_snap": 2.2,
		"cast_accent": "sway", "cast_amp": 0.8,
	})
	# Own palette (ArtDirection.OWN): a linen robe under a terracotta work
	# coat, walnut leather straps and pink blossoms, on a linen-weave surface.
	var coat := paint2()
	var blossom := DarkRelay.glow_mat(ArtDirection.accent(voyager_id), 1.2)
	# Long coat skirt to the knees, with a linen apron down the front.
	part(cyl(0.24, 0.34, 0.6, 8), coat, Vector3(0, -0.15, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.26, 0.62, 0.05), mat_hull, Vector3(0, -0.14, 0.27), Vector3(-9, 0, 0), Vector3.ONE, torso)
	# Coat body: side panels and shoulders over the linen shirt.
	for s in [-1.0, 1.0]:
		part(box(0.13, 0.5, 0.32), coat, Vector3(0.17 * s, 0.44, 0), Vector3.ZERO, Vector3.ONE, torso)
		part(box(0.04, 0.5, 0.33), mat_trim, Vector3(0.1 * s, 0.44, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Leather strap across the chest.
	part(box(0.06, 0.56, 0.33), mat_trim, Vector3(0.02, 0.45, 0), Vector3(0, 0, 32), Vector3.ONE, torso)
	# Hood and respirator with two filter lights.
	part(cyl(0.08, 0.21, 0.32, 8), coat, Vector3(0, 0.1, -0.02), Vector3(-10, 0, 0), Vector3.ONE, head)
	part(box(0.16, 0.12, 0.1), mat_trim, Vector3(0, -0.06, 0.15), Vector3.ZERO, Vector3.ONE, head)
	_filter_mat = DarkRelay.glow_mat(tint, 2.2)
	for s in [-1.0, 1.0]:
		part(cyl(0.045, 0.045, 0.05, 8), _filter_mat, Vector3(0.09 * s, -0.08, 0.2), Vector3(90, 0, 0), Vector3.ONE, head)
	# Seed cartridges on the belt.
	for i in 4:
		part(cyl(0.025, 0.025, 0.1, 6), mat_tint, Vector3(-0.15 + i * 0.1, 0.22, 0.17), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.46, 0.04, 0.31), mat_team, Vector3(0, 0.3, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Greenhouse dome on the back.
	_dome = pivot(Vector3(0, 0.62, -0.32), torso)
	part(cyl(0.3, 0.3, 0.08, 12), mat_trim, Vector3(0, -0.25, 0), Vector3.ZERO, Vector3.ONE, _dome)
	part(sphere(0.3, 14), glass_mat(tint, 0.18), Vector3(0, 0.0, 0), Vector3.ZERO, Vector3(1, 1.15, 1), _dome)
	_plant_mat = DarkRelay.glow_mat(tint, 1.4)
	for i in 4:
		var a := TAU * i / 4.0 + 0.4
		var sprout := pivot(Vector3(cos(a) * 0.12, -0.21, sin(a) * 0.12), _dome)
		part(cyl(0.0, 0.06, 0.26 + i * 0.04, 5), _plant_mat, Vector3(0, 0.13 + i * 0.02, 0), Vector3(0, 0, 0), Vector3.ONE, sprout)
		if i % 2 == 0:
			part(sphere(0.045, 8), blossom, Vector3(0, 0.27 + i * 0.04, 0), Vector3.ZERO, Vector3.ONE, sprout)
		_plants.append(sprout)
	# Drifting spore puffs.
	var spore_mat := glass_mat(tint, 0.7)
	for i in 4:
		var sp := pivot(Vector3.ZERO, self)
		part(sphere(0.06, 8), spore_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, sp)
		_spores.append(sp)
	# Swing pivots, last so no other node's number shifts.
	_coat_l = pivot(Vector3(0.12, 0.2, -0.1), hips)
	_coat_r = pivot(Vector3(-0.12, 0.2, -0.1), hips)
	_apron = pivot(Vector3(0, 0.24, 0.16), hips)
	_hood = pivot(Vector3(0, 0.22, -0.05), head)
	_can = pivot(Vector3(0.1, -0.33, -0.2), _dome)


func _pose(_delta: float) -> void:
	pose_humanoid()
	_filter_mat.emission_energy_multiplier = 1.8 + windup_blend * 2.0 + cast_pulse * 4.0
	_plant_mat.emission_energy_multiplier = 1.2 + cast_pulse * 3.0
	_dome.rotation = Vector3.ZERO
	var f := ease01(flourish())
	var wind := ease01(windup_blend) * (1.0 - ease01(attack_kick * 3.0))
	var hit := ease01(attack_kick / 0.78)
	var follow := sin(PI * attack_kick) * hit
	if time > 0.0:
		# Hold the sleeves clear of the apron, then cup a spore on the idle nod.
		arm_l.rotation.z += 0.14 * move_blend
		arm_r.rotation.z -= 0.14 * move_blend
		_arm(arm_l, Vector3(-1.04, 0.7, 0.42), f)
		head.rotation.y += 0.56 * f
		torso.rotation.y += 0.24 * f
		_arm(arm_l, Vector3(-0.46, 0.52, 1.45), wind)
		_arm(arm_l, Vector3(-1.58 + 0.28 * follow, 0.73 - 0.81 * follow, 0.12), hit)
		_arm(arm_r, Vector3(-1.05, 0.46, 0.22), wind)
		_arm(arm_r, Vector3(0.72, 0.0, -0.68), hit)
		torso.rotation.y += 0.38 * wind - 0.34 * hit
		torso.rotation.x += 0.25 * hit - 0.08 * wind
		torso.rotation.z += 0.07 * gait_wave(1.57) + 0.14 * follow
		_dome.rotation.z = -0.06 * gait_wave(1.0) + 0.12 * wind - 0.17 * follow
	var spread := 0.75 + cast_pulse * 0.4
	var height := 1.1
	var bob := 0.35
	var puff := 1.0 + cast_pulse
	var grow := 1.0
	var t := cast_t()
	var w := cast_env()
	if time > 0.0:
		_trailing_gear(t, w, f, wind, follow)
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Graft: leaning in, the right hand reaching out to set a cutting.
			var reach := ease01(t / 0.17) * w
			var release := ease01((t - 0.16) / 0.43)
			_arm(arm_r, Vector3(-1.68 + 0.18 * release, -0.62 + 0.38 * release, -0.18), reach)
			_arm(arm_l, Vector3(0.44, 0.2, 0.93), reach)
			torso.rotation.x += 0.32 * reach
			torso.rotation.y += 0.32 * reach
			head.rotation.x += 0.12 * reach
			leg_r.rotation.x -= 0.32 * reach
			leg_l.rotation.x += 0.18 * reach
			_dome.rotation.x = 0.12 * reach
		"W":
			# Spore Cloud: a deep bow; the dome tips forward and puffs.
			var bow := ease01(t / 0.175) * (1.0 - 0.22 * ease01((t - 0.19) / 0.33))
			torso.rotation.x += 0.82 * bow * w
			head.rotation.x -= 0.3 * bow * w
			hips.position.y -= 0.05 * bow * w
			hips.position.z -= 0.08 * bow * w
			_arm(arm_l, Vector3(0.58, 0.0, 1.03), bow * w)
			_arm(arm_r, Vector3(0.58, 0.0, -1.03), bow * w)
			leg_l.rotation.x -= 0.15 * bow * w
			leg_r.rotation.x += 0.15 * bow * w
			_dome.rotation.x = 0.35 * bow * w
			var burst := ease01((t - 0.04) / 0.16)
			spread = lerpf(spread, 2.0, burst * w)
			height = lerpf(height, 1.9, burst * w)
			puff += 1.0 * burst * w
		"E":
			# Gather low, then pull the hedge up and apart with open hands.
			if time > 0.0:
				var plant := ease01(t / 0.22) * w
				var rise := ease01((t - 0.18) / 0.36)
				var lift := ease01((t - 0.23) / 0.39)
				var settle := ease01((t - 0.62) / 0.24)
				var crouch := (1.0 - rise) * plant
				hips.position.y -= 0.075 * crouch
				hips.position.z -= 0.075 * crouch
				leg_l.rotation.x -= 0.34 * crouch
				leg_r.rotation.x += 0.31 * crouch
				torso.rotation.x += (0.88 - 1.06 * rise + 0.1 * settle) * plant
				head.rotation.x -= (0.39 - 0.29 * rise) * plant
				var reach := -1.17 - 0.96 * lift + 0.23 * settle
				var width := -0.12 + 0.76 * lift
				_arm(arm_l, Vector3(reach, 0, width), plant)
				_arm(arm_r, Vector3(reach, 0, -width), plant)
				_dome.rotation.x += (-0.21 * crouch + 0.15 * lift * plant)
				spread = lerpf(spread, 0.52 + 0.87 * lift, plant)
				height = lerpf(height, 0.45 + 1.38 * lift, plant)
				bob = lerpf(bob, 0.09, plant)
		"R":
			# Verdant Ring: one knee down, both palms pressed to the ground.
			var kneel := ease01(t / 0.18) * w
			var press := ease01((t - 0.065) / 0.13) * w
			var ring := ease01((t - 0.11) / 0.26) * w
			hips.position.y -= 0.21 * kneel
			hips.position.z -= 0.09 * kneel
			leg_l.rotation.x = lerpf(leg_l.rotation.x, -0.88, kneel)
			leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.91, kneel)
			# Lift the apron before the leading thigh comes through.
			_apron.rotation.x = -0.32 * ease01(t / 0.14) * w
			_coat_l.rotation.x = -0.24 * kneel
			_coat_r.rotation.x = 0.19 * kneel
			torso.rotation.x += 0.78 * kneel + 0.38 * press - 0.045 * ring
			head.rotation.x -= 0.34 * kneel
			var brace := 0.78 - 0.54 * press
			_arm(arm_l, Vector3(-0.76 - 0.42 * press, 0.0, brace), kneel)
			_arm(arm_r, Vector3(-0.76 - 0.42 * press, 0.0, -brace), kneel)
			_dome.rotation.x -= 0.24 * press
			spread = lerpf(spread, 2.6, ring)
			height = lerpf(height, 0.18, press)
			bob = lerpf(bob, 0.04, press)
			grow = 1.0 + 0.8 * ring
	# Nodding at its plants, the spores drift in close round the dome.
	height += 0.12 * f
	spread -= 0.2 * f
	for i in _spores.size():
		var a := time * 0.7 + TAU * i / _spores.size()
		if cast_key == "E" and cast_pulse > 0.0:
			a += TAU * ease01(t)
		_spores[i].position = Vector3(cos(a) * spread, height + sin(time * 1.3 + i * 1.7) * bob, sin(a) * spread)
		_spores[i].scale = Vector3.ONE * puff
	if f > 0.0 and time > 0.0:
		var palm := (hips.transform * torso.transform * arm_l.transform * hand_l.transform).origin
		_spores[2].position = _spores[2].position.lerp(palm + Vector3.UP * 0.13, f)
	if cast_key == "Q" and cast_pulse > 0.0:
		# One spore floats off the fingertips toward the ally.
		var hand := (hips.transform * torso.transform * arm_r.transform * hand_r.transform).origin
		var drift := ease01((t - 0.16) / 0.52)
		_spores[0].position = _spores[0].position.lerp(hand + Vector3(0, 0.35 * sin(PI * drift), 1.6 * drift), ease01(t / 0.13) * w)
	for i in _plants.size():
		_plants[i].rotation = Vector3.ZERO
		if time > 0.0:
			var sway := sin(time * 2.4 + i * 0.63)
			_plants[i].rotation.z = 0.09 * sway + 0.13 * gait_wave(-0.8) + 0.19 * follow
			_plants[i].rotation.x = -0.25 * _dome.rotation.x
		_plants[i].scale = Vector3(1.0, grow + 0.15 * sin(time * 2.0 + i) * (grow - 1.0), 1.0)
	if cast_pulse > 0.0:
		_feet_on_floor()


# The coat follows the thighs. The can and hood trail the heavier dome.
func _trailing_gear(t: float, w: float, f: float, wind: float, follow: float) -> void:
	var beat := sin(gait_phase - 0.67)
	var trail := beat * stride_scale
	var swing := gait_wave(0.82)
	var late := ease01((t - 0.085) / 0.22) * w
	var toss := sin((t - 0.14) * TAU) * late
	var breath := sin(time * 2.4 - 0.54) * idle_weight()
	var hem := 0.075 * move_blend + 0.035 * late
	_coat_l.rotation = Vector3(hem + 0.09 * trail, 0, 0.04 * swing + 0.035 * late)
	_coat_r.rotation = Vector3(hem - 0.09 * trail, 0, 0.04 * swing - 0.035 * late)
	_apron.rotation = Vector3(-0.08 * beat * trail - 0.08 * late, 0, 0.07 * swing)
	_hood.rotation = Vector3(0.1 * breath + 0.16 * trail - 0.29 * toss, 0, 0.2 * f - 0.22 * follow + 0.16 * swing)
	_can.rotation = Vector3(0.08 * breath + 0.33 * trail - 0.48 * toss, 0, -0.29 * swing + 0.41 * follow - 0.19 * wind)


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
	# The plants wilt and the spores sink to the ground.
	# The body as it falls (its tip and sink, without where it stands).
	var body := Transform3D(basis, Vector3(0.0, position.y, 0.0))
	var wilt := ease01(d / 0.7)
	var drop := ease01((d - 0.32) / 0.55)
	var bounce := sin(PI * drop)
	_dome.rotation = Vector3(-0.23 * bounce, 0, 0.16 * drop)
	_can.rotation = Vector3(-0.65 * bounce + 0.46 * drop, 0, -0.28 * drop)
	_hood.rotation = Vector3(0.48 * drop, 0, -0.18 * bounce)
	_apron.rotation = Vector3(-0.36 * wilt, 0, 0)
	_coat_l.rotation = Vector3(-0.34 * wilt, 0, 0.045 * bounce)
	_coat_r.rotation = Vector3(-0.34 * wilt, 0, -0.045 * bounce)
	torso.rotation.y *= 1.0 - wilt
	head.rotation.y *= 1.0 - wilt
	hips.position.y = lerpf(hips.position.y, hip_height * 0.55, drop)
	for i in _plants.size():
		_plants[i].rotation = Vector3(0.9 * wilt, 0, (0.6 if i % 2 == 0 else -0.6) * wilt)
		_plants[i].scale = Vector3(1.0, 1.0 - 0.4 * wilt, 1.0)
	# (Placed in the champion's frame, so the forward slump can't sink them.)
	var inv := body.affine_inverse()
	for i in _spores.size():
		var sp := _spores[i]
		var at := body * sp.position
		var settle := ease01((d - 0.06 * i) / 0.65)
		var angle := TAU * i / _spores.size() + 0.36
		at = at.lerp(Vector3(cos(angle) * 0.86, 0.06, sin(angle) * 0.86), settle)
		sp.position = inv * at
		sp.scale = Vector3.ONE * (1.0 - 0.5 * wilt)


## Gather the drifting spores into a small flower above the raised glove.
func _entrance_pose(w: float) -> void:
	var bow := 1.0 - ease01((entrance_t - 0.13) / 0.36)
	var lift := ease01((entrance_t - 0.17) / 0.41)
	var gather := ease01((entrance_t - 0.21) / 0.43)
	var sway := sin(entrance_t * 4.5)
	var step := 0.29 * w
	leg_l.rotation.z += step
	leg_r.rotation.z -= step
	leg_l.rotation.x -= step
	leg_r.rotation.x += step
	hips.position.y -= hip_height * (1.0 - cos(step) * cos(step)) - 0.19 * sin(step)
	hips.position.x -= 0.09 * w
	torso.rotation += Vector3(0.43 * bow, -0.31 * lift, 0.19 * lift) * w
	head.rotation += Vector3(0.23 * bow - 0.09 * lift, 0.8 * lift, -0.18 * lift) * w
	_arm(arm_l, Vector3(-0.73 - 1.17 * lift - 0.06 * sway, 0.87, 0.18), w)
	_arm(arm_r, Vector3(-0.69 * bow, -0.29, -0.97 * lift), w)
	var palm := (hips.transform * torso.transform * arm_l.transform * hand_l.transform).origin
	for i in _spores.size():
		var a := TAU * i / _spores.size() + entrance_t * 1.8
		var petal := Vector3(0.16 * cos(a), 0.24 + 0.1 * sin(a) + 0.04 * sway, 0.06 * sin(a))
		_spores[i].position = _spores[i].position.lerp(palm + petal, gather * w)
	_can.rotation.z -= 0.27 * sin(PI * lift) * w
