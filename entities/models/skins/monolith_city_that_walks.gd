extends "res://entities/models/monolith.gd"
## City That Walks, a Flagship skin for Monolith: a house, a street, a skyline.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). Each
## of his own loose pieces carries something else in every form:
##   _corner  the chimney / chimneys with a cat / the airship
##   _vine    a flower basket / a shop sign / a neon sign, hanging
##   _cables  nothing / the washing line behind him / nothing
##   _gimbal  nothing / nothing / the hands of the clock
##   _debris  bricks, mailbox, flower pot, dollhouse / mailbox, tree, bicycle,
##            tram / four small towers

## Three floors on the plinth (which stays on _slab): ground, middle, top with
## the roof. Each starts at the slab's own origin, so position.y -0.4 slides a
## floor down into the one below. The door, clock hands and trains ride on
## their floors, the chimney or airship (_corner) and the hanging sign (_vine) on the top one.
var _floors: Array[Node3D] = []
var _door: Node3D  ## The front door (forms 1 and 2), hinged on his right. rotation.y -1.6 is wide open.
var _trains: Node3D  ## Both trains on the elevated line (form 3). rotation.y drives them round.


func _build() -> void:
	super()
	for i in 3:
		_floors.append(pivot(Vector3.ZERO, _slab))
	_door = pivot(Vector3(-0.1, 0.5, 0.29), _floors[0])
	_trains = pivot(Vector3(0, 1.0, 0.01), _floors[1])
	_gimbal.reparent(_floors[1], false)
	_cables.reparent(_floors[1], false)
	_corner.reparent(_floors[2], false)
	_vine.reparent(_floors[2], false)


func _pose(delta: float) -> void:
	super(delta)
	_trains.rotation.y = -time * 0.55
	if form == 3 and time > 0.0:
		# The clock keeps time, a minute for every second.
		_gimbal.rotation.z = -time * TAU / 60.0
	# It swings open for a cast and claps shut on a hit.
	var open := cast_env() if cast_pulse > 0.0 else 0.0
	_door.rotation.y = -0.9 * open - 0.5 * windup_blend
