extends RefCounted
## What Wingman's skins send up in the air: a small saucer, a manta and a
## winged horse for Scramble, and what they fly like. Presentation only.

const Base := preload("res://visuals/fx_kits/wingman.gd")

static var _mats := {}


static func _look(glow: float, rough: float, metal := 0.0) -> ShaderMaterial:
	var key := "%s/%s/%s" % [glow, rough, metal]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = PropFx.SHADER
		m.set_shader_parameter("glow", glow)
		m.set_shader_parameter("rough", rough)
		m.set_shader_parameter("metal", metal)
		_mats[key] = m
	return _mats[key]


## A small flier over an ally in place of the fighter. `hull` stays level, and
## `wings` (left, right) beat at `beat` a second. The kit that sent it hangs its
## light on it: kit.trim(flier).
class Flier extends Base.Escort:
	var hull: Mesh
	var wing: Mesh
	var size := 1.0
	var beat := 0.0
	var wide := 0.5
	var glow := 1.2
	var rough := 0.5
	var metal := 0.0
	## Where the wings hinge, for the left one.
	var hinge := Vector3.ZERO
	## How fast the hull turns about itself (a saucer).
	var whirl := 0.0
	var ring := ["8A5518", "FFCB7A", "FFF6E6"]
	var _wings: Array[MeshInstance3D] = []
	var _shell: MeshInstance3D

	func _dress() -> void:
		_shell = _part(hull)
		if wing != null:
			for s: float in [1.0, -1.0]:
				var w := _part(wing)
				w.position = Vector3(hinge.x * s, hinge.y, hinge.z)
				w.scale = Vector3(s, 1, 1)
				_wings.append(w)
		_body.scale = Vector3.ONE * size
		StrandFx.up(_shield, StrandFx.hoop(), ring, [[Transform3D(Basis.from_scale(Vector3(0.62, 1, 0.62)), Vector3.ZERO), 0.0, 0.09]], 600.0, {"taper": 0.0, "beads": 8.0, "bead_power": 1.2})
		if kit.has_method("trim"):
			kit.trim(self)

	func _part(mesh: Mesh) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = load("res://visuals/fx_kits/skins/wing.gd")._look(glow, rough, metal)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(mi)
		return mi

	func body() -> Node3D:
		return _body

	func _process(delta: float) -> void:
		super(delta)
		if whirl != 0.0:
			_shell.rotation.y += whirl * delta
		for i in _wings.size():
			var s := 1.0 if i == 0 else -1.0
			# Down fast, up slowly, harder while it climbs away.
			var a := _t * beat * TAU
			_wings[i].rotation.z = s * wide * (sin(a + 0.35 * sin(a)) + 0.15)


# ------------------------------------------------------------------ saucer

## A chrome saucer 1 m across with a glass bump and six round lights.
static func saucer() -> ArrayMesh:
	return PropFx.made("wing_saucer", func(st: SurfaceTool) -> void:
		var chrome := PropFx.paint("DCE2EE", 0.10)
		var dark := PropFx.paint("8F97AC", 0.05)
		var violet := PropFx.paint("8A62C4", 0.35)
		PropFx.lathe(st, [[0.001, -0.12, dark], [0.20, -0.11, chrome], [0.44, -0.035, violet], [0.50, 0.0, violet], [0.47, 0.035, chrome], [0.20, 0.11, dark], [0.18, 0.13, PropFx.paint("CDB8FF", 0.55)],
			[0.15, 0.24, PropFx.paint("E9DEFF", 0.6)], [0.08, 0.30, PropFx.paint("F6F1FF", 0.6)], [0.001, 0.32, chrome]], 20)
		PropFx.lathe(st, [[0.001, -0.17, PropFx.paint("FFF0A0", 1.4)], [0.10, -0.155, PropFx.paint("FFF0A0", 1.4)], [0.14, -0.12, dark]], 14)
		for i in 8:
			var a := TAU * i / 8.0
			PropFx.box(st, Vector3(cos(a) * 0.40, 0.045, sin(a) * 0.40), Vector3(0.075, 0.05, 0.075), PropFx.paint("FFF0A0", 1.5), 0.6))


# ------------------------------------------------------------------- manta

