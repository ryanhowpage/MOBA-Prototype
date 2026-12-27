extends SkinKit
## Nightmare (Flagship): she comes in a night robe, the robe opens its eyes,
## and then there is a horse made of black mist.

## Nearly black, with a little violet where the light falls.
const MIST := ["08050F", "221A40", "6A58B050"]
const SPECK := ["4A3796", "A995FF", "F4EEFF"]


func _init() -> void:
	glow = "C9B4FF"
	forms = 3
	tones = ["9C86F0", "E4DAFF"]
	colors = {
		"passive": ["A995FF", "FFFFFF"],
		"Q": ["9C86F0", "FFFFFF"],
		"W": ["B8A8FF", "FFFFFF"],
		"E": ["5A44B0", "B9A6FF"],
		"R": ["4A3796", "E4DAFF"],
	}
	moments = ["shell", "sink", "dissolve"]
	stuff = ["void", "shard"]
	kill = "nightmare"
	body_fx_forms = [
		{"fx": [_mist("_cloak", Vector3(0, -0.8, -0.05), 4, 0.5)]},
		{"fx": [_mist("_cloak", Vector3(0, -0.75, -0.05), 7, 0.8), _mist("hips", Vector3(0, -0.5, 0), 4, 0.6)]},
		{"fx": [
			_mist("_cloak", Vector3(0, -0.7, -0.08), 8, 1.0), _mist("hips", Vector3(0, -0.45, 0), 6, 0.8),
			_mist("_mane", Vector3(0, 0.05, -0.12), 6, 0.9, 0.2), _mist("_tail", Vector3(0, -0.4, -0.06), 4, 0.8, 0.18),
			{"kind": "mote", "on": "torso", "at": Vector3(0, 0.2, -0.1), "n": 8, "ring": 0.3, "size": Vector3(0.03, 0.5, 0.3), "up": 0.4, "col": SPECK, "power": [0.6, 0.1, 0.3, 0.5, 0.7], "set": {"life": 1.5}},
		]},
	]


## Mist that rolls off `part`, `n` puffs at a time.
func _mist(part: String, at: Vector3, n: int, power: float, wide := 0.3) -> Dictionary:
	return {"kind": "gas", "on": part, "at": at, "dir": Vector3(0, -0.2, -1), "n": n, "ring": wide * 0.7, "size": Vector3(wide * 0.6, 0.45, wide * 1.5), "up": 0.15, "trail": 0.5,
		"col": MIST, "power": [power, 0.2, 0.1, 0.3, 0.4], "keys": {"E": 0.8, "R": 0.8}, "set": {"life": 1.5, "dense": 0.5, "glow": 0.2}}
