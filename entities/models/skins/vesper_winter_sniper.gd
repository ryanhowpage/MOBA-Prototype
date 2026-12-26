extends "res://entities/models/vesper.gd"
## Winter Sniper, a skin for Vesper: a fox mask, a birch cloak and a tail.
## Pivots of its own, for the animators:
##   _ear_l, _ear_r   the fox ears: rotation.x lays them back, y turns them
##   _cape, _cape_low the cloak and its lower half: rotation.x lifts it behind
##   _tail[0..3]      the tail from root to tip, each on the one before
##   _icicles         the ice under the barrel, on _gun

const TAIL := [Vector3(0, -0.02, -0.15), Vector3(0, -0.07, -0.15), Vector3(0, -0.03, -0.17), Vector3(0, 0.03, -0.17)]

var _ear_l: Node3D
var _ear_r: Node3D
var _cape: Node3D
var _cape_low: Node3D
var _icicles: Node3D
var _tail: Array[Node3D] = []


func _build() -> void:
	super()
	_ear_l = pivot(Vector3(0.098, 0.17, -0.03), head)
	_ear_r = pivot(Vector3(-0.098, 0.17, -0.03), head)
	_cape = pivot(Vector3(0, 0.66, -0.13), torso)
	_cape_low = pivot(Vector3(0, -0.36, -0.1), _cape)
	_icicles = pivot(Vector3(0, -0.06, 1.2), _gun)
	var on: Node3D = hips
	for at: Vector3 in TAIL:
		on = pivot(at, on)
		_tail.append(on)
	acts_recall = true
	death_style = "kneel"
	stride = 0.43
	foot_lift = 0.19
	motion_style({
		"breath_rate": 1.35, "breath": 0.35, "sway": 0.0,
		"fidget": "sigh", "fidget_every": 7.0, "fidget_len": 1.2,
		"bounce": 0.14, "swagger": 0.34, "nod": -0.4, "crouch": 0.65,
		"atk_recoil": 1.0, "atk_follow": 2.6,
		"cast_snap": 1.8, "cast_accent": "recoil", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_tuck(0.0)
	var run := move_blend * (1.0 - ease01(_kneel))
	var action := maxf(cast_env(), maxf(attack_kick, windup_blend))
	var quiet := 1.0 - smoothstep(0.0, 0.75, action)
	var breath := sin(1.35 * time)
	var listen := smoothstep(0.82, 0.99, sin(time * 1.81 - 1.3))
	var f := flourish()
	var u := flourish_t()
	var hit := sin(PI * attack_kick) + cast_env() * sin(PI * cast_t())
	# Low over the front knee. On the move the stock tucks under her arm
	# and the muzzle crosses to the far shoulder, clear of the high steps.
	if quiet > 0.0:
		var rest := ease01(_kneel)
		hips.position.x -= 0.065 * rest * quiet
		torso.rotation += quiet * Vector3((0.16 + 0.018 * breath) * rest + 0.22 * run - 0.21 * f,
				-0.29 * rest - 0.18 * run, 0.11 * rest - 0.12 * f)
		head.rotation += quiet * Vector3(-0.16 * rest - 0.21 * run + 0.23 * f,
				0.29 * rest + 0.15 * run + 0.31 * f, 0.13 * rest - 0.33 * f)
		_gun.position += quiet * Vector3(-0.045 * rest - 0.08 * run, 0.038 * rest - 0.15 * run - 0.12 * f, -0.08 * run)
		_gun.rotation += quiet * Vector3(-0.25 * rest - 0.51 * run + 0.15 * f,
				0.29 * rest + 0.64 * run, -0.12 * rest - 0.45 * run)
		hold_gun()
		if f > 0.0:
			# Warm the glove at the mask, then brush across the front lens.
			var wipe := smoothstep(0.45, 0.71, u)
			var lens := _gun.transform * Vector3(0.15 - 0.26 * wipe, 0.14, 0.22)
			var glove := Vector3(0.13, 0.77, 0.31).lerp(lens, smoothstep(0.33, 0.51, u))
			var weight := smoothstep(0.0, 0.68, f) * quiet
			var shoulder := glove + (SHOULDER - glove).normalized() * REACH_L
			arm_l.position = arm_l.position.lerp(shoulder, weight)
			reach_for(arm_l, glove, weight)
	_ear_l.rotation = Vector3(-0.56 * action - 0.43 * run, 0.81 * listen, -0.44 * listen)
	_ear_r.rotation = Vector3(-0.67 * action - 0.56 * run - 0.48 * listen, 0.36 * listen, 0.29 * f)
	_cape.rotation = Vector3(0.09 + 0.54 * run + 0.13 * hit, 0, 0.14 * gait_wave(-0.66))
	_cape_low.rotation = Vector3(0.12 + 0.22 * run + 0.15 * absf(gait_wave(-1.1)), 0, 0.21 * gait_wave(-1.3))
	for i in _tail.size():
		_tail[i].rotation = Vector3(0.09 * run + 0.05 * hit, (0.26 - 0.22 * run) + 0.19 * gait_wave(-0.6 * i) + 0.07 * f, 0)
	_icicles.rotation.x = -_gun.rotation.x * 0.25 + 0.10 * hit


# Draw the legs and tail into the bank as the snow reaches them. The long
# barrel is already below the floor when the drift takes it out of sight.
func _tuck(amount: float) -> void:
	_tail[0].scale = Vector3.ONE * (1.0 - 0.94 * amount)
	leg_l.scale = Vector3.ONE * (1.0 - 0.56 * amount)
	leg_r.scale = leg_l.scale
	_gun.visible = amount < 0.96
	head.scale = Vector3.ONE


# The four pieces of the drift are the crown, nose, back and thin skirt.
# The skirt stays behind and the two smaller clumps slip off the rising cap.
func _drift(amount: float, breath: float, lift: float, spill: float) -> void:
	var snow: Node3D = props["snow"]
	snow.visible = amount > 0.0
	snow.position = Vector3(0, lift, 0)
	snow.scale = Vector3(0.74 + 0.94 * amount, 0.04 + 1.47 * amount + 0.21 * breath, 0.85 + 1.1 * amount)
	var nose: Node3D = snow.get_child(1)
	var back: Node3D = snow.get_child(2)
	var skirt: Node3D = snow.get_child(3)
	var fall := smoothstep(0.23, 1.0, spill)
	nose.position = Vector3(0.05 + 0.14 * spill, 0.02 - 0.14 * (1.0 - amount) - 0.43 * spill, 0.22 + 0.17 * spill)
	back.position = Vector3(-0.14 - 0.15 * fall, 0.01 - 0.49 * fall, -0.3 - 0.12 * fall)
	nose.scale = Vector3(0.28, 0.24, 0.36) * (1.0 - 0.98 * spill)
	back.scale = Vector3(0.26, 0.2, 0.28) * (1.0 - 0.98 * fall)
	skirt.position.y = -0.02 - lift / snow.scale.y
	skirt.scale = Vector3(0.5, 0.09, 0.66) * (1.0 - 0.99 * spill)


func _recall_pose(w: float) -> void:
	if not props.has("snow"):
		return
	if w <= 0.0:
		if props["snow"].visible:
			_drift(0.0, 0.0, 0.0, 0.0)
		return
	var cheek := smoothstep(0.0, 0.45, recall_t) * w
	var down := smoothstep(0.42, 1.66, recall_t) * w
	var cover := smoothstep(1.1, maxf(1.2, recall_t + recall_left - 1.6), recall_t) * w
	var bury := smoothstep(0.45, 0.97, cover)
	var breath := sin(PI * smoothstep(0.0, 0.85, 1.6 - recall_left)) * w
	var lift := 0.78 * smoothstep(0.0, 0.88, 0.88 - recall_left) * w
	var ripple := 0.014 * sin(3.2 * recall_t) * down * (1.0 - bury)
	var rifle := hips.transform * torso.transform * _gun.transform
	hips.position = hips.position.lerp(Vector3(0.075, 0.19 + ripple, -0.31 - 0.09 * bury), down)
	hips.position.y += lift - 0.05 * bury + 0.065 * breath
	hips.rotation = hips.rotation.lerp(Vector3(1.53, 0, 0), down)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(-0.08, 0, 0.21), down)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(0.02, 0, -0.13), down)
	_knee_l.rotation.x *= 1.0 - down
	_knee_r.rotation.x *= 1.0 - down
	_foot_r.rotation.x *= 1.0 - down
	torso.rotation = torso.rotation.lerp(Vector3(0.36, -0.19, 0.17), cheek).lerp(Vector3(-0.09, 0, 0), down)
	head.rotation = head.rotation.lerp(Vector3(-0.22, 0.2, 0.34), cheek).lerp(Vector3(-0.92 + 0.65 * bury, -0.23, 0.21), down)
	_ear_l.rotation = _ear_l.rotation.lerp(Vector3(-1.32, 0.2, -0.29), down)
	_ear_r.rotation = _ear_r.rotation.lerp(Vector3(-1.41, -0.16, 0.25), down)
	_cape.rotation = _cape.rotation.lerp(Vector3(0.08 + 0.19 * bury, 0, 0), down)
	_cape_low.rotation *= 1.0 - down
	for i in _tail.size():
		_tail[i].rotation = _tail[i].rotation.lerp(Vector3(-0.34, 0.21, 0), down)
	var rest := Transform3D(Basis.from_euler(Vector3(0, 0, -0.36)), Vector3(-0.21, 0.32 + ripple - 0.54 * bury + lift, 0.24 - 0.9 * bury))
	_gun.transform = (hips.transform * torso.transform).affine_inverse() * rifle.interpolate_with(rest, down)
	_bipod.rotation.x = lerpf(_bipod.rotation.x, -1.48, down)
	hold_gun()
	_mine.scale *= 1.0 - 0.99 * down
	_mine.visible = _mine.visible and down < 0.95
	_tuck(bury)
	head.scale = Vector3.ONE * (1.0 - 0.93 * bury)
	_drift(cover, breath, lift, smoothstep(0.0, 0.68, 0.68 - recall_left) * w)


