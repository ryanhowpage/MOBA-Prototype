extends "res://visuals/fx_kits/vigil.gd"
## Oathkeeper (Flagship, Vigil): her oath, written in light. Form 1 writes a
## line of it, form 2 a page, and in form 3 the wings open. Every reach, width
## and time is Vigil's own.

## Seconds into a death when its last effects start: the body stays until 1.75.
const LAST := 1.55
const Shapes := preload("res://visuals/fx_kits/skins/oaths_crowds.gd")
## Halo, body and heart of the written light.
const GOLD := ["B4781A", "FFCF6A", "FFF9E6"]
const STONE := [Color("6A675F"), Color("E6D9B8")]
const HAZE := [Color("6E6048"), Color("F2E6C6")]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/vigil_oathkeeper.gdshader")


static func _form(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3)


static func _wing_light() -> ShaderMaterial:
	return Shapes.spirit("FFC24A", "FFF6D8", 0.4)


func _slabs(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), STONE[0], STONE[1], RiseFx.ring(count, r, size, 0.55, delay), life, 0.2, 0.85)


## `n` lines of the oath stacked round her from `low` up.
func _lines(root: Node3D, n: int, r: float, low: float, gap: float, high: float, life: float, spin := 0.9) -> void:
	var rows := []
	for i in n:
		rows.append([low + gap * i, r * (1.0 - 0.06 * i), high, 0.05 * i, [0, 4, 8, 2][i % 4]])
	Shapes.rings(root, rows, life, spin)


func _sparks(root: Node3D, count: int, at: Vector3, deck := 0.0) -> void:
	TossFx.fling(root, TossFx.shard(), Color("C98A1E"), Color(GOLD[1]), count, at, {"size": 0.2, "out": 3.4, "up": 3.6, "life": 0.7, "heat": 1.0, "metal": 0.1, "deck": deck})


