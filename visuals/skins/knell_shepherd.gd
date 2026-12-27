extends SkinKit
## Shepherd (Orbit): wool, a felt hat, a cow bell and a lamb.


func _init() -> void:
	glow = "FFF0D0"
	tones = ["F5DC9E", "FFF6E2"]
	moments = ["halo", "bloom", "dissolve"]
	stuff = ["life", "petal"]
	# No candle flame on a lamb.
	body_fx = {"fx": [
		{"kind": "mote", "on": "_bell", "at": Vector3(0, -0.43, 0), "n": 8, "ring": 0.13, "size": Vector3(0.05, 0.45, 0.3), "up": -0.3, "col": ["C89040", "FFE4A0", "FFFBEA"],
			"power": [0.0, 0.0, 0.0, 0.7, 0.4], "keys": {"Q": 1.3, "R": 1.5}, "set": {"life": 1.2}},
	]}
