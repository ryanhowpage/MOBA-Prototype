extends "res://visuals/fx_kits/stowaway.gd"
## Chimney Ghost: Stowaway's abilities by way of the flue. Bricks where she had
## crates, soot where she had tarp, and knives that leave an ember behind.
## As with her own kit, nothing here tells an enemy which minion she hides in.

const LAVA := FireRock.LAVA
const BRICKS := ["8A5A3C", "A87250", "6A4430"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/stowaway_chimney_ghost.gdshader")
	motes = false


static func _brick(kind := 0) -> ArrayMesh:
	return PropFx.made("fr_brick%d" % kind, func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3.ZERO, Vector3(1.0, 0.46, 0.5), PropFx.paint(BRICKS[kind])))


## A square chimney one unit tall and 0.62 wide, standing on the deck, lit
## inside, with a cap round its mouth.
static func _chimney() -> ArrayMesh:
	return PropFx.made("fr_chimney", func(st: SurfaceTool) -> void:
		for j in 7:
			for side in 4:
				var a := PI / 2.0 * side
				var way := Vector3(sin(a), 0, cos(a))
				var along := way.cross(Vector3.UP)
				for i in 2:
					var at := way * 0.25 + along * (0.14 * (i * 2 - 1) + (0.05 if j % 2 == 0 else -0.05)) + Vector3(0, 0.065 + 0.125 * j, 0)
					var size := Vector3(0.265, 0.11, 0.12) if side % 2 == 0 else Vector3(0.12, 0.11, 0.265)
					PropFx.box(st, at, size, PropFx.paint(BRICKS[(j * 5 + side * 3 + i) % 3]))
		for side in 4:
			var a := PI / 2.0 * side
			var way := Vector3(sin(a), 0, cos(a))
			PropFx.box(st, way * 0.28 + Vector3(0, 0.92, 0), Vector3(0.7, 0.09, 0.15) if side % 2 == 0 else Vector3(0.15, 0.09, 0.7), PropFx.paint("9A929E"))
		PropFx.box(st, Vector3(0, 0.84, 0), Vector3(0.42, 0.02, 0.42), PropFx.paint("FFA436", 1.0)))


## A sweep's brush seen head on: a hub and flat wires, one unit across.
static func _brush() -> ArrayMesh:
	return PropFx.made("fr_brush", func(st: SurfaceTool) -> void:
		for i in 22:
			var a := TAU * i / 22.0
			var way := Vector3(sin(a), cos(a), 0.12 * (i % 3 - 1))
			var side := Vector3(cos(a), -sin(a), 0) * 0.018
			var tip := way * (0.5 if i % 2 == 0 else 0.42)
			for s: float in [1.0, -1.0]:
				PropFx.face(st, [way * 0.05 - side * s, tip, way * 0.05 + side * s], PropFx.paint("8C8698" if i % 2 == 0 else "5A5466"))
		PropFx.box(st, Vector3.ZERO, Vector3(0.12, 0.12, 0.2), PropFx.paint("D89A4A", 0.2))
		PropFx.box(st, Vector3(0, 0, -0.7), Vector3(0.05, 0.05, 1.3), PropFx.paint("6A4426")))


# ------------------------------------------------ her kit's own pieces, redrawn

## Bricks, and a few embers that were behind them.
func _planks(root: Node3D, count: int, at: Vector3, out: float, up: float, size := 0.5, way := Vector3.ZERO) -> void:
	for k in 3:
		var n := ceili(count / 3.0)
		PropFx.play(root, _brick(k), n, 1.0, out + 1.5, func(i: int, t: float) -> Transform3D:
			var p := PropFx.thrown(i * 3 + k, n * 3, t, at, out, up, size * 0.72, 1.0)
			p.origin += way * out * 0.7 * t
			return p, {"rough": 0.95})
	FireRock.embers(root, count, 0.4, at)


## Soot, with a little fire still in it.
func _tarp(root: Node3D, count: int, r: float, size: float, out: float, life := 0.85, up := 0.7) -> void:
	FireRock.soot(root, PuffFx.ring(count, r, size, out, up), life, 0.6)
	FireRock.embers(root, count / 2 + 2, r, Vector3(0, 0.3, 0), {"speed": out, "spread": 70.0, "life": life})


