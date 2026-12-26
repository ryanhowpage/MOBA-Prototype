extends "res://visuals/fx_kits/truss.gd"
## Master Builder (Truss): he draws a thing in blue light and it turns solid.
## The first form builds in folded paper, the second in timber and rope, the
## third in stone with blue roofs. The turret, the wall, the trap and the
## Keystone have the same size, pivots and team light as Truss's own.

const W := preload("res://visuals/fx_kits/skins/worlds.gd")
const Wild := preload("res://visuals/wild_shapes.gd")
const Toy := preload("res://visuals/fx_kits/skins/truss_toy_blocks.gd")
const INK := ["1C46B8", "6CB0FF", "F2F8FF"]
## Shock rings: nearly white, so none reads as a team ring.
const CHALK := ["8C92A8", "E4EAF8", "FFFFFF"]
const GOLD := ["8A5A14", "FFD890", "FFF8E4"]
const LAMP := Color("FFE0A0")
const DARK := Color("2B3A5E")
const DUSTY := [Color("7A7468"), Color("EAE4D6")]
## Per form: [wall, shade, trim, roof].
const STUFF := [[Color("F2F6FF"), Color("C4D6F8"), Color("3E74D8"), Color("DCE6FA")],
	[Color("D8A868"), Color("A87840"), Color("F0E0B8"), Color("8A5E34")],
	[Color("D4CFC4"), Color("A8A4AC"), Color("EDE8DC"), Color("5C5870")]]

static var _body: StandardMaterial3D


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/truss_master_builder.gdshader")
	motes = false


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


# ------------------------------------------------------------- what he builds

func model(thing: String, team_col: Color, rec: Dictionary) -> Node3D:
	var f := _f(rec)
	match thing:
		"turret":
			return _turret(f, team_col)
		"pylon":
			return _tower(f, team_col)
		"tripwire":
			return _trap(f, team_col)
		"wall":
			return _wall_panel(f, team_col)
	return null


static func _put(parent: Node3D, key: String, f: int, lay: Callable, at := Vector3.ZERO) -> MeshInstance3D:
	if _body == null:
		_body = StandardMaterial3D.new()
		_body.vertex_color_use_as_albedo = true
		_body.vertex_color_is_srgb = true
		_body.roughness = 0.85
		ArtDirection.add_ink(_body, 0.014)
	var mi: MeshInstance3D = Toy._put(parent, "mb %s %d" % [key, f], lay, at)
	mi.material_override = _body
	return mi


static func _lit(parent: Node3D, title: String, key: String, lay: Callable, mat: Material, at := Vector3.ZERO) -> void:
	Toy._lit(parent, title, "mb " + key, lay, mat, at)


## Courses of blocks (or boards) round a square `wide` across, up from `y`.
static func _courses(b: Toy.Build, f: int, y: float, rows: int, tall: float, wide: float) -> void:
	var s: Array = STUFF[f - 1]
	b.box(Vector3(0, y, 0), Vector3(wide - 0.06, rows * tall, wide - 0.06), s[1])
	for k in rows:
		for side in 4:
			b.place = Transform3D(Basis(Vector3.UP, TAU * side / 4.0), Vector3.ZERO)
			var cut := wide * (0.6 if (k + side) % 2 == 0 else 0.4)
			b.box(Vector3(-wide * 0.5 + cut * 0.5, y + tall * k, wide * 0.5 - 0.04), Vector3(cut - 0.02, tall - 0.018, 0.08), s[0] if k % 3 != 1 else (s[0] as Color).lerp(s[1], 0.45), 0.012)
			b.box(Vector3(wide * 0.5 - (wide - cut) * 0.5, y + tall * k, wide * 0.5 - 0.04), Vector3(wide - cut - 0.02, tall - 0.018, 0.08), (s[0] as Color).lerp(s[1], 0.25), 0.012)
	b.place = Transform3D.IDENTITY


## A slanting board across a face, for scaffolding: from `a` to `z` in X and Y.
static func _brace(b: Toy.Build, f: int, a: Vector2, z: Vector2, out: float, turn: float) -> void:
	var way := z - a
	b.place = Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * Transform3D(Basis(Vector3.BACK, way.angle() - PI / 2.0), Vector3(a.x, a.y, out))
	b.box(Vector3.ZERO, Vector3(0.055, way.length(), 0.035), STUFF[f - 1][2])
	b.place = Transform3D.IDENTITY


