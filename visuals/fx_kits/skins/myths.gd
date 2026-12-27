extends RefCounted
## What the Myths (Flagship skins) build their effects from: chain links, temple
## doors, dragons, laurel leaves, feathers, taut threads and scissors. Only for
## their kits: preload it.


## The form (1 to 3) that `by` (a unit or anything with a team) wears of
## Voyager `id`; 3 when that is not known.
static func form(id: String, by) -> int:
	return SkinKit.form_of(id, by.team) if is_instance_valid(by) and by.get("team") != null else 3


## A closed link, one unit long up Y, standing in the XY plane round the origin.
static func link() -> ArrayMesh:
	return RiseFx._made("myth_link", func(st: SurfaceTool) -> void:
		_loop(st, 0.0, TAU, 10))


## The same link burst open on one side.
static func broken() -> ArrayMesh:
	return RiseFx._made("myth_broken_link", func(st: SurfaceTool) -> void:
		_loop(st, 0.55, TAU - 0.25, 9))


static func _loop(st: SurfaceTool, from: float, to: float, steps: int) -> void:
	var ring := func(a: float) -> Array:
		var out := Vector3(sin(a) * 0.62, cos(a), 0)
		var mid := Vector3(sin(a) * 0.26, cos(a) * 0.40, 0)
		var n := out.normalized()
		var out_ := []
		for k: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
			out_.append(mid + (n * k.x + Vector3.BACK * k.y) * 0.105)
		return out_
	for i in steps:
		var a: Array = ring.call(lerpf(from, to, float(i) / steps))
		var b: Array = ring.call(lerpf(from, to, float(i + 1) / steps))
		for k in 4:
			var j := (k + 1) % 4
			RiseFx._face(st, [a[k], a[j], b[j], b[k]])
			# Both ways round, so it reads from every side whichever way it is wound.
			RiseFx._face(st, [b[k], b[j], a[j], a[k]])


## Links laid along `path`, each turned a quarter from the last.
static func chain(root: Node3D, path: Array, size: float, low: Color, high: Color, life: float, delay := 0.0, step := 0.0) -> void:
	var pieces := []
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		if a.distance_squared_to(b) < 0.0001:
			continue
		var way := Basis(Quaternion(Vector3.UP, (b - a).normalized())) * Basis(Vector3.UP, PI * 0.5 * (i % 2) + 0.5)
		pieces.append([Transform3D(way * Basis.from_scale(Vector3.ONE * size), a.lerp(b, 0.5)), delay + step * i])
	RiseFx.up(root, link(), low, high, pieces, life, 0.35)