func _cuts(root: Node3D, at: Vector3, size: float, count: int, life := 0.4, turn := 0.0, delay := 0.0) -> void:
	var parts := []
	var smudge := []
	for i in count:
		var s := 1.0 if i % 2 == 0 else -1.0
		var tilt := Basis(Vector3.BACK, s * (0.75 - 0.25 * i) + turn)
		var on := Transform3D(tilt * Basis.from_scale(Vector3(s, 1, 1) * size), at - Vector3(0, 0, size * 0.55))
		parts.append([on, delay + 0.05 * i, 0.34 * size])
		# The soot the blade was wiped on hangs where it went.
		for k in 4:
			var a := lerpf(-0.9, 0.9, k / 3.0)
			smudge.append([on * Vector3(sin(a), 0, cos(a)), Vector3(0, 0.35, 0.3), 0.42 * size, delay + 0.05 * i + 0.03 * k])
	StrandFx.up(root, StrandFx.arc(2.3), LAVA, parts, life, {"draw_time": 0.12 + delay, "swell": Vector2(0.9, 1.12)})
	FireRock.soot(root, smudge, life + 0.3, 0.45)


## The sides of a chimney shutting round someone, course by course.
func _slats(root: Node3D, r: float, tall: float, life: float) -> void:
	for k in 3:
		PropFx.play(root, _brick(k), 11, life, 4.0, func(i: int, t: float) -> Transform3D:
			var n := i * 3 + k
			var course := n / 9
			var a := TAU * (n % 9 + 0.5 * (course % 2)) / 9.0
			var way := Vector3(sin(a), 0, cos(a))
			if way.z > 0.3 and course > 0:
				return PropFx.GONE
			var at := t - 0.05 * course - 0.01 * (n % 9)
			var far := r * (1.0 + maxf(0.16 - at, 0.0) * 5.0)
			return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.56, 0.52, 0.4) * PropFx.pop(at, life - 0.2)), way * far + Vector3(0, tall * 0.25 * (course + 0.5), 0)), {"rough": 0.95})


