extends "res://entities/models/orrery.gd"
## Music Box Ballerina, a skin for Orrery: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## She stands on the music box's round lid, this high off the floor.
const LID := 0.07

var _skirt: Node3D  ## The layered skirt.
var _crown: Node3D  ## The small gold crown.
var _bow: Node3D  ## The bow at her back.
var _box: Node3D  ## The round lid under her feet. It turns.
var _crank: Node3D  ## The crank at its right side. It turns round X.


func _build() -> void:
	super()
	_skirt = pivot(Vector3(0, 0.1, 0), hips)
	_crown = pivot(Vector3(0, 0.2, 0.02), head)
	_bow = pivot(Vector3(0, 0.12, -0.2), torso)
	_box = pivot(Vector3.ZERO)
	_crank = pivot(Vector3(0.475, 0.04, 0))
	_lift()


func _pose(delta: float) -> void:
	super(delta)
	if dying:
		return
	_lift()
	var run := minf(stride_scale, 1.0)
	var swing := sin(gait_phase) * run
	_skirt.rotation = Vector3(0.05 * run + 0.03 * swing, 0.0, 0.05 * sin(gait_phase - 0.6) * run)
	_box.rotation.y = -time * 0.35
	_crank.rotation.x = time * 1.6


func _lift() -> void:
	hips.position.y += LID
	for o in _planets:
		o.position.y += LID


func _death_extra(d: float) -> void:
	super(d)
	_lift()
