extends "res://entities/models/truss.gd"
## Master Builder, a Flagship skin for Truss: a surveyor with a paper plan, a
## scaffold tower, a castle of lines. The plan is on _claw and the pencil on
## _driver in every form. Pivots of its own, the same in all three forms:
##   _tubes           the quiver of rolled drawings at his right side
##   _scaffold        poles and rolls on his back / the scaffold's lower half /
##                    the brass dividers that carry the castle
##   _scaffold_top    the brass instrument / the scaffold's upper half / nothing.
##                    It rides on _scaffold: position.y -0.36 slides it down into it.
##   _bucket          the hoist's bucket on its rope (form 2), from the wheel
##   _castle          the whole castle (form 3), at the middle of its floor
##   _towers[0..3]    its corner towers: front left, front right, back left,
##                    back right, each at its own foot. scale.y 0 to 1 draws one.
##   _castle_top      the keep in the middle with the flag, at its foot

var _tubes: Node3D
var _scaffold: Node3D
var _scaffold_top: Node3D
var _bucket: Node3D
var _castle: Node3D
var _towers: Array[Node3D] = []
var _castle_top: Node3D


func _build() -> void:
	super()
	_tubes = pivot(Vector3(-0.3, 0.1, -0.33), _hull)
	_tubes.rotation = Vector3(-0.25, 0, 0.4)
	_scaffold = pivot(Vector3.ZERO, _frame)
	_scaffold_top = pivot(Vector3(0, 0.36, -0.035), _scaffold)
	_bucket = pivot(Vector3(0.425, 0.28, -0.015), _scaffold_top)
	_castle = pivot(Vector3(0, 0.2, -0.06), _frame)
	for z in [0.13, -0.13]:
		for x in [0.225, -0.225]:
			_towers.append(pivot(Vector3(x, 0, z), _castle))
	_castle_top = pivot(Vector3(0, 0, -0.01), _castle)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	# The bucket swings, the instrument looks about, the castle hangs in the air
	# and draws its towers again, one after another.
	_bucket.rotation = Vector3(0.1 * sin(time * 1.6) + 0.2 * move_blend, 0, 0.07 * sin(time * 1.3 + 1.0))
	if form == 1:
		_scaffold_top.rotation.y = 0.8 * sin(time * 0.5)
	_castle.position.y = 0.2 + 0.018 * sin(time * 1.3)
	_castle.rotation.y = 0.06 * sin(time * 0.7)
	for i in _towers.size():
		var t := fposmod(time * 0.125 - i * 0.25, 1.0)
		_towers[i].scale.y = 0.25 + 0.75 * ease01(t / 0.18)
