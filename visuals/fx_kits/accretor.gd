extends FxKit
## Accretor's effects: wrecked hull plating, girders and rock that his core
## pulls in, wears, rolls in and crushes together.

## Outer glow, body and heart of his core's light.
const CORE := ["9A5A0C", "F0BC4C", "FFF6DE"]
const HULL := Color("8D7F6E")
const STEEL := Color("5E626D")
const ROCK := Color("756A5E")
const LIT := Color("FFC65C")
const DUST := [Color("50463A"), Color("BFA98A")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/accretor.gdshader")
	grounds = ["debris_ring", "gather", "bedrock", "roll", "collapse", "knocked_loose", "plating"]


## Wreckage of `mesh` falling in from a circle `r` wide to `y` over the middle.
static func _fall_in(root: Node3D, mesh: Mesh, col: Color, count: int, r: float, size: float, life: float, y: float, delay := 0.0, whirl := 1.8) -> void:
	OrbitFx.hang(root, mesh, col, LIT, OrbitFx.ring(count, r, 0.45, Vector3.ONE * size, delay, 0.8, 0.3, delay * 5.0), life,
		{"spin": 0.7, "enter": life * 0.3, "from_y": -0.6, "leave": life * 0.7, "to_r": 0.08, "to_y": y - 0.45, "whirl": whirl, "tumble": 6.0, "glow": 0.8, "metal": 0.3, "rough": 0.5})


static func _hoops(root: Node3D, r: float, life: float, from: float, to: float, width: float, heights: Array, delay := 0.0) -> void:
	var out := []
	for i in heights.size():
		out.append([Transform3D(Basis.from_scale(Vector3.ONE * r * (1.0 - 0.08 * i)), Vector3(0, heights[i], 0)), delay + 0.03 * i, width])
	StrandFx.up(root, StrandFx.hoop(), CORE, out, life, {"swell": Vector2(from, to), "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"gather":
			# Everything loose leaves the deck and swirls into the scoops.
			_fall_in(root, OrbitFx.scrap(), HULL, 11, 3.0 * sc, 0.55 * sc, 0.65, 1.1 * sc)
			_fall_in(root, OrbitFx.rock(1), ROCK, 10, 2.3 * sc, 0.32 * sc, 0.6, 1.1 * sc, 0.08)
			StrandFx.up(root, AbilityFx.MONOLITH._spiral(), CORE, AbilityFx.MONOLITH._arms(5, 3.6 * sc, 0.5 * sc, 0.42), 0.7, {"spin": 4.0, "wisp": 0.6, "swell": Vector2(1.0, 0.45), "taper": 0.9})
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(10, 2.6 * sc, 1.0 * sc, -5.0 * sc, 0.4), 0.6, 0.38)
		"bedrock":
			_hoops(root, 2.2 * sc, 0.35, 1.0, 0.35, 0.36, [0.3 * sc, 1.2 * sc])
			RiseFx.up(root, RiseFx.slab(), STEEL, LIT, RiseFx.ring(8, 0.95 * sc, Vector3(0.6, 0.5, 0.7) * sc, 0.75), 0.5, 0.6, 0.84)
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(9, 0.8 * sc, 0.8 * sc, 2.2, 0.4), 0.6, 0.42)
		"roll":
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(10, 0.5 * sc, 1.0 * sc, 2.4, 0.7), 0.7, 0.45)
			RiseFx.up(root, RiseFx.slab(), STEEL, LIT, RiseFx.ring(6, 0.75 * sc, Vector3(0.55, 0.5, 0.6) * sc, 0.8), 0.45, 0.6, 0.84)
		"collapse":
			# The core opens over his head; land() brings the wreckage in.
			HoleFx.open(root, Vector3(0, 2.75 * sc, -0.2), 0.34 * sc, CORE, 0.6, {"open": 0.08, "shut": 0.25, "spin": 5.0, "tilt": 0.4})
			RiseFx.up(root, RiseFx.slab(), STEEL, LIT, RiseFx.ring(8, 0.95 * sc, Vector3(0.6, 0.65, 0.65) * sc, -0.6), 0.45, 0.6, 0.84)
		"plating":
			_fall_in(root, OrbitFx.scrap(), HULL, 7, 1.7 * sc, 0.6 * sc, 0.45, 0.9 * sc)
			_hoops(root, 1.5 * sc, 0.35, 1.0, 0.5, 0.24, [0.7 * sc])
		"knocked_loose":
			OrbitFx.hang(root, OrbitFx.scrap(), HULL, LIT, OrbitFx.ring(6, 0.6 * sc, 1.0 * sc, Vector3.ONE * 0.42 * sc, 0.0, 0.8, 0.3), 0.5,
				{"enter": 0.05, "from_y": 0.0, "leave": 0.42, "to_r": 2.6, "to_y": -0.9, "tumble": 9.0, "glow": 0.8, "metal": 0.3})
		_:
			OrbitFx.hang(root, OrbitFx.scrap(), HULL, LIT, OrbitFx.ring(7, 1.05 * sc, 0.8 * sc, Vector3.ONE * 0.38 * sc, 0.0, 0.7, 0.35), 0.8,
				{"spin": 2.2, "from_y": -0.8, "tumble": 3.0, "glow": 0.8, "metal": 0.3})