static func _turret(f: int, team_col: Color) -> Node3D:
	var s: Array = STUFF[f - 1]
	var root := Node3D.new()
	for k in 3:
		var a := TAU * k / 3.0
		var hip := Toy._pivot(root, "Leg%d" % k, Vector3(sin(a) * 0.15, 0.64, cos(a) * 0.15), a)
		_put(hip, "leg", f, func(b: Toy.Build) -> void:
			b.place = Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3.ZERO)
			b.box(Vector3(0, -0.68, 0.0), Vector3(0.09, 0.66, 0.09), s[1])
			b.box(Vector3(0, -0.36, 0.0), Vector3(0.12, 0.05, 0.12), s[2])
			b.place = Transform3D.IDENTITY
			b.box(Vector3(0, -0.64, 0.3), Vector3(0.2, 0.06, 0.2), s[1]))
	var head := Toy._pivot(root, "Head", Vector3(0, 0.95, 0))
	_put(head, "head", f, func(b: Toy.Build) -> void:
		b.drum(Vector3(0, -0.30, 0), 0.24, 0.12, s[1], 12)
		b.drum(Vector3(0, -0.18, 0), 0.30, 0.14, s[0], 12)
		b.drum(Vector3(0, 0.02, 0), 0.30, 0.15, s[0], 12)
		b.drum(Vector3(0, 0.17, 0), 0.34, 0.05, s[2], 12)
		for i in 6:
			var a := TAU * (i + 0.5) / 6.0
			b.place = Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
			b.box(Vector3(0, 0.21, 0.28), Vector3(0.12, 0.1, 0.08), s[0])
			b.box(Vector3(0, -0.12, 0.29), Vector3(0.05, 0.14, 0.05), DARK)
		b.place = Transform3D.IDENTITY
		if f == 3:
			b.drum(Vector3(0, 0.22, -0.04), 0.23, 0.28, s[3], 12, 0.02)
		elif f == 2:
			b.box(Vector3(0, 0.22, -0.05), Vector3(0.05, 0.3, 0.05), s[1])
			b.box(Vector3(0, 0.44, -0.05), Vector3(0.36, 0.035, 0.05), s[2])
		else:
			b.drum(Vector3(0, 0.22, -0.02), 0.2, 0.2, s[3], 4, 0.01))
	_lit(head, "TeamLight", "band", func(b: Toy.Build) -> void:
		b.drum(Vector3(0, -0.035, 0), 0.325, 0.055, Color.WHITE, 14), Toy._team_mat(team_col))
	_lit(head, "Lamp", "lamp", func(b: Toy.Build) -> void:
		b.drum(Vector3(0, 0.5 if f == 3 else 0.46, -0.04), 0.035, 0.07, Color.WHITE, 8), DarkRelay.glow_mat(LAMP, 1.4))
	var glow := DarkRelay.glow_mat(LAMP, TrussFx.COIL_GLOW)
	var coil := MeshInstance3D.new()
	coil.name = "Coil"
	coil.material_override = glow
	head.add_child(coil)
	# The gun is a pencil as thick as an arm.
	var gun := Toy._pivot(head, "Barrel", Vector3(0, 0.02, 0.2))
	var along := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	_put(gun, "gun", f, func(b: Toy.Build) -> void:
		b.place = along
		b.drum(Vector3(0, 0.06, 0), 0.08, 0.06, Color("FF9AC0"), 8)
		b.drum(Vector3(0, 0.12, 0), 0.085, 0.05, s[2], 8)
		b.drum(Vector3(0, 0.17, 0), 0.075, 0.30, Color("FFC23A"), 6)
		b.drum(Vector3(0, 0.47, 0), 0.075, 0.12, Color("EBCB9A"), 6, 0.03))
	_lit(gun, "Tip", "tip", func(b: Toy.Build) -> void:
		b.place = along
		b.drum(Vector3(0, 0.58, 0), 0.034, 0.07, Color.WHITE, 8, 0.004), glow)
	return root


