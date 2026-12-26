extends SkinKit
## Mirror Queen (Flagship): silver glass, then black briars, then a gilt court
## of skies.

const GLINT := ["6E8FB8", "D6E6F8", "FFFFFF"]
const GOLD := ["C8963A", "FFE09A", "FFFFFF"]


func _init() -> void:
	glow = "DCE6FF"
	forms = 3
	colors = {
		"passive": ["E4ECFF", "F2C862"],
		"Q": ["EAF2FF", "B79CFF"],
		"W": ["C9D8FF", "F2C862"],
		"E": ["DCE6FF", "A98BFF"],
		"R": ["D6C8FF", "FFE08A"],
	}
	moments = ["cage", "fold", "shatter"]
	stuff = ["glass", "shard"]
	kill = "albedo_mirror_queen"
	body_fx_forms = [
		{},
		# Midnight Glass: a few splinters of light hang off the thorns.
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.2, 0), "n": 6, "ring": 0.34, "size": Vector3(0.030, 0.5, 0.2), "up": 0.25, "col": ["5A3AA0", "C8B4FF", "FFFFFF"],
				"power": [0.5, 0.1, 0.3, 0.5, 0.7], "set": {"life": 1.5}},
		]},
		# Every Sky: stars drift off the gown, and gold off the crown.
		{"fx": [
			{"kind": "mote", "on": "hips", "at": Vector3(0, -0.3, 0), "n": 10, "ring": 0.38, "size": Vector3(0.034, 0.5, 0.25), "up": 0.3, "col": GLINT,
				"power": [0.8, 0.2, 0.3, 0.5, 0.7], "set": {"life": 1.7}},
			{"kind": "mote", "on": "head", "at": Vector3(0, 0.25, 0), "n": 6, "ring": 0.2, "size": Vector3(0.030, 0.4, 0.2), "up": 0.3, "col": GOLD,
				"power": [0.7, 0.1, 0.3, 0.5, 0.7], "set": {"life": 1.4}},
		]},
	]
