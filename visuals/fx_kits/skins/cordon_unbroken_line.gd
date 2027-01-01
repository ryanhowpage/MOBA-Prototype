extends "res://visuals/fx_kits/cordon.gd"
## Unbroken Line (Flagship, Cordon): rows of pale shields that lock edge to
## edge. Form 1 holds one row, form 2 two, and in form 3 the ghosts of the line
## stand behind them. Every reach, width and time is Cordon's own.

## Seconds into a death when its last effects start: the body stays until 1.75.
const LAST := 1.55
const Shapes := preload("res://visuals/fx_kits/skins/oaths_crowds.gd")
## Halo, body and heart of the line's light: silver, with a little gold.
const SILVER := ["6E7A92", "DCE6F2", "FFFFFF"]
const GOLD := ["A87418", "FFD98A", "FFF8E4"]
const DUST := [Color("565C68"), Color("D6DCE4")]

var _form := 1


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/cordon_unbroken_line.gdshader")


func bind_skin_form(form: int) -> void:
	_form = form


static func _ghost(power := 1.0, inside := 0.34) -> ShaderMaterial:
	return Shapes.spirit("A3AEC2", "FFFFFF", inside, power)


## Rows of shields round `r`, the first one standing on the deck. More rows
## with each form, the upper ones leaning in like a roof.
func _ranks(root: Node3D, count: int, r: float, tall: float, life: float, delay := 0.0) -> void:
	var places := Shapes.rank(count, r, tall * 0.52, tall, delay)
	if _form > 1:
		places += Shapes.rank(count, r * 0.92, tall * 1.18, tall * 0.8, delay + 0.08, 0.45, 0.012, 0.5)
	if _form > 2:
		places += Shapes.rank(maxi(count - 2, 5), r * 0.55, tall * 1.55, tall * 0.62, delay + 0.16, 1.05, 0.012)
	# Thin enough to see who is inside.
	Shapes.wall(root, places, life, _ghost(1.0, 0.10))


## Soldiers of the line in a ring, looking out, up out of the deck.
func _soldiers(root: Node3D, count: int, r: float, size: float, life: float, delay := 0.0, turn := 0.0) -> void:
	Shapes.ghosts(root, Shapes.bearer(), _ghost(), count, life + delay, r + 2.0, func(i: int, t: float) -> Transform3D:
		t -= delay + 0.03 * i
		if t <= 0.0 or t >= life - 0.1:
			return PropFx.GONE
		var a := TAU * (i + turn) / count
		var up := smoothstep(0.0, 0.2, t) * smoothstep(0.0, 0.25, life - 0.1 - t)
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1, maxf(up, 0.02), 1) * size), Vector3(sin(a), 0, cos(a)) * r))


func _hoop(root: Node3D, r: float, wide: float, life: float, colors := SILVER, delay := 0.0) -> void:
	StrandFx.up(root, StrandFx.hoop(), colors, [[Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.3, 0)), delay, wide]], life, {"swell": Vector2(0.12, 1.0), "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"drag_cuff":
			# Shields close round the fist that throws the line.
			Shapes.wall(root, Shapes.rank(5 + _form, 0.8 * sc, 1.05 * sc, 0.6 * sc), 0.45, _ghost())
		"barrier":
			_ranks(root, 7, 0.95 * sc, 1.15 * sc, 0.8)
			PaneFx.pool(root, Color(SILVER[1]), 1.3 * sc, 0.6, 0.35)
		"stand_firm":
			Shapes.wall(root, Shapes.rank(6, 0.85 * sc, 0.5 * sc, 0.9 * sc), 0.7, _ghost())
			PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(8, 0.6 * sc, 0.7 * sc, 1.8, 0.3), 0.6, 0.45)
		"bastion":
			_ranks(root, 8, 1.15 * sc, 1.25 * sc, 1.1)
			if _form > 1:
				_soldiers(root, 4 + 2 * (_form - 2), 1.9 * sc, 1.0 * sc, 1.35, 0.1, 0.5)
			RayFx.light(root, SILVER, [RayFx.column(Vector3.ZERO, 1.1 * sc, 6.0)], 0.7, {"floor": 1.7 * sc, "boil": 0.3})
		_:
			_guard(root, sc)


