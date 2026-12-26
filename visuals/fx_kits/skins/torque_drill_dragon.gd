extends "res://visuals/fx_kits/torque.gd"
## Drill Dragon: Torque's abilities as a dragon of stone that bores. Drills
## where he had gears, scales of rock that lock round him, and rings of hot
## stone where the drill has been.

const LAVA := FireRock.LAVA
const ROCK := Color("7A5C40")
const ROCK_LIT := Color("F0D8A8")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/torque_drill_dragon.gdshader")


## One stone scale: a rounded shield with a point, standing on its narrow end.
static func _scale_mesh() -> ArrayMesh:
	return RiseFx.cut("fr_scale", PackedVector2Array([Vector2(-0.2, 0.0), Vector2(-0.48, 0.34), Vector2(-0.46, 0.66), Vector2(-0.2, 0.86),
		Vector2(0.0, 1.0), Vector2(0.2, 0.86), Vector2(0.46, 0.66), Vector2(0.48, 0.34), Vector2(0.2, 0.0)]), 0.2, 0.45)


func _scales(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, _scale_mesh(), ROCK, ROCK_LIT, pieces, life, 0.15, 0.7)


## Rings of hot stone left by a drill, one inside another.
func _bored(root: Node3D, r: float, life: float, high := 0.1, delay := 0.0) -> void:
	var rings := []
	for i in 3:
		var w := r * (1.0 - 0.27 * i)
		rings.append([Transform3D(Basis.from_scale(Vector3(w, 1, w)), Vector3(0, high, 0)), delay + 0.05 * i, 0.2 - 0.04 * i])
	StrandFx.up(root, StrandFx.hoop(), LAVA, rings, life, {"draw_time": 0.16, "taper": 0.0, "beads": 14.0, "bead_speed": 2.0})


func _chips(root: Node3D, n: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, RiseFx.rock(), ROCK, ROCK_LIT, n, at, {"size": 0.2, "out": 3.4, "up": 4.0, "life": 0.8, "heat": 0.1, "metal": 0.0, "rough": 0.9}.merged(opts, true))


## `count` drills standing point up in a ring `r` wide, turning as they come.
func _drills(root: Node3D, count: int, r: float, size: Vector2, life: float, lean := 0.35) -> void:
	PropFx.play(root, FireRock.drill(), count, life, r + size.y, func(i: int, t: float) -> Transform3D:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		var up := clampf((t - 0.02 * i) / 0.13, 0.0, 1.0) * clampf((life - t) / 0.2, 0.0, 1.0)
		var near := 1.0 - 0.4 * maxf(way.z, 0.0)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, lean) * Basis(Vector3.UP, -t * 20.0) * Basis.from_scale(Vector3(size.x, size.y * near, size.x) * maxf(up, 0.001)),
			way * r + Vector3(0, (up - 1.0) * size.y * 0.8, 0)), {"rough": 0.3, "metal": 0.5})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"flywheel":
			_scales(root, RiseFx.ring(9, 0.95 * sc, Vector3(0.55, 0.75, 0.5) * sc, 0.12), 0.75)
			_bored(root, 1.2 * sc, 0.6, 0.12)
			_sparks(root, Vector3(0, 0.6 * sc, 0), 8)
		"spanner_swing":
			FireRock.dust(root, PuffFx.ring(6, 0.5 * sc, 0.8 * sc, 1.6, 0.5), 0.6)
			_chips(root, 5, Vector3(0, 0.2, 0), {"size": 0.15})
		"clutch":
			FireRock.dust(root, PuffFx.ring(10, 1.0 * sc, 1.0 * sc, 2.0, 0.4))
		"redline":
			# It rears up, and the deck lets three rings of drills through.
			_drills(root, 9, 1.35 * sc, Vector2(0.5, 1.5) * sc, 0.85)
			FlameFx.light(root, LAVA, FlameFx.ring(11, 0.9 * sc, 0.85, 1.6 * sc), 0.6)
			_bored(root, 1.9 * sc, 0.8)
			_chips(root, 12, Vector3(0, 0.3, 0), {"up": 6.0})
		"lug_wrench":
			FireRock.dust(root, PuffFx.ring(6, 0.6 * sc, 0.9 * sc, 1.8, 0.3))
			_bored(root, 0.9 * sc, 0.45)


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
			GearFx.tie(on)
			# Two rows of scales lock round it and grind past each other.
			for row in 2:
				var n: int = [10, 9][row]
				OrbitFx.hang(on, _scale_mesh(), ROCK, ROCK_LIT, OrbitFx.ring(n, [1.18, 1.05][row] * sc, [0.38, 0.98][row] * sc, Vector3(0.5, 0.6, 0.45) * sc, 0.05 * row, 0.12), life,
					{"spin": 2.6 * (1.0 if row == 0 else -1.0), "enter": 0.18, "leave": 0.2, "from_r": 1.7, "from_y": 0.0, "to_r": 1.3, "to_y": -0.5, "bob": 0.0, "glow": 0.1, "trim": 0.75, "rough": 0.85, "near": 0.6})
			StrandFx.up(on, StrandFx.hoop(), LAVA, [[Transform3D(Basis.from_scale(Vector3(1.12, 1, 1.12) * sc), Vector3(0, 0.7 * sc, 0)), 0.12, 0.16]], life - 0.12, {"taper": 0.0, "beads": 12.0, "bead_speed": 3.0})
			AbilityFx.particles(on, {"tex": "spark", "col": Color(1.9, 1.15, 0.4), "size": 0.10, "amount": 18, "life": 0.4, "ring": [1.05 * sc, 1.25 * sc],
				"pos": Vector3(0, 0.6, 0), "dir": Vector3.UP, "spread": 55.0, "speed": 3.0, "gravity": Vector3(0, -9, 0)})
		"redline":
			var last := float(ev.get("dur", 7.0))
			var on := AbilityFx.attach_root(u, last)
			if on == null:
				return
			GearFx.tie(on)
			# The fire inside comes out between the scales down its back, and
			# three drills keep circling it.
			var back := []
			for i in 5:
				for s: float in [-1.0, 1.0]:
					back.append([Vector3(0.2 * s, 1.55 - 0.2 * i, -0.45) * sc, 0.55 * sc, (1.25 - 0.14 * i) * sc, 0.03 * i, Vector3(0.35 * s, 0.7, -0.6).normalized()])
			FlameFx.light(on, LAVA, back, last)
			PropFx.play(on, FireRock.drill(), 3, last, 3.0 * sc, func(i: int, t: float) -> Transform3D:
				var a := TAU * i / 3.0 + t * 2.6
				var way := Vector3(sin(a), 0, cos(a))
				var face := Basis(Vector3.UP, a + PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0)
				return Transform3D(face * Basis(Vector3.UP, -t * 18.0) * Basis.from_scale(Vector3(0.34, 0.72, 0.34) * sc * PropFx.pop(t, last)), way * 1.4 * sc + Vector3(0, 0.45 * sc, 0)), {"rough": 0.3, "metal": 0.5})


