extends "res://visuals/fx_kits/knell.gd"
## Thousand Lanterns: one paper lantern that floats up, then lanterns on water
## rings, then whole flights of them. Every width, range and time is Knell's
## own.

const Bells := preload("res://visuals/fx_kits/skins/bells.gd")
const WATER := ["3E3424", "C8A468", "FFEBC2"]

var form := 1


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/knell_thousand_lanterns.gdshader")
	gold = ["A86A1E", "FFC66E", "FFF3D2"]
	warm = ["A87428", "FFDCA0", "FFFBEC"]


func _wear(rec: Dictionary) -> void:
	form = clampi(rec.get("skin_form", 1), 1, 3)


## Rings on dark water spreading from `at`: only once there is a river.
func _water(root: Node3D, r: float, life: float, delay := 0.0) -> void:
	if form < 2:
		return
	var out := []
	for i in 1 + form:
		out.append([Transform3D(Basis.from_scale(Vector3.ONE * r * (1.0 - 0.2 * i)), Vector3(0, 0.07, 0)), delay + 0.12 * i, 0.12 - 0.02 * i])
	StrandFx.up(root, StrandFx.hoop(), WATER, out, life, {"swell": Vector2(0.15, 1.0), "taper": 0.0, "wriggle": 0.05, "wriggle_size": 5.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_wear(rec)
	super(root, rec, sc)
	var big: bool = rec.ground == "called_back"
	match rec.ground:
		"toll_ring", "called_back":
			_water(root, (2.4 if big else 1.9) * sc, 0.9)
			Bells.flight(root, [1, 4, 12][form - 1], Vector3(0, 1.4, 0) * sc, [0.0, 0.9, 1.3][form - 1] * sc, 2.2, (0.5 if form == 1 else 0.36) * sc, 1.3, 0.4, 0.05, form == 3)
		"candle_glow", "carried":
			_water(root, 1.2 * sc, 0.6)


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	_wear(rec)
	var whole := super(root, rec, sc, u, src)
	_water(root, 1.3 * sc, 0.7)
	if rec.ground != "carried":
		Bells.flight(root, [1, 3, 5][form - 1], Vector3(0, 0.9, 0) * sc, 0.75 * sc, 1.5, 0.3 * sc, 0.9, 0.2, 0.0, form == 3)
	return whole


## Carry Them holds: lanterns go round them.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	_wear(rec)
	super(root, rec, life, sc)
	if rec.ground != "carried":
		return
	var count: int = [1, 3, 6][form - 1]
	PropFx.play(root, Bells.lantern(form == 3), count, life, 3.0, func(i: int, t: float) -> Transform3D:
		var k := PropFx.pop(t, life, 0.25, 0.3)
		if k <= 0.0:
			return PropFx.GONE
		var a := TAU * i / count + 1.7 * t
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.15) * Basis.from_scale(Vector3.ONE * (0.42 if count == 1 else 0.32) * sc * k), Vector3(sin(a) * 0.98, 1.0 + 0.28 * sin(2.2 * t + i * 2.0), cos(a) * 0.98) * sc))


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	_wear(rec)
	super(root, rec, sc, u, src)
	HandShots.burst(root, warm, 4 + 2 * form, 0.8 * sc, 0.13, 0.3)
	if form >= 2:
		Bells.flight(root, 2 * form - 2, Vector3(0, 0.2, 0), 0.5 * sc, 1.7, 0.26 * sc, 0.8, 0.4, 0.0, form == 3)


func bolt(node: Node3D, rec: Dictionary, u) -> void:
	_wear(rec)
	super(node, rec, u)
	var count := form
	PropFx.play(node, Bells.lantern(form == 3), count, HandShots.FLIGHT, 1.0, func(i: int, t: float) -> Transform3D:
		var a := t * 9.0 + TAU * i / count
		var off := Vector3(cos(a), sin(a), 0) * (0.0 if count == 1 else 0.17)
		return Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * (0.42 - 0.05 * count)), off + Vector3(0, 0, -0.1 * i)))


