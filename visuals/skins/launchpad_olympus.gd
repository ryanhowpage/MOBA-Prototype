extends SkinKit
## Olympus (Flagship): a hill altar, a temple, the home of the gods.

const HIDE := ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]", "_jet"]
const FIRE := ["D9600C", "FFB03A", "FFF0B0"]
const DUST := ["6E5C40", "C8B284", "EADBB400"]
const CLOUD := ["B9A98C", "F6ECD8", "FFFFFF00"]
const LIGHT := ["FFB52E", "FFE08A", "FFFDF0"]


func _init() -> void:
	glow = "FFD98A"
	colors = {
		"Q": ["FFC04C", "FFF4D0"],
		"W": ["F0D48C", "FFFBEE"],
		"E": ["FFC860", "FFF6DC"],
		"R": ["FFCE60", "FFFFFF"],
		"passive": ["F0C25C", "FFF2CC"],
	}
	moments = ["halo", "pillar", "ascend"]
	stuff = ["light", "star"]
	forms = 3
	kill = "olympus"
	body_fx_forms = [
		# The clay lamp burns; launches kick up dry dust.
		{"hide": HIDE, "fx": [
			{"kind": "flame", "on": "_bowl", "at": Vector3(0, 0.075, 0.172), "n": 2, "ring": 0.008, "size": Vector3(0.09, 0.15, 1), "up": 1.0, "col": FIRE, "power": [1.0, -0.2, 0.0, 0.0, 0.5]},
			{"kind": "gas", "each": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]"], "at": Vector3(0, 0.05, 0), "dir": Vector3.DOWN, "n": 6, "size": Vector3(0.22, 0.9, 0.7), "of": "*", "col": DUST, "power": [1.0], "set": {"life": 0.9, "dense": 0.6}},
			{"kind": "jet", "on": "_jet", "at": Vector3(0, 0.5, 0), "dir": Vector3.DOWN, "size": Vector3(0.8, 1.4, 1), "grow": 0.3, "of": "*", "col": FIRE},
			{"kind": "gas", "on": "_deck", "at": Vector3(0, -0.08, 0.72), "dir": Vector3(0, 0.1, 1), "n": 7, "ring": 0.34, "size": Vector3(0.2, 0.8, 0.55), "up": 0.3, "col": DUST, "power": [0.0], "keys": {"Q": 1.6}, "set": {"life": 0.8, "dense": 0.6}},
		]},
		# A bronze bowl of real fire.
		{"hide": HIDE, "fx": [
			{"kind": "flame", "on": "_bowl", "at": Vector3(0, 0.07, 0), "n": 7, "ring": 0.07, "size": Vector3(0.16, 0.30, 1), "up": 0.95, "grow": 0.3, "col": FIRE, "power": [1.0, -0.2, 0.1, 0.1, 0.6]},
			{"kind": "mote", "on": "_bowl", "at": Vector3(0, 0.15, 0), "n": 6, "ring": 0.06, "size": Vector3(0.026, 0.6, 0.18), "up": 0.7, "col": FIRE, "power": [0.7, 0.0, 0.3, 0.3, 0.8], "set": {"life": 1.3}},
			{"kind": "jet", "each": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]"], "at": Vector3(0, 0.15, 0), "dir": Vector3.DOWN, "size": Vector3(0.4, 0.8, 1), "grow": 0.35, "of": "*", "col": FIRE},
			{"kind": "jet", "on": "_jet", "at": Vector3(0, 0.5, 0), "dir": Vector3.DOWN, "size": Vector3(1.0, 1.5, 1), "grow": 0.3, "of": "*", "col": FIRE},
			{"kind": "flame", "on": "_deck", "at": Vector3(0, -0.08, 0.72), "dir": Vector3(0, 0.1, 1), "n": 9, "ring": 0.34, "size": Vector3(0.3, 0.55, 1), "up": 0.5, "grow": 0.3, "col": FIRE, "power": [0.0], "keys": {"Q": 2.0}},
		]},
		# White gold light, and soft clouds round the feet.
		{"hide": HIDE, "fx": [
			{"kind": "flame", "on": "_bowl", "at": Vector3(0, 0.05, 0), "n": 6, "ring": 0.05, "size": Vector3(0.12, 0.17, 1), "up": 0.95, "grow": 0.3, "col": LIGHT, "power": [1.0, -0.2, 0.1, 0.1, 0.6]},
			{"kind": "mote", "on": "_sun", "n": 9, "ring": 0.14, "size": Vector3(0.03, 0.35, 0.26), "up": 0.2, "col": LIGHT, "power": [0.8, 0.0, 0.3, 0.4, 0.9], "set": {"life": 1.6}},
			{"kind": "gas", "each": ["_rods[0]", "_rods[1]", "_rods[2]", "_rods[3]"], "at": Vector3(0, -0.24, 0), "n": 5, "ring": 0.14, "size": Vector3(0.2, 0.14, 0.34), "up": 0.2, "col": CLOUD, "power": [0.8, -0.2, 0.0, 0.0, 0.3], "set": {"life": 2.4, "dense": 0.4}},
			{"kind": "jet", "each": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]"], "at": Vector3(0, 0.15, 0), "dir": Vector3.DOWN, "size": Vector3(0.42, 0.9, 1), "grow": 0.35, "of": "*", "col": LIGHT},
			{"kind": "jet", "on": "_jet", "at": Vector3(0, 0.5, 0), "dir": Vector3.DOWN, "size": Vector3(1.0, 1.6, 1), "grow": 0.3, "of": "*", "col": LIGHT},
			{"kind": "flame", "on": "_deck", "at": Vector3(0, -0.08, 0.72), "dir": Vector3(0, 0.1, 1), "n": 9, "ring": 0.34, "size": Vector3(0.3, 0.6, 1), "up": 0.5, "grow": 0.3, "col": LIGHT, "power": [0.0], "keys": {"Q": 2.0}},
		]},
	]
