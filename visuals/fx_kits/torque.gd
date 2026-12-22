extends FxKit
## Torque's effects: a gearbox under load. Ring gears spin up around him, the
## spanner sweeps an arc of torn deck and loose nuts, and at the redline the
## exhaust burns.

const BRASS := Color("8C6A1E")
const STEEL := Color("5C6272")
const SPARK := Color("FFDF4A")
const HOT := Color("FF8A1E")
const EDGE := Color("B09044")
const DECK := Color("59637A")
const FIRE := ["E0480E", "FFB020", "FFF6C8"]
const DUST := [Color("5E584A"), Color("CFC6A8")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/torque.gdshader")
	grounds = ["flywheel", "spanner_swing", "clutch", "lug_wrench", "redline"]


func _dust(root: Node3D, puffs: Array, life := 0.75, thick := 0.4) -> void:
	PuffFx.burst(root, DUST[0], DUST[1], puffs, life, thick, {"dense": 0.15})


func _sparks(root: Node3D, at: Vector3, n: int, out := 3.4, up := 3.0, aim := Vector3.ZERO) -> void:
	TossFx.fling(root, TossFx.shard(), STEEL, SPARK, n, at, {"out": out, "up": up, "size": 0.12, "life": 0.5, "heat": 1.6, "aim": aim})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"flywheel":
			GearFx.turn(root, GearFx.ring_gear(), BRASS, Vector3(0, 0.9 * sc, 0), 1.15 * sc, 16.0, 0.8, 0.12, HOT)
			_sparks(root, Vector3(0, 0.9 * sc, 0), 10)
			_dust(root, PuffFx.ring(6, 0.8 * sc, 0.8 * sc, 1.2, 0.7), 0.6, 0.3)
		"spanner_swing":
			_dust(root, PuffFx.ring(5, 0.5 * sc, 0.8 * sc, 1.5, 0.5), 0.6)
		"clutch":
			_dust(root, PuffFx.ring(10, 1.0 * sc, 1.0 * sc, 2.0, 0.4))
		"redline":
			FlameFx.light(root, FIRE, FlameFx.ring(13, 1.0 * sc, 0.95, 1.7 * sc), 0.65)
		"lug_wrench":
			_dust(root, PuffFx.ring(6, 0.6 * sc, 0.9 * sc, 1.8, 0.3))


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var sc := AbilityFx._scale(u)
	match rec.ground:
		"spanner_swing":
			_swing(root, AbilityFx.aim_dir(ev, u), float(ev.get("rng", 3.0)), _wide(u))
		"clutch":
			var life := float(ev.get("dur", 2.0))
			var on := AbilityFx.attach_root(u, life + 0.1)
			if on == null:
				return
			# Two ring gears mesh the other way around and hold.
			GearFx.turn(on, GearFx.ring_gear(), BRASS, Vector3(0, 0.32 * sc, 0), 1.25 * sc, 5.0, life, 0.06, HOT)
			GearFx.turn(on, GearFx.ring_gear(), STEEL, Vector3(0, 0.95 * sc, 0), 1.08 * sc, -6.0, life, 0.03, SPARK)
			for i in 3:
				var a := TAU * i / 3.0 + 0.5
				GearFx.turn(on, GearFx.cog(), STEEL.lightened(0.15), Vector3(sin(a), 0, cos(a)) * 1.5 * sc + Vector3(0, 0.18, 0), 0.42 * sc, -14.0, life, 0.03, SPARK)
			AbilityFx.particles(on, {"tex": "spark", "col": Color(SPARK, 1.0), "size": 0.10, "amount": 20, "life": 0.4, "ring": [1.1 * sc, 1.35 * sc],
				"pos": Vector3(0, 0.4, 0), "dir": Vector3.UP, "spread": 55.0, "speed": 3.0, "gravity": Vector3(0, -9, 0)})
		"redline":
			var on := AbilityFx.attach_root(u, float(ev.get("dur", 7.0)))
			if on == null:
				return
			# The exhaust burns for as long as the engine does.
			var pipes := []
			for s in [-1.0, 1.0]:
				for i in 5:
					pipes.append([Vector3(0.36 * s, 1.4, -0.42) * sc, 0.72 * sc, (1.45 - 0.17 * i) * sc, 0.03 * i, Vector3(0.28 * s, 0.62, -0.72).normalized()])
			FlameFx.light(on, FIRE, pipes, float(ev.get("dur", 7.0)))
			var cold := Stall.new()
			cold.engine = u
			on.add_child(cold)
			GearFx.turn(on, GearFx.ring_gear(), BRASS, Vector3(0, 0.85 * sc, 0), 1.2 * sc, 22.0, 1.3, 1.0, Color("FF4A10"))
			_sparks(root, Vector3(0, 1.0, 0), 14, 4.4, 4.0)


## The spanner's sweep: bright steel in the air, the deck torn up under it.
func _swing(root: Node3D, way: Vector3, far: float, wide: float) -> void:
	var face := Basis(Vector3.UP, atan2(way.x, way.z))
	var arcs := []
	for i in 4:
		var r := far * (0.97 - 0.13 * i)
		arcs.append([Transform3D(face * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.85 - 0.06 * i, 0)), 0.012 * i, 0.46 - 0.09 * i])
	StrandFx.up(root, StrandFx.arc(wide), StrandFx.tint(SPARK), arcs, 0.4, {"draw_time": 0.13})
	var slabs := []
	var puffs := []
	for i in 8:
		var a := (i / 7.0 - 0.5) * wide * 0.92
		var side := face * Vector3(sin(a), 0, cos(a))
		var turn := Basis(Vector3.UP, atan2(side.x, side.z)) * Basis(Vector3.RIGHT, 0.5 + 0.4 * RiseFx.odd(i * 3)) * Basis(Vector3.BACK, 0.5 * RiseFx.odd(i * 5) - 0.25)
		slabs.append([Transform3D(turn * Basis.from_scale(Vector3(0.95, 0.65 + 0.5 * RiseFx.odd(i), 1.05)), side * far * (0.74 + 0.12 * RiseFx.odd(i * 7))), 0.04 + 0.012 * i])
		puffs.append([side * far * 0.72 + Vector3(0, 0.25, 0), side * 2.4 + Vector3(0, 0.6, 0), 1.2, 0.04 + 0.012 * i])
	RiseFx.up(root, RiseFx.slab(), DECK, EDGE, slabs, 0.6, 0.2, 0.9)
	_dust(root, puffs)
	TossFx.fling(root, GearFx.nut(), STEEL.lightened(0.25), SPARK, 9, Vector3(0, 0.7, 0) + way * far * 0.5,
		{"out": 4.2, "up": 3.8, "size": 0.3, "life": 0.75, "heat": 0.4, "aim": way, "ring": 0.5})
	_sparks(root, Vector3(0, 0.6, 0) + way * far * 0.6, 12, 4.6, 2.8, way)


