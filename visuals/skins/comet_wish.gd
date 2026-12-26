extends SkinKit
## Wish (Flagship): a folded paper star that grows into a horse of starlight.

## Comet's own haze and streamers never draw: he leaves glitter instead.
const HIDE := ["_coma", "_streamers[0]", "_streamers[1]", "_streamers[2]", "_streamers[3]", "_streamers[4]", "_streamers[5]", "_streamers[6]", "_streamers[7]", "_streamers[8]"]
const PAPER := ["FFC23A", "FFE59A", "FFF9E4"]
const SILVER := ["9FB4E8", "E4ECFF", "FFFFFF"]
const GALAXY := ["7A5BE0", "E0A8FF", "FFFFFF"]
const NEBULA := ["33237E", "8A62E0", "E9B8FF40"]


func _init() -> void:
	glow = "FFF0C0"
	forms = 3
	# Paper gold, silver, and a little galaxy.
	colors = {
		"passive": ["FFEFC0", "D9C6FF"],
		"Q": ["FFE9A0", "FFFFFF"],
		"W": ["F4E8FF", "FFE9A0"],
		"E": ["D2DDFF", "FFF0C0"],
		"R": ["CBB4FF", "FFF6D8"],
	}
	moments = ["rain", "bloom", "spiral"]
	stuff = ["light", "star"]
	kill = "shooting_star"
	body_fx_forms = [
		# A pinch of paper glitter.
		{"hide": HIDE, "fx": [
			{"kind": "mote", "each": ["_tail_bits[1]", "_tail_bits[5]"], "dir": Vector3(0, 0, -1), "n": 5, "ring": 0.1, "size": Vector3(0.035, 0.7, 0.25), "up": -0.25,
				"col": PAPER, "power": [0.6, 0.4, 0.2, 0.4, 0.8], "set": {"life": 1.2}},
		]},
		# Silver glitter all down the tail.
		{"hide": HIDE, "fx": [
			{"kind": "mote", "each": ["_tail_bits[0]", "_tail_bits[3]", "_tail_bits[6]"], "dir": Vector3(0, 0, -1), "n": 8, "ring": 0.14, "size": Vector3(0.036, 0.9, 0.3), "up": -0.15,
				"col": SILVER, "power": [0.8, 0.4, 0.2, 0.4, 0.8], "set": {"life": 1.3}},
		]},
		# A nebula in the tail, and stars that fall out of it.
		{"hide": HIDE, "fx": [
			{"kind": "gas", "each": ["_tail_bits[3]", "_tail_bits[6]", "_tail_bits[8]"], "dir": Vector3(0, 0, -1), "n": 4, "ring": 0.08, "size": Vector3(0.2, 0.6, 0.36), "trail": 0.2,
				"col": NEBULA, "power": [0.6, 0.3, 0.1, 0.2, 0.5], "set": {"life": 1.2, "dense": 0.26, "glow": 0.7}},
			{"kind": "mote", "each": ["_tail_bits[0]", "_tail_bits[3]", "_tail_bits[6]"], "dir": Vector3(0, 0, -1), "n": 9, "ring": 0.16, "size": Vector3(0.042, 1.0, 0.34), "up": -0.1,
				"col": GALAXY, "power": [0.9, 0.4, 0.2, 0.4, 0.8], "set": {"life": 1.4}},
		]},
	]
