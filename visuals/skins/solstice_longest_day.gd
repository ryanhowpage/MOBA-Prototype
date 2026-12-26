extends SkinKit
## Longest Day (Flagship): Solstice at sunrise, in full eclipse and with the sky
## split down the middle.
## Ability effects: visuals/fx_kits/skins/solstice_longest_day.gd.

const SUNS := [["E8663A", "FFB45A", "FFF0C0"], ["C98A4A", "FFE3A8", "FFFFFF"], ["E89A1A", "FFD04A", "FFF8D0"]]


func _init() -> void:
	glow = "FFE2A0"
	forms = 3
	colors = {
		"passive": ["FFD070", "C8C4FF"],
		"Q": ["FFC24A", "FFF0C0"],
		"W": ["B9B4FF", "F2EEFF"],
		"E": ["FFD98A", "D6CCFF"],
		"R": ["FFC85A", "B7A8FF"],
	}
	moments = ["halo", "eclipse", "sink"]
	stuff = ["light", "star"]
	kill = "longest_day"
	body_fx_forms = [_day(0, 1.0, 0.24), _day(1, 0.7, 0.34), _day(2, 1.0, 0.27)]


## The sun beside her: a ball of light and the fire that fans out from it.
func _day(f: int, power: float, tall: float) -> Dictionary:
	var fx := [
		{"kind": "flame", "on": "_sun", "scaled": true, "n": 11, "ring": 0.1, "size": Vector3(0.13, tall, 1), "up": 0.12, "col": SUNS[f],
			"power": [0.9 * power, 0.0, 0.3, 0.3, 0.5], "set": {"fan": 1.0}},
	]
	if f != 1:  # In the eclipse the ball itself is dark (a part of the mesh).
		fx.append({"kind": "orb", "on": "_sun", "scaled": true, "size": Vector3(0.26, 0, 0), "extra": 0.9, "col": SUNS[f], "power": [1.0, 0.0, 0.3, 0.3, 0.5]})
	if f == 2:
		fx.append({"kind": "mote", "on": "_moon", "scaled": true, "n": 6, "ring": 0.2, "size": Vector3(0.03, 0.25, 0.3), "up": 0.3, "col": ["8FA0FF", "D6DEFF", "FFFFFF"],
			"power": [0.7, 0.3, 0.3, 0.5, 0.9], "set": {"life": 1.6}})
	return {"hide": ["_sun"], "fx": fx}
