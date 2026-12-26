extends SkinKit
## Davy's Locker (Flagship): a salvage diver, the haunted chest he should have
## left alone, then the whole ship. Ability effects: visuals/fx_kits/skins/salvor_davys_locker.gd.

const GHOST := ["12808C", "4FE8E0", "E6FFFC"]
const BUBBLE := ["6FB4C4", "BDEAF0", "FFFFFF"]


func _init() -> void:
	glow = "7FF4F0"
	forms = 3
	tones = ["36C8D0", "F0C860"]
	colors = {
		"passive": ["36C8D0", "F0C860"],
		"Q": ["2FBCC8", "F2CE6C"],
		"W": ["52C4D8", "E8D6A0"],
		"E": ["3AD0D4", "DCFFFC"],
		"R": ["28B4C8", "FFD87A"],
	}
	moments = ["cage", "sink", "implode"]
	stuff = ["water", "crate"]
	kill = "davys_locker"
	body_fx_forms = [
		{"fx": [
			{"kind": "mote", "on": "head", "at": Vector3(0.14, 0.2, 0), "n": 4, "size": Vector3(0.04, 0.5, 0.08), "up": 0.8, "col": BUBBLE, "power": [0.6, 0.2, 0.3, 0.5, 0.7], "set": {"life": 1.2}},
		]},
		{"fx": _lights(0.9) + [
			{"kind": "mote", "on": "_chest", "at": Vector3(0, 0.25, -0.15), "n": 10, "ring": 0.16, "size": Vector3(0.036, 0.6, 0.15), "up": 0.7, "col": GHOST, "power": [0.8, 0.2, 0.4, 0.6, 0.9], "set": {"life": 1.2}},
		]},
		{"fx": _lights(1.2) + [
			{"kind": "mote", "on": "_bow", "at": Vector3(0, 0.1, 0), "n": 14, "ring": 0.4, "size": Vector3(0.038, 0.6, 0.3), "up": 0.5, "col": GHOST, "power": [0.8, 0.3, 0.4, 0.6, 0.9], "set": {"life": 1.4}},
		]},
	]


## The three lights out of the chest, each trailing a little.
func _lights(power: float) -> Array:
	var out := []
	for i in 3:
		out.append({"kind": "mote", "on": "_lights[%d]" % i, "n": 4, "ring": 0.03, "size": Vector3(0.034, 0.4, 0.05), "up": 0.5, "col": GHOST, "power": [power, 0.2, 0.3, 0.3, 0.5], "set": {"life": 0.8}})
	return out
