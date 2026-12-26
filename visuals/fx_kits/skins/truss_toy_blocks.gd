extends "res://visuals/fx_kits/truss.gd"
## Toy Blocks: what Truss builds is built of plastic bricks. They hop over from
## his hand, click on row by row, and fly apart when it goes off. The bricks
## keep to colors that can't be taken for a team's.

const YELLOW := Color("FFC91F")
const BLUE := Color("2C7BE5")
const ORANGE := Color("FF8E1F")
const WHITE := Color("F2F0E6")
const GRAY := Color("9AA3AE")
const INKY := Color("2B3038")
const LAMP := Color("FFE27A")
const SET := [YELLOW, BLUE, ORANGE, WHITE]
## One stud's room, and the height of a brick.
const UNIT := 0.16
const TALL := 0.19

static var _meshes_made := {}
static var _plastic: Array = [null, null]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/truss_toy_blocks.gdshader")


# ------------------------------------------------------------------ bricks

## Collects bricks into one mesh with a color of its own on each.
class Build:
	var at := PackedVector3Array()
	var out := PackedVector3Array()
	var tint := PackedColorArray()
	var tris := PackedInt32Array()
	var place := Transform3D.IDENTITY

	func _point(p: Vector3, n: Vector3, c: Color) -> void:
		at.append(place * p)
		out.append((place.basis * n).normalized())
		tint.append(c)

	## A box `size` big standing on `foot`, its edges taken off.
	func box(foot: Vector3, size: Vector3, c: Color, edge := 0.012) -> void:
		var first := at.size()
		var h := size * 0.5
		var mid := foot + Vector3(0, h.y, 0)
		edge = minf(edge, minf(h.x, minf(h.y, h.z)) * 0.6)
		# Each corner is three points, one per side it touches.
		for i in 8:
			var s := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
			for axis in 3:
				var p := h - Vector3.ONE * edge
				p[axis] = h[axis]
				var n := s * 0.22
				n[axis] = s[axis]
				_point(mid + p * s, n, c)
		var p := func(i: int, axis: int) -> int: return first + i * 3 + axis
		for axis in 3:
			var u := 1 << ((axis + 1) % 3)
			var v := 1 << ((axis + 2) % 3)
			for side in 2:
				var o := (1 << axis) if side == 1 else 0
				var q := [p.call(o, axis), p.call(o | u, axis), p.call(o | u | v, axis), p.call(o | v, axis)]
				_quad(q, side == 0)
			# The four bevels that run along this axis.
			var b := (axis + 1) % 3
			var d := (axis + 2) % 3
			for k in 4:
				var o := (u if k & 1 else 0) | (v if k & 2 else 0)
				var far := o | (1 << axis)
				_quad([p.call(o, b), p.call(far, b), p.call(far, d), p.call(o, d)], (k == 1 or k == 2))
		for i in 8:
			var flip := (i & 1) ^ ((i >> 1) & 1) ^ ((i >> 2) & 1)
			_tri(p.call(i, 0), p.call(i, 1), p.call(i, 2), flip == 1)

	func _quad(q: Array, flip: bool) -> void:
		_tri(q[0], q[1], q[2], flip)
		_tri(q[0], q[2], q[3], flip)

	## Godot draws a face whose corners run clockwise.
	func _tri(a: int, b: int, c: int, flip: bool) -> void:
		tris.append_array(PackedInt32Array([a, b, c] if flip else [a, c, b]))

	## A round piece `r` wide at its foot and `top` at its top, along +Y.
	func drum(foot: Vector3, r: float, tall: float, c: Color, sides := 12, top := -1.0, edge := 0.01) -> void:
		var up := r if top < 0.0 else top
		var rows := [[0.0, r, -0.2], [tall - edge, up, 0.2], [tall, up - edge, 0.95]]
		var first := at.size()
		for row: Array in rows:
			for i in sides:
				var a := TAU * i / sides
				var way := Vector3(sin(a), 0, cos(a))
				_point(foot + way * row[1] + Vector3(0, row[0], 0), way * (1.0 - absf(row[2])) + Vector3(0, row[2], 0), c)
		for k in rows.size() - 1:
			for i in sides:
				var j := (i + 1) % sides
				_quad([first + k * sides + i, first + k * sides + j, first + (k + 1) * sides + j, first + (k + 1) * sides + i], false)
		var lid := first + (rows.size() - 1) * sides
		for i in range(1, sides - 1):
			_tri(lid, lid + i, lid + i + 1, false)
			_tri(first, first + i, first + i + 1, true)

	## A brick `nx` by `nz` studs and `rows` high, with its studs unless `flat`.
	func brick(foot: Vector3, nx: int, nz: int, c: Color, rows := 1.0, flat := false, unit := UNIT) -> void:
		var tall := TALL * rows * unit / UNIT
		box(foot, Vector3(nx * unit - 0.008, tall - 0.006, nz * unit - 0.008), c)
		if flat:
			return
		for x in nx:
			for z in nz:
				drum(foot + Vector3((x - (nx - 1) * 0.5) * unit, tall - 0.006, (z - (nz - 1) * 0.5) * unit), unit * 0.3, unit * 0.24, c, 8)

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = at
		a[Mesh.ARRAY_NORMAL] = out
		a[Mesh.ARRAY_COLOR] = tint
		a[Mesh.ARRAY_INDEX] = tris
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


