extends SkinKit
## Faster Than Light (Flagship): Redshift with one after-image, split in three
## colors, and as two lights. Ability effects:
## visuals/fx_kits/skins/redshift_faster_than_light.gd.

const AMBER := ["B45A08", "FFB02E", "FFF0CE"]
const VIOLET := ["6E22CC", "AC60FF", "F3E6FF"]
const PALE := ["8AA0C8", "DCE8FF", "FFFFFF"]


func _init() -> void:
	glow = "E8F0FF"
	forms = 3
	colors = {
		"passive": ["FFB02E", "AC60FF"],
		"Q": ["FFB840", "B070FF"],
		"W": ["AC60FF", "FFC45A"],
		"E": ["FFB02E", "C090FF"],
		"R": ["A04CFF", "FFB02E"],
	}
	moments = ["pulse", "blink", "glitch"]
	stuff = ["light", "arrow"]
	kill = "two_lights"
	body_fx_forms = [
		{"fx": [_jet(0.08, PALE, 0.36), _jet(-0.08, PALE, 0.36)]},
		{"fx": [_jet(0.08, AMBER, 0.46), _jet(-0.08, VIOLET, 0.46)]},
		{"fx": [_jet(0.08, AMBER, 0.6), _jet(-0.08, VIOLET, 0.6), _dust("_stream_l_low", AMBER), _dust("_stream_r_low", VIOLET)]},
	]


func _jet(x: float, col: Array, tall: float) -> Dictionary:
	return {"kind": "jet", "on": "torso", "at": Vector3(x, 0.31, -0.14), "dir": Vector3(0, -0.7, -0.6), "size": Vector3(0.16, tall, 1), "grow": 0.5, "col": col, "power": [0.5, 0.8, 0.0, 0.3, 0.8]}


func _dust(on: String, col: Array) -> Dictionary:
	return {"kind": "mote", "on": on, "at": Vector3(0, -0.1, -0.2), "dir": Vector3(0, 0, -1), "n": 8, "ring": 0.08, "size": Vector3(0.035, 0.7, 0.15), "up": 0.0, "col": col, "power": [0.7, 1.0, 0.3, 0.6, 1.0]}
