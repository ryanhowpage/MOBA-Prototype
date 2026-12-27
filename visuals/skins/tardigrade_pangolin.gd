extends SkinKit
## Pangolin (Deep Space): bronze scales, cream sand.


func _init() -> void:
	glow = "FFD79A"
	colors = {
		"Q": ["E8AC4C", "FFE9BC"],
		"W": ["F2DDA6", "E0AC50"],
		"E": ["DDB86C", "FFE2A0"],
		"R": ["E2A83E", "FFEDC0"],
		"passive": ["D6A850", "F4E2B8"],
	}
	moments = ["rain", "sink", "scatter"]
	stuff = ["rock", "rock"]
	# Grains that run out from under his scales.
	body_fx = {"fx": [
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.1, -0.1), "dir": Vector3.DOWN, "n": 6, "size": Vector3(0.026, 0.5, 0.5), "up": 0.3,
			"col": ["B98A48", "EBC983", "FFF0CC"], "power": [0.3, 0.6, 0.4, 0.5, 0.8], "set": {"life": 1.1}},
	]}