## The tail comes round with the drill on it: rings of hot air behind the point
## and the deck ploughed up in crags.
func _swing(root: Node3D, way: Vector3, far: float, wide: float) -> void:
	var face := Basis(Vector3.UP, atan2(way.x, way.z))
	var arcs := []
	for i in 3:
		var r := far * (0.95 - 0.12 * i)
		arcs.append([Transform3D(face * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.8 - 0.08 * i, 0)), 0.02 * i, 0.44 - 0.11 * i])
	StrandFx.up(root, StrandFx.arc(wide), LAVA, arcs, 0.42, {"draw_time": 0.14})
	PropFx.play(root, FireRock.drill(), 1, 0.34, far + 1.5, func(_i: int, t: float) -> Transform3D:
		var a := lerpf(-0.5, 0.5, smoothstep(0.0, 0.18, t)) * wide
		var spot := face * Vector3(sin(a), 0, cos(a)) * far * 0.8
		var along := face * Basis(Vector3.UP, a + PI / 2.0) * Basis(Vector3.RIGHT, PI / 2.0)
		return Transform3D(along * Basis(Vector3.UP, -t * 26.0) * Basis.from_scale(Vector3(0.6, 1.25, 0.6) * PropFx.pop(t, 0.34, 0.04, 0.1)), spot + Vector3(0, 0.75, 0)), {"rough": 0.3, "metal": 0.5})
	var up := []
	var puffs := []
	for i in 9:
		var a := (i / 8.0 - 0.5) * wide * 0.92
		var side := face * Vector3(sin(a), 0, cos(a))
		var tall := 0.55 + 0.55 * RiseFx.odd(i * 3)
		up.append([Transform3D(Basis(Vector3.UP, atan2(side.x, side.z)) * Basis(Vector3.RIGHT, 0.55) * Basis.from_scale(Vector3(0.6, tall, 0.6)), side * far * (0.76 + 0.1 * RiseFx.odd(i * 7))), 0.03 + 0.016 * i])
		puffs.append([side * far * 0.72 + Vector3(0, 0.25, 0), side * 2.2 + Vector3(0, 0.6, 0), 1.1, 0.04 + 0.012 * i])
	FireRock.crags(root, up, 0.65)
	FireRock.dust(root, puffs, 0.75, 0.4)
	_chips(root, 9, Vector3(0, 0.5, 0) + way * far * 0.5, {"aim": way, "ring": 0.5, "out": 4.0})
	_sparks(root, Vector3(0, 0.6, 0) + way * far * 0.6, 10, 4.6, 2.8, way)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	match rec.ground:
		"spanner_swing":
			_sparks(root, Vector3.ZERO, 8, 3.8, 3.2)
			_chips(root, 5, Vector3.ZERO, {"size": 0.16, "out": 2.6, "up": 3.4})
		"lug_wrench":
			_sparks(root, Vector3.ZERO, 8, 3.4, 3.4)
			if AbilityFx._ok(src) and AbilityFx.viewer_sees(src):
				var bite := Bite.new()
				bite.victim = u
				bite.holder = src
				AbilityFx.spawn_into_world(bite, u.global_position)
		"redline":
			# Each blow bores: a ring of hot stone, and fire out of the hole.
			FlameFx.light(root, LAVA, FlameFx.ring(8, 0.55 * sc, 0.75, 1.4 * sc), 0.45)
			_bored(root, 1.0 * sc, 0.45, -0.1)
			_sparks(root, Vector3.ZERO, 8, 4.0, 3.4)
			_chips(root, 5, Vector3.ZERO, {"size": 0.16})


