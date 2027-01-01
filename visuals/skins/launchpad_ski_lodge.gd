extends SkinKit
## Ski Lodge (Orbit): powder snow for every flame, cocoa on the boil.

const POWDER := ["9FB6D6", "EAF3FF", "FFFFFF00"]
const HEARTH := ["E8780A", "FFC25A", "FFF3D0"]


func _init() -> void:
	glow = "FFD98A"
	colors = {
		"Q": ["CFE0F6", "FFFFFF"],
		"W": ["FFC25A", "F4F8FF"],
		"E": ["D8E6F8", "FFE2A8"],
		"R": ["FFC868", "FFFFFF"],
		"passive": ["DCE8F8", "FFD68A"],
	}
	moments = ["rain", "launch", "freeze"]
	stuff = ["ice", "crystal"]
	body_fx = {
		"hide": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]", "_jet"],
		"fx": [
			{"kind": "gas", "each": ["_flames[0]", "_flames[1]", "_flames[2]", "_flames[3]"], "at": Vector3(0, 0.05, 0), "dir": Vector3.DOWN, "n": 8, "size": Vector3(0.24, 1.0, 0.75), "of": "*", "col": POWDER, "power": [1.1], "set": {"life": 0.8, "dense": 0.65}},
			{"kind": "jet", "on": "_jet", "at": Vector3(0, 0.5, 0), "dir": Vector3.DOWN, "size": Vector3(0.8, 1.4, 1), "grow": 0.3, "of": "*", "col": ["7FA8D8", "DCEBFF", "FFFFFF"]},
			{"kind": "gas", "on": "_deck", "at": Vector3(0, -0.08, 0.72), "dir": Vector3(0, 0.1, 1), "n": 10, "ring": 0.36, "size": Vector3(0.2, 0.9, 0.55), "up": 0.3, "col": POWDER, "power": [0.0], "keys": {"Q": 1.8}, "set": {"life": 0.7, "dense": 0.6}},
			# Steam off both kettles, and a little smoke from the chimney.
			{"kind": "gas", "on": "_deck", "at": Vector3(0.7, 0.44, -0.5), "n": 4, "size": Vector3(0.04, 0.42, 0.22), "up": 0.9, "col": ["A8A09A", "F6EFE6", "FFFFFF00"], "power": [0.7, 0.3, 0.3, 0.3, 0.7], "set": {"life": 1.7, "dense": 0.45}},
			{"kind": "gas", "on": "head", "at": Vector3(0.088, 0.47, -0.07), "n": 4, "size": Vector3(0.04, 0.4, 0.2), "up": 0.9, "col": ["57534F", "B9B2AA", "D8D2CA00"], "power": [0.6, 0.3, 0.2, 0.2, 0.5], "set": {"life": 2.0, "dense": 0.4}},
		],
	}
