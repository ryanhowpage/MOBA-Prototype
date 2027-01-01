extends "res://entities/models/maser.gd"
## Music Of The Spheres (Flagship), a skin for Maser: an instrument maker in a
## canvas smock with a wooden fork, then a player in velvet with four glowing
## strings, then the whole sky in glass and gold with planets round the chest.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins):
##   _orbit[0..2]    the rings round the chest, from the inside out, each tilted its own way: spin one with rotate_object_local(Vector3.UP, angle). Form 1 has one planet on the first ring only, form 2 fills two, form 3 all three with seven planets
##   _cape           the base's cape pivot between the shoulder blades: rotation.x lifts it (positive)
##   _cape_low       its lower half, a child of _cape: rotation.x lifts it (positive)
##   _needle         the arm of the metronome on the back: rotation.z swings it, up to 0.5 each way
##   _strings[0..3]  the strings between the prongs, each fixed at its near end (from the top down): scale.z shortens one, rotation.x and rotation.y let it whip. Form 1 has only the first
## The base's _dish is empty here. TILT is how each ring rests.

const TILT: Array[Vector3] = [Vector3(0.22, 0, 0.16), Vector3(-0.30, 0, 0.24), Vector3(0.12, 0, -0.34)]
const STRING_Y: Array[float] = [0.045, 0.015, -0.015, -0.045]
## The slit and the strings in each form.
const LIGHT: Array[Color] = [Color("FFC872"), Color("EEE9FF"), Color("FFDF8E")]

var _orbit: Array[Node3D] = []
var _cape_low: Node3D
var _needle: Node3D
var _strings: Array[Node3D] = []


func _build() -> void:
	super()
	for t in TILT:
		var ring := pivot(Vector3(0, 0.44, 0), torso)
		ring.rotation = t
		_orbit.append(ring)
	_cape_low = pivot(Vector3(0, -0.14, -0.06), _cape)
	_needle = pivot(Vector3(0, 0.64, -0.285), torso)
	for y in STRING_Y:
		_strings.append(pivot(Vector3(0, y, 0.42), _fork))
	acts_recall = true
	death_style = "kneel"


var _last_note := 0.0


func _pose(delta: float) -> void:
	super(delta)
	if dying and death_t == 0.0:
		_last_note = time - delta
	if time <= 0.0 or dying:
		return
	var tone := LIGHT[form - 1]
	_rod_mat.emission = tone.lerp(Color.WHITE, clampf(0.45 * in_phase + 0.5 * charge, 0.0, 0.8))
	_slit_mat.emission = tone
	var run := minf(stride_scale, 1.0)
	var free := 1.0 - smoothstep(0.0, 0.42, maxf(maxf(windup_blend, attack_kick), maxf(_stock, cast_pulse)))
	if stunned:
		free = 0.0
	var still := free * idle_weight()
	var wave := gait_wave()
	var pendulum := lerpf(sin(time * 5.2), wave, run)
	var tap := maxf(0.0, pendulum)
	var beat := flourish_t()
	var play := flourish() * free
	var hit := sin(PI * clampf((beat - 0.07) / 0.22, 0.0, 1.0)) * play
	var listen := (smoothstep(0.24, 0.44, beat) - smoothstep(0.65, 0.86, beat)) * play
	var nod := sin(PI * clampf((beat - 0.62) / 0.31, 0.0, 1.0)) * play
	var at := Vector3(-0.21, 0.35, 0.19)
	var turn := Vector3(-1.23, 0.06, 0.12)
	match form:
		1:
			leg_l.position.y += 0.065 * tap * still
			leg_l.rotation.x -= 0.084 * tap * still
			head.rotation.x += 0.23 * still
			head.rotation.z += 0.24 * still
			torso.rotation.z += 0.095 * still
			turn.x += 0.43 * run + 0.08 * wave * run
		2:
			at = Vector3(-0.14, 0.44, 0.22)
			turn = Vector3(-0.57 - 0.21 * run, -0.35, -0.27)
			torso.rotation.x *= 1.0 - 0.87 * free
			head.rotation.x -= 0.115 * free
			torso.rotation.y += 0.18 * wave * run * free
			turn.z += 0.14 * wave * run
		3:
			at = Vector3(-0.22, 0.48, 0.2)
			turn = Vector3(-1.07 + 0.1 * sin(time * 2.6), -0.34 + 0.22 * wave * run, 0.28)
			torso.rotation.x *= 1.0 - free
			torso.rotation.y += 0.36 * free
			head.rotation.y -= 0.32 * free
			head.rotation.x -= 0.18 * free
			hips.position.y += 0.052 * run * free
			arm_l.rotation = arm_l.rotation.lerp(Vector3(-1.12 + 0.27 * sin(time * 2.6), 0, 0.96 + 0.28 * pendulum), free)
			_left = 1.0 - free
	# Strike, hold the upbeat, then give the next downbeat with the chin.
	var cue := clampf(listen * 1.17, 0.0, 1.0)
	_left *= 1.0 - cue
	arm_l.rotation = arm_l.rotation.lerp(Vector3(-0.32, 0.0, 2.56), cue)
	head.rotation.x += 0.49 * nod
	head.rotation.z += 0.16 * listen
	turn.x += 0.82 * hit - 0.23 * listen
	turn.y += 0.29 * hit
	at.y += 0.055 * wave * run - 0.1 * hit
	_carry(at, turn, free)
	_needle.rotation.z = 0.48 * pendulum
	_cape.rotation.x += 0.19 * run * free - torso.rotation.x
	_cape_low.rotation = Vector3(0.35 * run + 0.1 * sin(time * 3.1 - 1.2), 0, -0.21 * gait_wave(-1.03) * run)
	for i in _orbit.size():
		var spin := time * (0.88 - 0.23 * i) * (-1.0 if i == 1 else 1.0)
		_orbit[i].basis = Basis.from_euler(TILT[i]) * Basis(Vector3.UP, spin + 0.24 * run * gait_wave(-0.48 * i))
	_vibrate(0.45 * attack_kick + 0.34 * cast_env() + hit + 0.42 * listen)


