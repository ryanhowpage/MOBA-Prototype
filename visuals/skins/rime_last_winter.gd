extends SkinKit
## Last Winter (Flagship): a sleeper in a frosted pod, a knight the ice grew
## on, and the winter dragon over him.
## Ability effects: visuals/fx_kits/skins/rime_last_winter.gd.

const VAPOR := ["7FB4D8", "DDF2FF", "FFFFFF00"]
const GLINT := ["58A8E8", "C4ECFF", "FFFFFF"]


func _init() -> void:
	glow = "8AE4FF"
	forms = 3
	colors = {
		"passive": ["A4E6FF", "FFFFFF"],
		"Q": ["7EDCFF", "FFFFFF"],
		"W": ["98E4FF", "FFFFFF"],
		"E": ["8AE0FF", "FFFFFF"],
		"R": ["72D8FF", "FFFFFF"],
	}
	moments = ["shell", "shatter", "beacon"]
	stuff = ["ice", "spike"]
	kill = "ice_jaw"
	body_fx_forms = [_breath(0.55, 0), _breath(0.75, 5), _breath(1.1, 10)]


## His breath through the vents, longer in every form, and glints off the ice.
func _breath(far: float, count: int) -> Dictionary:
	var fx := [
		{"kind": "gas", "on": "head", "at": Vector3(0, -0.07, 0.17), "dir": Vector3(0, -0.15, 1), "n": 6, "size": Vector3(0.07, far, 0.18 + 0.16 * far), "up": 0.5, "col": VAPOR,
			"power": [0.8, 0.1, 0.0, 0.2, 0.8], "set": {"life": 1.6, "dense": 0.42}},
		{"kind": "gas", "each": ["_crystals", "_lid"], "dir": Vector3(0, -1, 0), "n": 5, "ring": 0.08, "size": Vector3(0.12, 0.55, 0.3), "col": VAPOR, "power": [0.6, 0.0, 0.0, 0.2, 0.7],
			"set": {"life": 1.8, "dense": 0.34}},
	]
	if count > 0:
		fx.append({"kind": "mote", "on": "torso", "at": Vector3(0, 0.6, -0.1), "n": count, "ring": 0.35, "size": Vector3(0.04, 0.6, 0.6), "up": 0.4, "col": GLINT, "power": [0.7, 0.1, 0.2, 0.3, 0.9], "set": {"life": 2.0}})
	return {"hide": ["_breath[0]", "_breath[1]", "_breath[2]"], "fx": fx}
