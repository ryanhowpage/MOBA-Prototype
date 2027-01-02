extends ChampionModel
## Chorus, Enchanter: a floating comms mast with no legs, hovering over a
## small pod, crowned with three dish petals around a glowing central node.
## Pink sound rings pulse outward on every attack and cast.

const HOVER := 0.45

var _mast: Node3D
var _crown: Node3D
var _node_mat: StandardMaterial3D
var _rings: Array[MeshInstance3D] = []
var _ring_mats: Array[StandardMaterial3D] = []
var _ring_age: Array[float] = [9.0, 9.0, 9.0]
var _ring_next := 0
var _petals: Array[Node3D] = []
## Loose parts of the sculpted mesh, free to swing: the signal flags on each
## end of the yardarm and the cut trunk cable on the pod.
var _flags_l: Node3D
var _flags_r: Node3D
var _trunk: Node3D


func _build() -> void:
	acts_entrance = true
	# Each ability has its own pose at the end of _pose().
	custom_casts = ["Q", "W", "E", "R"]
	death_style = "power_down"
	var disc_mat := DarkRelay.glow_mat(team_color, 1.2)
	disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc_mat.albedo_color.a = 0.35
	part(torus(0.3, 0.38, 24), disc_mat, Vector3(0, 0.04, 0), Vector3.ZERO, Vector3(1, 0.04, 1))
	_mast = pivot(Vector3(0, HOVER, 0))
	# Motion: the mast hums with a quick shallow pulse and drifts on its
	# hover, bobbing with the stride; now and then it tilts as if listening.
	# Attacks knock it back a touch; every spell lifts it.
	motion_body = _mast
	motion_style({
		"breath_rate": 3.0, "breath": 1.5, "sway_rate": 1.6, "sway": 1.5,
		"fidget": "tilt", "fidget_every": 6.5, "fidget_len": 1.8,
		"bounce": 0.6, "swagger": 1.4, "tilt": 0.5,
		"atk_lean": 0.3, "atk_recoil": 0.4, "atk_follow": 5.0,
		"cast_snap": 3.0, "cast_accent": "rise",
	})
	part(sphere(0.24, 12), mat_hull, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.7, 1), _mast)
	part(torus(0.2, 0.25, 16), mat_team, Vector3(0, 0, 0), Vector3.ZERO, Vector3(1, 0.4, 1), _mast)
	part(cyl(0.05, 0.08, 1.3, 8), mat_hull, Vector3(0, 0.75, 0), Vector3.ZERO, Vector3.ONE, _mast)
	for i in 3:
		part(torus(0.07, 0.1, 10), mat_tint, Vector3(0, 0.4 + i * 0.3, 0), Vector3.ZERO, Vector3(1, 0.5, 1), _mast)
	_crown = pivot(Vector3(0, 1.45, 0), _mast)
	_node_mat = DarkRelay.glow_mat(tint.lerp(DarkRelay.SIGNAL, 0.4), 2.2)
	part(sphere(0.11, 10), _node_mat, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, _crown)
	for i in 3:
		var petal := pivot(Vector3.ZERO, _crown)
		petal.rotation.y = TAU * i / 3.0
		_petals.append(petal)
		part(cyl(0.26, 0.05, 0.06, 12), mat_hull, Vector3(0, 0.12, 0.24), Vector3(40, 0, 0), Vector3.ONE, petal)
		part(cyl(0.015, 0.015, 0.2, 4), mat_tint, Vector3(0, 0.08, 0.12), Vector3(55, 0, 0), Vector3.ONE, petal)
	for i in 3:
		var m := DarkRelay.glow_mat(tint, 2.0)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var r := part(torus(0.5, 0.56, 32), m, Vector3(0, 1.45, 0), Vector3.ZERO, Vector3(1, 0.1, 1), _mast)
		r.visible = false
		_rings.append(r)
		_ring_mats.append(m)
	# Last, so the numbering of the nodes above stays the same.
	_flags_l = pivot(Vector3(0.236, 1.016, 0), _mast)
	_flags_r = pivot(Vector3(-0.236, 1.016, 0), _mast)
	_trunk = pivot(Vector3(-0.173, -0.09, -0.1), _mast)


func on_attack() -> void:
	super.on_attack()
	_emit_ring()


func on_cast(kind: String) -> void:
	super.on_cast(kind)
	_emit_ring()


func _emit_ring() -> void:
	_ring_age[_ring_next] = 0.0
	_ring_next = (_ring_next + 1) % _rings.size()


var _harsh_start := -INF


