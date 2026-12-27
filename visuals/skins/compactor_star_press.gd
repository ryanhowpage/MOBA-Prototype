extends SkinKit
## Star Press (Flagship): a night shift bin, a galaxy's open mouth, the
## Diamond Works.


func _init() -> void:
	glow = "FFF0C8"
	colors = {
		"Q": ["FFCF6A", "FFF8E0"],
		"W": ["9A74F0", "EADFFF"],
		"E": ["C9A6FF", "FFE6B0"],
		"R": ["FFCB5A", "D9C6FF"],
		"passive": ["F4C860", "E2D4FF"],
	}
	moments = ["halo", "implode", "beacon"]
	stuff = ["light", "star"]
	forms = 3
	kill = "diamond_works"
	body_fx_forms = [
		# Form 1 still smokes a little, with a spark of starlight in it.
		{"fx": [
			{"kind": "gas", "each": ["torso"], "at": Vector3(0.25, 1.42, -0.555), "n": 4, "size": Vector3(0.1, 0.7, 0.38), "up": 0.8, "col": ["24262B", "7C8088", "B8BCC400"], "power": [0.5, 0.3, 0.1, 0.4, 0.8], "set": {"life": 1.7, "dense": 0.4}},
			{"kind": "mote", "on": "torso", "at": Vector3(-0.25, 1.42, -0.555), "n": 6, "ring": 0.03, "size": Vector3(0.03, 0.7, 0.16), "up": 0.6, "col": ["FFC24A", "FFE6A0", "FFFDF0"], "power": [0.7, 0.3, 0.2, 0.4, 0.9], "set": {"life": 1.6}},
		]},
		# Star dust drifts round the galaxy and up out of the hopper.
		{"fx": [
			{"kind": "mote", "on": "_cube", "n": 9, "ring": 0.3, "size": Vector3(0.034, 0.5, 0.26), "up": 0.5, "col": ["9A5CFF", "D9B0FF", "FFF6FF"], "power": [0.7, 0.2, 0.3, 0.5, 0.9], "set": {"life": 1.7}},
			{"kind": "mote", "on": "_ram", "at": Vector3(0, 0, 0.3), "n": 8, "ring": 0.22, "size": Vector3(0.026, 0.2, 0.2), "up": 0.2, "col": ["FFC24A", "FFE6A0", "FFFDF0"], "power": [0.6, 0.0, 0.3, 0.5, 0.9], "set": {"life": 1.4}},
		]},
		# The furnace throws gold sparks from both ends.
		{"fx": [
			{"kind": "mote", "on": "_cube", "n": 12, "ring": 0.26, "size": Vector3(0.04, 0.6, 0.3), "up": 0.6, "col": ["FFB52E", "FFE08A", "FFFDF0"], "power": [0.9, 0.2, 0.3, 0.6, 1.0], "set": {"life": 1.6}},
			{"kind": "mote", "on": "_ram", "at": Vector3(0, 0, 0.34), "n": 10, "ring": 0.2, "size": Vector3(0.032, 0.35, 0.24), "up": 0.4, "col": ["FFB52E", "FFE08A", "FFFDF0"], "power": [0.8, 0.0, 0.3, 0.6, 1.0], "set": {"life": 1.2}},
		]},
	]
