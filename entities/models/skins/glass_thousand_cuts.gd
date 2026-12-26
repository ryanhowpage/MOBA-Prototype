extends "res://entities/models/glass.gd"
## Thousand Cuts, a skin for Glass: pivots of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). The
## two hovering knives are the hands of a clock, on Glass's own _hover.

var _gown_l: Node3D  ## Left half of the skirt, forms 1 and 3 (the ball gown, then hanging shards). Hangs on the thigh.
var _gown_r: Node3D  ## The right half.
var _petals_in: Node3D  ## Form 2: the short petals round the waist. Turns about Y, may spread and close.
var _petals_out: Node3D  ## Form 2: the wide ring of petals below them. Turns the other way.
var _petals_up: Node3D  ## Form 2: the few that drift round the shoulders.
var _wing_l: Node3D  ## Form 3: the left wing's root, at the shoulder blade. Folds about Y, lifts about Z.
var _wing_r: Node3D  ## Form 3: the right one.
var _wing_tip_l: Node3D  ## Form 3: the left wing's upper half, a child of the root.
var _wing_tip_r: Node3D  ## Form 3: the right one.
var _crown: Node3D  ## All forms: the tiara, later the crown of shards.
var _bow: Node3D  ## Form 1: the sash bow at the back with its two ends.


func _build() -> void:
	super()
	_gown_l = pivot(Vector3.ZERO, leg_l)
	_gown_r = pivot(Vector3.ZERO, leg_r)
	_petals_in = pivot(Vector3(0, 0.02, 0), hips)
	_petals_out = pivot(Vector3(0, -0.12, 0), hips)
	_petals_up = pivot(Vector3(0, 0.56, 0), torso)
	_wing_l = pivot(Vector3(0.07, 0.5, -0.15), torso)
	_wing_r = pivot(Vector3(-0.07, 0.5, -0.15), torso)
	_wing_tip_l = pivot(Vector3(0.24, 0.12, -0.03), _wing_l)
	_wing_tip_r = pivot(Vector3(-0.24, 0.12, -0.03), _wing_r)
	_crown = pivot(Vector3(0, 0.16, 0), head)
	_bow = pivot(Vector3(0, 0.14, -0.13), torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# A slow waltz: the petals wheel against each other, the wings breathe.
	_petals_in.rotation.y = 0.35 * sin(time * 0.6)
	_petals_out.rotation.y = -0.35 * sin(time * 0.6 + 0.4)
	_petals_up.rotation.y = 0.5 * sin(time * 0.45)
	_petals_out.position.y = -0.12 + 0.02 * sin(time * 1.4)
	_petals_up.position.y = 0.56 + 0.025 * sin(time * 1.1)
	var beat := 0.07 * sin(time * 1.5) + 0.22 * minf(stride_scale, 1.0)
	_wing_l.rotation = Vector3(0, beat, 0)
	_wing_r.rotation = Vector3(0, -beat, 0)
	_wing_tip_l.rotation = Vector3(0, 0.6 * beat, 0.05 * sin(time * 1.5 - 0.6))
	_wing_tip_r.rotation = Vector3(0, -0.6 * beat, -0.05 * sin(time * 1.5 - 0.6))
	_bow.rotation.x = 0.1 * minf(stride_scale, 1.0) + 0.03 * sin(time * 1.6)
