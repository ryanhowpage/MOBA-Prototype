extends SkinKit
## Sleeping Giant (Flagship): a mossy boulder, a waking wood, a hill village.
## Pollen drifts off him, and once people live on him, smoke from their hearths.


func _init() -> void:
	forms = 3
	colors = {
		"Q": ["B4CC4A", "FFE9A8"],
		"W": ["C8B88A", "D8E87A"],
		"E": ["A8B84A", "FFD98A"],
		"R": ["C8D84A", "FFF2C0"],
		"passive": ["B8CC5A", "FFF0B0"],
	}
	moments = ["shell", "sink", "scatter"]
	stuff = ["life", "leaf"]
	kill = "green_hill"
	body_fx_forms = [
		{"fx": [_pollen(0.35)]},
		{"fx": [_pollen(0.7)]},
		{"fx": [_pollen(0.6), {"kind": "gas", "each": ["_trees[0]", "_trees[1]"], "at": Vector3(0.03, 0.2, 0), "n": 5, "size": Vector3(0.06, 0.6, 0.26), "up": 0.8,
			"col": ["8A8478", "D8D2C4", "F4F0E400"], "power": [0.6, 0.1, 0.0, 0.1, 0.3], "set": {"life": 2.6, "dense": 0.4}}]},
	]


func _pollen(power: float) -> Dictionary:
	return {"kind": "mote", "on": "torso", "at": Vector3(0, 0.3, 0), "dir": Vector3.UP, "n": 7, "size": Vector3(0.032, 0.8, 0.6), "up": 0.5, "col": ["B8CC5A", "FFE9A8", "FFFFFF"],
		"power": [power, 0.2, 0.2, 0.5, 0.6], "set": {"life": 2.6}}
