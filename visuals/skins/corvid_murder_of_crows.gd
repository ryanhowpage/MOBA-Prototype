extends SkinKit
## Murder Of Crows (Flagship). A girl in a feather coat, a cloak that will not
## keep still, and then the queen of all forty.

const COLD := ["8A90A6", "E6EAF4", "FFFFFF"]


func _init() -> void:
	glow = "E8F0FF"
	forms = 3
	# Bone white and gray: the birds are black, only their edges are lit.
	colors = {
		"passive": ["DDE0EA", "FFFFFF"],
		"Q": ["E8EAF2", "FFFFFF"],
		"W": ["A6A9B8", "F2F4FA"],
		"E": ["DDE0EA", "FFFFFF"],
		"R": ["C6C9D6", "FFFFFF"],
	}
	moments = ["orbit", "shatter", "scatter"]
	stuff = ["void", "bird"]
	kill = "crows_landing"
	body_fx_forms = [_motes(3, 0.2), _motes(5, 0.32), _motes(8, 0.42)]


## `n` cold sparks that fall off the cloak, scattered `r` m wide.
func _motes(n: int, r: float) -> Dictionary:
	return {"fx": [
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.45, -0.2), "n": n, "ring": r, "size": Vector3(0.034, 0.7, r), "up": 0.5, "col": COLD,
			"power": [0.5, 0.1, 0.3, 0.6, 0.9], "keys": {"R": 1.4}, "set": {"life": 1.8}},
	]}
