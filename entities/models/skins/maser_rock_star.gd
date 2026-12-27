extends "res://entities/models/maser.gd"
## Rock Star (Orbit), a skin for Maser. No moving parts of its own: only the
## guitar's strings and the slit glow in stage violet.

const STAGE := Color("D59BFF")


func _pose(delta: float) -> void:
	super(delta)
	if time > 0.0 and not dying:
		_rod_mat.emission = STAGE.lerp(Color.WHITE, clampf(0.45 * in_phase + 0.5 * charge, 0.0, 0.8))
		_slit_mat.emission = STAGE
