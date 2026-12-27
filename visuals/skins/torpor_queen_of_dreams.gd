extends SkinKit
## Queen Of Dreams (Flagship).


func _init() -> void:
	glow = "E0C8FF"
	forms = 3
	# The bedside candle; the later forms give off nothing by themselves.
	body_fx_forms = [
		{"fx": [
			{"kind": "flame", "on": "_key", "at": Vector3(0, 0.018, 0), "n": 3, "ring": 0.006, "size": Vector3(0.055, 0.13, 1), "up": 0.9, "trail": 0.05, "grow": 0.4,
				"col": ["F08A2A", "FFC84E", "FFF6D8"], "power": [0.8, 0.1, 0.3, 0.4, 0.6]},
		]},
		{},
		{},
	]
