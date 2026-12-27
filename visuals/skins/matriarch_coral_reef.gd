extends SkinKit
## Coral Reef (Deep Space): violet and orange coral, pale water, small fish.


func _init() -> void:
	glow = "FFE2C0"
	colors = {
		"Q": ["C08AE8", "FFC87A"],
		"W": ["B9D8D4", "D9A8F0"],
		"E": ["A98BE0", "FFCB8A"],
		"R": ["A8CCCB", "FFC070"],
		"passive": ["B79AE6", "FFD9A6"],
	}
	moments = ["vortex", "sink", "dissolve"]
	stuff = ["water", "drop"]
	# Bubbles that rise from her barnacles.
	body_fx = {"fx": [
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.3, 0), "dir": Vector3.UP, "n": 9, "size": Vector3(0.034, 1.0, 0.62), "up": 0.6,
			"col": ["A8D0CC", "E8FAF6", "FFFFFF"], "power": [0.5, 0.7, 0.4, 0.9, 0.9], "set": {"life": 2.0}},
	]}
