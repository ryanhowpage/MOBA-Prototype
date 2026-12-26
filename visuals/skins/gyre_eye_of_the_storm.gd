extends SkinKit
## Eye Of The Storm (Flagship): Gyre as a cloud shepherd, a storm and its eye.
## Ability effects: visuals/fx_kits/skins/gyre_eye_of_the_storm.gd.

const PUFFS := ["_puffs[0]", "_puffs[1]", "_puffs[2]", "_puffs[3]", "_puffs[4]", "_puffs[5]", "_puffs[6]", "_puffs[7]", "_puffs[8]"]
const RAIN := ["5E86C8", "A9CCF2", "FFFFFF"]


func _init() -> void:
	glow = "A9DCFF"
	forms = 3
	colors = {
		"passive": ["BFE0FF", "FFFFFF"],
		"Q": ["A9D4F6", "FFFFFF"],
		"W": ["9CC2EE", "F2F8FF"],
		"E": ["C8E8FF", "FFFFFF"],
		"R": ["8FB6EA", "FFF3C4"],
	}
	moments = ["vortex", "bloom", "dissolve"]
	stuff = ["air", "water"]
	kill = "eye_of_the_storm"
	body_fx_forms = [
		{"hide": PUFFS, "fx": _winds(["C9E4FA", "F4FBFF", "FFFFFF00"], 0.35)},
		{"hide": PUFFS, "fx": _winds(["4A5268", "8C97AE", "C4CEE000"], 0.75) + [
			_rain("_clouds[0]"), _rain("_clouds[4]"), _rain("_clouds[8]"),
			{"kind": "arc", "on": "_clouds[1]", "to": "_clouds[4]", "size": Vector3(0.14, 0, 0), "col": ["B8860C", "FFE17A", "FFFFF0"], "power": [0.3, 0.0, 0.3, 0.4, 0.9]},
			{"kind": "gas", "on": "hips", "at": Vector3(0, -0.52, 0), "dir": Vector3(0, -0.2, 0), "n": 12, "ring": 0.5, "size": Vector3(0.22, 0.14, 0.42), "up": 0.3,
				"trail": 0.35, "col": ["3A4258", "8791A8", "C4CEE000"], "power": [0.9, 0.5, 0.4, 0.4, 0.8], "set": {"life": 2.2, "dense": 0.5}},
		]},
		{"hide": PUFFS, "fx": _winds(["B4CCF2", "F4F9FF", "FFFFFF00"], 0.6) + [
			{"kind": "gas", "on": "hips", "at": Vector3(0, -0.62, 0), "dir": Vector3(0, -0.2, 0), "n": 10, "ring": 0.42, "size": Vector3(0.2, 0.12, 0.4), "up": 0.3,
				"trail": 0.35, "col": ["8FA6D6", "F0F6FF", "FFFFFF00"], "power": [0.7, 0.4, 0.3, 0.3, 0.7], "set": {"life": 2.4, "dense": 0.4}},
			{"kind": "mote", "on": "_eye", "at": Vector3(0, 0.1, -0.1), "n": 9, "ring": 0.35, "size": Vector3(0.03, 0.35, 0.4), "up": 0.4, "col": ["8FC8FF", "D8F0FF", "FFFFFF"],
				"power": [0.6, 0.3, 0.3, 0.4, 0.9], "set": {"life": 1.8}},
		]},
	]


## The little whirl in each hand.
func _winds(col: Array, power: float) -> Array:
	return [{"kind": "gas", "each": ["_vortex[0]", "_vortex[1]"], "at": Vector3(0, -0.10, 0.01), "dir": Vector3.DOWN, "n": 5, "ring": 0.03, "size": Vector3(0.08, 0.2, 0.2), "up": -0.2,
		"trail": 0.12, "col": col, "power": [power, power * 0.6, power, power * 1.2, power * 1.4], "set": {"life": 0.8, "dense": 0.5}}]


## Rain falling out of one small cloud.
func _rain(on: String) -> Dictionary:
	return {"kind": "mote", "on": on, "at": Vector3(0, -0.02, 0), "dir": Vector3.DOWN, "n": 7, "ring": 0.09, "size": Vector3(0.022, 0.75, 0.05), "up": -1.0, "col": RAIN,
		"power": [0.9, 0.7, 0.6, 0.6, 1.0], "set": {"life": 0.6, "streak": 0.9}}
