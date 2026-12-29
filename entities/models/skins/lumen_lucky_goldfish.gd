extends "res://entities/models/lumen.gd"
## Lucky Goldfish, a skin for Lumen: the drone swims. Its tail sways slowly at
## rest and beats faster on the move, the body wags a little the other way, and
## the mouth opens and closes. The side fins hang on the vanes' pivots
## (_fins), the belly fins on the tool arms' (_tool_l, _tool_r), the fairground
## ticket on _tag and the three small fish on _motes.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _tail: Node3D  ## The two pairs of tail lobes.
var _dorsal: Node3D  ## The sail along its back.
var _mouth: Node3D  ## The round mouth.
var _crown: Node3D  ## The small gold crown.


func _build() -> void:
	super()
	_tail = pivot(Vector3(0, 0.0, -0.56), _drone)
	_dorsal = pivot(Vector3(0, 0.33, -0.10), _drone)
	_mouth = pivot(Vector3(0, -0.292, 0.292), _drone)
	_mouth.rotation_degrees.x = 22.0
	_crown = pivot(Vector3(0.045, 0.372, 0.125), _drone)
	_crown.rotation_degrees = Vector3(17, 0, -9)
	acts_recall = true
	motion_style({
		"breath_rate": 2.7, "breath": 0.65, "sway_rate": 1.45, "sway": 0.7,
		"fidget": "bob", "fidget_every": 5.8, "fidget_len": 1.4,
		"bounce": 0.08, "hip_roll": 0.18, "swagger": 0.25, "nod": 0.15, "crouch": 0.2, "tilt": 0.2,
		"atk_lean": 0.4, "atk_recoil": 0.3, "atk_follow": 3.6,
		"cast_snap": 3.2, "cast_accent": "rise", "cast_amp": 1.2,
	})


func _pose(delta: float) -> void:
	super(delta)
	if _crown == null or time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.42) if dying else 1.0
	var push := sin(PI * maxf(attack_kick, cast_pulse))
	var swim := move_blend
	var beat := lerpf(sin(2.65 * time), sin(gait_phase), swim)
	var lag := lerpf(sin(2.65 * time - 0.85), sin(gait_phase - 0.85), swim)
	var chase := flourish() if not dying else 0.0
	var u := flourish_t()
	var gulp := maxf(sin(time * 3.7), 0.0) * live + push
	_mouth.scale = Vector3(1.0 - 0.16 * gulp, 1.0 + 0.24 * gulp, 1.0 + 0.35 * gulp)
	_tail.rotation = Vector3(0.11 * lag, (0.43 + 0.42 * swim) * lag + 0.45 * push + 0.52 * chase, 0) * live
	_dorsal.rotation.z = (0.16 * lag + 0.15 * push) * live
	_crown.rotation_degrees = Vector3(17 + 6 * (lag + push) * live, 0, -9 - 10 * beat * live)
	if dying:
		return

	var freedom := (1.0 - windup_blend) * (1.0 - attack_kick) * (1.0 - cast_env())
	var rest := freedom * (1.0 - swim)
	var look := smoothstep(0.28, 0.92, sin(time * 1.55 - 0.8)) * rest
	var bank := sin(time * 2.15) * swim
	_drone.position += Vector3(0.15 * sin(time * 1.55) * rest, 0.06 * beat * freedom, 0.10 * lag * rest)
	_drone.rotation += Vector3(-0.21 * swim - 0.11 * lag, -(0.13 + 0.13 * swim) * beat, 0.15 * lag - 0.14 * bank) * freedom
	_drone.rotation += Vector3(-0.18, 0.82, -0.27) * look
	# Chase the tail around a small circle. Finish at the forward heading.
	if chase > 0.0:
		var turn := TAU * ease01((u - 0.13) / 0.74)
		var weight := chase / maxf(0.001, sin(PI * u))
		# Keep the same winding through a canceled recall. A full
		# chase finishes facing forward.
		_drone.rotation.y += turn * weight
		_drone.rotation.z -= 0.51 * chase
		_drone.position += Vector3(0.19 * (1.0 - cos(turn)), 0.10, 0.21 * sin(turn)) * chase
		_tail.rotation.y += 0.38 * sin(15.0 * time) * chase
	for i in _fins.size():
		var side := -1.0 if i == 0 else 1.0
		_fins[i].rotation += Vector3(0.22 * lag, side * (0.36 * beat + 0.22 * swim), side * 0.34 * lag) * freedom
	_tool_l.rotation.x += 0.37 * lag * freedom
	_tool_r.rotation.x -= 0.37 * lag * freedom
	_tag.rotation.z += 0.43 * lag * freedom


