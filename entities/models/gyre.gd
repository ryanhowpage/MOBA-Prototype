extends ChampionModel
## Gyre, Warden: a Kestrel weather pilot who came out of a gas giant's storm
## as its eye. Her head is a banded storm sphere with one great red spot for
## an eye; three storm rings spin round her waist and a cloak of cloud puffs
## hangs from the shoulders. Each hand cups a small spinning vortex. She is
## stocky and planted, a front-liner who never quite stands still: the bands
## on her head drift and the rings never stop turning.
##
## Each spell has its own hand-made pose: both vortex hands sweep across in a
## gust as the rings tip into the cone (Q Squall); one palm planted out while
## the other hand sweeps a flat arc across the front, the rings standing on
## edge like a wall (W Storm Wall); one
## arm flung to the ally with the rings swinging over to them (E Eye of the
## Storm); and hands hoisted overhead then driven into the floor, the rings
## dropping and swelling outward as the spot burns (R Great Red Spot). Her
## basic attack is a flick of a vortex from the right hand.

var _rings: Node3D
var _ring_parts: Array[Node3D] = []
var _bands: Array[Node3D] = []
var _spot_mat: StandardMaterial3D
var _vortex: Array[Node3D] = []
var _puffs: Array[Node3D] = []
var _spin := 0.0
var _death_start := 0.0
var _band := 0.0
## Loose parts of the sculpted mesh, for animation: the cloud streaming off the
## back of her storm, the wind gauge on its mast and the tags at her hip.
var _plume: Node3D
var _gauge: Node3D
var _tags: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "spin"
	humanoid({"hip": 0.88, "hip_w": 0.16, "leg_w": 0.18, "torso_w": 0.54, "torso_h": 0.52, "torso_d": 0.36, "head_r": 0.0, "arm_w": 0.14, "arm_len": 0.58})
	stride = 0.5
	arm_swing = 0.35
	# Motion: never quite still, the storm in her: a quick, wide sway and
	# hips rolling with the steps; idle, she rolls her head like the bands
	# turning. Every spell sways her off to the side like a gust.
	motion_style({
		"breath_rate": 2.8, "breath": 1.0, "sway_rate": 1.9, "sway": 1.9,
		"fidget": "stretch", "fidget_every": 5.0, "fidget_len": 1.4, "bounce": 0.5,
		"hip_roll": 0.7, "swagger": 1.2, "nod": 0.2, "crouch": 0.1, "tilt": 0.3,
		"atk_lean": 0.5, "atk_twist": 0.6, "atk_recoil": 0.1, "atk_follow": 3.8,
		"cast_snap": 2.4, "cast_accent": "sway", "cast_amp": 1.3,
	})
	var cream := DarkRelay.glow_mat(Color(1.0, 0.9, 0.75), 0.5)
	var rust := DarkRelay.glow_mat(Color(0.85, 0.45, 0.25), 0.8)
	# Banded storm head with a great red spot.
	head = pivot(Vector3(0, 0.98, 0.02), torso)
	part(sphere(0.25, 18), mat_trim, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	for i in 4:
		var b := pivot(Vector3(0, -0.13 + i * 0.085, 0), head)
		var r := sqrt(maxf(0.0, 0.25 * 0.25 - pow(-0.13 + i * 0.085, 2))) + 0.008
		part(torus(r - 0.018, r, 22), [mat_tint, cream, rust, mat_tint][i], Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.5, 1), b)
		_bands.append(b)
	_spot_mat = DarkRelay.glow_mat(Color(1.0, 0.3, 0.18), 3.0)
	part(sphere(0.07, 10), _spot_mat, Vector3(0.06, -0.04, 0.21), Vector3.ZERO, Vector3(1.4, 0.9, 0.6), head)
	part(torus(0.07, 0.09, 14), rust, Vector3(0.06, -0.04, 0.215), Vector3(90, 0, 0), Vector3(1.4, 1, 0.9), head)
	# Neck collar and chest plate with the team band.
	part(cyl(0.16, 0.2, 0.08, 14), mat_trim, Vector3(0, 0.74, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.56, 0.05, 0.38), mat_team, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.3, 0.22, 0.04), mat_tint, Vector3(0, 0.46, 0.18), Vector3.ZERO, Vector3.ONE, torso)
	# Cloud cloak: puffs over the shoulders and down the back.
	for i in 7:
		var x := (float(i % 4) - 1.5) * 0.15
		var y: float = 0.66 - floor(i / 4.0) * 0.22
		var p := part(sphere(0.11 + (i % 2) * 0.03, 10), cream, Vector3(x, y, -0.2), Vector3.ZERO, Vector3.ONE, torso)
		_puffs.append(p)
	for s in [-1.0, 1.0]:
		var p2 := part(sphere(0.13, 10), cream, Vector3(0.3 * s, 0.7, 0), Vector3.ZERO, Vector3(1, 0.8, 1), torso)
		_puffs.append(p2)
	# Storm rings round the waist.
	_rings = pivot(Vector3(0, 0.25, 0), torso)
	for i in 3:
		var rp := pivot(Vector3(0, i * 0.08, 0), _rings)
		part(torus(0.42 + i * 0.08, 0.46 + i * 0.08, 30), mat_tint if i % 2 == 0 else mat_team, Vector3.ZERO, Vector3(8 * i, 0, 6 * (i - 1)), Vector3(1, 0.45, 1), rp)
		for k in 3:
			var ang := TAU * k / 3.0 + i
			part(sphere(0.035, 6), cream, Vector3(cos(ang) * (0.44 + i * 0.08), 0, sin(ang) * (0.44 + i * 0.08)), Vector3.ZERO, Vector3.ONE, rp)
		_ring_parts.append(rp)
	# A spinning vortex cupped in each hand.
	for h in [hand_l, hand_r]:
		var v := pivot(Vector3(0, -0.08, 0.02), h)
		part(torus(0.04, 0.08, 12), rust, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, v)
		part(torus(0.02, 0.05, 10), mat_core, Vector3(0, 0.03, 0), Vector3(20, 0, 0), Vector3.ONE, v)
		_vortex.append(v)
	for leg in [leg_l, leg_r]:
		part(box(0.22, 0.12, 0.28), mat_trim, Vector3(0, -0.82, 0.03), Vector3.ZERO, Vector3.ONE, leg)
	_plume = pivot(Vector3(0, 0.1, -0.2), head)
	_gauge = pivot(Vector3(-0.27, 1.17, -0.27), torso)
	_tags = pivot(Vector3(0.2, 0.0, 0.13), hips)


