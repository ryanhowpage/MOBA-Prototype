extends RefCounted
## What Compactor's skins press, bite with and spit out (Toaster, Claw Machine,
## Mimic, Star Press): the thing in place of a scrap cube, toothed doors in
## paint of their own, plates that close round someone, and a few small prizes.
## PropFx meshes, about one unit across unless it says otherwise.

const SHINE := {"rough": 0.32, "metal": 0.25, "glow": 1.8}
const PLAIN := {"rough": 0.6, "metal": 0.0, "glow": 1.6}


## `mesh` as something solid that stays, for a skin's "cube".
static func solid(mesh: Mesh, look := PLAIN, size := 1.0) -> Node3D:
	var hold := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.scale = Vector3.ONE * size
	var mat := ShaderMaterial.new()
	mat.shader = PropFx.SHADER
	for k: String in look:
		mat.set_shader_parameter(k, look[k])
	mi.material_override = mat
	hold.add_child(mi)
	return hold


## A square beam from `a` to `b`, `w` thick, narrowing to `tip` of that.
static func beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, col: Color, tip := 1.0) -> void:
	var way := (b - a).normalized()
	var x := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := x.cross(way)
	var p := []
	for end in 2:
		var h := w * 0.5 * (tip if end == 1 else 1.0)
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append((b if end == 1 else a) + x * c.x * h + y * c.y * h)
	PropFx.face(st, [p[4], p[7], p[6], p[5]], col)
	PropFx.face(st, [p[0], p[1], p[2], p[3]], col)
	for i in 4:
		var j := (i + 1) % 4
		PropFx.face(st, [p[i], p[i + 4], p[j + 4], p[j]], col)


## `count` of `mesh` thrown from `at` after `delay` seconds.
static func toss(root: Node3D, mesh: Mesh, count: int, at: Vector3, out: float, up: float, size: float, life := 0.8, delay := 0.0, look := PLAIN, way := Vector3.ZERO) -> void:
	PropFx.play(root, mesh, count, life + delay, at.length() + out * life + up + way.length() * life, func(i: int, t: float) -> Transform3D:
		if t < delay:
			return PropFx.GONE
		var on := t - delay
		var place := PropFx.thrown(i, count, on, at, out, up, size, life)
		place.origin += way * on * (0.6 + 0.6 * RiseFx.odd(i * 17))
		return place, look)


## Pieces dragged in from a ring `r` wide to `at`, each at its own moment.
static func gulp(root: Node3D, mesh: Mesh, count: int, r: float, at: Vector3, size: float, life: float, look := PLAIN) -> void:
	PropFx.play(root, mesh, count, life, r + at.length() + 1.0, func(i: int, t: float) -> Transform3D:
		var u := clampf((t - 0.25 * life * RiseFx.odd(i * 5)) / (0.72 * life), 0.0, 1.0)
		if u <= 0.0 or u >= 1.0:
			return PropFx.GONE
		var a := TAU * (i + 0.5 * RiseFx.odd(i * 3)) / count + 1.2 * u
		var from := Vector3(cos(a), 0.0, sin(a)) * r * (0.75 + 0.35 * RiseFx.odd(i * 7)) + Vector3(0, 0.15, 0)
		return Transform3D(Basis(Vector3(0.4, 1, 0.2).normalized(), t * 9.0 + i) * Basis.from_scale(Vector3.ONE * size * clampf(u * 6.0, 0.0, 1.0) * (1.0 - 0.6 * u * u)),
			from.lerp(at, u * u) + Vector3(0, 0.9 * sin(PI * u), 0)), look)


# ------------------------------------------------------------ scrap cubes

## A slice of toast with a pat of butter, standing up, facing +Z.
static func toast() -> ArrayMesh:
	return PropFx.made("press_toast", func(st: SurfaceTool) -> void:
		var loaf := PackedVector2Array()
		for p: Vector2 in [Vector2(-0.42, -0.5), Vector2(0.42, -0.5), Vector2(0.44, 0.02), Vector2(0.52, 0.18), Vector2(0.50, 0.36), Vector2(0.38, 0.47),
				Vector2(0.16, 0.5), Vector2(-0.16, 0.5), Vector2(-0.38, 0.47), Vector2(-0.50, 0.36), Vector2(-0.52, 0.18), Vector2(-0.44, 0.02)]:
			loaf.append(p)
		PropFx.sheet(st, loaf, 0.26, PropFx.paint("B9702C"), Vector3.ZERO, PropFx.paint("8C4E1C"))
		var soft := PackedVector2Array()
		for p in loaf:
			soft.append(p * 0.84)
		PropFx.sheet(st, soft, 0.30, PropFx.paint("F2C67E", 0.05))
		for side: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.06, 0.05, 0.17 * side), Vector3(0.28, 0.24, 0.05), PropFx.paint("FFE27A", 0.2)))


