extends "res://entities/models/airlock.gd"
## Moon Gate, a skin for Airlock: pivots of its own. The mesh hangs on them
## (tools/voyager_meshes/skins/airlock_moon_gate.py). The door ring and its
## panels (`_ring`, `_panels`) hold nothing here: the gate does not turn.

## How wide the fans stand when they are only blades (scale.z; 1 is wide open).
const FAN_SHUT := 0.075

## The round stone gate on its back. Everything on it moves with it.
var _gate: Node3D
## The full moon in the opening. position.y lets it rise and set, position.x
## carries it behind the stone.
var _moon: Node3D
## The dark of the moon, a night-blue disc that waits out of sight behind the
## stone at its right (-X). position.x 0.0 covers the moon whole; on the way
## there it wanes to a thin line.
var _shade: Node3D
var _branch: Node3D  ## The plum branch across the opening, rooted at the lower left (-X). rotation.z sways it.
## Two hanging lanterns in team light. rotation.x and rotation.z swing them.
var _lantern_l: Node3D
var _lantern_r: Node3D
## The sleeves: the upper half hangs under the forearm, the hem on the lower
## joint. rotation.x swings them along the arm's own front and back.
var _sleeve_l: Node3D
var _sleeve_l2: Node3D
var _sleeve_r: Node3D
var _sleeve_r2: Node3D
## The pleated leaf of each fan, on the blade. scale.z opens it: FAN_SHUT to 1.
var _fan_l: Node3D
var _fan_r: Node3D


