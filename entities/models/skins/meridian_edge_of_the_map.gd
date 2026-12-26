extends "res://entities/models/meridian.gd"
## Edge Of The Map, a skin for Meridian: a mapmaker, the monsters in the ink, and
## the giant the map was drawn on. The pivots hold parts of the skin's mesh
## (tools/voyager_meshes/skins/meridian_edge_of_the_map.py). A pivot is empty in
## the forms that have no part for it.

var _serpent: Node3D  ## Forms 2 and 3: the ink serpent that swims round their waist. Turns about Y.
var _jaw: Node3D  ## Its lower jaw. Opens about X (positive).
var _kraken: Node3D  ## Form 2: ink arms rising behind the shoulders. Sways about Z.
var _rose: Node3D  ## Form 3: the compass rose behind their head. Turns about Z.
var _mantle_low: Node3D  ## The lower half of the mantle. Swings about X.

const HEAD_AT := Vector3(0.0, 0.10, 0.47)


func _build() -> void:
	super()
	_serpent = pivot(Vector3(0, 0.12, 0), hips)
	_jaw = pivot(HEAD_AT, _serpent)
	_kraken = pivot(Vector3(0, 0.50, -0.20), torso)
	_rose = pivot(Vector3(0, 0.05, -0.21), head)
	_mantle_low = pivot(Vector3(0, -0.62, -0.12), _mantle)


func _pose(delta: float) -> void:
	super(delta)
	if time <= 0.0:
		return
	var spell := cast_env() if cast_pulse > 0.0 else 0.0
	_serpent.rotation = Vector3(0.05 * sin(time * 0.9), -time * 0.55 - spell * 1.6, 0.05 * cos(time * 0.8))
	_serpent.position = Vector3(0, 0.12 + 0.025 * sin(time * 1.4), 0)
	_jaw.rotation.x = 0.10 + 0.06 * sin(time * 1.7) + 0.35 * maxf(spell, attack_kick)
	_kraken.rotation = Vector3(0.05 * sin(time * 1.0), 0, 0.06 * sin(time * 0.8))
	_rose.rotation.z = 0.35 * sin(time * 0.35) + spell * 0.8
	_mantle_low.rotation = Vector3(0.14 * move_blend + 0.05 * sin(time * 1.3 - 0.9), 0, 0.05 * sin(gait_phase - 0.9) * move_blend)
