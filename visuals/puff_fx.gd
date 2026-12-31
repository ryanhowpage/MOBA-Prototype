class_name PuffFx
extends RefCounted
## Clouds for ability effects: dust, snow, steam, gas and foam that billow out,
## slow down and thin away (visuals/shaders/fx_puff.gdshader). A cloud is a list
## of puffs, each [where it starts, which way it is thrown (m/s), how wide it
## gets (m), delay in seconds], and draws in one go. For fire use FlameFx.

const SHADER := preload("res://visuals/shaders/fx_puff.gdshader")

static var _quad: QuadMesh


## One cloud: any number of puffs in one draw.
class Cloud extends MultiMeshInstance3D:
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


## Throws `puffs` out under `root`, each lasting about `life` seconds, colored
## `low` underneath and `high` where the light falls. `thick` is how much they
## hide (0 to 1). `look` sets any of the shader's drag, grow, rise, dense, glow.
static func burst(root: Node3D, low: Color, high: Color, puffs: Array, life: float, thick := 0.7, look := {}) -> Cloud:
	low = SkinKit.toned(low)
	high = SkinKit.toned(high)
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.size = Vector2(1, 1)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad
	mm.instance_count = puffs.size()
	var drag := maxf(look.get("drag", 3.0), 0.01)
	var reach := AABB()
	var ends := 0.0
	for i in puffs.size():
		var p: Array = puffs[i]
		var size: float = p[2]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3(size, 0, 0), p[1], Vector3(0, 0, 1)), p[0]))
		var when := Color(p[3], life * (0.8 + 0.4 * RiseFx.odd(i * 5 + 3)), RiseFx.odd(i * 3 + 1), thick)
		mm.set_instance_custom_data(i, when)
		ends = RiseFx.over_by(ends, when)
		reach = reach.expand(p[0]).expand(p[0] + p[1] / drag)
	var cloud := Cloud.new()
	cloud.name = "Puffs"
	cloud.multimesh = mm
	cloud.ends = ends
	cloud.custom_aabb = reach.grow(2.0)
	cloud.tall = reach.end.y + 0.3
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.mat = ShaderMaterial.new()
	cloud.mat.shader = SHADER
	cloud.mat.set_shader_parameter("sheet", MoteLook.SHEET)
	cloud.mat.set_shader_parameter("low", low)
	cloud.mat.set_shader_parameter("high", high)
	for k: String in look:
		cloud.mat.set_shader_parameter(k, look[k])
	cloud.material_override = cloud.mat
	root.add_child(cloud)
	return cloud


## `count` puffs `size` wide standing in a ring `r` wide, thrown `out` m/s away
## from the middle and `up` m/s off the deck. The ones nearest the camera (+Z)
## are smaller and stay low, so they don't hide who is inside.
static func ring(count: int, r: float, size: float, out: float, up: float, delay := 0.0) -> Array:
	var puffs := []
	for i in count:
		var odd := RiseFx.odd(i * 3 + count)
		var a := TAU * (i + 0.6 * odd) / count
		var way := Vector3(cos(a), 0, sin(a))
		var near := maxf(way.z, 0.0)
		puffs.append([way * r * (0.8 + 0.35 * RiseFx.odd(i + 7)) + Vector3(0, size * 0.22, 0),
			way * out * (0.7 + 0.6 * odd) + Vector3.UP * up * (0.6 + 0.8 * RiseFx.odd(i * 7)) * (1.0 - 0.6 * near),
			size * (0.75 + 0.5 * RiseFx.odd(i * 5)) * (1.0 - 0.3 * near), delay + 0.06 * odd])
	return puffs


## `count` puffs filling a disc `r` wide, drifting `drift` m/s around it.
static func disc(count: int, r: float, size: float, drift := 0.0, delay := 0.0) -> Array:
	var puffs := []
	for i in count:
		var a := i * 2.39996
		var way := Vector3(cos(a), 0, sin(a))
		var near := maxf(way.z, 0.0)
		puffs.append([way * r * sqrt((i + 0.5) / count) + Vector3(0, size * (0.2 + 0.2 * RiseFx.odd(i)), 0),
			way.cross(Vector3.UP) * drift * (0.6 + 0.8 * RiseFx.odd(i * 3)),
			size * (0.75 + 0.5 * RiseFx.odd(i * 5)) * (1.0 - 0.25 * near), delay + 0.12 * RiseFx.odd(i * 7)])
	return puffs


## Leaves a puff or two every `step` meters behind `target` as it moves, in
## the low and high colors given. Set the rest on what it returns. The trail
## goes when `target` does, or with the dash if `dashing` is set.
static func trail(target: Node3D, low: Color, high: Color, step: float) -> Trail:
	low = SkinKit.toned(low)
	high = SkinKit.toned(high)
	var t := Trail.new()
	t.target = target
	t.low = low
	t.high = high
	t.step = step
	return t if AbilityFx.spawn_into_world(t, target.global_position) else null


class Trail extends Node3D:
	var target: Node3D
	var low: Color
	var high: Color
	var step := 0.6
	var size := 0.6
	var count := 3
	var life := 0.7
	var thick := 0.55
	## How fast each puff is thrown to the sides and up, m/s.
	var out := 0.8
	var up := 0.7
	## Only while `target` dashes.
	var dashing := false
	## Goes with this node too, when set.
	var keeper = self
	## Called with (where, which way) for every step, to leave more than dust.
	var each := Callable()
	var _last := Vector3.INF
	var _n := 0
	var _dash_watch := AbilityFx.DashWatch.new()
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if not AbilityFx._ok(target) or not is_instance_valid(keeper) or (dashing and _dash_watch.over(target, _t)):
			queue_free()
			return
		var here := Vector3(target.global_position.x, 0, target.global_position.z)
		var way := here - _last
		# A blink or a respawn is not a trail.
		if _last == Vector3.INF or way.length() > 6.0:
			_last = here
			return
		if way.length() < step:
			return
		var from := _last
		_last = here
		_n += 1
		# Nothing where the viewer can't see: an enemy in the fog stays hidden.
		if (target is Unit and not AbilityFx.viewer_sees(target)) or ("team" in target and not Game.viewer_sees_landing(int(target.team), from)):
			return
		var root := AbilityFx.spawn_root(from, life * 1.3)
		if root == null:
			return
		root.name = "TrailPuffs"
		way = way.normalized()
		var side := way.cross(Vector3.UP)
		var puffs := []
		for i in count:
			var odd := RiseFx.odd(_n * 7 + i * 3)
			var s := (float(i) + 0.5) / count * 2.0 - 1.0
			puffs.append([side * s * size * 0.6 + way * (odd - 0.5) * step + Vector3(0, size * 0.25, 0),
				side * s * out - way * 0.4 + Vector3.UP * up * (0.5 + odd), size * (0.7 + 0.6 * odd), 0.0])
		PuffFx.burst(root, low, high, puffs, life, thick)
		if each.is_valid():
			each.call(root, way)