func _pose(delta: float) -> void:
	if dying and death_t == 0.0:
		_death_start = time - delta
	pose_humanoid()
	# Coil the throwing shoulder, release the vortex at contact, then
	# carry the empty hand across her centre as the shoulder settles.
	var wind := ease01(windup_blend)
	var hit := ease01(attack_kick * 1.25)
	var carry := sin(PI * attack_kick)
	_arm(arm_r, Vector3(-2.12, -0.4, -0.86), wind)
	_arm(arm_l, Vector3(-0.95, 0.0, 0.42), wind)
	_arm(arm_r, Vector3(-1.62 + 0.74 * carry, 0.15, 0.45 * carry), hit)
	_arm(arm_l, Vector3(0.38, 0.0, 0.58), hit)
	torso.rotation.y += 0.44 * hit - 0.38 * wind
	torso.rotation.x += 0.25 * hit
	head.rotation.y -= 0.25 * (hit - wind)
	var surge := 0.0
	var tilt := Vector3.ZERO
	var swell := 1.0
	var spot := 3.0 + sin(time * 1.6) * 0.4
	var ring_pos := Vector3(0, 0.25, 0)
	var vortex := 1.0 + 0.55 * wind + 0.32 * hit
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := ease01(t / 0.085) * cast_env()
		match cast_key:
			"Q":
				# Squall: both vortex hands sweep across the front from right
				# to left in a gust; the rings lurch and tip into the cone.
				var sweep := ease01((t - 0.045) / 0.15)
				_arm(arm_l, Vector3(-1.4, 0.0, lerpf(-0.48, 0.78, sweep)), w)
				_arm(arm_r, Vector3(-1.52, 0.0, lerpf(-0.88, 0.34, sweep)), w)
				torso.rotation.y += lerpf(-0.44, 0.46, sweep) * w
				torso.rotation.x += 0.15 * sweep * w
				leg_l.rotation.x -= 0.3 * w
				leg_r.rotation.x += 0.2 * w
				tilt.x = 0.55 * sweep * w
				swell += 0.32 * w
				ring_pos.z += 0.2 * sweep * w
				surge = 1.65 * w
			"W":
				# Storm Wall: the left palm planted out at chest height like a
				# stop sign while the right hand sweeps a flat arc from her side
				# across the front, drawing the wall; the torso twists with the
				# sweep and her weight rocks onto the left leg. The rings stand
				# up on edge in front, spinning hard.
				var draw := ease01(t / 0.16)
				var sweep := ease01((t - 0.03) / 0.16)
				_arm(arm_l, Vector3(-1.45, 0.0, -0.15), draw * w)
				_arm(arm_r, Vector3(-1.35, 0.0, lerpf(-1.3, 0.35, sweep)), draw * w)
				torso.rotation.y += lerpf(-0.45, 0.4, sweep) * w
				torso.rotation.z += 0.12 * draw * w
				hips.position.x += 0.06 * draw * w
				leg_l.rotation.z = 0.08 * draw * w
				leg_r.rotation.z = -0.22 * draw * w
				tilt.x = PI * 0.5 * draw * w
				ring_pos += Vector3(0.0, 0.22, 0.66) * draw * w
				swell = 1.0 + 0.25 * draw * w
				surge = 2.15 * w
			"E":
				# Eye of the Storm: one arm flung out to the ally, the rings
				# swinging over to that side and spinning up around them.
				var fling := ease01(t / 0.1)
				_arm(arm_l, Vector3(-1.1, 0.0, 1.25), fling * w)
				_arm(arm_r, Vector3(-0.7, 0.0, 0.5), fling * w)
				torso.rotation.y += 0.4 * fling * w
				torso.rotation.z -= 0.15 * fling * w
				head.rotation.y = 0.5 * fling * w
				leg_l.rotation.z = 0.15 * fling * w
				tilt.z = -0.5 * fling * w
				ring_pos += Vector3(0.49, 0.2, 0.08) * fling * w
				swell += 0.36 * fling * w
				vortex = 1.0 + (0.8 + 0.22 * sin(t * TAU)) * fling * w
				surge = 1.65 * w
			"R":
				# Great Red Spot: both vortex hands hoisted together overhead,
				# then driven down into the floor in a crouch; the rings drop
				# to the ground and keep swelling outward while the spot burns
				# and the head bands race.
				var up := ease01(t / 0.07)
				var slam := ease01((t - 0.08) / 0.11)
				var grow := ease01((t - 0.14) / 0.7)
				var quake := sin((t - 0.19) * 29.0) * 0.012 * slam * (1.0 - grow)
				_arm(arm_l, Vector3(lerpf(-2.8, -0.75, slam), 0.0, lerpf(0.15, -0.2, slam)), up * w)
				_arm(arm_r, Vector3(lerpf(-2.8, -0.75, slam), 0.0, lerpf(-0.15, 0.2, slam)), up * w)
				hips.position.y -= ((0.05 * slam - quake) * w) * (1.0 - move_blend)
				torso.rotation.x += (0.5 * slam - 0.2 * up * (1.0 - slam)) * w
				leg_l.rotation.x -= 0.35 * slam * w
				leg_r.rotation.x += 0.3 * slam * w
				leg_l.rotation.z = 0.15 * slam * w
				leg_r.rotation.z = -0.15 * slam * w
				ring_pos.y -= 0.76 * slam * w
				# Held level against the forward pitch so the wide rings lie on
				# the floor instead of cutting into it.
				tilt.x = -torso.rotation.x * slam * w
				swell = 1.0 + (0.4 * slam + 1.4 * grow) * w
				spot += 8.0 * w
				surge = 2.85 * w
				vortex = 1.0 + 0.8 * slam * w
	# Compute the phases afresh so interrupting a cast leaves no spin offset.
	_spin = 1.5 * time + surge + 0.55 * wind - 0.36 * hit
	_band = time + surge * 0.72
	if time > 0.0:
		_weather(surge, wind, carry)
		swell += 0.12 * (wind + hit) + 0.06 * absf(gait_wave())

	# Rolling her head, the storm rings precess round her with it.
	var f := flourish()
	if f > 0.0:
		var ft := TAU * flourish_t()
		tilt += Vector3(0.14 * sin(ft), 0.0, 0.14 * cos(ft)) * f
	_rings.rotation = tilt
	_rings.position = ring_pos
	_rings.scale = Vector3(swell, 1.0, swell)
	for i in _ring_parts.size():
		_ring_parts[i].rotation.y = _spin * (1.0 + i * 0.3) * (1.0 if i % 2 == 0 else -1.0)
	for i in _bands.size():
		_bands[i].rotation.y = _band * (0.3 + i * 0.15) * (1.0 if i % 2 == 0 else -1.0)
	for v in _vortex:
		v.rotation.y = _spin * 3.0
		v.scale = Vector3.ONE * vortex
	for i in _puffs.size():
		var p: Node3D = _puffs[i]
		p.scale = Vector3.ONE * (1.0 + sin(time * 1.4 + i * 1.3) * 0.06 + cast_pulse * 0.15)
	_spot_mat.emission_energy_multiplier = spot
	if stunned:
		head.rotation.z = sin(time * 6.0) * 0.12
	else:
		head.rotation.z = 0.0