## A chimney drawn in embers: tall and narrow, with a cap.
func _frame(root: Node3D, at: Vector3, size: float, life: float, swell: Vector2, turn := 0.35) -> void:
	var spin := Basis(Vector3.UP, turn)
	var c := [Vector3(-0.42, 0, -0.42), Vector3(0.42, 0, -0.42), Vector3(0.42, 0, 0.42), Vector3(-0.42, 0, 0.42)]
	var spans := []
	var up := Vector3(0, size * 1.15, 0)
	for i in 4:
		var a: Vector3 = spin * c[i] * size
		var b: Vector3 = spin * c[(i + 1) % 4] * size
		spans.append(PilotFx.span(at + a, at + b, 0.0, 0.16))
		spans.append(PilotFx.span(at + a, at + a + up, 0.02, 0.14))
		spans.append(PilotFx.span(at + a * 1.25 + up, at + b * 1.25 + up, 0.05, 0.2))
	var box := Node3D.new()
	root.add_child(box)
	StrandFx.up(box, StrandFx.line(), LAVA, spans, life, {"taper": 0.0})
	box.scale = Vector3(swell.x, 1, swell.x)
	box.create_tween().tween_property(box, "scale", Vector3(swell.y, 1, swell.y), life * 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Smoke going straight up out of a flue at `at`.
func _flue(root: Node3D, at: Vector3, size: float, life := 1.0, count := 7) -> void:
	var puffs := []
	for i in count:
		puffs.append([at, Vector3(0.25 * (RiseFx.odd(i * 3) - 0.5), 2.0 + 0.8 * RiseFx.odd(i), 0), size * (0.7 + 0.5 * RiseFx.odd(i * 5)), life * 0.5 * i / count])
	FireRock.soot(root, puffs, life, 0.6)
	FireRock.embers(root, 10, size * 0.4, at, {"speed": 3.4, "spread": 14.0, "gravity": Vector3(0, -0.6, 0)})


## `spots` are [position, height, delay].
func _chimneys(root: Node3D, spots: Array, life: float) -> void:
	PropFx.play(root, _chimney(), spots.size(), life, 5.0, func(i: int, t: float) -> Transform3D:
		var big := PropFx.pop(t - spots[i][2], life - spots[i][2], 0.13, 0.12)
		var tall: float = spots[i][1]
		return Transform3D(Basis(Vector3.UP, 0.5 + i) * Basis(Vector3.BACK, 0.07 * (1.0 if i % 2 == 0 else -1.0)) * Basis.from_scale(Vector3(tall, tall * maxf(big, 0.001), tall)), spots[i][0]) if big > 0.0 else PropFx.GONE, {"rough": 0.95})


# ------------------------------------------------ her abilities

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"gut_hook":
			_tarp(root, 7, 0.4 * sc, 0.6 * sc, 2.4, 0.65, 0.4)
		"stow":
			# Up the flue. Only the chimney is left standing, and then not that.
			_tarp(root, 13, 0.5 * sc, 1.0 * sc, 1.6, 0.95, 0.9)
			_chimneys(root, [[Vector3.ZERO, 1.35 * sc, 0.02]], 0.65)
			_flue(root, Vector3(0, 1.3 * sc, 0), 0.55 * sc, 0.8)
		"jump_ship":
			_tarp(root, 10, 0.4 * sc, 0.85 * sc, 3.0)
			_planks(root, 8, Vector3(0, 0.4, 0), 2.8, 4.6, 0.45)
		"breakout":
			_chimneys(root, [[Vector3(-0.85, 0, -0.35) * sc, 1.15 * sc, 0.0], [Vector3(0.85, 0, -0.3) * sc, 0.85 * sc, 0.06]], 0.9)
			_flue(root, Vector3(-0.85 * sc, 1.1 * sc, -0.35 * sc), 0.45 * sc, 0.8, 5)
			_tarp(root, 9, 0.6 * sc, 0.9 * sc, 2.8)
		"exit":
			_planks(root, 13, Vector3(0, 0.5, 0), 3.2, 5.0, 0.5)
			_tarp(root, 12, 0.5 * sc, 1.0 * sc, 3.6, 0.95)
			_flue(root, Vector3(0, 0.6 * sc, 0), 0.7 * sc, 0.9)
			_frame(root, Vector3(0, 0.05, 0), 1.2 * sc, 0.45, Vector2(0.6, 1.5))
		"first_cut":
			_cuts(root, Vector3(0, 1.1, 0.9) * sc, 0.8 * sc, 3, 0.45)
			PilotFx.sparks(root, Color(LAVA[1]), Vector3(0, 1.1, 0.8) * sc, Vector3(0, 0.4, 1), 12, 6.0)
		_:
			_planks(root, 5, Vector3(0, 0.5, 0), 2.2, 3.6, 0.36)
			_tarp(root, 7, 0.4 * sc, 0.65 * sc, 2.2, 0.7)


## Out she comes brush first, two embers for eyes and a rope of soot behind.
func dash(u, rec: Dictionary) -> bool:
	if not rec.ground in ["jump_ship", "breakout"]:
		return false
	var f := PilotFx.dash(u, 0.9)
	if f == null:
		return true
	PropFx.play(f, _brush(), 1, 60.0, 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.BACK, t * 9.0) * Basis.from_scale(Vector3.ONE * 1.15 * minf(t / 0.06 + 0.2, 1.0)), Vector3(0, 0.15, 1.15)), {"rough": 0.5, "metal": 0.3})
	var trails := []
	for s: float in [-1.0, 1.0]:
		trails.append([Vector3(s * 0.42, 0.1, 0.55), Vector3(s * 0.22, 0.15, -2.2), 0.26, 0.0])
		trails.append([Vector3(s * 0.1, 0.62, 0.35), Vector3(s * 0.08, 0.6, -1.3), 0.13, 0.0])
	RayFx.light(f, LAVA, trails, 60.0, {"flow": 15.0, "foot": 0.03, "tip": 0.7, "taper": 0.7})
	PilotFx.path(f, 0.6, func(root: Node3D, _way: Vector3, n: int) -> void:
		FireRock.soot(root, [[Vector3(0.15, 0.6, 0), Vector3(0.5, 0.7, 0), 0.9, 0.0], [Vector3(-0.15, 0.35, 0), Vector3(-0.5, 0.4, 0), 0.8, 0.03]], 0.85, 0.55)
		FireRock.embers(root, 4, 0.25, Vector3(0, 0.7, 0), {"speed": 1.6})
		if n % 3 == 0:
			_planks(root, 2, Vector3(0, 0.7, 0), 1.6, 2.6, 0.32), 1.1)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	var way := Vector3(0, 0, 1)
	if AbilityFx._ok(src) and AbilityFx._ok(u):
		way = u.global_position - src.global_position
		way.y = 0.0
	var f := PilotFx.aimed(root, way)
	PilotFx.sparks(f, Color(LAVA[1]), Vector3.ZERO, Vector3(0, 0.3, 1), 12, 6.0)
	if rec.ground == "gut_hook":
		FireRock.soot(f, [[Vector3.ZERO, Vector3(0.4, 0.6, 1.2), 0.6 * sc, 0.0], [Vector3.ZERO, Vector3(-0.5, 0.3, 0.9), 0.5 * sc, 0.03]], 0.6, 0.55)
		return
	_cuts(f, Vector3(0, 0.1, 0), 1.15 * sc, 2, 0.45)
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	_planks(feet, 8, Vector3(0, 0.6, 0), 3.0, 4.4, 0.42)
	_tarp(feet, 8, 0.4 * sc, 0.75 * sc, 2.8, 0.8)
	if rec.ground == "jump_ship":
		# A brush full of soot in the face: not a word out of them.
		var over := Node3D.new()
		root.add_child(over)
		over.global_basis = Basis(Vector3.RIGHT, -0.75)
		PropFx.play(over, _brush(), 1, 0.5, 3.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.BACK, 1.6 * sin(t * 24.0)) * Basis.from_scale(Vector3(1, 1, 0.01) * 1.25 * sc * PropFx.pop(t, 0.5, 0.06)), Vector3(0, 0.4, 0.45) * sc), {"rough": 0.5, "metal": 0.3})
		FireRock.soot(over, [[Vector3(0.2, 0.35, 0.4) * sc, Vector3(0.6, 0.2, 0), 0.7 * sc, 0.1], [Vector3(-0.2, 0.35, 0.4) * sc, Vector3(-0.6, 0.2, 0), 0.7 * sc, 0.14]], 0.8, 0.7)
	else:
		_frame(feet, Vector3(0, 0.05, 0), 1.4 * sc, 0.5, Vector2(0.6, 1.5))


