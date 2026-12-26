extends SkinKit
## Thirteenth Moon (Flagship): a navigator under a thin moon, then all its
## phases, then its silver face. Silver dust comes off all three.

const SILVER := ["3E5AA8", "BCD0FF", "FBFCFF"]
## Wane's own six orbs of dark are solid stand-ins that never draw.
const HIDE := ["_motes[0]", "_motes[1]", "_motes[2]", "_motes[3]", "_motes[4]", "_motes[5]"]


func _init() -> void:
	glow = "D6E4FF"
	forms = 3
	tones = ["A9C0FF", "EEF3FF"]
	colors = {
		"passive": ["B4C8FF", "FFFFFF"],
		"Q": ["BCD0FF", "FFFFFF"],
		"W": ["7E98DC", "DCE8FF"],
		"E": ["C8D8FF", "FFFFFF"],
		"R": ["6F88D0", "EEF3FF"],
	}
	moments = ["orbit", "fold", "eclipse"]
	stuff = ["light", "drop"]
	kill = "thirteenth_moon"
	body_fx_forms = [_dust(6, 0.3), _dust(10, 0.45), _dust(15, 0.5)]


## `n` specks of silver that sift down off the moon behind her, `r` m wide.
func _dust(n: int, r: float) -> Dictionary:
	return {"hide": HIDE, "fx": [
		{"kind": "mote", "on": "_moon", "n": n, "size": Vector3(0.036, 0.8, r), "up": -0.55, "col": SILVER, "power": [0.8, 0.1, 0.3, 0.4, 0.8], "keys": {"R": 1.4}, "set": {"life": 2.2}},
		{"kind": "mote", "each": ["_motes[0]", "_motes[3]"], "n": 4, "size": Vector3(0.028, 0.1, 0.1), "trail": 0.9, "col": SILVER, "power": [0.7], "set": {"life": 1.0}},
	]}
