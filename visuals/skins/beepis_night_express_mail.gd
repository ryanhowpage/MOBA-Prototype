extends SkinKit
## Night Express Mail (Flagship): a postal flyer, a sleigh plane pulled by paper
## cranes, a mail plane with a comet's tail.
## Ability effects: visuals/fx_kits/skins/beepis_night_express_mail.gd.

const LAMP := ["C8701A", "FFC860", "FFF8DC"]
const STAR := ["6A48C8", "C4ACFF", "FFFFFF"]
const LETTERS := ["B8862A", "FFE0A0", "FFFFFF"]


func _init() -> void:
	glow = "FFD27A"
	forms = 3
	colors = {
		"passive": ["FFDC96", "FFFFFF"],
		"Q": ["FFCF72", "FFF6DC", "rail_spike", "kit", "letter"],
		"W": ["FFE2A6", "C4ACFF"],
		"E": ["FFC45C", "FFFFFF"],
		"R": ["FFD27A", "C4ACFF", "long_haul", "kit", "letter"],
	}
	moments = ["stack", "launch", "ascend"]
	stuff = ["light", "bird"]
	kill = "airmail"
	body_fx_forms = [_engines(LAMP, 0.55, 3), _engines(LAMP, 0.7, 6), _engines(STAR, 1.05, 12)]


## Two warm burners and the glow of the post; a comet's tail at the end.
func _engines(col: Array, long: float, count: int) -> Dictionary:
	return {"hide": ["_flame_l", "_flame_r"], "fx": [
		{"kind": "jet", "each": ["_flame_l", "_flame_r"], "at": Vector3(0, 0.19, 0), "dir": Vector3.DOWN, "size": Vector3(0.34, long, 1), "grow": 0.35, "of": "*", "col": col},
		{"kind": "mote", "each": ["_flame_l", "_flame_r"], "at": Vector3(0, -0.05, 0), "dir": Vector3.DOWN, "n": count, "size": Vector3(0.05, long * 1.3, 0.22), "up": -0.1, "col": LETTERS,
			"power": [0.7, 0.3, 0.2, 0.3, 0.8], "set": {"life": 1.2}},
	]}
