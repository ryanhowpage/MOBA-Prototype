extends "res://entities/models/kite.gd"
## Sky Whale (Flagship), a skin for Kite: paper kites, silk birds, then a small
## whale that holds everyone's strings. The three drones fly as they always do
## (a kite or a bird rides on each). Pivots of its own, for the animators:
##   _kite                   the big paper kite on her back (form 1), in the torso's space
##   _bird_l[i], _bird_r[i]  the wings of bird i (forms 2 and 3): rotation.x beats them
##   _wing_l, _wing_r        the feather cape, half on each shoulder (form 2): rotation.z spreads it
##   _whale                  the whale (form 3), in the torso's space: swims, nods and rolls
##   _fin_l, _fin_r          its side fins: rotation.z flaps them
##   _fluke                  its tail: rotation.x beats it
## The strings of light (form 3) are drawn by _string_up() from the whale to
## her hand and to the birds, wherever those are.

const WHALE := Vector3(0, 0.94, -0.47)
const HOLD := Vector3(0, -0.13, 0.045)

var _bird_l: Array[Node3D] = []
var _bird_r: Array[Node3D] = []
var _kite: Node3D
var _wing_l: Node3D
var _wing_r: Node3D
var _whale: Node3D
var _fin_l: Node3D
var _fin_r: Node3D
var _fluke: Node3D
var _strings: Array[MeshInstance3D] = []


func _build() -> void:
	super()
	for d in _drones:
		var bird := d.get_child(0) as Node3D
		_bird_l.append(pivot(Vector3(0, 0.032, 0.03), bird))
		_bird_r.append(pivot(Vector3(0, 0.032, -0.03), bird))
	_kite = pivot(Vector3(0, 0.62, -0.2), torso)
	_wing_l = pivot(Vector3(0.05, 0.68, -0.2), torso)
	_wing_r = pivot(Vector3(-0.05, 0.68, -0.2), torso)
	_whale = pivot(WHALE, torso)
	_fin_l = pivot(Vector3(0.14, -0.055, 0.1), _whale)
	_fin_r = pivot(Vector3(-0.14, -0.055, 0.1), _whale)
	_fluke = pivot(Vector3(0, 0.02, -0.42), _whale)
	var light := DarkRelay.glow_mat(Color("CFEFFF"), 1.6)
	for i in 4:
		var line := part(cyl(0.006, 0.006, 1.0, 5), light)
		line.visible = false
		_strings.append(line)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var cast := cast_env() if cast_pulse > 0.0 else 0.0
	for i in _bird_l.size():
		var beat := 0.12 + 0.55 * sin(time * (5.0 + 3.0 * cast) + i * 2.1)
		_bird_l[i].rotation.x = -beat
		_bird_r[i].rotation.x = beat
	_kite.rotation = Vector3(0.05 * sin(time * 1.9) + 0.18 * move_blend, 0, 0.05 * sin(time * 1.3))
	var spread := 0.05 + 0.04 * sin(time * 2.1) + 0.30 * move_blend + 0.45 * cast
	_wing_l.rotation = Vector3(0.10 * move_blend, 0, spread)
	_wing_r.rotation = Vector3(0.10 * move_blend, 0, -spread)
	var swim := sin(time * 1.5)
	_whale.position = WHALE + Vector3(0.05 * sin(time * 0.7), 0.035 * sin(time * 1.5 - 0.9), 0.04 * cast)
	_whale.rotation = Vector3(-0.10 * cos(time * 1.5 - 0.9) - torso.rotation.x * 0.7, 0.12 * sin(time * 0.7 + 0.5), 0.08 * sin(time * 0.7))
	_fluke.rotation.x = 0.38 * swim
	var flap := 0.22 * sin(time * 1.5 + 0.8) - 0.3 * cast
	_fin_l.rotation.z = flap
	_fin_r.rotation.z = -flap
	_string_up()


## Ties the whale's strings: to her steering hand, and to the three birds.
func _string_up() -> void:
	var from := _place(_whale) * HOLD
	var ends := [_place(hand_l) * Vector3(0, -0.06, 0)]
	for d in _drones:
		ends.append(_place(d.get_child(0) as Node3D) * Vector3(0.05, 0.07, 0))
	for i in _strings.size():
		var line := _strings[i]
		line.visible = form == 3 and not dying
		var to: Vector3 = ends[i] - from
		var along := to.length()
		if not line.visible or along < 0.02:
			line.visible = false
			continue
		var up := to / along
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		line.transform = Transform3D(Basis(side, up * along, side.cross(up)), from + to * 0.5)


## Where `n` is drawn, in the model's space.
func _place(n: Node3D) -> Transform3D:
	return sculpted.drawn_xform(n) if sculpted != null else BlendedBody.model_xform(self, n)