static func _made(key: String, lay: Callable) -> ArrayMesh:
	if not _meshes_made.has(key):
		var b := Build.new()
		lay.call(b)
		_meshes_made[key] = b.mesh()
	return _meshes_made[key]


## Shiny plastic in each brick's own color, outlined in ink or not.
static func plastic(inked := true) -> StandardMaterial3D:
	var k := int(inked)
	if _plastic[k] == null:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.32
		if inked:
			ArtDirection.add_ink(m, 0.014)
		_plastic[k] = m
	return _plastic[k]


static func _put(parent: Node3D, key: String, lay: Callable, at := Vector3.ZERO, inked := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _made(key, lay)
	mi.material_override = plastic(inked)
	mi.position = at
	parent.add_child(mi)
	return mi


## A lit piece named `title`, which the scripts look up for its material.
static func _lit(parent: Node3D, title: String, key: String, lay: Callable, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := _put(parent, key, lay, at)
	mi.name = title
	mi.material_override = mat
	return mi


## One loose brick, a meter long, for what is thrown and stacked.
static func loose_brick(c: Color) -> ArrayMesh:
	return _made("loose" + c.to_html(), func(b: Build) -> void:
		b.box(Vector3(0, -0.3, 0), Vector3(1.0, 0.5, 0.5), c, 0.04)
		for x: float in [-0.25, 0.25]:
			b.drum(Vector3(x, 0.2, 0), 0.15, 0.12, c, 8, -1.0, 0.03))


## Loose bricks thrown about in every color: `opts` as in TossFx.fling().
static func spill(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	var share := maxi(ceili(count / 4.0), 1)
	for i in SET.size():
		if count <= 0:
			return
		var o := {"size": 0.24, "out": 3.0, "up": 4.0, "life": 0.95, "heat": 0.12, "metal": 0.0, "rough": 0.35, "deck": 0.08}
		o.merge(opts, true)
		o["delay"] = float(o.get("delay", 0.0)) + 0.02 * i
		TossFx.fling(root, loose_brick(SET[i]), SET[i], SET[i], mini(share, count) + (i & 1), at, o)
		count -= share


# ------------------------------------------------------------- what he builds

func model(thing: String, team_col: Color, _rec: Dictionary) -> Node3D:
	match thing:
		"turret":
			return _turret(team_col)
		"pylon":
			return _tower(team_col)
		"tripwire":
			return _trap(team_col)
		"wall":
			return _wall_panel(team_col)
	return null


static func _pivot(parent: Node3D, title: String, at: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = title
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	return n


static func _team_mat(col: Color) -> StandardMaterial3D:
	return DarkRelay.glow_mat(col, ArtDirection.TEAM_ENERGY)


## Arc Turret: a round gun house on three feet, with a stud that blinks.
static func _turret(team_col: Color) -> Node3D:
	var root := Node3D.new()
	for k in 3:
		var a := TAU * k / 3.0
		var hip := _pivot(root, "Leg%d" % k, Vector3(sin(a) * 0.15, 0.64, cos(a) * 0.15), a)
		_put(hip, "toy leg%d" % k, func(b: Build) -> void:
			var c: Color = [BLUE, ORANGE, YELLOW][k]
			for i in 3:
				b.brick(Vector3(0, -0.26 - TALL * i, 0.07 + 0.1 * i), 1, 2, c if i != 1 else WHITE, 1.0, i == 0)
			b.box(Vector3(0, -0.64, 0.36), Vector3(0.24, 0.07, 0.3), INKY))
	var head := _pivot(root, "Head", Vector3(0, 0.95, 0))
	_put(head, "toy head", func(b: Build) -> void:
		b.drum(Vector3(0, -0.30, 0), 0.22, 0.1, INKY, 14)
		b.drum(Vector3(0, -0.20, 0), 0.31, 0.17, YELLOW, 14)
		b.drum(Vector3(0, 0.03, 0), 0.31, 0.15, BLUE, 14)
		b.drum(Vector3(0, 0.18, 0), 0.23, 0.08, YELLOW, 14)
		for i in 5:
			var a := TAU * (i + 0.5) / 5.0
			b.drum(Vector3(sin(a) * 0.16, 0.26, cos(a) * 0.16), 0.05, 0.04, YELLOW, 8)
		# Two ear bricks and the mask round the gun.
		for s: float in [-1.0, 1.0]:
			b.brick(Vector3(0.33 * s, -0.14, -0.02), 1, 2, ORANGE)
		b.box(Vector3(0, -0.12, 0.27), Vector3(0.3, 0.26, 0.12), WHITE))
	_lit(head, "TeamLight", "toy band", func(b: Build) -> void:
		b.drum(Vector3(0, -0.03, 0), 0.325, 0.06, WHITE, 14), _team_mat(team_col))
	var blink := _lit(head, "Lamp", "toy lamp", func(b: Build) -> void:
		b.drum(Vector3(0, 0.26, 0), 0.075, 0.09, WHITE, 10), DarkRelay.glow_mat(LAMP, 1.4))
	blink.add_child(Blink.new())
	var glow := DarkRelay.glow_mat(LAMP, TrussFx.COIL_GLOW)
	var coil := MeshInstance3D.new()
	coil.name = "Coil"
	coil.material_override = glow
	head.add_child(coil)
	var gun := _pivot(head, "Barrel", Vector3(0, 0.02, 0.2))
	var along := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	_put(gun, "toy gun", func(b: Build) -> void:
		b.place = along
		b.drum(Vector3(0, 0.1, 0), 0.075, 0.16, GRAY, 10)
		b.drum(Vector3(0, 0.26, 0), 0.1, 0.14, ORANGE, 10)
		b.drum(Vector3(0, 0.40, 0), 0.075, 0.12, GRAY, 10))
	_lit(gun, "Tip", "toy tip", func(b: Build) -> void:
		b.place = along
		b.drum(Vector3(0, 0.52, 0), 0.095, 0.1, WHITE, 10), glow)
	Snap.on(root, 0.5)
	return root


## Keystone: a castle tower three big bricks tall, with battlements and a flag
## in the team's color.
static func _tower(team_col: Color) -> Node3D:
	var root := Node3D.new()
	_put(root, "toy tower", func(b: Build) -> void:
		b.box(Vector3.ZERO, Vector3(1.3, 0.1, 1.3), GRAY, 0.02)
		for i in 28:
			var a := TAU * i / 28.0
			var p := Vector3(sin(a), 0, cos(a)) * 0.8
			p = p.clamp(Vector3(-0.56, 0, -0.56), Vector3(0.56, 0, 0.56)).snapped(Vector3.ONE * 0.16)
			b.drum(p + Vector3(0, 0.1, 0), 0.05, 0.04, GRAY, 8)
		_courses(b, 0.1, 3, 0.94, 0)
		_courses(b, 0.1 + 0.27 * 3, 3, 0.86, 1)
		_courses(b, 0.1 + 0.27 * 6, 2, 0.86, 0)
		# The gate and its arch.
		b.box(Vector3(0, 0.1, 0.46), Vector3(0.36, 0.56, 0.06), INKY)
		b.box(Vector3(0, 0.64, 0.47), Vector3(0.5, 0.1, 0.1), WHITE)
		for s: float in [-1.0, 1.0]:
			b.box(Vector3(0.22 * s, 0.1, 0.47), Vector3(0.08, 0.56, 0.1), WHITE)
			# Arrow slits.
			b.box(Vector3(0.27 * s, 1.95, 0.43), Vector3(0.07, 0.26, 0.04), INKY))
	_lit(root, "Core", "toy window", func(b: Build) -> void:
		b.box(Vector3(0, 1.42, 0.44), Vector3(0.3, 0.36, 0.05), WHITE)
		b.box(Vector3(0, 1.42, -0.44), Vector3(0.3, 0.36, 0.05), WHITE)
		b.box(Vector3(0.44, 1.42, 0), Vector3(0.05, 0.36, 0.3), WHITE)
		b.box(Vector3(-0.44, 1.42, 0), Vector3(0.05, 0.36, 0.3), WHITE), DarkRelay.glow_mat(LAMP, 1.8))
	_lit(root, "TeamLight", "toy course", func(b: Build) -> void:
		b.box(Vector3(0, 2.26, 0), Vector3(0.9, 0.1, 0.9), WHITE), _team_mat(team_col))
	_put(root, "toy battlements", func(b: Build) -> void:
		b.box(Vector3(0, 2.36, 0), Vector3(1.12, 0.12, 1.12), GRAY, 0.02)
		for i in 8:
			var a := TAU * i / 8.0
			var p := Vector3(signf(roundf(sin(a) * 2.0)), 0, signf(roundf(cos(a) * 2.0))) * 0.44
			b.brick(p + Vector3(0, 2.48, 0), 1, 1, SET[i % 4], 1.0, false, 0.22))
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		_put(_pivot(root, "Foot%d" % k, Vector3(sin(a) * 0.48, 0.27, cos(a) * 0.48), a), "toy foot%d" % k, func(b: Build) -> void:
			b.brick(Vector3(0, -0.24, 0.3), 1, 2, SET[k], 1.2, false, 0.2))
	# Little bricks that ride round the window.
	_put(_pivot(root, "CoreRing", Vector3(0, 1.6, 0)), "toy ring", func(b: Build) -> void:
		for i in 6:
			var a := TAU * i / 6.0
			b.place = Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 0.82)
			b.brick(Vector3(0, -0.06, 0), 2, 1, SET[i % 4], 0.8, false, 0.1))
	var cap := _pivot(root, "Cap", Vector3(0, 2.6, 0))
	_put(cap, "toy mast", func(b: Build) -> void:
		b.drum(Vector3(0, -0.12, 0), 0.05, 0.86, WHITE, 8)
		b.drum(Vector3(0, 0.74, 0), 0.075, 0.08, YELLOW, 8))
	_lit(cap, "Flag", "toy flag", func(b: Build) -> void:
		b.box(Vector3(0.26, 0.42, 0), Vector3(0.44, 0.26, 0.04), WHITE), _team_mat(team_col))
	return root


## `count` rows of big bricks round a square `wide` across, from `y` up.
static func _courses(b: Build, y: float, count: int, wide: float, shift: int) -> void:
	var tall := 0.27
	for k in count:
		for side in 4:
			var turn := Transform3D(Basis(Vector3.UP, TAU * side / 4.0), Vector3.ZERO)
			b.place = turn
			var c: Color = SET[(k + side + shift) % 4]
			var d: Color = SET[(k + side + shift + 1) % 4]
			# Two bricks a side, the joint moving from row to row.
			var cut := wide * (0.62 if k % 2 == 0 else 0.38)
			b.box(Vector3(-wide * 0.5 + cut * 0.5, y + tall * k, wide * 0.5 - 0.1), Vector3(cut - 0.01, tall - 0.012, 0.2), c, 0.016)
			b.box(Vector3(wide * 0.5 - (wide - cut) * 0.5, y + tall * k, wide * 0.5 - 0.1), Vector3(wide - cut - 0.01, tall - 0.012, 0.2), d, 0.016)
	b.place = Transform3D.IDENTITY


## Tripwire: one small brick left on the floor.
static func _trap(team_col: Color) -> Node3D:
	var root := Node3D.new()
	_put(root, "toy trap", func(b: Build) -> void:
		b.brick(Vector3.ZERO, 2, 2, YELLOW, 0.62, true, 0.17)
		for i in 4:
			b.drum(Vector3(0.085 * (1 if i & 1 else -1), 0.12, 0.085 * (1 if i & 2 else -1)), 0.05, 0.04, YELLOW, 8), Vector3.ZERO)
	_lit(root, "TeamLight", "toy trap light", func(b: Build) -> void:
		b.box(Vector3(0, 0.045, 0), Vector3(0.36, 0.03, 0.36), WHITE), _team_mat(team_col))
	_lit(root, "Eye", "toy trap eye", func(b: Build) -> void:
		b.drum(Vector3(0, 0.12, 0), 0.032, 0.06, WHITE, 8), DarkRelay.glow_mat(LAMP, 2.0))
	for k in 3:
		var a := TAU * k / 3.0
		_put(_pivot(root, "Claw%d" % k, Vector3(sin(a) * 0.2, 0.07, cos(a) * 0.2), a), "toy claw%d" % k, func(b: Build) -> void:
			b.box(Vector3(0, -0.07, 0.05), Vector3(0.09, 0.06, 0.12), [BLUE, ORANGE, WHITE][k]))
	_pivot(root, "Spool", Vector3(0, 0.085, 0))
	return root


## A panel of the Blast Wall: rows of bricks, each row clicking on in turn.
static func _wall_panel(team_col: Color) -> Node3D:
	var root := Node3D.new()
	var wide := TrussModel.PANEL
	_put(root, "toy sill", func(b: Build) -> void:
		b.box(Vector3.ZERO, Vector3(wide, 0.07, 0.46), GRAY))
	for k in 5:
		_put(root, "toy row%d" % k, func(b: Build) -> void:
			_row(b, wide, k), Vector3(0, 0.07 + 0.3 * k, 0))
	_lit(root, "TeamLight", "toy wall light", func(b: Build) -> void:
		b.box(Vector3(0, 0.05, 0), Vector3(wide, 0.07, 0.38), WHITE), _team_mat(team_col))
	var crown := _pivot(root, "Crown", Vector3(0, 1.57, 0))
	_put(crown, "toy crown", func(b: Build) -> void:
		_row(b, wide, 5)
		for i in 6:
			for z: float in [-0.08, 0.08]:
				b.drum(Vector3((i - 2.5) * wide / 6.0, 0.29, z), 0.055, 0.05, SET[(i / 2 + 1) % 4], 8))
	_lit(crown, "Edge", "toy wall edge", func(b: Build) -> void:
		b.box(Vector3(0, 0.02, 0), Vector3(wide, 0.05, 0.36), WHITE), DarkRelay.glow_mat(LAMP, 1.5))
	Snap.on(root, 0.3)
	return root


static func _row(b: Build, wide: float, k: int) -> void:
	# The bricks at the ends run on into the next panel, so they match.
	var cuts: Array = [[0.0, 0.5, 1.0], [0.0, 0.25, 0.75, 1.0]][k % 2]
	for i in cuts.size() - 1:
		var from: float = cuts[i] * wide + (0.006 if k % 2 == 0 or i > 0 else 0.0)
		var to: float = cuts[i + 1] * wide - (0.006 if k % 2 == 0 or i < 2 else 0.0)
		b.box(Vector3((from + to - wide) * 0.5, 0, 0), Vector3(to - from, 0.29, 0.3), SET[(i % 2 + k + (k >> 1)) % 4], 0.02)


## Rows of bricks that drop on one after the other as the thing first shows.
class Snap extends Node:
	var rows: Array[Node3D] = []
	var rest: Array[float] = []
	var secs := 0.4
	var t := 0.0

	static func on(model: Node3D, over: float) -> void:
		var s := Snap.new()
		s.name = "Snap"
		s.secs = over
		model.add_child(s)

	func _ready() -> void:
		for n in get_parent().get_children():
			if n is MeshInstance3D:
				rows.append(n)
				rest.append(n.position.y)
		if get_parent().get_node_or_null("Crown") == null or rows.size() < 3 or not Game.presentation:
			set_process(false)
			return
		_place()

	func _process(delta: float) -> void:
		if not (get_parent() as Node3D).is_visible_in_tree():
			return
		t += delta
		_place()
		if t >= secs:
			set_process(false)

	func _place() -> void:
		for i in rows.size():
			var k := clampf((t / secs * (rows.size() + 2.0) - i) / 2.0, 0.0, 1.0)
			rows[i].visible = k > 0.0
			rows[i].position.y = rest[i] + 0.55 * (1.0 - k) * (1.0 - k)


## The stud on the turret, blinking.
class Blink extends Node:
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var mat := (get_parent() as MeshInstance3D).material_override as StandardMaterial3D
		mat.emission_energy_multiplier = 3.2 if fposmod(_t, 0.9) < 0.22 else 0.7


# ----------------------------------------------------------------- effects

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	if rec.ground == "dug_in":
		# Dug In: a low wall of bricks clicks shut around him.
		for i in SET.size():
			RiseFx.up(root, _standing(SET[i]), SET[i].darkened(0.12), SET[i], _low_wall(i, 1.12 * sc, sc), 0.85, 0.12)
		return
	spill(root, 8, Vector3(0, 1.1, 0) * sc, {"out": 2.0, "up": 3.0, "size": 0.17, "life": 0.7})
	AbilityFx.flash(root, Vector3(0, 1.1, 0) * sc, LAMP, 1.0 * sc, 0.16)


## A brick with its foot on the deck, one unit wide.
static func _standing(c: Color) -> ArrayMesh:
	return _made("standing" + c.to_html(), func(b: Build) -> void:
		b.box(Vector3.ZERO, Vector3(1.0, 0.8, 0.5), c, 0.04)
		for x: float in [-0.25, 0.25]:
			b.drum(Vector3(x, 0.8, 0), 0.15, 0.14, c, 8, -1.0, 0.03))


static func _low_wall(i: int, r: float, sc: float) -> Array:
	var out := []
	for k in 3:
		for row in 2:
			var a := TAU * (k * 4 + i + 0.5 * row) / 12.0
			# Lower toward the camera, so it hides nothing of him.
			if row == 1 and cos(a) > 0.2:
				continue
			out.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.54, 0.34, 0.4) * sc), Vector3(sin(a) * r, 0.27 * sc * row, cos(a) * r)), 0.02 * (k * 4 + i) + 0.16 * row])
	return out


