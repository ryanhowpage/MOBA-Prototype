class_name MinionDeathPose
extends RefCounted
## How a minion flies when a heavy ability kills it (MinionDeath): off its feet
## along the hit, over and over, onto the deck, a short skid, and then it lies
## there until it sinks away. Moves the whole wreck and its parts; what burns
## or flies off it is MinionDeath's.

## Seconds in the air, and from the landing to the end.
const AIR := 0.5
const LIE := 0.95
const SKID := 0.24
const SINK := 0.25
## Per kind: meters it flies, how high, how far it skids, how far it turns
## over in all (radians; it lands on its back or its side), and how high its
## middle lies then, in the model's own meters.
const MOVES := {
	"melee": [2.3, 1.1, 0.5, 4.55, 0.55],
	"caster": [2.9, 1.5, 0.35, 7.7, 0.45],
	"cannon": [1.3, 0.6, 0.3, 2.75, 0.75],
}
## The middle it turns about, in the model's own meters.
const MIDDLE := 1.0

var _anim: CreepAnim
var _rig: Node3D
var _from: Vector3
var _to: Vector3
var _rest: Vector3
var _axis: Vector3
var _stood: Basis
var _size := 1.0
var _move: Array
var _t := 0.0


func _init(anim: CreepAnim, rig: Node3D, push: Vector2) -> void:
	_anim = anim
	_rig = rig
	_move = MOVES.get(anim.kind, MOVES["melee"])
	_size = rig.scale.x
	_stood = rig.global_transform.basis
	_from = rig.global_position
	var way := Vector3(push.x, 0, push.y)
	_axis = Vector3.UP.cross(way).normalized()
	# No wreck flies into a rock or a wall.
	_to = _clear(_from, way * float(_move[0]))
	_rest = _clear(_to, way * float(_move[2]))


func _clear(from: Vector3, by: Vector3) -> Vector3:
	var at := from
	for i in 4:
		var next: Vector3 = Game.slide_past_rocks(at, at + by * 0.25, 0.4)
		at = Vector3(next.x, from.y, next.z)
	return at


func tick(delta: float) -> void:
	_t += delta
	var air := clampf(_t / AIR, 0.0, 1.0)
	var lying := maxf(_t - AIR, 0.0)
	var skid := clampf(lying / SKID, 0.0, 1.0)
	skid = 1.0 - (1.0 - skid) * (1.0 - skid)
	var middle := lerpf(MIDDLE, _move[4], air * air) * _size + 4.0 * air * (1.0 - air) * float(_move[1])
	var at := _from.lerp(_to, air).lerp(_rest, skid) + Vector3.UP * middle
	# Most of the turn is in the air, the last of it in the skid.
	var turned := Basis(_axis, float(_move[3]) * (0.9 * air + 0.1 * skid)) * _stood
	var sink := clampf((lying - LIE + SINK) / SINK, 0.0, 1.0)
	at.y -= sink * 0.9 * _size
	_rig.global_transform = Transform3D(turned, at - turned * Vector3(0, MIDDLE, 0))
	_limbs(air, skid)


## What hangs off the body trails behind in the air and drops on landing.
func _limbs(air: float, skid: float) -> void:
	var loose := sin(PI * air) * 0.7 + skid * 0.5
	for key: String in ["blade_l", "blade_r"]:
		var n = _anim.part(key)
		if n != null:
			n.rotation = Vector3(-0.3 * loose, (-1.0 if key == "blade_l" else 1.0) * 1.1 * loose, 0)
	for key: String in ["leg_rf", "leg_rb", "leg_lf", "leg_lb"]:
		var n = _anim.part(key)
		if n != null:
			n.rotation = Vector3(0, 0, signf(n.position.x) * 0.35 * loose)
	var barrel = _anim.part("barrel")
	if barrel != null:
		barrel.rotation.x = 0.35 * loose
	var eye = _anim.part("eye")
	if eye != null:
		eye.scale = Vector3.ONE * (1.0 - 0.9 * air)
