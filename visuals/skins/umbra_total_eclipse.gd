extends SkinKit
## Total Eclipse (Flagship): Umbra as the sun with a bite out of it, half
## covered, and black. Ability effects: visuals/fx_kits/skins/umbra_total_eclipse.gd.

const DAY := ["E8961A", "FFCB52", "FFF6D0"]
const DUSK := ["C85A1A", "FF9E4A", "FFE8C0"]
const WHITE := ["A8B4E0", "F0F4FF", "FFFFFF"]


func _init() -> void:
	glow = "FFE6A8"
	forms = 3
	colors = {
		"passive": ["FFE2A0", "FFFFFF"],
		"Q": ["F4F0E4", "FFD98A"],
		"W": ["FFD27A", "FFFFFF"],
		"E": ["E8ECFF", "FFE2A8"],
		"R": ["F2F5FF", "FFD88A"],
	}
	moments = ["halo", "implode", "shade"]
	stuff = ["shadow", "star"]
	kill = "total_eclipse"
	body_fx_forms = [
		{"fx": [_corona(DAY, 0.16, 0.7, 0.94)]},
		{"fx": [_corona(DUSK, 0.20, 0.8, 0.6)]},
		{"fx": [_corona(WHITE, 0.30, 1.0, 0.94),
			{"kind": "mote", "on": "_cape", "at": Vector3(0, -0.6, -0.15), "n": 12, "ring": 0.35, "size": Vector3(0.035, 0.5, 0.2), "up": 0.3, "col": WHITE, "power": [0.7, 0.5, 0.3, 0.5, 1.0], "set": {"life": 1.8}}]},
	]


func _corona(col: Array, tall: float, power: float, fan: float) -> Dictionary:
	return {"kind": "flame", "on": "_corona", "dir": Vector3(0, 0, -1), "scaled": true, "n": 15, "ring": 0.245, "size": Vector3(0.13, tall, 1), "up": 0.12, "col": col,
		"power": [power, 0.0, 0.3, 0.3, 0.6], "set": {"fan": fan, "fan_from": -fan * 0.5}}
