extends SkinKit
## Leviathan Works (Flagship): an old dock, the steel whale it was building,
## and the whale swimming free. Weld sparks first, more and more sea after.

const SPARK := ["FF9A1F", "FFD87A", "FFFFFF"]
const DROPS := ["2E96AC", "9CE8F0", "FFFFFF"]


func _init() -> void:
	glow = "7FE0FF"
	forms = 3
	colors = {
		"Q": ["FFC85A", "9CE8F0"],
		"W": ["9CE8F0", "FFC85A"],
		"E": ["7FD8E8", "FFD88A"],
		"R": ["9CE8F0", "FFE0A0"],
		"passive": ["8ADCEA", "FFD88A"],
	}
	moments = ["pulse", "sink", "dissolve"]
	stuff = ["water", "rivet"]
	kill = "drydock_leviathan_works"
	body_fx_forms = [_yard(0.35, 0.0), _yard(0.25, 0.5), _yard(0.15, 0.9)]


## Sparks off the bolt gun, and sea water that runs off the hull.
func _yard(sparks: float, drops: float) -> Dictionary:
	var fx := [
		{"kind": "mote", "on": "hand_r", "at": Vector3(0, -0.14, 0.02), "dir": Vector3(0, -0.6, 0.5), "n": 9, "size": Vector3(0.048, 0.45, 0.35), "up": 0.7, "col": SPARK,
			"power": [sparks, 0.0, 0.4, 0.9, 1.2], "set": {"life": 0.5, "streak": 0.7}},
	]
	if drops > 0.0:
		fx.append({"kind": "mote", "on": "torso", "at": Vector3(0, 0.30, -0.05), "dir": Vector3.DOWN, "n": 10, "ring": 0.40, "size": Vector3(0.036, 0.65, 0.12), "up": 1.8,
			"col": DROPS, "power": [drops, 0.6, 0.2, 0.5, 1.0], "set": {"life": 1.1}})
	return {"fx": fx}
