extends "res://entities/models/umbra.gd"
## The Count, a skin for Umbra: pivots and moves of its own.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _collar: Node3D  ## The tall collar, both layers.
## The bat wings, at the shoulder blades. rotation.y folds one back (left:
## positive, right: negative), rotation.z lifts it (left: positive).
var _wing_l: Node3D
var _wing_r: Node3D
var _cape: Node3D  ## The cape. Its lower half also follows the legs a little.


func _build() -> void:
	super()
	_collar = pivot(Vector3(0, 0.6, -0.2), torso)
	_wing_l = pivot(Vector3(0.14, 0.5, -0.24), torso)
	_wing_r = pivot(Vector3(-0.14, 0.5, -0.24), torso)
	_cape = pivot(Vector3(0, 0.6, -0.2), torso)


func _pose(delta: float) -> void:
	super(delta)
	_cape.rotation = _mantle.rotation
	var fold := 0.0
	var lift := 0.0
	if time > 0.0:
		lift = 0.05 * sin(time * 1.1) + 0.1 * move_blend * sin(gait_phase)
		fold = 0.12 * move_blend + 0.25 * attack_kick
	if cast_pulse > 0.0:
		var t := cast_t()
		var w := cast_env()
		match cast_key:
			"Q":
				# Thrown wide, then swept in with the fists.
				fold = lerpf(0.3, -1.05, ease01((t - 0.06) / 0.14)) * w
			"W", "R":
				fold = -0.2 * w
				lift += 0.42 * w * ease01(t / 0.2)
			"E":
				fold = 0.75 * w
				lift -= 0.25 * w
	_wing_l.rotation = Vector3(0.0, fold, lift)
	_wing_r.rotation = Vector3(0.0, -fold, -lift)


func _death_extra(d: float) -> void:
	super(d)
	var sink := ease01(d / 0.6)
	_wing_l.rotation = Vector3(0.0, 0.7 * sink, -0.6 * sink)
	_wing_r.rotation = Vector3(0.0, -0.7 * sink, 0.6 * sink)
