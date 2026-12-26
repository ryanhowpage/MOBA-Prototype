extends SkinKit
## Smoke And Mirrors (Flagship): a stage magician whose cape turns to smoke,
## and then all of him does but the hat and the grin.

const SMOKE := ["2C1450", "7A48C8", "D9B8FF70"]
const LIGHTS := ["5A2CB4", "C08CFF", "FFF6FF"]
## Zerus's own balls of haze are solid stand-ins that never draw.
const HIDE := ["_haze[0]", "_haze[1]", "_haze[2]", "_haze[3]", "_haze[4]", "_haze[5]", "_haze[6]", "_haze[7]", "_haze[8]", "_haze[9]", "_bolt"]


func _init() -> void:
	glow = "B06CFF"
	forms = 3
	colors = {
		"passive": ["B07CF4", "F4ECFF"],
		"Q": ["9A62E8", "F4ECFF"],
		"W": ["A96CF0", "FFFFFF"],
		"E": ["7E48CC", "E0CCFF"],
		"R": ["A060F0", "FFFFFF"],
		"CQ": ["C08CFF", "FFFFFF"],
		"CW": ["9A62E8", "FFFFFF"],
		"CE": ["C794FF", "FFFFFF"],
	}
	moments = ["vortex", "bloom", "scatter"]
	stuff = ["air", "bird"]
	kill = "smoke_and_mirrors"
	body_fx_forms = [_smoke(1, 0.5, false), _smoke(2, 0.8, false), _smoke(3, 1.0, true)]


## What each form gives off: a wisp round the boots, then the cape, then him.
func _smoke(form: int, power: float, spirit: bool) -> Dictionary:
	var fx := [
		{"kind": "gas", "each": ["_haze[0]", "_haze[4]", "_haze[8]"] if form > 1 else ["_haze[0]", "_haze[4]"], "n": 3, "size": Vector3(0.2, 0.3, 0.45), "up": 0.5, "trail": 0.3, "col": SMOKE,
			"power": [power], "set": {"life": 1.4, "dense": 0.42, "glow": 0.35}},
		{"kind": "gas", "on": "_coat", "scaled": true, "at": Vector3(0, -1.0, -0.06), "dir": Vector3.DOWN, "n": 4 + 2 * form, "ring": 0.24, "size": Vector3(0.22, 0.4, 0.5), "trail": 0.4, "col": SMOKE,
			"power": [power], "set": {"life": 1.4, "dense": 0.42, "glow": 0.35}},
		{"kind": "orb", "on": "_bolt", "scaled": true, "size": Vector3(0.16, 0, 0), "extra": 1.1, "col": LIGHTS},
	]
	if form > 1:
		fx.append({"kind": "gas", "on": "_cape", "at": Vector3(0, -0.7, -0.12), "dir": Vector3(0, -0.4, -1), "n": 4 + form, "ring": 0.2, "size": Vector3(0.18, 0.5, 0.5), "up": 0.1, "trail": 0.5, "col": SMOKE,
			"power": [power, 0.2, 0.1, 0.2, 0.3], "set": {"life": 1.4, "dense": 0.4, "glow": 0.35}})
	if spirit:
		fx.append({"kind": "gas", "on": "_wisp", "at": Vector3(0, -0.55, 0), "dir": Vector3.DOWN, "n": 6, "ring": 0.08, "size": Vector3(0.2, 0.35, 0.36), "trail": 0.4, "col": SMOKE,
			"power": [power], "set": {"life": 1.0, "dense": 0.5, "glow": 0.4}})
		fx.append({"kind": "mote", "on": "_hat", "at": Vector3(0, -0.02, 0), "n": 8, "ring": 0.14, "size": Vector3(0.028, 0.3, 0.2), "up": -0.5, "col": LIGHTS, "power": [0.7, 0.0, 0.2, 0.4, 0.8], "set": {"life": 1.1}})
	return {"hide": HIDE, "fx": fx}
