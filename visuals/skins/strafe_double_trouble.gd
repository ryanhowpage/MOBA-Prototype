extends SkinKit
## Double Trouble (Flagship). Two guns and a sack of money, a shuffled deck,
## and a wheel of six guns that never has to reload.

const LAMP := ["B0740E", "FFD27A", "FFF8E0"]

## Both her guns fire powder: no lightning (visuals/strafe_guns.gd).
var powder := true


func _init() -> void:
	glow = "FFD27A"
	forms = 3
	colors = {
		"passive": ["FFD27A", "FFF6D6"],
		"Q": ["FFCB5E", "FFFFFF"],
		"W": ["FFC24A", "FFF6D6"],
		"E": ["FFD27A", "FFFFFF"],
		"R": ["FFE0A0", "FFB63A"],
		"tally": ["FFD27A", "FFFFFF"],
		"true_shot": ["FFE0A0", "FFFFFF"],
	}
	moments = ["stack", "blink", "scatter"]
	stuff = ["metal", "casing"]
	kill = "six_holes"
	body_fx_forms = [
		{"fx": []},
		{"fx": [_sparks("_cards", 4, 0.3)]},
		{"fx": [_sparks("_cards", 4, 0.3), _sparks("_fan", 8, 0.5)]},
	]


## `n` lamp-gold sparks round part `on`.
func _sparks(on: String, n: int, r: float) -> Dictionary:
	return {"kind": "mote", "on": on, "at": Vector3.ZERO, "n": n, "ring": r, "size": Vector3(0.034, 0.45, r), "up": -0.3, "col": LAMP,
		"power": [0.55, 0.2, 0.3, 0.7, 1.0], "keys": {"R": 1.5}, "set": {"life": 1.5}}
