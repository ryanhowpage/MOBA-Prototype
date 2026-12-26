extends "res://visuals/fx_kits/roche.gd"
## Tides Of Time's effects (Roche), which grow with them: wet moonstone and
## ripples, then waves that stand up, then an ocean under a broken moon ring.
## Every reach, warning and line is Roche's own. Presentation only.

const Water := preload("res://visuals/fx_kits/skins/deep_water.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
const OCEAN := ["12487E", "4CB0E4", "FFFFFF"]
const DEEP_SEA := [Color("12487E"), Color("4CB0E4"), Color("FFFFFF")]
const MOON := ["6C7EB0", "D8E4FF", "FFFFFF"]


## Moonstones stand up where the deck would break.
func _stones(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0) -> void:
	Water.Finds.stand(root, Water.moonstone(), RiseFx.ring(count, r, Vector3(0.55, 0.9, 0.55) * size, 0.45, delay, 0.6), life, {"sway": 0.02})


## The broken ring of the moon turning round somebody at `y`, a gap in it.
func _broken_ring(root: Node3D, r: float, y: float, life: float, laps := 0.25, tilt := 0.2) -> void:
	# All places but the last: that is where it broke.
	var n := clampi(roundi(r * 5.0), 7, 15)
	var piece := TAU * r / (n + 1.0) * 0.82
	PropFx.play(root, Water.ring_piece(), n, life, r * 1.6 + y, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t - 0.03 * i, life - 0.03 * i, 0.18, 0.25)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * i / (n + 1.0) + TAU * laps * t
		var lean := Basis(Vector3.RIGHT, tilt)
		var at := lean * Vector3(sin(a) * r, 0, cos(a) * r) + Vector3(0, y - 0.2 * r, 0)
		return Transform3D(lean * Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * piece * k), at))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	SkinKit.painting = null
	var f := Water.form(rec)
	Sea.pool(root, DEEP_SEA, (1.0 + 0.2 * f) * sc, 0.8, {"thick": 0.5, "spread": 0.3})
	match rec.key:
		"roche:Q":
			_stones(root, 4 + f, 0.8 * sc, 0.55 * sc, 0.55)
			if f > 0:
				Water.breakers(root, DEEP_SEA, 3 + f, 0.6 * sc, 0.9 * sc, (0.6 + 0.15 * f) * sc, 0.6)
		"roche:W", "roche:E":
			if f > 0:
				Water.breakers(root, DEEP_SEA, 4 + f, 0.95 * sc, 0.8 * sc, (0.55 + 0.15 * f) * sc, 0.65, 0.0, rec.key == "roche:E")
			if f > 1:
				_broken_ring(root, 0.95 * sc, 1.5 * sc, 0.9, 0.6)
		"roche:R":
			Water.breakers(root, DEEP_SEA, 5 + 2 * f, 1.0 * sc, 1.0 * sc, (0.8 + 0.25 * f) * sc, 0.8)
			_broken_ring(root, (1.0 + 0.15 * f) * sc, 2.1 * sc, 1.1, 0.5)
		_:
			Sea.splash(root, DEEP_SEA, Vector3(0, 0.3, 0), (0.45 + 0.15 * f) * sc, 7 + 3 * f)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	var whole := super(root, rec, sc, u, src)
	if whole:
		var f := Water.form(rec)
		Water.own(func() -> void:
			Sea.pool(root, DEEP_SEA, 1.3 * sc, 1.0, {"thick": 0.5})
			if f > 0:
				Water.breakers(root, DEEP_SEA, 4 + f, 1.35 * sc, 0.75 * sc, 0.6 * sc, 0.6, 0.0, true)
			if f > 1 and rec.key == "roche:W":
				_broken_ring(root, 0.8 * sc, 2.15 * sc, 1.4, 0.4, 0.3))
	return whole


func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var whole := super(ev, u, target, root, rec)
	var sc := AbilityFx._scale(target)
	var f := Water.form(rec)
	Water.own(func() -> void:
		if rec.key == "passive:roche/shatter":
			Water.Deep.toss(root, Water.moonstone(), 7 + 2 * f, Vector3(0, 1.0 * sc, 0), 3.2, 3.6, 0.3, 0.8)
		Sea.splash(root, DEEP_SEA, Vector3(0, 0.6 * sc, 0), (0.6 + 0.15 * f) * sc, 10 + 3 * f))
	return whole