## Gather: scrap starts in from as far out as it reaches. Dense: the wreckage
## slams shut round him in three courses of plating, for as long as he is
## hardened.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "gather":
		var reach := maxf(float(ev.get("rng", 8.0)), 2.0)
		_fall_in(root, OrbitFx.scrap(), HULL, 13, reach * 0.95, 0.8, 0.55, 0.9, 0.0, 0.5)
		_fall_in(root, OrbitFx.rock(0), ROCK, 13, reach * 0.8, 0.5, 0.55, 0.9, 0.04, 0.6)
		_hoops(root, reach, 0.5, 1.0, 0.1, 0.3, [0.25])
		return
	if rec.ground != "bedrock":
		return
	var sc := AbilityFx._scale(u)
	var coat := OrbitFx.wear(u, "Dense", maxf(float(ev.get("dur", 3.0)), 0.3))
	coat.on_break = func(at: Node3D) -> void:
		TossFx.fling(at, OrbitFx.scrap(), HULL, LIT, 14, Vector3(0, 0.8 * sc, 0), {"out": 2.4, "up": 2.4, "ring": 0.8 * sc, "size": 0.42 * sc, "life": 0.7, "heat": 0.4, "metal": 0.3})
	var look := {"spin": 0.35, "enter": 0.2, "from_r": 3.2, "from_y": 0.3, "bob": 0.015, "glow": 0.7, "metal": 0.35, "rough": 0.45, "near": 0.6}
	OrbitFx.hang(coat, OrbitFx.scrap(), STEEL, LIT, OrbitFx.ring(8, 0.98 * sc, 0.4 * sc, Vector3(0.78, 0.72, 0.8) * sc, 0.0, 0.25, 0.04), 600.0, look.merged({"lean": 0.25}))
	OrbitFx.hang(coat, OrbitFx.scrap(), HULL, LIT, OrbitFx.ring(7, 0.95 * sc, 0.98 * sc, Vector3(0.8, 0.7, 0.8) * sc, 0.07, 0.25, 0.04, 0.4), 600.0, look.merged({"lean": -0.05, "spin": -0.35}, true))
	OrbitFx.hang(coat, OrbitFx.rock(2), ROCK, LIT, OrbitFx.ring(9, 0.9 * sc, 0.7 * sc, Vector3.ONE * 0.3 * sc, 0.12, 0.5, 0.35), 600.0, look)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	if rec.ground != "collapse":
		return
	# Core Collapse: a wall of wreckage lifts at the rim, falls in on him and
	# piles up where it crushed them.
	var r: float = area.radius
	_fall_in(root, OrbitFx.scrap(), HULL, 18, r * 0.95, 1.0, 0.42, 0.7, 0.0, 0.9)
	_fall_in(root, OrbitFx.girder(), STEEL, 9, r * 0.85, 1.25, 0.42, 0.8, 0.03, 0.9)
	_fall_in(root, OrbitFx.rock(0), ROCK, 14, r * 0.7, 0.62, 0.4, 0.6, 0.02, 1.2)
	_hoops(root, r * 0.95, 0.4, 1.0, 0.12, 0.55, [0.3, 1.0, 1.7])
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(14, r * 0.85, r * 0.36, -r * 2.0, 0.6), 0.6, 0.42)
	RiseFx.up(root, RiseFx.slab(), HULL, LIT, RiseFx.ring(9, 1.75, Vector3(1.0, 1.05, 1.0), -0.5, 0.24), 0.95, 0.6, 0.86)
	RiseFx.up(root, RiseFx.slab(), STEEL, LIT, RiseFx.ring(11, 2.5, Vector3(0.95, 0.7, 0.9), -0.7, 0.2), 0.85, 0.6, 0.86)
	_hoops(root, r * 0.9, 0.45, 0.15, 1.0, 0.45, [0.25], 0.3)
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(12, 1.2, r * 0.36, r * 1.1, 0.8, 0.28), 0.8, 0.45)


