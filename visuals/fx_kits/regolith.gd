extends FxKit
## Regolith's effects: ground torn up by a mining rig. Boulders, spires of
## rock with raw ore in them, drill cuttings and a great deal of dust.

const ROCK := Color("6B5A4A")
const PALE := Color("C9B295")
## Raw ore: pale gold with its own light.
const ORE := Color("FFDC6A")
const ORE_DEEP := Color("9A6A18")
const DUST := [Color("6E5C48"), Color("D8C3A2")]
const STEEL := Color("6A6E78")
## The booster's burn.
const JET := ["D9620C", "FFB040", "FFF2C8"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/regolith.gdshader")
	grounds = ["ore_vein", "ram_track", "charge_pit", "ore_plate", "bore_hole"]
	motes = false


func _dust(root: Node3D, puffs: Array, life := 0.9, thick := 0.6) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick)


func _rocks(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.rock(), ROCK, PALE, pieces, life, 0.05)


func _ore(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, RiseFx.crystal(), ORE_DEEP, ORE, pieces, life, 0.9)


## Rocks thrown clear, bouncing once.
func _throw(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, RiseFx.rock(), ROCK.lightened(0.12), PALE, count, at, {"size": 0.24, "heat": 0.0, "out": 3.2, "up": 5.0, "gravity": 14.0, "life": 0.95, "rough": 0.95, "metal": 0.0}.merged(opts, true))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"ram_track":
			# The boosters light and blow the ground out from under him.
			FlameFx.light(root, JET, FlameFx.ring(5, 0.5 * sc, 0.8, 1.2 * sc), 0.45)
			_dust(root, PuffFx.ring(12, 0.7 * sc, 1.2, 3.4, 0.9))
			_throw(root, 6, Vector3(0, 0.2, 0))
		"charge_pit":
			_dust(root, PuffFx.ring(6, 0.5 * sc, 0.8, 1.6, 0.6), 0.6)
			_rocks(root, RiseFx.ring(5, 0.75 * sc, Vector3(0.4, 0.45, 0.4) * sc, 0.4), 0.5)
		"ore_plate":
			_dust(root, PuffFx.ring(9, 0.8 * sc, 0.9, 1.5, 1.2), 0.7)
			_throw(root, 6, Vector3(0, 0.3, 0), {"out": 1.8, "up": 4.5})
		"bore_hole":
			_dust(root, PuffFx.ring(14, 0.8 * sc, 1.4, 3.6, 1.1), 1.0)
			_rocks(root, RiseFx.ring(8, 0.95 * sc, Vector3(0.5, 0.85, 0.5) * sc, 0.55), 0.7)
			_throw(root, 9, Vector3(0, 0.3, 0))
		_:
			_ore(root, RiseFx.ring(7, 0.85 * sc, Vector3(0.36, 0.95, 0.36) * sc, 0.3), 0.8)
			_dust(root, PuffFx.ring(8, 0.8 * sc, 0.8, 1.4, 0.8), 0.7)


## The charge is buried: the ground humps and pebbles jump before it blows.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	if rec.ground != "charge_pit":
		return
	var r: float = area.radius
	var hump := RiseFx.ring(11, r * 0.62, Vector3(0.34, 0.26, 0.34), 0.3, 0.0, 0.8)
	for i in hump.size():
		hump[i][1] = area.delay * 0.6 * RiseFx.odd(i * 3)
	_rocks(tel, hump, area.delay + 0.2)
	_throw(tel, 14, Vector3(0, 0.05, 0), {"size": 0.1, "out": 0.6, "up": 3.0, "ring": r * 0.6, "life": area.delay + 0.25})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	match rec.ground:
		"charge_pit":
			# The blast heaves the bedrock up in broken teeth round a hot pit.
			_rocks(root, RiseFx.ring(7, r * 0.42, Vector3(r * 0.27, r * 0.5, r * 0.27), 0.4), 0.85)
			_rocks(root, RiseFx.ring(13, r * 0.78, Vector3(r * 0.24, r * 0.4, r * 0.24), 0.65, 0.05), 0.9)
			_ore(root, RiseFx.ring(8, r * 0.60, Vector3(r * 0.13, r * 0.42, r * 0.13), 0.5, 0.04, 0.6, 0.4), 0.85)
			FlameFx.light(root, JET, FlameFx.ring(4, r * 0.15, r * 0.4, r * 0.75), 0.4)
			_dust(root, PuffFx.ring(18, r * 0.65, r * 0.6, r * 1.3, 1.4), 1.0)
			_dust(root, [[Vector3(0, 0.4, 0), Vector3(0.4, 5.0, -0.5), r * 0.7, 0.0], [Vector3(0.3, 0.3, -0.2), Vector3(1.2, 3.6, -0.8), r * 0.6, 0.03],
				[Vector3(-0.3, 0.3, -0.1), Vector3(-1.4, 4.0, -0.4), r * 0.6, 0.02]], 0.9, 0.55)
			_throw(root, 18, Vector3(0, 0.4, 0), {"out": r * 1.5, "up": 7.0, "size": 0.3, "ring": r * 0.35})
		"bore_hole":
			_bore(root, r)
		_:
			# Ram Boost's stop: a shoved-up bow of slabs.
			_rocks(root, RiseFx.ring(11, r * 0.74, Vector3(r * 0.32, r * 0.34, r * 0.3), 0.7), 0.75)
			_dust(root, PuffFx.ring(16, r * 0.6, r * 0.7, r * 1.8, 1.0), 0.95)
			_throw(root, 12, Vector3(0, 0.3, 0), {"out": r * 2.0, "up": 4.5})


