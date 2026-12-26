extends "res://entities/models/ballast.gd"
## Elephant Caravan, a skin for Ballast: pivots of its own. The howdah rides on
## the container's pivot (_crate), so it shrugs, drops and flies as that does.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

const LAMP := 2.6  ## How bright the lanterns burn.
var _ear_l: Node3D  ## The elephant mask's ears, at their front edges.
var _ear_r: Node3D
var _trunk: Node3D  ## The trunk, at the brow.
var _trunk_mid: Node3D  ## Halfway down it.
var _trunk_tip: Node3D  ## The last bend.
var _trunk_end: Node3D  ## Its curled end.
var _canopy: Node3D  ## The howdah's roof, at the top of its posts.
var _lamps: Array[Node3D] = []  ## The four lanterns under the corners of the roof: front left, front right, back left, back right.
var _lamp_mats: Array[StandardMaterial3D] = []  ## Their flames. They go out one by one in his death.


func _build() -> void:
	super()
	_ear_l = pivot(Vector3(0.17, 0.1, -0.02), head)
	_ear_r = pivot(Vector3(-0.17, 0.1, -0.02), head)
	_trunk = pivot(Vector3(0, 0.02, 0.24), head)
	_trunk_mid = pivot(Vector3(0, -0.22, 0.1), _trunk)
	_trunk_tip = pivot(Vector3(0, -0.2, 0.02), _trunk_mid)
	_trunk_end = pivot(Vector3(0, -0.16, 0.03), _trunk_tip)
	_canopy = pivot(Vector3(0, 0.42, 0), _crate)
	for z in [0.36, -0.36]:
		for x in [0.5, -0.5]:
			_lamps.append(pivot(Vector3(x, -0.02, z), _canopy))
			_lamp_mats.append(DarkRelay.glow_mat(Color("FFC860"), LAMP))


func _pose(delta: float) -> void:
	super(delta)
	if not dying:
		# Candle flames, each with its own unsteady light.
		for i in _lamp_mats.size():
			_lamp_mats[i].emission_energy_multiplier = LAMP * (1.0 + 0.12 * sin(time * (7.0 + i) + i * 2.0))


## The lanterns count as lights that fade, so a revive lights them again.
func on_death() -> void:
	var first := not dying
	super()
	if first:
		for m in _lamp_mats:
			_death_glow[m] = LAMP


## The lanterns go out one after the other.
func _death_extra(d: float) -> void:
	super(d)
	for i in _lamp_mats.size():
		_lamp_mats[i].emission_energy_multiplier = LAMP * (1.0 - ease01((d - 0.25 - 0.17 * i) / 0.1))
