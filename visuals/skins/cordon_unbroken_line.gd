extends SkinKit
## Unbroken Line (Flagship). The line that never broke stands with them: one
## shield, then a wall of ghosts, then the giant knight they have become.

const PALE := ["9AA6BA", "E6EDF4", "FFFFFF"]


func _init() -> void:
	glow = "E6EDF4"
	forms = 3
	# Silver, with a little gold: never the blue of a team.
	colors = {
		"passive": ["DCE6F2", "FFE3A6"],
		"Q": ["DCE6F2", "FFFFFF"],
		"W": ["E6EDF4", "FFE3A6"],
		"E": ["DCE6F2", "FFFFFF"],
		"R": ["F0F4F8", "FFE3A6"],
	}
	moments = ["shell", "fold", "dissolve"]
	stuff = ["light", "plate"]
	kill = "shield_wall"
	body_fx_forms = [_motes(3, 0.16), _motes(7, 0.34), _motes(12, 0.5)]


## `n` motes that rise off the ghosts, scattered `r` m wide.
func _motes(n: int, r: float) -> Dictionary:
	return {"fx": [
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.1, -0.1), "n": n, "ring": r, "size": Vector3(0.038, 0.6, r), "up": -0.5, "col": PALE,
			"power": [0.55, 0.1, 0.2, 0.4, 0.8], "keys": {"R": 1.4}, "set": {"life": 2.0}},
	]}
