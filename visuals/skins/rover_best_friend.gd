extends SkinKit
## Best Friend (Flagship): a patched rover, a steel wolf, a hound of stars.

const STARS := ["6C94FF", "D8E4FF", "FFFFFF"]
const BRIGHT := ["FFD98A", "FFF4CF", "FFFFFF"]


func _init() -> void:
	glow = "FFE9B0"
	forms = 3
	# Prints of warm light, lines of starlight.
	colors = {
		"passive": ["FFE9B0", "CFE2FF"],
		"Q": ["FFE08A", "FFFFFF"],
		"W": ["EADCB4", "CFE2FF"],
		"E": ["FFF0C4", "C4DAFF"],
		"R": ["FFE6A0", "B8CCFF"],
	}
	moments = ["orbit", "launch", "beacon"]
	stuff = ["light", "star"]
	kill = "star_hound"
	body_fx_forms = [
		{},
		{},
		{"fx": [
			{"kind": "mote", "each": ["_tails[1]", "_tails[2]"], "dir": Vector3(0, 0, -1), "n": 7, "ring": 0.12, "size": Vector3(0.04, 0.7, 0.3), "up": 0.1, "col": STARS,
				"power": [0.9, 0.4, 0.2, 0.4, 0.8], "set": {"life": 1.4}},
			{"kind": "mote", "each": ["_shins[0]", "_shins[1]", "_shins[2]", "_shins[3]"], "at": Vector3(0, -0.28, 0), "n": 3, "ring": 0.06, "size": Vector3(0.034, 0.3, 0.14), "up": 0.4, "col": BRIGHT,
				"power": [0.2, 0.8, 0.2, 0.4, 0.6], "set": {"life": 0.8}},
		]},
	]