## The Keystone: the castle's own tower.
static func _tower(f: int, team_col: Color) -> Node3D:
	var s: Array = STUFF[f - 1]
	var root := Node3D.new()
	_put(root, "tower", f, func(b: Toy.Build) -> void:
		b.box(Vector3.ZERO, Vector3(1.24, 0.12, 1.24), s[1], 0.02)
		_courses(b, f, 0.12, 8, 0.26, 0.86)
		b.box(Vector3(0, 0.12, 0.44), Vector3(0.34, 0.5, 0.06), DARK)
		b.drum(Vector3(0, 0.6, 0.41), 0.17, 0.03, s[2], 10)
		if f == 2:
			# Scaffolding up every side.
			for side in 4:
				var turn := TAU * side / 4.0
				for k in 2:
					_brace(b, f, Vector2(-0.44, 0.2 + k), Vector2(0.44, 1.1 + k), 0.52, turn)
				b.place = Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO)
				b.box(Vector3(0.48, 0.0, 0.52), Vector3(0.07, 2.3, 0.07), s[1])
				b.box(Vector3(0, 1.12, 0.52), Vector3(1.0, 0.05, 0.14), s[2])
				b.place = Transform3D.IDENTITY)
	_lit(root, "Core", "window", func(b: Toy.Build) -> void:
		for side in 4:
			b.place = Transform3D(Basis(Vector3.UP, TAU * side / 4.0), Vector3.ZERO)
			b.box(Vector3(0, 1.42, 0.43), Vector3(0.24, 0.36, 0.05), Color.WHITE), DarkRelay.glow_mat(LAMP, 1.8))
	_lit(root, "TeamLight", "course", func(b: Toy.Build) -> void:
		b.box(Vector3(0, 2.22, 0), Vector3(0.92, 0.1, 0.92), Color.WHITE), Toy._team_mat(team_col))
	_put(root, "battlements", f, func(b: Toy.Build) -> void:
		b.box(Vector3(0, 2.32, 0), Vector3(1.12, 0.14, 1.12), s[2], 0.02)
		for i in 8:
			var a := TAU * i / 8.0
			var p := Vector3(signf(roundf(sin(a) * 2.0)), 0, signf(roundf(cos(a) * 2.0))) * 0.46
			b.box(p + Vector3(0, 2.46, 0), Vector3(0.2, 0.2, 0.2), s[0]))
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		_put(Toy._pivot(root, "Foot%d" % k, Vector3(sin(a) * 0.48, 0.27, cos(a) * 0.48), a), "foot", f, func(b: Toy.Build) -> void:
			b.box(Vector3(0, -0.25, 0.24), Vector3(0.3, 0.42, 0.36), s[1], 0.02)
			b.box(Vector3(0, 0.17, 0.2), Vector3(0.24, 0.12, 0.26), s[2], 0.02))
	# Pencils that go round the window, still drawing.
	_put(Toy._pivot(root, "CoreRing", Vector3(0, 1.6, 0)), "ring", f, func(b: Toy.Build) -> void:
		for i in 4:
			b.place = Transform3D(Basis(Vector3.UP, TAU * i / 4.0) * Basis(Vector3.BACK, -PI / 2.0), Basis(Vector3.UP, TAU * i / 4.0) * Vector3(0, 0, 0.84))
			b.drum(Vector3(0, -0.18, 0), 0.035, 0.28, Color("FFC23A"), 6)
			b.drum(Vector3(0, 0.10, 0), 0.035, 0.09, Color("EBCB9A"), 6, 0.006))
	var cap := Toy._pivot(root, "Cap", Vector3(0, 2.6, 0))
	_put(cap, "cap", f, func(b: Toy.Build) -> void:
		b.drum(Vector3(0, -0.14, 0), 0.36, 0.56, s[3], 4 if f == 1 else 12, 0.03)
		b.drum(Vector3(0, 0.38, 0), 0.025, 0.42, s[2], 8))
	_lit(cap, "Flag", "flag", func(b: Toy.Build) -> void:
		b.box(Vector3(0.2, 0.58, 0), Vector3(0.36, 0.2, 0.035), Color.WHITE), Toy._team_mat(team_col))
	return root