## A prize ball: half of it colored, half of it pale, with a seam.
static func ball(k := 0) -> ArrayMesh:
	return PropFx.made("press_ball%d" % k, func(st: SurfaceTool) -> void:
		var col := PropFx.paint(["F06AB0", "FFD23F", "8FE0C4", "B79CF0", "FFA04A"][k % 5], 0.06)
		# The small ones are nearly all one color, to read from far away.
		var pale := PropFx.paint("FFF8EC", 0.1) if k == 0 else Color(col.lerp(Color.WHITE, 0.35), 0.06)
		var rows := []
		for i in 13:
			var a := PI * (i / 12.0 - 0.5)
			rows.append([0.5 * cos(a), 0.5 * sin(a), col if i < 6 else pale])
		PropFx.lathe(st, rows, 18)
		PropFx.lathe(st, [[0.49, -0.045, PropFx.paint("D8DCE6")], [0.535, -0.03, PropFx.paint("D8DCE6")], [0.535, 0.03, PropFx.paint("D8DCE6")], [0.49, 0.045, PropFx.paint("D8DCE6")]], 18))


## A small treasure chest with its lid ajar, teeth, and two yellow eyes. It
## faces +Z, centered on the origin.
static func chest() -> ArrayMesh:
	return PropFx.made("press_chest", func(st: SurfaceTool) -> void:
		var oak := PropFx.paint("8E5430")
		var dark := PropFx.paint("5C2E16")
		var iron := PropFx.paint("5A5E68")
		var gold := PropFx.paint("FFC93C", 0.35)
		PropFx.box(st, Vector3(0, -0.24, 0), Vector3(1.0, 0.50, 0.74), oak)
		for x: float in [-0.42, 0.42]:
			PropFx.box(st, Vector3(x, -0.24, 0), Vector3(0.13, 0.54, 0.80), iron)
		PropFx.box(st, Vector3(0, 0.02, 0), Vector3(1.05, 0.08, 0.80), iron)
		# What it keeps.
		PropFx.box(st, Vector3(0, 0.09, 0.02), Vector3(0.84, 0.12, 0.58), gold, 0.7)
		# The lid leans back on its hinge.
		var tip := Basis(Vector3.RIGHT, -0.45)
		var hinge := Vector3(0, 0.08, -0.36)
		var n := 6
		for i in n:
			var a0 := PI * i / n
			var a1 := PI * (i + 1) / n
			var p0 := Vector3(0, 0.30 * sin(a0), 0.37 - 0.37 * cos(a0))
			var p1 := Vector3(0, 0.30 * sin(a1), 0.37 - 0.37 * cos(a1))
			var half := Vector3(0.5, 0, 0)
			var q := [hinge + tip * (p0 - half), hinge + tip * (p1 - half), hinge + tip * (p1 + half), hinge + tip * (p0 + half)]
			PropFx.face(st, q, dark if i % 2 == 0 else oak)
			PropFx.face(st, [q[3], q[2], q[1], q[0]], PropFx.paint("1A0B12"))
			for s: float in [-0.5, 0.5]:
				var mid := hinge + tip * Vector3(s, 0, 0.37)
				var tri := [hinge + tip * (p0 + Vector3(s, 0, 0)), hinge + tip * (p1 + Vector3(s, 0, 0)), mid]
				PropFx.face(st, tri, dark)
				tri.reverse()
				PropFx.face(st, tri, dark)
		beam(st, hinge + tip * Vector3(-0.53, 0, 0.75), hinge + tip * Vector3(0.53, 0, 0.75), 0.09, iron)
		beam(st, hinge + tip * Vector3(0, -0.04, 0.80), hinge + tip * Vector3(0, 0.16, 0.76), 0.16, gold)
		for i in 5:
			var x := -0.36 + 0.18 * i
			beam(st, hinge + tip * Vector3(x, 0, 0.74), hinge + tip * Vector3(x, -0.19, 0.76), 0.12, PropFx.paint("FFF4DC", 0.1), 0.05)
			beam(st, Vector3(x + 0.09, 0.04, 0.36), Vector3(x + 0.09, 0.20, 0.38), 0.11, PropFx.paint("FFF4DC", 0.1), 0.05)
		for s: float in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0.2 * s, 0.25, 0.12), Vector3(0.17, 0.11, 0.08), PropFx.paint("FFE14A", 1.3)))


