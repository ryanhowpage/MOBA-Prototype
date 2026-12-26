extends SkinKit
## Frozen Knight (Deep Space).


func _init() -> void:
	glow = "8AF0FF"
	tones = ["7AD8FF", "F0FAFF"]
	moments = ["shell", "fold", "shatter"]
	stuff = ["ice", "shard"]
	# His breath through the slots of the helm, and cold falling off the ice block.
	var cold := ["8FB8E4", "E2F2FF", "FFFFFF00"]
	body_fx = {"fx": [
		{"kind": "gas", "on": "head", "at": Vector3(0, -0.1, 0.24), "dir": Vector3(0, -0.2, 1), "n": 4, "size": Vector3(0.05, 0.4, 0.2), "up": 0.4, "col": cold,
			"power": [0.7, 0.1, 0.0, 0.2, 0.8], "set": {"life": 1.6, "dense": 0.4}},
		{"kind": "mote", "on": "torso", "at": Vector3(0, 0.85, -0.3), "n": 8, "ring": 0.16, "size": Vector3(0.03, 0.8, 0.2), "up": -0.6, "col": ["8FD0FF", "E8F8FF", "FFFFFF"],
			"power": [0.7, 0.0, 0.2, 0.4, 0.9], "set": {"life": 2.0}},
	]}