func _wide(u) -> float:
	var a = AbilityFx._ability_of(u, "Q")
	return deg_to_rad(a.cone_angle if a != null and a.cone_angle > 0.0 else 150.0)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	match rec.ground:
		"spanner_swing":
			_sparks(root, Vector3.ZERO, 10, 3.8, 3.2)
			TossFx.fling(root, GearFx.nut(), STEEL.lightened(0.25), SPARK, 4, Vector3.ZERO, {"out": 2.8, "up": 4.0, "size": 0.26, "life": 0.7, "heat": 0.5})
		"lug_wrench":
			_sparks(root, Vector3.ZERO, 12, 3.4, 3.4)
			if AbilityFx._ok(src) and AbilityFx.viewer_sees(src):
				var grip := Grip.new()
				grip.victim = u
				grip.holder = src
				AbilityFx.spawn_into_world(grip, u.global_position)
		"redline":
			# Each blow lets the engine out: fire bursts off whoever it reaches.
			FlameFx.light(root, FIRE, FlameFx.ring(10, 0.65 * sc, 0.85, 1.6 * sc), 0.5)
			_sparks(root, Vector3.ZERO, 9, 4.0, 3.4)


## The spanner's jaws around a victim while it swings them over his shoulder.
class Grip extends Node3D:
	const LIFE := 0.62
	var victim
	var holder
	var _t := 0.0

	func _ready() -> void:
		GearFx.prop(self, GearFx.spanner(), Color("8A90A0"), Transform3D(Basis.from_scale(Vector3(0.95, 1.2, 0.95))), 0.05, SPARK)
		visible = false

	func _process(delta: float) -> void:
		_t += delta
		if _t > LIFE or not AbilityFx._ok(victim) or not AbilityFx._ok(holder) or not victim.alive or not holder.alive:
			queue_free()
			return
		visible = AbilityFx.viewer_sees(victim) and AbilityFx.viewer_sees(holder)
		global_position = victim.global_position + Vector3(0, 0.95, 0)
		var way: Vector3 = victim.global_position - holder.global_position
		if Vector2(way.x, way.z).length() > 0.1:
			rotation.y = atan2(way.x, way.z)
		scale = Vector3.ONE * clampf(minf(_t / 0.07, (LIFE - _t) / 0.1), 0.01, 1.0)


## Puts the exhaust out if he goes down before the redline ends.
class Stall extends Node:
	var engine

	func _process(_delta: float) -> void:
		if not AbilityFx._ok(engine) or not engine.alive:
			get_parent().queue_free()