## Points every `gap` meters from `a` to `b`, sagging `sag` meters in the middle.
static func hang(a: Vector3, b: Vector3, gap: float, sag := 0.0) -> Array:
	var n := maxi(int(a.distance_to(b) / gap), 2)
	var out := []
	for i in n + 1:
		var t := float(i) / n
		out.append(a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	return out


## A leaf of a temple door, one unit wide and tall, with a peaked top.
static func door() -> ArrayMesh:
	return RiseFx.cut("myth_door", PackedVector2Array([Vector2(-0.5, 0), Vector2(-0.5, 0.92), Vector2(-0.44, 1.0), Vector2(0.44, 1.0), Vector2(0.5, 0.92), Vector2(0.5, 0)]), 0.14)


## What is nailed on that door: a frame and nine bronze studs, front and back.
static func door_gold() -> ArrayMesh:
	return RiseFx._made("myth_door_gold", func(st: SurfaceTool) -> void:
		for z: float in [0.085, -0.085]:
			var bar := func(x0: float, y0: float, x1: float, y1: float) -> void:
				var f := [Vector3(x0, y0, z), Vector3(x0, y1, z), Vector3(x1, y1, z), Vector3(x1, y0, z)]
				if z < 0.0:
					f.reverse()
				RiseFx._face(st, f)
			bar.call(-0.5, 0.0, 0.5, 0.07)
			bar.call(-0.5, 0.88, 0.5, 0.95)
			bar.call(-0.5, 0.0, -0.42, 0.95)
			bar.call(0.42, 0.0, 0.5, 0.95)
			for i in 3:
				for j in 3:
					var c := Vector3(-0.24 + 0.24 * i, 0.24 + 0.22 * j, z)
					var tip := c + Vector3(0, 0, 0.09 * signf(z))
					var q := [c + Vector3(-0.055, 0, 0), c + Vector3(0, 0.055, 0), c + Vector3(0.055, 0, 0), c + Vector3(0, -0.055, 0)]
					for k in 4:
						var f := [q[k], q[(k + 1) % 4], tip]
						if z < 0.0:
							f.reverse()
						RiseFx._face(st, f))


## A dragon's head from the side, one unit tall: open jaws toward +X, a horn
## and a mane swept back.
static func dragon() -> ArrayMesh:
	return RiseFx.cut("myth_dragon", PackedVector2Array([Vector2(-0.30, 0.0), Vector2(-0.48, 0.22), Vector2(-0.36, 0.34), Vector2(-0.62, 0.52), Vector2(-0.40, 0.58),
		Vector2(-0.70, 0.90), Vector2(-0.30, 0.80), Vector2(-0.46, 1.06), Vector2(-0.06, 0.82), Vector2(0.22, 0.80), Vector2(0.34, 0.70), Vector2(0.62, 0.72), Vector2(0.72, 0.60),
		Vector2(0.60, 0.50), Vector2(0.22, 0.48), Vector2(0.30, 0.40), Vector2(0.58, 0.34), Vector2(0.48, 0.24), Vector2(0.12, 0.22), Vector2(0.16, 0.0)]), 0.26, 0.8)


## A cloud curl drawn in light, about one unit wide.
static func curl() -> ArrayMesh:
	var pts := [Vector2(-0.75, -0.18), Vector2(-0.45, -0.22)]
	for i in 15:
		var t := i / 14.0
		var a := -PI * 0.5 + TAU * 1.3 * t
		pts.append(Vector2(cos(a), sin(a)) * lerpf(0.40, 0.10, t) + Vector2(0.05, 0.16))
	return StrandFx.sign_of("myth_curl", pts, false)


## A laurel leaf, one unit long up Y.
static func leaf() -> ArrayMesh:
	return RiseFx.cut("myth_leaf", PackedVector2Array([Vector2(-0.04, 0.0), Vector2(-0.18, 0.26), Vector2(-0.21, 0.52), Vector2(-0.12, 0.82), Vector2(0.0, 1.0),
		Vector2(0.12, 0.82), Vector2(0.21, 0.52), Vector2(0.18, 0.26), Vector2(0.04, 0.0)]), 0.05, 0.5)


## A feather, one unit long up Y.
static func feather() -> ArrayMesh:
	return RiseFx.cut("myth_feather", PackedVector2Array([Vector2(-0.02, 0.0), Vector2(-0.03, 0.16), Vector2(-0.13, 0.24), Vector2(-0.16, 0.50), Vector2(-0.10, 0.62), Vector2(-0.13, 0.78),
		Vector2(0.0, 1.0), Vector2(0.10, 0.84), Vector2(0.14, 0.56), Vector2(0.12, 0.28), Vector2(0.03, 0.16), Vector2(0.02, 0.0)]), 0.035, 0.5)


## `count` feathers (or leaves) let go round `at` that drift down slowly.
static func drift(root: Node3D, mesh: Mesh, low: Color, high: Color, count: int, at: Vector3, opts := {}) -> void:
	TossFx.fling(root, mesh, low, high, count, at, {"size": 0.34, "out": 1.6, "up": 2.2, "life": 1.5, "gravity": 2.6, "drag": 1.6, "spin": 3.0, "metal": 0.0, "heat": 0.7, "deck": 0.04}.merged(opts, true))


## Wings held out behind `root` (+Z ahead): `n` blades of light a side, fanned
## from the shoulders, `reach` long.
static func wings(root: Node3D, colors: Array, reach: float, n: int, hold: float, fade := 0.35, high := 0.0) -> void:
	var paths := []
	for s: float in [-1.0, 1.0]:
		for i in n:
			var t := float(i) / maxi(n - 1, 1)
			var a := lerpf(1.15, -0.25, t)
			var tip := Vector3(cos(a) * s, sin(a), -0.35 - 0.25 * t) * reach * (1.0 - 0.32 * t)
			var elbow := Vector3(0.42 * s, 0.34, -0.12) * reach
			paths.append(_bend(Vector3(0.12 * s, high, -0.1), elbow + Vector3(0, high, 0), tip + Vector3(0, high, 0), 9))
	RibbonFx.strands(root, colors, paths, 0.30 * reach, 0.10, hold, fade)


## Points of a curve from `a` past `b` to `c`.
static func _bend(a: Vector3, b: Vector3, c: Vector3, n: int) -> Array:
	var out := []
	for i in n:
		var t := float(i) / (n - 1)
		out.append(a.lerp(b, t).lerp(b.lerp(c, t), t))
	return out


## Taut threads, `lines` as [from, to, delay].
static func taut(root: Node3D, colors: Array, lines: Array, life: float, width := 0.09, look := {}) -> void:
	var pieces := []
	for l in lines:
		var way: Vector3 = l[1] - l[0]
		if way.length_squared() < 0.0001:
			continue
		var b := Basis(Quaternion(Vector3.UP, way.normalized())) if way.normalized().y > -0.999 else Basis(Vector3.RIGHT, PI)
		pieces.append([Transform3D(b * Basis.from_scale(Vector3(1, way.length(), 1)), l[0]), l[2] if l.size() > 2 else 0.0, width])
	StrandFx.up(root, StrandFx.line(), colors, pieces, life, look)


## One half of a pair of scissors, one unit from the screw to the tip up Y, its
## finger ring below. The other half is this one turned over.
static func half() -> ArrayMesh:
	return RiseFx._made("myth_scissor", func(st: SurfaceTool) -> void:
		var faces := func(v: Array) -> void:
			for z: float in [0.02, -0.02]:
				var f := v.map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, z))
				if z < 0.0:
					f.reverse()
				RiseFx._face(st, f)
		faces.call([Vector2(-0.03, -0.05), Vector2(-0.03, 1.0), Vector2(0.10, 0.55), Vector2(0.13, 0.0)])
		faces.call([Vector2(-0.03, 0.02), Vector2(0.10, 0.02), Vector2(-0.10, -0.42), Vector2(-0.18, -0.36)])
		for i in 10:
			var a := TAU * i / 10.0
			var b := TAU * (i + 1) / 10.0
			var c := Vector2(-0.20, -0.56)
			faces.call([c + Vector2(cos(a), sin(a)) * 0.12, c + Vector2(cos(b), sin(b)) * 0.12, c + Vector2(cos(b), sin(b)) * 0.19, c + Vector2(cos(a), sin(a)) * 0.19]))