func _death_extra(d: float) -> void:
	var set_down := smoothstep(0.02, 0.43, d)
	var roll := smoothstep(0.22, 0.69, d)
	var bank := smoothstep(0.45, 0.94, d)
	var fold := smoothstep(0.86, 0.99, d)
	var sink := smoothstep(0.68, 0.86, d)
	position.y = 0.0
	rotation.x = 0.0
	hips.position = Vector3(-0.06 + 0.17 * roll, 0.52 - 0.22 * roll - 0.19 * sink - 0.06 * fold, -0.27 * roll)
	hips.basis = Basis(Vector3.RIGHT, 1.52 * roll) * Basis(Vector3.UP, -1.34 * roll)
	leg_l.rotation = Vector3(-1.41 + 1.16 * roll, 0, 0)
	leg_r.rotation = Vector3(-0.15 * roll, 0, 0)
	_knee_l.rotation.x = 1.41 - 0.92 * roll
	_knee_r.rotation.x = 1.53 - 1.29 * roll
	_foot_r.rotation.x = 1.2 * (1.0 - roll)
	torso.rotation = Vector3(0.26 + 0.59 * set_down - 0.83 * roll, -0.29 * (1.0 - roll), 0.11 * (1.0 - roll) + 0.16 * (sink - fold))
	head.rotation = Vector3(-0.16 + 0.39 * set_down, 0.28, 0.12 + 0.45 * (roll - fold))
	_ear_l.rotation = Vector3(-1.2 * roll, 0, 0)
	_ear_r.rotation = Vector3(-1.4 * fold, 0, 0.47 * roll - 1.35 * fold)
	_cape.rotation = Vector3(0.1 - 0.46 * roll, 0, 0)
	_cape_low.rotation = Vector3(-0.29 * roll, 0, 0)
	for i in _tail.size():
		_tail[i].rotation = Vector3(-0.23 * roll, 0.26 * (1.0 - roll), 0)
	var rest := Transform3D(Basis.from_euler(Vector3(0, 0.07, 1.44)), Vector3(-0.37, 0.14 - 0.35 * bank, -0.53))
	var held := Transform3D(Basis.from_euler(Vector3(-0.25, 0.29, -0.12)), Vector3(-0.105, 0.59, 0.2))
	_gun.transform = held.interpolate_with((hips.transform * torso.transform).affine_inverse() * rest, set_down)
	_bipod.rotation.x = -1.46 * set_down
	_icicles.rotation.x = 0.06 * (1.0 - set_down)
	hold_gun()
	_arm(arm_l, Vector3(-1.06, 0, -0.28), roll)
	_arm(arm_r, Vector3(-0.82, 0, 0.38), roll)
	_mine.visible = d < 0.6
	_tuck(smoothstep(0.27, 0.93, bank))
	if props.has("snow"):
		_drift(bank, 0.0, 0.0, 0.0)


func on_revive() -> void:
	super()
	if props.has("snow"):
		_drift(0.0, 0.0, 0.0, 0.0)