## The Tripwire: a pair of dividers standing on a scrap of plan.
static func _trap(f: int, team_col: Color) -> Node3D:
	var root := Node3D.new()
	_put(root, "trap", f, func(b: Toy.Build) -> void:
		b.box(Vector3.ZERO, Vector3(0.5, 0.025, 0.4), Color("2A5CC0"), 0.004)
		for i in 3:
			b.box(Vector3(-0.14 + 0.14 * i, 0.025, 0), Vector3(0.012, 0.006, 0.34), Color("DDEEFF"), 0.001)
			b.box(Vector3(0, 0.025, -0.12 + 0.12 * i), Vector3(0.44, 0.006, 0.012), Color("DDEEFF"), 0.001))
	_lit(root, "TeamLight", "trap light", func(b: Toy.Build) -> void:
		b.drum(Vector3(0, 0.03, 0), 0.13, 0.03, Color.WHITE, 12), Toy._team_mat(team_col))
	_lit(root, "Eye", "trap eye", func(b: Toy.Build) -> void:
		b.drum(Vector3(0, 0.15, 0), 0.035, 0.05, Color.WHITE, 8), DarkRelay.glow_mat(LAMP, 2.0))
	for k in 3:
		var a := TAU * k / 3.0
		_put(Toy._pivot(root, "Claw%d" % k, Vector3(sin(a) * 0.2, 0.07, cos(a) * 0.2), a), "claw", f, func(b: Toy.Build) -> void:
			b.place = Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3.ZERO)
			b.box(Vector3(0, -0.02, 0.0), Vector3(0.035, 0.13, 0.035), Color("E8B040"), 0.006))
	_put(Toy._pivot(root, "Spool", Vector3(0, 0.085, 0)), "spool", f, func(b: Toy.Build) -> void:
		b.drum(Vector3(0, -0.02, 0), 0.075, 0.06, Color("E8B040"), 10))
	return root


static func _wall_panel(f: int, team_col: Color) -> Node3D:
	var s: Array = STUFF[f - 1]
	var root := Node3D.new()
	var wide := TrussModel.PANEL
	_put(root, "sill", f, func(b: Toy.Build) -> void:
		b.box(Vector3.ZERO, Vector3(wide, 0.07, 0.46), s[1]))
	for k in 5:
		_put(root, "row%d" % k, f, func(b: Toy.Build) -> void:
			var cuts: Array = [[0.0, 0.5, 1.0], [0.0, 0.25, 0.75, 1.0]][k % 2]
			for i in cuts.size() - 1:
				var from: float = cuts[i] * wide
				var to: float = cuts[i + 1] * wide
				b.box(Vector3((from + to - wide) * 0.5, 0, 0), Vector3(to - from - 0.012, 0.285, 0.3), (s[0] as Color).lerp(s[1], 0.4 * RiseFx.odd(k * 5 + i * 3)), 0.02)
			if f == 2 and k == 2:
				b.box(Vector3(0, 0.05, 0), Vector3(wide, 0.09, 0.38), s[2])
			if k == 3 and f != 2:
				b.box(Vector3(0, 0.02, 0), Vector3(0.09, 0.26, 0.33), DARK), Vector3(0, 0.07 + 0.3 * k, 0))
	_lit(root, "TeamLight", "wall light", func(b: Toy.Build) -> void:
		b.box(Vector3(0, 0.05, 0), Vector3(wide, 0.07, 0.38), Color.WHITE), Toy._team_mat(team_col))
	var crown := Toy._pivot(root, "Crown", Vector3(0, 1.57, 0))
	_put(crown, "crown", f, func(b: Toy.Build) -> void:
		b.box(Vector3(0, 0.0, 0), Vector3(wide, 0.12, 0.4), s[2], 0.014)
		for x: float in [-0.25, 0.25]:
			if f == 2:
				# Sharpened stakes.
				for d: float in [-0.13, 0.0, 0.13]:
					b.drum(Vector3(wide * x + d, 0.12, 0), 0.06, 0.3, s[0], 7, 0.012)
			else:
				b.box(Vector3(wide * x, 0.12, 0), Vector3(wide * 0.28, 0.24, 0.32), s[0], 0.02)
				if f == 3:
					b.box(Vector3(wide * x, 0.36, 0), Vector3(wide * 0.31, 0.05, 0.36), s[3], 0.014))
	_lit(crown, "Edge", "wall edge", func(b: Toy.Build) -> void:
		b.box(Vector3(0, 0.03, 0), Vector3(wide, 0.05, 0.43), Color.WHITE), DarkRelay.glow_mat(LAMP, 1.5))
	Toy.Snap.on(root, 0.3)
	return root


# ------------------------------------------------------------------ drawing

## A straight line of light from `a` to `b`, `late` seconds in.
static func _line(a: Vector3, b: Vector3, late := 0.0, width := 0.1) -> Array:
	var way := b - a
	var turn := Basis.IDENTITY if way.normalized().dot(Vector3.UP) < -0.999 else Basis(Quaternion(Vector3.UP, way.normalized()))
	return [Transform3D(turn * Basis.from_scale(Vector3(1, way.length(), 1)), a), late, width]


