extends FxKit
## Ferrite's effects: boulders of rust-red ore, and iron filings that bristle
## into spikes wherever his magnet points.

## Outer glow, body and heart of his magnet's field.
const FIELD := ["8A5A10", "F2B93C", "FFF3CC"]
const POLE := ["A02C70", "FF7CC4", "FFEAF6"]
const ORE := Color("96563A")
const IRON := Color("34373F")
const GOLD := Color("FFC654")
const DUST := [Color("5C4030"), Color("C79A72")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/ferrite.gdshader")
	grounds = ["ore_vein", "lodestone", "polarity", "rail", "iron_slam"]
	shapes = ["ore"]


## Iron filings standing up into spikes.
static func _bristle(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, OrbitFx.spike(), IRON, GOLD, pieces, life, 0.7, 0.62)


## Ore breaking up around `at`.
static func _shatter(root: Node3D, at: Vector3, count: int, size: float, out: float, up: float, deck := 0.05) -> void:
	TossFx.fling(root, OrbitFx.rock(1), ORE, GOLD, count, at, {"out": out, "up": up, "ring": 0.25, "size": size, "life": 0.8, "heat": 0.14, "metal": 0.0, "rough": 0.75, "deck": deck})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"lodestone":
			# He tears the ore up out of the deck.
			RiseFx.up(root, RiseFx.slab(), ORE, GOLD, RiseFx.ring(7, 0.75 * sc, Vector3(0.5, 0.55, 0.6) * sc, 0.6), 0.5, 0.5, 0.86)
			_shatter(root, Vector3(0, 0.5, 0), 9, 0.26 * sc, 2.2, 4.0)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(8, 0.6 * sc, 0.75 * sc, 1.6, 0.5), 0.6, 0.4)
		"polarity":
			StrandFx.up(root, StrandFx.hoop(), POLE, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.5 * sc), Vector3(0, 1.0 * sc, 0)), 0.0, 0.34]], 0.4, {"swell": Vector2(0.3, 1.0), "taper": 0.0})
			_bristle(root, RiseFx.ring(9, 1.0 * sc, Vector3(0.34, 0.7, 0.34) * sc, 0.55), 0.6)
		"rail":
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(8, 0.5 * sc, 0.8 * sc, 1.8, 0.5), 0.6, 0.42)
			_bristle(root, RiseFx.ring(7, 0.7 * sc, Vector3(0.28, 0.55, 0.28) * sc, 0.7), 0.4)
		"iron_slam":
			# Every filing round him leaps up as the magnet swings.
			OrbitFx.hang(root, OrbitFx.rock(0), ORE, GOLD, OrbitFx.ring(10, 1.2 * sc, 1.2 * sc, Vector3.ONE * 0.3 * sc, 0.0, 0.8, 0.5), 0.55,
				{"spin": 3.5, "from_y": -1.1, "to_r": 0.6, "to_y": -1.1, "tumble": 5.0, "glow": 0.7, "leave": 0.2})
			_bristle(root, RiseFx.ring(10, 0.85 * sc, Vector3(0.34, 0.9, 0.34) * sc, 0.4), 0.6)
		_:
			_bristle(root, RiseFx.ring(8, 0.85 * sc, Vector3(0.3, 0.65, 0.3) * sc, 0.3), 0.6)


## Polarity Shield: a coat of iron quills all round him, held by the magnet
## for as long as he slows whoever hits him, even once the shield is spent.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "polarity":
		return
	var sc := AbilityFx._scale(u)
	var coat := OrbitFx.wear(u, "PolarityShield", maxf(float(ev.get("dur", 3.0)), 0.3))
	coat.on_break = func(at: Node3D) -> void:
		TossFx.fling(at, OrbitFx.spike(), IRON, GOLD, 18, Vector3(0, 0.9 * sc, 0), {"out": 3.2, "up": 2.6, "ring": 0.7 * sc, "size": 0.4 * sc, "life": 0.6, "heat": 0.6, "metal": 0.5})
	var look := {"spin": 0.7, "enter": 0.22, "from_r": 2.6, "from_y": -0.3, "bob": 0.04, "glow": 0.8, "trim": 0.62, "metal": 0.5, "rough": 0.35, "near": 0.6}
	var quill := Vector3(0.24, 0.85, 0.24) * sc
	OrbitFx.hang(coat, OrbitFx.spike(), IRON, GOLD, OrbitFx.ring(11, 0.72 * sc, 0.5 * sc, quill, 0.0, 0.3, 0.06), 600.0, look.merged({"lean": 1.45}))
	OrbitFx.hang(coat, OrbitFx.spike(), IRON, GOLD, OrbitFx.ring(9, 0.7 * sc, 1.1 * sc, quill, 0.06, 0.3, 0.06, 0.3), 600.0, look.merged({"lean": 1.05, "spin": -0.7}, true))
	OrbitFx.hang(coat, OrbitFx.spike(), IRON, GOLD, OrbitFx.ring(6, 0.5 * sc, 1.65 * sc, quill * 0.85, 0.12, 0.3, 0.05), 600.0, look.merged({"lean": 0.55}, true))
	# From one pole of the magnet to the other and back.
	StrandFx.up(coat, StrandFx.hoop(), POLE, [[Transform3D(Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3.ONE * 1.15 * sc), Vector3(0, 0.95 * sc, 0)), 0.1, 0.16]], 600.0,
		{"taper": 0.0, "beads": 3.0, "bead_speed": 1.4, "spin": 1.0})


