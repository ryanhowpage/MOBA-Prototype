extends ChampionModel
## Magnetar, Mage: a Kestrel field researcher who became part of a collapsed
## star. A containment suit with a heavy collar and a long lab coat of armor
## plates; no head, just a small blinding core hovering over the collar,
## wrapped in three tilted field-line rings that spin. Two magnetic poles jut
## from the core, and ring-shaped field emitters circle each wrist. Each spell
## has its own hand-made pose: a locked arm with the core darting down the line
## and the rings snapping into one plane (Q); palms shoved out to the sides,
## rings and coat plates blown wide (W); a grab and yank that drags the core
## down into the collar (E); and a low cupped crouch where the core sinks
## between the hands, swells and then crushes small and white (R). The
## emitters brighten while an attack winds up.

var _core: MeshInstance3D
var _core_mat: StandardMaterial3D
var _fields: Array[Node3D] = []
var _field_tilts: Array[Node3D] = []
var _emitters: Array = []
var _emit_mat: StandardMaterial3D
var _coat: Array = []
var _ring_t := 0.0
## Loose things for the animations: the compass on its chain at the right hip,
## the bits of her old helmet hanging round the core, and the bolts that float
## over the collar.
var _compass: Node3D
var _shards: Node3D
var _drift: Node3D


func _build() -> void:
	acts_entrance = true
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "kneel"
	humanoid({"hip": 0.97, "hip_w": 0.12, "leg_w": 0.14, "torso_w": 0.42, "torso_h": 0.52, "torso_d": 0.27, "head_r": 0.0, "arm_w": 0.11, "arm_len": 0.62})
	stride = 0.45
	arm_swing = 0.3
	# Motion: the star in the suit hums fast and deep, the core held level
	# over a smooth, gliding walk; now and then the core rolls round its
	# collar and the field rings wobble with it. Every spell sinks her down
	# into it.
	motion_style({
		"breath_rate": 2.6, "breath": 1.7, "sway_rate": 1.4, "sway": 1.2,
		"fidget": "stretch", "fidget_every": 10.0, "fidget_len": 2.4, "hip_roll": 0.2,
		"swagger": 0.8, "nod": -0.6, "atk_lean": 0.3, "atk_recoil": 0.2,
		"atk_follow": 4.5, "cast_snap": 2.2, "cast_accent": "dip", "cast_amp": 0.9,
	})
	# Containment collar and its team ring.
	part(cyl(0.2, 0.25, 0.12, 14), mat_trim, Vector3(0, 0.7, 0), Vector3.ZERO, Vector3.ONE, torso)
	part(cyl(0.255, 0.255, 0.03, 14), mat_team, Vector3(0, 0.67, 0), Vector3.ZERO, Vector3.ONE, torso)
	# Chest containment window showing the star's glow.
	part(box(0.18, 0.2, 0.03), mat_tint, Vector3(0, 0.45, 0.145), Vector3.ZERO, Vector3.ONE, torso)
	part(box(0.24, 0.26, 0.02), mat_trim, Vector3(0, 0.45, 0.14), Vector3.ZERO, Vector3.ONE, torso)
	# A long armored lab coat: plates hanging from the waist front and back.
	for z in [-1.0, 1.0]:
		for i in 3:
			var x := (float(i) - 1.0) * 0.14
			var plate := pivot(Vector3(x, 0.05, 0.14 * z), torso)
			part(box(0.13, 0.42, 0.03), mat_hull, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, plate)
			part(box(0.02, 0.36, 0.035), mat_tint, Vector3(0, -0.2, 0), Vector3.ZERO, Vector3.ONE, plate)
			_coat.append([plate, z])
	# The core floating above the collar, with its two poles.
	head.position.y += 0.3
	_core_mat = DarkRelay.glow_mat(tint.lerp(Color.WHITE, 0.6), 5.0)
	_core = part(sphere(0.13, 14), _core_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, head)
	for s in [-1.0, 1.0]:
		part(cyl(0.0, 0.05, 0.5, 6), mat_core, Vector3(0, 0.36 * s, 0), Vector3(0 if s > 0 else 180, 0, 0), Vector3.ONE, head)
	# Three tilted field-line rings.
	for i in 3:
		var r := pivot(Vector3.ZERO, head)
		r.rotation = Vector3(0.5 + i * 1.0, i * 2.1, 0)
		var spin := pivot(Vector3.ZERO, r)
		part(torus(0.3 + i * 0.07, 0.315 + i * 0.07, 28), mat_tint, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.5), spin)
		# A bead riding each ring, like a charge along a field line.
		part(sphere(0.03, 6), mat_core, Vector3(0.31 + i * 0.07, 0, 0), Vector3.ZERO, Vector3.ONE, spin)
		_fields.append(spin)
		_field_tilts.append(r)
	# Wrist field emitters.
	_emit_mat = DarkRelay.glow_mat(tint, 1.2)
	for h in [hand_l, hand_r]:
		part(torus(0.07, 0.1, 12), _emit_mat, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3.ONE, h)
		part(sphere(0.06, 8), mat_trim, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3.ONE, h)
		_emitters.append(h)
	# Heavy boots with a magnetic sole glow.
	for leg in [leg_l, leg_r]:
		part(box(0.16, 0.04, 0.24), mat_tint, Vector3(0, -0.95, 0.05), Vector3.ZERO, Vector3.ONE, leg)
	_compass = pivot(Vector3(-0.255, 0.1, 0.03), hips)
	_shards = pivot(Vector3.ZERO, head)
	_drift = pivot(Vector3(0, 0.8, 0), torso)