## Bricks hop from his hand to the spot one after the other, instead of an arc.
func _jump(root: Node3D, a: Vector3, b: Vector3) -> void:
	for i in SET.size():
		var h := Hop.new()
		h.mesh = loose_brick(SET[i])
		h.material_override = plastic(false)
		h.from = a
		h.to = b
		h.wait = 0.04 * i
		h.turn = i
		root.add_child(h)


class Hop extends MeshInstance3D:
	const SECS := 0.26
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var wait := 0.0
	var turn := 0
	var _t := 0.0

	func _ready() -> void:
		visible = false
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func _process(delta: float) -> void:
		_t += delta
		var k := (_t - wait) / SECS
		visible = k > 0.0 and k < 1.0
		if k >= 1.0:
			queue_free()
			return
		k = maxf(k, 0.0)
		position = from.lerp(to, k) + Vector3(0, 4.0 * k * (1.0 - k) * 1.1, 0)
		basis = Basis.from_euler(Vector3(k * 5.0, turn * 1.3 + k * 4.0, 0)) * Basis.from_scale(Vector3.ONE * 0.26)


## The building page of the booklet: white dashes where it goes, and loose
## bricks hopping about while it clicks together.
func _welding(root: Node3D, r: float, secs: float) -> void:
	var was := SkinKit.painting
	SkinKit.painting = null
	for k in 3:
		spill(root, 4, Vector3(0, 0.15, 0), {"out": 0.7, "up": 3.0, "ring": r, "size": 0.18, "life": 0.6, "delay": secs * k / 3.0})
	SkinKit.painting = was


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	super(ev, u, root, rec)
	SkinKit.painting = null
	if rec.ground != "keystone":
		return
	var from: Vector3 = root.global_position
	var spot := from + Vector3(float(ev.get("px", from.x)) - from.x, 0, float(ev.get("pz", from.z)) - from.z).limit_length(float(ev.get("rng", 8.0)))
	if not Game.viewer_sees_landing(u.team, spot):
		return
	var wait := maxf(float(ev.get("dl", 1.0)), 0.3)
	var pile := AbilityFx.spawn_root(spot, wait + 0.1)
	if pile != null:
		# The tower comes down in big pieces, the last one as it lands.
		for i in 4:
			var d := Fall.new()
			d.mesh = _section(i)
			d.material_override = plastic()
			d.rest = 0.1 + 0.54 * i
			d.lands = wait * (0.4 + 0.2 * i)
			pile.add_child(d)


