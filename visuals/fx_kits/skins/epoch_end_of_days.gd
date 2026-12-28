extends "res://visuals/fx_kits/epoch.gd"
## End Of Days: every ability is a piece of one clock as wide as the deck.
## Hands sweep the ground, the hours fall out of the air into their places, and
## what she strikes is struck by the hour. Form 1 keeps the time of dawn in
## copper, form 2 noon in gold, form 3 midnight in silver on black.
## (visuals/epoch_fx.gd steps aside for a skin that draws all of her.)

const Burning := preload("res://visuals/fx_kits/skins/burning.gd")
## The light of each hour of the day: edge, body, heart.
const LIGHT := [["B4701E", "FFC284", "FFF2DC"], ["C48A14", "FFD35A", "FFFBE6"], ["6C78B8", "D4DEFF", "FFFFFF"]]
## Metal of the hands, and the numerals' faces and edges.
const METAL := ["D98A52", "F2C24A", "1A1B26"]
const HOUR := ["F6D2B0", "FFF3CC", "E8EEFF"]
const EDGE := ["8A4A26", "A8741A", "2A2C40"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/epoch_end_of_days.gdshader")


## Hours that light the way round: a second hand's tick at the hour `h`.
static func _at(h: float, r: float) -> Vector3:
	var a := TAU * h / 12.0
	return Vector3(sin(a), 0, -cos(a)) * r


## A solid hand along -Z under `arm`, in the form's metal over its light.
func _hand(arm: Node3D, f: int, long: float, wide := 1.0, hub := 1.0) -> void:
	var lay := Vector3(-90, 0, 0)
	var body := AbilityFx._mesh(arm, hand(), metal(Color(METAL[f])), Vector3.ZERO, lay)
	body.scale = Vector3(wide * 0.9, long, wide * 0.9)
	var under := AbilityFx._mesh(arm, hand(), DarkRelay.glow_mat(Color(LIGHT[f][1]), 1.8), Vector3(0, -0.05, 0.02), lay)
	under.scale = Vector3(wide * 1.3, long * 1.06, wide * 0.4)
	AbilityFx._mesh(arm, AbilityFx._cyl((0.13 * wide + 0.06) * hub, 0.14 * lerpf(hub, 1.0, 0.3)), metal(Color(HOUR[f])), Vector3.ZERO, Vector3.ZERO)


## A hand lying `high` over the deck that turns by `by` turns in `secs` and
## then shrinks away over `out`.
func _sweep(root: Node3D, f: int, long: float, wide: float, from: float, by: float, secs: float, high := 0.3, out := 0.2, ease_ := Tween.TRANS_LINEAR) -> Node3D:
	var arm := Node3D.new()
	arm.position = Vector3(0, high, 0)
	arm.rotation.y = -TAU * from
	root.add_child(arm)
	_hand(arm, f, long, wide)
	var tw := arm.create_tween()
	tw.tween_property(arm, "rotation:y", -TAU * (from + by), maxf(secs, 0.01)).set_trans(ease_).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(arm, "scale", Vector3(0.01, 0.01, 0.01), out).set_ease(Tween.EASE_IN)
	return arm


func _hours(root: Node3D, f: int, spots: Array, life: float, high := 3.0) -> void:
	Burning.hours_fall(root, spots, HOUR[f], EDGE[f], life, high, [0.25, 0.4, 0.7][f])


## The light falling off a face: hoops, brightest at the rim.
func _ring(root: Node3D, f: int, r: float, life := 0.45, delay := 0.0) -> void:
	Burning.hoops(root, LIGHT[f], [[0.15, r, delay, 0.26], [0.45, r * 0.8, delay + 0.05, 0.16]], life)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := Burning.form(rec)
	match rec.ground:
		"wound_dial":
			_sweep(root, f, 1.0 * sc, 0.8, 0.0, 1.0, 0.35, 0.5)
			_ring(root, f, 1.0 * sc, 0.4)
		"skipped_tick", "midnight_dial":
			pass  # acted() draws these where they happen.
		"hour_struck":
			_ring(root, f, 1.1 * sc, 0.4)
			_hours(root, f, [[12, Vector3(0, 0, -1.0) * sc, 0.55 * sc, 0.1]], 0.7, 1.4)
		_:
			# Second Hand leaves her: a tick of light round her.
			_sweep(root, f, 0.95 * sc, 0.7, 0.75, 0.5, 0.2, 0.95 * sc, 0.12)
			var marks := []
			for i in 12:
				marks.append([_at(i, 0.75 * sc) + Vector3(0, 0.95 * sc, 0), _at(i, 0.3 * sc if i % 3 == 0 else 0.16 * sc), 0.09, 0.012 * i])
			RayFx.light(root, LIGHT[f], marks, 0.32, {"foot": 0.1, "tip": 0.2, "boil": 0.0})


## Wind Up: each hour drops into its place as the hand comes to it.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var f := Burning.form(rec)
	var r: float = area.radius
	var wait := maxf(area.delay, 0.1)
	var spots := []
	for h in 12:
		if f == 0 and h % 3 != 0:
			continue
		var near := maxf(_at(h, 1.0).z, 0.0)
		spots.append([12 if h == 0 else h, _at(h, r * 0.70), (0.72 if h % 3 == 0 else 0.5) * (1.0 - 0.3 * near), wait * maxf(h, 0.6) / 12.0])
	_hours(tel, f, spots, wait + 0.25)
	_sweep(tel, f, r * 0.72, 1.25, 0.0, 1.0, wait)
	if f > 0:
		_sweep(tel, f, r * 0.45, 1.7, 11.0 / 12.0, 1.0 / 12.0, wait, 0.4)
	var pointer := RayFx.light(tel, LIGHT[f], [[Vector3.ZERO, Vector3(0, 1.6 + 0.6 * f, 0), 0.5, 0.0]], 60.0, {"flow": 3.0, "tip": 0.6})
	pointer.power = 0.2
	pointer.create_tween().tween_property(pointer, "power", 1.0, wait).set_ease(Tween.EASE_IN)


## The hour strikes: both hands stand at twelve and the numerals are thrown
## up by it.
func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := Burning.form(rec)
	var r: float = area.radius
	_sweep(root, f, r * 0.74, 1.6, 0.0, 0.0, 0.35)
	RayFx.light(root, LIGHT[f], [RayFx.column(Vector3.ZERO, r * (0.5 + 0.1 * f), 4.5 + 2.5 * f)], 0.55, {"flow": -8.0, "tip": 0.7, "taper": 0.35, "floor": r * 0.5})
	_ring(root, f, r * 0.94, 0.5)
	_thrown(root, f, 7 + 3 * f, r * 0.45)
	if f == 1:
		# Noon: the sun is straight overhead and every hour has its ray.
		Burning.rays(root, LIGHT[1], 12, Vector3(0, 0.3, 0), r * 0.25, r * 0.6, 0.3, 0.25, 0.5)
	if f == 2:
		# Midnight: twelve thin lights stand up round the face, one by one.
		var bars := []
		for h in 12:
			bars.append([_at(h, r * 0.70), Vector3(0, (3.2 if h % 3 == 0 else 2.0) * (1.0 - 0.45 * maxf(_at(h, 1.0).z, 0.0)), 0), 0.24, 0.022 * h])
		RayFx.light(root, LIGHT[2], bars, 0.5, {"flow": 5.0, "tip": 0.5, "taper": 0.6})


## Numerals knocked loose from `at`, tumbling.
func _thrown(root: Node3D, f: int, count: int, ring: float, at := Vector3(0, 0.5, 0), size := 0.42) -> void:
	for k in 3:
		var mesh := Burning.numeral([5, 10, 12][k], HOUR[f], EDGE[f], [0.25, 0.4, 0.7][f])
		var n := maxi(count / 3, 1)
		PropFx.play(root, mesh, n, 1.0, ring + 4.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * (i + k / 3.0) / n + 0.4
			return PropFx.thrown(i * 3 + k, count, t, at + Vector3(cos(a), 0, sin(a)) * ring, 2.6, 5.0, size, 1.0), {"rough": 0.4, "metal": 0.2, "glow": 1.8})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var f := Burning.form(rec)
	var sc := AbilityFx._scale(u)
	if rec.ground == "skipped_tick":
		_leap(ev, u, root, f, sc)
	elif rec.ground == "midnight_dial":
		_midnight(ev, u, f, sc)


## Leap Second: the minute she steps out of stays standing with its hand
## stopped, and breaks; where she comes down the hand is already past.
func _leap(ev: Dictionary, u, root: Node3D, f: int, sc: float) -> void:
	var from := AbilityFx.cast_origin(ev, u)
	var to := Vector3(float(ev.get("px", from.x)) - from.x, 0.0, float(ev.get("pz", from.z)) - from.z)
	var dest := AbilityFx.cast_landing(ev, Vector3(from.x, 0.0, from.z) + to.limit_length(float(ev.get("rng", 5.0))))
	var frame := Node3D.new()
	frame.position = Vector3(0, 1.15, 0) * sc
	frame.rotation.x = -0.45
	root.add_child(frame)
	for r: float in [1.0, 0.82]:
		StrandFx.up(frame, StrandFx.hoop(), LIGHT[f], [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * r * sc), Vector3.ZERO), 0.0, 0.14]], 0.5, {"taper": 0.0, "swell": Vector2(0.9, 1.0)})
	var marks := []
	for i in 12:
		var a := TAU * i / 12.0
		var way := Vector3(sin(a), cos(a), 0)
		marks.append([way * 0.78 * sc, -way * (0.24 if i % 3 == 0 else 0.12) * sc, 0.09, 0.0])
	RayFx.light(frame, LIGHT[f], marks, 0.45, {"foot": 0.1, "tip": 0.2, "boil": 0.0})
	var stopped := Node3D.new()
	stopped.rotation = Vector3(PI / 2.0, 0, 0)
	frame.add_child(stopped)
	_hand(stopped, f, 0.7 * sc, 0.8)
	var tw := stopped.create_tween()
	# It trembles on the same second, then lets go.
	for i in 4:
		tw.tween_property(stopped, "rotation:z", 0.09 if i % 2 == 0 else 0.0, 0.05)
	tw.tween_property(stopped, "position", Vector3(0, -1.3, 0.4) * sc, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(stopped, "scale", Vector3.ONE * 0.01, 0.25).set_ease(Tween.EASE_IN)
	TossFx.fling(root, TossFx.shard(), Color(HOUR[f]), Color(LIGHT[f][1]), 10 + 4 * f, Vector3(0, 1.1, 0) * sc, {"size": 0.26, "out": 2.4, "up": 2.6, "life": 0.75, "heat": 0.6, "delay": 0.22, "ring": 0.5})
	if not ev.has("px") or not Game.viewer_sees_landing(u.team, dest):
		return
	var b := AbilityFx.spawn_root(dest, 1.0)
	if b == null:
		return
	RayFx.light(b, LIGHT[f], [RayFx.column(Vector3.ZERO, 0.45 + 0.1 * f, 5.0)], 0.28, {"flow": 12.0, "tip": 0.7})
	_sweep(b, f, 1.25 * sc, 1.0, 0.0, 2.0 / 12.0, 0.14, 0.2, 0.25, Tween.TRANS_BACK)
	_ring(b, f, 1.35 * sc, 0.45)
	var spots := []
	for i in 1 + 2 * f:
		spots.append([[1, 2, 12, 11, 3][i], _at([1, 2, 0, 11, 3][i], 1.2 * sc), 0.5 * sc, 0.05 + 0.03 * i])
	_hours(b, f, spots, 0.75, 1.6)


## Midnight: the clock stands over her while its hands come up to twelve and
## the hours come down round her feet, one for every one still owed.
func _midnight(ev: Dictionary, u, f: int, sc: float) -> void:
	var reach := EpochFx.midnight_reach(ev, u)
	var delay := maxf(float(ev.get("dl", 1.0)), 0.1)
	var root := AbilityFx.attach_root(u, delay + 0.7)
	if root != null:
		var halo := EpochFx.Halo.new()
		halo.kit = FxKit.of("epoch")
		halo.delay = delay
		halo.up = (3.0 + 0.1 * f) * sc
		halo.size = (0.8 + 0.12 * f) * sc
		root.add_child(halo)
		halo._face.set_shader_parameter("tick_color", Color(LIGHT[f][1]))
		halo._face.set_shader_parameter("rim_color", Color(METAL[f]) if f < 2 else Color("8A94C0"))
		var spots := []
		for h in 12:
			if f == 0 and h % 2 == 1:
				continue
			spots.append([12 if h == 0 else h, _at(h, 1.45 * sc), (0.62 if h % 3 == 0 else 0.42) * sc * (1.0 - 0.35 * maxf(_at(h, 1.0).z, 0.0)), delay * 0.92 * (h if h > 0 else 12) / 12.0])
		_hours(root, f, spots, delay + 0.35, 3.2)
		_sweep(root, f, 1.35 * sc, 1.0, 0.0, 1.0, delay, 0.14, 0.3, Tween.TRANS_SINE)
	if u == Game.player:
		EpochFx.reach_ring(u, reach, delay, Color(LIGHT[f][1]))
		var tree := Engine.get_main_loop() as SceneTree
		if tree != null:
			tree.create_timer(delay, false).timeout.connect(func() -> void: EpochFx.shake(0.12, 0.3))
	for c in EpochClock.all_of(u):
		var host = c.get_parent()
		if host != null and Game.flat_dist(host.global_position, u.global_position) <= reach + 1.0:
			c.swing_to_midnight(delay)


## A clock going off on its target, with `n` chimes: the hour falls on them.
## Midnight (`mult` over 1) brings the whole face down with it.
func strike(root: Node3D, _rec: Dictionary, n: int, mult: float, sc: float) -> void:
	var f := Burning.form(_rec)
	EpochFx.bell(root, Vector3(0, EpochClock.HEIGHT, 0), sc, null, Color(LIGHT[f][1]))
	AbilityFx.flash(root, Vector3(0, 1.3, 0), Color(LIGHT[f][1]), 1.4 * sc, 0.22)
	var rows := []
	for i in clampi(n, 1, 4) + 1:
		rows.append([2.1 - 0.5 * i, 1.3 * sc, 0.07 * i, 0.24])
	Burning.hoops(root, LIGHT[f], rows, 0.5)
	_thrown(root, f, 3 + n, 0.3 * sc, Vector3(0, 1.2, 0), 0.36 * sc)
	if mult <= 1.01:
		return
	var w := 0.6 + 0.08 * n + 0.2 * (mult - 2.0)
	RayFx.light(root, LIGHT[f], [RayFx.column(Vector3.ZERO, w * 2.6, 12.0)], 0.8, {"flow": 12.0, "floor": w * 1.5})
	_sweep(root, f, 1.5, 1.5, 0.0, 0.0, 0.5, 0.2)
	_ring(root, f, 1.7 + 0.12 * n, 0.6)
	var spots := []
	for h in (12 if f == 2 else 4):
		var hour_ := h if f == 2 else h * 3
		spots.append([12 if hour_ == 0 else hour_, _at(hour_, 1.6), (0.7 if hour_ % 3 == 0 else 0.45) * (1.0 - 0.3 * maxf(_at(hour_, 1.0).z, 0.0)), 0.03 * h])
	_hours(root, f, spots, 0.95, 2.4)


## Second Hand: a hand as long as the shot is wide, spinning, with the seconds
## coming off its point.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := Burning.form(rec)
	var spin := Node3D.new()
	node.add_child(spin)
	var long := maxf(w * 2.6, 1.6)
	_hand(spin, f, long * 0.8, 1.5)
	if f > 0:
		var other := Node3D.new()
		other.rotation.y = PI * (0.5 if f == 1 else 1.0)
		spin.add_child(other)
		_hand(other, f, long * 0.5, 1.7)
	spin.create_tween().set_loops().tween_property(spin, "rotation:y", -TAU, 0.34).from(0.0)
	StrandFx.up(node, StrandFx.hoop(), LIGHT[f], [[Transform3D(Basis.from_scale(Vector3.ONE * long * 0.62), Vector3.ZERO), 0.0, 0.13]], 60.0, {"taper": 0.0, "beads": 12.0, "bead_speed": 0.0})
	RayFx.light(node, LIGHT[f], [[Vector3(0, 0, 0.2), Vector3(0, 0, -3.2 - 0.5 * f), w * 1.2, 0.0]], 60.0, {"flow": 8.0, "foot": 0.1, "tip": 0.7, "taper": 0.6})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "escapement":
		return
	var f := Burning.form(rec)
	Burning.hoops(root, LIGHT[f], [[-0.3, 1.0 * sc, 0.0, 0.2], [0.1, 0.9 * sc, 0.06, 0.16]], 0.35)
	_thrown(root, f, 3 + 2 * f, 0.2, Vector3.ZERO, 0.32)


## Basic attack: a small hand thrown like a dart, a second behind its light.
func bolt(node: Node3D, rec: Dictionary, _u) -> void:
	var f := Burning.form(rec)
	# Her shots point along -Z, every other bolt along +Z.
	_hand(node, f, 0.72, 0.85, 0.35)
	var behind := Node3D.new()
	behind.rotation.y = PI
	node.add_child(behind)
	HandShots.streak(behind, LIGHT[f], 0.8 + 0.2 * f, 0.2, Vector3(0, 0, 0.05), 9.0)
	StrandFx.up(HandShots.spinner(behind, 6.0), StrandFx.hoop(), LIGHT[f], [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * (0.17 + 0.03 * f)), Vector3(0, 0, -0.1)), 0.0, 0.07]], HandShots.FLIGHT, {"taper": 0.0})


