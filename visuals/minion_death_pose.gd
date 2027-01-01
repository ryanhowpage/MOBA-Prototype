class_name MinionDeathPose
extends RefCounted
## The detached rig owns no idle animation. Pose from the impact clock alone,
## including the frames skipped when a wreck first comes into view.
const AIR := 0.52
const LIE := 0.95
const SINK := 0.25
# Flight distance, lift and slide in world metres.
const MOVES := {
	"melee": Vector3(2.25, 1.14, 0.52),
	"caster": Vector3(2.86, 1.68, 0.34),
	"cannon": Vector3(1.25, 0.32, 0.19),
}
const HIPS := ["leg_rf", "leg_rb", "leg_lf", "leg_lb"]
const KNEES := ["knee_rf", "knee_rb", "knee_lf", "knee_lb"]

var _anim: CreepAnim
var _rig: Node3D
var _from: Vector3
var _to: Vector3
var _rest: Vector3
var _stood: Basis
var _pivot: Vector3
var _lift: float
var _turn: float
var _side: float
var _t := 0.0
var _pieces: Array[MeshInstance3D] = []
var _eye_at: Vector3
var _ring_yaw: float


func _init(anim: CreepAnim, rig: Node3D, push: Vector2) -> void:
	_anim = anim
	_rig = rig
	_stood = rig.global_basis
	_from = rig.global_position
	var seed := roundi(_from.x * 103.0 + _from.z * 241.0)
	_turn = RiseFx.odd(seed) * 2.0 - 1.0
	_side = -1.0 if _turn < 0.0 else 1.0
	var move: Vector3 = MOVES.get(anim.kind, MOVES["melee"])
	_lift = move.y * (0.91 + 0.18 * RiseFx.odd(seed + 1))
	var way := Vector3(push.x, 0, push.y).normalized()
	_to = _clear(_from, way * move.x * (0.93 + 0.14 * RiseFx.odd(seed + 2)))
	_rest = _clear(_to, way * move.z)
	var body := anim.part("body")
	_pivot = body.position
	body.rotation = Vector3.ZERO
	if anim.kind == "caster":
		_eye_at = anim.part("eye").position
		_ring_yaw = anim.part("ring").rotation.y
	for piece: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if piece.mesh != null and piece.visible:
			_pieces.append(piece)


func _clear(from: Vector3, by: Vector3) -> Vector3:
	var at := from
	for i in 4:
		var next: Vector3 = Game.slide_past_rocks(at, at + by * 0.25, 0.4)
		at = Vector3(next.x, from.y, next.z)
	return at


func tick(delta: float) -> void:
	_t += delta
	var air := minf(_t / AIR, 1.0)
	var down := maxf(_t - AIR, 0.0)
	var slide := minf(down / 0.24, 1.0)
	var at := _from.lerp(_to, air).lerp(_rest, slide * (2.0 - slide))
	var rotation: Basis
	var bounce := 0.0
	match _anim.kind:
		"caster":
			rotation = _caster(air, down)
		"cannon":
			rotation = _cannon(air, down)
		_:
			rotation = _melee(air, down)
			var hop := minf(down / 0.135, 1.0)
			bounce = 0.11 * 4.0 * hop * (1.0 - hop)
	var turned := _stood * rotation
	# Rotate around the chassis, not the model origin at its feet.
	at.y += (_stood * _pivot).y * (1.0 - air * air) + _lift * 4.0 * air * (1.0 - air)
	_rig.global_transform = Transform3D(turned, at - turned * _pivot)
	# A different part supports each look as it rolls. Project the posed
	# bounds onto deck height, including long blades and the gun muzzle.
	var low := INF
	for piece in _pieces:
		var box := piece.global_transform * piece.get_aabb()
		low = minf(low, box.position.y)
	var sink := smoothstep(LIE - SINK, LIE, down)
	_rig.global_position.y += maxf(0.0, _from.y - low) + bounce - sink * _stood.y.length() * 2.5


func _melee(air: float, down: float) -> Basis:
	# One backward somersault, then the shield faces up. The second
	# blade stays up until the chassis has finished bouncing.
	var spread := smoothstep(0.0, 0.24, air)
	for i in 2:
		var s := 1.0 if i else -1.0
		var delay := 0.045 if s == _side else 0.0
		var fall := smoothstep(0.08 + delay, 0.20 + delay, down)
		var blade := _anim.part("blade_r" if i else "blade_l")
		blade.rotation = Vector3(-0.42 * spread + 0.58 * fall,
				s * (1.17 * spread + 0.55 * fall), 0)
	var flip := -2.5 * PI * air + 0.24 * sin(PI * air)
	var rock := 0.22 * (smoothstep(0.0, 0.06, down) - smoothstep(0.06, 0.15, down))
	return Basis(Vector3.UP, _turn * 0.69 * air) * Basis(Vector3.RIGHT, flip + rock) * Basis(Vector3.BACK, _turn * 0.32 * air)


func _caster(air: float, down: float) -> Basis:
	# The emitter trails the spindle. Its lights pinch out in sequence.
	var ring := _anim.part("ring")
	var eye := _anim.part("eye")
	var lag := sin(PI * air)
	ring.rotation = Vector3(-0.47 * lag, _ring_yaw - _side * 4.8 * air, 0.3 * _side * lag)
	ring.scale = Vector3.ONE * lerpf(1.0, 0.01, smoothstep(0.56, 1.0, air))
	eye.position = _eye_at - Vector3(0.15 * _side * lag, 0.0, 0.09 * lag)
	eye.scale = Vector3.ONE * lerpf(1.0, 0.01, smoothstep(0.22, 0.73, air))
	eye.visible = air < 0.73
	ring.visible = air < 1.0
	var spin := _side * (TAU * 1.82 + absf(_turn) * 0.74) * air * (1.45 - 0.45 * air)
	var dive := 1.46 * smoothstep(0.44, 1.0, air)
	var tip := _side * (1.52 * smoothstep(0.0, 0.19, down) - 0.12 * smoothstep(0.19, 0.24, down))
	return Basis(Vector3.UP, spin) * Basis(Vector3.BACK, tip) * Basis(Vector3.RIGHT, dive)


func _cannon(air: float, down: float) -> Basis:
	# Roll across the tread. Fold from the struck side across the belly.
	for i in 4:
		var index := i if _side > 0.0 else i ^ 2
		var s := 1.0 if index < 2 else -1.0
		var start := AIR - 0.08 + i * 0.065
		var fold := smoothstep(start, start + 0.125, _t)
		_anim.part(HIPS[index]).rotation = Vector3(0, 0, s * (0.32 * sin(PI * air) - 0.72 * fold))
		_anim.part(KNEES[index]).rotation = Vector3(0, 0, -s * 0.94 * fold)
	var barrel := _anim.part("barrel")
	barrel.position.z = 0.1 - 0.28 * sin(PI * air)
	barrel.rotation.x = 0.39 * smoothstep(0.18, 0.85, air) - 0.46 * smoothstep(0.0, 0.16, down)
	_anim.part("turret").rotation.y = 0.38 * _turn * air
	_anim.part("spade").rotation.x = -0.48 * air
	_anim.part("core").scale = Vector3.ONE * (1.0 - 0.84 * air)
	var roll := PI * air + 0.12 * smoothstep(0.0, 0.045, down) - 0.12 * smoothstep(0.045, 0.1, down)
	return Basis(Vector3.UP, 0.47 * _turn * air) * Basis(Vector3.BACK, _side * roll)
