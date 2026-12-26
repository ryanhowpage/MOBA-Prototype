class_name VentFx
extends RefCounted
## Steam, gas or dust that keeps blowing out of a vent for as long as an effect
## lasts: jets out of the deck, hissing seals, swirling air. The clouds
## themselves are PuffFx's; a vent only throws them again as they thin out, so a
## long field costs no more than a short one.


## Keeps a cloud's puffs coming until `until` seconds.
class Blow extends Node:
	var cloud: PuffFx.Cloud
	var until := 1.0
	## Seconds from one throw of a puff to its next.
	var beat := 0.7
	## Each puff as the shader reads it: red is when it starts, green how long it
	## lasts, blue its seed, alpha how thick it is (0 once it is spent).
	var data: Array[Color] = []

	func _process(_delta: float) -> void:
		var spent := true
		for i in data.size():
			var d := data[i]
			if d.a <= 0.0 or cloud.age < d.r + d.g:
				spent = spent and d.a <= 0.0
				continue
			spent = false
			d.r += beat
			if d.r > until:
				d.a = 0.0
			data[i] = d
			cloud.multimesh.set_instance_custom_data(i, d)
		if spent:
			cloud.ends = cloud.age
			set_process(false)


## Opens `vents` under `root`, each [where, which way it blows (its length is how
## far it reaches, m), how wide it gets, delay in seconds], blowing for `secs`.
## `low` and `high` are PuffFx's colors, `puffs` how many each vent keeps in the
## air, and `look` PuffFx's settings.
static func open(root: Node3D, low: Color, high: Color, vents: Array, secs: float, thick := 0.6, puffs := 6, look := {}) -> PuffFx.Cloud:
	var set_up := {"drag": 3.2, "grow": 1.7, "rise": 0.5, "dense": 0.3}
	set_up.merge(look, true)
	# A short hiss throws shorter puffs, just as far, so it is over in time.
	var life := clampf(secs * 0.5, 0.15, 0.6)
	var drag: float = set_up.drag
	var reach := drag * (1.0 - exp(-drag * 0.6)) / (1.0 - exp(-drag * life))
	var beat := life * 1.2
	var all := []
	var last := 0.0
	for v in vents.size():
		var vent: Array = vents[v]
		var way: Vector3 = vent[1]
		var side := way.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		for i in puffs:
			var odd := RiseFx.odd(v * 13 + i)
			var fan := side.rotated(way.normalized(), TAU * odd) * way.length() * 0.12
			all.append([vent[0], (way * (0.8 + 0.35 * odd) + fan) * reach,
				float(vent[2]) * (0.75 + 0.5 * RiseFx.odd(v * 7 + i * 3)), float(vent[3]) + beat * i / puffs])
		last = maxf(last, vent[3])
	var cloud := PuffFx.burst(root, low, high, all, life, thick, set_up)
	var blow := Blow.new()
	blow.cloud = cloud
	cloud.ends = INF  # until the vent stops throwing
	blow.beat = beat
	blow.until = last + secs - life
	for i in all.size():
		var starts: float = all[i][3]
		blow.data.append(Color(starts, life * (0.8 + 0.4 * RiseFx.odd(i * 5 + 3)), RiseFx.odd(i * 3 + 1), thick if starts <= blow.until else 0.0))
		cloud.multimesh.set_instance_custom_data(i, blow.data[i])
	cloud.add_child(blow)
	return cloud
