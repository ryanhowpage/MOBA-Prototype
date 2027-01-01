class_name KeepFx
extends RefCounted
## Castle pieces for the Iron Court skins' ability effects: iron chains that
## follow both their ends, star shields, banners, block walls and towers of see-through
## stone, and a portcullis. Colors are the caller's; nothing here is toned.

const STEEL := Color("C3CCD8")
const IRON := Color("4A4E58")
const GOLD := Color("E6B54A")
const IVORY := Color("F0E6CE")
## The court's cloth. Kept off both teams' reds.
const WINE := Color("87295F")


## A chain of real links between two units, or a unit and a shot. It is hidden
## and let go of like any cord (StrandFx.Cord).
class Chain extends StrandFx.Cord:
	const STEP := 0.21
	const MOST := 80
	var links: MultiMesh
	var fat := 1.0

	func _process(delta: float) -> void:
		super(delta)
		if is_queued_for_deletion() or not visible or links == null:
			return
		var a := from.global_position + Vector3(0, from_up, 0)
		var b := to.global_position + Vector3(0, to_up, 0)
		b = a.lerp(b, clampf(_t / maxf(pay_out, 0.01), 0.0, 1.0))
		var far := a.distance_to(b)
		var n := clampi(ceili(far / (STEP * fat)), 1, MOST)
		links.visible_instance_count = n
		var gone := 1.0 - smoothstep(life - 0.15, life, _t)
		var last := a
		for i in n:
			var t := float(i + 1) / n
			var p := a.lerp(b, t) - Vector3(0, sin(PI * t) * sag * minf(far / 4.0, 1.0), 0)
			var way := (p - last).normalized() if p.distance_to(last) > 0.001 else Vector3.UP
			var turn := Basis(Quaternion(Vector3.UP, way)) if way.y > -0.999 else Basis(Vector3.RIGHT, PI)
			links.set_instance_transform(i, Transform3D(turn * Basis(Vector3.UP, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3.ONE * fat * maxf(gone, 0.01)), (p + last) * 0.5))
			last = p


## Chains `from` to `to`; null when either end is gone.
static func chain(from, to, life: float, color: Color, fat := 1.0) -> Chain:
	if not StrandFx.Cord._tied(from) or not StrandFx.Cord._tied(to):
		return null
	var c := Chain.new()
	c.from = from
	c.to = to
	c.life = life
	c.fat = fat
	c.visible = c._seen(from) and c._seen(to)
	if not AbilityFx.spawn_into_world(c, from.global_position):
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = link()
	mm.instance_count = Chain.MOST
	mm.visible_instance_count = 0
	c.links = mm
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.top_level = true
	mi.custom_aabb = AABB(Vector3(-200, -5, -200), Vector3(400, 20, 400))
	mi.material_override = DarkRelay.hull_mat(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	return c


## One link, standing along Y.
static func link() -> ArrayMesh:
	return GearFx._made("keep_link", func() -> Array:
		return [[GearFx._ring(0.055, 0.105, 12, 6), Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.85, 1.0, 1.45)), Vector3.ZERO)]])


## A grapnel flying toward +Z: a ringed shank and four flukes.
static func grapnel() -> ArrayMesh:
	return GearFx._made("keep_grapnel", func() -> Array:
		var parts := [[GearFx._cyl(0.09, 0.09, 0.95, 8), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.05))],
			[GearFx._cyl(0.02, 0.17, 0.34, 8), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.68))],
			[GearFx._ring(0.08, 0.17, 12, 6), Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, 0, -0.52))]]
		for i in 4:
			var side := Basis(Vector3.BACK, TAU * i / 4.0 + PI / 4.0)
			var pts := [Vector3(0, 0.05, 0.5), Vector3(0, 0.30, 0.46), Vector3(0, 0.50, 0.24), Vector3(0, 0.56, -0.06), Vector3(0, 0.50, -0.30)]
			for k in 4:
				parts.append(GearFx._limb(side * pts[k], side * pts[k + 1], 0.13 - 0.025 * k, 0.13 - 0.025 * k))
		return parts)


