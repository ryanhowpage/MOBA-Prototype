extends FxKit
## Drydock's effects: arc welding, a hex bolt as long as an arm, and a tow
## clamp's steel claws.

const STEEL := Color("5E6672")
const PAINT := Color("F2BE1C")
const MINT := Color("5FFFD0")
## A fresh weld, from its edge to its heart.
const WELD := ["E07A10", "FFD84A", "FFFDF0"]
const DUST := [Color("5B5850"), Color("C9C1AE")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/drydock.gdshader")
	grounds = ["repair_order", "bolt_hole", "scaffold", "tow_clamp", "dry_dock"]
	shapes = ["hex_bolt", "jaws"]
	motes = false


## An arc strikes at `at`: a flash too bright to look at, a fountain of sparks
## and a curl of smoke.
func _weld(root: Node3D, at: Vector3, big := 1.0, sparks := 14) -> void:
	AbilityFx.flash(root, at, Color(1.0, 0.95, 0.75), 0.9 * big, 0.16)
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.8, 1.35, 0.55), "size": 0.075 * big, "amount": sparks, "life": 0.65,
		"dir": Vector3.UP, "spread": 48.0, "speed": 4.6 * big, "gravity": Vector3(0, -12, 0), "pos": at, "once": true})
	FlameFx.light(root, WELD, [[at - Vector3(0, 0.1, 0), 0.42 * big, 0.75 * big, 0.0], [at - Vector3(0.1, 0.1, 0), 0.3 * big, 0.5 * big, 0.06]], 0.35, Vector2.ZERO, false)


## Yard plates with a mint edge, bolted up round whoever is being fixed.
func _patch(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.plate(), STEEL, MINT, RiseFx.ring(count, r, size, 0.08, delay, 0.0, 0.4), life, 0.9, 0.84)


func _dust(root: Node3D, puffs: Array, life := 0.8, thick := 0.5) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick)


## The clamp's claw: a curved steel hook, its point turned inward.
func _claw() -> ArrayMesh:
	return RiseFx.cut("claw", PackedVector2Array([Vector2(-0.12, 0), Vector2(0.16, 0), Vector2(0.38, 0.28), Vector2(0.44, 0.56),
		Vector2(0.30, 0.84), Vector2(-0.02, 1.0), Vector2(-0.52, 0.94), Vector2(-0.10, 0.84), Vector2(0.14, 0.68), Vector2(0.20, 0.50), Vector2(0.10, 0.30)]), 0.34, 0.45)


## `count` claws in a ring closing on the middle.
func _claws(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0) -> void:
	var claws := RiseFx.ring(count, r, Vector3.ONE * size, 0.0, delay, 0.0)
	for c in claws:
		# Cut in X and Y: turn it so the hook points at the middle.
		c[0] = c[0] * Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3.ZERO)
	RiseFx.up(root, _claw(), STEEL, PAINT, claws, life, 0.2, 0.8)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"bolt_hole":
			# The gun kicks: smoke at the feet and a spent casing.
			_dust(root, PuffFx.ring(7, 0.5 * sc, 0.8, 2.2, 0.8), 0.6)
			TossFx.fling(root, TossFx.casing(), Color("B98A2A"), Color("FF9A30"), 1, Vector3(0, 1.0 * sc, 0), {"out": 2.6, "up": 4.0, "size": 0.4, "heat": 0.5})
		"scaffold":
			_patch(root, 4, 0.8 * sc, Vector3(0.6, 0.7, 0.6) * sc, 0.55)
			_weld(root, Vector3(0.5, 0.7, 0.3) * sc)
		"tow_clamp":
			_claws(root, 4, 0.75 * sc, 0.8 * sc, 0.4)
			_dust(root, PuffFx.ring(9, 0.6 * sc, 1.0, 2.8, 0.8), 0.7)
		"dry_dock":
			_patch(root, 6, 1.05 * sc, Vector3(0.75, 0.95, 0.7) * sc, 0.8)
			for i in 3:
				_weld(root, Vector3(sin(TAU * i / 3.0), 0.7, cos(TAU * i / 3.0)) * 0.95 * sc, 1.1)
		_:
			_patch(root, 4, 0.75 * sc, Vector3(0.65, 0.85, 0.6) * sc, 0.75)
			_weld(root, Vector3(0.55, 0.6, 0.25) * sc, 0.8, 9)
			_motes(root, 0.7 * sc, 8)


