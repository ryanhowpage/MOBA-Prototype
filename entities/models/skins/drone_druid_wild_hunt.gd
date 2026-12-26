extends "res://entities/models/drone_druid.gd"
## Wild Hunt (Flagship), a skin for the Drone Druid: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## wolves are his four drones: each runs toward +Z of its own pivot.

var _mask: Node3D  ## All forms: the stag mask with its antlers. It drops when he dies.
var _horn: Node3D  ## All forms: the hunting horn on his left hip, hung from its strap.
var _cloak: Node3D  ## All forms: the cloak of leaves. Turn x to blow it back (positive swings it out).
var _cloak_low: Node3D  ## All forms: its lower half, a joint of its own (a child of _cloak; the same turns).
var _antler_l: Node3D  ## All forms: the antlers, on the mask. Small turns only: they are wood.
var _antler_r: Node3D
var _forest: Node3D  ## Form 3: the forest on his back.
var _birds: Node3D  ## Form 3: three tiny birds of light over the trees. Turns on rotation.y.
var _spear: Node3D  ## All forms: the head of the staff, over the crook.

var _spirit_mat: ShaderMaterial  ## The light the wolves and birds are made of: `power` for how bright, `solid` for how much there is.


func _build() -> void:
	super()
	_spirit_mat = ShaderMaterial.new()
	_spirit_mat.shader = preload("res://visuals/skins/spirit_light.gdshader")
	_spirit_mat.set_shader_parameter("body", Color("4FC9C4"))
	_spirit_mat.set_shader_parameter("edge", Color("EFFFF9"))
	_spirit_mat.set_shader_parameter("inside", 0.42)
	_mask = pivot(Vector3(0, 0.02, 0.1), head)
	_horn = pivot(Vector3(0.24, 0.12, 0.06), torso)
	_cloak = pivot(Vector3(0, 0.62, -0.15), torso)
	_cloak_low = pivot(Vector3(0, -0.5, -0.18), _cloak)
	_antler_l = pivot(Vector3(0.05, 0.16, 0.05), _mask)
	_antler_r = pivot(Vector3(-0.05, 0.16, 0.05), _mask)
	_forest = pivot(Vector3(0, 0.6, -0.14), torso)
	_birds = pivot(Vector3(0, 0.52, -0.06), _forest)
	_spear = pivot(Vector3(0, 1.3, 0), _staff)
	acts_recall = true
	stride = 0.56
	foot_lift = 0.085
	motion_style({
		"breath_rate": 1.4, "breath": 0.46, "sway_rate": 0.6, "sway": 0.21,
		"fidget": "glance", "fidget_every": 7.5, "fidget_len": 2.4,
		"swagger": 0.4, "nod": 0.08, "tilt": 0.12,
		"atk_lean": 0.3, "atk_twist": 0.2, "atk_follow": 2.4,
		"cast_snap": 1.6, "cast_accent": "rise", "cast_amp": 0.8,
	})


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	_mask.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0.1))
	_horn.transform = Transform3D(Basis.IDENTITY, Vector3(0.24, 0.12, 0.06))
	_spirit_mat.set_shader_parameter("solid", 1.0)
	var free := 1.0 - ease01(maxf(cast_pulse, maxf(attack_kick, windup_blend)) * 4.0)
	var calm := idle_weight() * free
	var run := move_blend * free
	var listen := sin(0.86 * time)
	var f := flourish_t()
	var call := ease01(f / 0.26) * (1.0 - ease01((f - 0.48) / 0.23)) * calm
	var answer := sin(PI * ease01((f - 0.58) / 0.42)) * calm
	var gust := 0.32 * cast_env() if cast_pulse > 0.0 else 0.0
	_cloak.rotation = Vector3(0.06 + 0.38 * move_blend + 0.13 * gait_wave(-0.55) + gust, 0.11 * gait_wave(-0.7), 0)
	_cloak_low.rotation = Vector3(0.08 * sin(time * 1.9) + 0.21 * gait_wave(-1.1) + gust, 0.09 * gait_wave(-1.3), 0)
	_forest.rotation = Vector3(0.09 * sin(time * 1.8) - 0.14 * move_blend, 0, 0.11 * sin(time * 1.5) + 0.12 * gait_wave(-0.8))
	_birds.rotation.y = time * 0.71
	if dying:
		return
	torso.rotation.x -= (0.08 if form == 3 else 0.02) * calm
	head.rotation.y = lerpf(head.rotation.y, 0.54 * listen * (1.0 - call) - 0.57 * answer, calm)
	head.rotation.z += 0.24 * answer
	head.rotation.x -= torso.rotation.x * free + 0.31 * call
	_arm(arm_l, Vector3(-0.13 - 0.4 * step, 0, 0.21), free)
	_arm(arm_r, Vector3(-0.46 + 0.21 * step, 0, -0.37), free)
	_staff.rotation.x += 0.19 * calm - 0.11 * run
	_horn.rotation.x = -0.22 * gait_wave(-0.67)
	var mouth := head.transform * Vector3(0, -0.07, 0.31)
	var bell := Transform3D(Basis.from_euler(Vector3(1.27, -2.24, 0.0)), mouth)
	bell.basis = bell.basis.scaled(Vector3.ONE * 1.38)
	bell.origin -= bell.basis * Vector3(0, 0.06, 0.07)
	_horn.transform = _horn.transform.interpolate_with(bell, call)
	_reach_horn(_horn.transform * Vector3(0.045, -0.08, 0.055), call)
	if form == 2:
		_drone_ring.position.y = lerpf(_drone_ring.position.y, 0.24, calm)
		for i in _drones.size():
			var a := TAU * i / _drones.size()
			var at := Vector3(0.81 * cos(a), 0.038 * sin(11.0 * time + i), 0.81 * sin(a))
			_drones[i].position = _drones[i].position.lerp(at, calm)
			_drones[i].rotation.y = lerp_angle(_drones[i].rotation.y, PI - a, calm)