func _pose(_delta: float) -> void:
	pose_humanoid()
	var glow := 5.0
	var core_size := 1.0
	var coat_flare := 0.0
	var fw := 0.0 if dying else flourish()
	head.position = Vector3(0, 0.98 + sin(time * 2.0) * 0.03, 0)
	arm_l.rotation = Vector3(-0.5 - windup_blend * 0.8, 0, 0.45)
	arm_r.rotation = Vector3(-0.5 - windup_blend * 0.8 - attack_kick * 0.4, 0, -0.45)
	_emit_mat.emission_energy_multiplier = 1.2 + windup_blend * 4.0 + attack_kick * 5.0
	var t := cast_t()
	var w := cast_env()
	var turn := 0.0
	var hit := ease01(attack_kick / 0.86)
	var draw := ease01(windup_blend) * (1.0 - hit)
	var recoil := sin(PI * attack_kick)
	if time > 0.0:
		# A steady point over the moving collar, then a small orbital
		# flourish. The broken shell occupies the rear half of the collar.
		var phase := TAU * flourish_t()
		head.position.x = 0.055 * sin(phase) * fw
		head.position.y += 0.045 + 0.065 * fw + 0.045 * draw
		head.position.z = 0.03 + 0.08 * (1.0 - cos(phase)) * fw + 0.1 * hit
		torso.rotation.y += 0.2 * sin(phase) * fw
		# Draw the poles apart, then snap the firing wrist forward.
		arm_l.rotation.x -= step * 0.21
		arm_r.rotation.x += step * 0.21
		arm_l.rotation.z += 0.28 * fw
		arm_r.rotation.z -= 0.28 * fw
		_arm(arm_r, Vector3(-0.73, 0.0, -1.02), draw)
		_arm(arm_l, Vector3(-1.28, 0.0, -0.17), draw)
		_arm(arm_r, Vector3(-1.61 - 0.22 * recoil, 0.0, 0.09), hit)
		_arm(arm_l, Vector3(-0.48, 0.0, 0.84), hit)
		torso.rotation.y += 0.35 * hit - 0.4 * draw
		torso.rotation.x += 0.17 * hit - 0.08 * recoil
		_loose_parts(t, w, recoil)
	for i in _field_tilts.size():
		var f := _field_tilts[i]
		f.rotation = Vector3(0.5 + i * 1.0, i * 2.1, 0)
		if time > 0.0:
			var incline := 0.54 + 0.17 * sin(time * 1.3 + i * 2.1)
			f.rotation.x = PI - incline if i == 2 else incline + 0.17 * i
			f.rotation.x += 0.23 * sin(TAU * flourish_t() + i * 2.1) * fw
		f.scale = Vector3.ONE
	if cast_pulse > 0.0:
		match cast_key:
			"Q":
				# Field Line: lock the right arm, catch it with the other
				# wrist, then release the aligned rings down the line.
				var bolt := ease01(t / 0.16) * w
				var dart := bolt * (1.0 - ease01((t - 0.21) / 0.36))
				var brace := ease01((t - 0.04) / 0.16) * w
				_arm(arm_r, Vector3(-1.57 - 0.16 * (bolt - dart), 0.0, 0.05), bolt)
				_arm(arm_l, Vector3(-1.3, 0.0, -0.64), brace)
				torso.rotation.y -= 0.25 * bolt
				torso.rotation.x += 0.19 * dart - 0.1 * brace
				leg_r.rotation.x -= 0.3 * bolt
				leg_l.rotation.x += 0.2 * bolt
				head.position.z += 0.39 * dart
				head.position.y += 0.12 * bolt
				for f in _field_tilts:
					f.rotation = f.rotation.lerp(Vector3(PI * 0.5, 0.0, 0.0), bolt)
					f.scale = Vector3.ONE * (1.0 - 0.18 * bolt)
				turn = 1.3 * dart
				coat_flare = 0.16 * brace
				_emit_mat.emission_energy_multiplier += 6.0 * dart
			"W":
				# Repulse: gather at the sternum, then push out. Flatten
				# the fields before they expand past her shoulders.
				var prep := ease01(t / 0.065) * w
				var shove := ease01((t - 0.05) / 0.13) * w
				var wave := sin(PI * ease01((t - 0.16) / 0.53))
				_arm(arm_l, Vector3(-1.24, 0.0, -0.27), prep)
				_arm(arm_r, Vector3(-1.24, 0.0, 0.27), prep)
				var wide := 1.55 - 0.24 * wave
				_arm(arm_l, Vector3(-0.28, 0.0, wide), shove)
				_arm(arm_r, Vector3(-0.28, 0.0, -wide), shove)
				torso.rotation.x += 0.12 * prep - 0.29 * shove
				leg_l.rotation.z = 0.17 * shove
				leg_r.rotation.z = -0.17 * shove
				head.position.y += 0.11 * shove
				for i in _field_tilts.size():
					var f := _field_tilts[i]
					f.rotation.x = lerpf(f.rotation.x, PI - 0.28 if i == 2 else 0.14 + i * 0.07, prep)
					f.scale = Vector3.ONE * (1.0 + (0.74 + 0.19 * wave) * shove)
				coat_flare = (0.29 + 0.07 * wave) * shove
				glow += 4.0 * shove
			"E":
				# Attract: reach, snap back, then slowly release the
				# compression. The shrinking star rests above the collar.
				var grab := ease01(t / 0.1) * w
				var yank := ease01((t - 0.1) / 0.1) * w
				var pull := sin(PI * ease01((t - 0.19) / 0.48))
				var x := -1.68 + (0.91 - 0.2 * pull) * yank
				var side := 0.42 - 0.7 * yank
				_arm(arm_l, Vector3(x, 0.0, side), grab)
				_arm(arm_r, Vector3(x, 0.0, -side), grab)
				torso.rotation.x += 0.25 * grab - 0.49 * yank
				head.position.z += 0.18 * (grab - yank)
				head.position.y = lerpf(head.position.y, 0.93, yank)
				core_size -= 0.23 * yank
				for f in _field_tilts:
					f.scale = Vector3.ONE * (1.0 - 0.32 * yank)
				turn = -TAU * ease01(t)
				coat_flare = 0.19 * yank
			"R":
				# Clear the broken helmet before descending. On the return
				# the star rises out of her hands before moving back.
				var out := ease01(t / 0.135) * (1.0 - ease01((t - 0.82) / 0.18))
				var cup := ease01((t - 0.09) / 0.11) * (1.0 - ease01((t - 0.65) / 0.2))
				var crush := ease01((t - 0.36) / 0.24)
				var gather := ease01(t / 0.18) * (1.0 - ease01((t - 0.65) / 0.35))
				var surge := sin(PI * ease01((t - 0.16) / 0.22))
				hips.position.y -= 0.065 * gather * (1.0 - move_blend)
				leg_l.rotation.x -= 0.35 * gather
				leg_r.rotation.x += 0.3 * gather
				leg_l.rotation.z += 0.16 * gather
				leg_r.rotation.z -= 0.16 * gather
				torso.rotation.x += (0.23 + 0.12 * crush) * gather
				var palms := Vector3(-1.14 - 0.2 * crush, 0.0, 0.19 + 0.14 * surge - 0.38 * crush)
				_arm(arm_l, palms, gather)
				_arm(arm_r, Vector3(palms.x, 0.0, -palms.z), gather)
				head.position.z += 0.68 * out
				head.position.y = lerpf(head.position.y + 0.09 * out, 0.48 + 0.08 * crush, cup)
				core_size = 1.0 + (0.64 + 0.27 * surge - 1.2 * crush) * cup
				for i in _field_tilts.size():
					var f := _field_tilts[i]
					f.rotation = f.rotation.lerp(Vector3(1.38 + 0.19 * i, 0, 0), out)
					f.scale = Vector3.ONE * (1.0 + (0.14 + 0.37 * crush) * cup)
				turn = TAU * ease01(t)
				glow += (4.0 + 8.0 * crush) * cup
				coat_flare = 0.24 * gather
	if not dying:
		_ring_t = time
	for i in _fields.size():
		var spin := _ring_t * (1.2 + i * 0.5) + turn
		_fields[i].rotation.y = spin * (1.0 if i % 2 == 0 else -1.0)
	_core_mat.emission_energy_multiplier = glow
	_core.scale = Vector3.ONE * (1.0 + sin(time * 14.0) * 0.06) * core_size
	# The thigh weights already carry the lower half of each coat plate.
	for c in _coat:
		var plate: Node3D = c[0]
		plate.rotation.x = (-step * 0.12 + move_blend * 0.11 - coat_flare) * float(c[1])
	if stunned:
		head.position.x = sin(time * 9.0) * 0.04