## Small mint plus signs drifting up: something here is being repaired.
func _motes(root: Node3D, r: float, count: int, steady := false) -> CPUParticles3D:
	return AbilityFx.particles(root, {"tex": "plus", "col": Color(0.25, 1.5, 1.05), "size": 0.34, "amount": count, "life": 1.1,
		"ring": [r * 0.15, r], "dir": Vector3.UP, "spread": 6.0, "speed": 1.3, "gravity": Vector3(0, 0.4, 0), "pos": Vector3(0, 0.25, 0), "once": not steady})


## Shields and heals that reach a friend: plates bolted on and welded.
func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	_patch(root, 4, 0.85 * sc, Vector3(0.6, 0.75, 0.6) * sc, 0.8)
	_weld(root, Vector3(0.6, 0.65, 0.3) * sc, 0.8, 9)
	_motes(root, 0.8 * sc, 8)
	return false


## A hex bolt the length of an arm, its point still white from the gun.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	if rec.shape == "jaws":
		_jaws(node, w)
		return
	var steel := DarkRelay.hull_mat(STEEL.lightened(0.25))
	var paint := DarkRelay.hull_mat(PAINT)
	var hot := DarkRelay.glow_mat(Color("FFD27A"), 2.6)
	var body := Node3D.new()
	body.name = "Bolt"
	node.add_child(body)
	_bolt(body, w, steel, paint, hot)
	var tw := body.create_tween().set_loops()
	tw.tween_property(body, "rotation:z", TAU, 0.5).from(0.0)
	FlameFx.light(node, WELD, [[Vector3(0, 0, -w * 0.9), w * 0.8, w * 2.2, -0.2, Vector3.FORWARD]], 60.0, Vector2.ZERO, false)
	AbilityFx.particles(node, {"tex": "spark", "col": Color(1.8, 1.3, 0.5), "size": 0.07, "amount": 22, "life": 0.4,
		"dir": Vector3.FORWARD, "spread": 26.0, "speed": 3.0, "gravity": Vector3(0, -8, 0), "world": true})
	WakeFx.after(node, 1.0, func(root: Node3D, way: Vector3, n: int) -> void:
		_dust(root, [[Vector3(0, 0.9, 0), way * 0.6, 0.55, 0.0], [Vector3(0, 0.8, 0) - way * 0.5, way * 0.4 + Vector3.UP * 0.3, 0.45 + 0.1 * (n % 2), 0.04]], 0.55, 0.35))


## The bolt along +Z, `w` wide at its head.
func _bolt(body: Node3D, w: float, steel: Material, paint: Material, hot: Material) -> void:
	var along := Vector3(90, 0, 0)
	var shank := AbilityFx._cyl(w * 0.17, w * 1.9)
	AbilityFx._mesh(body, shank, steel, Vector3(0, 0, w * 0.1), along)
	var nut := AbilityFx._cyl(w * 0.42, w * 0.34)
	nut.radial_segments = 6
	nut.rings = 0
	AbilityFx._mesh(body, nut, paint, Vector3(0, 0, -w * 0.85), along)
	for i in 4:
		# The thread.
		var ring := AbilityFx._cyl(w * 0.215, w * 0.07)
		AbilityFx._mesh(body, ring, steel, Vector3(0, 0, w * (0.35 + 0.17 * i)), along)
	var tip := AbilityFx._cyl(w * 0.18, w * 0.4)
	tip.top_radius = 0.01
	AbilityFx._mesh(body, tip, hot, Vector3(0, 0, w * 1.22), along)