func _hoop(root: Node3D, r: float, y: float, wide: float, life: float, from := 0.15) -> void:
	StrandFx.up(root, StrandFx.hoop(), GOLD, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, y, 0)), 0.0, wide]], life, {"swell": Vector2(from, 1.0), "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _form(rec)
	match rec.ground:
		"closing_gap":
			_slabs(root, 7, 0.75 * sc, Vector3(0.7, 0.7, 0.8) * sc, 0.5)
			PuffFx.burst(root, HAZE[0], HAZE[1], PuffFx.ring(8, 0.4 * sc, 0.8 * sc, 2.4, 0.3), 0.65, 0.4)
			_hoop(root, 1.1 * sc, 0.2, 0.18, 0.4)
		"breakwater":
			_lines(root, 1 + f, 1.1 * sc, 0.45 * sc, 0.36 * sc, 0.26 * sc, 0.95)
			Shapes.page(root, 1.45 * sc, 0.28 * sc, 0.95)
			PaneFx.pool(root, Color(GOLD[1]), 1.4 * sc, 0.7, 0.35)
		"let_it_take":
			_vow(root, sc, f)
		"fixation":
			# The word goes down the blade: the sword stands lit beside her arm.
			_lines(root, f, 0.8 * sc, 0.85 * sc, 0.32 * sc, 0.2 * sc, 0.7, 2.4)
			StrandFx.up(root, StrandFx.helix(1.4, 0.7), GOLD, [[Transform3D(Basis.from_scale(Vector3(0.8, 1.9, 0.8) * sc), Vector3(0, 0.1, 0)), 0.0, 0.16 * sc]], 0.65, {"draw_time": 0.28, "spin": 3.0})
		_:
			StrokeFx.sweep(root, GOLD, 2.8, 0.38, [[StrokeFx.at(Vector3(0, 1.0, 0) * sc, 1.15 * sc, 0.4, 0.3), 0.0]], 0.35)
			_lines(root, 1, 0.95 * sc, 0.7 * sc, 0.3, 0.22 * sc, 0.5, 2.0)


## Let It Take Me: she says all of it at once.
func _vow(root: Node3D, sc: float, f: int) -> void:
	_lines(root, 2 + f, 1.25 * sc, 0.4 * sc, 0.4 * sc, 0.28 * sc, 1.25, 1.3)
	Shapes.page(root, 2.0 * sc, 0.36 * sc, 1.25)
	if f > 1:
		Shapes.page(root, 1.4 * sc, 0.28 * sc, 1.2, 0.08, 4, -0.4)
	RayFx.light(root, GOLD, [RayFx.column(Vector3(0, 0, -0.4) * sc, 1.1 * sc, 4.8 * sc)], 0.75, {"flow": -4.0, "tip": 0.9, "taper": 0.3, "floor": 1.6 * sc, "power": 0.75})
	_hoop(root, 2.3 * sc, 0.25, 0.26, 0.6)
	_sparks(root, 8 + 5 * f, Vector3(0, 0.9, 0) * sc)
	PuffFx.burst(root, HAZE[0], HAZE[1], PuffFx.ring(10, 0.8 * sc, 1.0 * sc, 3.0, 0.5), 0.8, 0.35)
	if f == 3:
		Shapes.wings(root, 1.4 * sc, 1.15 * sc, 1.3, _wing_light(), 0.05)


## While it lasts, the lines stay on and turn.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var f := _form(rec)
	if rec.ground == "breakwater":
		_lines(root, 1, 0.9 * sc, 0.55 * sc, 0.3, 0.22 * sc, life, 0.7)
		return
	if rec.ground != "let_it_take":
		return
	var rows := []
	for i in f:
		rows.append([(0.35 + 0.42 * i) * sc, (0.92 - 0.05 * i) * sc, 0.2 * sc, 0.8, 4 * i])
	Shapes.rings(root, rows, maxf(life - 0.8, 0.3), 1.1)
	AbilityFx.particles(root, {"tex": "dot", "col": Color(GOLD[1]), "ring": [0.4 * sc, 0.9 * sc], "pos": Vector3(0, 0.2, 0), "dir": Vector3.UP, "spread": 12.0, "speed": 1.0,
		"amount": 8 + 6 * f, "life": 1.3, "size": 0.08})


## Close the Gap: a line of the oath goes in front of her like a shield.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "closing_gap":
		return false
	var sc := AbilityFx._scale(u)
	var form := _form(rec)
	var f := AbilityFx.Follow.new()
	f.target = u
	f.until_not_dashing = true
	f.max_time = 1.5
	f.face_motion = true
	f.linger = 0.1
	if AbilityFx.spawn_into_world(f, u.global_position):
		# The words stand in a bow ahead of her, readable from the front.
		for i in 1 + form:
			PropFx.play(f, Shapes.words(12, 0.17, [0, 3, 5, 8][i]), 1, 60.0, 3.0, func(_n: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.RIGHT, -0.12) * Basis.from_scale(Vector3.ONE * (1.7 - 0.15 * i) * sc * minf(0.3 + t * 8.0, 1.0)), Vector3(0, 0.5 + 0.36 * i, 1.0 - 0.06 * i) * sc), {"glow": 1.2})
		StrokeFx.sweep(f, GOLD, 2.4, 0.26, [[StrokeFx.at(Vector3(0, 0.5, 0) * sc, 1.35 * sc), 0.0], [StrokeFx.at(Vector3(0, 1.1, 0) * sc, 1.2 * sc, 0.0, 0.0, true), 0.05]], 0.6)
		if form == 3:
			Shapes.wings(f, 1.35 * sc, 0.9 * sc, 1.2, _wing_light())
	TrackFx.dash(u, 0.85, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		# What she passes stays written on the deck behind her.
		var turn := Basis(Vector3.UP, atan2(way.x, way.z) - PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0)
		PropFx.play(root, Shapes.words(6, 0.3, n), 1, 0.75, 2.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(turn * Basis.from_scale(Vector3.ONE * 0.9), Vector3(0, 0.1 - 0.14 * smoothstep(0.5, 0.75, t), 0)), {"glow": 1.0})
		PuffFx.burst(root, HAZE[0], HAZE[1], [[side * 0.4, side * 1.2 - way, 0.8, 0.0], [-side * 0.4, -side * 1.2 - way, 0.8, 0.03]], 0.6, 0.35))
	return true


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var f := _form(rec)
	var r: float = area.radius
	_slabs(root, 9, r * 0.5, Vector3(0.65, 0.6, 0.65), 0.7)
	Shapes.page(root, r * 0.9, clampf(r * 0.17, 0.25, 0.5), 0.9)
	if f > 1:
		Shapes.page(root, r * 0.6, clampf(r * 0.13, 0.2, 0.4), 0.85, 0.05, 4, -0.3)
	var stand := []
	var n := 1 + 2 * f
	for i in n:
		var a := TAU * i / n
		stand.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3.ONE * 1.25), Vector3(sin(a), 0, cos(a)) * r * 0.78), 0.02 * i])
	Shapes.swords(root, stand, 0.8, r + 1.0)
	PuffFx.burst(root, HAZE[0], HAZE[1], PuffFx.ring(10, r * 0.45, r * 0.6, 2.6, 0.6), 0.7, 0.35)
	_sparks(root, 6 + 4 * f, Vector3(0, 0.4, 0))
	_hoop(root, r * 0.95, 0.15, 0.2, 0.4)


