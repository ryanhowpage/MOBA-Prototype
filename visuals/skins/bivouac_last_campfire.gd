extends SkinKit
## Last Campfire (Flagship): a camper with a lantern, a story circle, a night bear.

const FIRE := ["E0621A", "FFA63A", "FFF0B0"]
const EMBERS := ["FF8A2A", "FFC15A", "FFF0B8"]
const SMOKE := ["1C1626", "5A4A5E", "FFB06A50"]
const STARS := ["6C94FF", "D8E4FF", "FFFFFF"]
const LAMP := {"kind": "orb", "on": "_lantern", "at": Vector3(0, -0.138, 0), "size": Vector3(0.09, 0, 0), "extra": 1.0, "col": EMBERS, "power": [0.7, 0.0, 0.1, 0.1, 0.4]}


func _init() -> void:
	glow = "FFC46A"
	forms = 3
	# Firelight and the dusk round it.
	colors = {
		"passive": ["FFD48A", "FFB23C"],
		"Q": ["FFC25A", "FFE9B8"],
		"W": ["FFD79A", "9C8CE0"],
		"E": ["FFB84A", "FFF0C8"],
		"R": ["FFCB70", "8C7AD8"],
	}
	moments = ["fountain", "sink", "eclipse"]
	stuff = ["fire", "drop"]
	kill = "last_campfire"
	body_fx_forms = [
		{"fx": [LAMP]},
		# The fire on their back, and the brand in their hand.
		{"fx": [
			LAMP,
			{"kind": "flame", "on": "_pack", "at": Vector3(0, 0.6, 0), "n": 5, "ring": 0.09, "size": Vector3(0.24, 0.42, 1), "up": 0.9, "grow": 0.3, "col": FIRE,
				"power": [0.9, 0.1, 0.2, 0.2, 0.6]},
			{"kind": "mote", "on": "_pack", "at": Vector3(0, 0.75, 0), "n": 9, "ring": 0.12, "size": Vector3(0.03, 0.9, 0.25), "up": 1.0, "col": EMBERS,
				"power": [0.8, 0.2, 0.2, 0.4, 0.8], "set": {"life": 1.4}},
			{"kind": "gas", "on": "_pack", "at": Vector3(0, 0.95, 0), "n": 4, "size": Vector3(0.1, 0.6, 0.34), "up": 1.0, "col": SMOKE,
				"power": [0.5, 0.1, 0.0, 0.0, 0.3], "set": {"life": 1.6, "dense": 0.3}},
			{"kind": "flame", "on": "_mallet", "at": Vector3(0, 0, 0.46), "n": 3, "ring": 0.03, "size": Vector3(0.15, 0.26, 1), "up": 0.85, "grow": 0.3, "col": FIRE,
				"power": [0.8, 0.1, 0.4, 0.4, 0.4]},
		]},
		# Stars sift out of the bear's fur.
		{"fx": [
			LAMP,
			{"kind": "mote", "on": "_bear", "at": Vector3(0, -0.5, -0.3), "n": 14, "ring": 0.4, "size": Vector3(0.038, 0.7, 0.3), "up": 0.5, "col": STARS,
				"power": [0.9, 0.3, 0.3, 0.4, 0.8], "set": {"life": 1.7}},
		]},
	]