## The bolt stands in what it hit, still smoking.
func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	if rec.ground != "bolt_hole":
		return
	var way := Vector3(1, 0, 0)
	if AbilityFx._ok(src) and Game.flat_dist(src.global_position, u.global_position) > 0.1:
		way = (u.global_position - src.global_position) * Vector3(1, 0, 1)
	way = (way.normalized() + Vector3(0, -0.35, 0)).normalized()
	var body := Node3D.new()
	root.add_child(body)
	body.basis = Basis.looking_at(-way, Vector3.UP)
	_bolt(body, 0.62 * sc, DarkRelay.hull_mat(STEEL.lightened(0.25)), DarkRelay.hull_mat(PAINT), DarkRelay.glow_mat(Color("FFD27A"), 2.6))
	body.position = -way * 1.1 * sc
	var tw := body.create_tween()
	tw.tween_property(body, "position", -way * 0.45 * sc, 0.06)
	tw.tween_interval(0.4)
	tw.tween_property(body, "scale", Vector3.ONE * 0.01, 0.2).set_ease(Tween.EASE_IN)
	_weld(root, -way * 0.35 * sc, 1.2, 16)
	TossFx.fling(root, TossFx.shard(), STEEL, Color("FFB040"), 7, Vector3.ZERO, {"out": 3.2, "up": 3.2, "size": 0.18, "aim": way * Vector3(1, 0, 1), "heat": 0.9, "deck": 0.05})


## The clamp's two jaws, wide open, reaching along +Z.
func _jaws(node: Node3D, sc: float) -> void:
	for s: float in [-1.0, 1.0]:
		var jaw := MeshInstance3D.new()
		jaw.mesh = _claw()
		jaw.material_override = DarkRelay.hull_mat(PAINT if s > 0.0 else PAINT.darkened(0.12))
		# Lying flat: the hook reaches forward and curls to the middle.
		jaw.basis = Basis(Vector3(s, 0, 0), Vector3(0, 0, 1), Vector3(0, -s, 0)).scaled(Vector3(1.25, 1.0, 1.55) * sc)
		jaw.position = Vector3(s * 0.75, 0, 0.3) * sc
		node.add_child(jaw)
		AbilityFx.particles(node, {"tex": "spark", "col": Color(1.8, 1.3, 0.5), "size": 0.07, "amount": 12, "life": 0.4,
			"dir": Vector3(s * 0.5, 0.5, -1), "spread": 20.0, "speed": 4.0, "gravity": Vector3(0, -9, 0), "pos": Vector3(s * 0.8, -0.4, 0.4), "world": true})


func dash(u, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(u)
	var lead := WakeFx.lead(u, 0.55 * sc)
	if lead != null:
		head(lead, rec, sc)
	WakeFx.behind(u, 0.9, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.4 if n % 2 == 0 else -0.4)
		_dust(root, [[side + Vector3(0, 0.2, 0), side * 2.5 + Vector3.UP * 0.8, 1.0, 0.0], [-side * 0.6 + Vector3(0, 0.2, 0), -side * 2.0 + Vector3.UP * 0.5, 0.8, 0.05]], 0.75, 0.55)
		FlameFx.light(root, WELD, [[-side, 0.4, 0.55, 0.0, (Vector3.UP - way).normalized()]], 0.35, Vector2.ZERO, false))
	return true


## The clamp snaps shut around everyone it caught.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	_claws(root, 9, r * 0.80, r * 0.78, 0.75)
	_dust(root, PuffFx.ring(14, r * 0.7, r * 0.7, 2.6, 0.9), 0.85, 0.55)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		_weld(root, Vector3(cos(a), 0.35, sin(a)) * Vector3(r * 0.6, 1, r * 0.6), 1.0, 9)
	TossFx.fling(root, TossFx.shard(), STEEL, Color("FFB040"), 12, Vector3(0, 0.25, 0), {"out": r * 1.7, "up": 4.0, "size": 0.2, "ring": r * 0.5, "heat": 0.7})


## Scaffold Wall and Dry Dock going up. The steel itself is the Construct's
## model; this is the crew welding it together.
func dress(thing, _root: Node3D, _rec: Dictionary) -> bool:
	if not thing is Construct or not thing.kind in ["wall", "ring"]:
		return false
	var crew := Crew.new()
	crew.kit = self
	crew.job = thing
	thing.add_child(crew)
	return false


