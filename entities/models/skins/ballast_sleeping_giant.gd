extends "res://entities/models/ballast.gd"
## Sleeping Giant, a Flagship skin for Ballast: a mossy boulder, a waking wood,
## a hill village. The hill rides on the container's pivot (_crate), so it
## shrugs, drops and flies as that does. The pivots hold parts of the skin's
## mesh (tools/voyager_meshes/skins). _hook is a sheep bell and _straps is ivy
## in every form; _ledger is a pouch, a birdhouse, then a lantern.

var _beard: Node3D  ## His mossy beard, at the chin. rotation.x 0.5 and position.y -0.03 open his yawn.
var _trees: Array[Node3D] = []  ## What stands on his left and right shoulders: waking trees (form 2), cottages (form 3).
var _woods: Array[Node3D] = []  ## The trees on the hill's left and right halves (a sapling in form 1, all in form 2, a few in form 3).
var _birds: Array[Node3D] = []  ## Three birds (forms 2 and 3), each at its own middle, circling the hill.
var _mill: Node3D  ## The windmill's sails (form 3). They turn round Z.
var _flock: Node3D  ## All the sheep (form 3).
## The village's lit windows in five groups that can go dark one by one: low
## houses left, low houses right and church, mill and front, upper houses, lanterns.
var _house_mats: Array[StandardMaterial3D] = []


func _build() -> void:
	super()
	_beard = pivot(Vector3(0, -0.06, 0.1), head)
	for s in [1.0, -1.0]:
		_trees.append(pivot(Vector3(0.3 * s, 0.93, 0), torso))
		_woods.append(pivot(Vector3(0.18 * s, -0.12, 0), _crate))
	for i in 3:
		_birds.append(pivot(Vector3(0.3, 0.6, 0), _crate))
	_mill = pivot(Vector3(0.235, 0.315, 0.115), _crate)
	_flock = pivot(Vector3(0, -0.15, 0), _crate)
	for i in 5:
		_house_mats.append(DarkRelay.glow_mat(Color("FFC868"), 2.2))


func _pose(delta: float) -> void:
	super(delta)
	if not dying:
		light_windows(1.0)
	_mill.rotation.z = -time * 0.9
	for i in _birds.size():
		var a := time * (0.9 + 0.12 * i) + i * TAU / 3.0
		_birds[i].position = Vector3(sin(a) * 0.5, 0.42 + 0.12 * i + 0.04 * sin(time * 2.0 + i), cos(a) * 0.36)
		_birds[i].rotation = Vector3(0, a + PI * 0.5, 0.25 * sin(time * 9.0 + i * 2.0))
	for i in _trees.size():
		_trees[i].rotation.z = 0.05 * sin(time * 1.1 + i * 2.0) - _crate.rotation.z
	for i in _woods.size():
		_woods[i].rotation.z = 0.025 * sin(time * 0.9 + i * 1.3)
	_beard.rotation.x = 0.06 * sin(time * 1.2) + 0.25 * attack_kick


## The windows go dark one by one, so they count among the lights that fade.
func on_death() -> void:
	super()
	for m in _house_mats:
		_death_glow[m] = 2.2


## The windows go dark one group after another as he settles. In a recall,
## light_windows(1.0 to 0.0) does the same.
func _death_extra(d: float) -> void:
	super(d)
	light_windows(1.0 - clampf((d - 0.1) / 0.7, 0.0, 1.0))


## How many of the village's windows are lit: 1 all of them, 0 none.
func light_windows(share: float) -> void:
	for i in _house_mats.size():
		_house_mats[i].emission_energy_multiplier = 2.2 * clampf(share * _house_mats.size() - i, 0.0, 1.0)
