extends FxKit
## Storm Caller's effects: forked light and rain on the deck. First it runs down
## a kite string to the key, then it jumps between the clouds of the coat, and
## last a cloud giant holds it between their two hands.

const Weather := preload("res://visuals/fx_kits/skins/weather.gd")
const BOLT := ["6E4BD0", "C3A8FF", "FFFFFF"]
const RAIN := ["9C92DC", "FFFFFF"]
const STRING := ["8A6CE0", "F0E6FF", "FFFFFF"]
const BRASS := ["8A5A1E", "FFD98A", "FFFFFF"]
## Their clouds by form: shade, lit side, light inside.
const CLOUDS := [["6C6A9A", "E6E2FA", "D2BEFF"], ["2A2D48", "9AA0C0", "D2BEFF"], ["3B3180", "DCD4FA", "E6DAFF"]]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/skins/ion_storm_caller.gdshader")
	grounds = ["key_strike", "rain_floor", "forked_fan", "storm_front", "charged_ring"]
	shapes = ["key_bolt", "thunder_wall"]
	fronts = ["thunder_wall"]


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


## Forked lightning: each bolt [from, to, width, delay] splits partway along.
func _fork(root: Node3D, bolts: Array, life: float, dark := 0.2, rate := 15.0) -> void:
	var all := []
	for i in bolts.size():
		var b: Array = bolts[i]
		var from: Vector3 = b[0]
		var to: Vector3 = b[1]
		var wide: float = b[2] * 1.3
		var wait: float = b[3] if b.size() > 3 else 0.0
		all.append([from, to, wide, wait])
		var way := to - from
		var side := way.cross(Vector3.UP)
		side = (side if side.length() > 0.01 else Vector3.RIGHT).normalized() * way.length() * (0.24 if i % 2 else -0.24)
		all.append([from + way * 0.45, to - way * 0.12 + side, wide * 0.6, wait + 0.02])
	ArcFx.strike(root, BOLT, all, life, dark, {"strikes": rate, "power": 1.4})