## The shard is a chip of wet moon with a wave rolling under it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	super(node, rec, w)
	var f := Water.form(rec)
	Water.own(func() -> void:
		PropFx.play(node, Water.moonstone(), 3, 60.0, w * 4.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * i / 3.0 + 7.0 * t
			return Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.7, 1.1, 0.7) * w), Vector3(cos(a) * w * 0.55, 0.1 + sin(a) * w * 0.4, -w * 0.5 * i)))
		if f > 0:
			var crest := Sea.curl(node, DEEP_SEA, w * (1.7 + 0.3 * f), w * (0.9 + 0.3 * f))
			crest.position = Vector3(0, -0.55, w * 0.2)
		AbilityFx.particles(node, {"tex": "dot", "col": Color("DDF4FF", 0.9), "size": 0.13, "amount": 14 + 8 * f, "life": 0.5, "dir": Vector3(0, 0.5, -1), "spread": 35.0, "speed": 2.4, "gravity": Vector3(0, -7, 0), "world": true}))


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	if rec.key != "roche:Q":
		return
	var f := Water.form(rec)
	Water.own(func() -> void:
		Sea.splash(root, DEEP_SEA, Vector3.ZERO, (0.9 + 0.2 * f) * sc, 14 + 4 * f)
		Water.Deep.toss(root, Water.moonstone(), 4 + 2 * f, Vector3.ZERO, 2.6, 3.4, 0.28, 0.8))


## Roche Limit: the sea comes in under the broken ring and keeps breaking on it.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	super(field, zone, rec)
	var f := Water.form(rec)
	var r: float = field.ability.radius
	var secs := maxf(field.ability.delay + field.ability.duration, 0.5)
	Water.own(func() -> void:
		Sea.pool(zone, DEEP_SEA, r * 0.9, secs, {"thick": 0.28, "spread": 0.3})
		# One set of swells after another, always running in.
		for i in mini(int(secs / 1.1), 6):
			Water.breakers(zone, DEEP_SEA, 6 + 2 * f, r * 0.8, r * 0.36, 0.55 + 0.2 * f, 1.0, 0.35 + 1.1 * i, true, 0.4 * i)
		_broken_ring(zone, r * 0.62, 0.12 * r, secs, 0.06, 0.0)
		_stones(zone, 5 + 2 * f, r * 0.9, 0.8, secs))


## Basic attack: a wet pebble of moon with a curl of tide behind it.
func bolt(node: Node3D, rec: Dictionary, u) -> void:
	super(node, rec, u)
	if Water.form(rec) == 0:
		return
	var f := Water.form(rec)
	Water.own(func() -> void:
		var crest := Sea.curl(node, DEEP_SEA, 0.35 + 0.12 * f, 0.28 + 0.08 * f)
		crest.position = Vector3(0, -0.16, -0.1))


func landed(root: Node3D, rec: Dictionary, u) -> void:
	super(root, rec, u)
	var f := Water.form(rec)
	Water.own(func() -> void: Sea.splash(root, DEEP_SEA, Vector3.ZERO, 0.45 + 0.12 * f, 7 + 3 * f))


## The wave has carried them off (their own recall): what it leaves falls back,
## the wet floor dries and one ripple comes in.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Sea.splash(root, DEEP_SEA, Vector3(0, 0.9, 0) * sc, (0.7 + 0.15 * Water.form(rec)) * sc, 14)
	Sea.pool(root, DEEP_SEA, 1.6 * sc, 1.6, {"thick": 0.5, "spread": 0.1})
	Water.hoops(root, OCEAN, [[1.6 * sc, 0.08, 0.0, 0.22], [1.2 * sc, 0.08, 0.2, 0.16]], 0.9, Vector2(0.15, 1.1))
	return true


## The gown falls as water at 0.5 s and leaves a ring of stones (their own
## death). It soaks the floor from 0.3 s, and once the last stone has stopped
## rocking its light goes out.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := Water.form(rec)
	MomentKit.later(root, 0.29, func() -> void:
		Sea.pool(root, DEEP_SEA, 1.9 * sc, 2.4, {"thick": 0.5, "spread": 0.9}))
	Sea.splash(root, DEEP_SEA, Vector3(0, 0.25, 0) * sc, (0.7 + 0.12 * f) * sc, 12 + 4 * f, 0.5)
	MomentKit.later(root, 1.56, func() -> void:
		Water.hoops(root, MOON, [[0.75 * sc, 0.1, 0.0, 0.2]], 1.0, Vector2(1.0, 0.5))
		Sea.bubbles(root, DEEP_SEA[2], 8 + 4 * f, 0.7 * sc, 1.2 * sc, 1.1, 0.13))
	return true
