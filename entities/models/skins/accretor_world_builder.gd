extends "res://entities/models/accretor.gd"
## World Builder, a Flagship skin for Accretor: bare rock, an ocean world, a
## garden world. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins), the same in all three forms: his shoulder
## plates (_plates) are small worlds, his rubble disk (_disk) is the ring and
## its twelve rocks (_rocks) are rubble / islands, ice and boats / garden islands.

## Two moons on their own middles, circling his chest inside the ring. They
## ride on _tilt, so they lean with the ring. position moves them.
var _moons: Array[Node3D] = []


func _build() -> void:
	super()
	for i in 2:
		_moons.append(pivot(moon_place(i, 0.0), _tilt))
	acts_recall = true
	stride = 0.55
	step_scale = 1.06
	foot_lift = 0.095
	motion_style({
		"breath_rate": 1.28, "breath": 1.15, "sway_rate": 0.84, "sway": 1.05,
		"fidget": "rock", "fidget_every": 10.0, "fidget_len": 2.4, "bounce": 0.72,
		"hip_roll": 0.55, "swagger": 0.6, "nod": -0.2, "tilt": 0.6, "atk_lean": 0.7,
		"atk_twist": 0.5, "atk_follow": 2.6, "cast_snap": 1.9, "cast_accent": "rise",
		"cast_amp": 1.2,
	})


## Where moon `i` is after `t` seconds.
static func moon_place(i: int, t: float) -> Vector3:
	var a: float = t * [0.7, -1.0][i] + [0.9, 3.6][i]
	return Vector3(sin(a) * 0.62, [0.3, -0.22][i], cos(a) * 0.62)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.24) if dying else 1.0
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var free := live * (1.0 - spell) * (1.0 - windup_blend) * (1.0 - attack_kick)
	var tide := sin(time * 1.46) if form == 2 else 0.0
	var pitch := 0.17 if form == 1 else 0.035 if form == 2 else -0.106
	var roll := sin(gait_phase) * move_blend
	var lag := sin(gait_phase - 1.03) * move_blend
	var orbit := time - (death_t * DEATH_TIME if dying else 0.0)
	hips.scale = Vector3.ONE
	leg_l.scale = Vector3.ONE
	leg_r.scale = Vector3.ONE
	_tilt.scale = Vector3.ONE
	hips.rotation.y += 0.185 * roll * free
	torso.rotation.y += 0.095 * roll * free
	torso.rotation.x += (pitch + 0.12 * move_blend) * free
	torso.rotation.z += (0.145 * tide + 0.119 * roll) * free
	head.rotation.x -= (pitch * 0.58 + 0.15 * move_blend) * free
	var proud := 0.39 if form == 3 else 0.0
	_arm(arm_l, Vector3(-0.06 - 0.34 * lag - proud, 0, 0.21 + 0.21 * tide + proud), free)
	_arm(arm_r, Vector3(-0.06 + 0.34 * lag - proud, 0, -0.21 + 0.21 * tide - proud), free)
	_tilt.rotation += Vector3(0.155 * lag, 0, 0.19 * lag - 0.24 * tide) * free
	_disk.rotation.y += orbit * (0.24 if form == 3 else -0.31 if form == 1 else 0.0)
	for i in 2:
		var phase := (0.7 * orbit + 0.9 if i == 0 else 3.6 - orbit) - 0.3 * lag
		_moons[i].position = Vector3(0.62 * sin(phase), 0.3 if i == 0 else -0.22, 0.62 * cos(phase))
		_moons[i].rotation.y = orbit * 0.5
		_moons[i].scale = Vector3.ONE
		_plates[i].rotation.z = (0.06 * tide - 0.12 * lag) * free
	# Inspect the shoulder and brush a single piece of rubble back into orbit.
	var f := flourish_t()
	var inspect := flourish() * live
	var flick := ease01((f - 0.5) / 0.11)
	head.rotation += Vector3(0.69 - 0.43 * flick, 0.89, -0.24) * inspect
	torso.rotation.x += (0.24 - 0.37 * flick) * inspect
	_arm(arm_r, Vector3(-1.72, 1.24 - 1.96 * flick, 0.15 - 0.87 * flick), inspect)
	var speck := _rocks[0]
	speck.scale = Vector3.ONE
	if inspect > 0.0:
		var spot := hips.transform * torso.transform * Vector3(0.28, 0.74, 0.24)
		var flight := clampf((f - 0.52) / 0.34, 0.0, 1.0)
		spot += Vector3(0.55, 0.05, 0.26) * flight + Vector3.UP * 0.24 * sin(PI * flight)
		var blend := inspect * (1.0 - ease01((f - 0.8) / 0.18))
		speck.position = speck.position.lerp((_tilt.transform * _disk.transform).affine_inverse() * spot, blend)
		speck.scale = Vector3.ONE * (1.0 + 0.39 * blend)


