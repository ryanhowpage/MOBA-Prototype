extends "res://visuals/fx_kits/torque.gd"
## Center Of The World: melted rock, split crust and a bright iron core. The
## ground opens where he works; each form is deeper, with more light under the
## plates, until the core itself comes up.

const E := preload("res://visuals/fx_kits/skins/engines_works.gd")
const MELT := ["D07A0C", "FFAE3A", "FFF2C4"]
const CRUST := Color("574840")
const CRUST_LIT := Color("FFB04A")
const GRIT := Color("8E7A68")
const SPARKS := Color(1.9, 1.2, 0.45)


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/torque_center_of_the_world.gdshader")


## A curved plate of crust, broken at the edges, one unit wide and tall.
static func _plate_mesh() -> ArrayMesh:
	return RiseFx.cut("cw_plate", PackedVector2Array([Vector2(-0.34, 0.0), Vector2(-0.52, 0.30), Vector2(-0.40, 0.62), Vector2(-0.44, 0.86), Vector2(-0.10, 1.0),
		Vector2(0.20, 0.90), Vector2(0.48, 0.94), Vector2(0.46, 0.50), Vector2(0.54, 0.24), Vector2(0.30, 0.0)]), 0.26, 0.7)


static func _crust(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, _plate_mesh(), CRUST, CRUST_LIT, pieces, life, 0.7, 0.80)


static func _split(root: Node3D, n: int, r0: float, r1: float, life: float, width := 0.2, delay := 0.0) -> void:
	FireRock.crack(root, E.star(n, r0, r1, delay), life, width, MELT)


static func _grit(root: Node3D, n: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, RiseFx.rock(), CRUST, GRIT, n, at, {"size": 0.2, "out": 3.4, "up": 4.0, "life": 0.8, "heat": 0.15, "metal": 0.0, "rough": 0.9}.merged(opts, true))


