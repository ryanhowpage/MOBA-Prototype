extends SkinKit
## Every Door (Flagship): an ordinary front door that comes to open on a night
## forest, and then on the stars, with doors of every kind round it.
## Ability effects: visuals/fx_kits/skins/airlock_every_door.gd.


func _init() -> void:
	glow = "FFC878"
	forms = 3
	colors = {
		"passive": ["FFCF82", "FFF3DA"],
		"Q": ["FFC878", "FFF3DA"],
		"W": ["FFD591", "FFF7E6"],
		"E": ["EFC07A", "FFF0D2"],
		"R": ["FFCF82", "FFF3DA"],
	}
	moments = ["orbit", "fold", "eclipse"]
	stuff = ["light", "tile"]
	kill = "airlock_every_door"
	body_fx_forms = [
		# Light through a keyhole; fireflies out of the wood; stars.
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, -0.2, 0), "n": 4, "ring": 0.34, "size": Vector3(0.028, 0.35, 0.09), "up": 0.35, "col": ["8A5A24", "FFC878", "FFF3DA"],
				"power": [0.5, 0.2, 0.3, 0.6, 0.7], "set": {"life": 1.6}},
		]},
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, -0.2, 0), "n": 9, "ring": 0.46, "size": Vector3(0.04, 0.5, 0.07), "up": 0.25, "col": ["8A6A24", "FFE27A", "FFFBE0"],
				"power": [0.9, 0.2, 0.3, 0.6, 0.9], "set": {"life": 2.2}},
		]},
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, -0.25, 0), "n": 12, "ring": 0.48, "size": Vector3(0.034, 0.55, 0.10), "up": 0.4, "col": ["6E54B8", "E9DCFF", "FFFFFF"],
				"power": [0.9, 0.2, 0.3, 0.6, 0.9], "set": {"life": 2.0}},
		]},
	]
