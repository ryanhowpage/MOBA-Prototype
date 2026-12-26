extends "res://visuals/fx_kits/vesper.gd"
## Winter Sniper (Vesper): white frost and thin blue lines. Her round is a
## needle of ice that leaves snowflakes standing in the air behind it, the mine
## freezes what steps on it, and the lance brings down one great cold line.
## Presentation only.

const Ice := preload("res://visuals/fx_kits/skins/ice.gd")
const FINE := ["2563B4", "8CD4FF", "FFFFFF"]


static func _fine(root: Node3D, lines: Array, life: float, look := {}) -> RayFx.Rays:
	return RayFx.light(root, FINE, lines, life, look)


## The breath she lets go with the shot: a small white cloud the way she aims.
static func _breath(root: Node3D, sc: float, way := Vector3(0, 0.2, 0)) -> void:
	Ice.puffs(root, [[Vector3(0, 1.0, 0.0) * sc, way, 0.34 * sc, 0.0], [Vector3(0.05, 1.05, 0.05) * sc, way * 1.4, 0.44 * sc, 0.06], [Vector3(-0.03, 1.1, 0) * sc, way * 1.8, 0.5 * sc, 0.12]], 0.8, 0.4, {"rise": 0.5})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.ground:
		"breech":
			# The recoil lifts the snow all round her.
			Ice.puffs(root, PuffFx.ring(10, 0.5 * sc, 0.65 * sc, 2.4, 0.5), 0.7, 0.5)
			Ice.heaps(root, RiseFx.ring(7, 0.78 * sc, Vector3(0.45, 0.45, 0.45) * sc), 0.5, 2.5)
			Ice.burst(root, Vector3(0, 0.5, 0) * sc, 9, 2.4, 2.4, 0.18 * sc, 0.8)
			_breath(root, sc)
		"tripfield":
			Ice.puffs(root, PuffFx.ring(6, 0.45 * sc, 0.5 * sc, 1.2, 0.5), 0.5, 0.4)
		"hot_coils":
			_gust(root, sc, 0.7)
			Ice.burst(root, Vector3(0, 0.8, 0) * sc, 16, 2.8, 3.0, 0.22 * sc, 0.9)
			Ice.puffs(root, PuffFx.ring(9, 0.6 * sc, 0.6 * sc, 1.8, 0.6), 0.6, 0.4)
		"lance_bore":
			_fine(root, [RayFx.column(Vector3(0, 0, -0.55) * sc, 0.42 * sc, 11.0, 0.0, Vector3(0, 0, -2.0))], 0.55, {"flow": 9.0, "floor": 0.9 * sc})
			Ice.mark(root, 1.5 * sc, 1.0)
			Ice.puffs(root, PuffFx.ring(12, 0.7 * sc, 1.0 * sc, 4.2, 0.6), 0.9, 0.55)
			Ice.grow(root, RiseFx.ring(8, 1.0 * sc, Vector3(0.28, 0.7, 0.28) * sc, 0.6), 0.75)
			_breath(root, sc)
		_:
			# The third round: frost closes round the barrel and her.
			Ice.shields(root, 3, 0.68 * sc, 1.0 * sc, 0.5 * sc, 0.5, 4.0)
			Ice.puffs(root, PuffFx.ring(5, 0.5 * sc, 0.5 * sc, 1.0, 0.6), 0.5, 0.35)


static func _gust(root: Node3D, sc: float, life: float) -> void:
	StrandFx.up(root, StrandFx.helix(1.4, 1.1), FINE, [[Transform3D(Basis.from_scale(Vector3(0.85, 1.35, 0.85) * sc), Vector3(0, 0.1, 0)), 0.0, 0.2 * sc], [Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.85, 1.35, 0.85) * sc), Vector3(0, 0.1, 0)), 0.08, 0.2 * sc]],
		life, {"wisp": 0.9, "spin": -6.0, "climb": 0.12, "draw_time": minf(life * 0.3, 0.3)})


## The mine: thin blue lines stand on its rim, and a snowflake grows out to
## them as the fuse runs down.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	var wait := maxf(area.delay, 0.05)
	var lines := []
	for i in 12:
		var a := TAU * i / 12.0
		lines.append([Vector3(sin(a), 0, cos(a)) * r * 0.78, Vector3(0, 1.0 - 0.4 * maxf(cos(a), 0.0), 0), 0.10, wait * 0.35 * i / 12.0])
	var fence := _fine(tel, lines, 60.0, {"flow": 3.0, "tip": 0.8, "boil": 0.15})
	fence.power = 0.35
	fence.create_tween().tween_property(fence, "power", 1.4, wait).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	PropFx.play(tel, Ice.flake(0), 1, 60.0, r + 0.5, func(_i: int, t: float) -> Transform3D:
		var on := lerpf(0.25, 1.0, clampf(t / wait, 0.0, 1.0)) * r * 1.5
		return Transform3D(Basis(Vector3.UP, 0.3 * t) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(on, on, 0.8)), Vector3(0, 0.07, 0)), {"glow": 0.9})


## It goes: ice bursts up and outward, and holds.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	Ice.grow(root, RiseFx.ring(7, r * 0.26, Vector3(r * 0.2, r * 0.75, r * 0.2), 0.45), 0.95)
	Ice.grow(root, RiseFx.ring(13, r * 0.64, Vector3(r * 0.16, r * 0.46, r * 0.16), 0.75, 0.05), 0.9)
	Ice.mark(root, r * 0.92, 1.0)
	Ice.shatter(root, Vector3(0, 0.4, 0), 14, r * 1.6, 4.6, 0.26, 0.9)
	Ice.burst(root, Vector3(0, 0.5, 0), 18, r * 2.0, 4.0, 0.26, 1.2)
	Ice.puffs(root, PuffFx.ring(12, r * 0.4, r * 0.55, 2.8, 1.2), 1.0, 0.5)