func _recall_pose(w: float) -> void:
	var scoop: Node3D = props.get("scoop")
	if scoop == null:
		return
	scoop.visible = w > 0.0
	if w <= 0.0:
		scoop.transform = Transform3D.IDENTITY
		return
	var t := recall_t
	var down := smoothstep(0.0, 0.86, t)
	var peek := smoothstep(0.08, 0.72, t)
	var flee := smoothstep(0.93, 1.44, t)
	var dart := smoothstep(1.22, 1.97, t)
	var back := smoothstep(1.95, 2.66, t)
	var enter := smoothstep(2.56, 3.82, t)
	var sit := smoothstep(3.32, 4.13, t)
	var exit_t := clampf(1.5 - recall_left, 0.0, 1.5)
	var lift := smoothstep(0.0, 1.5, exit_t)
	# Two slips of the handle, each caught a little faster.
	var slip := smoothstep(0.35, 0.48, exit_t) - smoothstep(0.48, 0.68, exit_t)
	var slip2 := smoothstep(0.89, 1.0, exit_t) - smoothstep(1.0, 1.17, exit_t)
	var rock := 0.22 * sin(12.0 * exit_t) * smoothstep(0.0, 0.23, exit_t)
	var net := Vector3(0.68 - 0.48 * enter + 0.1 * rock, 0.68 + 1.55 * (1.0 - down), 0.23)
	net.y += 0.86 * lift - 0.25 * slip - 0.17 * slip2 + 0.045 * sin(3.8 * t)
	scoop.position = net
	scoop.rotation = Vector3(-0.16 * (1.0 - down), 0.47, 0.42 * (1.0 - down) + rock)
	scoop.scale = Vector3.ONE * w * (0.84 + 0.16 * enter)

	var swim := sin(9.0 * t)
	var jump := sin(PI * enter)
	var fish := Vector3(-0.18 * peek - 0.49 * dart, HOVER + 0.09 * swim + 0.28 * jump, 0.18 * dart)
	fish.x = lerpf(fish.x, net.x, enter)
	fish.z = lerpf(fish.z, net.z, enter)
	fish.y = lerpf(fish.y, net.y + 0.39 + 0.035 * swim, sit)
	var yaw := 1.38 * peek - 2.92 * flee + 2.94 * back - 1.14 * sit
	var pitch := 0.38 * (peek - flee) - 0.42 * sin(TAU * enter) - 0.12 * sit
	_drone.position = _drone.position.lerp(fish, w)
	_drone.rotation = _drone.rotation.lerp(Vector3(pitch, yaw + 0.15 * swim, rock + 0.33 * (flee - back) - 0.24 * jump), w)
	_tail.rotation.y = lerpf(_tail.rotation.y, 0.74 * sin(9.0 * t - 0.86) + 0.28 * sin(18.0 * exit_t), w)
	_crown.rotation.z += (0.28 * (slip + slip2) - rock) * w


func _death_extra(d: float) -> void:
	super(d)
	var roll := smoothstep(0.02, 0.39, d)
	var rise := smoothstep(0.06, 0.48, d)
	var wink := smoothstep(0.51, 0.57, d) - smoothstep(0.57, 0.64, d)
	var sink := smoothstep(0.68, 0.98, d)
	var wobble := sin(PI * roll) * 0.22
	_drone.position = Vector3(0.22 * rise, HOVER + 0.29 * rise - 0.88 * sink, 0.0)
	_drone.rotation = Vector3(-wobble, 0.57 * rise, PI * roll + 0.24 * sin(PI * rise))
	_drone.scale = Vector3(1.0 + 0.19 * wink, 1.0 - 0.36 * wink, 1.0 + 0.09 * wink)
	_tail.rotation.y += wobble
	_fade_glow((1.0 - wink) * (1.0 - smoothstep(0.64, 0.91, d)))
	_shadow.transparency = sink
	if sculpted != null:
		sculpted.body.transparency = 0.68 * sink


func on_revive() -> void:
	if not dying:
		return
	super()
	_drone.scale = Vector3.ONE
	_shadow.transparency = 0.0
	if sculpted != null:
		sculpted.body.transparency = 0.0