## The drawing of a box `size` big, line by line, each a little too long at
## both ends like a draftsman's. `turn` faces it.
static func _draft(root: Node3D, size: Vector3, life: float, turn := 0.0, colors := INK, step := 0.02) -> void:
	var out := []
	var way := Basis(Vector3.UP, turn)
	var x := size.x * 0.5
	var z := size.z * 0.5
	var corners := [Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(x, 0, z), Vector3(-x, 0, z)]
	for level in 3:
		var y := size.y * level * 0.5 + 0.05
		for i in 4:
			var a: Vector3 = way * (corners[i] + Vector3(0, y, 0))
			var b: Vector3 = way * (corners[(i + 1) % 4] + Vector3(0, y, 0))
			var more := (b - a).normalized() * 0.12
			out.append(_line(a - more, b + more, step * out.size(), 0.09))
	for i in 4:
		var a: Vector3 = way * corners[i]
		out.append(_line(a, a + Vector3(0, size.y + 0.15, 0), step * out.size(), 0.09))
	# The dimension line beside it, with its two ticks.
	var from: Vector3 = way * Vector3(-x, 0.05, z + 0.3)
	var to: Vector3 = way * Vector3(x, 0.05, z + 0.3)
	var tick: Vector3 = way * Vector3(0, 0, 0.12)
	for l: Array in [[from, to], [from - tick, from + tick], [to - tick, to + tick]]:
		out.append(_line(l[0], l[1], step * 6.0, 0.06))
	StrandFx.up(root, StrandFx.line(), colors, out, life, {"draw_time": 0.1, "taper": 0.0})


## A block of what he is building with, about its middle, 1 m long.
static func _block(f: int) -> ArrayMesh:
	return PropFx.made("mb_block%d" % f, func(st: SurfaceTool) -> void:
		var s: Array = STUFF[f - 1]
		var a := Color(s[0], 0.05)
		var b := Color(s[2], 0.05)
		if f == 1:
			# A sheet of plan, folded once.
			for k: float in [-1.0, 1.0]:
				PropFx.face(st, [Vector3(0, 0, -0.35), Vector3(0, 0, 0.35), Vector3(0.5 * k, 0.16, 0.35), Vector3(0.5 * k, 0.16, -0.35)], a)
				PropFx.face(st, [Vector3(0.1 * k, 0.045, -0.2), Vector3(0.1 * k, 0.045, 0.2), Vector3(0.4 * k, 0.14, 0.2), Vector3(0.4 * k, 0.14, -0.2)], b)
		elif f == 2:
			PropFx.box(st, Vector3.ZERO, Vector3(1.3, 0.1, 0.3), a)
			PropFx.box(st, Vector3(0.5, 0, 0), Vector3(0.07, 0.13, 0.33), Color(s[1], 0.0))
			PropFx.box(st, Vector3(-0.5, 0, 0), Vector3(0.07, 0.13, 0.33), Color(s[1], 0.0))
		else:
			PropFx.box(st, Vector3.ZERO, Vector3(0.9, 0.5, 0.55), a, 0.96)
			PropFx.box(st, Vector3(0, 0.02, 0), Vector3(0.7, 0.52, 0.4), Color(s[1], 0.0)))


## The pencil, one unit long, its point toward +Z.
static func _pencil() -> ArrayMesh:
	return PropFx.made("mb_pencil", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0, -0.08), Vector3(0.12, 0.12, 0.66), W.paint("FFC23A", 0.15))
		PropFx.box(st, Vector3(0, 0, -0.46), Vector3(0.13, 0.13, 0.12), W.paint("FF9AC0", 0.1))
		for i in 4:
			var a := TAU * (i + 0.5) / 4.0
			var b := TAU * (i + 1.5) / 4.0
			PropFx.face(st, [Vector3(cos(a) * 0.085, sin(a) * 0.085, 0.25), Vector3(0, 0, 0.5), Vector3(cos(b) * 0.085, sin(b) * 0.085, 0.25)], W.paint("8CC0FF", 0.8)))


## One piece of the Keystone's tower, 0.54 m tall, around +Y.
static func _section(f: int) -> ArrayMesh:
	return PropFx.made("mb_section%d" % f, func(st: SurfaceTool) -> void:
		var s: Array = STUFF[f - 1]
		for k in 2:
			PropFx.box(st, Vector3(0, 0.135 + 0.27 * k, 0), Vector3(0.88 - 0.05 * k, 0.25, 0.88 - 0.05 * k), Color((s[0] as Color).lerp(s[1], 0.35 * k), 0.03))
		PropFx.box(st, Vector3(0, 0.27, 0), Vector3(0.9, 0.04, 0.9), Color(s[2], 0.05)))


