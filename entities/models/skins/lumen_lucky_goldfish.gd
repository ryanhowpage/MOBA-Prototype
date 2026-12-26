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


func _pose(delta: float) -> void:
	super(delta)
	if _crown == null or time == 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.5) if dying else 1.0
	var beat := lerpf(sin(2.2 * time), sin(gait_phase * 1.5), move_blend)
	var push := sin(PI * maxf(attack_kick, cast_pulse))
	_tail.rotation = Vector3(0.05 * sin(time * 1.3), (0.24 + 0.16 * move_blend) * beat + 0.45 * push, 0.0) * live
	_dorsal.rotation = Vector3(0.0, 0.0, (0.07 * sin(time * 1.7) + 0.06 * beat) * live)
	var gulp := maxf(sin(time * 2.7), 0.0) * live + push
	_mouth.scale = Vector3(1.0 - 0.12 * gulp, 1.0 + 0.10 * gulp, 1.0 + 0.25 * gulp)
	if not dying:
		_drone.rotation.y -= 0.05 * beat
