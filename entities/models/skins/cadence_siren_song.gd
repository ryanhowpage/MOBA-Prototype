extends "res://entities/models/cadence.gd"
## Siren Song, a skin for Cadence: the fins at her head open and close with her
## breath and flare on every note. The fins of the skirt hang on _fins (long
## behind, like a tail), her hair on _braid.
## The pivots hold parts of the skin's mesh (tools/voyager_meshes/skins).

var _fin_l: Node3D  ## The fin at the left of the head.
var _fin_r: Node3D  ## The right one.
var _crest: Node3D  ## The fin along the top.


func _build() -> void:
	super()
	_fin_l = pivot(Vector3(0.150, 0.01, -0.035), head)
	_fin_r = pivot(Vector3(-0.150, 0.01, -0.035), head)
	_crest = pivot(Vector3(0, 0.12, -0.10), head)


func _pose(delta: float) -> void:
	super(delta)
	if _crest == null or time == 0.0:
		return
	var live := 1.0 - ease01(death_t / 0.5) if dying else 1.0
	var open := (0.07 * sin(time * 1.9) - 0.30 * move_blend + 0.35 * cast_pulse + 0.18 * attack_kick) * live
	_fin_l.rotation = Vector3(0.0, open, 0.05 * sin(time * 2.3) * live)
	_fin_r.rotation = Vector3(0.0, -open, 0.05 * sin(time * 2.3 + 1.0) * live)
	_crest.rotation = Vector3((0.05 * sin(time * 1.5) - 0.25 * move_blend + 0.20 * cast_pulse) * live, 0.0, 0.0)