static func _bits(root: Node3D, f: int, count: int, at: Vector3, out: float, up: float, size: float, life := 0.85, delay := 0.0) -> void:
	Wild.scatter(root, _block(f), count, at, out, up, size, life, delay)


static func _dusty(root: Node3D, puffs: Array, life := 0.7, thick := 0.38) -> void:
	PuffFx.burst(root, DUSTY[0], DUSTY[1], puffs, life, thick)


# ----------------------------------------------------------------- effects

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	if rec.ground == "dug_in":
		# Dug In: a low wall is drawn round him and turns solid.
		_draft(root, Vector3(1.9, 0.7, 1.9) * sc, 0.6)
		Wild.stand(root, _low(f), Wild.ring(8, 1.05 * sc, Vector3.ONE * 0.62 * sc, 0.0, 0.14, 0.0, 0.2), 0.95, {}, 0.0, 0.1)
		return
	_bits(root, f, 4 + f, Vector3(0, 1.1, 0) * sc, 1.8, 2.6, 0.18 * sc, 0.7)
	W.hoops(root, CHALK, 0.8 * sc, 0.35, Vector2(0.3, 1.0), 0.12, [1.1 * sc])


## A bit of low wall with a merlon on it, one unit wide.
static func _low(f: int) -> ArrayMesh:
	return PropFx.made("mb_low%d" % f, func(st: SurfaceTool) -> void:
		var s: Array = STUFF[f - 1]
		PropFx.box(st, Vector3(0, 0.22, 0), Vector3(1.0, 0.44, 0.26), Color(s[0], 0.04))
		PropFx.box(st, Vector3(0, 0.46, 0), Vector3(1.04, 0.07, 0.34), Color(s[2], 0.06))
		PropFx.box(st, Vector3(-0.27, 0.62, 0), Vector3(0.36, 0.26, 0.26), Color((s[0] as Color).lerp(s[1], 0.3), 0.04))
		PropFx.box(st, Vector3(0.27, 0.62, 0), Vector3(0.36, 0.26, 0.26), Color(s[0], 0.04)))


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	var from: Vector3 = root.global_position
	var to := Vector3(float(ev.get("px", from.x)) - from.x, 0, float(ev.get("pz", from.z)) - from.z).limit_length(float(ev.get("rng", 8.0)))
	# A mine is hidden: only his own side sees where it goes. The rest shows
	# where the viewer can see.
	if AbilityFx.is_hostile(u.team) if rec.ground == "tripwire" else not Game.viewer_sees_landing(u.team, from + to):
		return
	if to.length() > 0.6:
		_jump(root, Vector3(0, 1.2, 0), to + Vector3(0, 0.3, 0))
	var spot := AbilityFx.spawn_root(from + to, 1.6)
	if spot == null:
		return
	match rec.ground:
		"arc_turret":
			var a = AbilityFx._ability_of(u, "Q")
			_draft(spot, Vector3(0.8, 1.3, 0.8), (a.build_time if a != null else 0.5) + 0.3)
			for k in 3:
				_bits(spot, f, 3, Vector3(0, 0.3, 0), 1.2, 2.6, 0.16, 0.5, 0.12 * k)
		"blast_wall":
			var a = AbilityFx._ability_of(u, "W")
			var way := AbilityFx.aim_dir(ev, u)
			_draft(spot, Vector3(float(ev.get("wall_length", a.wall_length if a != null else 5.0)), 1.8, 0.4), float(ev.get("dl", 0.4)) + 0.2, atan2(way.x, way.z), INK, 0.012)
		"tripwire":
			_draft(spot, Vector3(0.7, 0.3, 0.7), 0.6)
		"keystone":
			var wait := maxf(float(ev.get("dl", 1.0)), 0.3)
			_draft(spot, Vector3(1.2, 2.6, 1.2), wait + 0.1, 0.0, INK, wait * 0.03)
			_draft(spot, Vector3(1.7, 0.1, 1.7), wait + 0.1, PI / 4.0, GOLD, wait * 0.03)
			# The tower comes down piece by piece, the last one as it lands.
			PropFx.play(spot, _section(f), 4, wait + 0.08, 12.0, func(i: int, t: float) -> Transform3D:
				var lands := wait * (0.4 + 0.2 * i)
				var k := clampf((t - lands + 0.3) / 0.3, 0.0, 1.0)
				if k <= 0.0:
					return PropFx.GONE
				var squash := 1.0 - 0.14 * sin(PI * clampf((t - lands) / 0.12, 0.0, 1.0))
				return Transform3D(Basis.from_scale(Vector3(1, squash, 1)), Vector3(0, 0.1 + 0.54 * i + 8.0 * (1.0 - k * k), 0)))