## A manta's body 1 m long, nose to +Z: ink black above, white below.
static func manta() -> ArrayMesh:
	return PropFx.made("wing_manta", func(st: SurfaceTool) -> void:
		var top := PropFx.paint("2A3440", 0.12)
		var low := PropFx.paint("EDF6F2", 0.35)
		var rows := [[0.03, 0.40], [0.13, 0.32], [0.17, 0.12], [0.15, -0.12], [0.08, -0.30], [0.02, -0.42]]
		for i in rows.size() - 1:
			var a: Array = rows[i]
			var b: Array = rows[i + 1]
			var n := 10
			for k in n:
				var x0 := TAU * k / n
				var x1 := TAU * (k + 1) / n
				var at := func(r: Array, x: float) -> Vector3: return Vector3(cos(x) * r[0], sin(x) * r[0] * 0.42, r[1])
				PropFx.face(st, [at.call(a, x0), at.call(a, x1), at.call(b, x1), at.call(b, x0)], top if sin((x0 + x1) * 0.5) > -0.2 else low)
		# The head fins and the long tail.
		for s: float in [-1.0, 1.0]:
			for f: float in [1.0, -1.0]:
				var fin := [Vector3(0.05 * s, 0.01 * f, 0.36), Vector3(0.13 * s, 0.01 * f, 0.34), Vector3(0.14 * s, -0.03 + 0.008 * f, 0.50), Vector3(0.09 * s, -0.04 + 0.008 * f, 0.54)]
				if f * s < 0.0:
					fin.reverse()
				PropFx.face(st, fin, top)
			PropFx.box(st, Vector3(0.09 * s, 0.03, 0.27), Vector3(0.03, 0.03, 0.03), PropFx.paint("FFF4D8", 1.2))
		PropFx.box(st, Vector3(0, 0, -0.66), Vector3(0.022, 0.022, 0.52), top)
		for p: Array in [[0.05, 0.05], [-0.05, 0.05], [0.0, -0.08]]:
			PropFx.box(st, Vector3(p[0], 0.066, p[1]), Vector3(0.035, 0.012, 0.035), PropFx.paint("DDF6EE", 0.8)))


## Its left wing, out along +X from the body: 0.55 m.
static func manta_wing() -> ArrayMesh:
	return PropFx.made("wing_manta_wing", func(st: SurfaceTool) -> void:
		var rim := [Vector3(0, 0, 0.30), Vector3(0.22, 0.01, 0.22), Vector3(0.45, 0.03, 0.02), Vector3(0.60, 0.05, -0.20), Vector3(0.36, 0.02, -0.16), Vector3(0.14, 0.0, -0.18), Vector3(0, 0, -0.22)]
		for f: float in [1.0, -1.0]:
			var pts := rim.map(func(v: Vector3) -> Vector3: return v + Vector3(0, 0.014 * f * (1.0 - v.x), 0))
			if f > 0.0:
				pts.reverse()
			PropFx.face(st, pts, PropFx.paint("2A3440", 0.12) if f > 0.0 else PropFx.paint("EDF6F2", 0.35))
		for p: Array in [[0.20, 0.08], [0.34, -0.02], [0.14, -0.06]]:
			PropFx.box(st, Vector3(p[0], 0.026, p[1]), Vector3(0.035, 0.012, 0.035), PropFx.paint("DDF6EE", 0.8)))


# ------------------------------------------------------------------- horse

## The stars of the winged horse in profile, nose to +X, about 1.1 long, and the
## lines that join them.
const STARS := [Vector2(0.55, 0.27), Vector2(0.40, 0.46), Vector2(0.27, 0.24), Vector2(0.10, 0.16), Vector2(-0.12, 0.13), Vector2(-0.34, 0.16), Vector2(-0.58, -0.02),
	Vector2(0.27, -0.02), Vector2(0.47, -0.10), Vector2(0.42, -0.27), Vector2(-0.28, -0.08), Vector2(-0.44, -0.20), Vector2(-0.62, -0.34), Vector2(-0.02, 0.42), Vector2(-0.30, 0.66)]
const LINKS := [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [5, 6], [2, 7], [7, 8], [8, 9], [7, 10], [10, 5], [10, 11], [11, 12], [3, 13], [13, 14], [14, 4]]


## The horse's stars around `at`, `size` across, standing up toward the camera;
## `turn` faces it the other way.
static func star_places(at: Vector3, size: float, turn := 1.0) -> Array:
	var out := []
	for p: Vector2 in STARS:
		out.append(at + Vector3(p.x * turn, (p.y - 0.12) * 0.86, -(p.y - 0.12) * 0.5) * size)
	return out


