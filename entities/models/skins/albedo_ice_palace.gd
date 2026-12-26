extends "res://entities/models/albedo.gd"
## Ice Palace, a skin for Albedo. The four palace towers are his reflector
## panels, so everything the default does with them works here too. Pivots of
## its own, for the animators:
##   _rose  the rose window behind his helm; it can turn like a wheel
##          (rotation.z) and lean with a hit. Its center is the pivot.
##   _snow_l, _snow_r  the snow on each shoulder; it can slide off or drop
## His own that matter here: _panel_nodes[0..3] (the towers, his right to his
## left, pivot at the foot), _sail (the frosted cloth behind), _shield.

var _rose: Node3D
var _snow_l: Node3D
var _snow_r: Node3D


func _build() -> void:
	super()
	_rose = pivot(Vector3(0, 1.42, -0.215), torso)
	_snow_l = pivot(Vector3(0.05, 0.16, 0), arm_l)
	_snow_r = pivot(Vector3(-0.05, 0.16, 0), arm_r)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	# The window turns with the light: slowly, and once round on White Out.
	var spin := 0.12 * time
	if cast_pulse > 0.0 and cast_key == "R":
		spin += TAU * 0.5 * ease01(cast_t())
	_rose.rotation = Vector3(-0.10 * attack_kick + 0.12 * gait_wave(-0.4) * 0.4, 0, fposmod(spin, TAU))
