extends "res://entities/models/cinder.gd"
## Lava Panther, a skin for Cinder: a cat of black glass, molten inside.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _ears: Array[Node3D] = []  ## Her ears, left then right: they turn and fold back.
var _ruff_l: Node3D  ## The glass splinters on her left shoulder: hackles, they rise.
var _ruff_r: Node3D  ## The same on her right shoulder.
var _tail: Array[Node3D] = []  ## Her tail, four joints from root to tip.


func _build() -> void:
	super()
	_ears.append(pivot(Vector3(0.094, 0.15, -0.035), head))
	_ears.append(pivot(Vector3(-0.094, 0.15, -0.035), head))
	_ruff_l = pivot(Vector3(0.17, 0.665, -0.01), torso)
	_ruff_r = pivot(Vector3(-0.17, 0.665, -0.01), torso)
	_tail.append(pivot(Vector3(0, 0.01, -0.11), hips))
	_tail.append(pivot(Vector3(0.07, -0.35, -0.22), _tail[0]))
	_tail.append(pivot(Vector3(0.09, -0.22, -0.05), _tail[1]))
	_tail.append(pivot(Vector3(0.13, -0.11, -0.06), _tail[2]))
	acts_recall = true
	motion_style({
		"breath_rate": 1.85, "breath": 0.55, "sway_rate": 1.2, "sway": 0.4,
		"fidget": "tilt", "fidget_every": 8.2, "fidget_len": 1.0,
		"bounce": 0.12, "hip_roll": 0.18, "swagger": 1.3, "nod": -0.15, "crouch": 0.08,
		"atk_lean": 0.5, "atk_twist": 0.4, "atk_follow": 6.2,
		"cast_snap": 3.6, "cast_accent": "lean", "cast_amp": 1.1,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var hit := maxf(maxf(attack_kick, windup_blend), cast_env() if cast_pulse > 0.0 else 0.0)
	var calm := 1.0 - ease01(hit * 4.0)
	var air := sin(time * 1.85)
	var pace := gait_wave()
	var rake := ease01(1.7 * flourish())
	var inspect := smoothstep(0.36, 0.69, flourish_t())
	var drag := rake * (1.0 - inspect)
	var peek := rake * inspect
	var pitch := 1.23 - 0.08 * air + 0.11 * move_blend + 0.55 * drag - 0.46 * peek
	var twist := -0.27 * pace + 0.09 * sin(time * 1.2) - 0.23 * drag
	torso.rotation = torso.rotation.lerp(Vector3(pitch, twist, 0.13 * pace - 0.12 * drag), calm)
	torso.position.y *= 1.0 - calm
	head.rotation = head.rotation.lerp(Vector3(0.19 - pitch + 0.34 * peek, -twist * 0.74 + 0.47 * peek, -0.16 * peek), calm)
	_arm(arm_l, Vector3(-pitch - 0.27 - 0.43 * pace, 0, 0.22), calm)
	_arm(arm_r, Vector3(-pitch + 0.12 + 0.43 * pace, 0, -0.24), calm)
	# Rake outward, then roll the hot edge up under her eyes.
	_paw(arm_l, lerpf(-0.32, 0.43, smoothstep(0.14, 0.47, flourish_t())), drag * calm)
	_arm(arm_l, Vector3(-2.36, 0.12, 0.33), peek * calm)
	_seam_mat.emission_energy_multiplier = lerpf(_seam_mat.emission_energy_multiplier, 2.6 + 1.8 * air + 2.0 * rake, calm)
	_blade_mat.emission_energy_multiplier += 5.5 * peek
	var shoulder := 0.38 * cos(gait_phase) * move_blend
	_ruff_l.rotation = Vector3(-0.23 - shoulder - 0.38 * hit, 0, 0.19 + 0.18 * drag)
	_ruff_r.rotation = Vector3(-0.23 + shoulder - 0.38 * hit, 0, -0.19 - 0.18 * drag)
	_ears[0].rotation = Vector3(-0.54 * hit, 0.24 * air, 0.2 * rake)
	_ears[1].rotation = Vector3(-0.62 * hit, -0.23 * sin(time * 1.85 - 0.6), -0.13 * rake)
	for i in _tail.size():
		var lash := lerpf(sin(time * 1.62 - i * 0.64), sin(gait_phase - i * 0.74), move_blend)
		var trail := 0.58 + 0.42 * move_blend + 0.36 * hit
		_tail[i].rotation = Vector3(trail if i == 0 else 0.14 * cos(time * 1.62 - i * 0.6),
				((0.91 - 0.42 * move_blend) * lash + 0.42) if i == 0 else 0.42 * lash, 0.15 * lash)


# The arm hangs from the pitched chest. Keep its claw aimed at the
# ground as the shoulder sweeps over the cut.
func _paw(arm: Node3D, sweep: float, weight: float) -> void:
	if weight <= 0.0:
		return
	var down := torso.quaternion.inverse() * Quaternion(Vector3.BACK, sweep)
	arm.quaternion = arm.quaternion.slerp(down, weight).normalized()


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var split: Node3D = props["crack"]
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	split.visible = w > 0.0
	if w <= 0.0:
		split.transform = Transform3D.IDENTITY
		return
	var t := recall_t
	var left := recall_left
	var first := smoothstep(0.23, 0.58, t)
	var second := smoothstep(0.88, 1.28, t)
	var strike_l := smoothstep(0.04, 0.27, t) * (1.0 - smoothstep(0.54, 0.8, t))
	var strike_r := smoothstep(0.65, 0.94, t) * (1.0 - smoothstep(1.24, 1.56, t))
	var strike := strike_l + strike_r
	var lap := clampf((t - 1.65) / maxf(0.5, t + left - 3.85), 0.0, 1.0)
	var angle := TAU * lap
	var stalk := smoothstep(1.37, 1.88, t) * smoothstep(1.79, 2.28, left)
	var step_wave := sin(angle * 3.0) * stalk
	var dive := 1.0 - smoothstep(1.12, 2.05, left)
	var sink := 1.0 - smoothstep(0.47, 1.68, left)
	var seal := 1.0 - smoothstep(0.22, 0.68, left)
	var line := 1.0 - smoothstep(0.0, 0.38, left)
	var opening := 0.42 * first + 0.58 * second
	var width := opening * (1.0 + 0.1 * sin(t * 6.0) + 1.35 * dive)
	split.visible = opening > 0.0
	split.position = Vector3(0.24 * (first - second), 0.005 + 0.92 * line, 0.0) * w
	split.scale = Vector3(0.52 * first + 0.48 * second, 1.0 - 0.76 * seal, lerpf(width, 0.21, seal)) * w + Vector3.ONE * 0.001
	var track := Vector3(sin(angle), 0, -cos(angle)) * (0.58 + 0.08 * stalk)
	track.z += 0.57 * dive
	track.y = 0.95 - 0.035 * absf(step_wave) - 0.06 * strike - 1.85 * sink
	hips.position = hips.position.lerp(track, w)
	hips.quaternion = hips.quaternion.slerp(Quaternion(Vector3.UP, PI * 0.5 * stalk - angle), w).normalized()
	hips.scale = Vector3.ONE * (1.0 - 0.55 * sink * w)
	hips.visible = sink * w < 0.97
	if fx != null:
		fx.visible = sink * w < 0.28
	var pitch := 1.24 + 0.51 * strike + 1.54 * dive
	torso.position.y *= 1.0 - w
	torso.rotation = torso.rotation.lerp(Vector3(pitch, -0.19 * step_wave, 0.1 * step_wave), w)
	head.rotation = head.rotation.lerp(Vector3(0.54 - pitch + 2.35 * dive, 0.41 * (strike_l - strike_r) - 0.58 * stalk, 0), w)
	_arm(arm_l, Vector3(-pitch - 0.24 - 0.42 * step_wave + 0.93 * strike_r, 0, 0.32 - 0.24 * dive), w)
	_arm(arm_r, Vector3(-pitch - 0.24 + 0.42 * step_wave + 0.93 * strike_l, 0, -0.32 + 0.24 * dive), w)
	_paw(arm_l, -0.42 + 0.83 * first, w * strike_l)
	_paw(arm_r, 0.42 - 0.83 * second, w * strike_r)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.48 * step_wave + 0.22 * strike - 0.85 * dive, 0, 0.26 * strike), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.48 * step_wave - 0.22 * strike - 0.85 * dive, 0, -0.26 * strike), w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.11 * maxf(0.0, -cos(angle * 3.0)) * stalk, w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.11 * maxf(0.0, cos(angle * 3.0)) * stalk, w)
	for i in _tail.size():
		var flick := sin(t * 3.9 - i * 0.85)
		var curl := Vector3(1.06 + 1.48 * dive, 0.58 + 0.5 * flick, 0) if i == 0 else Vector3(0.18 * flick, 0.32 * flick, 0)
		_tail[i].rotation = _tail[i].rotation.lerp(curl, w)
	_seam_mat.emission_energy_multiplier += w * (4.0 * opening + 3.0 * strike)