## Core Drill: the bit goes in and rock spires screw up out of the deck.
func _bore(root: Node3D, r: float) -> void:
	var drill := _drill(1.0)
	root.add_child(drill)
	drill.scale = Vector3.ONE * r * 0.42
	# Straight down, just behind whoever it hit.
	drill.basis = Basis(Vector3.RIGHT, PI / 2.0).scaled(drill.scale)
	drill.position = Vector3(0, r * 0.75, -r * 0.16)
	var tw := drill.create_tween()
	tw.tween_property(drill, "position:y", r * 0.2, 0.12).set_ease(Tween.EASE_IN)
	tw.tween_property(drill, "position:y", -r * 0.05, 0.55)
	tw.tween_property(drill, "position:y", -r * 0.9, 0.25).set_ease(Tween.EASE_IN)
	var spires := []
	var ore := []
	for i in 26:
		# Two arms winding outward.
		var u := (i / 2) / 12.0
		var a := PI * (i % 2) + u * 3.6
		var here := Vector3(sin(a), 0, cos(a)) * r * (0.32 + 0.56 * u)
		var near := maxf(cos(a), 0.0)
		var tip := Basis(Vector3.UP, a + 0.9) * Basis(Vector3.RIGHT, 0.5 * (1.0 - 0.8 * near))
		var tall := r * (0.40 - 0.14 * u) * (0.8 + 0.45 * RiseFx.odd(i)) * (1.0 - 0.3 * near)
		if i % 4 >= 2:
			ore.append([Transform3D(tip * Basis.from_scale(Vector3(r * 0.10, tall * 1.1, r * 0.10)), here * 1.06), 0.02 + 0.16 * u])
		spires.append([Transform3D(tip * Basis.from_scale(Vector3(r * 0.2, tall, r * 0.2)), here), 0.16 * u])
	_rocks(root, spires, 1.15)
	_ore(root, ore, 1.1)
	_dust(root, PuffFx.ring(20, r * 0.75, r * 0.5, r * 1.1, 1.3, 0.04), 1.1)
	_throw(root, 20, Vector3(0, 0.4, 0), {"out": r * 1.3, "up": 7.5, "size": 0.32, "ring": r * 0.35})
	AbilityFx.particles(root, {"tex": "spark", "col": Color(1.8, 1.2, 0.4), "size": 0.09, "amount": 34, "life": 0.6,
		"ring": [0.1, r * 0.2], "dir": Vector3.UP, "spread": 55.0, "speed": 7.5, "gravity": Vector3(0, -13, 0), "pos": Vector3(0, 0.3, -r * 0.16), "once": true})


## Plating of raw rock and ore turns around him while the shield holds.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var ring := Node3D.new()
	root.add_child(ring)
	var deep: bool = rec.ground == "ore_plate"
	var rocks := []
	var ore := []
	for i in 8:
		var a := TAU * i / 8.0
		var at := Vector3(sin(a), 0, cos(a)) * 1.0 * sc + Vector3(0, (0.45 + 0.4 * (i % 2)) * sc, 0)
		var way := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.25)
		if i % 2 == 0 or deep:
			rocks.append([Transform3D(way * Basis.from_scale(Vector3(0.36, 0.42, 0.22) * sc), at), 0.03 * i])
		if i % 2 == 1 or not deep:
			ore.append([Transform3D(way * Basis.from_scale(Vector3(0.17, 0.5, 0.17) * sc), at + Vector3(0, 0.1, 0)), 0.03 * i])
	_rocks(ring, rocks, life)
	_ore(ring, ore, life)
	var tw := ring.create_tween().set_loops()
	tw.tween_property(ring, "rotation:y", TAU, 5.0).from(0.0)


