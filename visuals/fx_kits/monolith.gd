extends FxKit
## Monolith's effects: black holes, and the stone and deck plating they tear up
## and drag in. (Its hook's catch, Grav Well's lingering well and Event
## Horizon's rings are AbilityFx's; they call the static functions here.)

## Outer glow, body and heart of bent space.
const VIOLET := ["4416A8", "A25CFF", "F5EAFF"]
const STONE := Color("847D92")
const DECK := Color("59637A")
const LIT := Color("B47CFF")

static var _arm: ArrayMesh


func _init() -> void:
	shader = preload("res://visuals/fx_kits/monolith.gdshader")
	grounds = ["dense_core", "grav_well", "mass_shell", "gravity_hook", "black_hole", "horizon"]
	shapes = ["event"]


## A spiral arm lying on the deck, from 1 m out to the middle, rising a little
## as it goes in.
static func _spiral() -> ArrayMesh:
	if _arm == null:
		var pts := []
		for i in 33:
			var u := i / 32.0
			var r := pow(1.0 - u, 1.35) + 0.04
			var a := 4.4 * u
			pts.append(Vector3(sin(a) * r, 0.16 * u * u, cos(a) * r))
		_arm = StrandFx.strip(pts)
	return _arm


static func _arms(count: int, r: float, y: float, width: float) -> Array:
	var out := []
	for i in count:
		out.append([Transform3D(Basis(Vector3.UP, TAU * i / count) * Basis.from_scale(Vector3(r, r, r)), Vector3(0, y, 0)), 0.015 * i, width])
	return out


## Stones dragged into `to_y` over the middle from a circle `r` wide.
static func _fall_in(root: Node3D, kind: int, count: int, r: float, size: float, life: float, delay: float, to_y: float, whirl := 2.6) -> void:
	OrbitFx.hang(root, OrbitFx.rock(kind), STONE, LIT, OrbitFx.ring(count, r, 0.35, Vector3(1.0, 0.8, 1.15) * size, delay, 0.8, 0.2, delay * 3.0), life,
		{"spin": 0.8, "enter": life * 0.35, "from_y": -0.5, "leave": life * 0.62, "to_r": 0.04, "to_y": to_y - 0.35, "whirl": whirl, "tumble": 3.5, "glow": 0.9})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"grav_well":
			RiseFx.up(root, RiseFx.slab(), DECK, LIT, RiseFx.ring(7, 0.85 * sc, Vector3(0.5, 0.5, 0.6) * sc, -0.4), 0.45, 0.6, 0.8)
		"mass_shell":
			StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.5 * sc), Vector3(0, 0.3 * sc, 0)), 0.0, 0.3], [Transform3D(Basis.from_scale(Vector3.ONE * 1.5 * sc), Vector3(0, 1.5 * sc, 0)), 0.05, 0.3]],
				0.4, {"swell": Vector2(1.3, 0.7), "taper": 0.0})
			_fall_in(root, 1, 7, 1.7 * sc, 0.3 * sc, 0.45, 0.0, 1.0 * sc, 1.2)
		"gravity_hook":
			# Space dents in his hands as the hook leaves them.
			StrandFx.up(root, _spiral(), VIOLET, _arms(4, 1.4 * sc, 1.0 * sc, 0.26), 0.45, {"swell": Vector2(1.0, 0.25), "spin": 5.0, "taper": 0.8})
			_fall_in(root, 0, 6, 1.4 * sc, 0.26 * sc, 0.4, 0.0, 1.0 * sc)
		"black_hole":
			OrbitFx.hang(root, OrbitFx.rock(2), STONE, LIT, OrbitFx.ring(9, 1.2 * sc, 0.9 * sc, Vector3.ONE * 0.34 * sc, 0.0, 0.7, 0.5), 0.9,
				{"spin": 2.4, "from_y": -0.9, "to_r": 1.5, "to_y": -0.8, "tumble": 3.0, "glow": 0.9})
			StrandFx.up(root, StrandFx.helix(1.5, 0.5), VIOLET, [[Transform3D(Basis.from_scale(Vector3(1.1, 2.0, 1.1) * sc), Vector3.ZERO), 0.0, 0.3], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1.1, 2.0, 1.1) * sc), Vector3.ZERO), 0.0, 0.3]],
				0.7, {"spin": 5.0, "wisp": 0.5})
		_:
			OrbitFx.hang(root, OrbitFx.rock(1), STONE, LIT, OrbitFx.ring(6, 0.95 * sc, 0.5 * sc, Vector3.ONE * 0.22 * sc, 0.0, 0.7, 0.2), 0.8,
				{"spin": 1.6, "from_y": -0.5, "tumble": 2.0, "glow": 0.9})