static func star_corners(points := 8, big := 0.5, small := 0.2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points * 2:
		var a := PI * 0.5 + PI * i / points
		out.append(Vector2(cos(a), sin(a)) * (small if i % 2 == 1 else big))
	return out


## The eight-point star of the court, as a line of light one unit wide.
static func star_sign() -> ArrayMesh:
	return StrandFx.sign_of("keep_star", Array(star_corners()))


## The star shield under `root`, face along +Z, one unit wide.
static func shield(root: Node3D, size: float) -> Node3D:
	var n := Node3D.new()
	root.add_child(n)
	var outline := PackedVector2Array([Vector2(-0.44, 0.5), Vector2(0.44, 0.5), Vector2(0.46, 0.05), Vector2(0.30, -0.34), Vector2(0, -0.62), Vector2(-0.30, -0.34), Vector2(-0.46, 0.05)])
	var field := PackedVector2Array()
	for p in outline:
		field.append(p * 0.84)
	var cross := PackedVector2Array([Vector2(-0.06, 0.42), Vector2(0.06, 0.42), Vector2(0.06, 0.06), Vector2(0.38, 0.06), Vector2(0.38, -0.05), Vector2(0.06, -0.05), Vector2(0.06, -0.46), Vector2(0, -0.52),
		Vector2(-0.06, -0.46), Vector2(-0.06, -0.05), Vector2(-0.38, -0.05), Vector2(-0.38, 0.06), Vector2(-0.06, 0.06)])
	var at := Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO)
	GearFx.prop(n, RiseFx.cut("keep_shield_rim", outline, 0.09), STEEL, at)
	woven(GearFx.prop(n, RiseFx.cut("keep_shield_field", field, 0.13), WINE, at))
	woven(GearFx.prop(n, RiseFx.cut("keep_shield_cross", cross, 0.15), IVORY, at))
	GearFx.prop(n, RiseFx.cut("keep_shield_star", star_corners(8, 0.27, 0.11), 0.20), GOLD, at, 0.5, GOLD)
	return n


## Takes the metal's shine off a part, so it reads as cloth or paint. `sheer`
## cloth can hang in front of a Voyager without the game drawing them through it.
static func woven(part: MeshInstance3D, sheer := false) -> void:
	var mat := part.material_override as StandardMaterial3D
	if mat != null:
		mat.metallic = 0.0
		mat.metallic_specular = 0.1
		mat.roughness = 1.0
		if sheer:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color.a = 0.88


## A pole one unit tall, and the cloth and the star that hang on it.
static func pole() -> ArrayMesh:
	return GearFx._made("keep_pole", func() -> Array:
		return [[GearFx._cyl(0.014, 0.018, 0.98, 6), Transform3D(Basis.IDENTITY, Vector3(0, 0.49, 0))],
			[GearFx._box(0.34, 0.022, 0.022), Transform3D(Basis.IDENTITY, Vector3(0, 0.90, 0.02))],
			[GearFx._ball(0.032, 8, 4), Transform3D(Basis.IDENTITY, Vector3(0, 0.98, 0))]])


static func cloth() -> ArrayMesh:
	return RiseFx.cut("keep_cloth", PackedVector2Array([Vector2(-0.15, 0.89), Vector2(0.15, 0.89), Vector2(0.15, 0.34), Vector2(0, 0.44), Vector2(-0.15, 0.34)]), 0.05)


static func cloth_star() -> ArrayMesh:
	var pts := star_corners(8, 0.105, 0.042)
	for i in pts.size():
		pts[i] += Vector2(0, 0.68)
	return RiseFx.cut("keep_cloth_star", pts, 0.075)


## Banners that rise out of the deck at `spots`, each [where, how tall, delay],
## facing the camera, for `life` seconds.
static func banners(root: Node3D, spots: Array, life: float, color := WINE) -> void:
	var turn := root.global_basis.orthonormalized().inverse() if root.is_inside_tree() else Basis.IDENTITY
	var pieces := spots.map(func(s: Array) -> Array: return [Transform3D(turn * Basis.from_scale(Vector3.ONE * s[1]), s[0]), s[2]])
	RiseFx.up(root, pole(), IRON, STEEL, pieces, life, 0.1)
	RiseFx.up(root, cloth(), color.darkened(0.25), color, pieces, life, 0.25)
	RiseFx.up(root, cloth_star(), GOLD, GOLD, pieces, life, 0.5)


## A dressed block one unit wide, seen through (for PaneFx).
static func block() -> ArrayMesh:
	return PaneFx._made("keep_block", [Vector2(-0.46, -0.5), Vector2(0.46, -0.5), Vector2(0.5, -0.42), Vector2(0.5, 0.42), Vector2(0.46, 0.5), Vector2(-0.46, 0.5), Vector2(-0.5, 0.42), Vector2(-0.5, -0.42)], 0.07)