static func _section(i: int) -> ArrayMesh:
	return _made("toy section%d" % i, func(b: Build) -> void:
		_courses(b, 0.0, 2, 0.9, i)
		for s in 4:
			b.drum(Vector3(0.3 * (1 if s & 1 else -1), 0.52, 0.3 * (1 if s & 2 else -1)), 0.09, 0.08, SET[(i + s) % 4], 8))


class Fall extends MeshInstance3D:
	const SECS := 0.34
	var rest := 0.0
	var lands := 0.5
	var _t := 0.0

	func _ready() -> void:
		visible = false

	func _process(delta: float) -> void:
		_t += delta
		var k := clampf((_t - lands + SECS) / SECS, 0.0, 1.0)
		visible = k > 0.0
		position.y = rest + 9.0 * (1.0 - k * k)
		if k >= 1.0:
			# It squashes a little as it clicks on.
			var after := clampf((_t - lands) / 0.12, 0.0, 1.0)
			scale.y = 1.0 - 0.16 * sin(after * PI)


func dress(thing, root: Node3D, rec: Dictionary) -> bool:
	if rec.ground != "blast_wall" or thing.get("a") == null:
		return false
	SkinKit.painting = null
	var wait: float = 0.0 if thing._up else maxf(thing.delay, 0.0)
	var at := AbilityFx.spawn_root(Vector3((thing.a.x + thing.b.x) * 0.5, 0, (thing.a.z + thing.b.z) * 0.5), 1.4 + wait)
	if at == null or not Game.viewer_sees_landing(thing.team, at.global_position):
		return false
	var long: float = Game.flat_dist(thing.a, thing.b)
	var line: Vector3 = (thing.b - thing.a).normalized()
	for i in 5:
		spill(at, 5, line * long * (i - 2) * 0.22 + Vector3(0, 0.3, 0), {"out": 2.4, "up": 3.6, "size": 0.2, "delay": wait + 0.05 * i})
	PuffFx.burst(at, Color("6E6A62"), Color("E4DDCF"), range(10).map(func(i: int) -> Array:
		var s := 1.0 if i % 2 == 0 else -1.0
		return [line * long * ((i + 0.5) / 10.0 - 0.5) + Vector3(0, 0.15, 0), line.cross(Vector3.UP) * s * 2.0 + Vector3(0, 0.4, 0), 0.7, wait]), 0.6, 0.3)
	return false


