extends SkinKit
## World Anchor (Flagship): a dock hand's hook, chains that rise by themselves,
## and the anchor that holds the stars. Everything she throws runs on chain.

const STARS := ["3A78BC", "9CD0FF", "FFFFFF"]
const DROPS := ["4E7690", "BCD8EA", "FFFFFF"]


func _init() -> void:
	glow = "6FB8FF"
	forms = 3
	colors = {
		"Q": ["A8BCD0", "8CC8FF"],
		"W": ["90A8C0", "BCE0FF"],
		"E": ["9CB4CC", "E6F4FF"],
		"R": ["8CC8FF", "FFFFFF"],
		"passive": ["9CB8D0", "BCE0FF"],
	}
	moments = ["helix", "sink", "crater"]
	stuff = ["water", "link"]
	kill = "hawser_world_anchor"
	body_fx_forms = [
		_deep("DROPS", 0.35), _deep("STARS", 0.5), _deep("STARS", 0.9),
	]


func strand() -> Mesh:
	return preload("res://visuals/fx_kits/skins/harbor.gd").link("56687C", "C4D6E8")


## Drops of the sea at first, then small blue stars.
func _deep(what: String, power: float) -> Dictionary:
	var stars := what == "STARS"
	return {"fx": [
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.12, 0), "dir": Vector3.UP if stars else Vector3.DOWN, "n": 10 if stars else 6, "ring": 0.34, "size": Vector3(0.036, 0.6, 0.2), "up": 0.4 if stars else 2.0,
			"col": STARS if stars else DROPS, "power": [power, 0.2, 0.3, 0.5, 0.8], "set": {"life": 1.6 if stars else 1.1}},
	]}
