extends "res://entities/models/tardigrade.gd"
## Caterpillar, an Orbit skin for Tardigrade. The pivots hold parts of the
## skin's mesh (tools/voyager_meshes/skins/tardigrade_caterpillar.py) and rest
## at zero turn. Dry (_husk) he is a chrysalis.

var _feeler_l: Node3D  ## Two bobbing feelers on his brow. x and z.
var _feeler_r: Node3D
var _leaf: Node3D  ## The leaf he wears for a cape, hinged at his shoulders. x lifts it.


func _build() -> void:
	super()
	var chest_at := _at(0, 0.1, 0.95)
	var head_at := _at(0, -0.42, 1.5)
	_feeler_l = pivot(_at(0.13, -0.60, 1.80) - head_at, head)
	_feeler_r = pivot(_at(-0.13, -0.60, 1.80) - head_at, head)
	_leaf = pivot(_at(0, 0.04, 1.62) - chest_at, _chest)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0 or dying:
		return
	var still := idle_weight()
	var jolt := 0.5 * attack_kick + 0.6 * (cast_env() if cast_pulse > 0.0 else 0.0)
	for i in 2:
		var f: Node3D = [_feeler_l, _feeler_r][i]
		f.rotation = Vector3(0.13 * sin(time * 2.1 + i * 0.9) + 0.22 * gait_wave(-0.3 - 0.2 * i) - jolt, 0, 0.10 * sin(time * 1.5 + i * 2.0) * still)
	_leaf.rotation = Vector3(-0.03 * sin(time * 1.1) * still - 0.05 * absf(gait_wave(-0.4)) - 0.12 * jolt, 0, 0.03 * sin(time * 0.8) * still)