## The core: a small ball of iron and light at `at`.
static func _core_at(root: Node3D, at: Vector3, r: float, life: float) -> void:
	OrbFx.hang(root, OrbFx.SUN, MELT, [[at, r, 0.0]], life, {"reach": 2.4, "power": 0.8})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := E.form(rec)
	match rec.ground:
		"flywheel":
			_crust(root, RiseFx.ring(5 + f, 1.0 * sc, Vector3(0.6, 0.6, 0.6) * sc, 0.3), 0.75)
			_split(root, 4 + 2 * f, 0.3, 1.4 * sc, 0.7)
			E.sparks(root, SPARKS, Vector3(0, 0.6, 0) * sc, 8, 3.4)
		"spanner_swing":
			FireRock.dust(root, PuffFx.ring(5, 0.5 * sc, 0.8 * sc, 1.5, 0.5), 0.6)
		"clutch":
			FireRock.dust(root, PuffFx.ring(9, 1.0 * sc, 0.9 * sc, 2.0, 0.4))
			_split(root, 5 + 2 * f, 0.4, 1.6 * sc, 0.7)
		"lug_wrench":
			FireRock.dust(root, PuffFx.ring(5, 0.6 * sc, 0.8 * sc, 1.6, 0.3))
			_split(root, 3 + 2 * f, 0.2, 1.2 * sc, 0.6)
		"redline":
			# The deck splits like the crust of the world and lets the light out.
			_crust(root, RiseFx.ring(7 + f, 1.3 * sc, Vector3(0.85, 0.8 + 0.15 * f, 0.8) * sc, 0.55), 1.0)
			_split(root, 8 + 2 * f, 0.3, (1.9 + 0.35 * f) * sc, 1.2, 0.3)
			FlameFx.light(root, MELT, FlameFx.ring(7 + 2 * f, 0.85 * sc, 0.7, (1.0 + 0.25 * f) * sc), 0.6)
			_grit(root, 8 + 3 * f, Vector3(0, 0.3, 0), {"up": 6.0})
			if f > 1:
				var melt := MoltenFx.wave(root, 0.5 * sc, (1.3 + 0.3 * f) * sc, 0.5 * sc, 0.8)
				melt.mat.set_shader_parameter("body", Color("FFA22A"))
				melt.mat.set_shader_parameter("hot", Color("FFE69A"))


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var f := E.form(rec)
	var sc := AbilityFx._scale(u)
	match rec.ground:
		"spanner_swing":
			_dig(root, AbilityFx.aim_dir(ev, u), float(ev.get("rng", 3.0)), _wide(u), f)
		"clutch":
			var life := float(ev.get("dur", 2.0))
			var on := AbilityFx.attach_root(u, life + 0.1)
			if on == null:
				return
			GearFx.tie(on)
			# Plates of crust turn round him like the ground round a core.
			for row in mini(f, 2):
				OrbitFx.hang(on, _plate_mesh(), CRUST, CRUST_LIT, OrbitFx.ring(6 - row, (1.2 - 0.1 * row) * sc, (0.18 + 0.66 * row) * sc, Vector3(0.72, 0.6, 0.6) * sc, 0.05 * row, 0.15), life,
					{"spin": 1.9 * (1.0 if row == 0 else -1.0), "enter": 0.18, "leave": 0.2, "from_r": 1.8, "from_y": -0.4, "to_r": 1.4, "to_y": -0.6, "bob": 0.04, "glow": 0.6, "trim": 0.80, "rough": 0.85, "near": 0.6})
			StrandFx.up(on, StrandFx.hoop(), MELT, [[Transform3D(Basis.from_scale(Vector3(1.05, 1, 1.05) * sc), Vector3(0, 0.12, 0)), 0.1, 0.18], [Transform3D(Basis.from_scale(Vector3(1.1, 1, 1.1) * sc), Vector3(0, 0.8 * sc, 0)), 0.14, 0.05 * f]],
					life - 0.14, {"taper": 0.0, "beads": 8.0, "bead_speed": 2.0})
			if f > 2:
				PropFx.play(on, E.boulder(1, "6A584C"), 7, life, 2.5 * sc, func(i: int, t: float) -> Transform3D:
					var a := TAU * i / 7.0 - t * 3.1
					return Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), t * 4.0 + i) * Basis.from_scale(Vector3.ONE * (0.14 + 0.08 * RiseFx.odd(i)) * sc * PropFx.pop(t, life)),
						Vector3(sin(a) * 1.55, 1.2 + 0.25 * sin(a * 2.0), cos(a) * 1.55) * sc), {"rough": 0.9})
		"redline":
			var last := float(ev.get("dur", 7.0))
			var on := AbilityFx.attach_root(u, last)
			if on == null:
				return
			GearFx.tie(on)
			# For as long as it runs the ground stays open under him, and the
			# exhaust burns.
			var pipes := []
			for s: float in [-1.0, 1.0]:
				for i in 2 + f:
					pipes.append([Vector3(0.34 * s, 1.4, -0.42) * sc, 0.6 * sc, (1.0 + 0.12 * f - 0.17 * i) * sc, 0.03 * i, Vector3(0.28 * s, 0.7, -0.65).normalized()])
			FlameFx.light(on, MELT, pipes, last)
			StrandFx.up(on, StrandFx.hoop(), MELT, [[Transform3D(Basis.from_scale(Vector3(1.15, 1, 1.15) * sc), Vector3(0, 0.08, 0)), 0.1, 0.24]], last - 0.1, {"taper": 0.0, "beads": 7.0, "bead_speed": 1.4, "wriggle": 0.04})
			OrbitFx.hang(on, OrbitFx.rock(0), CRUST, GRIT, OrbitFx.ring(3 + 2 * f, 1.45 * sc, 0.5 * sc, Vector3.ONE * 0.26 * sc, 0.1, 0.4, 0.25 * sc), last,
				{"spin": 1.5, "enter": 0.3, "leave": 0.3, "from_r": 0.5, "from_y": -0.6, "to_r": 1.6, "to_y": -0.6, "bob": 0.08, "glow": 0.0, "rough": 0.9, "near": 0.7})
			if f > 2:
				var core := Node3D.new()
				core.position = Vector3(0, 2.75 * sc, -0.2)
				on.add_child(core)
				_core_at(core, Vector3.ZERO, 0.24 * sc, last)


## The drill comes round: the crust tears up in plates with melted rock between
## them and a bright cut through the air.
func _dig(root: Node3D, way: Vector3, far: float, wide: float, f: int) -> void:
	var face := Basis(Vector3.UP, atan2(way.x, way.z))
	var arcs := []
	for i in 1 + f:
		var r := far * (0.96 - 0.12 * i)
		arcs.append([Transform3D(face * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.8 - 0.07 * i, 0)), 0.015 * i, 0.44 - 0.09 * i])
	StrandFx.up(root, StrandFx.arc(wide), MELT, arcs, 0.42, {"draw_time": 0.13})
	var up := []
	var cracks := []
	var puffs := []
	for i in 9:
		var a := (i / 8.0 - 0.5) * wide * 0.92
		var side := face * Vector3(sin(a), 0, cos(a))
		var late := 0.03 + 0.014 * i
		up.append([Transform3D(Basis(Vector3.UP, atan2(side.x, side.z)) * Basis(Vector3.RIGHT, 0.6 + 0.3 * RiseFx.odd(i * 3)) * Basis.from_scale(Vector3(0.8, 0.5 + 0.12 * f + 0.4 * RiseFx.odd(i * 5), 0.8)), side * far * (0.72 + 0.14 * RiseFx.odd(i * 7))), late])
		if i % 2 == 0:
			cracks.append([side * far * 0.18, side * far * 0.95, late])
		puffs.append([side * far * 0.72 + Vector3(0, 0.25, 0), side * 2.2 + Vector3(0, 0.6, 0), 1.1, late])
	_crust(root, up, 0.7)
	FireRock.crack(root, cracks, 0.8, 0.14 + 0.05 * f, MELT)
	FireRock.dust(root, puffs, 0.75, 0.35)
	_grit(root, 6 + 3 * f, Vector3(0, 0.5, 0) + way * far * 0.5, {"aim": way, "ring": 0.5, "out": 4.0})
	E.sparks(root, SPARKS, Vector3(0, 0.5, 0) + way * far * 0.6, 8 + 4 * f, 4.6)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var f := E.form(rec)
	match rec.ground:
		"spanner_swing":
			E.sparks(root, SPARKS, Vector3.ZERO, 8, 4.0)
			_grit(root, 4 + f, Vector3.ZERO, {"size": 0.16, "out": 2.6, "up": 3.4})
		"lug_wrench":
			E.sparks(root, SPARKS, Vector3.ZERO, 8 + 2 * f, 3.6)
			if AbilityFx._ok(src) and AbilityFx.viewer_sees(src):
				var shut := Shell.new()
				shut.victim = u
				shut.holder = src
				shut.form = f
				AbilityFx.spawn_into_world(shut, u.global_position)
		"redline":
			# Each blow goes through the crust.
			var floor_ := Node3D.new()
			floor_.position.y = -1.0 * sc
			root.add_child(floor_)
			_split(floor_, 5 + 2 * f, 0.2, (1.1 + 0.15 * f) * sc, 0.55)
			FlameFx.light(floor_, MELT, FlameFx.ring(4 + 2 * f, 0.55 * sc, 0.6, 1.1 * sc), 0.45)
			_grit(root, 4 + 2 * f, Vector3.ZERO, {"size": 0.17})
			E.sparks(root, SPARKS, Vector3.ZERO, 8 + 3 * f, 4.4)


