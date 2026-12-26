extends SkinKit
## Cathedral (Flagship): Chorus as a chapel organ, a rose window and a whole
## church. Ability effects: visuals/fx_kits/skins/chorus_cathedral.gd.


func _init() -> void:
	glow = "FFD98A"
	forms = 3
	colors = {
		"passive": ["FFC65A", "9A78FF"],
		"Q": ["FFC65A", "5AD8E4"],
		"W": ["FFD98A", "FF7AC8"],
		"E": ["9A78FF", "FF7AC8"],
		"R": ["FFC65A", "7AA6FF"],
	}
	moments = ["pulse", "bloom", "glitch"]
	stuff = ["light", "note"]
	kill = "cathedral"
