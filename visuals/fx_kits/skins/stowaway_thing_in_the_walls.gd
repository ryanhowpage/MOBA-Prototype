extends "res://visuals/fx_kits/stowaway.gd"
## Thing In The Walls: crayon scribbles, slamming doors and one long hand.
## Every width, range and time is Stowaway's own, and nothing here may tell an
## enemy which minion she hides in.

const Midnight := preload("res://visuals/fx_kits/skins/midnight.gd")
## Crayons: halo, body and heart. No red or green: those are the teams.
const PURPLE := ["4A2C96", "9C7BFF", "EFE6FF"]
const ORANGE := ["A8640E", "FFB03A", "FFF0CC"]
const BLUE := ["1E5C96", "62B8F4", "E6F6FF"]
const CRAYONS := [PURPLE, ORANGE, BLUE]
const GLOOM := [Color("120C26"), Color("5E4C94")]
const SMILE := ["8A6A20", "FFE9A8", "FFFFFF"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/stowaway_thing_in_the_walls.gdshader")


static func _form(rec: Dictionary) -> int:
	return rec.get("skin_form", 1)


## Paper scraps and crayon ends where the planks were.
func _planks(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.5, _way := Vector3.ZERO) -> void:
	for c in 3:
		Midnight.throw(root, _crayon(c), maxi(count / 3, 1), at, out * (0.8 + 0.2 * c), up, size * 0.75, 0.95)


static func _crayon(c: int) -> ArrayMesh:
	return PropFx.made("wall_crayon_%d" % c, func(st: SurfaceTool) -> void:
		var wax := PropFx.paint(CRAYONS[c][1], 0.25)
		var wrap_ := PropFx.paint(CRAYONS[c][0], 0.05)
		PropFx.lathe(st, [[0.0, -0.4, wax], [0.09, -0.4, wax], [0.09, -0.28, wrap_], [0.095, 0.2, wax], [0.09, 0.28, wax], [0.03, 0.46, wax], [0.0, 0.47, wax]], 8))


func _tarp(root: Node3D, count: int, r: float, size: float, out: float, life := 0.85, up := 0.7) -> void:
	PuffFx.burst(root, GLOOM[0], GLOOM[1], PuffFx.ring(count, r, size, out, up), life, 0.45)


## `count` angry scribbles in the air, each in the next crayon.
func _scribbles(root: Node3D, at: Vector3, size: float, count: int, life := 0.5, delay := 0.0, spread := 0.5) -> void:
	for i in count:
		var turn := Basis(Vector3.BACK, 0.7 + 1.9 * i)
		var off := Vector3(cos(2.1 * i), sin(2.1 * i), 0.1 * i) * size * spread * minf(i, 1)
		var curly := i % 3 == 2
		Midnight.crayon(root, "curl" if curly else "zigzag", Midnight.curl() if curly else Midnight.scribble(), Transform3D(Midnight.UP * turn * Basis.from_scale(Vector3.ONE * size), at + off), CRAYONS[i % 3], 0.13 * size, life, delay + 0.05 * i)


## Claw marks in crayon, where her knives cut.
func _cuts(root: Node3D, at: Vector3, size: float, count: int, life := 0.4, turn := 0.0, delay := 0.0) -> void:
	super(root, at, size, count, life, turn, delay)
	_scribbles(root, at, size * 0.85, count, life + 0.12, delay)


func _slats(root: Node3D, r: float, tall: float, life: float) -> void:
	_doors(root, 4, r * 1.05, tall * 1.1, life)


## Doors in a ring that look outward. The near ones stay low.
func _doors(root: Node3D, count: int, r: float, tall: float, life: float) -> void:
	var spots := []
	for i in count:
		var a := TAU * (i + 0.5) / count
		var way := Vector3(sin(a), 0, cos(a))
		spots.append([way * r, a, tall * (1.0 - 0.45 * maxf(way.z, 0.0))])
	Midnight.doors(root, spots, life)


## The hand reaches from `from` along `way`, `far` meters, grabs and pulls back.
func _reach(root: Node3D, from: Vector3, way: Vector3, far: float, life: float) -> void:
	var aim := RiftFx.turned(way.normalized())
	PropFx.play(root, Midnight.hand(), 1, life, far + from.length() + 1.0, func(_i: int, t: float) -> Transform3D:
		var k := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(life * 0.55, life, t))
		return Transform3D(aim * Basis.from_scale(Vector3(1.3, far * maxf(k, 0.01), 1.3)), from) if k > 0.01 else PropFx.GONE, {"glow": 1.4})


