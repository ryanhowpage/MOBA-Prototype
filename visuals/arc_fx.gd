class_name ArcFx
extends RefCounted
## Lightning for ability effects (visuals/shaders/fx_arc.gdshader): bolts that
## jump to a new path many times a second, like the lightning on the Voyager
## models. A bolt is [from, to, width in m of the band it jumps about in,
## delay in seconds], and any number draw in one go. Colors are
## [glow, body, heart], as in StrandFx.

const SHADER := preload("res://visuals/shaders/fx_arc.gdshader")

static var _quad: QuadMesh


## Any number of bolts in one draw.
class Bolts extends MultiMeshInstance3D:
	var mat: ShaderMaterial
	var age := 0.0
	## When its last piece is over (RiseFx.over_by). It stops then: nothing draws or runs it.
	var ends := INF
	## How high it reaches off the deck.
	var tall := 0.0

	func _process(delta: float) -> void:
		age += delta
		if age > ends:
			RiseFx.stop_drawing(self)
			set_process(false)
			return
		mat.set_shader_parameter("age", age)


## Strikes `bolts` under `root` for `life` seconds each. `flicker` (0 to 1) is
## how much of that time a bolt is dark between strikes. `look` sets the
## shader's strikes and power.
static func strike(root: Node3D, colors: Array, bolts: Array, life: float, flicker := 0.2, look := {}) -> Bolts:
	colors = SkinKit.toned_all(colors)
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
		_quad.center_offset = Vector3(0, 0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad
	mm.instance_count = bolts.size()
	var reach := AABB(bolts[0][0] if not bolts.is_empty() else Vector3.ZERO, Vector3.ZERO)
	var ends := 0.0
	for i in bolts.size():
		var b: Array = bolts[i]
		mm.set_instance_transform(i, _span(b[0], b[1], b[2]))
		var when := Color(b[3] if b.size() > 3 else 0.0, maxf(life * (0.8 + 0.4 * RiseFx.odd(i * 7 + 1)), 0.05), RiseFx.odd(i * 3 + 5), flicker)
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		reach = reach.expand(b[0]).expand(b[1])
	var out := Bolts.new()
	out.name = "Bolts"
	out.multimesh = mm
	out.ends = ends
	out.custom_aabb = reach.grow(1.0)
	out.tall = reach.end.y
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.mat = ShaderMaterial.new()
	out.mat.shader = SHADER
	for i in 3:
		out.mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(colors[i]))
	for k: String in look:
		out.mat.set_shader_parameter(k, look[k])
	out.material_override = out.mat
	root.add_child(out)
	return out


## Bolts that crawl over the deck from the middle out to `r`, `up` high in
## between: each leaps in two jumps, so it hugs the floor.
static func crawl(count: int, r: float, width: float, up := 0.5, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.7 * RiseFx.odd(i * 5 + count)) / count
		var bend := a + 0.7 * (RiseFx.odd(i * 3) - 0.5)
		var mid := Vector3(sin(a), 0, cos(a)) * r * 0.5 + Vector3(0, up * (0.5 + 0.7 * RiseFx.odd(i * 11)), 0)
		var far := Vector3(sin(bend), 0, cos(bend)) * r * (0.82 + 0.16 * RiseFx.odd(i * 7)) + Vector3(0, 0.08, 0)
		var late := delay + 0.05 * RiseFx.odd(i * 13)
		out.append([Vector3(0, 0.7 * up + 0.2, 0), mid, width, late])
		out.append([mid, far, width * 0.8, late + 0.03])
	return out


## Short bolts standing in a ring `r` wide that lean in to `top` above it.
static func cage(count: int, r: float, tall: float, width: float, top := 0.35, delay := 0.0) -> Array:
	var out := []
	for i in count:
		var a := TAU * (i + 0.4 * RiseFx.odd(i * 5 + 3)) / count
		var side := Vector3(sin(a), 0, cos(a))
		var high := tall * (0.75 + 0.45 * RiseFx.odd(i * 3 + 2)) * (1.0 - 0.35 * maxf(side.z, 0.0))
		out.append([side * r + Vector3(0, 0.05, 0), side * r * top + Vector3(0, high, 0), width, delay + 0.06 * RiseFx.odd(i * 7)])
	return out


## Lightning between two units that follows both for `life` seconds. It never
## points at someone the viewer can't see.
static func link(from: Node3D, to: Node3D, colors: Array, life: float, width := 0.5, from_up := 1.1, to_up := 1.0) -> Link:
	colors = SkinKit.toned_all(colors)
	var l := Link.new()
	l.from = from
	l.to = to
	l.from_up = from_up
	l.to_up = to_up
	l.life = life
	l.width = width
	if not AbilityFx.spawn_into_world(l, Vector3.ZERO):
		return null
	l.bolts = strike(l, colors, [[Vector3.ZERO, Vector3.UP, width], [Vector3.ZERO, Vector3.UP, width * 0.7]], life, 0.1)
	l.bolts.custom_aabb = AABB(Vector3(-0.6, 0, -0.6), Vector3(1.2, 1, 1.2)).grow(0.5)
	l._process(0.0)
	return l


class Link extends Node3D:
	var from: Node3D
	var to: Node3D
	var from_up := 1.1
	var to_up := 1.0
	var life := 0.4
	var width := 0.5
	var bolts: Bolts
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t > life or not AbilityFx._ok(from) or not AbilityFx._ok(to):
			queue_free()
			return
		visible = AbilityFx.viewer_sees(from) and AbilityFx.viewer_sees(to)
		if not visible:
			return
		var a := from.global_position + Vector3(0, from_up, 0)
		var b := to.global_position + Vector3(0, to_up, 0)
		if a.distance_to(b) < 0.05:
			visible = false
			return
		bolts.global_transform = ArcFx._span(a, b, 1.0)


static func _span(a: Vector3, b: Vector3, width: float) -> Transform3D:
	var way := b - a
	var dist := way.length()
	var far := maxf(dist, 0.01)
	# Two ends on one spot still need a sound direction.
	way = way / dist if dist > 0.0001 else Vector3.UP
	var turn := Basis(Quaternion(Vector3.UP, way)) if way.y > -0.999 else Basis(Vector3.RIGHT, PI)
	return Transform3D(turn * Basis.from_scale(Vector3(width, far, width)), a)
