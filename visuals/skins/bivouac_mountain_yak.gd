extends SkinKit
## Mountain Yak (Deep Space).


func _init() -> void:
	glow = "FFC23A"
	tones = ["FFB84A", "CFE6F8"]
	moments = ["rain", "sink", "freeze"]
	stuff = ["ice", "tile"]
	# The kettle is always on the boil; it blows when they cast.
	body_fx = {"fx": [
		{"kind": "gas", "on": "_kettle", "at": Vector3(0, 0.02, 0.17), "dir": Vector3(0, 0.8, 0.5), "n": 5, "size": Vector3(0.07, 0.6, 0.32), "up": 0.7,
			"col": ["B8A890", "FFF6E6", "FFFFFF00"], "power": [0.55, 0.1, 0.3, 0.4, 0.8], "most": 1.5, "set": {"life": 1.6, "dense": 0.34, "glow": 0.25}},
	]}
