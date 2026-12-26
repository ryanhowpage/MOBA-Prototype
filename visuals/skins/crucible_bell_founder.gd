extends SkinKit
## Bell Founder (Deep Space).


func _init() -> void:
	glow = "FFA83A"
	colors = {
		"Q": ["FFB43A", "FFF0C8"],
		"W": ["FFC85A", "FFF6DC"],
		"E": ["FFA636", "FFE6A8"],
		"R": ["FFBC48", "FFF0C8"],
		"passive": ["F2C060", "FFF6DC"],
	}
	moments = ["pulse", "fold", "shatter"]
	stuff = ["fire", "plate"]
	# One full ladle, and sparks out of the windows of the great bell.
	body_fx = {"fx": [
		{"kind": "flame", "on": "hand_l", "at": Vector3(0, -0.12, 0.04), "n": 3, "ring": 0.07, "size": Vector3(0.2, 0.34, 1), "up": 1.0,
			"col": ["D9500C", "FF9A1F", "FFE97A"], "power": [0.7, 0.0, 0.5, 0.4, 0.5]},
		{"kind": "mote", "on": "hand_l", "at": Vector3(0, -0.12, 0.04), "n": 4, "ring": 0.06, "size": Vector3(0.035, 0.5, 0.2), "up": -0.5,
			"col": ["FF7A1A", "FFB03A", "FFF0B0"], "power": [0.4, 0.1, 0.5, 0.8, 1.0], "set": {"life": 0.9}},
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.38, 0), "dir": Vector3.UP, "n": 8, "ring": 0.40, "size": Vector3(0.035, 0.6, 0.12), "up": -0.4,
			"col": ["FF7A1A", "FFB03A", "FFF0B0"], "power": [0.4, 0.2, 0.3, 0.7, 1.0], "set": {"life": 1.2}},
	]}