## Her smile, all by itself.
func _grin(root: Node3D, at: Vector3, size: float, life: float, delay := 0.0) -> void:
	var teeth := []
	for i in 13:
		var x := (i - 6) / 12.0
		teeth.append(Vector2(x, 1.1 * x * x + (0.09 if i % 2 == 0 else -0.09)))
	Midnight.crayon(root, "grin", teeth, Transform3D(Midnight.UP * Basis.from_scale(Vector3.ONE * size), at), SMILE, 0.11 * size, life, delay)
	for s: float in [-1.0, 1.0]:
		PropFx.play(root, eye_dot(), 1, life + delay, at.length() + size, func(_i: int, t: float) -> Transform3D:
			var k := PropFx.pop(t - delay, life)
			return Transform3D(Midnight.UP * Basis.from_scale(Vector3.ONE * size * 0.1 * k), at + Vector3(0.24 * s, 0.42, -0.2) * size) if k > 0.0 else PropFx.GONE, {"glow": 2.0})


static func eye_dot() -> ArrayMesh:
	return PropFx.made("wall_eye", func(st: SurfaceTool) -> void: PropFx.sheet(st, PropFx.round_(1.0, 14), 0.2, PropFx.paint("FFFBEC", 1.4)))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _form(rec)
	match rec.ground:
		"gut_hook":
			_tarp(root, 6, 0.4 * sc, 0.55 * sc, 2.2, 0.6, 0.4)
			_scribbles(root, Vector3(0, 1.1, 0.3) * sc, 0.6 * sc, f, 0.45)
		"stow":
			# A door shuts behind her. There is nothing behind the door.
			_tarp(root, 12, 0.5 * sc, 0.9 * sc, 1.6, 0.9, 1.2)
			Midnight.doors(root, [[Vector3(0, 0, -0.1) * sc, 0.2, 1.75 * sc]], 0.75)
		"jump_ship":
			_tarp(root, 9, 0.4 * sc, 0.8 * sc, 3.0)
			_planks(root, 9, Vector3(0, 0.4, 0), 2.8, 4.4, 0.45)
			_scribbles(root, Vector3(0, 1.0, 0) * sc, 0.9 * sc, 1 + f, 0.5)
		"breakout":
			_tarp(root, 10, 0.6 * sc, 0.9 * sc, 2.8)
			_doors(root, 3 + 2 * f, 1.25 * sc, 1.35 * sc, 0.95)
			if f >= 3:
				_grin(root, Vector3(0, 2.6, -0.3) * sc, 1.1 * sc, 0.9, 0.15)
		"exit":
			_planks(root, 12, Vector3(0, 0.5, 0), 3.0, 4.8, 0.5)
			_tarp(root, 10, 0.5 * sc, 0.95 * sc, 3.4, 0.9)
			_doors(root, 2 + f, 1.0 * sc, 1.2 * sc, 0.6)
		"first_cut":
			_cuts(root, Vector3(0, 1.1, 0.9) * sc, 0.8 * sc, 3, 0.45)
		_:
			_planks(root, 6, Vector3(0, 0.5, 0), 2.0, 3.4, 0.36)
			_scribbles(root, Vector3(0, 1.2, 0) * sc, 0.6 * sc, f, 0.5)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	super(ev, u, root, rec)
	if rec.ground == "gut_hook":
		# The long hand goes first.
		var f := PilotFx.aimed(root, AbilityFx.aim_dir(ev, u))
		_reach(f, Vector3(0.15, 1.05, 0.2), Vector3(-0.05, -0.05, 1), 1.75, 0.42)


