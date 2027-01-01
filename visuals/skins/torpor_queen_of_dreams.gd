extends SkinKit
## Queen Of Dreams (Flagship): a sleeper with a candle, then a night sky of paper
## moons and stars, then the queen with a dream in every window of her wings.


func _init() -> void:
	glow = "E0C8FF"
	forms = 3
	colors = {
		"passive": ["DCC8FF", "FFF4DC"],
		"Q": ["DCC8FF", "FFF6E8"],
		"W": ["C9AEFA", "FFF4DC"],
		"E": ["D6C0FF", "FFF6E8"],
		"R": ["CDB2FF", "FFEFC8"],
	}
	moments = ["halo", "launch", "dissolve"]
	stuff = ["light", "star"]
	kill = "queen_of_dreams"
	# The bedside candle; the later forms give off nothing by themselves.
	body_fx_forms = [
		{"fx": [
			{"kind": "flame", "on": "_key", "at": Vector3(0, 0.018, 0), "n": 3, "ring": 0.006, "size": Vector3(0.055, 0.13, 1), "up": 0.9, "trail": 0.05, "grow": 0.4,
				"col": ["F08A2A", "FFC84E", "FFF6D8"], "power": [0.8, 0.1, 0.3, 0.4, 0.6]},
		]},
		{},
		{},
	]