## Hair Trigger: a gust turns round her with flakes in it.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	_gust(root, sc * 1.05, life)
	Ice.shields(root, 6, 0.92 * sc, 0.75 * sc, 0.34 * sc, life, 5.0, 0.4)
	Ice.puffs(root, PuffFx.ring(6, 0.6 * sc, 0.55 * sc, 0.6, 0.4), 0.9, 0.25)


## A needle of ice on a thin blue line; Orbital Lance's is a long clear lance.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	var big: bool = rec.shape == "orbital_lance"
	var long := 3.4 if big else 1.5
	var girth := w * (0.46 if big else 0.36)
	var fly := Basis(Vector3.RIGHT, PI / 2.0)
	var parts := [[Transform3D(fly * Basis.from_scale(Vector3(girth, long, girth)), Vector3(0, 0, -long * 0.5)), 0.0]]
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		var side := Vector3(cos(a), sin(a), 0)
		parts.append([Transform3D(Basis(side.cross(Vector3.BACK), 0.25) * fly * Basis.from_scale(Vector3(girth * 0.45, long * 0.4, girth * 0.45)), side * girth * 0.55 - Vector3.BACK * long * 0.6), 0.0])
	Ice.grow(node, parts, 60.0, Ice.BLUE, Color.WHITE)
	var back := Vector3.FORWARD
	var lines := [[Vector3(0, 0, 0.6), back * (9.0 if big else 5.0), w * (0.7 if big else 0.4), 0.0]]
	if big:
		for s in [-1.0, 1.0]:
			lines.append([Vector3(s * w * 0.55, 0, 0.2), back * 7.0, w * 0.16, 0.0])
	var tail := _fine(node, lines, 60.0, {"flow": 10.0, "foot": 0.05, "tip": 0.7, "taper": 0.5, "boil": 0.15})
	var grow := Reach.new()
	grow.tail = tail
	grow.long = 9.0 if big else 5.0
	node.add_child(grow)
	PathFx.behind(node, 2.4 if big else 1.9, func(root: Node3D, way: Vector3, n: int) -> void:
		SkinKit.painting = null
		# A snowflake stands in the air where it went through.
		var size := 1.5 if big else 0.8
		var here := Vector3(0, node.global_position.y - root.global_position.y if is_instance_valid(node) else 0.9, 0)
		PropFx.play(root, Ice.flake(0 if big else 1), 1, 0.55, 3.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.BACK, n + t * 2.0) * Basis.from_scale(Vector3(size, size, 1.0) * PropFx.pop(t, 0.55, 0.1, 0.3)), here), {"glow": 1.0})
		if big:
			var side := way.normalized().cross(Vector3.UP)
			var foot := Vector3(0, -root.global_position.y, 0)
			Ice.grow(root, [[Transform3D(Basis(way.normalized(), 0.5) * Basis.from_scale(Vector3(0.36, 0.8, 0.36)), foot + side * 0.6), 0.02], [Transform3D(Basis(way.normalized(), -0.5) * Basis.from_scale(Vector3(0.36, 0.6, 0.36)), foot - side * 0.6), 0.04]], 0.6)
			Ice.puffs(root, [[foot + Vector3(0, 0.2, 0), Vector3.UP * 0.6, 0.9, 0.0]], 0.6, 0.35), 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if rec.ground == "tripfield":
		return
	var k := 1.5 if rec.ground == "lance_bore" else 1.0
	Ice.shatter(root, Vector3.ZERO, 6 if k == 1.0 else 11, 3.0 * k, 2.6, 0.17 * k * sc, 0.6)
	Ice.burst(root, Vector3.ZERO, 8, 2.8 * k, 1.8, 0.22 * k * sc, 0.7)
	if k > 1.0:
		Ice.shields(root, 1, 0.0, 0.1, 2.0 * sc, 0.45, 0.0)


# --------------------------------------------------------- leaving and dying

## The mound went up with her in it. Powder falls off it, once, across the place.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Ice.fall(root, 1.3 * sc, 3.0 * sc, 26, 1.5, 0.15)
	Ice.puffs(root, PuffFx.disc(8, 0.7 * sc, 0.7 * sc, 0.4), 1.1, 0.45)
	return true


## The snow has closed over her: more of it falls, and in the morning there is
## only a hump, then none.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	Ice.fall(root, 1.3 * sc, 2.8 * sc, 24, 1.8, 0.14)
	MomentKit.later(root, VoyagerMoments.BODY_GONE - 0.1, func() -> void:
		SkinKit.painting = null
		Ice.heaps(root, [[Transform3D(Basis.from_scale(Vector3(0.95, 0.6, 1.5) * sc), Vector3(0, 0, 0.1)), 0.0], [Transform3D(Basis.from_scale(Vector3(0.6, 0.4, 0.8) * sc), Vector3(0.3, 0, -0.3) * sc), 0.05]], 1.0, 2.5)
		Ice.puffs(root, PuffFx.ring(9, 0.5 * sc, 0.6 * sc, 0.7, 0.4), 1.0, 0.45)
		Ice.fall(root, 1.0 * sc, 1.8 * sc, 10, 1.3, 0.13))
	return true


## The line behind a round, only as long as the round has flown: it never
## reaches back past the muzzle.
class Reach extends Node3D:
	var tail: Node3D
	var long := 5.0
	var _flown := 0.0
	var _was := Vector3.INF

	func _process(_delta: float) -> void:
		var here := global_position
		if _was != Vector3.INF:
			_flown += _was.distance_to(here)
		_was = here
		if is_instance_valid(tail):
			tail.scale.z = clampf(_flown / long, 0.05, 1.0)
