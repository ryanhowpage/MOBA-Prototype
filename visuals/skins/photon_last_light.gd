extends SkinKit
## Last Light (Flagship): the keeper of a lighthouse, then its lamp room, then
## the light itself. Moths of lamplight and sea mist drift round her.

const LAMP := ["C07A1C", "FFE08A", "FFFDF0"]
const MIST := ["6E8590", "E8DEC0", "FFF8E040"]


func _init() -> void:
	glow = "FFE08A"
	forms = 3
	colors = {
		"Q": ["FFE08A", "FFF8E0"],
		"W": ["FFD66A", "FFF4D0"],
		"E": ["FFEBB0", "FFD66A"],
		"R": ["FFE08A", "FFFFFF"],
		"passive": ["FFE8A4", "FFFFFF"],
	}
	moments = ["beam", "blink", "shatter"]
	stuff = ["light", "shard"]
	kill = "photon_last_light"
	body_fx_forms = [_glimmer(0.35, 0.0), _glimmer(0.6, 0.35), _glimmer(0.9, 0.55)]


## Lamplight that drifts off her, and `mist` lit up behind.
func _glimmer(motes: float, mist: float) -> Dictionary:
	var fx := [
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.20, 0), "n": 8, "ring": 0.32, "size": Vector3(0.030, 0.55, 0.22), "up": 0.5,
			"col": LAMP, "power": [motes, 0.1, 0.3, 0.5, 0.7], "set": {"life": 1.6}},
	]
	if mist > 0.0:
		fx.append({"kind": "gas", "on": "hips", "at": Vector3(0, -0.12, -0.18), "dir": Vector3(0, -0.1, -1), "n": 5, "ring": 0.16, "size": Vector3(0.15, 0.5, 0.42), "up": 0.1, "trail": 0.3,
			"col": MIST, "power": [mist, 0.0, 0.1, 0.2, 0.6], "set": {"life": 1.7, "dense": 0.35, "glow": 0.3}})
	return {"fx": fx}
