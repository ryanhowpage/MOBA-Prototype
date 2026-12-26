extends SkinKit
## Moon Landing (Flagship): a school play, a real flight suit, a suit of moonlight.

const HIDE := ["_vents[0]", "_vents[1]"]
const DUST := ["8A8E9A", "D4D8E2", "FFFFFF"]
const MOON := ["8FB0FF", "E4ECFF", "FFFBE0"]


func _init() -> void:
	glow = "FFE3A0"
	forms = 3
	# Paper gold and moon silver.
	colors = {
		"passive": ["FFE9A8", "E6ECFF"],
		"Q": ["FFDF8A", "FFFFFF"],
		"W": ["FFE9A8", "BFD2FF"],
		"E": ["FFD773", "D9DBE2"],
		"R": ["9FAEDC", "FFE08A"],
	}
	moments = ["halo", "launch", "ascend"]
	stuff = ["rock", "star"]
	kill = "moon_landing"
	body_fx_forms = [
		# The rockets are bottles: nothing comes out of them.
		{"hide": HIDE, "fx": []},
		{"hide": HIDE, "fx": [
			{"kind": "jet", "each": HIDE, "at": Vector3(0, -0.09, 0), "size": Vector3(0.16, 0.30, 1), "grow": 0.5, "of": "*", "most": 2.0, "col": ["9FB4DC", "E4EEFF", "FFFFFF"], "power": [0.9]},
			{"kind": "gas", "each": HIDE, "n": 4, "size": Vector3(0.08, 0.5, 0.28), "of": "*", "most": 1.6, "col": ["B4BCCA", "F4F6FA", "FFFFFF00"], "power": [0.7], "set": {"life": 0.8, "dense": 0.4}},
		]},
		{"hide": HIDE, "fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.1, -0.15), "n": 12, "ring": 0.32, "size": Vector3(0.036, 0.6, 0.3), "up": 0.35, "col": MOON,
				"power": [0.8, 0.3, 0.3, 0.5, 0.8], "set": {"life": 1.7}},
			{"kind": "mote", "each": ["leg_l", "leg_r"], "at": Vector3(0, -0.75, -0.05), "n": 4, "ring": 0.08, "size": Vector3(0.03, 0.3, 0.16), "up": 0.2, "col": DUST,
				"power": [0.1, 0.9, 0.1, 0.2, 0.4], "set": {"life": 0.9}},
		]},
	]
