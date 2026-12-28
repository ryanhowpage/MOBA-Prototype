extends "res://entities/models/tachyon.gd"
## Clockwork Racer, a skin for Tachyon: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).
## The hand of the chest clock is on the Voyager's own `_dial`, the leather
## coat tails on `_coat`.

var _key: Node3D  ## The big winding key on her back. Turns on rotation.z.
var _cogs: Array[Node3D] = []  ## The three wheels in the chest clock, big, middle, small. Turn on rotation.z (neighbors turn opposite ways).
var _ears: Array[Node3D] = []  ## The cogs on the sides of her helmet, right and left. Turn on rotation.x.
var _goggles: Node3D  ## The goggles. Up on her brow at rotation.x -0.7.
var _pipes: Array[Node3D] = []  ## Three exhaust pipes a side, from the engine up, right and left. They fan out on rotation.z and shake.
var _scarf: Array[Node3D] = []  ## The two ends of the racing scarf, at the back of her neck. Trail on rotation.x (positive is up and back).


func _build() -> void:
	super()
	_key = pivot(Vector3(0, 0.5, -0.27), torso)
	for row in [[0.045, 0.435], [-0.06, 0.5], [-0.035, 0.385]]:
		_cogs.append(pivot(Vector3(row[0], row[1], 0.15), torso))
	_goggles = pivot(Vector3(0, 0.03, 0), head)
	for s in [-1.0, 1.0]:
		_ears.append(pivot(Vector3(0.155 * s, 0.03, -0.02), head))
		_pipes.append(pivot(Vector3(0.13 * s, 0.27, -0.2), torso))
		_scarf.append(pivot(Vector3(0.05 * s, 0.69, -0.13), torso))
	acts_recall = true
	death_style = "back"
	stride = 0.465
	foot_lift = 0.115
	lean = 0.26
	motion_style({
		"breath_rate": 3.3, "breath": 0.16, "sway_rate": 1.9, "sway": 0.18,
		"fidget": "chest", "fidget_every": 6.2, "fidget_len": 1.2, "bounce": 0.05,
		"hip_roll": 0.12, "swagger": 0.74, "nod": 0.0, "tilt": 0.1, "atk_lean": 0.2,
		"atk_twist": -0.4, "atk_recoil": 0.5, "atk_follow": 6.4, "cast_snap": 3.7,
		"cast_accent": "snap", "cast_amp": 0.8,
	})


# Advance through a tooth, then dwell before the next one engages.
func _ratchet(t: float) -> float:
	return floorf(t) + ease01(fposmod(t, 1.0) / 0.62)


func _gears(angle: float) -> void:
	_cogs[0].rotation.z = angle
	_cogs[1].rotation.z = -angle * 12.0 / 9.0
	_cogs[2].rotation.z = angle * 1.5
	_ears[0].rotation.x = angle * 0.74
	_ears[1].rotation.x = -angle * 0.74


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_key.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.5, -0.27))
	if dying:
		return
	var free := 1.0 - maxf(cast_env(), ease01(3.0 * maxf(windup_blend, attack_kick)))
	var rest := idle_weight() * free
	var fast := ease01((move_blend - 0.38) / 0.54)
	var strut := (1.0 - fast) * move_blend * free
	var tick := _ratchet(time * 4.0)
	var beat := cos(PI * tick)
	var bounce := (0.5 - 0.5 * beat) * rest
	var lag := gait_wave(-0.53)
	var f := ease01(2.45 * flourish()) * free
	var u := flourish_t()
	var turns := _ratchet(clampf((u - 0.16) * 5.3, 0.0, 3.0))
	var shiver := sin(71.0 * u) * ease01((u - 0.68) / 0.09) * f
	var reach := f * (1.0 - ease01((u - 0.71) / 0.2))
	var drive := 0.68 * tick
	_gears(drive + 0.48 * sin(TAU * turns) * reach)
	_key.rotation.z = 0.31 * tick + wrapf(TAU * turns, -PI, PI) * reach + 0.21 * shiver
	_goggles.rotation.x = -0.68 * rest * (1.0 - f)
	hips.position.y -= 0.052 * bounce
	hips.position.y = lerpf(hips.position.y, hip_height - 0.065, fast * free)
	torso.rotation.x += 0.08 * bounce - 0.24 * strut + 0.12 * reach
	torso.rotation.y += -1.06 * reach + 0.09 * shiver
	head.rotation.y = lerpf(head.rotation.y, -0.24 * beat + 0.69 * reach, rest)
	head.rotation.x += 0.17 * bounce - 0.21 * reach
	_arm(arm_l, Vector3(-0.48 - 0.86 * lag + 0.21 * bounce, 0, 0.35), free)
	_arm(arm_r, Vector3(-0.62 + 0.86 * lag - 0.21 * bounce, 0, -0.34), free)
	# Turn the pistols about their grips in alternating bursts.
	for i in 2:
		var spin := sin(PI * ease01((fposmod(time + 0.75 * i, 1.5) - 0.19) / 0.94))
		_guns[i].rotation.x += TAU * spin * rest * (1.0 - f)
		var side := -1.0 if i == 0 else 1.0
		var rattle := sin(48.0 * time + i * 1.4) * move_blend + shiver
		_pipes[i].rotation = Vector3(0.09 * rattle, 0, -side * (0.14 * bounce + 0.23 * move_blend + 0.09 * rattle))
		_scarf[i].rotation = Vector3(0.17 * bounce + 0.53 * move_blend + 0.24 * cast_env()
				+ 0.21 * sin(PI * attack_kick), 0.25 * lag, side * 0.16 * rattle)
	_arm(arm_r, Vector3(1.44 + 0.14 * sin(TAU * turns), -0.35, -0.04), reach)
	_arm(arm_l, Vector3(-1.19, 0, 0.68), reach)


