extends "res://entities/models/meridian.gd"
## Star Atlas, a skin for Meridian: a wide hat over the sealed helmet, a long
## coat sewn with gold constellations, and a globe with its ring on the staff.
## Three small planets circle the waist on the old globe-grid (_grid). The
## pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _hat: Node3D  ## The wide hat. Tips about X (plus is over the face).
var _globe: Node3D  ## The globe at the head of the staff. Turns about Y; it can roll off.
var _globe_ring: Node3D  ## The gold ring round the globe with its two small moons.
var _coat_l: Node3D  ## Left front tail of the coat. Swings about X and Z.
var _coat_r: Node3D  ## Right front tail.
var _coat_b: Node3D  ## The back of the coat, shoulders to shin. Swings about X.
var _lines: Array[Node3D] = []  ## The gold constellations: left tail, right tail, back high, back middle, back low. Scale to 0 and one goes out.
var _pages: Array[Node3D] = []  ## Two loose pages at the left hip. Flutter about X and Z.


func _build() -> void:
	super()
	_hat = pivot(Vector3(0, 0.09, 0), head)
	_globe = pivot(Vector3(0, 1.44, 0), _staff)
	_globe_ring = pivot(Vector3(0, 1.44, 0), _staff)
	_coat_l = pivot(Vector3(0.12, 0.12, 0.1), hips)
	_coat_r = pivot(Vector3(-0.12, 0.12, 0.1), hips)
	_coat_b = pivot(Vector3(0, 0.7, -0.17), torso)
	_lines.append(pivot(Vector3(0.1, -0.35, 0.1), _coat_l))
	_lines.append(pivot(Vector3(-0.1, -0.35, 0.1), _coat_r))
	_lines.append(pivot(Vector3(0, -0.22, -0.06), _coat_b))
	_lines.append(pivot(Vector3(0, -0.62, -0.14), _coat_b))
	_lines.append(pivot(Vector3(0, -1.02, -0.24), _coat_b))
	for i in 2:
		_pages.append(pivot(Vector3(0.2, 0.08 - 0.03 * i, 0.06 - 0.12 * i), hips))


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	var lag := sin(gait_phase - 0.6) * move_blend
	var air := sin(time * 1.2)
	_globe.rotation.y = time * 0.7
	_globe_ring.rotation = Vector3(0.42 + 0.06 * sin(time * 0.8), -time * 0.9, 0.3)
	_hat.rotation = Vector3(0.03 * air, 0, 0)
	_coat_l.rotation = Vector3(-0.05 * absf(lag) + 0.03 * air, 0, 0.03 + 0.05 * lag + 0.06 * spell)
	_coat_r.rotation = Vector3(-0.05 * absf(lag) - 0.03 * air, 0, -0.03 + 0.05 * lag - 0.06 * spell)
	_coat_b.rotation = Vector3(0.03 + 0.2 * move_blend + 0.03 * air + 0.12 * spell, 0, 0.03 * lag)
	for i in 2:
		_pages[i].rotation = Vector3(0.25 * move_blend + 0.1 * sin(time * 2.1 + i * 2.0), 0, 0.12 + 0.12 * absf(sin(time * 1.4 + i)))