## The cup rotor, plume and hanging tag respond at different phases.
func _weather(surge: float, wind: float, carry: float) -> void:
	var wave := sin(time * 2.8)
	var gust := surge * 0.32 + 0.3 * wind + 0.24 * carry
	var step_lag := gait_wave(-0.85)
	var calm := idle_weight() * (1.0 - wind) * (1.0 - attack_kick) * (1.0 - cast_env())
	_gauge.rotation.y = time * 7.0 + surge * 1.7 + 0.4 * wind
	_plume.rotation = Vector3(0.13 * wave + 0.28 * stride_scale + 0.46 * gust,
		0.24 * sin(time * 1.9 - 0.7) - 0.38 * step_lag - 0.45 * gust, 0.0)
	_tags.rotation = Vector3(-0.22 + 0.38 * step_lag - 0.54 * gust, 0.0,
		0.14 * sin(time * 2.8 - 1.2) + 0.25 * gait_wave(-1.3) + 0.36 * gust)
	hips.position.x += 0.025 * gait_wave(PI * 0.5)
	torso.rotation.z += 0.065 * step_lag
	arm_l.rotation.z += (0.16 + 0.1 * wave) * calm
	arm_r.rotation.z -= (0.16 - 0.1 * wave) * calm
	head.rotation.y += 0.22 * sin(time * 1.9) * calm - 0.12 * step_lag


