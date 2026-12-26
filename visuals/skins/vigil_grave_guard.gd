extends SkinKit
## Grave Guard (Deep Space).

const WAX_FIRE := ["C8660E", "FFA838", "FFECB0"]


func _init() -> void:
	glow = "FFC86A"
	tones = ["FFC46A", "A8B0A0"]
	moments = ["halo", "fold", "crater"]
	stuff = ["rock", "lamp"]
	# One small flame on each candle; it shrinks with its candle.
	body_fx = {"fx": [
		{"kind": "flame", "on": "_candles[0]", "scaled": true, "at": Vector3(0, 0.180, 0), "n": 2, "ring": 0.006, "size": Vector3(0.075, 0.15, 1), "up": 0.8, "grow": 0.3,
			"col": WAX_FIRE, "power": [0.8, -0.15, 0.1, 0.3, 0.5], "keys": {"R": 1.2}},
		{"kind": "flame", "on": "_candles[1]", "scaled": true, "at": Vector3(0, 0.125, 0), "n": 2, "ring": 0.006, "size": Vector3(0.075, 0.15, 1), "up": 0.8, "grow": 0.3,
			"col": WAX_FIRE, "power": [0.8, -0.15, 0.1, 0.3, 0.5], "keys": {"R": 1.2}},
		{"kind": "flame", "on": "_candles[2]", "scaled": true, "at": Vector3(0, 0.215, 0), "n": 2, "ring": 0.006, "size": Vector3(0.075, 0.15, 1), "up": 0.8, "grow": 0.3,
			"col": WAX_FIRE, "power": [0.8, -0.15, 0.1, 0.3, 0.5], "keys": {"R": 1.2}},
		{"kind": "flame", "on": "_candles[3]", "scaled": true, "at": Vector3(0, 0.140, 0), "n": 2, "ring": 0.006, "size": Vector3(0.075, 0.15, 1), "up": 0.8, "grow": 0.3,
			"col": WAX_FIRE, "power": [0.8, -0.15, 0.1, 0.3, 0.5], "keys": {"R": 1.2}},
		{"kind": "flame", "on": "_candles[4]", "scaled": true, "at": Vector3(0, 0.230, 0), "n": 2, "ring": 0.006, "size": Vector3(0.075, 0.15, 1), "up": 0.8, "grow": 0.3,
			"col": WAX_FIRE, "power": [0.8, -0.15, 0.1, 0.3, 0.5], "keys": {"R": 1.2}},
		{"kind": "flame", "on": "_candles[5]", "scaled": true, "at": Vector3(0, 0.155, 0), "n": 2, "ring": 0.006, "size": Vector3(0.075, 0.15, 1), "up": 0.8, "grow": 0.3,
			"col": WAX_FIRE, "power": [0.8, -0.15, 0.1, 0.3, 0.5], "keys": {"R": 1.2}},
	]}
