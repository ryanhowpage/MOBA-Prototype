extends SkinKit
## Before The Bell (Flagship): Tachyon on race day, a second ahead of herself,
## and as nothing but the finish.
## Ability effects: visuals/fx_kits/skins/tachyon_before_the_bell.gd.


func _init() -> void:
	glow = "E8F4FF"
	forms = 3
	colors = {
		"passive": ["DDF0FF", "FFE27A"],
		"Q": ["BFEFFF", "FFFFFF"],
		"W": ["FFE27A", "FFFFFF"],
		"E": ["CFF2FF", "FFE27A"],
		"R": ["F2F8FF", "FFE27A"],
	}
	moments = ["arcs", "blink", "short"]
	stuff = ["light", "cog"]
	kill = "before_the_bell"


## The rounds in her open barrels are lit white, not the gold of her own.
func tone(c: Color) -> Color:
	return Color(glow) if c.s > 0.12 else c
