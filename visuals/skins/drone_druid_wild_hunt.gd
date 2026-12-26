extends SkinKit
## Wild Hunt (Flagship). A huntsman in a stag mask, the leader of a pack, and
## the walking forest it runs through.

const PALE := ["2C8F9A", "BFF0E4", "FFFFFF"]


func _init() -> void:
	glow = "BFF0E4"
	forms = 3
	# Pale green water, harvest gold for the leaves.
	colors = {
		"passive": ["A6EFE6", "FFDC8C"],
		"Q": ["8FE6DE", "FFFFFF"],
		"W": ["BFF0E4", "FFDC8C"],
		"E": ["A6EFE6", "FFFFFF"],
		"R": ["D2F6EE", "FFC86A"],
	}
	moments = ["vortex", "bloom", "dissolve"]
	stuff = ["life", "leaf"]
	kill = "wolves_run"
	body_fx_forms = [_motes(3, 0.2), _motes(6, 0.35), _motes(10, 0.45)]


## `n` lights that drift up off his back like fireflies, `r` m wide.
func _motes(n: int, r: float) -> Dictionary:
	return {"fx": [
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.4, -0.15), "n": n, "ring": r, "size": Vector3(0.036, 0.6, r), "up": -0.35, "col": PALE,
			"power": [0.6, 0.2, 0.3, 0.6, 0.9], "keys": {"R": 1.4}, "set": {"life": 2.2}},
	]}