func landed(root: Node3D, rec: Dictionary, u) -> void:
	_wear(rec)
	super(root, rec, u)
	HandShots.burst(root, warm, 3 + form, 0.45, 0.1, 0.25, -1.0)


func toll_look(z: KnellKit.Ring, rec: Dictionary) -> void:
	_wear(rec)
	var first := not z.has_meta("look")
	super(z, rec)
	if not first:
		return
	var strong: bool = z.info.get("share", 1.0) >= 1.0
	if form >= 2:
		var look: Dictionary = z.get_meta("look")
		StrandFx.up(look.front, StrandFx.hoop(), WATER, [[Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8)), Vector3(0, 0.06, 0)), 0.0, 0.1], [Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62)), Vector3(0, 0.06, 0)), 0.15, 0.08]], z.total + 0.1, {"taper": 0.0, "wriggle": 0.05, "wriggle_size": 7.0})
		Bells.riding(z, Bells.lantern(form == 3), (6 if form == 2 else 12) if strong else 5, 0.46 if strong else 0.36, 0.34, 0.12, 0.07)
	if form == 3 and strong:
		# A second row flies over the first, half a step behind.
		PropFx.play(z, Bells.lantern(), 9, z.total + 0.3, z.radius + 3.0, func(i: int, t: float) -> Transform3D:
			if not is_instance_valid(z):
				return PropFx.GONE
			var k := PropFx.pop(t, z.total + 0.1, 0.25, 0.3)
			if k <= 0.0:
				return PropFx.GONE
			var a := TAU * (i + 0.5) / 9.0
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.2) * Basis.from_scale(Vector3.ONE * 0.32 * k), Vector3(sin(a), 0, cos(a)) * z.front() * 0.72 + Vector3.UP * (1.1 + 0.8 * t + 0.1 * sin(t * 5.0 + i))))


## The light left for them is a paper lantern: hung in the air, then afloat on
## its own small water, then with others gathered round it.
func _left_on(z: KnellKit.Light, rec: Dictionary) -> Node3D:
	_wear(rec)
	var f := form
	var count: int = [1, 1, 5][f - 1]
	var out := Bells.keep(z, Bells.lantern(f == 3), count, 2.0, func(i: int, t: float, power: float) -> Transform3D:
		var in_ := clampf(t / 0.4, 0.01, 1.0) * lerpf(0.6, 1.0, clampf(power, 0.0, 1.0))
		if i == 0:
			return Transform3D(Basis(Vector3.UP, 0.3 * t) * Basis(Vector3.RIGHT, 0.06 * sin(t * 1.9)) * Basis.from_scale(Vector3.ONE * 0.78 * in_), Vector3(0, (0.95 if f == 1 else 0.55) + 0.05 * sin(t * 1.6), 0))
		var a := TAU * i / 4.0 + 0.5 * t
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * 0.32 * in_), Vector3(sin(a) * 0.78, 0.30 + 0.05 * sin(t * 2.0 + i), cos(a) * 0.78)))
	out.add_child(AbilityFx.sprite(Color(Color(warm[1]), 0.45), 1.5, "dot", Vector3(0, 0.8, 0)))
	if f >= 2:
		StrandFx.up(out, StrandFx.hoop(), WATER, [[Transform3D(Basis.from_scale(Vector3.ONE * 0.62), Vector3(0, 0.07, 0)), 0.0, 0.08], [Transform3D(Basis.from_scale(Vector3.ONE * 0.95), Vector3(0, 0.07, 0)), 0.0, 0.06]], 3600.0, {"taper": 0.0, "wriggle": 0.05, "wriggle_size": 5.0})
	return out