## Mass Shell: slabs of old station stone lock round him for as long as the
## shield holds.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "mass_shell":
		return
	var shell := OrbitFx.wear(u, "MassShell", maxf(float(ev.get("dur", 3.0)), 0.3), true)
	shell.on_break = func(at: Node3D) -> void: blow(at, AbilityFx._scale(u), 2.6)
	var sc := AbilityFx._scale(u)
	OrbitFx.hang(shell, RiseFx.plate(), STONE, LIT, OrbitFx.ring(6, 1.05 * sc, 0.35 * sc, Vector3(0.82, 1.15, 0.8) * sc, 0.0, 0.0), 600.0,
		{"spin": 0.9, "enter": 0.3, "from_r": 1.9, "from_y": -0.4, "lean": 0.12, "bob": 0.07, "glow": 0.8, "trim": 0.86, "near": 0.45})
	OrbitFx.hang(shell, OrbitFx.rock(0), STONE, LIT, OrbitFx.ring(8, 1.2 * sc, 0.25 * sc, Vector3.ONE * 0.2 * sc, 0.1, 0.8, 0.1), 600.0,
		{"spin": -1.6, "from_r": 1.9, "tumble": 1.5, "glow": 0.9})


## The slabs breaking off, thrown at `speed`.
static func blow(root: Node3D, sc: float, speed: float) -> void:
	TossFx.fling(root, OrbitFx.rock(1), STONE, LIT, 14, Vector3(0, 0.9 * sc, 0), {"out": speed, "up": 3.2, "ring": 0.95 * sc, "size": 0.36 * sc, "life": 0.7, "heat": 0.5, "metal": 0.0, "rough": 0.7, "spin": 7.0})


## Mass Shell running out: what is left of it blows out as far as it hits.
static func shell_burst(u, root: Node3D, sc: float, r: float) -> void:
	OrbitFx.take_off(u, "MassShell")
	blow(root, sc, r * 3.0)
	StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.95), Vector3(0, 0.3, 0)), 0.0, 0.42], [Transform3D(Basis.from_scale(Vector3.ONE * r * 0.7), Vector3(0, 1.1, 0)), 0.0, 0.3]],
		0.42, {"swell": Vector2(0.25, 1.0), "taper": 0.0})
	PuffFx.burst(root, Color("40375A"), Color("A79BC4"), PuffFx.ring(11, 0.8, r * 0.42, r * 2.0, 0.4), 0.7, 0.4)