## Death: the storm breaks up. The rings wobble off their axis and close in
## tight round her, the hand vortices snuff out and the cloud cloak puffs up.
func _death_extra(d: float) -> void:
	var a := ease01(d / 0.5)
	var fade := 1.0 - ease01(d / 0.82)
	_plume.rotation *= fade
	_tags.rotation *= fade
	_gauge.rotation.y = _death_start * 7.0 + 4.0 * a
	_spin = _death_start * 1.5 + 1.45 * a
	for i in _ring_parts.size():
		_ring_parts[i].rotation.y = _spin * (1.0 + i * 0.3) * (1.0 if i % 2 == 0 else -1.0)
	for i in _bands.size():
		_bands[i].rotation.y = (_death_start + a) * (0.3 + i * 0.15) * (1.0 if i % 2 == 0 else -1.0)
	var wob := sin(d * 18.0) * 0.5 * (1.0 - ease01((d - 0.6) / 0.4))
	_rings.rotation = Vector3(0.3 * a + 0.2 * wob, 0.0, 0.2 * a - 0.15 * wob)
	_rings.position = Vector3(0.0, 0.25 + 0.1 * a, 0.0)
	_rings.scale = Vector3(1.0 - 0.45 * a, 1.0, 1.0 - 0.45 * a)
	for v in _vortex:
		v.scale = Vector3.ONE * maxf(1.0 - ease01(d / 0.35), 0.01)
	for i in _puffs.size():
		_puffs[i].scale = Vector3.ONE * (1.0 + 0.5 * ease01((d - 0.05 * i) / 0.5))


## Draw the storm in, then open both palms and bank the rings across her waist.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var open := ease01((t - 0.14) / 0.34)
	var swell := sin(PI * ease01((t - 0.27) / 0.39))
	var bank := ease01((t - 0.21) / 0.37)
	var gust := 0.045 * sin(t * 6.0)
	leg_l.rotation.z += 0.28 * w
	leg_r.rotation.z -= 0.38 * w
	leg_l.rotation.x -= 0.22 * w
	hips.position.y -= 0.06 * w * w
	torso.rotation.x += (0.26 - 0.39 * open + gust) * w
	torso.rotation.z += (0.13 * bank + gust) * w
	head.rotation.z -= 0.21 * bank * w
	_arm(arm_l, Vector3(-1.14 + open, 0.0, -0.25 + 2.19 * open + gust), w)
	_arm(arm_r, Vector3(-1.14 + open, 0.0, 0.25 - 2.19 * open - gust), w)
	_rings.rotation.z -= (0.64 * bank + 0.16 * swell + gust) * w
	_rings.scale *= 1.0 + (0.28 * bank + 0.16 * swell) * w
	for v in _vortex:
		v.scale *= 1.0 + (0.52 * open + 0.35 * swell) * w