## The blocks of a round wall `r` wide around `at`, `courses` high with
## merlons on top, laid course by course over `secs`. With `open` the side
## nearest the camera stays low, so it doesn't hide who is inside.
static func wall(r: float, count: int, high: float, courses: int, at := Vector3.ZERO, secs := 0.2, delay := 0.0, open := true) -> Array:
	var out := []
	var wide := TAU * r / count
	for c in courses + 1:
		var top := c == courses
		for i in count:
			if top and i % 2 == 1:
				continue
			var a := TAU * (i + 0.5 * (c % 2)) / count
			var way := Vector3(sin(a), 0, cos(a))
			if open and way.z > 0.45 and c > 0:
				continue
			out.append([Transform3D(PaneFx.facing(way) * Basis.from_scale(Vector3(wide * 0.94, high * 0.92, 1)), at + way * r + Vector3(0, high * (c + 0.52), 0)),
				delay + secs * c / (courses + 1) + 0.05 * RiseFx.odd(i * 7 + c)])
	return out


## A portcullis one unit wide and tall, its points down at y = 0.
static func portcullis() -> ArrayMesh:
	return GearFx._made("keep_portcullis", func() -> Array:
		var parts := []
		for i in 5:
			var x := -0.4 + 0.2 * i
			parts.append([GearFx._box(0.07, 0.86, 0.07), Transform3D(Basis.IDENTITY, Vector3(x, 0.57, 0))])
			parts.append([GearFx._cyl(0.05, 0.0, 0.16, 4), Transform3D(Basis.IDENTITY, Vector3(x, 0.08, 0))])
		for y in [0.28, 0.52, 0.76, 0.98]:
			parts.append([GearFx._box(0.94, 0.07, 0.09), Transform3D(Basis.IDENTITY, Vector3(0, y, 0))])
		return parts)


## `thing` drops from `high` above where it stands, stays `stay` seconds, then
## sinks away `deep` and goes.
static func drop(thing: Node3D, high: float, stay: float, deep: float, delay := 0.0) -> void:
	var y := thing.position.y
	thing.position.y = y + high
	var tw := thing.create_tween()
	if delay > 0.0:
		thing.visible = false
		tw.tween_interval(delay)
		tw.tween_callback(thing.show)
	tw.tween_property(thing, "position:y", y, 0.09).set_ease(Tween.EASE_IN)
	tw.tween_property(thing, "position:y", y + 0.10, 0.05)
	tw.tween_property(thing, "position:y", y, 0.05)
	tw.tween_interval(stay)
	tw.tween_property(thing, "position:y", y - deep, 0.25).set_ease(Tween.EASE_IN)
	tw.tween_callback(thing.queue_free)


## Follows a thrown shield; when its flight is over the shield comes home to
## the arm that threw it.
class Homeward extends Node3D:
	var shot: Node3D
	var owner_unit: Node3D
	var size := 0.8
	var secs := 0.32
	var _at := Vector3.ZERO
	var _t := -1.0
	var _shield: Node3D

	func _process(delta: float) -> void:
		if _t < 0.0:
			if is_instance_valid(shot) and shot.is_inside_tree() and not shot.is_queued_for_deletion():
				_at = shot.global_position
				return
			_t = 0.0
			_shield = KeepFx.shield(self, size)
			_shield.rotation.x = -PI / 2.0
			StrandFx.up(self, StrandFx.hoop(), StrandFx.tint(KeepFx.GOLD), [[Transform3D(Basis.from_scale(Vector3.ONE * size * 0.62), Vector3.ZERO), 0.0, 0.10]], secs, {"taper": 0.0})
		_t += delta
		if _t > secs or not StrandFx.Cord._tied(owner_unit):
			queue_free()
			return
		var k := _t / secs
		global_position = _at.lerp(owner_unit.global_position + Vector3(0, 1.1, 0), k * k * (3.0 - 2.0 * k)) + Vector3(0, 0.5 * sin(PI * k), 0)
		_shield.rotate_y(-16.0 * delta)
		visible = AbilityFx.viewer_sees(owner_unit) and Game.viewer_sees_landing(owner_unit.team, Vector3(global_position.x, 0, global_position.z))
