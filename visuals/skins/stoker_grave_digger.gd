extends SkinKit
## Grave Digger (Orbit): cold violet fire in the lanterns. Ability effects:
## visuals/fx_kits/skins/stoker_grave_digger.gd.

const LANTERN := ["6B2A9A", "B45CF0", "F0DCFF"]


func _init() -> void:
	glow = "C07AF4"
	colors = {
		"Q": ["B45CF0", "F0DCFF"],
		"W": ["A44EE0", "D8A8FF"],
		"E": ["D8C8E4", "B45CF0"],
		"R": ["B050F0", "F0DCFF"],
		"passive": ["AC58E8", "DDB4FF"],
	}
	moments = ["pulse", "sink", "dissolve"]
	stuff = ["void", "slab"]
	# The lanterns burn where the chimneys were.
	body_fx = {"fx": [_lantern("_stack_l"), _lantern("_stack_r"),
		{"kind": "gas", "each": ["_stack_l", "_stack_r"], "at": Vector3(0, 0.02, 0), "n": 7, "size": Vector3(0.12, 1.0, 0.6), "up": 0.5, "col": ["6A5C74", "CFC4D8", "FFFFFF50"],
			"power": [0.0], "keys": {"E": 1.4}, "set": {"life": 0.9, "dense": 0.5}},
		{"kind": "mote", "on": "_load", "at": Vector3(0, 0, 0.05), "n": 5, "size": Vector3(0.026, 0.4, 0.16), "up": -0.5, "col": LANTERN,
			"power": [0.4, 0.1, 0.5, 0.8, 0.6], "keys": {"W": 1.6}, "set": {"life": 0.9}},
	]}


func _lantern(on: String) -> Dictionary:
	return {"kind": "flame", "on": on, "at": Vector3(0, -0.165, 0), "n": 3, "ring": 0.012, "size": Vector3(0.10, 0.19, 1), "up": 0.8, "grow": 0.35,
		"col": LANTERN, "power": [0.8, 0.2, 0.3, 0.4, 0.4], "keys": {"Q": 1.2, "E": 1.0, "R": 2.2}}
