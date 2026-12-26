extends SkinKit
## Transcontinental (Flagship). It gathers steam with the ultimate: a yard engine"s
## gray smoke, white steam and sparks for the express, and starlight for the last.

const SMOKE := ["1E1C1C", "6E6660", "C8BEB400"]
const STEAM := ["8A8E98", "DDE2EA", "FFFFFF00"]
const STARS := ["B08CD8", "FFE2A0", "FFFFFF"]


func _init() -> void:
	glow = "FFD98A"
	forms = 3
	colors = {
		"Q": ["F0B73C", "FFF2C8"],
		"W": ["E2A83C", "FFE2A0"],
		"E": ["FFD070", "FFF6DC"],
		"R": ["FFC24A", "FFF0B8"],
		"passive": ["F5BE50", "FFEFC4"],
	}
	# The kit's chains and hooks are drawn in his gold too.
	tones = ["F0B73C", "FFE2A0"]
	moments = ["orbit", "launch", "crater"]
	stuff = ["metal", "link"]
	kill = "iron_road"
	body_fx_forms = [_stack(0.41, SMOKE, 0.9, 0.0), _stack(0.46, STEAM, 0.9, 0.6), _stack(0.37, STEAM, 0.35, 1.0)]


## What comes out of the stack, `top` above its pivot: `smoke` strong, with
## `sparks` in it.
func _stack(top: float, col: Array, smoke: float, sparks: float) -> Dictionary:
	var fx := [
		{"kind": "gas", "on": "_stack", "at": Vector3(0, top, 0), "n": 8, "size": Vector3(0.14, 0.95, 0.5), "up": 0.8, "col": col,
			"power": [smoke, 0.35, 0.0, 0.2, 0.7], "set": {"life": 1.9, "dense": 0.5}},
	]
	if sparks > 0.0:
		fx.append({"kind": "mote", "on": "_stack", "at": Vector3(0, top, 0), "n": 7, "ring": 0.05, "size": Vector3(0.035, 0.7, 0.35), "up": 0.8, "col": STARS,
			"power": [0.4 * sparks, 0.4, 0.2, 0.5, 0.9], "set": {"life": 1.3}})
	return {"fx": fx}
