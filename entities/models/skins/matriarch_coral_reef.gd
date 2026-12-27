extends "res://entities/models/matriarch.gd"
## Coral Reef, a Deep Space skin for Matriarch. The pivots hold parts of the
## skin's mesh (tools/voyager_meshes/skins/matriarch_coral_reef.py) and rest at
## zero turn. Ears (_ear_l, _ear_tip_l ...) and trunk (_trunk, seven joints)
## are her own.

var _lid: Node3D  ## The clam's upper shell, hinged behind the seat, open at rest. rotation.x 1.75 shuts it over the seat (only when nobody rides).
var _fish: Array[Node3D] = []  ## Three schools of small fish, each at its own middle, nose to +Z. They swim round her.
var _fins: Array[Node3D] = []  ## The second half of each school: turn y a little to make them swim.
var _anemones: Array[Node3D] = []  ## Four anemones: brow, left shoulder, right flank, rump. They sway: x and z.


func _build() -> void:
	super()
	_lid = _joint(Vector3(0, 0.76, 2.24), _seat, Vector3(0, 0.34, 2.20))
	for i in 3:
		var f := pivot(_fish_at(i, 0.0), self)
		_fish.append(f)
		_fins.append(pivot(Vector3.ZERO, f))
	_anemones.append(_joint(Vector3(0.05, -1.06, 2.52), head, Vector3(0, -0.92, 2.0)))
	_anemones.append(_joint(Vector3(0.40, -0.44, 2.04), _body, Vector3(0, 0.15, 1.45)))
	_anemones.append(_joint(Vector3(-0.55, 0.42, 1.83), _body, Vector3(0, 0.15, 1.45)))
	_anemones.append(_joint(Vector3(0.14, 1.06, 1.98), _body, Vector3(0, 0.15, 1.45)))
	acts_recall = true


## Where school `i` is at `t` seconds on its round.
static func _fish_at(i: int, t: float) -> Vector3:
	var pace: float = [0.5, 0.42, 0.58][i]
	var tall: float = [1.62, 0.95, 1.3][i]
	var a := 0.9 + i * TAU / 3.0 + t * pace
	return Vector3(sin(a) * 0.86, tall + 0.07 * sin(t * 0.9 + i * 2.0), cos(a) * 1.02)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var still := idle_weight()
	_lid.rotation.x = 0.06 * sin(time * 0.8) * still + 0.05 * gait_wave(0.3)
	for i in 3:
		_fish[i].position = _fish_at(i, time)
		var ahead := _fish_at(i, time + 0.1) - _fish[i].position
		_fish[i].rotation = Vector3(0, atan2(ahead.x, ahead.z), 0)
		_fins[i].rotation.y = 0.22 * sin(time * 7.0 + i * 2.0)
	for i in 4:
		_anemones[i].rotation = Vector3(0.14 * sin(time * 1.2 + i * 1.7) + 0.12 * gait_wave(-0.4 * i), 0, 0.12 * sin(time * 0.9 + i))