func _reach_horn(at: Vector3, w: float) -> void:
	var way := (at - arm_l.position).normalized()
	_arm(arm_l, Vector3(atan2(-way.z, -way.y), 0, asin(clampf(way.x, -1.0, 1.0))), w)


# Each Lap reads the turn of its parent to drive its stride. Move the
# mesh inward separately so the two wolves can tighten their circle.
func _pack(angle: float, radius: float, up: float, sit: float) -> void:
	for i in 2:
		var lap: Node3D = props["wolves/a" if i == 0 else "wolves/b"]
		var wolf := lap.get_child(0) as Node3D
		lap.rotation.y = angle + PI * i
		wolf.position = Vector3(radius, up + 0.042 * sit, 0)
		wolf.rotation = Vector3(0.29 * sit - 0.33 * up, PI + 1.4 * sit, 0)
		wolf.scale = Vector3(0.56, 0.56 - 0.2 * sit, 0.56 - 0.09 * sit)


func _recall_pose(w: float) -> void:
	var horn: Node3D = props["horn"]
	var wolves: Node3D = props["wolves"]
	horn.visible = false
	wolves.visible = false
	_drone_ring.visible = w < 0.48
	if w <= 0.0:
		return
	var t := recall_t / maxf(0.1, recall_t + recall_left - 1.5)
	var call := ease01(t / 0.15) * (1.0 - ease01((t - 0.34) / 0.19))
	var lap := clampf((t - 0.14) / 0.86, 0.0, 1.0)
	var crouch := ease01((t - 0.66) / 0.32)
	var run := ease01((1.5 - recall_left) / 1.05)
	var jump := ease01((1.18 - recall_left) / 1.15)
	var low := crouch * (1.0 - jump)
	var reach := low + 0.62 * jump
	hips.position = hips.position.lerp(Vector3(0, hip_height - 0.62 * low + 0.99 * jump, -0.16 * low + 0.34 * jump), w)
	torso.rotation = torso.rotation.lerp(Vector3(-0.19 * call + 1.22 * low + 1.04 * jump, 0, -0.11 * low), w)
	head.rotation = head.rotation.lerp(Vector3(-0.39 * call - 0.91 * reach, 0.35 * sin(lap * TAU * 2.0), 0), w)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, 1.21 * low + 1.32 * jump, w)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -0.94 * low + 0.69 * jump, w)
	_arm(arm_l, Vector3(-0.23 - 0.92 * low - 2.44 * jump, 0, 0.14), w)
	_arm(arm_r, Vector3(-0.45 + 0.77 * reach, 0, -0.42), w)
	_staff.rotation.x += 0.68 * reach * w
	_cloak.rotation.x -= 0.28 * reach * w
	_horn.scale = Vector3.ONE * (1.0 - 0.99 * call * w)
	horn.visible = call > 0.01
	var shoulders := hips.transform * torso.transform
	var mouth := head.transform * Vector3(0, -0.07, 0.31)
	var bell := Basis.from_euler(Vector3(0, 2.13, -0.44))
	var center := mouth - bell * Vector3(0.18, 0.05, 0)
	horn.transform = shoulders * Transform3D(bell, center)
	horn.scale = Vector3.ONE * maxf(0.01, w * call)
	_reach_horn(center, call * w)
	wolves.visible = lap > 0.0
	wolves.position = Vector3(0, 0, 0.29 * run)
	wolves.scale = Vector3.ONE * maxf(0.01, w * ease01(lap / 0.12) * (1.0 - ease01((run - 0.63) / 0.37)))
	_pack(2.0 * TAU * lap + 0.65 * run, 1.02 - 0.36 * lap, 1.15 * run, 0.0)