## The pencil flies from his hand to the spot and rules a line on the way.
func _jump(root: Node3D, a: Vector3, b: Vector3) -> void:
	StrandFx.up(root, StrandFx.line(), INK, [_line(a, b, 0.0, 0.14)], 0.34, {"draw_time": 0.16, "taper": 0.0})
	var way := (b - a).normalized()
	PropFx.play(root, _pencil(), 1, 0.3, a.distance_to(b) + 2.0, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / 0.17, 0.0, 1.0)
		return Transform3D(Basis.looking_at(-way, Vector3.UP) * Basis(Vector3.BACK, t * 20.0) * Basis.from_scale(Vector3.ONE * 0.6 * clampf((0.3 - t) / 0.08, 0.0, 1.0)), a.lerp(b, k)))


func dress(thing, _root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "blast_wall" or thing.get("a") == null:
		return false
	SkinKit.painting = null
	var f := _f(rec)
	var wait: float = 0.0 if thing._up else maxf(thing.delay, 0.0)
	var at := AbilityFx.spawn_root(Vector3((thing.a.x + thing.b.x) * 0.5, 0, (thing.a.z + thing.b.z) * 0.5), 1.4 + wait)
	if at == null or not Game.viewer_sees_landing(thing.team, at.global_position):
		return false
	var long: float = Game.flat_dist(thing.a, thing.b)
	var line: Vector3 = (thing.b - thing.a).normalized()
	for i in 5:
		_bits(at, f, 3 + f, line * long * (i - 2) * 0.22 + Vector3(0, 0.3, 0), 2.2, 3.4, 0.2, 0.8, wait + 0.04 * i)
	var puffs := []
	for i in 10:
		var s := 1.0 if i % 2 == 0 else -1.0
		puffs.append([line * long * ((i + 0.5) / 10.0 - 0.5) + Vector3(0, 0.15, 0), line.cross(Vector3.UP) * s * 2.0 + Vector3(0, 0.4, 0), 0.8, wait])
	_dusty(at, puffs, 0.65, 0.32)
	return false


func shock(root: Node3D, r: float, cue: String) -> bool:
	SkinKit.painting = null
	var f: int = W.form("truss", root)
	W.hoops(root, CHALK, r, 0.38, Vector2(0.15, 1.0), 0.26, [0.12, 0.5])
	match cue:
		"truss_mine_blast":
			AbilityFx.flash(root, Vector3(0, 0.5, 0), LAMP, r * 1.1, 0.16)
			_draft(root, Vector3(r * 1.2, 0.9, r * 1.2), 0.45, 0.5, INK, 0.004)
			_bits(root, f, 18, Vector3(0, 0.25, 0), r * 1.9, 5.2, 0.3, 0.95)
			_dusty(root, PuffFx.ring(10, r * 0.4, 1.0, 2.8, 0.8))
		"truss_keystone_land":
			AbilityFx.flash(root, Vector3(0, 0.6, 0), LAMP, r * 1.1, 0.18)
			W.hoops(root, GOLD, r * 0.95, 0.5, Vector2(0.1, 1.0), 0.34, [0.2], 0.06)
			Wild.stand(root, _low(f), Wild.ring(10, r * 0.55, Vector3.ONE * 0.9, 0.6), 0.9, {}, 0.0, 0.1)
			_bits(root, f, 26, Vector3(0, 0.4, 0), r * 1.9, 5.4, 0.36, 1.1)
			_dusty(root, PuffFx.ring(16, r * 0.5, 1.4, 3.8, 0.8), 0.9, 0.42)
		_:
			_bits(root, f, 8, Vector3(0, 0.8, 0), r * 1.4, 3.2, 0.2, 0.7)
			AbilityFx.flash(root, Vector3(0, 0.9, 0), LAMP, r * 0.7, 0.14)
	return true


## An Arc Turret's bolt is a pencil.
func rivet(packet: Node3D) -> void:
	SkinKit.painting = null
	var last := [packet.position, Basis.IDENTITY]
	PropFx.play(packet, _pencil(), 1, 1.0, 2.0, func(_i: int, t: float) -> Transform3D:
		if is_instance_valid(packet):
			var way: Vector3 = packet.position - last[0]
			if way.length() > 0.01:
				last[1] = Basis.looking_at(-way.normalized(), Vector3.UP)
			last[0] = packet.position
		return Transform3D((last[1] as Basis) * Basis(Vector3.BACK, t * 24.0) * Basis.from_scale(Vector3.ONE * 0.75), Vector3.ZERO))
	SkinKit.painting = SkinKit.of("truss_master_builder")


func stuck(root: Node3D, _way: Vector3) -> void:
	var was := SkinKit.painting
	SkinKit.painting = null
	_bits(root, W.form("truss", root), 4, Vector3.ZERO, 2.0, 2.2, 0.15, 0.55)
	SkinKit.painting = was


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	var f := _f(rec)
	StrandFx.up(root, StrandFx.hoop(), INK, [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * 0.85 * sc)), 0.0, 0.14]], 0.28, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	_bits(root, f, 4 + f, Vector3.ZERO, 2.2, 2.4, 0.17, 0.65)


