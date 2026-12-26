extends SkinKit
## Silent Film (Flagship): everything in shades of gray, and the light of one
## projector.

## Dust in the light of a projector.
const DUST := ["8E8B86", "E6E2DA", "FFFFFF"]
## Hush's own sparks are solid stand-ins that never draw.
const HIDE := ["_static[0]", "_static[1]", "_static[2]", "_static[3]", "_static[4]", "_static[5]"]


func _init() -> void:
	glow = "F2F0EA"
	forms = 3
	colors = {
		"passive": ["F2F0EA", "9C9A96"],
		"Q": ["FFFFFF", "8E8C88"],
		"W": ["C9C7C2", "FFFFFF"],
		"E": ["EDEBE6", "7C7A77"],
		"R": ["FFFFFF", "A8A6A2"],
	}
	moments = ["cage", "implode", "burnout"]
	stuff = ["air", "tile"]
	kill = "hush_silent_film"
	body_fx_forms = [
		{"hide": HIDE, "fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.2, 0.1), "n": 5, "ring": 0.26, "size": Vector3(0.026, 0.4, 0.12), "up": 0.15, "col": DUST,
				"power": [0.5, 0.2, 0.3, 0.5, 0.7], "set": {"life": 1.4}},
		]},
		{"hide": HIDE, "fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.1, 0), "n": 9, "ring": 0.34, "size": Vector3(0.030, 0.5, 0.15), "up": 0.2, "col": DUST,
				"power": [0.6, 0.2, 0.3, 0.5, 0.7], "set": {"life": 1.4}},
		]},
		# The projector: its lamp burns behind the lens, and the dust shows it.
		{"hide": HIDE, "fx": [
			{"kind": "orb", "on": "_lens", "at": Vector3(0, 0, 0.05), "size": Vector3(0.10, 0, 0), "extra": 1.4, "col": ["A8A49C", "FFFAEE", "FFFFFF"], "power": [0.9, 0.1, 0.2, 0.3, 0.6]},
			{"kind": "mote", "on": "_lens", "at": Vector3(0, 0, 0.45), "n": 12, "ring": 0.16, "size": Vector3(0.028, 0.4, 0.15), "up": 0.1, "col": DUST,
				"power": [0.9, 0.2, 0.3, 0.5, 0.7], "set": {"life": 1.2}},
		]},
	]