## Shard Lash: she throws the sword itself, point first, with the words after it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := _form(rec)
	PropFx.play(node, Shapes.sword(), 1, 60.0, 3.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(HandShots.FORE * Basis(Vector3.BACK, PI) * Basis(Vector3.UP, t * 9.0) * Basis.from_scale(Vector3(w * 1.6, 1.3, w * 1.6)), Vector3(0, 0, 0.75)), {"glow": 1.0})
	RayFx.light(node, GOLD, [[Vector3(0, 0, 0.6), Vector3(0, 0, -2.0 - 0.4 * f), w * 0.9, 0.0]], 60.0, {"flow": 8.0, "tip": 0.8, "taper": 0.6, "foot": 0.1, "power": 0.75})
	for i in f:
		Shapes.rings(node, [[0.0, w * (0.7 + 0.12 * i), w * 0.42, 0.02, 3 * i]], 60.0, 5.0 if i % 2 == 0 else -5.0)
		# Stand the ring across the flight.
		var hung := node.get_child(node.get_child_count() - 1) as Node3D
		hung.basis = Basis(Vector3.RIGHT, PI / 2.0)
		hung.position.z = -0.15 - 0.5 * i


func tether(shot, _rec: Dictionary) -> bool:
	if not AbilityFx._ok(shot.caster):
		return false
	var line := StrandFx.cord(shot.caster, shot, 2.0, GOLD, [], 0.24)
	if line != null:
		line.to_up = 0.0
		line.pay_out = 0.01
	return line != null


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _form(rec)
	match rec.ground:
		"shard_lash":
			# The words close round the feet: that is the slow.
			var rows := []
			for i in f:
				rows.append([(-0.85 + 0.26 * i) * sc, (0.72 - 0.08 * i) * sc, 0.22 * sc, 0.04 * i, 3 * i])
			Shapes.rings(root, rows, 0.95, 2.2)
			_sparks(root, 6, Vector3.ZERO, -0.95 * sc)
		"breakwater":
			StrokeFx.sweep(root, GOLD, 2.6, 0.45, [[StrokeFx.across(Vector3(0, 0, 0.2), 1.4 * sc, 0.2), 0.0]], 0.4)
			var words := []
			for i in 1 + f:
				words.append(Vector3(0, 0.45 - 0.3 * i, 0.15) * sc)
			for i in words.size():
				PropFx.play(root, Shapes.words(12, 0.17, [0, 3, 5, 8][i]), 1, 0.6, 3.0, func(_n: int, t: float) -> Transform3D:
					return Transform3D(Basis(Vector3.RIGHT, -0.6) * Basis.from_scale(Vector3(1.4 + 0.5 * t, 1.4, 1.4) * sc * PropFx.pop(t - 0.03 * i, 0.55, 0.08, 0.2)), words[i] + Vector3(0, 0.3 * t, 0)), {"glow": 1.2})
			_sparks(root, 5 + 2 * f, Vector3.ZERO, -0.95 * sc)
		"closing_gap":
			_sparks(root, 5 + 2 * f, Vector3.ZERO, -0.95 * sc)


## Fixation's hit: the sword comes down through them, and what it took flows
## back to her as light.
func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	if str(ev.get("pe", "")) != "spellblade_hit":
		return false
	var f := _form(rec)
	var sc := AbilityFx._scale(target)
	var down := []
	for i in f:
		var a := TAU * i / f + 0.4
		var off := Vector3(sin(a), 0, cos(a)) * (0.0 if i == 0 else 0.5) * sc
		down.append([Transform3D(Basis(Vector3.UP, 0.3 * i) * Basis(Vector3.BACK, 0.12 * (i - 1)) * Basis.from_scale(Vector3.ONE * (1.7 - 0.45 * minf(i, 1)) * sc), off), 0.05 * i])
	Shapes.swords(root, down, 0.5, 4.0, 2.2)
	Shapes.page(root, 0.95 * sc, 0.24 * sc, 0.6, 0.08, 2)
	_sparks(root, 8 + 3 * f, Vector3(0, 1.0, 0) * sc)
	StrokeFx.sweep(root, GOLD, 2.4, 0.42, [[StrokeFx.across(Vector3(0, 1.0, 0.25) * sc, 1.3 * sc, 2.2), 0.0]], 0.35)
	if AbilityFx._ok(u):
		StrandFx.cord(target, u, 0.5, GOLD, [], 0.24)
	return true


