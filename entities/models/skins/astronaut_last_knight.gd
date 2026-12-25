extends "res://entities/models/astronaut.gd"
## The Last Knight From Home (Astronaut): the right fist turns with the wrist so
## the sword points where the arm means it to, and the star shield hangs from the
## left forearm. Momentum Shot throws the shield, so it leaves the arm until the
## throw comes back.

## The sword hand, and the shield on the left arm.
var _fist_r: Node3D
var _shield: Node3D

## How the shield sits on the arm, and the part of the cast it is away for.
const SHIELD_TURN := 0.62
const AWAY := [0.16, 0.84]


func _build() -> void:
	super()
	_fist_r = pivot(Vector3(0, -0.035, 0), hand_r)
	_shield = pivot(Vector3(0.11, 0.09, 0.085), hand_l)
	_shield.rotation.y = SHIELD_TURN


func _pose(delta: float) -> void:
	super(delta)
	_fist_r.rotation = Vector3.ZERO
	_shield.rotation = Vector3(0, SHIELD_TURN, 0)
	_shield.scale = Vector3.ONE
	if time <= 0.0:
		return
	# Where the blade points, 0 level ahead and up from there: low at rest, back
	# over the shoulder in the wind-up, level through the cut.
	var wind := ease01(windup_blend) * (1.0 - attack_kick)
	var cut := ease01(attack_kick / 0.9)
	var point := lerpf(lerpf(0.72, -2.1, wind), -0.1 - 0.5 * sin(PI * cut), cut)
	if cast_pulse > 0.0:
		point = lerpf(point, arm_r.rotation.x + 0.35, cast_env())
	if dying:
		point = lerpf(point, arm_r.rotation.x + 0.9, ease01(death_t / 0.4))
	_fist_r.rotation.x = clampf(point - arm_r.rotation.x, -1.0, 1.35)
	# The shield keeps its face to the enemy as the arm lifts.
	_shield.rotation.x = clampf(-arm_l.rotation.x * 0.85, -1.0, 1.6)
	if cast_key == "E" and cast_pulse > 0.0:
		var t := cast_t()
		var gone := t > AWAY[0] and t < AWAY[1]
		_shield.scale = Vector3.ONE * (0.001 if gone else 1.0)