func _loose_parts(t: float, w: float, recoil: float) -> void:
	var swing := sin(gait_phase - 0.86)
	var lag := swing * stride_scale
	var tug := sin(PI * ease01((t - 0.105) / 0.64)) * w
	var push := -tug if cast_key == "E" else tug
	_compass.rotation = Vector3(0.41 * lag - 0.28 * tug, 0.0, -0.14 * swing * lag - 0.33 * recoil)
	_shards.rotation.y = 0.29 * sin(time * 1.7) + 0.92 * push
	_shards.position.y = 0.023 * sin(time * 2.1) + 0.08 * tug
	_shards.scale = Vector3.ONE * (1.0 + 0.27 * push + 0.11 * recoil)
	_drift.rotation.y = -time * 0.65 - 0.72 * push
	_drift.position.y = 0.8 + 0.04 * sin(time * 2.7) + 0.12 * tug
	_drift.scale = Vector3.ONE * (1.0 + 0.21 * push)


## The field fails in layers. The star contracts before it settles
## in the collar, while the helmet fragments close over it.
func _death_extra(d: float) -> void:
	var sink := ease01((d - 0.1) / 0.48)
	var fade := ease01(d / 0.47)
	head.position = Vector3(0.0, lerpf(1.03, 0.86, sink), 0.03)
	_core.scale = Vector3.ONE * (1.0 - 0.82 * fade)
	var fold := ease01((d - 0.08) / 0.49)
	for i in _field_tilts.size():
		var f := _field_tilts[i]
		f.rotation = f.rotation.lerp(Vector3(0.0, i * 2.1, 0.0), fold)
		f.scale = Vector3.ONE * (1.0 - 0.77 * fold)
		var coast := minf(1.0, d / 0.57)
		var phase := _ring_t + DEATH_TIME * 0.57 * (coast - 0.5 * coast * coast)
		_fields[i].rotation.y = phase * (1.2 + 0.5 * i) * (1.0 if i % 2 == 0 else -1.0)
	_shards.scale = Vector3.ONE * (1.0 - 0.59 * sink)
	_shards.rotation.y *= 1.0 - fold
	_shards.position.y *= 1.0 - fold
	_drift.position.y = 0.8 - 0.12 * sink
	_drift.rotation.y = -0.65 * _ring_t - 0.22 * fade
	_compass.rotation.x = -0.48 * sin(PI * ease01(d / 0.78))


