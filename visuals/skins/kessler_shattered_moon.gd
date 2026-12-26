extends SkinKit
## Shattered Moon (Deep Space).


func _init() -> void:
	glow = "8AB8FF"
	tones = ["D8E0F0", "6A9AFF"]
	moments = ["orbit", "implode", "shatter"]
	stuff = ["rock", "slab"]
	# Dust that keeps coming off the break in the crescent.
	body_fx = {"fx": [
		{"kind": "mote", "on": "_moon[0]", "at": Vector3(0, 0.05, 0), "dir": Vector3.DOWN, "n": 7, "size": Vector3(0.04, 0.6, 0.12), "up": 0.4,
			"col": ["6A9AFF", "C8DCFF", "FFFFFF"], "power": [0.6, 0.4, 0.2, 0.5, 1.0], "set": {"life": 1.8}},
	]}