func _build() -> void:
	super()
	_gate = pivot(Vector3(0, 0.5, -0.17), torso)
	_moon = pivot(Vector3(0.03, 0.05, -0.012), _gate)
	_shade = pivot(Vector3(-0.21, 0, -0.012), _moon)
	_branch = pivot(Vector3(-0.27, -0.24, -0.062), _gate)
	_lantern_l = pivot(Vector3(0.375, -0.10, -0.03), _gate)
	_lantern_r = pivot(Vector3(-0.375, -0.10, -0.03), _gate)
	_sleeve_l = pivot(Vector3(0.01, -0.34, -0.06), arm_l)
	_sleeve_l2 = pivot(Vector3(0, -0.16, -0.07), _sleeve_l)
	_sleeve_r = pivot(Vector3(-0.01, -0.34, -0.06), arm_r)
	_sleeve_r2 = pivot(Vector3(0, -0.16, -0.07), _sleeve_r)
	_fan_l = pivot(Vector3(0.066, 0.05, -0.07), _blades[0])
	_fan_r = pivot(Vector3(-0.066, 0.05, -0.07), _blades[1])
	acts_recall = true
	stride = 0.26
	foot_lift = 0.027
	lean = 0.025
	motion_style({
		"breath_rate": 1.65, "breath": 0.35, "sway_rate": 0.85, "sway": 0.18,
		"fidget": "nod", "fidget_every": 7.2, "fidget_len": 1.6,
		"swagger": 0.08, "atk_follow": 4.6, "cast_snap": 2.55,
		"cast_accent": "brace", "cast_amp": 0.28,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_shade.scale = Vector3.ONE * 0.001
	_shade.position.x = -0.21
	_fan_l.scale.z = FAN_SHUT
	_fan_r.scale.z = FAN_SHUT
	_blades[0].rotation = Vector3.ZERO
	_blades[1].rotation = Vector3.ZERO
	var walk := minf(stride_scale, 1.0)
	var free := (1.0 - ease01(2.0 * maxf(windup_blend, attack_kick))) * (1.0 - cast_env())
	var breath := sin(time * 1.65)
	var drift := sin(time * 0.85)
	var step := walk * sin(gait_phase - 0.55)
	var u := flourish_t()
	var lift := ease01(flourish() * 2.0)
	var flick := smoothstep(0.66, 0.73, u) - smoothstep(0.73, 0.86, u)
	var spread := smoothstep(0.12, 0.56, u) - smoothstep(0.68, 0.75, u)
	# Two closed fans cross below the cuffs. One sweeps up across the mask,
	# then snaps shut before the wrist comes back down.
	hips.position.x += (0.03 * drift * (1.0 - walk) - 0.034 * lift) * free
	torso.rotation = torso.rotation.lerp(Vector3(0.012 * breath + 0.025 * walk,
			0.09 * drift + 0.13 * lift, -0.026 * drift + 0.035 * step), free)
	head.rotation = head.rotation.lerp(Vector3(0.045 - 0.10 * lift, -0.16 * drift - 0.16 * lift,
			0.06 * lift - 0.032 * step), free if not stunned else 0.0)
	_arm(arm_l, Vector3(-0.62 - 0.035 * breath - 0.10 * step, 0.0, -0.29 + 0.09 * walk), free)
	_arm(arm_r, Vector3(-0.45 - 0.026 * breath + 0.10 * step, 0.0, 0.29 - 0.09 * walk), free)
	_turn_arm(arm_l, Basis.from_euler(Vector3(-0.83 - 0.19 * flick, 0.0, 0.49)), lift * free)
	var veil := Basis(Vector3.BACK, -2.35 - 0.34 * flick) * Basis(Vector3.UP, -1.57)
	_blades[0].basis = Basis.IDENTITY.slerp(arm_l.basis.orthonormalized().inverse() * veil, lift * free)
	_fan_l.scale.z = lerpf(FAN_SHUT, 1.0, spread * lift * free)
	var toss := attack_kick + cast_env() * sin(PI * cast_t())
	_cloth(0.46 * walk + 0.24 * toss, step, lift, 1.0)
	_branch.rotation.z = 0.046 * sin(time * 1.8) + 0.064 * walk * sin(gait_phase - 1.1) - 0.10 * toss
	_lantern_l.rotation = Vector3(0.29 * walk + 0.16 * toss, 0, 0.16 * sin(time * 2.15) + 0.13 * step)
	_lantern_r.rotation = Vector3(0.26 * walk + 0.17 * toss, 0, 0.14 * sin(time * 2.15 - 0.9) + 0.13 * step)
	_moon.position.y = 0.05 + 0.023 * sin(time * 1.2)


func _turn_arm(joint: Node3D, target: Basis, w: float) -> void:
	joint.basis = joint.basis.orthonormalized().slerp(target, w)


func _cloth(trail: float, step: float, lift: float, w: float) -> void:
	var ripple := 0.06 * sin(time * 2.7)
	_sleeve_l.rotation.x = lerpf(_sleeve_l.rotation.x, 0.21 + trail + 0.18 * step + 0.22 * lift, w)
	_sleeve_r.rotation.x = lerpf(_sleeve_r.rotation.x, 0.16 + trail - 0.18 * step, w)
	_sleeve_l2.rotation.x = lerpf(_sleeve_l2.rotation.x, ripple + 0.32 * trail + 0.12 * step, w)
	_sleeve_r2.rotation.x = lerpf(_sleeve_r2.rotation.x, -ripple + 0.32 * trail - 0.12 * step, w)


func _recall_pose(w: float) -> void:
	if not props.has("gate"):
		return
	var door: Node3D = props["gate"]
	var disc: Node3D = props["gate/moon"]
	hips.scale = Vector3.ONE
	hips.visible = true
	if fx != null:
		fx.visible = true
	door.visible = w > 0.0
	if w <= 0.0:
		door.transform = Transform3D.IDENTITY
		disc.position.x = 0.0
		disc.scale = Vector3.ONE
		return
	var t := recall_t
	var bow := smoothstep(0.0, 0.72, t) - smoothstep(0.95, 1.68, t)
	var rise := smoothstep(0.12, 1.54, t)
	var open := smoothstep(1.17, 2.22, t)
	var back := smoothstep(2.22, 4.42, t)
	var close := smoothstep(0.0, 1.5, 1.5 - recall_left)
	var leave := smoothstep(0.25, 0.76, close)
	var flutter := sin(t * 3.3) * open
	door.position.z = -0.54 + 0.39 * back
	door.rotation.x = -0.96 * (1.0 - rise) - 0.23 * rise
	door.scale = Vector3.ONE * maxf(0.001, w * rise)
	disc.position.x = 0.74 * (1.0 - close)
	disc.scale.x = lerpf(0.001, 1.0, close)
	# Step down the garden path, becoming small enough to fit inside the
	# painted opening. Keep the figure just in front of the night sky.
	var size := (1.0 - 0.56 * back) * (1.0 - leave)
	var steps := TAU * 2.0 * clampf((t - 2.22) / 2.2, 0.0, 1.0)
	var foot := sin(steps)
	var rock := foot * foot
	hips.scale = Vector3.ONE * maxf(0.001, lerpf(1.0, size, w))
	hips.position = hips.position.lerp(Vector3(0.052 * foot, hip_height * size + 0.46 * back
			+ 0.018 * rock + 0.48 * leave, 0.12 * bow + 0.26 * open - 0.47 * back), w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.23 * foot, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.23 * foot, w)
	leg_l.position.y = lerpf(leg_l.position.y, 0.08 * maxf(foot, 0.0), w)
	leg_r.position.y = lerpf(leg_r.position.y, 0.08 * maxf(-foot, 0.0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.88 * bow, 0.11 * flutter, -0.04 * foot), w)
	head.rotation = head.rotation.lerp(Vector3(0.26 * bow + 0.16 * close, -0.21 * flutter, 0), w)
	for side in 2:
		var sign_x := 1.0 if side == 0 else -1.0
		var arm := arm_l if side == 0 else arm_r
		var fan := _fan_l if side == 0 else _fan_r
		var arc := -0.29 + open * (1.44 - 0.21 * back + 0.07 * flutter) + 0.42 * close
		var salute := Basis(Vector3.RIGHT, -0.60 - 0.94 * bow + 0.48 * open) * Basis(Vector3.BACK, sign_x * arc)
		_turn_arm(arm, salute * Basis(Vector3.UP, sign_x * 1.53 * open), w)
		_turn_arm(_blades[side], Basis.IDENTITY, w)
		fan.scale.z = lerpf(fan.scale.z, lerpf(FAN_SHUT, 1.0, smoothstep(1.52 + 0.14 * side, 2.25 + 0.14 * side, t)), w)
	_cloth(0.28 * bow - 0.22 * back, foot, 0.0, w)
	hips.visible = leave * w < 0.99
	if fx != null:
		fx.visible = back * w < 0.65


func _death_extra(d: float) -> void:
	# Keep the root upright so the garden flowers have a fixed floor.
	rotation.x = 0.0
	position.y = 0.0
	var gather := smoothstep(0.0, 0.24, d)
	var knees := smoothstep(0.09, 0.49, d)
	var sit := smoothstep(0.42, 0.66, d)
	var bow := smoothstep(0.56, 0.91, d)
	var fold := smoothstep(0.18, 0.38, d)
	var sway := sin(PI * knees)
	var pitch := 0.23 * knees - 0.14 * sit + 1.59 * bow
	var drop := 0.53 * knees + 0.29 * sit
	hips.position.y += hip_height * 0.45 * ease01(d / 0.4)
	hips.position = hips.position.lerp(Vector3(0, hip_height - drop, 0.29 * knees - 0.33 * sit), gather)
	torso.rotation = Vector3(pitch, torso.rotation.y * (1.0 - gather), 0.08 * sway)
	head.rotation = Vector3(0.29 * gather + 0.19 * bow, head.rotation.y * (1.0 - gather), 0)
	# The raised leg driver bends the shin. Trail the boots behind the knees.
	leg_l.position.y = 0.05 * knees
	leg_r.position.y = leg_l.position.y
	leg_l.rotation.x = 0.49 * knees + 0.34 * sit
	leg_r.rotation.x = leg_l.rotation.x
	var reach := -0.54 - 0.82 * knees - 0.12 * sit
	var out := -0.28 + 1.06 * gather + 0.18 * bow
	for side in 2:
		var s := 1.0 if side == 0 else -1.0
		var arm := arm_l if side == 0 else arm_r
		var fan := _fan_l if side == 0 else _fan_r
		var lay := Basis(Vector3.RIGHT, reach - pitch) * Basis(Vector3.BACK, s * out)
		_turn_arm(arm, lay * Basis(Vector3.UP, s * 1.1 * (1.0 - fold) * gather), gather)
		_turn_arm(_blades[side], Basis.IDENTITY, gather)
		fan.scale.z = lerpf(fan.scale.z, FAN_SHUT + 0.86 * (1.0 - fold), gather)
	_shade.scale = Vector3.ONE * maxf(0.001, smoothstep(0.0, 0.12, d))
	_shade.position.x = lerpf(-0.21, -0.011, smoothstep(0.04, 0.8, d))
	_moon.position.y = lerpf(_moon.position.y, 0.02, knees)
	_branch.rotation.z = lerpf(_branch.rotation.z, -0.14 * sway, knees)
	_lantern_l.rotation = _lantern_l.rotation.lerp(Vector3(-pitch, 0, 0.35 * sway), knees)
	_lantern_r.rotation = _lantern_r.rotation.lerp(Vector3(-pitch, 0, -0.26 * sway), knees)
	_sleeve_l.rotation.x = lerpf(_sleeve_l.rotation.x, 0.12, knees)
	_sleeve_r.rotation.x = lerpf(_sleeve_r.rotation.x, 0.12, knees)
	_sleeve_l2.rotation.x *= 1.0 - knees
	_sleeve_r2.rotation.x *= 1.0 - knees
	_petals(d)


# The back branch is a single mesh. Borrow three complete blossoms from
# the gate prop, identified by their centers in the prop's local plane.
const FLOWERS := [Vector3(0.28, 1.62, 0.155), Vector3(0.40, 1.74, 0.155), Vector3(0.50, 1.50, 0.155)]
const LAND := [Vector3(-0.74, 0.026, 0.72), Vector3(0.54, 0.026, 1.05), Vector3(-0.19, 0.026, 1.14)]


func _petals(d: float) -> void:
	if not props.has("gate"):
		return
	var door: Node3D = props["gate"]
	if not door.has_meta(&"falling_plum"):
		if d < 0.32:
			return
		var pieces: Dictionary = {}
		for part_node in door.get_children():
			part_node.visible = false
			for i in FLOWERS.size():
				if part_node.position.distance_to(FLOWERS[i]) < 0.034:
					pieces[part_node] = [part_node.transform, i]
		door.set_meta(&"falling_plum", pieces)
	var flowers: Dictionary = door.get_meta(&"falling_plum")
	door.visible = d >= 0.0
	for part_node: Node3D in flowers:
		var rest: Transform3D = flowers[part_node][0]
		if d < 0.0:
			part_node.transform = rest
			continue
		var i: int = flowers[part_node][1]
		var t := clampf((d - 0.32 - i * 0.085) / 0.48, 0.0, 1.0)
		part_node.visible = t > 0.0
		var start := Vector3(-0.14 + i * 0.13, 1.46 - i * 0.18, -0.02)
		var center := start.lerp(LAND[i], t)
		center.x += 0.12 * sin(TAU * t) * (1.0 if i != 1 else -1.0)
		center.y += 0.19 * sin(PI * t)
		var spin := Basis(Vector3.UP, 4.0 * t + i) * Basis(Vector3.RIGHT, -PI * 0.5 * t)
		var size := 1.85 * maxf(0.001, smoothstep(0.0, 0.16, t))
		part_node.transform = Transform3D(spin.scaled(Vector3.ONE * size), center) * Transform3D(rest.basis, rest.origin - FLOWERS[i])
	if d < 0.0:
		for child in door.get_children():
			child.visible = true
		door.remove_meta(&"falling_plum")


func on_revive() -> void:
	super()
	_petals(-1.0)
	_shade.scale = Vector3.ONE * 0.001
	_shade.position.x = -0.21
