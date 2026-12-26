extends SkinKit
## Storm Drummer (Deep Space).


func _init() -> void:
	glow = "8AD8FF"
	tones = ["6AB8FF", "F8D070"]
	moments = ["pulse", "launch", "crater"]
	stuff = ["volt", "note"]
	# Lightning runs between his drumsticks.
	body_fx = {"hide": ["_arc"], "fx": [
		{"kind": "arc", "on": "hand_l", "at": Vector3(0, -0.1, 0), "to": "hand_r", "to_at": Vector3(0, -0.1, 0), "of": "_arc", "size": Vector3(0.34, 0, 0),
			"col": ["1E5FD8", "8FDCFF", "FFFFFF"], "power": [0.8, 0.0, 0.4, 0.5, 0.6]},
		{"kind": "mote", "each": ["hand_l", "hand_r"], "at": Vector3(0, -0.1, 0), "n": 4, "size": Vector3(0.035, 0.22, 0.25), "up": 1.0,
			"col": ["3C86E8", "8FDCFF", "FFFFFF"], "power": [0.4, 0.0, 0.4, 0.6, 1.0], "set": {"life": 0.45, "streak": 0.6}},
	]}
