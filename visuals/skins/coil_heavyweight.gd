extends SkinKit
## Heavyweight (Flagship): Coil as an old prizefighter, a champion under the
## lights, and the ring itself, with live ropes.
## Ability effects: visuals/fx_kits/skins/coil_heavyweight.gd.

const LIVE := ["2E8FB4", "9FE6FF", "FAFEFF"]


func _init() -> void:
	glow = "9FE0FF"
	forms = 3
	colors = {
		"passive": ["9FE6FF", "FFC85A"],
		"Q": ["9FE6FF", "FFC85A"],
		"W": ["FFC85A", "9FE6FF"],
		"E": ["FFD27A", "FFFFFF"],
		"R": ["AEEAFF", "FFC85A"],
	}
	moments = ["pulse", "launch", "crater"]
	stuff = ["volt", "note"]
	kill = "heavyweight"
	body_fx_forms = [_gloves(0.35), _gloves(0.6), _gloves(1.0)]


## Current between his fists, more of it with each form.
func _gloves(power: float) -> Dictionary:
	return {"hide": ["_arc"], "fx": [
		{"kind": "arc", "on": "hand_l", "at": Vector3(0, -0.1, 0), "to": "hand_r", "to_at": Vector3(0, -0.1, 0), "of": "_arc", "size": Vector3(0.3, 0, 0), "col": LIVE,
			"power": [0.7 * power, 0.0, 0.4, 0.5, 0.6]},
		{"kind": "mote", "each": ["hand_l", "hand_r"], "at": Vector3(0, -0.1, 0), "n": 4, "size": Vector3(0.03, 0.22, 0.25), "up": 1.0, "col": LIVE,
			"power": [0.4 * power, 0.0, 0.4, 0.6, 1.0], "set": {"life": 0.45, "streak": 0.6}},
	]}