## Sworn Guard: a row of shields in front, and one round every ally in reach.
func _guard(root: Node3D, sc: float) -> void:
	Shapes.wall(root, Shapes.rank(7, 0.88 * sc, 0.95 * sc, 0.85 * sc), 0.7, _ghost())
	var me = root.get_parent()
	if not me is Champion or not AbilityFx.viewer_sees(me):
		return
	var reach: float = me.data.passive.radius if me.data != null and me.data.passive != null else 6.0
	for u in Game.units:
		if is_instance_valid(u) and u != me and u.is_champion and u.alive and u.team == me.team \
				and Game.flat_dist(u.global_position, me.global_position) <= reach and AbilityFx.viewer_sees(u):
			var over := AbilityFx.attach_root(u, 1.2)
			if over != null:
				var k := AbilityFx._scale(u)
				Shapes.wall(over, Shapes.rank(6, 0.85 * k, 0.75 * k, 0.8 * k, 0.1), 0.75, _ghost(0.8))


func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.ground == "bastion":
		_ranks(root, 8, 1.05 * sc, 1.15 * sc, 1.2)
		if _form > 2 and src != u:
			# One of the line stands behind everyone it covers.
			Shapes.ghosts(root, Shapes.bearer(), _ghost(), 1, 1.3, 4.0, func(_i: int, t: float) -> Transform3D:
				var up := smoothstep(0.05, 0.25, t) * smoothstep(1.3, 1.0, t)
				return Transform3D(Basis.from_scale(Vector3(1, maxf(up, 0.01), 1) * 1.05 * sc), Vector3(0, 0, -0.95) * sc))
	else:
		_ranks(root, 8, 1.0 * sc, 1.25 * sc, 1.1)
	PaneFx.pool(root, Color(SILVER[1]), 1.4 * sc, 0.7, 0.35)
	if AbilityFx._ok(src) and src != u:
		StrandFx.cord(src, u, 0.7, SILVER, [], 0.24)
	return true


## The line forms up shield by shield while the warning runs.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var r: float = area.radius
	var n := _count(r)
	Shapes.wall(tel, Shapes.rank(n, r * 0.92, 0.27, 0.5, 0.0, 0.25, area.delay * 0.75 / n, 0.0), area.delay + 0.2, _ghost(0.8), 0.3)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	var n := _count(r)
	Shapes.wall(root, Shapes.rank(n, r * 0.92, 0.72, 1.4, 0.0, 0.0, 0.0), 1.05, _ghost(1.15), -0.6)
	if _form > 1:
		_soldiers(root, 4 + 2 * (_form - 1), r * 0.62, 0.85, 1.0, 0.04)
	else:
		Shapes.wall(root, Shapes.rank(7, r * 0.5, 0.36, 0.7, 0.05, 0.4), 0.85, _ghost())
	PuffFx.burst(root, DUST[0], DUST[1], PuffFx.ring(12, r * 0.8, 0.8, 1.2, 0.8), 0.7, 0.35)
	_hoop(root, r * 0.95, 0.2, 0.45)
	PaneFx.pool(root, Color(SILVER[1]), r, 0.8, 0.45)


## Drag Line: a ring of shields that spins as it flies.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var mat := _ghost(1.2)
	var n := 5 + _form
	Shapes.ghosts(node, Shapes.shield(), mat, n, 60.0, 2.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / n + t * 7.0
		var way := Vector3(cos(a), sin(a), 0)
		return Transform3D(Basis(Vector3.BACK, a - PI / 2.0) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.62, 0.95, 1.0) * w), way * w * 0.5))
	StrandFx.up(node, StrandFx.hoop(), SILVER, [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * w * 0.56), Vector3.ZERO), 0.0, 0.14]], 60.0, {"taper": 0.0})
	RayFx.light(node, SILVER, [[Vector3(0, 0, 0.2), Vector3(0, 0, -1.6 - 0.5 * _form), w * 0.7, 0.0]], 60.0, {"flow": 8.0, "tip": 0.8, "taper": 0.7}).power = 0.6


func tether(shot, rec: Dictionary) -> bool:
	if rec.ground != "drag_cuff" or not AbilityFx._ok(shot.caster):
		return false
	var line := KeepFx.chain(shot.caster, shot, 2.0, Color("C3CCD8"), 1.1)
	if line != null:
		line.to_up = 0.0
		line.pay_out = 0.01
	return line != null


