extends SkinKit
## Pickle King (Flagship): Goobler with a pickle cart, on a throne and with a
## kingdom in a jar.
## Ability effects: visuals/fx_kits/skins/goobler_pickle_king.gd.

const BRINE := ["6E8A1E", "B9DC3E", "F4FFC0"]
const GOLD := ["C98A1E", "FFD45A", "FFF6CC"]


func _init() -> void:
	glow = "D6F05A"
	forms = 3
	colors = {
		"passive": ["C4DE4A", "FFE08A"],
		"Q": ["B9DC3E", "F6FFC8"],
		"W": ["FFD45A", "FFF6CC"],
		"E": ["C4DE4A", "FFFFFF"],
		"R": ["E4DC4A", "FFF6CC"],
	}
	moments = ["fountain", "sink", "dissolve"]
	stuff = ["water", "gold"]
	kill = "pickle_king"
	body_fx_forms = [
		_jets([]),
		_jets([_bubbles("_stand", 8, 0.13)]),
		_jets([_bubbles("_stand", 12, 0.15),
			{"kind": "mote", "on": "_crown", "at": Vector3(0, 0.16, 0), "n": 6, "ring": 0.2, "size": Vector3(0.028, 0.35, 0.2), "up": 0.4, "col": GOLD,
				"power": [0.6, 0.3, 0.3, 0.4, 0.9], "set": {"life": 1.3}},
		]),
	]


func _jets(more: Array) -> Dictionary:
	return {"hide": ["_jets[0]", "_jets[1]", "_jets[2]", "_jets[3]"], "fx": [
		{"kind": "jet", "each": ["_jets[0]", "_jets[1]", "_jets[2]", "_jets[3]"], "at": Vector3(0, -0.08, 0), "size": Vector3(0.16, 0.34, 1), "grow": 0.5, "col": BRINE,
			"power": [0.7, 0.8, 0.2, 0.2, 1.1]},
	] + more}


## Bubbles rising in the glass on his back.
func _bubbles(on: String, n: int, ring: float) -> Dictionary:
	return {"kind": "mote", "on": on, "at": Vector3(0, -0.10, -0.20), "dir": Vector3.UP, "n": n, "ring": ring, "size": Vector3(0.026, 0.42, 0.04), "up": 0.8, "col": BRINE,
		"power": [0.9, 0.9, 0.9, 0.9, 1.2], "set": {"life": 1.5}}