func _pose(delta: float) -> void:
	_mast.position.y = HOVER + sin(time * 2.0) * 0.06
	_mast.rotation.x = move_blend * 0.15 + sin(time * 1.3) * 0.02
	# How fast each ability whirls the crown (Patch Note holds it still to
	# aim at the ally; Uplink whirls it fastest).
	var whirl := 6.0
	match cast_key:
		"Q":
			whirl = 14.0
		"W":
			whirl = -0.6
		"E":
			whirl = 2.0
	_crown.rotation.y += delta * (0.6 + cast_pulse * whirl) * (1.0 - ease01(death_t / 0.48))
	_node_mat.emission_energy_multiplier = 2.0 + windup_blend * 3.0 + cast_pulse * 4.0 + sin(time * 3.0) * 0.4
	for i in _rings.size():
		_ring_age[i] += delta
		var a := _ring_age[i] / 0.8
		_rings[i].visible = a < 1.0
		if a < 1.0:
			var s := 0.4 + a * 2.6
			_rings[i].scale = Vector3(s, 0.1, s)
			_ring_mats[i].albedo_color.a = 1.0 - a
			_ring_mats[i].emission_energy_multiplier = 2.5 * (1.0 - a)

	# Joints only the ability poses move start from rest each frame.
	_crown.rotation.x = 0.0
	_crown.rotation.z = 0.0
	_crown.position.y = 1.45
	_mast.rotation.z = 0.0
	_mast.position.z = 0.0
	_crown.scale = Vector3.ONE
	for p in _petals:
		p.rotation.x = 0.0
	if time <= 0.0 or dying:
		return

	# A listening tilt, then a little ripple around the three receivers.
	var listen := flourish()
	var beat := time * 3.6
	var bank := move_blend * sin(time * 3.1)
	var wind := windup_blend
	var hit := attack_kick
	var recoil := sin(PI * hit)
	_mast.position.y += 0.035 * move_blend * sin(beat) - 0.095 * wind + 0.085 * hit
	_mast.rotation.z = 0.12 * bank - 0.08 * listen
	_mast.rotation.x += 0.09 * move_blend - 0.17 * wind + 0.24 * hit - 0.095 * recoil
	_mast.position.z = -0.07 * wind + 0.10 * hit - 0.09 * recoil
	_crown.rotation.x = -0.08 * move_blend + 0.13 * listen + 0.12 * hit
	_crown.rotation.z = -0.08 * bank - 0.16 * listen
	_crown.position.y += 0.025 * sin(beat - 0.7) + 0.07 * listen - 0.05 * wind + 0.10 * hit
	var spread := 0.065 - 0.12 * wind + 0.31 * hit
	var flutter := 0.045 + listen * 0.10
	var phase := beat
	var flare := hit * 0.22 + 0.09 * recoil
	var t := cast_t()
	var env := cast_env()
	match cast_key if cast_pulse > 0.0 else "":
		"Q":
			# Uplink: launch the narrow, spinning array up its telescoping neck.
			var launch := ease01(t / 0.23) * env
			var overshoot := sin(PI * clampf(t / 0.42, 0.0, 1.0))
			_mast.position.y += 0.20 * launch + 0.085 * overshoot
			_crown.position.y += 0.21 * ease01(t / 0.29) * env
			_crown.scale = Vector3.ONE * (1.0 - 0.15 * launch)
			spread = lerpf(spread, -0.11, launch)
			flutter = lerpf(flutter, 0.035, launch)
			phase += t * 29.0 * env
			flare += 0.26 * launch
		"W":
			var seconds := t * cast_len
			# An echo may replace the cue while the dishes are returning.
			if act == "harsh" and absf(act_t - seconds) < 0.10:
				_harsh_start = time - seconds
			if absf(time - seconds - _harsh_start) < 0.001:
				# Dissonance: jab at the ally, snap the dishes shut, then
				# let the cables whip past as the mast springs upright.
				var jab := ease01(seconds / 0.075) * (1.0 - ease01((seconds - 0.115) / 0.19))
				var snap := ease01((seconds - 0.025) / 0.07) * (1.0 - ease01((seconds - 0.15) / 0.21))
				var spring := sin(PI * ease01((seconds - 0.22) / 0.18))
				var tilt := 0.61 * jab - 0.105 * spring
				_mast.rotation.x += cos(cast_yaw) * tilt
				_mast.rotation.z -= sin(cast_yaw) * tilt
				_mast.position.y -= 0.12 * jab - 0.05 * spring
				_crown.rotation.x += cos(cast_yaw) * 0.36 * snap
				_crown.rotation.z -= sin(cast_yaw) * 0.36 * snap
				_crown.position.y += 0.15 * snap
				spread = lerpf(spread, -0.15, snap) + 0.17 * spring
				flutter *= 1.0 - snap
				flare += 0.34 * snap + 0.11 * spring
			else:
				# Patch Note: reach sideways, then level the receiver at the ally.
				var reach := ease01(t / 0.24) * env
				var aim := ease01(t / 0.34) * env
				_mast.rotation.z += 0.52 * reach
				_mast.rotation.x += 0.12 * reach
				_mast.position.y += 0.08 * reach
				_crown.rotation.z -= 0.39 * aim
				_crown.rotation.x += 0.30 * aim
				spread = lerpf(spread, 0.34, aim)
				flare += 0.19 * reach
		"E":
			# Feedback: draw back, thrust the horn forward, then kick back.
			var rear := ease01(t / 0.14)
			var blast := ease01((t - 0.14) / 0.17)
			var kick := ease01((t - 0.32) / 0.27)
			_mast.rotation.x += (-0.26 * rear + 0.66 * blast - 0.33 * kick) * env
			_mast.position.z += (0.15 * blast - 0.33 * kick) * env
			_mast.position.y += 0.075 * rear * env
			_crown.rotation.x += 0.39 * blast * env
			_crown.position.y += 0.11 * blast * env
			_crown.scale = Vector3.ONE * (1.0 + (0.37 * blast - 0.17 * kick) * env)
			spread = lerpf(spread, -0.13, blast * env)
			flutter *= 1.0 - blast * env
			flare += 0.32 * blast * env
		"R":
			# Broadcast: the whole array rises, unfurls and pulses twice.
			var up := ease01(t / 0.19) * env
			var open := ease01(t / 0.29) * env
			var wave := sin(t * 16.0)
			_mast.position.y += 0.32 * up
			_mast.rotation.z += 0.16 * wave * up
			_crown.position.y += 0.16 * open
			_crown.scale = Vector3.ONE * (1.0 + (0.48 - 0.10 * wave) * open)
			spread = lerpf(spread, 0.38 + 0.09 * wave, open)
			flare += (0.36 + 0.09 * wave) * up

	# Keep the rim of each dish in its own 120-degree sector.
	for i in _petals.size():
		_petals[i].rotation.x = maxf(-0.15, spread + flutter * sin(phase - TAU * i / 3.0))
	for ring in _rings:
		ring.position.y = _crown.position.y
	# The flags can stream aft and out, but never swing in across the horns.
	var trail := 0.44 * move_blend + 0.14 * recoil
	_flags_l.rotation = Vector3(trail + 0.12 * sin(beat), 0.0, 0.09 + flare + 0.07 * sin(beat))
	_flags_r.rotation = Vector3(trail + 0.13 * sin(beat - 1.1), 0.0, -0.09 - flare - 0.07 * cos(beat))
	_trunk.rotation = Vector3(0.09 * sin(beat - 1.4) + 0.25 * move_blend + flare, 0.18 * bank, 0.08 * cos(beat))