## Starlight pressed square. `k` 0 is one star in a dark steel cage, 1 a violet
## and brass one, 2 a cut diamond held in gold.
static func star_cube(k := 0) -> ArrayMesh:
	return PropFx.made("press_star%d" % k, func(st: SurfaceTool) -> void:
		var frame: Color = PropFx.paint(["4A4E5C", "D2A04A", "FFCB52"][k], [0.0, 0.05, 0.25][k])
		var h := 0.47
		for x: float in [-h, h]:
			for y: float in [-h, h]:
				beam(st, Vector3(x, y, -h), Vector3(x, y, h), 0.13, frame)
				beam(st, Vector3(x, -h, y), Vector3(x, h, y), 0.13, frame)
				beam(st, Vector3(-h, x, y), Vector3(h, x, y), 0.13, frame)
		if k == 2:
			gem_into(st, 0.44)
		else:
			var hot := PropFx.paint("FFF0C0" if k == 0 else "E6D4FF", 1.1)
			PropFx.box(st, Vector3.ZERO, Vector3.ONE * (0.62 if k == 0 else 0.78), hot)
			for turn: Basis in [Basis.IDENTITY, Basis(Vector3.UP, PI / 2.0), Basis(Vector3.RIGHT, PI / 2.0)]:
				for s: float in [-0.44, 0.44]:
					var pts := []
					for i in 8:
						var a := TAU * i / 8.0
						var r := 0.30 if i % 2 == 0 else 0.09
						pts.append(turn * Vector3(sin(a) * r, cos(a) * r, s))
					# Two sides, so the winding never matters.
					for i in 8:
						var tri := [turn * Vector3(0, 0, s), pts[i], pts[(i + 1) % 8]]
						PropFx.face(st, tri, PropFx.paint("FFF8E4" if k == 1 else "FFD27A", 1.4))
						tri.reverse()
						PropFx.face(st, tri, PropFx.paint("FFF8E4" if k == 1 else "FFD27A", 1.4)))


## A face that can be seen from either side.
static func _both(st: SurfaceTool, v: Array, col: Color) -> void:
	PropFx.face(st, v, col)
	var back := v.duplicate()
	back.reverse()
	PropFx.face(st, back, col)


## A cut diamond, point down, `r` in radius, into `st`.
static func gem_into(st: SurfaceTool, r: float) -> void:
	var tones := [PropFx.paint("FFFFFF", 0.7), PropFx.paint("CFE4FF", 0.4), PropFx.paint("EADCFF", 0.5), PropFx.paint("FFF2CC", 0.6)]
	var n := 8
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var m := (a + b) * 0.5
		var p := func(ang: float, rad: float, y: float) -> Vector3: return Vector3(cos(ang) * rad, y, sin(ang) * rad) * r
		_both(st, [p.call(a, 0.55, 0.62), p.call(b, 0.55, 0.62), Vector3(0, 0.62, 0) * r], tones[0])
		_both(st, [p.call(m, 1.0, 0.25), p.call(b, 0.55, 0.62), p.call(a, 0.55, 0.62)], tones[(i + 1) % 4])
		_both(st, [p.call(m, 1.0, 0.25), p.call(m + TAU / n, 1.0, 0.25), p.call(b, 0.55, 0.62)], tones[(i + 2) % 4])
		_both(st, [Vector3(0, -0.95, 0) * r, p.call(m + TAU / n, 1.0, 0.25), p.call(m, 1.0, 0.25)], tones[(i * 3) % 4])


static func diamond() -> ArrayMesh:
	return PropFx.made("press_diamond", func(st: SurfaceTool) -> void: gem_into(st, 0.5))