func struck(ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> bool:
	match ev.get("pe", ""):
		"second_stab":
			var f := PilotFx.aimed(root, target.global_position - u.global_position)
			var deep: bool = target.has_method("is_slowed") and target.is_slowed()
			_cuts(f, Vector3(0, 1.0, 0.15), 1.25 if deep else 1.05, 2, 0.45, PI)
			PilotFx.sparks(f, Color(LAVA[1]), Vector3(0, 1.0, 0), Vector3(0, 0.5, 1), 18 if deep else 11, 6.5)
		"stow", "hop":
			# Only her own side sees the flue close over the minion.
			var viewer := Game.viewer_team()
			if viewer < 0 or viewer == u.team:
				_frame(root, Vector3(0, 0.05, 0), 1.2, 0.6, Vector2(1.7, 1.0))
				_tarp(root, 7, 0.3, 0.6, 1.2, 0.7)
		"burst":
			_planks(root, 16, Vector3(0, 0.6, 0), 3.8, 6.0, 0.55)
			_tarp(root, 13, 0.5, 1.1, 4.0, 1.0)
			_flue(root, Vector3(0, 0.6, 0), 0.8, 0.9)
			_frame(root, Vector3(0, 0.05, 0), 1.3, 0.45, Vector2(0.7, 1.9))
			dash(u, FxCatalog.recipe("stowaway:R", "", u))
		"mark":
			_slats(root, 0.85, 1.15, 0.9)
			_frame(root, Vector3(0, 0.05, 0), 1.6, 0.6, Vector2(1.7, 1.0))
			_flue(root, Vector3(0, 1.4, 0), 0.6, 0.9)
			PilotFx.sparks(root, Color(LAVA[1]), Vector3(0, 1.0, 0), Vector3.ZERO, 12, 4.5)
	return true


## She has gone up a chimney that is not there any more (the model's own
## recall): a last puff, a few bricks, and one ember that takes its time.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	_flue(root, Vector3(0, 1.3 * sc, 0), 0.8 * sc, 1.3, 9)
	_planks(root, 6, Vector3(0, 0.7 * sc, 0), 1.2, 1.4, 0.34 * sc)
	FireRock.soot(root, PuffFx.ring(8, 0.4 * sc, 0.7 * sc, 0.9, 0.3), 0.9, 0.5)
	AbilityFx.particles(root, {"tex": "dot", "col": Color(1.9, 1.15, 0.4), "size": 0.16, "amount": 1, "life": 1.6, "dir": Vector3.UP, "spread": 6.0, "speed": 1.4,
		"gravity": Vector3.ZERO, "pos": Vector3(0, 1.5 * sc, 0), "once": true})
	return true


## The heap, the hat and the two eyes are the model's own. This is the cloud
## she went down in, and the draft that takes the rest of her.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# She is in the soot at 0.85 s, and her eyes go out under the hat by 1.55 s.
	MomentKit.later(root, 0.82, func() -> void:
		FireRock.soot(root, PuffFx.ring(12, 0.5 * sc, 0.9 * sc, 1.8, 0.4), 1.0, 0.6)
		FireRock.embers(root, 12, 0.5 * sc))
	MomentKit.later(root, FireRock.SETTLED + 0.05, func() -> void:
		_flue(root, Vector3(0, 0.3 * sc, 0), 0.8 * sc, 1.2, 8)
		FireRock.soot(root, PuffFx.ring(9, 0.45 * sc, 0.7 * sc, 0.8, 0.3), 1.1, 0.55))
	return true