## Basic attack: two ruled strokes crossed on the target, and what they cut.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	var reach := clampf(gap - 0.1, 0.9, 1.9)
	SlashFx.cut(pivot, INK, 1.6, [[SlashFx.at(0.0, reach, 0.0, 0.35), 0.0, 1.0]], 0.26, {"swell": Vector2(0.85, 1.0), "body": 0.4})
	StrandFx.up(pivot, StrandFx.line(), INK, [_line(Vector3(-0.5, -0.4, reach), Vector3(0.5, 0.4, reach), 0.04, 0.09), _line(Vector3(-0.5, 0.4, reach), Vector3(0.5, -0.4, reach), 0.08, 0.09)], 0.32, {"draw_time": 0.06, "taper": 0.0})
	_bits(pivot, f, 3 + f, Vector3(0, 0, reach), 1.7, 1.9, 0.14, 0.6, 0.06)
	return true


# ----------------------------------------------------- recall and death

## The rolled drawing has flown off: the last few lines on the floor rub
## themselves out, and scraps come down.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_draft(root, Vector3(1.6, 0.05, 1.1) * sc, 0.8)
	StrandFx.up(root, StrandFx.line(), INK, [_line(Vector3(0, 0.3, 0), Vector3(0, 7.0, 0), 0.0, 0.12)], 0.5, {"draw_time": 0.12})
	Wild.fall(root, _block(1), 6 + 2 * _f(rec), 0.7 * sc, 2.4 * sc, 1.5, 0.2 * sc, 0.4)
	_dusty(root, PuffFx.ring(8, 0.5 * sc, 0.6 * sc, 1.2, 0.3), 0.7, 0.3)
	return true


## His lines come undone. When the body goes, the plan is left on the floor as
## plain light, and it goes too, in the order he drew it.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var f := _f(rec)
	_bits(root, f, 8, Vector3(0, 1.2, 0) * sc, 1.4, 1.4, 0.24 * sc, 1.1)
	_dusty(root, PuffFx.ring(9, 0.6 * sc, 0.8 * sc, 1.5, 0.3), 0.8)
	_draft(root, Vector3(1.0, 1.5 + 0.2 * f, 0.8) * sc, 1.1, 0.0, INK, 0.03)
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		_draft(root, Vector3(1.8, 0.05, 1.2) * sc, 1.3, 0.0, INK, 0.05)
		PropFx.play(root, _pencil(), 1, 1.5, 3.0, func(_i: int, t: float) -> Transform3D:
			var roll := 1.0 - pow(1.0 - minf(t / 1.2, 1.0), 2.0)
			return Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, -9.0 * roll) * Basis.from_scale(Vector3.ONE * 0.42 * clampf((1.5 - t) / 0.3, 0.0, 1.0)), Vector3(0, 0.04, 0.7 + 0.5 * roll) * sc))
		_bits(root, 1, 7, Vector3(0, 0.4, 0) * sc, 1.2, 1.8, 0.22 * sc, 1.2)
		_dusty(root, PuffFx.ring(9, 0.5 * sc, 0.7 * sc, 1.1, 0.3), 0.8, 0.32))
	return true
