extends SkinKit
## Solar Clipper (Flagship): a rowboat captain, the captain of a gold clipper,
## then a ship of light. Ability effects: visuals/fx_kits/skins/vela_solar_clipper.gd.

const SPARK := ["FFB43C", "FFE08A", "FFFFFF"]
const DAWN := ["F08AC0", "FFC874", "FFFFFF"]


func _init() -> void:
	glow = "FFD98A"
	forms = 3
	tones = ["FFC24E", "FFE6A8"]
	colors = {
		"passive": ["FFC04A", "FFF2CC"],
		"Q": ["FFC858", "FFFFFF"],
		"W": ["F6B63C", "FFE9AE"],
		"E": ["FFD27A", "F0A8D4"],
		"R": ["FFBE48", "FFF6DC"],
	}
	moments = ["halo", "launch", "dissolve"]
	stuff = ["light", "tile"]
	kill = "solar_clipper"
	body_fx_forms = [
		{},
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.6, -0.25), "n": 8, "ring": 0.35, "size": Vector3(0.034, 0.6, 0.2), "up": 0.4, "col": SPARK, "power": [0.7, 0.3, 0.3, 0.5, 0.8], "set": {"life": 1.2}},
		]},
		{"fx": [
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.6, -0.25), "n": 16, "ring": 0.45, "size": Vector3(0.040, 0.7, 0.25), "up": 0.4, "col": DAWN, "power": [0.9, 0.3, 0.4, 0.6, 0.9], "set": {"life": 1.4}},
		]},
	]