## Follows one Construct: arcs run along it while it goes up, it lands in a
## roll of dust, and a dock keeps repairing until it comes down.
class Crew extends SkinKit.Trail:
	var kit
	var job
	var _spots: Array[Vector3] = []
	var _done := 0
	var _up := false
	var _motes: CPUParticles3D

	func _ready() -> void:
		if job.kind == "wall":
			var a: Vector3 = (job.a - job.global_position) * Vector3(1, 0, 1)
			var b: Vector3 = (job.b - job.global_position) * Vector3(1, 0, 1)
			var n := clampi(int(a.distance_to(b) / 1.2) + 1, 4, 8)
			for i in n:
				_spots.append(a.lerp(b, float(i) / (n - 1)) + Vector3(0, 1.7 if i % 2 == 0 else 0.6, 0))
		else:
			for i in 8:
				var at := TAU * i / 8.0
				_spots.append(Vector3(cos(at) * job.radius, 0.9, sin(at) * job.radius))
		# Someone who joins, or sees it, late finds it already standing. The
		# server sends those with no build time left.
		if job._time > job.delay + 0.1 or (job.visual_only and job.delay <= 0.0):
			_done = _spots.size()
			_up = true
			_repair()

	func _advance(_delta: float) -> void:
		var wait: float = maxf(job.delay, 0.05)
		while _done < _spots.size() and job._time >= wait * _done / _spots.size():
			_strike(_spots[_done])
			_done += 1
		if not _up and job._time >= job.delay:
			_up = true
			_raise()
			_repair()
		if _motes != null and job.time_left() < 1.0:
			_motes.emitting = false

	## Each arc cleans up after itself, and none shows through the fog.
	func _strike(at: Vector3) -> void:
		var here := global_position + at * Vector3(1, 0, 1)
		if not Game.viewer_sees_landing(job.team, here):
			return
		var spot := AbilityFx.spawn_root(here, 1.0)
		if spot != null:
			kit._weld(spot, Vector3(0, at.y, 0), 1.25, 16)

	func _raise() -> void:
		if not Game.viewer_sees_landing(job.team, global_position):
			return
		var root := AbilityFx.spawn_root(global_position, 1.4)
		if root == null:
			return
		if job.kind == "wall":
			var puffs := []
			var a: Vector3 = _spots[0] * Vector3(1, 0, 1)
			var b: Vector3 = _spots[-1] * Vector3(1, 0, 1)
			var side := (b - a).normalized().cross(Vector3.UP)
			for i in 16:
				var s := 1.0 if i % 2 == 0 else -1.0
				puffs.append([a.lerp(b, (i + 0.5) / 16.0) + side * s * 0.2 + Vector3(0, 0.2, 0), side * s * 2.6 + Vector3.UP * 0.7,
					0.9 + 0.5 * RiseFx.odd(i), 0.05 * RiseFx.odd(i * 3)])
			kit._dust(root, puffs, 0.9, 0.55)
			# The top rail is still hot.
			var rail := Basis(side, b - a, Vector3.UP)
			StrandFx.up(root, StrandFx.line(), WELD, [[Transform3D(rail, a + Vector3(0, 1.75, 0)), 0.0, 0.3]], 0.9)
			return
		var r: float = job.radius
		kit._dust(root, PuffFx.ring(24, r * 0.98, 1.3, 3.2, 1.0), 0.95, 0.55)
		var flat := Basis.from_scale(Vector3(r, 1, r))
		StrandFx.up(root, StrandFx.hoop(), WELD, [[Transform3D(flat, Vector3(0, 0.12, 0)), 0.0, 0.4], [Transform3D(flat, Vector3(0, 1.3, 0)), 0.05, 0.22]], 1.2)
		TossFx.fling(root, TossFx.shard(), STEEL, Color("FFB040"), 16, Vector3(0, 0.3, 0), {"out": 3.0, "up": 4.5, "size": 0.2, "ring": r * 0.95, "heat": 0.8})

	func _repair() -> void:
		if job.kind == "ring":
			_motes = kit._motes(self, job.radius * 0.9, 26, true)
