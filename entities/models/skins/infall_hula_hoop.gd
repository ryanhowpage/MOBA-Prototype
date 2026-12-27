extends "res://entities/models/infall.gd"
## Hula Hoop, a skin for Infall: her own moves, with four striped hoops for the
## disc (tools/voyager_meshes/skins/infall_hula_hoop.py). `_gas` is not drawn.

var _hoops: Array[Node3D] = []  ## Four hoops round her waist, from the smallest (0) to the widest (3), each tilting a little on its own.


func _build() -> void:
	super()
	_gas.visible = false
	for i in 4:
		_hoops.append(pivot(Vector3.ZERO, _disc))


func _pose(delta: float) -> void:
	super(delta)
	for i in 4:
		var w := _turn * (1.5 - 0.22 * i) + i * 1.6
		var lean := 0.10 + 0.03 * i
		# A hoop rolls round a waist: it leans a different way at every moment.
		_hoops[i].rotation = Vector3(lean * sin(w), 0, lean * cos(w))
		_hoops[i].rotate_object_local(Vector3.UP, _turn * (1.1 + 0.15 * i))
		_hoops[i].position = Vector3(cos(w), 0, -sin(w)) * 0.02 * (i + 1)