## The generic power-down lowers the entire model, including the hover disc.
## Keep the disc level and let the pod land on its bottom emitter instead.
func _death_extra(d: float) -> void:
	position.y = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	var drop := clampf((d - 0.08) / 0.28, 0.0, 1.0)
	var bounce := sin(PI * clampf((d - 0.36) / 0.20, 0.0, 1.0))
	var sag := ease01((d - 0.31) / 0.35)
	var shudder := sin((d - 0.36) * 31.0) * (1.0 - ease01((d - 0.36) / 0.5)) * drop
	_mast.position.y = lerpf(HOVER, 0.252, drop * drop) + 0.065 * bounce + 0.045 * sag
	_mast.rotation = Vector3(0.85 * sag, 0.0, 0.06 * shudder * death_side)
	_crown.position.y = 1.45 - 0.095 * sag
	_crown.rotation.x = 0.32 * sag - 0.12 * shudder
	_crown.scale = Vector3.ONE * (1.0 - 0.14 * sag)
	for i in _petals.size():
		_petals[i].rotation.x = 0.48 * ease01((d - 0.35 - i * 0.07) / 0.27)
	_flags_l.rotation = Vector3(0.12 * shudder, 0.0, 0.28 * bounce + 0.05 * sag)
	_flags_r.rotation = Vector3(-0.09 * shudder, 0.0, -0.23 * bounce)
	_trunk.rotation = Vector3(0.25 * drop - 0.09 * sag + 0.15 * bounce, 0.0, 0.0)


## A conductor's downbeat, then three petals answering in sequence.
func _entrance_pose(w: float) -> void:
	var t := entrance_t
	var lift := smoothstep(0.13, 0.5, t)
	var float_back := smoothstep(0.48, 0.8, t)
	var pulse := sin((t - 0.54) * TAU * 1.4)
	_mast.position.y += (-0.16 + 0.22 * lift - 0.065 * float_back + 0.03 * pulse) * w
	_mast.rotation.z += (0.24 - 0.52 * lift + 0.12 * float_back + 0.035 * pulse) * w
	_crown.rotation.z += (-0.38 + 0.83 * lift - 0.18 * float_back) * w
	_crown.rotation.x += (0.36 * lift + 0.06 * pulse) * w
	for i in _petals.size():
		var beat := t - 0.065 * i
		var bloom := smoothstep(0.18, 0.46, beat)
		var echo := smoothstep(0.46, 0.66, beat)
		_petals[i].rotation.x = lerpf(_petals[i].rotation.x, -0.15 + 0.71 * bloom - 0.19 * echo + 0.06 * sin(beat * 9.0), w)
	_flags_l.rotation.z += 0.43 * lift * w
	_flags_r.rotation.z -= 0.43 * lift * w