func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	_ore(root, RiseFx.ring(6, 0.85 * sc, Vector3(0.3, 0.7, 0.3) * sc, 0.3), 0.7)
	_dust(root, PuffFx.ring(6, 0.8 * sc, 0.7, 1.2, 0.6), 0.6)
	return false


func hit(root: Node3D, rec: Dictionary, _sc: float, _u, _src) -> void:
	if rec.ground in ["ram_track", "bore_hole"]:
		_throw(root, 6, Vector3.ZERO, {"size": 0.18, "up": 3.0, "deck": 0.05})


## The rig's drill: a fluted cone, point along +Z, `w` wide.
func _drill(w: float) -> Node3D:
	var out := Node3D.new()
	var spin := Node3D.new()
	out.add_child(spin)
	var steel := DarkRelay.hull_mat(STEEL)
	var edge := DarkRelay.hull_mat(Color("E2A92B"))
	var hot := DarkRelay.glow_mat(Color("FFB45A"), 2.0)
	var along := Vector3(90, 0, 0)
	for i in 5:
		# Stepped rings from the collar to the point.
		var u := i / 5.0
		var ring := AbilityFx._cyl(w * 0.5 * (1.0 - u), w * 0.3)
		ring.top_radius = w * 0.5 * (1.0 - u - 0.24) if i < 4 else 0.01
		ring.radial_segments = 9
		AbilityFx._mesh(spin, ring, steel, Vector3(0, 0, w * (0.15 + 0.3 * i)), along)
	for i in 14:
		# Two cutting flutes wind down it.
		var u := (i / 2) / 7.0
		var a := PI * (i % 2) + u * 5.0
		var tooth := AbilityFx._box(Vector3(0.24, 0.12, 0.2) * w)
		var at := Vector3(cos(a), sin(a), 0) * w * 0.5 * (1.0 - u * 0.92) + Vector3(0, 0, w * (0.05 + 1.3 * u))
		AbilityFx._mesh(spin, tooth, edge if i > 3 else hot, at, Vector3(0, 0, rad_to_deg(a)))
	var tw := spin.create_tween().set_loops()
	tw.tween_property(spin, "rotation:z", TAU, 0.22).from(0.0)
	return out


func dash(u, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(u)
	var deep: bool = rec.ground == "bore_hole"
	var lead := WakeFx.lead(u, 0.75 * sc)
	if lead != null:
		if deep:
			var drill := _drill(1.25 * sc)
			drill.position = Vector3(0, 0, 0.55 * sc)
			lead.add_child(drill)
			AbilityFx.particles(lead, {"tex": "spark", "col": Color(1.8, 1.2, 0.4), "size": 0.08, "amount": 26, "life": 0.4,
				"dir": Vector3(0, 0.5, -1), "spread": 40.0, "speed": 6.0, "gravity": Vector3(0, -10, 0), "pos": Vector3(0, 0, 1.4 * sc), "world": true})
		FlameFx.light(lead, JET, [[Vector3(0.32, 0.2, -0.5) * sc, 0.75 * sc, 2.0 * sc, -0.3, Vector3(0, 0.08, -1).normalized()],
			[Vector3(-0.32, 0.2, -0.5) * sc, 0.75 * sc, 2.0 * sc, -0.3, Vector3(0, 0.08, -1).normalized()]], 60.0, false)
	WakeFx.behind(u, 1.0, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var s := 1.0 if n % 2 == 0 else -1.0
		_dust(root, [[side * s * 0.4 + Vector3(0, 0.2, 0), side * s * 2.4 + Vector3.UP * 1.2, 1.2, 0.0], [-side * s * 0.4 + Vector3(0, 0.2, 0), -side * s * 2.0 + Vector3.UP * 0.7, 1.0, 0.05]], 0.9)
		var ridge := []
		for k: float in [-1.0, 1.0]:
			var big := (0.55 if deep else 0.36) * (0.8 + 0.5 * RiseFx.odd(n * 2 + int(k)))
			var tip := Basis(way, -k * 0.6)
			ridge.append([Transform3D(tip * Basis.from_scale(Vector3(0.4, big, 0.45)), side * k * (0.6 if deep else 0.5) + way * 0.2 * k), 0.03])
		_rocks(root, ridge, 0.7)
		if n % 2 == 0:
			_throw(root, 3, Vector3(0, 0.2, 0), {"size": 0.16, "up": 4.0, "out": 2.0}))
	return true
