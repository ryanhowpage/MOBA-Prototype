extends SkinKit
## Torchbearer (Flagship): the runner of the first relay. The torch, the ribbon
## and the fire on her grow with each form.

const FIRE := ["F08A12", "FFC03A", "FFF6CC"]
const SPARKS := ["FFA62A", "FFD25A", "FFFBE0"]
const HIDE := ["_fin[0]", "_fin[1]", "_fin[2]", "_fin[3]", "_fin[4]"]


func _init() -> void:
	glow = "FFB02E"
	forms = 3
	colors = {
		"Q": ["FFB43A", "FFF0C0"],
		"W": ["FFC84E", "FFFBE8"],
		"E": ["FFD067", "FFF6DC"],
		"R": ["FFBE40", "FFFFF0"],
		"passive": ["FFC860", "FFF4D0"],
	}
	moments = ["fountain", "pillar", "beacon"]
	stuff = ["fire", "leaf"]
	kill = "laurel_flame"
	body_fx_forms = [
		# The relay runner: one small flame, well looked after.
		{"hide": HIDE, "fx": [
			{"kind": "flame", "on": "_torch", "at": Vector3(0, 0.29, 0), "n": 4, "ring": 0.03, "size": Vector3(0.15, 0.32, 1), "up": 0.9, "trail": 0.08, "grow": 0.4,
				"col": FIRE, "power": [0.8, 0.1, 0.3, 0.4, 0.6]},
			{"kind": "mote", "on": "_torch", "at": Vector3(0, 0.36, 0), "n": 4, "size": Vector3(0.030, 0.5, 0.14), "up": -0.4, "col": SPARKS,
				"power": [0.35, 0.3, 0.3, 0.4, 0.8], "set": {"life": 0.8}},
		]},
		# The crown and the burning ribbon.
		{"hide": HIDE, "fx": [
			{"kind": "flame", "on": "_torch", "at": Vector3(0, 0.33, 0), "n": 6, "ring": 0.05, "size": Vector3(0.20, 0.46, 1), "up": 0.9, "trail": 0.1, "grow": 0.4,
				"col": FIRE, "power": [0.9, 0.1, 0.3, 0.4, 0.6]},
			{"kind": "flame", "on": "_ribbon3", "at": Vector3(0, -0.30, 0), "dir": Vector3(0, -0.3, -0.9), "n": 4, "ring": 0.05, "size": Vector3(0.14, 0.34, 1), "up": 0.5, "trail": 0.12,
				"col": FIRE, "power": [0.7, 0.3, 0.1, 0.2, 0.4]},
			{"kind": "mote", "each": ["_torch", "_ribbon3"], "at": Vector3(0, 0.1, 0), "n": 6, "size": Vector3(0.034, 0.7, 0.2), "up": -0.4, "col": SPARKS,
				"power": [0.5, 0.4, 0.3, 0.4, 0.8], "set": {"life": 0.9}},
		]},
		# White-hot gold: the fire is on her heels and in the ribbon as well.
		{"hide": HIDE, "fx": [
			{"kind": "flame", "on": "_torch", "at": Vector3(0, 0.36, 0), "n": 8, "ring": 0.07, "size": Vector3(0.26, 0.62, 1), "up": 0.9, "trail": 0.12, "grow": 0.4,
				"col": ["FFA61E", "FFDC6A", "FFFFF0"], "power": [1.0, 0.1, 0.3, 0.4, 0.6]},
			{"kind": "flame", "each": ["_ribbon2", "_ribbon3"], "at": Vector3(0, -0.28, 0), "dir": Vector3(0, -0.3, -0.9), "n": 4, "ring": 0.10, "size": Vector3(0.16, 0.40, 1), "up": 0.5, "trail": 0.14,
				"col": ["FFA61E", "FFDC6A", "FFFFF0"], "power": [0.7, 0.3, 0.1, 0.2, 0.4]},
			{"kind": "flame", "each": ["_wing_lo", "_wing_ro"], "at": Vector3(0, 0.0, -0.05), "dir": Vector3(0, 0.3, -1), "n": 2, "ring": 0.03, "size": Vector3(0.12, 0.24, 1), "up": 0.4, "trail": 0.12,
				"col": FIRE, "power": [0.25, 0.8, 0.1, 0.2, 0.5]},
			{"kind": "mote", "each": ["_torch", "_ribbon2", "_ribbon3"], "at": Vector3(0, 0.1, 0), "n": 7, "size": Vector3(0.038, 0.8, 0.25), "up": -0.4, "col": SPARKS,
				"power": [0.6, 0.4, 0.3, 0.4, 0.8], "set": {"life": 1.0}},
		]},
	]
