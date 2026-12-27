extends "res://entities/models/infall.gd"
## Nautilus, a skin for Infall: a brass diver who lives in a great striped
## shell. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/infall_nautilus.py) and rest at zero turn unless
## the line says otherwise. The four links of her `_tail` and the three of her
## `_cable` carry nothing here; `_rocks` holds the little fish bones that ride
## in the disc, and the disc is glowing sea dust.

var _shell: Node3D  ## The whole shell, hung from her waist. Turn x to swing it back (positive) or forward, z to tilt it sideways.
var _hatch: Node3D  ## The leathery hood at the back of the shell's mouth, hinged at its rear edge. At rest it stands open behind her; turn x forward (up to 1.5) to close it over the mouth.
var _feelers: Array[Node3D] = []  ## Six soft feelers from the collar, from her left (0) round the front to her right (5). Each rests with its y turn facing outward, so x lifts it out (negative) or tucks it in to the chest, z sways it.
var _feelers_low: Array[Node3D] = []  ## The lower half of each feeler, a child of the upper one: the same turns.
var _lamps: Array[Node3D] = []  ## The two lamps on the sides of the helmet, left (0) and right (1): turn y to aim, x to nod.

const FEELER_AT := [74.0, 44.0, 15.0, -15.0, -44.0, -74.0]
## The gas of the disc: sea green dust with a pearl edge.
const DUST := [Color("1f6f68"), Color("7fd9c4"), Color("fff3dc")]


func _build() -> void:
	super()
	_shell = pivot(Vector3(0, -0.02, 0), _body)
	_hatch = pivot(Vector3(0, 0.02, -0.215), _shell)
	for i in 6:
		var a := deg_to_rad(FEELER_AT[i])
		var up := pivot(Vector3(sin(a) * 0.235, 0.505, cos(a) * 0.19 + 0.004), torso)
		up.rotation.y = a
		_feelers.append(up)
		_feelers_low.append(pivot(Vector3(0, -0.17, 0.075), up))
	for s: float in [1.0, -1.0]:
		_lamps.append(pivot(Vector3(0.232 * s, 0.10, 0.03), head))
	for i in 3:
		_gas_mat.set_shader_parameter(["deep", "mid", "hot"][i], DUST[i])


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var tide := _drift * 1.15
	_shell.rotation = Vector3(_tail[0].rotation.x * 0.55, 0, _tail[0].rotation.z * 0.6)
	_hatch.rotation.x = 0.06 * sin(tide) - 0.10 * move_blend
	for i in 6:
		var lag := tide * 1.3 - i * 0.9
		_feelers[i].rotation.x = -0.10 + 0.12 * sin(lag) + 0.25 * move_blend - 0.5 * attack_kick
		_feelers[i].rotation.z = 0.10 * cos(lag * 0.8)
		_feelers_low[i].rotation = Vector3(0.22 * sin(lag - 0.9) - 0.4 * attack_kick, 0, 0.16 * cos(lag * 0.8 - 0.8))
	for l in _lamps:
		l.rotation.y = 0.12 * sin(tide * 0.6)