## The shields shut on the shins.
func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	if rec.ground != "drag_cuff":
		root.add_child(AbilityFx.sprite(Color(SILVER[1], 0.5), 0.8 * sc, "dot", Vector3.ZERO))
		return
	Shapes.wall(root, Shapes.rank(6, 0.62 * sc, -0.55 * sc, 0.75 * sc, 0.0, 0.2), 0.95, _ghost(1.1), 1.0)
	if _form > 1:
		Shapes.wall(root, Shapes.rank(6, 0.52 * sc, 0.0, 0.6 * sc, 0.08, 0.3, 0.012, 0.5), 0.85, _ghost(), 0.8)
	PilotFx.sparks(root, Color(GOLD[1]), Vector3(0, -0.4, 0) * sc, Vector3.ZERO, 6 + 4 * _form, 4.0, 0.12)
	if AbilityFx._ok(src):
		KeepFx.chain(src, u, 0.45, Color("C3CCD8"), 1.1)


## The basic attack: the shield goes forward, and the line's go with it.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var far := clampf(gap - 0.45, 0.6, 1.6)
	var n := 2 * _form - 1
	Shapes.ghosts(pivot, Shapes.shield(), _ghost(1.2), n, 0.32, 3.0, func(i: int, t: float) -> Transform3D:
		var side := i - (n - 1) / 2.0
		var late := t - 0.025 * absf(side)
		if late <= 0.0:
			return PropFx.GONE
		var u := 1.0 - pow(1.0 - clampf(late / 0.14, 0.0, 1.0), 2.0)
		return Transform3D(Basis(Vector3.UP, side * 0.28) * Basis.from_scale(Vector3(0.85, 1.0, 1.0) * (0.95 - 0.1 * absf(side)) * clampf((0.32 - t) / 0.1, 0.01, 1.0)), Vector3(side * 0.46, -0.1, lerpf(0.1, far - 0.12 * absf(side), u))))
	RayFx.light(pivot, SILVER, [[Vector3(0, 0, far * 0.6), Vector3(0, 0, 0.5), 0.7, 0.06]], 0.2, {"tip": 0.3, "taper": -0.4})
	return true


## The line salutes, turns and marches away, and fades as it goes.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	# They marched off with the line at their side; the shields go up after them.
	var n := 4 + 2 * _form
	Shapes.ghosts(root, Shapes.shield(), _ghost(), n, 1.1, 6.0, func(i: int, t: float) -> Transform3D:
		var a := TAU * i / n
		t -= 0.02 * i
		var up := smoothstep(0.0, 0.12, t) * smoothstep(0.95, 0.5, t)
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * 0.7 * sc * maxf(up, 0.001)), Vector3(sin(a) * 0.85, 0.7 + 3.2 * maxf(t, 0.0) * maxf(t, 0.0), cos(a) * 0.85) * sc))
	RayFx.light(root, SILVER, [RayFx.column(Vector3.ZERO, 0.7 * sc, 6.0)], 0.7, {"flow": 6.0, "floor": 1.1 * sc})
	_hoop(root, 1.3 * sc, 0.16, 0.6)
	return true


## The ghosts close ranks over the one who fell, hold, and go out together.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	# The model's own two ghosts close the roof over them (1.06 to 1.57 s), so
	# nothing else stands round them until the body goes.
	MomentKit.later(root, LAST, func() -> void:
		_hoop(root, 1.3 * sc, 0.16, 0.7)
		RayFx.light(root, SILVER, [RayFx.column(Vector3.ZERO, 0.4 * sc, 3.0 + _form)], 0.8, {"floor": 1.1 * sc}))
	if _form > 1:
		# Those who stand in the line now, once the body is gone.
		_soldiers(root, 1 + 2 * (_form - 1), 0.95 * sc, 0.85 * sc, 0.95, 1.72)
	return true


func light() -> Array:
	return GOLD if _form > 2 else SILVER


## Shields locked rim to rim, right round.
func ring_wall(root: Node3D, r: float, life: float) -> void:
	Shapes.wall(root, Shapes.rank(30, r, 0.42, 0.85, 0.0, 0.0, 0.008), life, _ghost(0.9))
	if _form > 1:
		_soldiers(root, 6 + 2 * (_form - 2), r, 0.95, life, 0.1, 0.5)
