class_name SalvageDroneAnim
extends MonsterAnim
## The Salvage drones' moves (NpcModels.salvage_drone), the scrap ones and the
## gold one that carries the reward. Hover: the rotor spins, the hood blinks
## over the floodlight and the load swings underneath. Flight: it tips into
## its way, the arms trailing. Wind-up: it rears back and opens its pincers.
## Strike: it snaps forward and shut. Death: the rotor coasts down and it
## drops onto its load. Presentation only.
##
## Parts: body, rotor (the Rig spins it; spin_boost sets how fast), arm0..arm3
## (+X is out: a positive turn round Z lifts one), fore0..fore3 (forearm and
## pincer, same axes, hinged at the knuckle), hood (a negative turn round X
## opens it), cargo (the slung load).


var _gold := false
var _drop_from: Vector3
var _tilt_from: Vector3
var _load_from: Vector3
var _lid_from: float
var _rotor_from: float
var _power_from: float
var _arms_from := Vector4.ZERO
var _claws_from := Vector4.ZERO


func _ready() -> void:
	super()
	_gold = _parts.body.has_node("Core")


func _init() -> void:
	super()
	model_id = "salvage_drone"
	_always = true


func _pose(c: float, k: float, w: float) -> void:
	# Preserve the builder's rest pose, including the tiny phase offsets.
	if _t == 0.0 and k == 0.0 and w == 0.0 and c == 0.0:
		for i in 4:
			_parts["fore%d" % i].rotation.z = 0.05 * sin(i * 1.6)
		_parts.cargo.rotation.z = 0.05 * sin(0.6)
		return
	var wave := _t * 2.2
	var drift := sin(_t * 1.45)
	var scan := smoothstep(0.45, 0.93, sin(_t * 1.65))
	var blink := smoothstep(0.93, 1.0, sin(_t * 2.1))
	var fly := smoothstep(0.0, 1.0, w)
	var bank := sin(_gait * 0.48)
	# strike() clears wind instantly. Carry its last pose into the first
	# 60 ms of the lunge, with the pincers closing ahead of the hull.
	var shot := 1.0 - _strike
	var rear := maxf(smoothstep(0.0, 1.0, k), 1.0 - smoothstep(0.0, 0.21, shot))
	var close := smoothstep(0.0, 0.13, shot) - smoothstep(0.26, 0.77, shot)
	var rebound := smoothstep(0.31, 0.63, shot) - smoothstep(0.63, 1.0, shot)
	var quiet := (1.0 - rear) * (1.0 - c)
	var lean := (0.24 * fly + 0.035 * sin(wave) - (0.065 if _gold else 0.0)) * quiet
	var roll := (0.072 * drift + 0.14 * fly * bank) * quiet
	var lift := 0.13 + 0.115 * sin(wave) + 0.14 * fly + (0.09 if _gold else 0.0)
	_rig.spin_boost = 1.08 + 0.18 * cos(wave) + 0.42 * fly + 0.76 * rear + 0.55 * c
	_parts.body.position = Vector3(0.135 * drift, 1.6 + lift + 0.25 * rear + 0.06 * c, -0.32 * rear + 0.52 * c - 0.08 * rebound)
	_parts.body.rotation = Vector3(lean - 0.27 * rear + 0.22 * c - 0.07 * rebound,
			(0.32 * scan - 0.12) * (1.0 - fly) * quiet, roll)
	_parts.hood.rotation.x = (0.42 * blink - 0.14 * scan) * quiet - 0.42 * rear + 0.23 * close
	for i in 4:
		var front := 1.0 if i < 2 else -1.0
		var side := 1.0 if i == 0 or i == 3 else -1.0
		var sway := sin(wave - 0.68 + i * 1.57)
		var brace := (0.31 + 0.09 * front) * rear
		_parts["arm%d" % i].rotation.z = 0.09 + 0.10 * sway * quiet + brace - 0.08 * close - 0.58 * side * roll
		_parts["fore%d" % i].rotation.z = (0.11 * sin(wave - 1.24 + i * 1.57) - front * 0.24 * fly) * quiet + 0.67 * rear - 0.54 * close + 0.19 * rebound
	# A suspended load stays behind on acceleration and swings through
	# as the brakes bite. Counter the hull pitch at full extension.
	var pendulum := smoothstep(0.06, 0.36, shot) - smoothstep(0.36, 0.66, shot)
	_parts.cargo.rotation = Vector3(0.23 * sin(wave - 1.1) + 0.44 * w * (1.0 - w)
			- 0.25 * rear + 0.35 * pendulum - 0.37 * rebound, 0.0, 0.20 * sin(_t * 1.45 - 1.03) - roll)


func die_in(world: Node) -> void:
	if _dying >= 0.0 or _rig == null or world == null:
		return
	# Fold the shared entrance/rest height into the starting pose. Keep the
	# wreck's origin on the river bed so shrinking never sinks the load.
	var height: float = _rig.position.y
	super(world)
	_rig.position.y -= height
	_parts.body.position.y += height
	_drop_from = _parts.body.position
	_tilt_from = _parts.body.rotation
	_load_from = _parts.cargo.rotation
	_lid_from = _parts.hood.rotation.x
	_rotor_from = _parts.rotor.rotation.y
	_power_from = _rig.spin_boost
	for i in 4:
		_arms_from[i] = _parts["arm%d" % i].rotation.z
		_claws_from[i] = _parts["fore%d" % i].rotation.z
	# Retire this wreck's idle tracks (bob, arm sway, spin and beacon).
	_rig.set_process(false)
	_rig._anims.clear()


func _death_pose(_e: float, p: float) -> void:
	# Integrate a linear coast from the live rotor speed, independent of FPS.
	var coast := minf(p / 0.88, 1.0)
	_rig.spin_boost = _power_from * (1.0 - coast)
	_parts.rotor.rotation.y = _rotor_from + 6.0 * _power_from * DEATH_TIME * 0.88 * coast * (1.0 - 0.5 * coast)
	var fall := minf(p / 0.58, 1.0)
	var flare := smoothstep(0.0, 0.40, p)
	var tip := smoothstep(0.04, 0.39, p) - smoothstep(0.39, 0.58, p)
	var bounce := smoothstep(0.58, 0.69, p) - smoothstep(0.69, 0.85, p)
	var settle := smoothstep(0.58, 0.91, p)
	# Keep the load upright at contact. The gold chest hangs 3 cm lower.
	var bed := 1.15 if _gold else 1.12
	var at := _drop_from.lerp(Vector3(0.16, bed, 0.12), fall * fall)
	at.y += 0.09 * bounce
	_parts.body.position = at
	var roll := 0.24 * tip - 0.13 * bounce + 0.12 * settle
	_parts.body.rotation = _tilt_from * (1.0 - flare) + Vector3(-0.12 * tip, 0.23 * flare, roll)
	_parts.cargo.rotation = _load_from * (1.0 - smoothstep(0.12, 0.56, p)) + Vector3(0, 0, -roll)
	_parts.hood.rotation.x = lerpf(_lid_from, 0.48, smoothstep(0.15, 0.59, p))
	for i in 4:
		var side := 1.0 if i == 0 or i == 3 else -1.0
		_parts["arm%d" % i].rotation.z = lerpf(_arms_from[i], 0.48 - 0.16 * settle - side * roll, flare)
		_parts["fore%d" % i].rotation.z = lerpf(_claws_from[i], 0.74 - 0.28 * settle + 0.14 * bounce, smoothstep(0.08, 0.48, p))
