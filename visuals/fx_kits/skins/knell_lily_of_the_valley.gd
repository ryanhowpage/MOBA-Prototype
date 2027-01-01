extends "res://visuals/fx_kits/knell.gd"
## Lily Of The Valley: white bells of light that open and ring, dew, and long
## leaves that fold round an ally. Candle is a blossom full of light. Every
## width, range and time is Knell's own.

const Bells := preload("res://visuals/fx_kits/skins/bells.gd")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/knell_lily_of_the_valley.gdshader")
	gold = ["8E9468", "F6F5DE", "FFFFFF"]
	warm = ["A2965A", "FFF3CC", "FFFFFA"]
	flame = ["B49A4C", "FFEDB4", "FFFFF4"]
	faint = ["6E7066", "C6CABC", "EEF0E6"]


## Bell flowers in a ring `r` wide, `y` up, that ring one after another.
func _chime(root: Node3D, count: int, r: float, y: float, size: float, life: float, gap := 0.06, delay := 0.0) -> void:
	var spots := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		spots.append([Vector3(sin(a) * r, y + 0.12 * (i % 2), cos(a) * r), size])
	Bells.chime(root, spots, life, gap, delay)


func _dew(root: Node3D, at: Vector3, count: int, out: float, up: float, size := 0.26, delay := 0.0) -> void:
	Bells.throw(root, Bells.dew(), count, at, out, up, size, 0.75, delay)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	match rec.ground:
		"toll_ring":
			_chime(root, 5, 0.95 * sc, 1.9 * sc, 0.42 * sc, 0.9, 0.05)
			_dew(root, Vector3(0, 1.6, 0) * sc, 9, 2.4, 1.8)
		"candle_glow":
			Bells.leaves(root, 4, 0.6 * sc, 0.8 * sc, 0.5, -0.3)
		"carried":
			Bells.leaves(root, 5, 0.75 * sc, 1.0 * sc, 0.5, -0.25)
		"called_back":
			_chime(root, 6, 1.35 * sc, 2.0 * sc, 0.55 * sc, 1.1, 0.07)
			Bells.leaves(root, 8, 1.15 * sc, 1.1 * sc, 0.9, -0.35)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	match rec.ground:
		"carried":
			Bells.leaves(root, 6, 0.98 * sc, 1.6 * sc, 0.8, 0.14)
			_dew(root, Vector3(0, 0.8, 0) * sc, 6, 1.3, 1.8, 0.2, 0.15)
			_hoops(root, 0.9 * sc, 1, 0.15, 0.5)
			if AbilityFx._ok(src) and src != u:
				StrandFx.cord(src, u, 0.5, gold, [], 0.2)
			return true
		"called_back":
			_chime(root, 6, 1.1 * sc, 2.1 * sc, 0.5 * sc, 1.1, 0.05)
		_:
			_chime(root, 3, 0.75 * sc, 1.9 * sc, 0.32 * sc, 0.7, 0.06)
	return super(root, rec, sc, u, src)


## Carry Them holds: leaves stay folded round them, and dew runs on them.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	if rec.ground != "carried":
		return
	Bells.leaves(root, 6, 0.92 * sc, 1.35 * sc, maxf(life - 0.35, 0.3), 0.12, 0.2, 0.52)
	PropFx.play(root, Bells.dew(), 5, life, 2.0, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t, life, 0.3, 0.25)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * i / 5.0 + 1.3 * t
		return Transform3D(Basis.from_scale(Vector3.ONE * 0.24 * k), Vector3(sin(a) * 0.95, 0.7 + 0.35 * sin(t * 2.0 + i * 2.0), cos(a) * 0.95) * sc))


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	Bells.chime(root, [[Vector3(0, 1.0, 0.1) * sc, 0.55 * sc]], 0.6)
	_dew(root, Vector3.ZERO, 6, 1.8, 1.8, 0.22)


func bolt(node: Node3D, rec: Dictionary, u) -> void:
	super(node, rec, u)
	PropFx.play(node, Bells.bell(), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
		# It flies mouth first and turns.
		return Transform3D(Basis(Vector3.BACK, t * 8.0) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.5), Vector3(0, 0, -0.12)))


func landed(root: Node3D, rec: Dictionary, u) -> void:
	super(root, rec, u)
	_dew(root, Vector3.ZERO, 4, 1.4, 1.3, 0.18)


func toll_look(z: KnellKit.Ring, rec: Dictionary) -> void:
	var first := not z.has_meta("look")
	super(z, rec)
	if first:
		var strong: bool = z.info.get("share", 1.0) >= 1.0
		Bells.riding(z, Bells.bell(), 12 if strong else 8, 0.62 if strong else 0.45, 0.95, 0.4)
		Bells.riding(z, Bells.dew(), 12, 0.2, 0.35, 0.0, 0.2)