func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var r: float = area.radius
	var wait: float = area.delay
	if rec.ground == "grav_well":
		# The rim of the deck cracks loose and slides toward him.
		OrbitFx.hang(tel, OrbitFx.rock(0), STONE, LIT, OrbitFx.ring(12, r * 0.86, 0.3, Vector3(0.5, 0.36, 0.5), 0.0, 0.6, 0.12), wait + 0.05,
			{"spin": 1.2, "enter": wait * 0.6, "from_y": -0.5, "leave": wait * 0.5, "to_r": 0.6, "to_y": 0.5, "tumble": 2.0, "glow": 0.9})
		return
	# Singularity: a black hole opens overhead, and the deck comes up into it.
	var at := Vector3(0, 2.5, -0.3)
	HoleFx.open(tel, at, 0.46, VIOLET, wait + 0.05, {"open": wait * 0.45, "shut": 0.04, "swell": 1.45, "spin": 2.2, "tilt": 0.55})
	StrandFx.up(tel, _spiral(), VIOLET, _arms(5, r * 0.95, 0.12, 0.34), wait * 1.8, {"spin": 1.6, "wisp": 0.45, "taper": 0.9, "swell": Vector2(1.0, 0.8)})
	for wave in 3:
		_fall_in(tel, wave, 8, r * (0.85 - 0.15 * wave), 0.5 - 0.07 * wave, wait * 0.7, wait * 0.14 * wave, at.y)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	match rec.ground:
		"grav_well":
			# The deck buckles inward all round him.
			RiseFx.up(root, RiseFx.slab(), DECK, LIT, RiseFx.ring(13, r * 0.84, Vector3(0.75, 0.62, 0.8), -0.75), 0.6, 0.7, 0.8)
			RiseFx.up(root, RiseFx.slab(), STONE, LIT, RiseFx.ring(8, r * 0.5, Vector3(0.6, 0.42, 0.7), -0.7, 0.07), 0.5, 0.7, 0.8)
			StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.94), Vector3(0, 0.35, 0)), 0.0, 0.42]], 0.4, {"swell": Vector2(1.0, 0.25), "taper": 0.0})
			PuffFx.burst(root, Color("40375A"), Color("A79BC4"), PuffFx.ring(12, r * 0.8, r * 0.38, -r * 1.3, 0.5), 0.7, 0.42)
		"black_hole":
			# The hole drops on them and shuts: everything slams into the middle.
			HoleFx.open(root, Vector3(0, 2.75, -0.3), r * 0.2, VIOLET, 0.42, {"open": 0.05, "shut": 0.3, "spin": 5.0, "tilt": 0.3})
			RiseFx.up(root, RiseFx.slab(), DECK, LIT, RiseFx.ring(9, r * 0.42, Vector3(0.95, 1.25, 0.9), -0.55, 0.02), 1.2, 0.7, 0.8)
			RiseFx.up(root, RiseFx.slab(), DECK, LIT, RiseFx.ring(14, r * 0.7, Vector3(0.95, 0.85, 0.9), -0.75, 0.0), 1.0, 0.7, 0.8)
			_fall_in(root, 1, 12, r * 0.9, 0.5, 0.4, 0.0, 0.8, 1.6)
			StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.95), Vector3(0, 0.3, 0)), 0.0, 0.55], [Transform3D(Basis.from_scale(Vector3.ONE * r * 0.85), Vector3(0, 1.0, 0)), 0.04, 0.4], [Transform3D(Basis.from_scale(Vector3.ONE * r * 0.7), Vector3(0, 1.8, 0)), 0.08, 0.3]],
				0.45, {"swell": Vector2(1.0, 0.08), "taper": 0.0})
			# Then the light it held gets out.
			StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.95), Vector3(0, 0.25, 0)), 0.3, 0.5]], 0.45, {"swell": Vector2(0.1, 1.0), "taper": 0.0})
			PuffFx.burst(root, Color("33294F"), Color("9A8CC0"), PuffFx.ring(14, r * 0.35, r * 0.42, r * 1.3, 0.9, 0.3), 0.8, 0.45, {"glow": 0.1})


## Grav Well's lingering well: stones circle in it and space winds down it.
static func well(root: Node3D, r: float, secs: float) -> void:
	StrandFx.up(root, _spiral(), VIOLET, _arms(5, r * 0.94, 0.12, 0.36), secs * 1.25, {"spin": 2.6, "wisp": 0.4, "taper": 0.9})
	OrbitFx.hang(root, OrbitFx.rock(2), STONE, LIT, OrbitFx.ring(10, r * 0.72, 0.4, Vector3(0.34, 0.27, 0.36), 0.0, 0.9, 0.2), secs,
		{"spin": 2.0, "from_y": -0.5, "to_r": 0.5, "to_y": -0.5, "tumble": 1.6, "glow": 0.9})


