extends SkinKit
## Oasis (Flagship): dust, then water and palms, then a palace that is not
## there. Pool blue and lamp gold.

## The lantern's light, in every form, and what the water throws up.
const LAMP := {"kind": "orb", "on": "_lantern", "at": Vector3(0, -0.198, -0.24), "size": Vector3(0.15, 0, 0), "extra": 1.4, "col": ["C08A3A", "FFD79A", "FFF6E0"], "power": [0.8, 0.0, 0.2, 0.2, 0.5]}
const DUST := ["A8855C", "F2DDB6", "FFFFFF"]
const WATER := ["1C86B8", "8FE8F2", "FFFFFF"]
const GOLD := ["C8963A", "FFE09A", "FFFFFF"]


func _init() -> void:
	glow = "7FE6F2"
	forms = 3
	colors = {
		"passive": ["6FDCEB", "FFD27A"],
		"Q": ["5CCFE8", "FFE2A6"],
		"W": ["FFD27A", "6FDCEB"],
		"E": ["7FE6F2", "FFD27A"],
		"R": ["4FC3EA", "FFE2A6"],
	}
	moments = ["fountain", "fold", "dissolve"]
	stuff = ["water", "leaf"]
	kill = "mirage_oasis"
	body_fx_forms = [
		# Dust shakes out of the road clothes.
		{"fx": [LAMP,
			{"kind": "mote", "on": "torso", "at": Vector3(0, -0.1, 0), "n": 6, "ring": 0.26, "size": Vector3(0.028, 0.5, 0.15), "up": -0.4, "col": DUST,
				"power": [0.4, 0.3, 0.2, 0.6, 0.6], "set": {"life": 1.1}},
		]},
		# Drops fall off the hem and light comes off the pool.
		{"fx": [LAMP,
			{"kind": "mote", "on": "robe", "at": Vector3(0, -0.4, 0), "n": 10, "ring": 0.4, "size": Vector3(0.034, 0.45, 0.2), "up": 0.4, "col": WATER,
				"power": [0.7, 0.2, 0.4, 0.5, 0.7], "set": {"life": 1.3}},
		]},
		# The palace: gold round the domes, water at the foot.
		{"fx": [LAMP,
			{"kind": "mote", "on": "robe", "at": Vector3(0, -0.4, 0), "n": 9, "ring": 0.42, "size": Vector3(0.034, 0.5, 0.2), "up": 0.4, "col": WATER,
				"power": [0.7, 0.2, 0.4, 0.5, 0.7], "set": {"life": 1.4}},
			{"kind": "mote", "on": "head", "at": Vector3(0, 0.2, -0.1), "n": 8, "ring": 0.36, "size": Vector3(0.034, 0.5, 0.25), "up": 0.3, "col": GOLD,
				"power": [0.8, 0.2, 0.3, 0.5, 0.7], "set": {"life": 1.6}},
		]},
	]