func _death_extra(d: float) -> void:
	super(d)
	rotation = Vector3.ZERO
	position.y = 0.0
	var knees := ease01(d / 0.36)
	var bow := ease01((d - 0.19) / 0.47)
	var drop := ease01((d - 0.28) / 0.34)
	var lap := ease01((d - 0.34) / 0.47)
	var sit := ease01((d - 0.77) / 0.22)
	hips.position = Vector3(0, hip_height - 0.67 * knees, -0.4 * knees)
	hips.rotation = Vector3.ZERO
	leg_l.rotation = Vector3(1.32 * knees, 0, 0.13 * knees)
	leg_r.rotation = Vector3(1.38 * knees, 0, -0.12 * knees)
	torso.rotation = Vector3(1.59 * bow, 0, 0)
	head.rotation = Vector3(0.43 * bow, 0, 0)
	arm_l.rotation = Vector3(-0.38 - 1.29 * bow, 0, 0.55 * bow)
	arm_r.rotation = Vector3(-0.36 - 0.93 * bow, 0, -0.74 * bow)
	var grip := hips.basis * torso.basis * arm_r.basis * hand_r.basis
	var rest := Quaternion(Vector3.UP, Vector3(0.22, 0, -0.98).normalized())
	_staff.quaternion = _staff.quaternion.slerp(grip.get_rotation_quaternion().inverse() * rest, bow)
	_cloak.rotation = Vector3(-0.17 * bow, 0, 0)
	_cloak_low.rotation = Vector3.ZERO
	_forest.rotation = Vector3.ZERO
	_birds.rotation.y = (time - d * DEATH_TIME) * 0.71
	_spirit_mat.set_shader_parameter("solid", 1.0 - knees)
	_drone_ring.visible = d < 0.2
	var mount := hips.transform * torso.transform * head.transform
	var land := Transform3D(Basis(Vector3.UP, -0.14), Vector3(0, 0.16 + 0.39 * sin(PI * drop), 0.94))
	_mask.transform = _mask.transform.interpolate_with(mount.affine_inverse() * land, drop)
	var wolves: Node3D = props["wolves"]
	wolves.visible = lap > 0.0
	wolves.position = Vector3(0, 0, 0.74)
	wolves.scale = Vector3.ONE * maxf(0.01, ease01(lap / 0.22))
	_pack(-PI * (1.0 - lap), 0.94 - 0.26 * lap, 0.0, sit)


func on_revive() -> void:
	super()
	_recall_pose(0.0)
