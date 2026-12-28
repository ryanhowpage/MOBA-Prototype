extends FxKit
## Roche's effects: a broken moon and the tides it pulls. Pale rock circles and
## cracks, water rises and rolls in, and what he takes flows back along a line.

## Deep water, lit water and foam; also the glow of a line of it.
const TIDE := ["1F5F5C", "8FD8CE", "F6FFFD"]
const STONE := Color("C3C8C4")
const SHADE := Color("7F8A88")
const DUST := ["5E6A69", "DCE6E3"]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/roche.gdshader")
	grounds = ["tithe", "fracture", "swell", "bind", "limit"]
	shapes = ["moonshard"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.key:
		"roche:Q":
			TossFx.fling(root, BeltFx.rock(), STONE, Color(TIDE[1]), 7, Vector3(0, 0.6, 0), {"out": 2.2, "up": 4.0, "size": 0.2, "life": 0.6, "heat": 0.3, "metal": 0.0})
			RiseFx.up(root, RiseFx.slab(), SHADE, Color(TIDE[1]), RiseFx.ring(5, 0.75 * sc, Vector3(0.35, 0.4, 0.5), 0.6, 0.0, 0.7), 0.5, 0.5, 0.85)
		"roche:W":
			_rocks(root, 7, 0.95 * sc, 0.7, {"speed": 6.0, "from": 0.4, "to": 1.4, "size": 0.2, "high_at": 0.9 * sc})
		"roche:E":
			# Reaches out: rock and water gather into his hand.
			_rocks(root, 9, 0.9 * sc, 0.55, {"speed": 7.0, "from": 2.4, "to": 0.3, "open": 0.3, "size": 0.2, "high_at": 1.1 * sc})
		"roche:R":
			_rocks(root, 12, 1.3 * sc, 0.9, {"speed": 4.0, "from": 0.4, "to": 2.2, "size": 0.32, "high_at": 1.5 * sc, "rough_y": 0.6})
			StrandFx.up(root, StrandFx.helix(1.6, 0.5), TIDE, _pair(1.0 * sc, 2.6 * sc), 0.8, {"spin": 5.0, "draw_time": 0.3, "wriggle": 0.05})
		"passive:roche", "passive:roche/steal":
			_rocks(root, 5, 0.75 * sc, 0.6, {"speed": 5.0, "from": 1.8, "to": 0.6, "size": 0.15, "high_at": 1.0 * sc})
			StrandFx.up(root, StrandFx.hoop(), TIDE, [[_flat(1.3 * sc, 0.12), 0.0, 0.3]], 0.5, {"swell": Vector2(1.0, 0.3), "taper": 0.0, "wisp": 0.5})
		_:
			_rocks(root, 4, 0.7 * sc, 0.45, {"speed": 6.0, "from": 0.5, "to": 1.3, "size": 0.14, "high_at": 1.0 * sc})


## Turn the Tide: a wave folds in around the ally and stays as a ring of water.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.key == "roche:R":
		# Stepping into Roche Limit washes an ally clean.
		TideFx.wave(root, TIDE, 0.4 * sc, 1.3 * sc, 0.8 * sc, 0.6)
		return true
	if rec.key != "roche:W":
		return false
	TideFx.wave(root, TIDE, 2.4 * sc, 0.95 * sc, 1.15 * sc, 0.75, {"curl": 0.9, "swirl": 1.5, "thick": 0.7})
	var kit = src.get("abilities") if AbilityFx._ok(src) else null
	var secs := clampf(kit.W.duration, 0.8, 4.0) if kit is Dictionary and kit.get("W") != null else 2.5
	var on := OrbitFx.wear(u, "RocheShield", secs, true)
	if on != null:
		StrandFx.up(on, StrandFx.helix(1.3, 0.9), TIDE, [[_tall(0.95 * sc, 1.9 * sc, 0.0), 0.35, 0.42], [_tall(0.95 * sc, 1.9 * sc, TAU / 3.0), 0.42, 0.36], [_tall(0.95 * sc, 1.9 * sc, TAU / 1.5), 0.49, 0.42]], secs - 0.4,
				{"spin": 2.6, "wriggle": 0.06, "wisp": 0.35, "strength": 0.9})
		_rocks(on, 8, 1.05 * sc, secs, {"speed": 2.2, "from": 2.2, "open": 0.5, "size": 0.2, "high_at": 0.55 * sc, "tilt": 0.25})
	if u != src and AbilityFx._ok(src):
		StrandFx.cord(src, u, 0.6, TIDE, [], 0.5)
	return true


## Tidal Tithe pays out along a stream; a shield Roche Limit breaks goes to
## pieces on whoever wore it.
func struck(_ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(target)
	if rec.key == "passive:roche/shatter":
		TossFx.fling(root, RiseFx.crystal(), Color("DDF5F1"), Color(TIDE[1]), 15, Vector3(0, 1.0 * sc, 0), {"ring": 0.55, "out": 4.0, "up": 3.8, "size": 0.32, "life": 0.7, "heat": 0.7, "metal": 0.0, "rough": 0.15})
		StrandFx.up(root, StrandFx.hoop(), TIDE, [[_flat(1.5 * sc, 1.0 * sc), 0.0, 0.35]], 0.35, {"swell": Vector2(0.4, 1.0), "taper": 0.0})
		return true
	StrandFx.cord(u, target, 0.55, TIDE, [], 0.34)
	StrandFx.up(root, StrandFx.helix(1.1, 0.5), TIDE, _pair(0.75 * sc, 1.9 * sc), 0.65, {"spin": 4.0, "draw_time": 0.25, "wisp": 0.3})
	return true


## A splinter of the broken moon, its cracks still lit, and the ground splitting
## under it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var rock := DarkRelay.hull_mat(STONE)
	rock.roughness = 0.95
	var way := Basis(Vector3.UP, PI / 2.0)
	for p in [[Vector3(0, 0, 0.15), Vector3(w * 3.0, w * 1.5, w * 1.5), 0.0], [Vector3(w * 0.42, 0.05, -w * 0.7), Vector3(w * 1.7, w, w), 0.25],
			[Vector3(-w * 0.42, -0.04, -w * 0.6), Vector3(w * 1.8, w, w), -0.25]]:
		var mi := AbilityFx._mesh(node, TossFx.shard(), rock, p[0], Vector3.ZERO)
		mi.basis = Basis(Vector3.UP, p[2]) * way * Basis.from_scale(p[1])
	# Light in the gaps between the pieces.
	var back := Basis(Vector3.RIGHT, -PI / 2.0)
	StrandFx.up(node, StrandFx.line(), TIDE, [[Transform3D(back * Basis.from_scale(Vector3(1, w * 4.4, 1)), Vector3(w * 0.2, 0.06, w * 1.1)), 0.0, w * 0.75],
			[Transform3D(back * Basis.from_scale(Vector3(1, w * 3.8, 1)), Vector3(-w * 0.2, 0.04, w * 0.9)), 0.0, w * 0.6]], 60.0, {"wriggle": 0.05})
	StrandFx.up(node, StrandFx.helix(2.0, 1.4), TIDE, [[Transform3D(back * Basis.from_scale(Vector3(w * 0.5, w * 3.6, w * 0.5)), Vector3(0, 0, w * 0.4)), 0.0, w * 0.4]], 60.0, {"spin": 14.0, "wisp": 0.5})
	PathFx.behind(node, 0.75, func(root: Node3D, path: Vector3, n: int) -> void:
		var side := path.normalized().cross(Vector3.UP)
		var turn := atan2(path.x, path.z)
		var plates := []
		for s in [-1.0, 1.0]:
			# Plates of deck tip up and away from the crack.
			var big := 0.42 + 0.3 * RiseFx.odd(n * 2 + int(s))
			plates.append([Transform3D(Basis(path.normalized(), -0.75 * s) * Basis(Vector3.UP, turn + PI / 2.0 + 0.3 * s) * Basis.from_scale(Vector3(0.75, big, 0.8)), side * 0.2 * s + path * 0.15 * s), 0.02])
		RiseFx.up(root, RiseFx.slab(), SHADE, Color(TIDE[1]), plates, 0.6, 0.6, 0.84)
		StrandFx.up(root, StrandFx.line(), TIDE, [[Transform3D(Basis(Quaternion(Vector3.UP, path.normalized())) * Basis.from_scale(Vector3(1, path.length() * 1.5, 1)), -path * 0.75 + Vector3(0, 0.08, 0)), 0.0, 0.4]], 0.5, {"taper": 0.0, "wriggle": 0.08}), 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key == "roche:Q":
		TossFx.fling(root, BeltFx.rock(), STONE, Color(TIDE[1]), 13, Vector3.ZERO, {"out": 3.6, "up": 4.2, "size": 0.26, "life": 0.8, "heat": 0.35, "metal": 0.0, "deck": -0.95 * sc})
		PuffFx.burst(root, Color(DUST[0]), Color(DUST[1]), PuffFx.ring(8, 0.3, 0.75, 2.6, 0.8), 0.6, 0.45)
		StrandFx.up(root, StrandFx.hoop(), TIDE, [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * 1.3 * sc), Vector3.ZERO), 0.0, 0.35]], 0.35, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


## Tidebind: a rope of tide between them, and moon rock that holds the target.
func tether(line, rec: Dictionary) -> bool:
	if rec.key != "passive:roche/tether":
		return false
	# By id: a callback that holds the line itself logs an error once it is gone.
	var id: int = line.get_instance_id()
	var held := func() -> bool: return is_instance_id_valid(id) and not instance_from_id(id).is_queued_for_deletion()
	for i in 2:
		var c := StrandFx.cord(line.caster, line.shot, line.remaining + 0.2, TIDE, [], 0.55 - 0.2 * i)
		if c == null:
			continue
		c.held = held
		c.sag = 0.22 - 0.44 * i
		for l in c.lines:
			l.mat.set_shader_parameter("wriggle", 0.12)
			# What he drains runs back to him.
			l.mat.set_shader_parameter("bead_speed", -2.4)
	var on := AbilityFx.attach_root(line.shot, line.remaining + 0.3)
	if on != null:
		var bind := Bind.new()
		bind.held = held
		on.add_child(bind)
		var sc := AbilityFx._scale(line.shot)
		bind.rocks = _rocks(bind, 9, 0.95 * sc, line.remaining + 0.2, {"speed": 3.4, "from": 2.2, "size": 0.24, "high_at": 0.95 * sc, "tilt": 0.35, "rough_y": 0.12})
		bind.hoop = StrandFx.up(bind, StrandFx.hoop(), TIDE, [[Transform3D(Basis(Vector3.RIGHT, 0.35) * Basis.from_scale(Vector3.ONE * 0.95 * sc), Vector3(0, 0.95 * sc, 0)), 0.1, 0.26]], line.remaining + 0.2,
				{"beads": 3.0, "bead_speed": 1.4, "taper": 0.0})
	return true


## Roche Limit: the tide rolls in from the edge, and a moon torn to pieces
## circles the field until it ends.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var secs := maxf(field.ability.delay + field.ability.duration, 0.5)
	TideFx.wave(zone, TIDE, r * 0.95, 1.2, 1.7, 0.85, {"curl": 1.0, "swirl": 0.8})
	_rocks(zone, 24, r * 0.84, secs, {"speed": 0.42, "from": 0.15, "open": 0.6, "size": 0.72, "high_at": 0.6, "rough_y": 0.35, "rough_r": r * 0.06, "spin": 0.7, "shut": 0.4})
	_rocks(zone, 30, r * 0.72, secs, {"speed": 0.6, "from": 0.15, "open": 0.7, "size": 0.22, "high_at": 0.5, "rough_y": 0.4, "rough_r": r * 0.12, "turn": 0.7, "shut": 0.4})
	# Low swells keep running in to the middle.
	var swells := []
	for i in int(secs / 0.8):
		swells.append([_flat(r * 0.86, 0.14), 0.7 + 0.8 * i, 0.5])
	StrandFx.up(zone, StrandFx.hoop(), TIDE, swells, 1.5, {"swell": Vector2(1.0, 0.25), "taper": 0.0, "wisp": 0.7, "strength": 0.75})
	StrandFx.up(zone, StrandFx.hoop(), TIDE, [[_flat(r * 0.84, 0.5), 0.3, 0.3]], secs - 0.3, {"taper": 0.0, "beads": 7.0, "bead_speed": 0.5, "strength": 0.6, "swell": Vector2(0.9, 1.0)})


func _rocks(root: Node3D, count: int, r: float, life: float, opts: Dictionary) -> BeltFx.Ring:
	return BeltFx.ring(root, BeltFx.rock(), STONE, Color(TIDE[1]), count, r, life, {"metal": 0.0, "rough": 0.95, "glow": 0.35}.merged(opts, true))


static func _flat(r: float, up: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, up, 0))


