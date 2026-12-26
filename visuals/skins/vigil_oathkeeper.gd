extends SkinKit
## Oathkeeper (Flagship). A squire with a plain sword, a knight whose oath has
## begun to shine, and a paladin it has given wings.

const LIGHT := ["C98A1E", "FFD98A", "FFF9E6"]


func _init() -> void:
	glow = "FFE08A"
	forms = 3
	colors = {
		"passive": ["FFD98A", "FFF6DC"],
		"Q": ["FFCF6A", "FFF6DC"],
		"W": ["FFE3A6", "FFFFFF"],
		"E": ["FFCF6A", "FFFFFF"],
		"R": ["FFE8B8", "FFC24A"],
	}
	moments = ["halo", "launch", "ascend"]
	stuff = ["light", "star"]
	kill = "written_oath"
	body_fx_forms = [
		{"fx": []},
		{"fx": [_motes("_sword", Vector3(0, -0.6, 0), 6, 0.3)]},
		{"fx": [_motes("_sword", Vector3(0, -0.6, 0), 8, 0.3), _motes("_wing_l", Vector3(0.3, 0.2, -0.05), 7, 0.4), _motes("_wing_r", Vector3(-0.3, 0.2, -0.05), 7, 0.4)]},
	]


## `n` sparks of written light that drift up off part `on`.
func _motes(on: String, at: Vector3, n: int, wide: float) -> Dictionary:
	return {"kind": "mote", "on": on, "at": at, "n": n, "ring": wide * 0.6, "size": Vector3(0.036, 0.5, wide), "up": -0.4, "col": LIGHT,
		"power": [0.6, 0.1, 0.3, 0.6, 0.9], "keys": {"R": 1.4}, "set": {"life": 1.7}}
