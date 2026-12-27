extends "res://entities/models/maser.gd"
## Grill Master (Dock), a skin for Maser. No moving parts of its own: only the
## bar between the prongs and the slit burn in ember orange.

const EMBER := Color("FF8A3C")


func _pose(delta: float) -> void:
	super(delta)
	if time > 0.0 and not dying:
		_rod_mat.emission = EMBER.lerp(Color("FFF0C8"), clampf(0.45 * in_phase + 0.5 * charge, 0.0, 0.8))
		_slit_mat.emission = Color("FFC27A")
