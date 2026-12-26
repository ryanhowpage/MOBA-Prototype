extends SkinKit
## Long Winter (Flagship): a trapper in fresh snow, a queen under a crown of
## icicles, a frost king with a belt of comets.
## Ability effects: visuals/fx_kits/skins/oort_long_winter.gd.

const SNOW := ["8CC4E8", "E8F7FF", "FFFFFF"]
const VAPOR := ["7FB4D8", "DDF2FF", "FFFFFF00"]


func _init() -> void:
	glow = "A8ECFF"
	forms = 3
	colors = {
		"passive": ["C4EEFF", "FFFFFF"],
		"Q": ["A6E4FF", "FFFFFF"],
		"W": ["BCEBFF", "FFFFFF"],
		"E": ["CFF2FF", "FFFFFF"],
		"R": ["B0E8FF", "FFFFFF"],
	}
	moments = ["rain", "sink", "freeze"]
	stuff = ["ice", "crystal"]
	kill = "long_frost"
	body_fx_forms = [_cold(0.7, 4), _cold(0.85, 8), _cold(1.0, 13)]


## Cold off the gauntlet, and her own small snowfall, heavier every form.
func _cold(power: float, count: int) -> Dictionary:
	return {"fx": [
		{"kind": "gas", "on": "_gauntlet", "at": Vector3(0, -0.08, 0), "dir": Vector3(0, -1, 0), "n": 6, "ring": 0.07, "size": Vector3(0.14, 0.55, 0.32), "col": VAPOR, "power": [power, 0.0, 0.2, 0.3, 0.8],
			"set": {"life": 1.7, "dense": 0.42}},
		{"kind": "mote", "on": "head", "at": Vector3(0, 0.45, 0), "dir": Vector3.DOWN, "n": count, "ring": 0.3, "size": Vector3(0.045, 1.2, 0.6), "up": 0.7, "col": SNOW, "power": [0.8, 0.1, 0.2, 0.4, 1.0], "set": {"life": 2.4}},
	]}
