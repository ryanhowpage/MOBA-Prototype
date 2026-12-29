extends SkinKit
## End Of Days (Flagship): Epoch at dawn, at noon and at midnight.
## Ability effects: visuals/fx_kits/skins/epoch_end_of_days.gd.

const HOURS := [["E88A5A", "FFC79A", "FFF2E0"], ["E0A01E", "FFD861", "FFFBE6"], ["5A6ACB", "C9D8FF", "FFFFFF"]]


func _init() -> void:
	glow = "FFE0A0"
	forms = 3
	colors = {
		"passive": ["FFD27A", "FFF6DC"],
		"Q": ["FFC85A", "FFF4D0"],
		"W": ["C6D2FF", "FFFFFF"],
		"E": ["FFD88A", "FFFFFF"],
		"R": ["B8C8FF", "FFF0C0"],
	}
	moments = ["orbit", "fold", "freeze"]
	stuff = ["light", "cog"]
	kill = "midnight"
	body_fx_forms = [_hour(0), _hour(1), _hour(2)]


func _hour(f: int) -> Dictionary:
	var fx := [{"kind": "orb", "on": "_core_mesh", "at": Vector3(0, 0, 0.07), "scaled": true, "size": Vector3(0.12, 0, 0), "extra": [0.7, 1.2, 0.9][f], "col": HOURS[f], "power": [0.9, 0.0, 0.3, 0.3, 0.5]}]
	if f == 1:
		fx.append({"kind": "mote", "on": "_crown", "at": Vector3(0, 0.1, 0), "n": 8, "ring": 0.25, "size": Vector3(0.03, 0.4, 0.2), "up": -0.3, "col": HOURS[1], "power": [0.6, 0.3, 0.3, 0.5, 0.9]})
	elif f == 2:
		fx.append({"kind": "mote", "on": "_cloak", "at": Vector3(0, -0.45, -0.2), "n": 12, "ring": 0.4, "size": Vector3(0.035, 0.6, 0.2), "up": 0.4, "col": HOURS[2], "power": [0.7, 0.5, 0.3, 0.5, 1.0], "set": {"life": 1.8}})
	return {"hide": ["_core_mesh"], "fx": fx}