## One white bell on a bent stem, that nods.
func _left_on(z: KnellKit.Light, _rec: Dictionary) -> Node3D:
	return Bells.keep(z, Bells.sprout(), 1, 2.0, func(_i: int, t: float, power: float) -> Transform3D:
		var in_ := clampf(t / 0.35, 0.01, 1.0) * lerpf(0.65, 1.0, clampf(power, 0.0, 1.0)) * 1.15
		return Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 0.05 * sin(t * 1.7)) * Basis.from_scale(Vector3.ONE * in_), Vector3(-0.2, 0.02, 0)))


## Candle is a blossom that stands open on the floor with light in it. It
## closes as it is hit.
func _candle_fire(z: KnellKit.Candle, _rec: Dictionary) -> Node3D:
	var usual := z.get_node_or_null("CandleModel")
	if usual != null:
		usual.visible = false
	Bells.leaves(z, 5, 0.42, 0.62, maxf(z.life - 0.3, 0.5), -0.55)
	return Bells.keep(z, Bells.bell(), 1, 2.0, func(_i: int, t: float, power: float) -> Transform3D:
		var in_ := clampf(t / 0.3, 0.01, 1.0) * clampf(power, 0.01, 1.0) * (1.0 + 0.02 * sin(t * 2.2))
		return Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, PI + 0.12) * Basis.from_scale(Vector3(1.05, 1.0, 1.05) * in_), Vector3(0, 0.12, 0)))


func candle_look(z: KnellKit.Candle, rec: Dictionary) -> void:
	super(z, rec)
	z.get_meta("look").fire.position.y = 0.0


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	super(what, ev, u, target, root, rec)
	match what:
		"touch", "echo":
			_chime(root, 3, 0.6, 1.4, 0.32, 0.7)
		"snuffed", "burnt_out":
			_dew(root, Vector3(0, 0.6, 0), 7, 1.2, 1.4, 0.2)
		"broken":
			_dew(root, Vector3(0, 0.9, 0), 10, 2.2, 1.2, 0.24)
		_:
			var n := int(ev.get("n", 1))
			_chime(root, 2 + n, 0.9 + 0.16 * n, 1.7 + 0.1 * n, 0.36 + 0.05 * n, 0.75, 0.04)
			_dew(root, Vector3(0, 1.0, 0), 4 + 2 * n, 1.6 + 0.2 * n, 1.8, 0.22)
			if n == 5:
				Bells.leaves(root, 8, 1.05, 1.3, 1.1, -0.45)


## She has drawn down into the leaves. The six flowers close and go under.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	PropFx.play(root, Bells.sprout(), 6, 0.9, 3.0, func(i: int, t: float) -> Transform3D:
		var k := clampf(1.0 - (t - 0.05 * i) / 0.55, 0.0, 1.0)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * i / 6.0
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, -0.9 * (1.0 - k)) * Basis.from_scale(Vector3.ONE * 0.62 * sc * k), Vector3(sin(a), 0, cos(a)) * 0.8 * sc))
	_hoops(root, 1.7 * sc, 2, 0.12, 0.8)
	_dew(root, Vector3(0, 0.3, 0) * sc, 9, 1.4, 2.0, 0.22)
	AbilityFx.flash(root, Vector3(0, 0.4, 0) * sc, Color(warm[2]), 1.0 * sc, 0.35)
	return true


## The great blossom rings once as it touches the floor; what stays when she
## is gone is a small bent plant with one white bell, that rings and fades.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	const RINGS := 1.15
	const LAST := 1.55
	MomentKit.later(root, RINGS, func() -> void:
		_hoops(root, 2.0 * sc, 2, 0.12, 0.8)
		_dew(root, Vector3(0.3, 0.3, 0.3) * sc, 9, 1.5, 1.6, 0.22))
	MomentKit.later(root, LAST, func() -> void:
		PropFx.play(root, Bells.sprout(), 1, 1.5, 2.0, func(_i: int, t: float) -> Transform3D:
			var k := PropFx.pop(t, 1.5, 0.25, 0.5)
			return Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.BACK, 0.14 * sin(t * 9.0) * exp(-2.0 * t)) * Basis.from_scale(Vector3.ONE * 0.9 * sc * maxf(k, 0.001)), Vector3(-0.15, 0, 0)))
		StrandFx.up(root, StrandFx.hoop(), gold, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.1 * sc), Vector3(0, 0.1, 0)), 0.1, 0.1]], 0.7, {"swell": Vector2(0.15, 1.0), "taper": 0.0}))
	return true