## Plates of crust that shut round a victim while he swings them over.
class Shell extends Grip:
	var form := 1

	func _ready() -> void:
		var n := 3 + form
		PropFx.play(self, E.boulder(2, "6A584C"), n, LIFE, 3.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * i / n
			var way := Vector3(sin(a), 0.25 * (1.0 if i % 2 == 0 else -1.0), cos(a))
			var r := lerpf(1.7, 0.72, smoothstep(0.0, 0.10, t))
			return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.62, 0.7, 0.30)), way * r), {"rough": 0.9})
		StrandFx.up(self, StrandFx.hoop(), MELT, [[Transform3D(Basis.from_scale(Vector3(0.8, 1, 0.8))), 0.05, 0.12 + 0.06 * form]], LIFE - 0.05, {"taper": 0.0, "beads": 6.0, "bead_speed": 2.0})
		visible = false


## Basic attack: the drill comes down and bites, and rock flies off the point.
func swung(root: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := E.form(rec)
	var reach := clampf(gap - 0.2, 0.9, 1.8)
	E.chop(root, MELT, reach, 0.34, 1 if f == 1 else 2)
	TossFx.fling(root, RiseFx.rock(), CRUST, GRIT, 2 + 2 * f, Vector3(0, -0.2, reach), {"size": 0.12, "out": 2.4, "up": 2.8, "life": 0.55, "heat": 0.3, "rough": 0.9, "metal": 0.0})
	E.sparks(root, SPARKS, Vector3(0, -0.2, reach), 5 + 3 * f, 3.6)
	return true


## The plug of ground has gone up (the model's own recall): a ring of broken
## crust is left, and the light under it goes down and out.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := E.form(rec)
	_crust(root, RiseFx.ring(6 + f, 0.95 * sc, Vector3(0.5, 0.35, 0.5) * sc, 0.6), 1.2)
	_split(root, 5 + 2 * f, 0.5, 1.6 * sc, 1.1)
	_grit(root, 12, Vector3(0, 1.4 * sc, 0), {"ring": 0.6 * sc, "out": 0.7, "up": 1.5, "life": 0.9})
	FireRock.dust(root, PuffFx.ring(11, 0.8 * sc, 0.8 * sc, 1.2, 0.6), 1.0, 0.5)
	return true


## The crust has shut round him. The round stone is left a moment with its last
## light in the seams, then it falls apart.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := E.form(rec)
	FireRock.dust(root, PuffFx.ring(8, 0.9 * sc, 0.7 * sc, 0.6, 0.3, 0.5), 0.9, 0.4)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		PropFx.play(root, E.boulder(0, "6A584C"), 1, 0.95, 2.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.BACK, 0.10 * sin(t * 9.0) * exp(-t * 3.0)) * Basis.from_scale(Vector3.ONE * 1.25 * sc * clampf((0.95 - t) / 0.12, 0.001, 1.0)), Vector3(0, 0.52 * sc, 0)), {"rough": 0.95})
		_split(root, 4 + 2 * f, 0.45 * sc, 1.4 * sc, 1.0, 0.16)
		MomentKit.later(root, 0.85, func() -> void:
			_grit(root, 10 + 2 * f, Vector3(0, 0.5 * sc, 0), {"size": 0.3, "out": 1.8, "up": 1.6, "life": 0.8, "ring": 0.4})
			FireRock.dust(root, PuffFx.ring(9, 0.5 * sc, 0.8 * sc, 1.4, 0.5), 0.9, 0.5)))
	return true