## A strip of three prize tickets, facing +Z.
static func ticket(k := 0) -> ArrayMesh:
	return PropFx.made("press_ticket%d" % k, func(st: SurfaceTool) -> void:
		var paper := PropFx.paint(["FFE27A", "FFF4DE"][k % 2], 0.12)
		for i in 3:
			var x := (i - 1) * 0.34
			PropFx.box(st, Vector3(x, 0, 0.03 * (i % 2)), Vector3(0.31, 0.38, 0.03), paper)
			PropFx.box(st, Vector3(x, 0, 0.03 * (i % 2)), Vector3(0.20, 0.05, 0.05), PropFx.paint("D9488F")))


# ------------------------------------------------------------------ doors

## One door on its side: a plate one unit long down +Z with a trim on top and
## teeth toward -X. `lit` is how much the teeth glow.
static func jaw(key: String, plate: String, trim: String, tooth: String, lit := 0.0, teeth := 6) -> ArrayMesh:
	return PropFx.made("press_jaw_" + key, func(st: SurfaceTool) -> void:
		var body := PropFx.paint(plate)
		var edge := PropFx.paint(trim, 0.08)
		PropFx.box(st, Vector3(0.1, 0, 0.55), Vector3(0.12, 0.56, 0.90), body)
		for y: float in [-0.29, 0.29]:
			PropFx.box(st, Vector3(0.1, y, 0.55), Vector3(0.18, 0.08, 0.92), edge)
		for i in 3:
			PropFx.box(st, Vector3(0.1, 0, 0.16 + 0.38 * i), Vector3(0.17, 0.56, 0.035), edge)
		for i in teeth:
			var z := 0.18 + 0.75 * i / (teeth - 1.0)
			for y: float in [-0.13, 0.13]:
				var w := 0.37 / teeth
				var root_ := [Vector3(0.04, y - 0.12, z - w), Vector3(0.04, y + 0.12, z - w), Vector3(0.04, y + 0.12, z + w), Vector3(0.04, y - 0.12, z + w)]
				var tip := Vector3(-0.30, y, z)
				for c in 4:
					var tri := [root_[c], root_[(c + 1) % 4], tip]
					PropFx.face(st, tri, PropFx.paint(tooth, lit))
					tri.reverse()
					PropFx.face(st, tri, PropFx.paint(tooth, lit)))


## Snap Shut: both doors sweep in from the edges of `at_cone` and meet.
static func snap(root: Node3D, at_cone, mesh: Mesh, look := PLAIN) -> void:
	var far: float = at_cone.length
	var half := deg_to_rad(float(at_cone.angle) * 0.5)
	for s in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position.y = 0.38
		hinge.rotation.y = s * half
		root.add_child(hinge)
		var door := solid(mesh, look)
		door.scale = Vector3(s, 1.0, far)
		hinge.add_child(door)
		for mi: GeometryInstance3D in door.get_children():
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tw := hinge.create_tween()
		tw.tween_property(hinge, "rotation:y", s * 0.05, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_interval(0.17)
		tw.tween_property(hinge, "scale", Vector3(1.0, 0.02, 1.0), 0.12)
		tw.tween_callback(hinge.queue_free)


## A plate that stands on y = 0 facing -Z with teeth toward the middle, two
## units wide and one tall.
static func press_plate(key: String, plate: String, trim: String, tooth: String, lit := 0.0) -> ArrayMesh:
	return PropFx.made("press_plate_" + key, func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.5, 0.06), Vector3(1.9, 0.94, 0.10), PropFx.paint(plate))
		for y: float in [0.04, 0.96]:
			PropFx.box(st, Vector3(0, y, 0.05), Vector3(2.0, 0.09, 0.17), PropFx.paint(trim, 0.1))
		for x: float in [-0.96, 0.96]:
			PropFx.box(st, Vector3(x, 0.5, 0.05), Vector3(0.09, 1.0, 0.17), PropFx.paint(trim, 0.1))
		for i in 5:
			var at := Vector3(-0.72 + 0.36 * i, 0.92, 0.0)
			beam(st, at, at + Vector3(0, 0.12, -0.34), 0.22, PropFx.paint(tooth, lit), 0.05))