func shock(root: Node3D, r: float, cue: String) -> bool:
	SkinKit.painting = null
	var rings := []
	for i in 2:
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.12 + 0.35 * i, 0)), 0.05 * i, 0.3])
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(LAMP), rings, 0.36, {"swell": Vector2(0.15, 1.0), "taper": 0.0})
	match cue:
		"truss_mine_blast":
			AbilityFx.flash(root, Vector3(0, 0.5, 0), WHITE, r * 1.1, 0.16)
			spill(root, 26, Vector3(0, 0.25, 0), {"out": r * 2.1, "up": 5.4, "size": 0.27})
			PuffFx.burst(root, Color("6E6A62"), Color("F0E9DA"), PuffFx.ring(10, r * 0.4, 1.0, 2.8, 0.8), 0.7, 0.3)
		"truss_keystone_land":
			# The bucket is poured out: bricks everywhere.
			AbilityFx.flash(root, Vector3(0, 0.6, 0), WHITE, r * 1.2, 0.18)
			spill(root, 34, Vector3(0, 0.3, 0), {"out": r * 2.0, "up": 5.2, "size": 0.32, "ring": 0.5, "life": 1.15})
			spill(root, 18, Vector3(0, 2.4, 0), {"out": r * 1.2, "up": 2.4, "size": 0.24, "ring": 0.5, "life": 1.1})
			PuffFx.burst(root, Color("6E6A62"), Color("F0E9DA"), PuffFx.ring(14, r * 0.5, 1.3, 3.6, 0.7), 0.85, 0.35)
		_:
			spill(root, 14, Vector3(0, 0.8, 0), {"out": r * 1.7, "up": 3.4, "size": 0.2})
			AbilityFx.flash(root, Vector3(0, 0.9, 0), LAMP, r * 0.8, 0.16)
	return true