## The dragon's jaws shut on a victim while the tail swings them over.
class Bite extends Grip:
	func _ready() -> void:
		PropFx.play(self, _fangs(), 2, LIFE, 3.0, func(i: int, t: float) -> Transform3D:
			var open := lerpf(0.75, 0.12, smoothstep(0.0, 0.09, t))
			var s := 1.0 if i == 0 else -1.0
			return Transform3D(Basis(Vector3.RIGHT, -open * s) * Basis.from_scale(Vector3(1.0, s, 1.0)), Vector3(0, 0.1 * s, -0.75)), {"rough": 0.6})
		visible = false

	## One jaw of stone with its teeth: it hinges on X at the origin, runs out
	## along +Z, and its teeth point down.
	static func _fangs() -> ArrayMesh:
		return PropFx.made("fr_fangs", func(st: SurfaceTool) -> void:
			for i in 11:
				var a := lerpf(-1.35, 1.35, i / 10.0)
				var at := Vector3(sin(a) * 0.72, 0.42, 0.75 + cos(a) * 0.72)
				PropFx.box(st, at + Vector3(0, 0.1, 0), Vector3(0.3, 0.22, 0.3), PropFx.paint("A88458" if i % 2 == 0 else "8E6C48"), 0.8)
				var tall := 0.42 if i % 2 == 0 else 0.28
				var w := 0.075
				var tip := at + Vector3(0, -tall, 0)
				var c := [at + Vector3(-w, 0, -w), at + Vector3(w, 0, -w), at + Vector3(w, 0, w), at + Vector3(-w, 0, w)]
				for k in 4:
					PropFx.face(st, [c[k], tip, c[(k + 1) % 4]], PropFx.paint("F6EEDC", 0.15)))


## Under already (the model's own recall): the hole closes behind the tail and
## the stones it threw up fall back in.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_bored(root, 0.95 * sc, 0.9)
	_drills(root, 1, 0.0, Vector2(0.5, 0.9) * sc, 0.4, 0.0)
	_chips(root, 16, Vector3(0, 0.1, 0), {"ring": 0.7 * sc, "out": 0.8, "up": 5.0, "size": 0.24, "life": 1.0})
	FireRock.dust(root, PuffFx.ring(12, 0.7 * sc, 0.8 * sc, 1.2, 0.7), 1.0, 0.5)
	FireRock.embers(root, 14, 0.5 * sc)
	return true


## Curled round its own horn it goes to stone, and the stone gives way.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_bored(root, 1.1 * sc, VoyagerMoments.BODY_GONE)
	FireRock.dust(root, PuffFx.ring(9, 0.9 * sc, 0.7 * sc, 0.6, 0.3, 0.5), 0.9, 0.4)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		var heap := RiseFx.ring(8, 0.62 * sc, Vector3(0.48, 0.44, 0.48) * sc, 0.2)
		heap.append_array(RiseFx.ring(4, 0.22 * sc, Vector3(0.48, 0.6, 0.48) * sc, 0.1))
		RiseFx.up(root, RiseFx.boulder(), Color("6E6254"), Color("B8AC98"), heap, 1.3, 0.0)
		_scales(root, [[Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 1.35) * Basis.from_scale(Vector3(0.6, 0.7, 0.6) * sc), Vector3(0.75, 0.1, 0.7) * sc), 0.1]], 1.2)
		_chips(root, 12, Vector3(0, 0.4, 0) * sc, {"out": 2.4, "up": 3.0})
		FireRock.dust(root, PuffFx.ring(11, 0.7 * sc, 0.9 * sc, 1.6, 0.5), 1.0, 0.55))
	return true