func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	# Slam: loose iron on the deck stirs and leans, all the way to the rim.
	var r: float = area.radius
	var wait: float = area.delay
	var bits := []
	for ring: Array in [[8, 0.34], [13, 0.64], [17, 0.9]]:
		for p: Array in RiseFx.ring(ring[0], r * ring[1], Vector3(0.26, 0.36, 0.26), 0.4, wait * 0.5 * ring[1], 0.5, ring[1]):
			bits.append(p)
	_bristle(tel, bits, wait + 0.1)


func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	# The stamp: ore bursts up under him and a wave of iron runs out to the rim.
	var r: float = area.radius
	RiseFx.up(root, RiseFx.slab(), ORE, GOLD, RiseFx.ring(9, 1.5, Vector3(0.95, 1.05, 0.95), 0.6), 0.75, 0.5, 0.86)
	_bristle(root, RiseFx.ring(11, r * 0.36, Vector3(0.8, 1.7, 0.8), 0.55, 0.05), 0.55)
	_bristle(root, RiseFx.ring(15, r * 0.62, Vector3(0.75, 1.4, 0.75), 0.6, 0.13), 0.5)
	_bristle(root, RiseFx.ring(20, r * 0.86, Vector3(0.62, 1.0, 0.62), 0.65, 0.21), 0.5)
	_shatter(root, Vector3(0, 0.5, 0), 16, 0.42, 5.5, 6.5)
	StrandFx.up(root, StrandFx.hoop(), FIELD, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.94), Vector3(0, 0.3, 0)), 0.0, 0.55]], 0.5, {"swell": Vector2(0.1, 1.0), "taper": 0.0})
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(14, 1.5, 2.1, r * 1.5, 0.8), 0.9, 0.45)


## The ore: one boulder with its chips caught round it, shedding dust.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	OrbitFx.hang(node, OrbitFx.rock(0), ORE, GOLD, [[0.0, 0.0, 0.0, Vector3(1.25, 1.1, 1.35) * w, 0.0]], 60.0, {"enter": 0.04, "from_y": 0.0, "tumble": 9.0, "bob": 0.0, "glow": 0.7, "near": 1.0})
	OrbitFx.hang(node, OrbitFx.rock(2), ORE, GOLD, OrbitFx.ring(6, w * 0.95, 0.0, Vector3.ONE * w * 0.3, 0.0, 0.8, w * 0.4), 60.0, {"enter": 0.08, "from_y": 0.0, "spin": 8.0, "tumble": 6.0, "bob": 0.0, "glow": 0.7})
	StrandFx.up(node, StrandFx.hoop(), FIELD, [[Transform3D(Basis(Vector3.RIGHT, 1.2) * Basis.from_scale(Vector3.ONE * w * 1.05), Vector3.ZERO), 0.0, w * 0.3]], 600.0, {"taper": 0.0, "beads": 2.0, "bead_speed": 3.0})
	AbilityFx.particles(node, {"tex": "smoke", "col": Color(DUST[1], 0.55), "add": false, "size": 0.34, "grow": 1.8, "amount": 18, "life": 0.5, "speed": 0.4, "spread": 180.0, "sphere": w * 0.3, "world": true})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var feet := Vector3(0, -1.0 * sc, 0)
	match rec.ground:
		"lodestone":
			_shatter(root, Vector3.ZERO, 14, 0.36, 3.2, 3.6, -1.0 * sc)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(8, 0.3, 0.8, 2.0, 0.8), 0.6, 0.45)
		"iron_slam":
			# Only the magnetized are held: spikes close over their feet.
			var cage := RiseFx.ring(9, 0.85 * sc, Vector3(0.42, 1.25, 0.42) * sc, -0.42, 0.0, 0.25)
			for p: Array in cage:
				p[0].origin += feet
			_bristle(root, cage, 1.05)
			StrandFx.up(root, StrandFx.hoop(), POLE, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.4 * sc), Vector3(0, -0.3 * sc, 0)), 0.0, 0.3]], 0.35, {"swell": Vector2(1.0, 0.35), "taper": 0.0})
		"rail":
			_shatter(root, feet + Vector3(0, 0.3, 0), 8, 0.26, 3.0, 3.0, -1.0 * sc)