## A small horse 1 m long, nose to +Z, in form `f`: carved wood on a brass
## pole, white and silver, or night with gold lines.
static func horse(f: int) -> ArrayMesh:
	return PropFx.made("wing_horse_%d" % f, func(st: SurfaceTool) -> void:
		var coat := PropFx.paint(["F3E3C0", "F6F7FB", "2C2350"][f - 1], [0.12, 0.30, 0.35][f - 1])
		var mane := PropFx.paint(["C98A2E", "C9D0E0", "FFDf9A"][f - 1], [0.25, 0.35, 1.3][f - 1])
		var hoof := PropFx.paint(["9A6A2A", "B08A50", "FFD27A"][f - 1], [0.1, 0.1, 1.2][f - 1])
		var cut := func(outline: Array, thick: float, col: Color, x := 0.0) -> void:
			# Drawn in profile (forward, up), then turned to face +Z.
			var rim := PackedVector2Array(outline)
			if Geometry2D.is_polygon_clockwise(rim):
				rim.reverse()
			var tris := Geometry2D.triangulate_polygon(rim)
			for s: float in [1.0, -1.0]:
				for i in range(0, tris.size(), 3):
					var tri := []
					for k in 3:
						var v := rim[tris[i + k]]
						tri.append(Vector3(x + s * thick * 0.5, v.y, v.x))
					if s > 0.0:
						tri.reverse()
					PropFx.face(st, tri, col)
			for i in rim.size():
				var a := rim[i]
				var b := rim[(i + 1) % rim.size()]
				var h := thick * 0.5
				PropFx.face(st, [Vector3(x - h, a.y, a.x), Vector3(x + h, a.y, a.x), Vector3(x + h, b.y, b.x), Vector3(x - h, b.y, b.x)], col)
		cut.call([Vector2(0.30, 0.14), Vector2(0.32, 0.0), Vector2(0.22, -0.10), Vector2(-0.05, -0.10), Vector2(-0.28, -0.12), Vector2(-0.38, 0.0), Vector2(-0.36, 0.14), Vector2(-0.20, 0.19), Vector2(0.10, 0.15)], 0.20, coat)
		cut.call([Vector2(0.12, 0.13), Vector2(0.30, 0.02), Vector2(0.38, 0.22), Vector2(0.52, 0.18), Vector2(0.57, 0.26), Vector2(0.44, 0.40), Vector2(0.40, 0.49), Vector2(0.36, 0.42), Vector2(0.26, 0.36)], 0.13, coat)
		cut.call([Vector2(0.06, 0.14), Vector2(0.14, 0.12), Vector2(0.30, 0.38), Vector2(0.37, 0.43), Vector2(0.33, 0.50), Vector2(0.20, 0.44), Vector2(0.09, 0.30)], 0.06, mane)
		cut.call([Vector2(-0.34, 0.15), Vector2(-0.36, 0.05), Vector2(-0.52, -0.02), Vector2(-0.68, -0.18), Vector2(-0.64, 0.04), Vector2(-0.50, 0.17)], 0.07, mane)
		for s: float in [-1.0, 1.0]:
			var on := 0.065 * s
			var lift := 0.05 if s > 0.0 else 0.0
			cut.call([Vector2(0.20, 0.0), Vector2(0.31, 0.0), Vector2(0.50, -0.06 + lift), Vector2(0.44, -0.22 + lift), Vector2(0.38, -0.21 + lift), Vector2(0.41, -0.09 + lift), Vector2(0.24, -0.10)], 0.06, coat, on)
			cut.call([Vector2(0.44, -0.22 + lift), Vector2(0.38, -0.21 + lift), Vector2(0.37, -0.29 + lift), Vector2(0.45, -0.30 + lift)], 0.07, hoof, on)
			cut.call([Vector2(-0.24, 0.0), Vector2(-0.37, 0.02), Vector2(-0.48, -0.17), Vector2(-0.62, -0.28 - lift), Vector2(-0.58, -0.33 - lift), Vector2(-0.41, -0.21), Vector2(-0.24, -0.10)], 0.07, coat, on)
			cut.call([Vector2(-0.62, -0.28 - lift), Vector2(-0.58, -0.33 - lift), Vector2(-0.66, -0.40 - lift), Vector2(-0.71, -0.34 - lift)], 0.075, hoof, on)
		if f == 1:
			PropFx.box(st, Vector3(0, 0.05, 0.02), Vector3(0.035, 1.35, 0.035), PropFx.paint("E0AE4A", 0.4))
			PropFx.box(st, Vector3(0, 0.18, 0.0), Vector3(0.22, 0.05, 0.22), PropFx.paint("7A3B6A", 0.2))
			PropFx.box(st, Vector3(0, 0.74, 0.02), Vector3(0.08, 0.08, 0.08), PropFx.paint("FFE9A8", 1.4))
		if f == 3:
			for p: Vector2 in STARS.slice(0, 13):
				PropFx.box(st, Vector3(0.0, p.y, p.x), Vector3(0.24, 0.045, 0.045), PropFx.paint("FFF3D0", 1.8)))


## Its left wing, out along +X and swept back: flat boards, feathers or layers
## of gold light.
static func horse_wing(f: int) -> ArrayMesh:
	return PropFx.made("wing_horse_wing_%d" % f, func(st: SurfaceTool) -> void:
		var rows: int = [3, 6, 6][f - 1]
		for i in rows:
			var u := float(i) / (rows - 1)
			var way := Vector3(cos(lerpf(0.15, 1.05, u)), lerpf(0.42, 0.10, u), -sin(lerpf(0.15, 1.05, u))).normalized()
			var side := way.cross(Vector3.UP).normalized() * lerpf(0.055, 0.075, u) * (1.6 if f == 1 else 1.0)
			var from := Vector3(0.05 + 0.03 * u, 0.02, 0.10 - 0.18 * u)
			var ln := lerpf(0.72, 0.36, u)
			var a := from - side * 0.6
			var tip := from + way * ln
			var pts := [a, from + side * 0.6, from + way * ln * 0.8 + side, tip, from + way * ln * 0.8 - side]
			var hex: String = [["E9C27A", "F3E3C0", "E9C27A"][i % 3] if f == 1 else "", ["FFFFFF", "E3E8F2"][i % 2], ["FFE7A8", "F0B95A"][i % 2]][f - 1]
			var col := PropFx.paint(hex, [0.2, 0.45, 1.2][f - 1])
			PropFx.face(st, pts, col)
			pts.reverse()
			PropFx.face(st, pts, col))