static func _tall(r: float, high: float, turn: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(r, high, r)), Vector3(0, 0.05, 0))


## Two spirals wound opposite each other.
static func _pair(r: float, high: float) -> Array:
	return [[_tall(r, high, 0.0), 0.0, 0.4], [_tall(r, high, PI), 0.05, 0.4]]


## Basic attack: a chip of the broken moon, dragging the tide after it.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	var rock := DarkRelay.hull_mat(STONE)
	rock.roughness = 0.95
	var spin := HandShots.spinner(node, 7.0)
	for p in [[Vector3(0, 0, 0.1), Vector3(0.26, 0.24, 0.36), 0], [Vector3(0.13, 0.05, -0.3), Vector3(0.13, 0.12, 0.17), 1], [Vector3(-0.11, -0.05, -0.46), Vector3(0.1, 0.09, 0.13), 2]]:
		var mi := AbilityFx._mesh(spin, OrbitFx.rock(p[2]), rock, p[0], Vector3.ZERO)
		mi.scale = p[1]
	HandShots.streak(node, TIDE, 1.1, 0.36)
	StrandFx.up(node, StrandFx.helix(1.5, 1.4), TIDE, [[Transform3D(HandShots.BACK * Basis.from_scale(Vector3(0.14, 0.95, 0.14)), Vector3(0, 0, 0.15)), 0.0, 0.12]], HandShots.FLIGHT, {"spin": 12.0, "wisp": 0.5})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, TIDE, 0.34, 0.28)
	TossFx.fling(f, TossFx.shard(), STONE, Color(TIDE[1]), 4, Vector3.ZERO, {"size": 0.12, "aim": f.global_basis.z, "out": 1.8, "up": 1.4, "life": 0.45})


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	TossFx.fling(root, TossFx.shard(), STONE, Color(TIDE[1]), 8, Vector3.ZERO, {"size": 0.2, "out": 2.6, "up": 2.8, "life": 0.6, "metal": 0.0})
	HandShots.hoop(root, TIDE, 0.48, 0.3, 0.0, 0.14)
	PuffFx.burst(root, Color(DUST[0]), Color(DUST[1]), HandShots.puffs(5, 0.3, 1.2, 0.5), 0.4, 0.45)



## What holds Tidebind's target; it falls away when the line breaks.
class Bind extends Node3D:
	var held := Callable()
	var rocks: BeltFx.Ring
	var hoop: StrandFx.Strands
	var _gone := -1.0

	func _process(delta: float) -> void:
		if _gone < 0.0:
			if held.is_valid() and not held.call():
				_gone = 0.0
				if rocks != null:
					rocks.let_go()
			return
		_gone += delta
		if hoop != null:
			hoop.mat.set_shader_parameter("strength", maxf(1.0 - _gone / 0.2, 0.0))
