extends SkinKit
## Master Builder (Flagship): a surveyor with a paper plan, a scaffold tower, a
## castle of blue lines that finishes itself. Chips of light come off whatever
## he is drawing.


func _init() -> void:
	forms = 3
	colors = {
		"Q": ["6CB0FF", "FFD890"],
		"W": ["5A9CF4", "FFFFFF"],
		"E": ["88C0FF", "FFE0A0"],
		"R": ["5AA0FF", "FFE4A8"],
		"passive": ["7CB8FF", "FFF0D0"],
	}
	# The turret's shots and the marks of what he builds are drawn outside the kit.
	tones = ["5AA0FF", "FFD890"]
	moments = ["cage", "fold", "glitch"]
	stuff = ["light", "tile"]
	kill = "blueprint_lines"
	body_fx_forms = [{"fx": [_chips("_hull", 0.35)]}, {"fx": [_chips("_hull", 0.5)]}, {"fx": [_chips("_castle", 0.9)]}]


func _chips(on: String, power: float) -> Dictionary:
	return {"kind": "mote", "on": on, "at": Vector3(0, 0.25, 0), "dir": Vector3.UP, "n": 7, "size": Vector3(0.03, 0.6, 0.5), "up": 0.5, "col": ["3E74D8", "8CC0FF", "FFFFFF"],
		"power": [power, 0.1, 0.3, 0.7, 0.8], "set": {"life": 1.6}}
