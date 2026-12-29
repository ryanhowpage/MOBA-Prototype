extends SkinKit
## Top Of The World (Flagship): a climber with a small flag, a face in the snow
## behind them, then the peak itself. Snow blows off the pack, the face breathes
## frost, and the peak wears a ring of cloud.


func _init() -> void:
	forms = 3
	colors = {
		"Q": ["C4D4FF", "FFFFFF"],
		"W": ["B8C8FF", "FFE2B4"],
		"E": ["D8E2FF", "FFFFFF"],
		"R": ["FFD08A", "C4D4FF"],
		"passive": ["CCDAFF", "FFF6E4"],
	}
	moments = ["vortex", "blink", "dissolve"]
	stuff = ["air", "crystal"]
	kill = "mountain_peaks"
	body_fx_forms = [
		{"fx": [_plume(Vector3(0, 0.7, -0.3), 0.45)]},
		{"fx": [_plume(Vector3(0, 0.95, -0.35), 0.8)]},
		{"fx": [_plume(Vector3(0, 1.25, -0.35), 0.9), _cloud()]},
	]


## Snow blowing off the top of whatever they carry.
func _plume(at: Vector3, power: float) -> Dictionary:
	return {"kind": "gas", "on": "torso", "at": at, "dir": Vector3(0.7, 0.35, -0.2), "n": 6, "size": Vector3(0.06, 0.6, 0.24), "up": 0.4, "col": ["A9B6D8", "F6F9FF", "FFFFFF00"],
		"power": [power, 0.4, 0.2, 0.4, 0.5], "set": {"life": 1.8, "dense": 0.35}}


## The ring of cloud round the peak's waist.
func _cloud() -> Dictionary:
	return {"kind": "gas", "on": "_cloud", "at": Vector3(0, -0.02, 0), "n": 9, "ring": 0.42, "size": Vector3(0.14, 0.22, 0.26), "up": 0.1, "col": ["A9B6D8", "FFFDF8", "FFFFFF00"],
		"power": [0.6, 0.1, 0.1, 0.1, 0.2], "set": {"life": 2.8, "dense": 0.35}}
