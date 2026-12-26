extends SkinKit
## Black Heart (Flagship): a dim star in an iron cage, a cage the star has
## begun to bend, and a crushed white star with light itself bent round it.

const EMBER := ["7A2A12", "D9622A", "FFB070"]
const HEAT := ["B8501A", "FFA24A", "FFF0D0"]
const COLD := ["5A6AA8", "C9D8FF", "FFFFFF"]


func _init() -> void:
	glow = "FFB070"
	forms = 3
	colors = {
		"passive": ["FFA95A", "E6ECFF"],
		"Q": ["FFA95A", "F2F6FF"],
		"W": ["B9C6EE", "FFFFFF"],
		"E": ["A9B4D2", "FFC890"],
		"R": ["E6ECFF", "9FB2F0"],
	}
	moments = ["cage", "implode", "implode"]
	stuff = ["metal", "spike"]
	kill = "magnetar_black_heart"
	body_fx_forms = [
		{"hide": ["_core"], "fx": [_star(EMBER, 0.20, 0.7), _fall(EMBER, 5, 0.3)]},
		{"hide": ["_core"], "fx": [_star(HEAT, 0.25, 1.3), _fall(HEAT, 10, 0.4)]},
		{"hide": ["_core"], "fx": [_star(COLD, 0.115, 1.8), _fall(COLD, 16, 0.6)]},
	]


func _star(col: Array, size: float, extra: float) -> Dictionary:
	return {"kind": "orb", "on": "_core", "scaled": true, "size": Vector3(size, 0, 0), "extra": extra, "col": col, "power": [1.0, 0.0, 0.3, 0.3, 0.5]}


## Filings that fall in toward the star.
func _fall(col: Array, n: int, streak: float) -> Dictionary:
	return {"kind": "mote", "on": "head", "n": n, "size": Vector3(0.028, 0.5, 0.36), "up": -0.8, "col": col, "power": [0.6, 0.0, 0.4, 0.6, 1.0], "set": {"life": 0.8, "streak": streak}}
