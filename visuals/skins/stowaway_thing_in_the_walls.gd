extends SkinKit
## Thing In The Walls (Flagship): a kid's crayon monster, then a beast made of
## lost luggage, then something tall that smiles. She has nothing to give away
## where she hides, so only the last form lets off a little gloom.

const GLOOM := ["0E0A1C", "3A2E68", "8E78F040"]


func _init() -> void:
	glow = "FFE9B8"
	forms = 3
	tones = ["9C7BFF", "FFC45A"]
	colors = {
		"passive": ["9C7BFF", "FFC45A"],
		"Q": ["A88CFF", "FFE0A0"],
		"W": ["6A58B4", "FFC45A"],
		"E": ["62B8F4", "FFFFFF"],
		"R": ["8A6AF0", "FFC45A"],
	}
	moments = ["shell", "fold", "scatter"]
	stuff = ["life", "crate"]
	kill = "thing_in_the_walls"
	body_fx_forms = [
		{},
		{"fx": [{"kind": "mote", "on": "_jaw", "at": Vector3(0, 0.05, 0.1), "n": 4, "size": Vector3(0.02, 0.25, 0.14), "up": -0.4, "col": ["A8640E", "FFC45A", "FFF0CC"], "power": [0.3, 0.1, 0.3, 0.7, 0.7], "set": {"life": 1.0}}]},
		{"fx": [
			{"kind": "gas", "on": "hips", "at": Vector3(0, -0.2, -0.14), "dir": Vector3(0, -0.3, -1), "n": 5, "ring": 0.16, "size": Vector3(0.16, 0.45, 0.4), "up": 0.1, "trail": 0.5, "col": GLOOM,
				"power": [0.6, 0.2, 0.1, 0.3, 0.4], "set": {"life": 1.4, "dense": 0.45, "glow": 0.25}},
		]},
	]