## Cross the poles, then pull them apart as the field unfolds around the core.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var split := ease01((t - 0.22) / 0.27)
	var pulse := sin(PI * ease01((t - 0.33) / 0.34))
	var drift := sin(5.0 * t) * split
	leg_l.rotation.z += 0.41 * w
	leg_r.rotation.z -= 0.32 * w
	leg_r.rotation.x -= 0.2 * w
	hips.position.x -= 0.09 * split * w
	hips.position.y -= 0.042 * w
	torso.rotation += Vector3(0.19 - 0.31 * split, 0.4 - 0.73 * split, 0.18 * split) * w
	head.rotation.y += 0.29 * split * w
	_arm(arm_l, Vector3(-1.08 - 1.31 * split, 0.0, -0.59 + 1.74 * split + 0.05 * drift), w)
	_arm(arm_r, Vector3(-1.52 + 0.73 * split, 0.0, 0.61 - 1.98 * split), w)
	for i in _field_tilts.size():
		var field := _field_tilts[i]
		field.rotation = field.rotation.lerp(Vector3(1.34, (i - 1) * 0.82, 0.18 * drift), split * w)
		field.scale *= 1.0 + (0.49 * split + 0.27 * pulse) * w
	_shards.scale *= 1.0 + 0.37 * pulse * w
	_core.scale *= 1.0 + 0.32 * pulse * w
