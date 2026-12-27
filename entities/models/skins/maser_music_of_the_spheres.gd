extends "res://entities/models/maser.gd"
## Music Of The Spheres (Flagship), a skin for Maser: an instrument maker in a
## canvas smock with a wooden fork, then a player in velvet with four glowing
## strings, then the whole sky in glass and gold with planets round the chest.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins):
##   _orbit[0..2]    the rings round the chest, from the inside out, each tilted its own way: spin one with rotate_object_local(Vector3.UP, angle). Form 1 has one planet on the first ring only, form 2 fills two, form 3 all three with seven planets
##   _cape           the base's cape pivot between the shoulder blades: rotation.x lifts it (positive)
##   _cape_low       its lower half, a child of _cape: rotation.x lifts it (positive)
##   _needle         the arm of the metronome on the back: rotation.z swings it, up to 0.5 each way
##   _strings[0..3]  the strings between the prongs, each fixed at its near end (from the top down): scale.z shortens one, rotation.x and rotation.y let it whip. Form 1 has only the first
## The base's _dish is empty here. TILT is how each ring rests.

const TILT: Array[Vector3] = [Vector3(0.22, 0, 0.16), Vector3(-0.30, 0, 0.24), Vector3(0.12, 0, -0.34)]
const STRING_Y: Array[float] = [0.045, 0.015, -0.015, -0.045]
## The slit and the strings in each form.
const LIGHT: Array[Color] = [Color("FFC872"), Color("EEE9FF"), Color("FFDF8E")]

var _orbit: Array[Node3D] = []
var _cape_low: Node3D
var _needle: Node3D
var _strings: Array[Node3D] = []


func _build() -> void:
	super()
	for t in TILT:
		var ring := pivot(Vector3(0, 0.44, 0), torso)
		ring.rotation = t
		_orbit.append(ring)
	_cape_low = pivot(Vector3(0, -0.14, -0.06), _cape)
	_needle = pivot(Vector3(0, 0.64, -0.285), torso)
	for y in STRING_Y:
		_strings.append(pivot(Vector3(0, y, 0.42), _fork))
	acts_recall = true


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var tone := LIGHT[form - 1]
	_rod_mat.emission = tone.lerp(Color.WHITE, clampf(0.45 * in_phase + 0.5 * charge, 0.0, 0.8))
	_slit_mat.emission = tone
	_play()


## The rings turn, the metronome keeps time and the strings tremble when struck.
func _play() -> void:
	for i in _orbit.size():
		_orbit[i].basis = Basis.from_euler(TILT[i]) * Basis(Vector3.UP, time * (0.55 - 0.13 * i) * (1.0 if i != 1 else -1.0))
	_needle.rotation.z = 0.42 * sin(time * 2.6)
	_cape_low.rotation.x = 0.6 * _cape.rotation.x + 0.03 * sin(time * 1.9 - 1.2)
	var struck := 0.4 * attack_kick + 0.3 * cast_env()
	for i in _strings.size():
		_strings[i].rotation = Vector3(0, 0.05 * struck * sin(time * (62.0 + 9.0 * i)), 0)
