extends SkinKit
## Guardian Angel (Flagship): a paper angel, a porcelain one, and an angel of
## light with six wings and a halo of hands.
## Ability effects: visuals/fx_kits/skins/lumen_guardian_angel.gd.

const WARM := ["C8941C", "FFE9A0", "FFFFF4"]


func _init() -> void:
	glow = "FFE6A8"
	forms = 3
	colors = {
		"passive": ["FFF0C8", "FFFFFF"],
		"Q": ["FFE29A", "FFFFFF"],
		"W": ["FFEDB8", "FFFFFF"],
		"E": ["FFE6A8", "D6C8FF"],
		"R": ["FFEAB0", "FFFFFF"],
	}
	moments = ["beam", "fold", "dissolve"]
	stuff = ["light", "petal"]
	kill = "angel_wings"
	body_fx_forms = [_glow_of(0.36, 4), _glow_of(0.45, 7), _glow_of(0.6, 14)]


## A candle's worth of light under the gown and slow sparks over the halo.
func _glow_of(long: float, count: int) -> Dictionary:
	return {"fx": [
		{"kind": "jet", "on": "_drone", "at": Vector3(0, -0.3, 0), "dir": Vector3.DOWN, "size": Vector3(0.3, long, 1), "col": WARM, "power": [0.5, 0.3, 0.0, 0.1, 0.4]},
		{"kind": "mote", "on": "_drone", "at": Vector3(0, 0.35, 0), "n": count, "ring": 0.2, "size": Vector3(0.045, 0.5, 0.5), "up": -0.25, "col": WARM, "power": [0.6, 0.0, 0.2, 0.3, 0.9], "set": {"life": 2.2}},
	]}
