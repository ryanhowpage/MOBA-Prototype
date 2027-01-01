extends SkinKit
## Dinner Bell (Dock): Knell's effects in cream and butter yellow.


func _init() -> void:
	glow = "FFE8B0"
	tones = ["FFDF8E", "FFF3D8"]
	stuff = ["light", "lamp"]
	# No candle flame on a pie.
	body_fx = {"fx": [
		{"kind": "mote", "on": "_bell", "at": Vector3(0, -0.33, 0), "n": 8, "ring": 0.07, "size": Vector3(0.05, 0.45, 0.3), "up": -0.3, "col": ["C89040", "FFE4A0", "FFFBEA"],
			"power": [0.0, 0.0, 0.0, 0.7, 0.4], "keys": {"Q": 1.3, "R": 1.5}, "set": {"life": 1.2}},
	]}