## Scissors `size` long at `at`, facing the camera and turned `roll`, that shut
## in `quick` seconds and are gone by `life`.
static func snip(root: Node3D, at: Vector3, size: float, roll: float, life: float, low: Color, high: Color, quick := 0.14) -> void:
	var pair := Node3D.new()
	root.add_child(pair)
	pair.position = at
	pair.basis = Basis(Vector3.RIGHT, -0.6) * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3.ONE * size)
	var steel := DarkRelay.glow_mat(high, 1.1)
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var back := DarkRelay.glow_mat(low, 1.0)
	back.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s: float in [1.0, -1.0]:
		var arm := Node3D.new()
		pair.add_child(arm)
		var mi := MeshInstance3D.new()
		mi.mesh = half()
		mi.material_override = steel if s > 0.0 else back
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3(s, 1, 1)
		mi.position.z = 0.012 * s
		arm.add_child(mi)
		arm.rotation.z = -0.62 * s
		var tw := arm.create_tween()
		tw.tween_interval(0.04)
		tw.tween_property(arm, "rotation:z", 0.03 * s, quick).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var out := pair.create_tween()
	out.tween_interval(maxf(life - 0.12, 0.05))
	out.tween_property(pair, "scale", Vector3.ONE * 0.02, 0.12)
	out.tween_callback(pair.queue_free)


## Footprints burning on the deck at `spots` ([position, way, side, delay]).
static func prints(root: Node3D, colors: Array, spots: Array, life: float, size := 0.5) -> void:
	var sole := StrandFx.sign_of("myth_foot", [Vector2(-0.10, -0.42), Vector2(0.10, -0.42), Vector2(0.12, -0.16), Vector2(0.09, 0.02), Vector2(0.17, 0.26), Vector2(0.08, 0.46), Vector2(-0.08, 0.44), Vector2(-0.15, 0.22), Vector2(-0.09, 0.0), Vector2(-0.13, -0.18)])
	var pieces := []
	for p in spots:
		var way: Vector3 = p[1]
		var flat := Basis(Vector3.UP, atan2(way.x, way.z) + PI) * Basis(Vector3.RIGHT, -PI * 0.5)
		pieces.append([Transform3D(flat * Basis.from_scale(Vector3(size * p[2], size, size)), p[0]), p[3], 0.12])
	StrandFx.up(root, sole, colors, pieces, life)