## Four plates close round `on` in `life` seconds, from `r0` to `r1` away,
## `tall` high: the warning of Full Load.
static func closing(on: Node3D, mesh: Mesh, life: float, tall := 0.55, look := PLAIN, r0 := 1.9, r1 := 0.62) -> void:
	PropFx.play(on, mesh, 4, life + 0.05, r0 + 1.0, func(i: int, t: float) -> Transform3D:
		var u := clampf(t / life, 0.0, 1.0)
		var turn := Basis(Vector3.UP, TAU * i / 4.0)
		var r := lerpf(r0, r1, u * u)
		# The one nearest the camera stays low.
		var high := tall * (0.55 if i == 0 else 1.0) * clampf(t / 0.12, 0.01, 1.0)
		return Transform3D(turn * Basis.from_scale(Vector3(lerpf(1.0, 0.62, u * u), high, 1.0)), turn * Vector3(0, 0.03, r)), look)


# ------------------------------------------------------------- prize claw

## A finger of the prize claw, hung from its joint: out, down and back in.
static func finger() -> ArrayMesh:
	return PropFx.made("press_finger", func(st: SurfaceTool) -> void:
		var light := PropFx.paint("FFE8F4", 0.85)
		var pts := [Vector3(0, 0, 0.05), Vector3(0, -0.12, 0.42), Vector3(0, -0.45, 0.66), Vector3(0, -0.85, 0.64), Vector3(0, -1.12, 0.38)]
		for i in 4:
			beam(st, pts[i], pts[i + 1], 0.15 - 0.02 * i, light, 0.9)
			PropFx.box(st, pts[i + 1], Vector3.ONE * (0.18 - 0.02 * i), PropFx.paint("F584BC", 0.7)))


static func hub() -> ArrayMesh:
	return PropFx.made("press_hub", func(st: SurfaceTool) -> void:
		var light := PropFx.paint("FFE8F4", 0.7)
		var pink := PropFx.paint("F584BC", 0.7)
		PropFx.lathe(st, [[0.0, -0.10, pink], [0.20, -0.06, light], [0.26, 0.10, pink], [0.26, 0.20, light], [0.10, 0.36, light], [0.05, 0.36, light], [0.05, 0.60, light], [0.0, 0.60, light]], 14))


## The claw comes down over whoever `on` rides, open, and shuts at `life`.
static func grab(on: Node3D, life: float, sc := 1.0, colors := ["B03A7A", "F584BC", "FFF2F9"]) -> void:
	var high := func(t: float) -> float:
		return (lerpf(3.7, 2.35, smoothstep(0.0, 0.72, t / life)) + 0.05 * sin(t * 9.0)) * sc
	var gone := func(t: float) -> float: return clampf((life + 0.22 - t) / 0.12, 0.001, 1.0) * clampf(t / 0.08, 0.001, 1.0)
	PropFx.play(on, hub(), 1, life + 0.22, 6.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, 0.6 * t) * Basis.from_scale(Vector3.ONE * 1.25 * sc * gone.call(t)), Vector3(0, high.call(t), 0)), PLAIN)
	PropFx.play(on, finger(), 3, life + 0.22, 6.0, func(i: int, t: float) -> Transform3D:
		var open := 0.62 * (1.0 - smoothstep(0.72, 1.0, t / life))
		return Transform3D(Basis(Vector3.UP, TAU * i / 3.0 + 0.6 * t) * Basis(Vector3.RIGHT, -open) * Basis.from_scale(Vector3.ONE * 1.3 * sc * gone.call(t)), Vector3(0, high.call(t), 0)), PLAIN)
	# The cable it hangs on, and the light it drops.
	StrandFx.up(on, StrandFx.line(), colors, [[Transform3D(Basis.from_scale(Vector3(1, 6.0, 1)), Vector3(0, 3.6 * sc, 0)), 0.0, 0.12]], life + 0.1, {"taper": 1.0})
	RayFx.light(on, colors, [[Vector3(0, 3.0 * sc, 0), Vector3(0, -3.0 * sc, 0), 1.5 * sc, 0.0]], life, {"power": 0.35, "flow": 0.6, "foot": 0.3, "tip": 0.5, "taper": -0.4})


## Which way the one who fell at `root` was looking.
static func looking(root: Node3D) -> Basis:
	for n in root.get_children():
		if n is VoyagerMoments.BodyWatch and is_instance_valid(n.c) and n.c.model != null:
			return Basis(Vector3.UP, n.c.model.global_rotation.y)
	return Basis.IDENTITY