## Candle is a tall lantern that stands on the floor.
func _candle_fire(z: KnellKit.Candle, rec: Dictionary) -> Node3D:
	_wear(rec)
	var usual := z.get_node_or_null("CandleModel")
	if usual != null:
		usual.visible = false
	var f := form
	var count: int = [1, 4, 7][f - 1]
	return Bells.keep(z, Bells.lantern(f == 3), count, 2.0, func(i: int, t: float, power: float) -> Transform3D:
		var in_ := clampf(t / 0.3, 0.01, 1.0) * clampf(power, 0.01, 1.0)
		if i == 0:
			return Transform3D(Basis(Vector3.UP, 0.3) * Basis.from_scale(Vector3(1.0, 1.15, 1.0) * in_), Vector3(0, 0.74, 0))
		var a := TAU * i / (count - 1) + 0.35 * t
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * 0.34 * in_), Vector3(sin(a) * 0.85, 0.28 + 0.04 * sin(t * 2.0 + i), cos(a) * 0.85)))


func candle_look(z: KnellKit.Candle, rec: Dictionary) -> void:
	super(z, rec)
	z.get_meta("look").fire.position.y = 0.0


func moment(what: String, ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> void:
	_wear(rec)
	super(what, ev, u, target, root, rec)
	match what:
		"touch", "echo":
			Bells.flight(root, form, Vector3(0, 0.6, 0), 0.4, 1.8, 0.34, 0.9, 0.2, 0.0, form == 3)
		"snuffed", "burnt_out", "broken":
			HandShots.burst(root, faint, 6, 0.7, 0.12, 0.3)
		_:
			var n := int(ev.get("n", 1))
			_water(root, 1.6 + 0.3 * n, 0.8)
			Bells.flight(root, [1, 1 + n, 4 + 3 * n][form - 1], Vector3(0, 0.5, 0), [0.3, 1.2, 1.7][form - 1], 2.0 + 0.2 * n, 0.32 + 0.03 * n, 1.2, 0.3, 0.0, form == 3)
			if n == 5:
				Bells.flight(root, [2, 8, 18][form - 1], Vector3(0, 0.3, 0), [0.8, 1.6, 2.4][form - 1], 2.8, 0.42, 1.7, 0.3, 0.15)


## They have drifted off until there was one light, then none. A last ring runs
## out over the water where it was.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_wear(rec)
	StrandFx.up(root, StrandFx.hoop(), warm, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.4 * sc), Vector3(0, 0.08, 0)), 0.0, 0.1], [Transform3D(Basis.from_scale(Vector3.ONE * 0.9 * sc), Vector3(0, 0.08, 0)), 0.15, 0.07]], 0.8, {"swell": Vector2(0.05, 1.0), "taper": 0.0, "wriggle": 0.04})
	Bells.flight(root, [1, 3, 9][form - 1], Vector3(0, 0.4, 0) * sc, [0.0, 0.7, 1.0][form - 1] * sc, 2.4, 0.3 * sc, 1.2, 0.3, 0.05, form == 3)
	return true


## A few more lights go up after the ones that came loose from her. When she
## is gone the first small lantern still stands there, and burns down.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	_wear(rec)
	const LAST := 1.55
	_water(root, 1.8 * sc, 1.0, 0.6)
	if form >= 2:
		Bells.flight(root, 4 * form - 5, Vector3(0, 0.9, 0) * sc, 0.6 * sc, 1.6, 0.24 * sc, 1.5, 0.3, 0.3, form == 3)
	MomentKit.later(root, LAST, func() -> void:
		var glow := AbilityFx.sprite(Color(Color(warm[1]), 0.5), 1.1 * sc, "dot", Vector3(0, 0.35, 0) * sc)
		root.add_child(glow)
		glow.create_tween().tween_property(glow.material_override, "albedo_color:a", 0.0, 1.3)
		PropFx.play(root, Bells.lantern(), 1, 1.4, 2.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, 0.4) * Basis.from_scale(Vector3.ONE * 0.44 * sc * maxf(PropFx.pop(t, 1.4, 0.12, 0.45), 0.001)), Vector3(0, 0.27, 0) * sc)))
	return true
