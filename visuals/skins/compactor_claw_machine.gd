extends SkinKit
## Claw Machine (Orbit).


func _init() -> void:
	glow = "FFE27A"
	tones = ["F067B0", "FFD65A"]
	colors = {
		"Q": ["F584BC", "FFE27A"],
		"W": ["E85CA6", "FFD65A"],
		"E": ["F06AB0", "FFF2C4"],
		"R": ["FFD23F", "FFB8DC"],
		"passive": ["E968AC", "FFE27A"],
	}
	moments = ["rain", "launch", "scatter"]
	stuff = ["light", "crate"]
	body_fx = {
		"fx": [
			# Glints off the prize ball.
			{"kind": "mote", "on": "_cube", "at": Vector3(0, 0.05, 0), "n": 5, "ring": 0.24, "size": Vector3(0.026, 0.25, 0.1), "up": 0.2, "col": ["F584BC", "FFE27A", "FFFBE0"], "power": [0.7, 0.1, 0.3, 0.4, 0.9], "set": {"life": 1.3}},
		],
	}
