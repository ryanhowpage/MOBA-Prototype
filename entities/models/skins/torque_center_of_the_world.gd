extends "res://entities/models/torque.gd"
## Center Of The World, a skin for Torque: a mine cart, a hot drill, a molten core.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins). What
## turns on his back hangs on his own _wheel; his exhausts keep _cap_l and _cap_r.

const PLATES: Array[Vector3] = [Vector3(0.26, 0.5, 0.3), Vector3(-0.26, 0.5, 0.3), Vector3(0.46, 0.5, 0), Vector3(-0.46, 0.5, 0), Vector3(0.26, 0.5, -0.3), Vector3(-0.26, 0.5, -0.3)]

var _drill: Node3D  ## The bit in his right hand: turns round its own Y, the point is out past his knuckles. All forms.
var _core: Node3D  ## The round lamp or core in the middle of his chest: moves along Z, out of him. All forms.
## The six slabs round his chest: the cart's boards, basalt, crust with grass on it.
## 1 and 2 front left and right, 3 and 4 the sides, 5 and 6 the back. Each opens
## away from him and shuts by moving in. All forms.
var _plate_1: Node3D
var _plate_2: Node3D
var _plate_3: Node3D
var _plate_4: Node3D
var _plate_5: Node3D
var _plate_6: Node3D
var _bite := 0.0


func _build() -> void:
	super()
	var seat := pivot(Vector3.ZERO, _spanner)
	seat.rotation.x = deg_to_rad(195.0)
	_drill = pivot(Vector3(0, 0.345, 0), seat)
	_core = pivot(Vector3(0, 0.5, 0.285), torso)
	_plate_1 = pivot(PLATES[0], torso)
	_plate_2 = pivot(PLATES[1], torso)
	_plate_3 = pivot(PLATES[2], torso)
	_plate_4 = pivot(PLATES[3], torso)
	_plate_5 = pivot(PLATES[4], torso)
	_plate_6 = pivot(PLATES[5], torso)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	_bite = fmod(_bite + delta * (1.2 + 5.0 * minf(stride_scale, 1.0)), TAU)
	_drill.rotation.y = _bite
	# The slabs breathe over the heat of the later forms.
	var out := 0.006 * float(form - 1) * (1.0 + sin(time * 1.7))
	for i in 6:
		var p: Node3D = [_plate_1, _plate_2, _plate_3, _plate_4, _plate_5, _plate_6][i]
		p.position = PLATES[i] + Vector3(PLATES[i].x, 0, PLATES[i].z).normalized() * out
