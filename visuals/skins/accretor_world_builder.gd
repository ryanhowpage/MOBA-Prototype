extends SkinKit
## World Builder (Flagship): bare rock, an ocean world, a garden world. What
## its body gives off grows with it: dust, sea mist, then pollen in the sun.


func _init() -> void:
	forms = 3
	colors = {
		"Q": ["E8C06A", "FFF2CC"],
		"W": ["C8B48A", "FFE9B8"],
		"E": ["F0CC7A", "FFFFFF"],
		"R": ["FFD98A", "9CC84A"],
		"passive": ["F2C060", "FFF6DE"],
	}
	moments = ["orbit", "implode", "dissolve"]
	stuff = ["rock", "rock"]
	kill = "blue_horizon"
	body_fx_forms = [
		{"fx": [_motes(["6E7482", "B4BAC8", "E4E8F0"], 0.35)]},
		{"fx": [_motes(["7FC4C0", "D8F0E8", "FFFFFF"], 0.45), _mist()]},
		{"fx": [_motes(["B8D85A", "FFE08A", "FFF8DC"], 0.8)]},
	]


## Specks that hang in the air round him.
func _motes(col: Array, power: float) -> Dictionary:
	return {"kind": "mote", "on": "torso", "at": Vector3(0, 0.1, 0), "dir": Vector3.UP, "n": 8, "size": Vector3(0.035, 0.7, 0.62), "up": 0.5, "col": col,
		"power": [power, 0.2, 0.2, 0.5, 0.6], "set": {"life": 2.4}}


func _mist() -> Dictionary:
	return {"kind": "gas", "on": "torso", "at": Vector3(0, -0.3, 0), "n": 6, "size": Vector3(0.3, 0.4, 0.5), "up": 0.3, "col": ["8FB8B4", "E8F4F0", "FFFFFF00"],
		"power": [0.35, 0.2, 0.0, 0.2, 0.3], "set": {"life": 2.4, "dense": 0.25}}