## Gravity Hook: a black hole in flight, with stones caught round it.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	HoleFx.open(node, Vector3.ZERO, w * 0.33, VIOLET, 60.0, {"open": 0.06, "tilt": 0.35, "spin": 4.0})
	OrbitFx.hang(node, OrbitFx.rock(0), STONE, LIT, OrbitFx.ring(5, w * 0.85, 0.0, Vector3.ONE * w * 0.24, 0.0, 0.6, w * 0.25), 60.0,
		{"spin": 9.0, "enter": 0.1, "from_y": 0.0, "tumble": 4.0, "glow": 0.9})


func tether(shot, _rec: Dictionary) -> bool:
	if not AbilityFx._ok(shot.caster):
		return false
	var line := StrandFx.cord(shot.caster, shot, 3.0, VIOLET, [], 0.36)
	if line == null:
		return false
	line.to_up = 0.0
	line.pay_out = 0.01
	return true


## The hook bites: the hole swallows itself on whoever it caught.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "gravity_hook":
		return
	HoleFx.open(root, Vector3(0, 0.2, 0), 0.42 * sc, VIOLET, 0.35, {"open": 0.04, "shut": 0.28, "spin": 6.0})
	StrandFx.up(root, StrandFx.hoop(), VIOLET, [[Transform3D(Basis.from_scale(Vector3.ONE * 1.5 * sc), Vector3(0, -0.2, 0)), 0.0, 0.32]], 0.32, {"swell": Vector2(1.0, 0.15), "taper": 0.0})
	TossFx.fling(root, OrbitFx.rock(1), STONE, LIT, 9, Vector3.ZERO, {"out": 2.6, "up": 3.4, "size": 0.24, "life": 0.6, "heat": 0.5, "metal": 0.0, "rough": 0.7, "deck": -1.0 * sc})


## Grav Well's pull: a strand of bent space from each enemy to him.
func caught(rec: Dictionary, u, src) -> void:
	if rec.ground == "grav_well":
		StrandFx.cord(u, src, 0.35, VIOLET, [], 0.3)


## Event Horizon: pebbles leave the deck while an enemy is held inside, more
## the heavier it gets.
func idle(root: Node3D, _rec: Dictionary, _champ) -> void:
	var drift := Drift.new()
	drift.name = "Drift"
	root.add_child(drift)


class Drift extends Node3D:
	var _horizon
	var _stones: RiseFx.Pieces
	var _level := 0

	func _process(_delta: float) -> void:
		if not is_instance_valid(_horizon):
			_horizon = get_parent().get_node_or_null("EventHorizon")
			return
		var now: int = _horizon.level if _horizon.visible else 0
		if now == _level:
			return
		_level = now
		if _stones != null and now == 0:
			var last := _stones
			_stones = null
			var tw := last.create_tween()
			tw.tween_property(last, "position:y", -1.2, 0.35).set_ease(Tween.EASE_IN)
			tw.tween_callback(last.queue_free)
		elif now > 0:
			if _stones == null:
				_stones = OrbitFx.hang(self, OrbitFx.rock(2), STONE, LIT, OrbitFx.ring(12, _horizon.radius * 0.84, 0.32, Vector3(0.24, 0.19, 0.26), 0.0, 0.8, 0.12), 6000.0,
					{"spin": -0.9, "tumble": 1.2, "bob": 0.08})
			_stones.mat.set_shader_parameter("glow", 0.35 * now)
			_stones.create_tween().tween_property(_stones, "position:y", 0.16 * (now - 1), 0.3)
