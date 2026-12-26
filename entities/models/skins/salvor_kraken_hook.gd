extends "res://entities/models/salvor.gd"
## Kraken Hook, a skin for Salvor: a brass kraken helmet, six arms of the real
## thing growing round his winch, and a ship's anchor for a hook (_hook).
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

## The big arms, at their roots on his back: 0 to 2 on his left from top to
## bottom, 3 to 5 on his right. rotation.z raises one (left: positive),
## rotation.y sweeps it forward (left: negative).
var _arms: Array[Node3D] = []
## The outer half of each, from its middle joint: same axes as the root, so
## more rotation.z curls it up. Children of _arms.
var _arm_tips: Array[Node3D] = []
## The four arms hanging from the helmet like a beard, from his right to his left.
var _beard: Array[Node3D] = []
## The helmet's two fins. rotation.z flaps one (left: positive lifts it).
var _fin_l: Node3D
var _fin_r: Node3D


func _build() -> void:
	super()
	for s in [1.0, -1.0]:
		for y in [0.62, 0.50, 0.38]:
			_arms.append(pivot(Vector3(0.26 * s, y, -0.30), torso))
			var i := (_arms.size() - 1) % 3
			var mid: Vector3 = [Vector3(0.27, 0.27, 0.02), Vector3(0.38, 0.06, 0.06), Vector3(0.36, -0.13, 0.08)][i]
			_arm_tips.append(pivot(Vector3(mid.x * s, mid.y, mid.z), _arms[-1]))
	for x in [-0.165, -0.055, 0.055, 0.165]:
		_beard.append(pivot(Vector3(x, -0.13, 0.20), head))
	_fin_l = pivot(Vector3(0.17, 0.42, -0.14), head)
	_fin_r = pivot(Vector3(-0.17, 0.42, -0.14), head)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var live := 1.0 - smoothstep(0.0, 0.5, death_t) if dying else 1.0
	for i in 6:
		var s := 1.0 if i < 3 else -1.0
		var w := time * 1.25 + i * 1.15
		_arms[i].rotation = Vector3(0.08 * sin(w * 0.8), -s * (0.10 * sin(w) + 0.30 * cast_pulse + 0.16 * attack_kick), s * (0.11 * sin(w + 0.7) + 0.16 * cast_pulse)) * live
		_arm_tips[i].rotation = Vector3(0, -s * 0.16 * sin(w - 0.9), s * (0.20 * sin(w - 0.4) + 0.30 * cast_pulse)) * live
	for i in 4:
		var w := time * 1.8 + i * 1.4
		_beard[i].rotation = Vector3(-0.05 + 0.08 * sin(w) - 0.10 * move_blend, 0, 0.07 * sin(w * 0.8) + (i - 1.5) * 0.06 * cast_pulse) * live
	_fin_l.rotation.z = (0.10 * sin(time * 1.5) + 0.25 * cast_pulse) * live
	_fin_r.rotation.z = -_fin_l.rotation.z