var _entry_spin := 0.0
var _gun_turns := Vector2.ZERO
var _key_engaged := false


func _recall_pose(w: float) -> void:
	if time <= 0.0:
		return
	var spring: Node3D = props["spring"]
	spring.visible = false
	spring.transform = Transform3D.IDENTITY
	hips.scale = Vector3.ONE
	_ghost.visible = true
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		_key_engaged = false
		return
	if not _key_engaged:
		_entry_spin = _key.rotation.z
		for i in 2:
			_gun_turns[i] = snappedf(_guns[i].rotation.x - PI * 0.5, TAU)
		_key_engaged = true
	var t := recall_t
	var back := ease01(t / 0.69)
	var plant := sin(PI * back)
	var stow := ease01((t - 0.49) / 0.51)
	var bow := sin(PI * ease01((t - 0.88) / 1.34))
	var load_up := ease01((3.7 - recall_left) / 2.18)
	var launch := ease01((1.0 - recall_left) / 0.61)
	var leave := ease01((0.63 - recall_left) / 0.24)
	var start := load_up * (1.0 - launch)
	var tremor := 0.042 * sin(47.0 * t) * start
	var rewind := -2.8 * t - 1.83 * t * t
	_gears(lerpf(0.68 * _ratchet(time * 4.0), rewind * 1.8, w))
	_dial.rotation.z = lerp_angle(_dial.rotation.z, rewind, w)
	_goggles.rotation.x = lerpf(_goggles.rotation.x, -0.69 * (1.0 - load_up), w)
	hips.position = hips.position.lerp(Vector3(tremor * 0.36, hip_height - 0.22 * start + 0.98 * launch,
			-0.23 * back + 0.19 * launch), w)
	leg_l.rotation = leg_l.rotation.lerp(Vector3(0.56 * plant + 0.77 * start - 0.29 * launch, 0, 0.09), w)
	leg_r.rotation = leg_r.rotation.lerp(Vector3(-0.25 * plant - 0.72 * start + 0.34 * launch, 0, -0.09), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.54 * bow + 0.97 * start - 0.14 * launch, tremor, 0), w)
	head.rotation = head.rotation.lerp(Vector3(0.29 * bow - 0.63 * start - 0.61 * launch, 0, tremor), w)
	_arm(arm_l, Vector3(-0.85 + 0.79 * stow - 1.54 * start - 2.87 * launch, 0, 0.28), w)
	_arm(arm_r, Vector3(-1.18 + 1.1 * stow + 0.61 * start - 0.39 * launch, 0, -0.29), w)
	for i in 2:
		_guns[i].rotation.x = lerpf(_guns[i].rotation.x, _gun_turns[i] + PI * 0.5 - 0.64 * start, w)
		_pipes[i].rotation.z += (tremor * 2.3 + (0.34 if i == 0 else -0.34) * start) * w
		_scarf[i].rotation.x = lerpf(_scarf[i].rotation.x, 0.73 * start - 0.87 * launch, w)
	# Leave the key at shoulder height for a beat while she streaks away.
	var stretch := sin(PI * launch) * w
	hips.scale = Vector3(1.0 - 0.47 * stretch, 1.0 + 0.39 * stretch, 1.0 - 0.47 * stretch) * (1.0 - 0.998 * leave * w)
	var frame := hips.transform * torso.transform
	# Anchor the first turn at entry. A changing shortest arc reverses
	# the key midway through the blend when the ratchet passes PI.
	var target := rewind + 28.0 * launch
	var spin := lerpf(_entry_spin, snappedf(_entry_spin, TAU) + target, w)
	if not recalling:
		spin = lerp_angle(target, _key.rotation.z, 1.0 - w)
	var free_key := ease01(launch * 2.0) * w
	var away := ease01((0.34 - recall_left) / 0.29)
	var suspended := Vector3(0, 1.64 + 0.62 * away, -0.4)
	_key.rotation.z = spin
	if free_key > 0.0:
		var world_key := frame * _key.transform
		world_key.origin = world_key.origin.lerp(suspended, free_key)
		world_key.basis = world_key.basis.orthonormalized().slerp(Basis(Vector3.BACK, spin), free_key)
		world_key.basis = world_key.basis.scaled(Vector3.ONE * (1.0 - 0.998 * away * free_key))
		_key.transform = frame.affine_inverse() * world_key
	_ghost.visible = leave * w < 0.5
	if fx != null:
		fx.visible = _ghost.visible