## Bolts from `from` to a ring `r` wide on the deck, up to `high` off it.
func _leap(count: int, from: Vector3, r: float, high: float, width: float, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var odd := RiseFx.odd(i * 3 + count)
		var a := TAU * (i + 0.7 * odd) / count
		out.append([from, Vector3(cos(a) * r, high * (0.4 + 0.9 * RiseFx.odd(i * 7)) * (1.0 - 0.7 * maxf(sin(a), 0.0)), sin(a) * r), width * (0.7 + 0.6 * odd), delay + 0.05 * odd])
	return out


## Two open cloud hands `wide` apart at `at`, with the light jumping between.
func _hands(root: Node3D, at: Vector3, wide: float, size: float, life: float, wait := 0.0) -> void:
	for s in [-1.0, 1.0]:
		var h := Weather.cloud(root, at + Vector3(s * wide, 0, 0), size, life, CLOUDS[2], {"shape": Weather.HAND, "flip": -s, "storm": 1.2, "relief": 1.6, "solid": 0.9, "come": 0.1, "wait": wait, "seed": 3.0 + s})
		h.create_tween().tween_property(h, "position:x", at.x + s * wide * 0.72, life * 0.6).set_delay(wait)
	_fork(root, [[at + Vector3(-wide * 0.62, 0.05, 0.05), at + Vector3(wide * 0.62, 0.0, 0.05), size * 0.7, wait + 0.05], [at + Vector3(-wide * 0.6, -0.1, 0.05), at + Vector3(wide * 0.6, 0.12, 0.05), size * 0.5, wait + 0.08]], life * 0.7, 0.15)


## The kite, high over them, and the light running down its string to the key.
func _string(root: Node3D, sc: float, life: float) -> void:
	var up := Vector3(0.55, 3.5, -0.75) * sc
	var hand := Vector3(0, 1.2, 0.1) * sc
	StrandFx.up(root, StrandFx.line(), STRING, [PilotFx.span(up, hand, 0.0, 0.07)], life, {"beads": 5.0, "bead_speed": 4.0, "taper": 0.0, "wriggle": 0.03})
	ArcFx.strike(root, BOLT, [[up, hand, 0.45 * sc, 0.0]], life * 0.8, 0.3, {"power": 1.3})
	StrandFx.up(root, StrandFx.sign_of("storm_kite", [Vector2(0, 0.62), Vector2(0.38, 0.12), Vector2(0, -0.62), Vector2(-0.38, 0.12)]), STRING, [[StrandFx.facing(up + Vector3(0, 0.3, 0) * sc, 0.75 * sc), 0.0, 0.10]], life, {"taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	var hand := Vector3(0, 1.15 * sc, 0)
	Weather.rain(root, 0.25 * sc, 1.05 * sc, 18 + 10 * f, 0.7, RAIN, {"tall": 2.2 * sc})
	match rec.ground:
		"key_strike":
			_fork(root, _leap(4, hand, 0.9 * sc, 0.9 * sc, 0.6 * sc), 0.32)
		"rain_floor":
			# It goes to ground through the boots, then up in the field.
			_fork(root, _leap(5, hand, 1.2 * sc, 0.08, 0.6 * sc), 0.36)
		"forked_fan":
			_fork(root, _leap(4, hand, 0.8 * sc, 1.8 * sc, 0.5 * sc), 0.3)
		"storm_front":
			_fork(root, _leap(6, hand, 1.6 * sc, 0.1, 0.7 * sc, 0.05) + [[Vector3(0.3, 6.0, -1.2) * sc, hand, 1.0 * sc, 0.0]], 0.55)
			Weather.herd(root, 6 + f, 0.9 * sc, 0.9 * sc, 1.0 * sc, 0.9, CLOUDS[f], {"out": 1.8, "storm": 1.6, "come": 0.08})
		_:
			_fork(root, _leap(3, hand, 0.7 * sc, 1.2 * sc, 0.4 * sc), 0.3)
			return
	if f == 0:
		_string(root, sc, 0.55)
	elif f == 1:
		Weather.herd(root, 5, 0.75 * sc, 0.8 * sc, 0.7 * sc, 0.6, CLOUDS[1], {"storm": 2.0, "come": 0.06, "go": 0.3})
	else:
		_hands(root, Vector3(0, 1.75, -0.15) * sc, 1.05 * sc, 0.95 * sc, 0.6)


## Static Field: a small storm hangs over the spot. Rain falls through it and
## forked light keeps coming down round its edge.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var r: float = field.ability.radius * 0.86
	var from: float = field.ability.delay
	var on := maxf(field.ability.duration, 0.3)
	if zone.get("mat") != null:
		zone.mat.set_shader_parameter("form", f + 1)
	Weather.rain(zone, 0.0, r, 90 + 30 * f, on + from * 0.5, RAIN, {"delay": from * 0.5, "tall": 2.7, "rate": 2.8})
	var bolts := []
	for i in 9 + 2 * f:
		var a := i * 2.39996
		var way := Vector3(cos(a), 0, sin(a))
		bolts.append([way * r * 0.55 + Vector3(0, 2.6 - 1.3 * maxf(sin(a), 0.0), 0), way * r * (0.75 + 0.2 * RiseFx.odd(i)), 0.7, from])
	ArcFx.strike(zone, BOLT, bolts, on * 1.1, 0.66, {"strikes": 12.0, "power": 1.4})
	var crawl := []
	for i in 6:
		var a := i * 2.39996 + 1.0
		crawl.append([Vector3(cos(a), 0.08, sin(a)) * r * 0.2, Vector3(cos(a * 1.7) * r * 0.95, 0.1, sin(a * 1.7) * r * 0.95), 0.6, from])
	ArcFx.strike(zone, BOLT, crawl, on * 1.1, 0.5, {"strikes": 11.0, "power": 1.3})
	# See-through clouds at the back of it, so whoever stands inside shows.
	for i in 3 + f:
		var x := (i - (2.0 + f) * 0.5) * r * 0.55
		Weather.cloud(zone, Vector3(x, 3.0 + 0.25 * (i % 2), -r * 0.6), r * 0.8, on, CLOUDS[f], {"wait": from * 0.6, "storm": 1.8, "solid": 0.5, "seed": float(i), "flip": 1.0 if i % 2 else -1.0, "go": 0.5})
	if f == 2:
		_hands(zone, Vector3(0, 2.1, -r * 0.35), r * 0.85, r * 0.6, on, from * 0.6)


## Static Fan: thunder, here: every fork of it at once, to the end of the cone.
func cone(strike, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	var far: float = strike.length
	var half := deg_to_rad(float(strike.angle) * 0.5)
	var hand := Vector3(0, 1.15, 0.45)
	var bolts := []
	for i in 7 + f:
		var a := lerpf(-half, half, i / float(6 + f)) * 0.9
		var reach := far * (0.95 if i % 2 == 0 else 0.72)
		bolts.append([hand, Vector3(sin(a) * reach, 0.15 + 0.7 * RiseFx.odd(i * 3), cos(a) * reach), 0.8, 0.012 * absi(i - 3)])
	_fork(root, bolts, 0.42, 0.0)
	var rest := []
	for i in 7:
		var a := lerpf(-half, half, (i + 0.5) / 7.0) * 0.95
		var at := Vector3(sin(a), 0, cos(a)) * far * (0.45 + 0.45 * RiseFx.odd(i * 7))
		rest.append([at + Vector3(0, 2.4, 0), at, 0.55, 0.12 + 0.04 * i])
	_fork(root, rest, 0.35, 0.3)
	# The deck is wet where it struck.
	for i in 4 + f:
		var a := lerpf(-half, half, (i + 0.5) / (4.0 + f)) * 0.75
		var spot := Node3D.new()
		spot.position = Vector3(sin(a), 0, cos(a)) * far * (0.5 + 0.25 * (i % 2))
		root.add_child(spot)
		Weather.rain(spot, 0.0, far * 0.17, 16, 0.75, RAIN, {"tall": 2.0, "rate": 3.2})
	if f == 0:
		StrandFx.up(root, StrandFx.arc(half * 1.8), STRING, [[Transform3D(Basis.from_scale(Vector3(far, 1, far) * 0.95), Vector3(0, 0.3, 0)), 0.04, 0.2]], 0.45, {"swell": Vector2(0.1, 1.0), "wriggle": 0.12})
	elif f == 1:
		for i in 5:
			var a := half * 0.75 * (i / 2.0 - 1.0)
			Weather.cloud(root, Vector3(sin(a) * far * 0.35, 0.6, cos(a) * far * 0.35), 0.95, 0.65, CLOUDS[1], {"seed": float(i), "storm": 2.0, "come": 0.05, "drift": Vector3(sin(a), 0, cos(a)) * 2.5})
	else:
		_hands(root, Vector3(0, 1.35, 0.8), 1.15, 1.1, 0.55)
	AbilityFx.flash(root, hand, Color(BOLT[1]), 1.3, 0.16)
	return true


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := _f(rec)
	if rec.shape == "thunder_wall":
		_front(node, w, f)
		return
	# The charge itself, wearing more of the storm in each form.
	node.add_child(AbilityFx.sprite(Color(1.3, 1.2, 1.7), w * 0.36, "dot", Vector3.ZERO))
	var arcs := []
	for i in 8:
		var a := Vector3(RiseFx.odd(i) - 0.5, RiseFx.odd(i * 3 + 1) - 0.5, RiseFx.odd(i * 5 + 2) - 0.5).normalized()
		arcs.append([a * w * 0.5, (a.cross(Vector3.UP) + a * 0.3).normalized() * w * 0.55, w * 0.4])
	ArcFx.strike(node, BOLT, arcs, 60.0, 0.25, {"strikes": 24.0, "power": 1.4})
	_fork(node, [[Vector3(0, 0, -w * 0.1), Vector3(w * 0.3, 0.1, -w * 1.9), w * 0.45], [Vector3(0, 0, 0), Vector3(-w * 0.6, -1.0, -w * 0.3), w * 0.4], [Vector3(0, 0, 0), Vector3(w * 0.6, -1.0, w * 0.1), w * 0.4]], 60.0, 0.4, 20.0)
	match f:
		0:
			# It runs along a length of kite string, with the key's brass ring round it.
			StrandFx.up(node, StrandFx.line(), STRING, [PilotFx.span(Vector3(0, 0, 0.2), Vector3(0.1, 0.2, -w * 2.6), 0.0, 0.07)], 60.0, {"wriggle": 0.10, "beads": 3.0, "bead_speed": 3.0})
			var spin := HandShots.spinner(node, 6.0)
			StrandFx.up(spin, StrandFx.hoop(), BRASS, [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * w * 0.46), Vector3.ZERO), 0.0, 0.09]], 60.0, {"taper": 0.0})
		1:
			for i in 3:
				Weather.cloud(node, Vector3((i - 1) * w * 0.34, 0.08 * (i % 2), -w * 0.35 - 0.15 * (i % 2)), w * 0.85, 60.0, CLOUDS[1], {"seed": float(i), "storm": 2.0, "come": 0.06, "solid": 0.9})
		2:
			# The giant's hands close round it.
			for s in [-1.0, 1.0]:
				Weather.cloud(node, Vector3(s * w * 0.55, 0.05, -0.05), w * 0.95, 60.0, CLOUDS[2], {"shape": Weather.HAND, "flip": -s, "storm": 1.6, "relief": 1.6, "come": 0.06})
	PathFx.behind(node, 1.1, func(root: Node3D, _way: Vector3, _n: int) -> void:
		Weather.rain(root, 0.0, w * 0.5, 9, 0.6, RAIN, {"tall": 1.3, "rate": 3.0}), 0.9)


## Ion Storm: a wall of cloud `w` wide rolls over the deck with its rain under
## it. In the last form the giant looks out of the middle of it.
func _front(node: Node3D, w: float, f: int) -> void:
	var n := clampi(int(w * 1.3), 6, 11)
	var strikes := []
	for i in n:
		var t := (i + 0.5) / n * 2.0 - 1.0
		var z := (1.0 - t * t) * w * 0.08
		var x := t * w * 0.47
		Weather.cloud(node, Vector3(x, 0.35 + 0.25 * RiseFx.odd(i * 3), z - 0.4), 1.55 + 0.4 * RiseFx.odd(i * 7), 90.0, CLOUDS[f], {"seed": float(i), "storm": 2.0, "come": 0.2, "flip": 1.0 if i % 2 else -1.0, "solid": 0.74, "relief": 1.4})
		strikes.append([Vector3(x + 0.2, 0.9, z), Vector3(x - 0.3 * RiseFx.odd(i * 5), -0.6, z + 0.25), 0.8])
	_fork(node, strikes, 90.0, 0.5)
	for i in 3:
		var under := Node3D.new()
		under.position = Vector3((i - 1) * w * 0.31, -0.6, -0.15)
		node.add_child(under)
		Weather.rain(under, 0.0, w * 0.17, 44, 90.0, RAIN, {"tall": 1.5, "rate": 3.4})
	if f == 0:
		StrandFx.up(node, StrandFx.line(), STRING, [PilotFx.span(Vector3(-w * 0.46, 1.5, 0), Vector3(w * 0.46, 1.5, 0), 0.0, 0.08)], 90.0, {"wriggle": 0.06, "beads": 7.0, "bead_speed": 2.0, "taper": 0.0})
	elif f == 2:
		Weather.cloud(node, Vector3(0, 1.35, -0.45), minf(w * 0.5, 2.9), 90.0, CLOUDS[2], {"shape": Weather.FACE, "eyes": 1.0, "storm": 1.2, "relief": 1.7, "solid": 0.72, "come": 0.3})
		for s in [-1.0, 1.0]:
			Weather.cloud(node, Vector3(s * w * 0.33, 0.8, 0.2), 1.3, 90.0, CLOUDS[2], {"shape": Weather.HAND, "flip": -s, "storm": 1.4, "relief": 1.6, "come": 0.3})
		_fork(node, [[Vector3(-w * 0.27, 1.2, 0.3), Vector3(w * 0.27, 1.2, 0.3), 1.0]], 90.0, 0.4)


## Static Charge: it finds the key. The bolt jumps from Ion and holds them in a
## cage of light, under a cloud of their own.
func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var f := _f(rec)
	var sc: float = AbilityFx._scale(target)
	ArcFx.strike(root, BOLT, ArcFx.cage(6 + f, 0.85 * sc, 1.9 * sc, 0.5 * sc), 0.6, 0.05, {"power": 1.4})
	if f == 2:
		_hands(root, Vector3(0, 1.3, 0.05) * sc, 0.95 * sc, 0.9 * sc, 0.75)
	else:
		Weather.cloud(root, Vector3(0, 2.6 * sc, -0.1), 1.05 * sc, 0.85, CLOUDS[f], {"storm": 2.0, "come": 0.08, "seed": 1.0})
	_fork(root, [[Vector3(0, 2.5 * sc, 0), Vector3(0.1, 0.1, 0.1), 0.6 * sc, 0.05]], 0.4, 0.1)
	Weather.rain(root, 0.0, 0.7 * sc, 22, 0.8, RAIN, {"tall": 2.2 * sc})
	if AbilityFx.viewer_sees(u):
		var from: Vector3 = u.global_position - target.global_position
		ArcFx.strike(root, BOLT, [[from + Vector3(0, 1.2, 0), Vector3(0, 1.1 * sc, 0), 0.9, 0.0]], 0.28, 0.0, {"power": 1.4})
	return true


## A full load is a strike from above that stays on them; a spark jumps as one
## fork, with a scrap of cloud where it lands.
func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var sc: float = AbilityFx._scale(target) if target != null else 1.0
	match what:
		"stun":
			struck(ev, u, target, root, rec)
		"full":
			_fork(root, [[Vector3(0.2, 3.4, -0.3) * sc, Vector3(0, 0.1, 0), 0.7 * sc, 0.0]] + _leap(4, Vector3(0, 1.6 * sc, 0), 0.8 * sc, 0.2, 0.4 * sc, 0.06), 0.5, 0.1)
			Weather.rain(root, 0.0, 0.6 * sc, 12, 0.5, RAIN, {"tall": 2.0 * sc})
		"spark", "run":
			var big := 1.0 if what == "spark" else 0.65
			var to := Vector3(0, 1.1 * sc, 0)
			_fork(root, [[Vector3(ev.get("px", 0.0), 1.2, ev.get("pz", 0.0)), to, 0.75 * big, 0.0]] + _leap(4, to, 0.7 * big, 0.4, 0.4 * big, 0.06), 0.4, 0.05)
			if what == "spark":
				Weather.cloud(root, Vector3(0, 1.5 * sc, -0.15), 0.6 * sc, 0.5, CLOUDS[f], {"storm": 2.0, "come": 0.05, "go": 0.3})


func moment_life(_what: String) -> float:
	return 1.4


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "rain_floor":
		return
	_fork(root, _leap(5, Vector3.ZERO, 1.2 * sc, 0.5 * sc, 0.55 * sc) + [[Vector3(0.2, 2.6, -0.2) * sc, Vector3.ZERO, 0.8 * sc, 0.0]], 0.32)


# ----------------------------------------------------------- basic attack

## A fork of lightning out of their hands, with a scrap of cloud behind it.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := _f(rec)
	_fork(node, [[Vector3(0, 0, 0.25), Vector3(0, 0, -1.2), 0.32], [Vector3(0, 0, 0.1), Vector3(0.22, 0.1, -0.7), 0.2]], HandShots.FLIGHT, 0.15, 24.0)
	node.add_child(AbilityFx.sprite(Color(1.4, 1.3, 1.8), 0.2, "dot", Vector3(0, 0, 0.25)))
	if f == 0:
		StrandFx.up(node, StrandFx.line(), STRING, [PilotFx.span(Vector3(0, 0, 0.2), Vector3(0, 0.05, -1.3), 0.0, 0.05)], HandShots.FLIGHT, {"wriggle": 0.08})
	else:
		Weather.cloud(node, Vector3(0, 0, -0.1), 0.45 + 0.08 * f, HandShots.FLIGHT, CLOUDS[f], {"storm": 2.0, "come": 0.05, "seed": float(f)})


func loose(at: Node3D, _rec: Dictionary, _u) -> void:
	var forks := []
	for i in 5:
		var a := TAU * i / 5.0
		forks.append([Vector3.ZERO, Vector3(cos(a) * 0.32, sin(a) * 0.32, 0.18), 0.18, 0.0])
	ArcFx.strike(at, BOLT, forks, 0.2, 0.1, {"power": 1.4})


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	_fork(root, _leap(4, Vector3.ZERO, 0.55, 0.35, 0.26) + [[Vector3(0, 1.2, 0), Vector3(0.05, -1.0, 0.1), 0.36, 0.0]], 0.28)
	if _f(rec) > 0:
		Weather.cloud(root, Vector3(0, 0.55, -0.1), 0.6, 0.4, CLOUDS[_f(rec)], {"storm": 2.0, "come": 0.04, "go": 0.25})


# ---------------------------------------------------------- leaving, dying

## The kite has pulled them up into the cloud (the model's own recall). The
## string glows once more, one bolt comes down it, and a little rain follows.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	Weather.herd(root, 5, 0.6 * sc, 3.0 * sc, 1.1 * sc, 1.2, CLOUDS[f], {"storm": 2.0, "come": 0.05, "go": 0.7, "out": 0.4})
	StrandFx.up(root, StrandFx.line(), STRING, [PilotFx.span(Vector3(0, 2.3, 0) * sc, Vector3(0.1, 4.6, -0.2) * sc, 0.0, 0.07)], 0.7, {"wriggle": 0.06, "beads": 5.0, "bead_speed": 4.0})
	_fork(root, [[Vector3(0.2, 3.3, -0.3) * sc, Vector3(0, 0.05, 0), 0.8 * sc, 0.12]] + _leap(4, Vector3(0, 0.1, 0), 0.8 * sc, 0.1, 0.35, 0.14), 0.35, 0.05)
	Weather.rain(root, 0.0, 0.9 * sc, 40, 1.4, RAIN, {"tall": 2.8 * sc, "delay": 0.2})
	return true


## The charge leaves them stiff until 0.40 s, and the cloud rains itself out
## over them and the key (the model drops that).
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	var last := 2.7
	for i in 3:
		Weather.cloud(root, Vector3((i - 1) * 0.55, 2.35 + 0.1 * (i % 2), -0.35) * sc, 1.1 * sc, last, CLOUDS[f], {"seed": float(i), "solid": 0.7, "storm": 0.8, "come": 0.4, "go": 0.9, "flip": 1.0 if i % 2 else -1.0})
	Weather.rain(root, 0.0, 0.95 * sc, 70, last - 0.75, RAIN, {"tall": 2.3 * sc, "delay": 0.4, "rate": 2.6})
	_fork(root, _leap(3, Vector3(0, 0.3, 0), 0.7 * sc, 0.1, 0.12), 0.3, 0.1)
	return true