## She leaps, and scribbles over the floor behind her.
func dash(u, rec: Dictionary) -> bool:
	if not rec.ground in ["jump_ship", "breakout"]:
		return false
	var f := PilotFx.dash(u, 0.9)
	if f == null:
		return true
	RayFx.light(f, PURPLE, [[Vector3(0.36, 0.1, 0.5), Vector3(0.2, 0.15, -2.3), 0.26, 0.0], [Vector3(-0.36, 0.1, 0.5), Vector3(-0.2, 0.15, -2.3), 0.26, 0.0]], 60.0, {"flow": 15.0, "foot": 0.03, "tip": 0.7, "taper": 0.7})
	PilotFx.path(f, 0.75, func(root: Node3D, _way: Vector3, n: int) -> void:
		PuffFx.burst(root, GLOOM[0], GLOOM[1], [[Vector3(0, 0.45, 0), Vector3(0.3 if n % 2 == 0 else -0.3, 0.5, 0), 0.8, 0.0]], 0.7, 0.42)
		Midnight.crayon(root, "zigzag", Midnight.scribble(), Transform3D(Basis(Vector3.UP, 0.4 * n) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * 0.75), Vector3(0, 0.08, 0)), CRAYONS[n % 3], 0.1, 0.75), 1.1)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var form := _form(rec)
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	var f := PilotFx.aimed(root, way)
	PilotFx.sparks(f, Color(ORANGE[1]), Vector3.ZERO, Vector3(0, 0.3, 1), 10, 5.0)
	if rec.ground == "gut_hook":
		_scribbles(root, Vector3(0, 0, 0.25), 0.75 * sc, form, 0.45)
		return
	_cuts(f, Vector3(0, 0.1, 0), 1.1 * sc, 2, 0.45)
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	_planks(feet, 9, Vector3(0, 0.6, 0), 2.8, 4.2, 0.4)
	_tarp(feet, 8, 0.4 * sc, 0.7 * sc, 2.6, 0.8)
	if rec.ground == "jump_ship":
		# Silenced: a crayon mouth with a cross over it.
		var over := Node3D.new()
		root.add_child(over)
		for s: float in [1.0, -1.0]:
			Midnight.crayon(over, "cross", [Vector2(-0.5, 0.42), Vector2(-0.1, 0.12), Vector2(0.12, -0.14), Vector2(0.5, -0.44)], Transform3D(Midnight.UP * Basis.from_scale(Vector3(s, 1, 1) * 1.05 * sc), Vector3(0, 0.35, 0.35) * sc), ORANGE, 0.2 * sc, 0.55, 0.06)
		if form >= 2:
			_doors(feet, 2 + form, 1.0 * sc, 1.1 * sc, 0.6)
	else:
		_doors(feet, 3 + form, 1.15 * sc, 1.3 * sc, 0.7)


func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	var pe: String = ev.get("pe", "")
	match pe:
		"stow", "hop":
			# Only her own side sees the door close over the minion.
			var viewer := Game.viewer_team()
			if viewer < 0 or viewer == u.team:
				Midnight.doors(root, [[Vector3(0, 0, 0.35), 0.0, 1.3]], 0.6)
				_tarp(root, 6, 0.3, 0.6, 1.2, 0.7)
			return true
		"burst":
			_planks(root, 15, Vector3(0, 0.6, 0), 3.6, 5.6, 0.55)
			_tarp(root, 12, 0.5, 1.0, 3.8, 1.0)
			_doors(root, 3 + _form(rec), 1.1, 1.4, 0.7)
			var own := rec.duplicate()
			own.ground = "breakout"
			dash(u, own)
			return true
		"mark":
			_slats(root, 0.95, 1.2, 0.95)
			_scribbles(root, Vector3(0, 1.2, 0), 1.0, 2, 0.7, 0.1)
			if _form(rec) >= 2:
				_grin(root, Vector3(0, 2.5, 0), 0.9, 0.75, 0.2)
			return true
	return super(ev, u, target, root, rec)


## The door has shut and gone. A crayon drawing of it stays on the air for a
## moment.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	# What is left of the door that carried her up: its outline in crayon.
	var box := [Vector2(-0.28, -0.5), Vector2(-0.27, 0.48), Vector2(0.28, 0.5), Vector2(0.27, -0.49), Vector2(-0.3, -0.48)]
	for i in 1 + mini(_form(rec), 2):
		Midnight.crayon(root, "door", box, Transform3D(Midnight.UP * Basis(Vector3.BACK, 0.05 * i) * Basis.from_scale(Vector3.ONE * (1.7 + 0.08 * i) * sc), Vector3(0, 1.7, -0.54) * sc), CRAYONS[i], 0.09 * sc, 0.9, 0.05 * i)
	if _form(rec) >= 3:
		_grin(root, Vector3(0, 1.9, -0.45) * sc, 0.6 * sc, 0.9, 0.1)
	return true


## She has folded up. Scribbles run round the paper, and somewhere a door
## clicks shut.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _form(rec)
	_tarp(root, 7, 0.4 * sc, 0.6 * sc, 0.9, 1.0, 0.3)
	MomentKit.later(root, 1.57, func() -> void:
		for i in f:
			Midnight.crayon(root, "curl", Midnight.curl(), Transform3D(Basis(Vector3.UP, 1.9 * i) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * (0.9 + 0.35 * i) * sc), Vector3(0, 0.08 + 0.01 * i, 0)), CRAYONS[i], 0.09 * sc, 1.0, 0.1 * i)
		Midnight.doors(root, [[Vector3(0, 0, -0.65) * sc, 0.0, 1.1 * sc]], 0.9)
		_planks(root, 3 + 3 * f, Vector3(0, 0.2, 0), 1.4, 2.6, 0.3))
	return true