func _recall_pose(w: float) -> void:
	var world: Node3D = props["world"]
	world.visible = w > 0.0
	if fx != null:
		fx.visible = true
	if w <= 0.0:
		return
	var t := recall_t
	var cup := ease01(t / 0.72)
	var grow := ease01((t - 0.32) / 1.72)
	var end := 1.5 - recall_left
	var wind := clampf((t - 1.41) / maxf(0.5, t - end - 1.41), 0.0, 1.0)
	var coil := ease01(wind)
	var feet := ease01(wind / 0.53)
	var fold := ease01((wind - 0.28) / 0.72)
	var marble := ease01(end / 0.69)
	var shoot := clampf((end - 1.04) / 0.46, 0.0, 1.0)
	var spin := t * 0.71 + 13.0 * wind * wind + 13.0 * maxf(0.0, end)
	var radius := (0.84 * grow + 0.73 * coil - 1.23 * marble) * w
	var center := Vector3(0, 1.06 + 0.32 * grow + 0.09 * coil - 0.23 * marble + 1.44 * shoot * shoot, 0.63 - 0.63 * coil)
	world.rotation = Vector3(0.11 * grow, spin, -0.17 * grow)
	world.scale = Vector3.ONE * maxf(0.001, radius)
	world.position = center - world.basis * Vector3(0, 0.25, 0)
	props["world/ring"].rotation = Vector3(0.39 + 0.24 * sin(spin), -0.4 * spin, 0.33)
	var around := Vector3(-0.72 - 0.41 * grow, -0.61 + 0.42 * grow, -0.12)
	_arm(arm_l, around, cup * w)
	_arm(arm_r, Vector3(around.x, -around.y, -around.z), cup * w)
	head.rotation = head.rotation.lerp(Vector3(0.59 - 0.31 * grow, 0, 0), w)
	torso.rotation = torso.rotation.lerp(Vector3(0.17 - 0.24 * grow + 0.39 * coil, 0, 0), w)
	# Lift the feet first. The torso circles the seed on a tightening helix.
	var phase := TAU * 1.72 * wind * wind
	var path := Vector3(-sin(phase), 0, -cos(phase)) * (0.63 * (1.0 - coil))
	var anchor := center + path
	anchor.y = lerpf(0.86 + 0.19 * feet, center.y, fold)
	hips.position = hips.position.lerp(anchor, w)
	hips.rotation = hips.rotation.lerp(Vector3(0, phase, 0.29 * sin(PI * wind)), w)
	leg_l.scale = Vector3.ONE * (1.0 - 0.996 * feet * w)
	leg_r.scale = leg_l.scale
	hips.scale = Vector3.ONE * (1.0 - (0.35 * feet + 0.648 * fold) * w)
	_tilt.position = _tilt.position.lerp(anchor + Vector3.UP * 0.34 * (1.0 - coil), w)
	_tilt.scale = Vector3.ONE * (1.0 - 0.998 * coil * w)
	_disk.rotation.y += phase * w
	if fx != null:
		fx.visible = fold * w < 0.9


func _death_extra(d: float) -> void:
	# The normal pose stops swinging these when dying. Don't freeze the
	# last idle swing into the death pose if a recall interrupted it.
	_boot.rotation = Vector3.ZERO
	_chain.rotation = Vector3.ZERO
	_tags.rotation = Vector3.ZERO
	var sink := ease01((d - 0.16) / 0.31)
	var sit := ease01((d - 0.28) / 0.28)
	var curl := ease01((d - 0.43) / 0.25)
	var fossil := ease01((d - 0.55) / 0.19)
	var stop := time - DEATH_TIME * d
	position.y = 0.0
	hips.position.y += hip_height * 0.7 * ease01(d / 0.4)
	hips.position = hips.position.lerp(Vector3(0, 0.24 + 0.19 * fossil, 0.0), sit)
	hips.scale = Vector3.ONE * (1.0 - 0.998 * fossil)
	leg_l.rotation = Vector3(-1.49 * sit, 0.32 * sit, 0)
	leg_r.rotation = Vector3(-1.49 * sit, -0.32 * sit, 0)
	torso.rotation = Vector3(0.36 * sink + 0.69 * curl, 0, 0)
	head.rotation = Vector3(0.68 * sink, 0, 0)
	_arm(arm_l, Vector3(-0.93, -0.62, -0.35), curl)
	_arm(arm_r, Vector3(-0.93, 0.62, 0.35), curl)
	_disk.rotation.y = stop * (1.14 if form == 3 else 0.59 if form == 1 else 0.9)
	_disk.scale = Vector3.ONE * (1.0 - 0.998 * ease01((d - 0.24) / 0.38))
	_tilt.position.y -= 0.69 * sit
	for i in 2:
		_plates[i].rotation.z = (-0.76 if i == 0 else 0.76) * sink
		var moon := _moons[i]
		var at := _tilt.transform * moon.position
		var drop := clampf((d - i * 0.057) / 0.231, 0.0, 1.0)
		var bounce := sin(PI * ease01((d - 0.231 - i * 0.057) / 0.124))
		var gather := ease01((d - 0.38) / 0.26)
		var floor_y := 0.085 if i == 0 else 0.062
		at.y = lerpf(at.y, floor_y, drop * drop) + 0.108 * bounce
		moon.position = _tilt.transform.affine_inverse() * at.lerp(Vector3(0, 0.24, 0), gather)
		moon.scale = Vector3.ONE * (1.0 - 0.998 * gather)
	var rock: Node3D = props["rock"]
	rock.visible = fossil > 0.0
	var roll := sin(TAU * ease01((d - 0.72) / 0.26)) * (1.0 - ease01((d - 0.74) / 0.24))
	rock.scale = Vector3.ONE * maxf(0.001, 1.68 * fossil)
	rock.rotation.z = 0.42 * roll
	rock.position = Vector3(-0.056 * roll, 0.27 * (1.0 - fossil), 0)


func on_revive() -> void:
	super()
	props["rock"].visible = false
	props["world"].visible = false
	hips.scale = Vector3.ONE
	leg_l.scale = Vector3.ONE
	leg_r.scale = Vector3.ONE
	_tilt.scale = Vector3.ONE
