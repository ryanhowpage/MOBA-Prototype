extends SkinKit
## Say Cheese (Orbit): flash powder, old photos and glass.


func _init() -> void:
	glow = "FFF0CC"
	tones = ["D9B988", "FFFAEE"]
	colors = {
		"Q": ["EBD2A6", "FFFCF2"],
		"CQ": ["F2DDB4", "FFFFFF"],
	}
	moments = ["stack", "eclipse", "burnout"]
	stuff = ["light", "tile"]
	body_fx = {
		"fx": [
			# The flash lamp still smokes a little.
			{"kind": "gas", "on": "_lamp", "at": Vector3(0, 0.12, 0), "n": 3, "size": Vector3(0.06, 0.42, 0.16), "up": 0.7, "col": ["8A8074", "EFE6D8", "FFFFFF00"], "power": [0.4, 0.2, 0.3, 0.3, 0.9], "set": {"life": 1.6, "dense": 0.35}},
		],
	}