func _carry(at: Vector3, turn: Vector3, w: float) -> void:
	_fork_at = _fork_at.lerp(at, w)
	_place_fork(_fork_at, _barrel_turn.lerp(turn, w))


func _vibrate(amount: float) -> void:
	_rod_mat.emission_energy_multiplier += 3.8 * amount
	for i in _strings.size():
		_strings[i].scale = Vector3.ONE
		_strings[i].rotation = Vector3(0, 0.092 * amount * sin(time * (47.0 + 4.0 * i)), 0)


func _recall_pose(w: float) -> void:
	var sky: Node3D = props["orrery"]
	sky.visible = w > 0.0
	_light_string(sky, 0.0, 1.0, 1.0)
	scale = Vector3.ONE
	position.x = 0.0
	if w <= 0.0:
		return
	var t := recall_t
	var tap := smoothstep(0.16, 0.49, t) - smoothstep(0.52, 1.13, t)
	var hear := smoothstep(0.63, 1.32, t) - smoothstep(1.69, 2.35, t) + smoothstep(3.12, 3.86, t)
	var reach := smoothstep(1.72, 2.37, t) - smoothstep(2.95, 3.59, t)
	var adjust := smoothstep(2.42, 2.92, t)
	var nod := sin(PI * clampf((t - 3.83) / 0.64, 0.0, 1.0))
	var close := 1.0 - smoothstep(0.76, 1.5, recall_left)
	var vanish := 1.0 - smoothstep(0.0, 0.29, recall_left)
	var pluck := clampf((0.88 - recall_left) / 0.88, 0.0, 1.0)
	var open := smoothstep(0.48, 1.38, t) * (1.0 - 0.88 * close)
	sky.position = Vector3(0, 0, 0.95 * (1.0 - close))
	sky.scale = Vector3.ONE * maxf(0.003, w * open)
	var angle := 1.28 + 0.28 * (1.0 - smoothstep(0.8, 2.18, t)) - 0.23 * adjust + 0.15 * maxf(t - 3.4, 0.0)
	props["orrery/r1"].rotation.y = 2.1 * t
	props["orrery/r2"].rotation.y = angle
	props["orrery/r3"].rotation.y = 3.5 - 0.64 * t
	var dip := 0.216 if form == 1 else 0.181
	hips.position.y -= w * (dip * tap + 0.28 * reach)
	torso.rotation = torso.rotation.lerp(Vector3(0.39 * tap + 0.72 * reach, -0.13, 0.09 * hear), w)
	head.rotation = head.rotation.lerp(Vector3(0.34 * tap + 0.23 * reach + 0.37 * nod, -0.39 * hear, 0.35 * hear), w)
	var at := Vector3(-0.24, 0.4 - 0.16 * tap, 0.14)
	var turn := Vector3(-1.18 + 2.36 * tap - 0.24 * hear, -0.24 * reach, 0.05)
	_carry(at, turn, w)
	# Release just the front grip to nudge the ringed planet.
	var planet := sky.position + Vector3(0.54 * cos(angle), 0.60, -0.54 * sin(angle))
	var aim := (hips.transform * torso.transform).affine_inverse() * planet - arm_l.position
	arm_l.basis = arm_l.basis.orthonormalized().slerp(Basis(Quaternion(Vector3.DOWN, aim.normalized())), w * reach)
	_left = lerpf(_left, 1.0 - reach, w)
	_cape.rotation.x = lerpf(_cape.rotation.x, 0.12 - torso.rotation.x, w)
	_cape_low.rotation.x *= 1.0 - w
	_vibrate(w * (tap + reach + 0.47 * hear + 2.0 * close))
	var width := 1.0 - 0.978 * close * w
	scale = Vector3(width, 1.0 + 0.24 * close * w, width) * (1.0 - 0.995 * vanish * w)
	_light_string(sky, smoothstep(0.66, 1.0, close * w), sky.scale.y, width)
	position.x = w * 0.19 * sin(5.0 * PI * pluck) * (1.0 - pluck) * (1.0 - pluck)


