extends SkinKit
## Turtle Island (Deep Space): water for every flame.

const SPRAY := ["4FA8B0", "C8F4EC", "FFFFFF00"]
const FOUNTAIN := ["3FB8B0", "B4F2E4", "FFFFFF"]


func _init() -> void:
	glow = "FFE9A8"
	colors = {
		"Q": ["4CC8C0", "F0FFFB"],
		"W": ["E8CF9C", "8CE4DA"],
		"E": ["6FDCD0", "FFF0D0"],
		"R": ["3FBDB8", "FFFFFF"],
		"passive": ["5CCFC6", "F6DFB4"],
	}
	moments = ["shell", "sink", "dissolve"]
	stuff = ["water", "drop"]
	body_fx = {
		"hide": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]", "_jet"],
		"fx": [
			# Blowholes: four fountains that push it off the floor.
			{"kind": "jet", "each": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]"], "at": Vector3(0, 0.15, 0), "dir": Vector3.DOWN, "size": Vector3(0.42, 0.8, 1), "grow": 0.35, "of": "*", "col": FOUNTAIN},
			{"kind": "gas", "each": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]"], "at": Vector3(0, -0.2, 0), "dir": Vector3.DOWN, "n": 5, "size": Vector3(0.2, 0.9, 0.6), "of": "*", "col": SPRAY, "power": [0.9], "set": {"life": 0.9, "dense": 0.5}},
			{"kind": "jet", "on": "_jet", "at": Vector3(0, 0.5, 0), "dir": Vector3.DOWN, "size": Vector3(1.0, 1.5, 1), "grow": 0.3, "of": "*", "col": FOUNTAIN},
			# Flame Trench: surf out from under the shell.
			{"kind": "gas", "on": "_deck", "at": Vector3(0, -0.08, 0.72), "dir": Vector3(0, 0.1, 1), "n": 10, "ring": 0.36, "size": Vector3(0.2, 0.9, 0.5), "up": 0.3, "col": SPRAY, "power": [0.0], "keys": {"Q": 1.8}, "set": {"life": 0.7, "dense": 0.6}},
			# A few drops still run off its belly.
			{"kind": "mote", "on": "_deck", "at": Vector3(0, -0.14, 0), "n": 6, "ring": 0.5, "size": Vector3(0.026, 0.4, 0.1), "up": -0.9, "col": ["7FD8D0", "D8FFF4", "FFFFFF"], "power": [0.5, 0.2, 0.1, 0.4, 0.8], "set": {"life": 0.9}},
		],
	}