## Core Collapse's debris slams into him piece by piece: the crushed ring is as
## wide as it hurts.
func moment(what: String, ev: Dictionary, _u, _target, root: Node3D, _rec: Dictionary) -> void:
	if what != "crush":
		return
	var r := float(ev.get("r", 2.0))
	_hoops(root, r, 0.35, 0.3, 1.0, 0.4, [0.2])
	RiseFx.up(root, RiseFx.slab(), HULL, LIT, RiseFx.ring(7, r * 0.8, Vector3(0.6, 0.6, 0.6), 0.7), 0.45, 0.6, 0.86)
	TossFx.fling(root, OrbitFx.scrap(), HULL, LIT, 8, Vector3(0, 0.7, 0), {"out": 3.6, "up": 3.4, "ring": 0.5, "size": 0.42, "life": 0.6, "heat": 0.7, "metal": 0.3})
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(7, r * 0.5, 0.7, 2.0, 0.5), 0.5, 0.4)


func moment_life(_what: String) -> float:
	return 1.0


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground == "gather" or rec.ground == "roll":
		TossFx.fling(root, OrbitFx.scrap(), HULL, LIT, 9 if rec.ground == "roll" else 5, Vector3.ZERO,
			{"out": 3.2, "up": 3.6, "ring": 0.3, "size": 0.36, "life": 0.7, "heat": 0.7, "metal": 0.3, "deck": -1.0 * sc})
		PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(7, 0.3, 0.7, 1.8, 0.6), 0.55, 0.4)


## Roll: his rubble disk stands up into a wheel round him and tears down the
## path, throwing dust and torn deck out behind.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "roll":
		return false
	var wheel := Wheel.new()
	wheel.target = u
	AbilityFx.spawn_into_world(wheel, Vector3(u.global_position.x, 0, u.global_position.z))
	return true


class Wheel extends SkinKit.Trail:
	const STEP := 0.8
	var target
	var _last := Vector3.INF
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0
	var _ring := Node3D.new()
	var _n := 0

	func _ready() -> void:
		var sc := AbilityFx._scale(target)
		add_child(_ring)
		var look := {"spin": 15.0, "enter": 0.08, "from_y": 0.0, "from_r": 1.6, "bob": 0.0, "near": 1.0, "glow": 0.8, "metal": 0.3, "rough": 0.5}
		OrbitFx.hang(_ring, OrbitFx.scrap(), HULL, LIT, OrbitFx.ring(9, 1.12 * sc, 0.28 * sc, Vector3(0.75, 0.6, 0.7) * sc, 0.0, 0.3, 0.1), 60.0, look)
		OrbitFx.hang(_ring, OrbitFx.scrap(), STEEL, LIT, OrbitFx.ring(9, 1.12 * sc, -0.28 * sc, Vector3(0.75, 0.6, 0.7) * sc, 0.0, 0.3, 0.1, 0.35), 60.0, look)
		OrbitFx.hang(_ring, OrbitFx.rock(1), ROCK, LIT, OrbitFx.ring(8, 1.2 * sc, 0.0, Vector3.ONE * 0.4 * sc, 0.0, 0.5, 0.1), 60.0, look)

	func _advance(delta: float) -> void:
		_t += delta
		if not is_instance_valid(target) or not target.is_inside_tree() or _t > 1.5 or (_dash_watch.over(target, _t)):
			queue_free()
			return
		visible = AbilityFx.viewer_sees(target)
		var here := Vector3(target.global_position.x, 0, target.global_position.z)
		global_position = here + Vector3(0, 1.0 * AbilityFx._scale(target), 0)
		if _last == Vector3.INF:
			_last = here
		var way := here - _last
		if way.length() > 0.05:
			# The wheel's axle lies across the way he goes.
			_ring.basis = Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.BACK, -PI / 2.0)
		if way.length() < STEP:
			return
		var at := (_last + here) * 0.5
		_last = here
		_n += 1
		if not visible or not Game.viewer_sees_landing(int(target.get("team")), at):
			return
		var root := AbilityFx.spawn_root(at, 1.1)
		if root == null:
			return
		var face := Basis(Vector3.UP, atan2(way.x, way.z))
		var torn := []
		for side in [-1.0, 1.0]:
			var big := 0.4 + 0.3 * RiseFx.odd(_n * 2 + int(side))
			torn.append([Transform3D(face * Basis(Vector3.UP, side * 1.2) * Basis(Vector3.RIGHT, 0.75) * Basis.from_scale(Vector3(0.6, big, 0.7)), face * Vector3(0.5 * side, 0, 0)), 0.0])
		RiseFx.up(root, RiseFx.slab(), STEEL, LIT, torn, 0.55, 0.6, 0.84)
		PuffFx.burst(root, DUST[0], DUST[1], [[Vector3(0.25, 0.3, 0), -way.normalized() * 1.5 + Vector3(0.6, 1.0, 0), 1.0, 0.0], [Vector3(-0.25, 0.25, 0.1), -way.normalized() * 1.2 + Vector3(-0.6, 0.7, 0), 0.85, 0.03]], 0.65, 0.42)
