extends SkinKit
## Icarus (Flagship): wax and feathers, then dripping wax, then wings of the sun
## itself.

const SUN := ["F29A14", "FFC83E", "FFF8DA"]
const WAX := ["E8A83A", "FFDC8A", "FFF6D8"]
const DOWN := ["CDBB98", "FFF6E0", "FFFFFF"]


func _init() -> void:
	glow = "FFB936"
	forms = 3
	colors = {
		"Q": ["FFC258", "FFF2D0"],
		"W": ["FFB83A", "FFE9A4"],
		"E": ["FFDC9A", "FFFAEC"],
		"R": ["FFCB4C", "FFFDF0"],
		"passive": ["FFD88C", "FFF8E6"],
	}
	moments = ["pulse", "launch", "scatter"]
	stuff = ["fire", "petal"]
	kill = "burning_feathers"
	body_fx_forms = [
		# Wax and feathers: a little down comes loose.
		{"fx": [
			{"kind": "mote", "each": ["_wing_l2", "_wing_r2"], "at": Vector3(0, -0.2, 0), "n": 3, "ring": 0.2, "size": Vector3(0.036, 0.5, 0.2), "up": -0.35, "col": DOWN,
				"power": [0.25, 0.4, 0.3, 0.5, 0.7], "set": {"life": 1.6}},
		]},
		# The wax runs: hot drops fall, and the feather tips have caught.
		{"fx": [
			{"kind": "mote", "each": ["_wing_l2", "_wing_r2", "_wing_l3", "_wing_r3"], "at": Vector3(0, -0.12, 0), "n": 4, "ring": 0.18, "size": Vector3(0.036, 0.8, 0.05), "up": -1.0, "col": WAX,
				"power": [0.6, 0.2, 0.3, 0.5, 0.7], "set": {"life": 0.9}},
			{"kind": "flame", "each": ["_wing_l3", "_wing_r3"], "at": Vector3(0, -0.46, 0), "dir": Vector3(0, 0.4, -0.6), "n": 2, "ring": 0.06, "size": Vector3(0.11, 0.24, 1), "up": 0.8, "trail": 0.1, "col": SUN,
				"power": [0.6, 0.3, 0.2, 0.3, 0.6]},
		]},
		# The new wings: solar flame along both edges and round the halo.
		{"fx": [
			{"kind": "flame", "each": ["_wing_l2", "_wing_r2"], "at": Vector3(0, 0.02, 0), "dir": Vector3(0, 0.5, -0.8), "n": 4, "ring": 0.14, "size": Vector3(0.18, 0.40, 1), "up": 0.7, "trail": 0.14, "grow": 0.3, "col": SUN,
				"power": [0.8, 0.2, 0.3, 0.4, 0.7]},
			{"kind": "flame", "each": ["_wing_l3", "_wing_r3"], "at": Vector3(0, -0.10, 0), "dir": Vector3(0, 0.4, -0.9), "n": 5, "ring": 0.16, "size": Vector3(0.20, 0.48, 1), "up": 0.6, "trail": 0.16, "grow": 0.3, "col": SUN,
				"power": [0.9, 0.3, 0.3, 0.4, 0.7]},
			{"kind": "mote", "each": ["_wing_l3", "_wing_r3", "_halo"], "at": Vector3(0, 0, 0), "n": 6, "ring": 0.2, "size": Vector3(0.040, 0.8, 0.25), "up": -0.4, "col": SUN,
				"power": [0.7, 0.3, 0.3, 0.4, 0.8], "set": {"life": 1.1}},
		]},
	]