## An Arc Turret's shot is a brick with light behind it.
func rivet(packet: Node3D) -> void:
	SkinKit.painting = null
	var spin := AbilityFx.Spin.new()
	spin.axis = Vector3(1, 0.4, 0).normalized()
	spin.rate = 16.0
	packet.add_child(spin)
	var mi := MeshInstance3D.new()
	mi.mesh = loose_brick(YELLOW)
	mi.material_override = plastic(false)
	mi.scale = Vector3.ONE * 0.4
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spin.add_child(mi)
	SkinKit.painting = SkinKit.of("truss_toy_blocks")


func stuck(root: Node3D, way: Vector3) -> void:
	var was := SkinKit.painting
	SkinKit.painting = null
	spill(root, 6, Vector3.ZERO, {"out": 2.4, "up": 2.6, "size": 0.15, "life": 0.55, "aim": -way})
	SkinKit.painting = was


func hit(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	StrandFx.up(root, StrandFx.hoop(), StrandFx.tint(LAMP), [[Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis.from_scale(Vector3.ONE * 0.85 * sc)), 0.0, 0.18]], 0.28, {"swell": Vector2(0.2, 1.0), "taper": 0.0})
	spill(root, 8, Vector3.ZERO, {"out": 2.6, "up": 2.8, "size": 0.17, "life": 0.65})
