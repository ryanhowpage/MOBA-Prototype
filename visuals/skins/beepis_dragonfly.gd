extends SkinKit
## Dragonfly (Deep Space).


func _init() -> void:
	glow = "8AFFD0"
	tones = ["4AE0C0", "E69AFF"]
	moments = ["helix", "blink", "spiral"]
	stuff = ["air", "leaf"]
	# No boot jets: he flies on his wings.
	body_fx = {"hide": ["_flame_l", "_flame_r"], "fx": []}
	# The rounds are winged needles (visuals/fx_kits/skins/beepis_dragonfly.gd).
	colors = {"Q": ["58F2C0", "F2FFFB", "rail_spike", "kit", "stinger"], "R": ["8AFFD6", "E69AFF", "long_haul", "kit", "stinger"]}