func _death_extra(d: float) -> void:
	# The last stride advances by two teeth of the escapement and jams.
	var pop := ease01(d / 0.25)
	var glance := ease01((d - 0.07) / 0.16)
	var tick := ease01((d - 0.24) / 0.09)
	var tock := ease01((d - 0.39) / 0.14)
	var fall := ease01((d - 0.61) / 0.26)
	var knock := sin(PI * ease01((d - 0.87) / 0.1))
	var last := ease01((d - 0.89) / 0.11)
	rotation = Vector3(0, 0, 1.56 * fall - 0.075 * knock)
	position.y = 0.27 * fall
	hips.position = Vector3(0.11 * tock, hip_height, 0)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(-0.41 * tick - 0.56 * tock, 0, 0.13)
	leg_r.rotation = Vector3(0, 0, 0)
	torso.rotation = Vector3(0.16 * glance, -0.18 * tick, 0)
	head.rotation = Vector3(0.53 * glance - 0.3 * tock, 0.61 * glance, 0)
	arm_l.rotation = Vector3(-0.86 + 1.35 * tick, 0, 0.37)
	arm_r.rotation = Vector3(-0.53 - 0.51 * tick - 0.47 * tock, 0.19, -0.08)
	_goggles.rotation.x = -0.67 * glance
	_key.rotation.z = 0.74 * tick + 0.49 * tock + PI * 0.5 * last
	_gears(1.62 * pop + 0.73 * tick + 0.47 * tock)
	_dial.rotation.z = tick + 0.5 * tock
	_ticks.visible = false
	_ghost.visible = false
	for i in 2:
		_pipes[i].rotation = Vector3(0.17 * knock, 0, (0.21 if i == 0 else -0.21) * pop - (0.68 * fall if i == 0 else 0.0))
		_scarf[i].rotation = Vector3(0.46 * tick, 0, -0.67 * fall + 0.18 * knock)
		_coat[i].rotation.x = 0.18 + 0.31 * tock
	# Keep the loose spring on the floor as the rigid toy falls sideways.
	var spring: Node3D = props["spring"]
	var hop := sin(PI * ease01((d - 0.25) / 0.2))
	var squash := sin(PI * ease01((d - 0.21) / 0.09))
	var place := Vector3(0.62 * pop + 0.13 * tick, 1.39 * (1.0 - pop) + 0.42 * sin(PI * pop) + 0.25 * hop, 0.17 + 0.45 * pop)
	var size := Vector3(1, 0.95 + 0.42 * hop - 0.61 * squash, 1) * maxf(0.001, ease01(d / 0.07))
	var ground := Transform3D(Basis(Vector3.BACK, TAU * pop + 0.34 * hop) * Basis.from_scale(size), place)
	spring.visible = true
	spring.transform = Transform3D(basis, Vector3.UP * position.y).affine_inverse() * ground


func on_revive() -> void:
	super()
	_recall_pose(0.0)
