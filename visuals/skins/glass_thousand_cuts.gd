extends SkinKit
## Thousand Cuts (Flagship): clear glass at the ball, then petals, then a
## broken stained window.


func _init() -> void:
	glow = "D8F2FF"
	forms = 3
	colors = {
		"passive": ["D8F2FF", "FF9AD8"],
		"Q": ["CFEFFF", "FFB4E4"],
		"W": ["BFE4FF", "E3B0FF"],
		"E": ["FFC0EA", "D8F2FF"],
		"R": ["EAF6FF", "FF8FD6"],
	}
	moments = ["vortex", "shatter", "shatter"]
	stuff = ["glass", "petal"]
	kill = "glass_thousand_cuts"
	body_fx_forms = [
		# The ball gown: light runs off the hem.
		{"fx": [
			{"kind": "mote", "on": "hips", "at": Vector3(0, -0.35, 0), "n": 6, "ring": 0.36, "size": Vector3(0.028, 0.4, 0.2), "up": 0.2, "col": ["5C9CE8", "D6F0FF", "FFFFFF"],
				"power": [0.5, 0.1, 0.4, 0.5, 0.7], "set": {"life": 1.3}},
		]},
		# The crystal rose: pink dust off the petals.
		{"fx": [
			{"kind": "mote", "on": "hips", "at": Vector3(0, -0.1, 0), "n": 9, "ring": 0.36, "size": Vector3(0.032, 0.5, 0.25), "up": -0.25, "col": ["A050C8", "F6C8FF", "FFFFFF"],
				"power": [0.6, 0.1, 0.4, 0.5, 0.7], "set": {"life": 1.5}},
		]},
		# The window: three colors of light come through the wings.
		{"fx": [
			{"kind": "mote", "on": "_wing_l", "at": Vector3(0, 0.1, 0), "n": 6, "ring": 0.24, "size": Vector3(0.034, 0.5, 0.25), "up": 0.3, "col": ["3A62D8", "A8D0FF", "FFFFFF"],
				"power": [0.7, 0.2, 0.4, 0.5, 0.7], "set": {"life": 1.5}},
			{"kind": "mote", "on": "_wing_r", "at": Vector3(0, 0.1, 0), "n": 6, "ring": 0.24, "size": Vector3(0.034, 0.5, 0.25), "up": 0.3, "col": ["B03AB0", "FFB0F0", "FFFFFF"],
				"power": [0.7, 0.2, 0.4, 0.5, 0.7], "set": {"life": 1.5}},
			{"kind": "mote", "on": "hips", "at": Vector3(0, -0.2, 0), "n": 6, "ring": 0.34, "size": Vector3(0.032, 0.5, 0.25), "up": 0.2, "col": ["C8902A", "FFE09A", "FFFFFF"],
				"power": [0.6, 0.2, 0.4, 0.5, 0.7], "set": {"life": 1.4}},
		]},
	]