## His abilities magnetize: filings snap onto the enemy's legs. Polarity
## Shield's repel: quills shoot off him at whoever struck him.
func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	match str(ev.get("pe", "")):
		"magnetized":
			OrbitFx.hang(root, OrbitFx.spike(), IRON, GOLD, OrbitFx.ring(9, 0.5 * sc, 0.35 * sc, Vector3(0.18, 0.42, 0.18) * sc, 0.0, 0.7, 0.25), 0.5,
				{"spin": 1.0, "enter": 0.14, "from_r": 2.6, "from_y": 0.3, "to_y": 0.0, "to_r": 0.8, "lean": -1.2, "trim": 0.62, "glow": 0.7, "metal": 0.5, "rough": 0.35})
			return true
		"repel":
			StrandFx.cord(u, target, 0.3, POLE, [], 0.34)
			var way: Vector3 = target.global_position - u.global_position
			way.y = 0.0
			TossFx.fling(root, OrbitFx.spike(), IRON, GOLD, 9, -way.normalized() * minf(way.length(), 1.6) + Vector3(0, 0.9, 0),
				{"aim": way.normalized(), "out": 7.0, "up": 1.2, "size": 0.4, "life": 0.4, "heat": 0.8, "metal": 0.5})
			return true
	return false


## Rail Slide: iron rises into a pair of rails under him as he goes, and sparks
## fly off his feet.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "rail":
		return false
	var line := Rails.new()
	line.target = u
	AbilityFx.spawn_into_world(line, Vector3(u.global_position.x, 0, u.global_position.z))
	return true


## A yard of track along Z: two rails on two ties.
static func track() -> ArrayMesh:
	return OrbitFx._made("track", func(st: SurfaceTool) -> void:
		for part: Array in [[Vector3(0.09, 0.45, 1.04), Vector3(-0.36, 0.775, 0)], [Vector3(0.09, 0.45, 1.04), Vector3(0.36, 0.775, 0)],
				[Vector3(1.05, 0.5, 0.16), Vector3(0, 0.25, -0.25)], [Vector3(1.05, 0.5, 0.16), Vector3(0, 0.25, 0.25)]]:
			var bar := BoxMesh.new()
			bar.size = part[0]
			st.append_from(bar, 0, Transform3D(Basis.IDENTITY, part[1])))


class Rails extends SkinKit.Trail:
	const STEP := 0.6
	var target
	var _last := Vector3.INF
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0
	var _sparks: CPUParticles3D

	func _ready() -> void:
		_sparks = AbilityFx.particles(self, {"tex": "spark", "col": Color(2.0, 1.4, 0.6), "size": 0.07, "amount": 30, "life": 0.35, "dir": Vector3.UP, "spread": 60.0,
			"speed": 4.0, "gravity": Vector3(0, -11, 0), "sphere": 0.3, "world": true})
		_sparks.emitting = false

	func _advance(delta: float) -> void:
		_t += delta
		if not is_instance_valid(target) or not target.is_inside_tree() or _t > 1.6 or (_dash_watch.over(target, _t)):
			_sparks.emitting = false
			if _t < 100.0:
				_t = 100.0
				get_tree().create_timer(0.5, false).timeout.connect(queue_free)
			return
		var here := Vector3(target.global_position.x, 0, target.global_position.z)
		visible = AbilityFx.viewer_sees(target)
		_sparks.emitting = visible
		global_position = here + Vector3(0, 0.15, 0)
		# Out of sight, or moved there in one go: no rails across the gap.
		if not visible or _last == Vector3.INF or here.distance_to(_last) > 3.0:
			_last = here
		var way := here - _last
		while way.length() >= STEP:
			var next := _last + way.normalized() * STEP
			_lay((_last + next) * 0.5, way.normalized())
			_last = next
			way = here - _last

	func _lay(at: Vector3, way: Vector3) -> void:
		if not Game.viewer_sees_landing(int(target.get("team")), at):
			return
		var root := AbilityFx.spawn_root(at, 1.0)
		if root == null:
			return
		var face := Basis(Vector3.UP, atan2(way.x, way.z))
		RiseFx.up(root, AbilityFx.FERRITE.track(), Color("4A4D57"), Color("FFC654"), [[Transform3D(face * Basis.from_scale(Vector3(1.35, 0.34, STEP)), Vector3.ZERO), 0.0]], 0.75, 0.8, 0.86)
		var bits := []
		for side in [-1.0, 1.0]:
			bits.append([Transform3D(face * Basis(Vector3.BACK, -0.7 * side) * Basis.from_scale(Vector3(0.24, 0.42, 0.24)), face * Vector3(0.75 * side, 0, 0.15 * side)), 0.02])
		RiseFx.up(root, OrbitFx.spike(), Color("34373F"), Color("FFC654"), bits, 0.6, 0.7, 0.62)