func _death_extra(d: float) -> void:
	# One last stride decelerates to a stop. Keep the planted paw under
	# her weight, then let the shoulders drop a notch after she locks.
	position.y = 0.0
	rotation = Vector3.ZERO
	var reach := 1.0 - pow(1.0 - clampf(d / 0.67, 0.0, 1.0), 2.0)
	var land := smoothstep(0.74, 0.85, d)
	var ring := sin(PI * clampf((d - 0.85) / 0.09, 0.0, 1.0))
	var split := 0.44 * reach + 0.1 * land
	var pitch := 1.22 + 0.23 * reach + 0.18 * land - 0.035 * ring
	hips.position = Vector3(0.08 * reach, hip_height * cos(split) + 0.055 * sin(split), hip_height * sin(split))
	hips.rotation = Vector3.ZERO
	leg_r.rotation = Vector3(split, 0, 0)
	leg_l.rotation = Vector3(-split, 0, 0)
	leg_l.position.y = 0.15 * sin(PI * reach) + 0.11 * sin(split)
	leg_r.position.y = 0.0
	torso.position.y = 0.0
	torso.rotation = Vector3(pitch, 0.25 * reach, -0.12 * reach)
	head.rotation = Vector3(0.19 - pitch + 0.29 * land, -0.31 * reach, 0.14 * reach)
	arm_l.rotation = Vector3(-pitch + 0.62 * reach, 0, 0.3)
	arm_r.rotation = Vector3(-pitch - 0.58 * reach + 0.24 * land, 0, -0.24)
	_ruff_l.rotation = Vector3(-0.5 + 0.61 * land, 0, 0.3)
	_ruff_r.rotation = Vector3(-0.4 + 0.59 * land, 0, -0.3)
	for ear in _ears:
		ear.rotation = Vector3(-0.7 * reach - 0.22 * land, 0, 0)
	for i in _tail.size():
		var stop := smoothstep(0.05 * i, 0.68 + 0.05 * i, d)
		_tail[i].rotation = Vector3(0.76 - 0.85 * stop if i == 0 else -0.06 * land, -0.52 * stop, 0)
	_heel_mat.emission_energy_multiplier = 1.0 - smoothstep(0.0, 0.22, d)
	_blade_mat.emission_energy_multiplier = 2.6 * (1.0 - smoothstep(0.13, 0.42, d))
	_seam_mat.emission_energy_multiplier = 3.0 * (1.0 - smoothstep(0.32, 0.71, d))
	_visor_mat.emission_energy_multiplier = 3.5 * (1.0 - smoothstep(0.65, 0.83, d))


func on_revive() -> void:
	super()
	hips.visible = true
	hips.scale = Vector3.ONE
	if fx != null:
		fx.visible = true
	var split: Node3D = props["crack"]
	split.visible = false
	split.transform = Transform3D.IDENTITY