func loose(at: Node3D, rec: Dictionary, _u) -> void:
	HandShots.hoop(at, LIGHT[Burning.form(rec)], 0.28, 0.24)


func landed(root: Node3D, rec: Dictionary, _u) -> void:
	var f := Burning.form(rec)
	var marks := []
	for i in 12:
		var a := TAU * i / 12.0
		var way := Basis(Vector3.RIGHT, -0.6) * Vector3(cos(a), sin(a), 0)
		marks.append([way * 0.34, way * (0.18 if i % 3 == 0 else 0.08), 0.09, 0.008 * i])
	RayFx.light(root, LIGHT[f], marks, 0.28, {"foot": 0.1, "tip": 0.2, "boil": 0.0})
	_thrown(root, f, 3, 0.1, Vector3.ZERO, 0.22)


## She has stepped out through the middle: the clock closes on the point she
## went up as.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Burning.form(rec)
	Burning.hoops(root, LIGHT[f], [[1.2 * sc, 0.55 * sc, 0.0, 0.14]], 0.35, Vector2(0.15, 1.0))
	RayFx.light(root, LIGHT[f], [[Vector3(0, 0.4, 0), Vector3(0, 11.0, 0), 0.26 + 0.08 * f, 0.05]], 0.5, {"flow": 18.0, "foot": 0.3, "tip": 0.2, "taper": 0.6})
	var spots := []
	for i in 1 + f:
		spots.append([[6, 7, 5][i], _at([6, 7, 5][i], 0.9 * sc), 0.4 * sc, 0.35 + 0.12 * i])
	_hours(root, f, spots, 1.1, 1.4)
	return true


## Her clocks have stopped at their own times. The hours let go of the face
## and fall where they like; the last one is late.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := Burning.form(rec)
	MomentKit.later(root, Burning.REST, func() -> void:
		var spots := []
		for i in 3 + 2 * f:
			var a := TAU * (i + 0.5 * RiseFx.odd(i)) / (3.0 + 2.0 * f)
			spots.append([[4, 7, 11, 2, 9, 5, 1][i], Vector3(cos(a), 0, sin(a) * 0.8) * (0.55 + 0.3 * RiseFx.odd(i * 3)) * sc, 0.38 * sc, 0.12 + 0.13 * i])
		_hours(root, f, spots, 1.3, 2.2)
		Burning.hoops(root, LIGHT[f], [[0.10, 1.2 * sc, 0.0, 0.16]], 1.2, Vector2(0.9, 1.0), {"beads": 12.0, "bead_speed": 0.0, "strength": 0.8}))
	return true