# Stretch the orrery's own team lamp into the resonating string.
func _light_string(sky: Node3D, amount: float, size: float, width: float) -> void:
	for lamp in sky.get_children():
		if lamp is MeshInstance3D and lamp.material_override == mat_team and lamp.mesh is SphereMesh:
			lamp.position.y = lerpf(0.655, 1.12 / size, amount)
			var radius := 0.23 / (size * width)
			lamp.scale = Vector3.ONE.lerp(Vector3(radius, 12.1 / size, radius), amount)
			break


func _death_extra(d: float) -> void:
	rotation = Vector3.ZERO
	position = Vector3.ZERO
	var loose := smoothstep(0.0, 0.29, d)
	var fall := smoothstep(0.14, 0.56, d)
	var recoil := sin(PI * clampf(d / 0.32, 0.0, 1.0))
	var reach := smoothstep(0.02, 0.17, d) - smoothstep(0.25, 0.50, d)
	var listen := smoothstep(0.25, 0.60, d)
	var fade := smoothstep(0.51, 0.99, d)
	var snap := smoothstep(0.0, 0.24, d)
	hips.transform = _start_hips.interpolate_with(Transform3D(Basis.IDENTITY, Vector3(0, hip_height - 0.48 * fall, 0)), loose)
	torso.transform = _start_torso.interpolate_with(Transform3D(Basis.from_euler(Vector3(0.24 * fall - 0.22 * recoil + 0.1 * fade, -0.24, 0.08 * listen)), Vector3.ZERO), loose)
	head.basis = _start_head.basis.orthonormalized().slerp(Basis.from_euler(Vector3(-0.28 * recoil + 0.18 * fade, -0.23, 0.38 * listen)), loose)
	# The shared kneel expects a forward root roll. Keep the helmet upright
	# and use the lifted-leg bend to tuck the boots behind the knees.
	for leg: Node3D in [leg_l, leg_r]:
		var start := _start_l if leg == leg_l else _start_r
		var side := 1.0 if leg == leg_l else -1.0
		var knee := Vector3(0.53, 0.09 * side, 0.14 * side) * fall
		var anchor := Vector3(start.origin.x, foot_lift * fall, 0)
		leg.transform = start.interpolate_with(Transform3D(Basis.from_euler(knee), anchor), loose)
	var at := Vector3(-0.17, 0.41, 0.21).lerp(Vector3(-0.23, 0.54, 0.12), listen)
	var turn := Vector3(-0.42 - 0.91 * listen, -0.08, 0.17)
	_place_fork(at, turn)
	_fork.transform = _start_fork.interpolate_with(_fork.transform, loose)
	_left = 1.0 - reach
	_right = 1.0
	arm_l.rotation = Vector3(-1.72, -0.16, 0.11)
	hold_gun()
	_cape.rotation = _start_cape.lerp(Vector3(0.14 - torso.rotation.x, 0, 0), loose)
	_cape_low.rotation = Vector3(0.12 + 0.29 * recoil, 0, 0)
	_needle.rotation.z = 0.42 * sin(24.0 * d) * (1.0 - listen)
	for i in _orbit.size():
		var elapsed := minf(d, 0.56)
		var spin := (_last_note + DEATH_TIME * elapsed * (1.0 - elapsed / 1.12)) * (0.88 - 0.23 * i)
		_orbit[i].basis = Basis.from_euler(TILT[i]) * Basis(Vector3.UP, spin * (-1.0 if i == 1 else 1.0))
	for i in _strings.size():
		_strings[i].rotation = Vector3(0.0, 0.14 * recoil * sin(d * 68.0 + i), 0.0)
	_strings[0].rotation = Vector3(1.52 * snap, 0.89 * recoil, 0)
	_strings[0].scale.z = 1.0 - 0.79 * snap
	_rod_mat.emission_energy_multiplier = (lerpf(_start_rod, 2.2, loose) + 6.0 * recoil) * (1.0 - fade)
	_slit_mat.emission_energy_multiplier = 2.6 * (1.0 - fade)


func on_revive() -> void:
	super()
	for string in _strings:
		string.scale = Vector3.ONE
		string.rotation = Vector3.ZERO
	_recall_pose(0.0)
