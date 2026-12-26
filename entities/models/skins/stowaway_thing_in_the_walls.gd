extends "res://entities/models/stowaway.gd"
## Thing In The Walls, a skin for Stowaway: a kid's drawing of a monster, then a
## beast of lost luggage, then a tall smiling shadow with doors for ribs. The
## pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/stowaway_thing_in_the_walls.py).

var _face: Node3D  ## The whole monster head, in every form.
var _jaw: Node3D  ## The lower jaw (second form: the open suitcase's bottom half). Opens about X.
var _doors_l: Array[Node3D] = []  ## Third form: the three left rib doors, top to bottom, hinged at the side. Open about Y (positive).
var _doors_r: Array[Node3D] = []  ## Third form: the three right ones. Open about Y (negative).


func _build() -> void:
	super()
	_face = pivot(Vector3(0, 0, 0), head)
	_jaw = pivot(Vector3(0, -0.05, -0.06), _face)
	for i in 3:
		_doors_l.append(pivot(Vector3(0.15 - 0.012 * i, 0.5 - 0.15 * i, 0.115), torso))
		_doors_r.append(pivot(Vector3(-0.15 + 0.012 * i, 0.5 - 0.15 * i, 0.115), torso))


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	_jaw.rotation.x = 0.05 + 0.04 * sin(time * 2.6) + 0.3 * attack_kick + 0.45 * spell
	_face.rotation.z = 0.05 * sin(time * 1.3)
	for i in 3:
		# They creak open a crack one after another, and fly open on a spell.
		var crack := 0.16 + 0.12 * sin(time * 1.1 + i * 1.9) + 1.1 * spell + 0.35 * attack_kick
		if dying:
			crack = 0.0
		_doors_l[i].rotation.y = crack
		_doors_r[i].rotation.y = -crack