## The basic attack: a chop of light with a line of the oath along its edge.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := _form(rec)
	var reach := clampf(gap - 0.15, 0.9, 1.8)
	var roll := Basis(Vector3.BACK, 1.25)
	SlashFx.cut(pivot, GOLD, 1.9, [[Transform3D(roll, Vector3.ZERO) * SlashFx.at(0.0, reach, 0.0, 0.0), 0.0, 1.0]], 0.28, {"swell": Vector2(0.85, 1.0), "body": 0.55 + 0.12 * f})
	if f > 1:
		PropFx.play(pivot, Shapes.ring(34, 0.15, 2), 1, 0.3, 3.0, func(_i: int, t: float) -> Transform3D:
			# Only the arc in front of the blow is hers: the ring is cut short by growing late.
			return Transform3D(roll * Basis(Vector3.UP, 1.2 - 5.0 * t) * Basis.from_scale(Vector3.ONE * reach * 0.8 * clampf((0.3 - t) / 0.1, 0.01, 1.0)), Vector3.ZERO), {"glow": 1.2})
	RayFx.light(pivot, GOLD, [[Vector3(0, 0, reach - 0.2), Vector3(0, 0, 0.5), 0.4, 0.08]], 0.18, {"tip": 0.3})
	return true


## The wings lift her out of the light, and one feather of it is left turning.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _form(rec)
	RayFx.light(root, GOLD, [RayFx.column(Vector3.ZERO, 0.8 * sc, 7.0)], 0.9, {"flow": 6.0, "floor": 1.2 * sc})
	Shapes.page(root, 1.2 * sc, 0.26 * sc, 1.3)
	_lines(root, 1 + f, 0.85 * sc, 0.5 * sc, 0.4 * sc, 0.22 * sc, 0.9, 3.0)
	# Her own wings carried her up; what they shed follows.
	var n := 6 + 4 * f
	Shapes.ghosts(root, Shapes.feather(), _wing_light(), n, 1.2, 7.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / n + 1.5 * t
		t -= 0.02 * i
		var size := 0.42 * sc * smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.6, t)
		return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5 + 0.6 * sin(t * 6.0 + i)) * Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), Vector3(sin(a) * (0.4 + 0.6 * t), 1.0 + 0.09 * (i % 5) + 3.2 * maxf(t, 0.0) * maxf(t, 0.0), cos(a) * (0.4 + 0.6 * t)) * sc))
	return true


## The words come off the armor and go out, one line after another. The last
## one, STAND, stays on the deck a moment longer.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _form(rec)
	# Words leave the armor while she tries to stand, the last as her head sinks.
	for i in 2 + f:
		var at := Vector3(0.5 * sin(i * 2.4), 0.35, 0.45 * cos(i * 2.4)) * sc
		PropFx.play(root, Shapes.words(11, 0.17, 2 * i), 1, 2.2, 4.0, func(_n: int, t: float) -> Transform3D:
			t -= 0.1 + 0.9 * i / (1.0 + f)
			return Transform3D(Basis(Vector3.UP, 0.4 * sin(i * 1.7)) * Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3.ONE * 0.9 * sc * PropFx.pop(t, 0.85, 0.12, 0.5)), at + Vector3(0, 0.9 * t, 0)), {"glow": 1.0})
	# She keeps her sword to the end; only her word stays on the deck.
	MomentKit.later(root, LAST, func() -> void:
		_hoop(root, 1.2 * sc, 0.15, 0.16, 0.6)
		RayFx.light(root, GOLD, [RayFx.column(Vector3.ZERO, 0.35 * sc, 3.0 + f)], 0.7, {"floor": 1.0 * sc})
		PropFx.play(root, Shapes.words(5, 0.24, 2), 1, 1.2, 3.0, func(_n: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.35) * Basis.from_scale(Vector3.ONE * 1.3 * sc * PropFx.pop(t - 0.1, 1.1, 0.15, 0.3)), Vector3(0, 0.12, 0.2) * sc), {"glow": 1.1}))
	return true
