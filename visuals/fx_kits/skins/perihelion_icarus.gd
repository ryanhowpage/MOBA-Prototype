extends "res://visuals/fx_kits/perihelion.gd"
## Icarus's effects: wings. Feathers fly off everything she does, wax drips and
## hisses where she lands, and from form 3 on the wings that open are arcs of
## sun fire. Reach, timing and warnings are Perihelion's own.

const Myths := preload("res://visuals/fx_kits/skins/myths.gd")
const DOWN := Color("D9B98A")
const PLUME := Color("FFF3D8")
const HOT_PLUME := Color("FFC860")
const WAX := Color("D98E2A")
const WAX_HOT := Color("FFE09A")
const FIRE := ["E28A18", "FFC244", "FFF9E2"]
const CREAM := ["C9A25A", "FFE3A6", "FFFDF2"]


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/perihelion_icarus.gdshader")
	motes = false


func _form(by) -> int:
	return Myths.form("perihelion", by)


## Loose feathers: pale down at first, lit from form 2 on.
func _feathers(root: Node3D, count: int, at: Vector3, f := 2, opts := {}) -> void:
	Myths.drift(root, Myths.feather(), DOWN if f < 2 else WAX, PLUME if f < 2 else HOT_PLUME, count, at, {"size": 0.42, "heat": 0.15 if f < 2 else 0.8}.merged(opts, true))


## Drops of hot wax, and the pools they leave.
func _wax(root: Node3D, count: int, at: Vector3, r: float, opts := {}) -> void:
	TossFx.fling(root, RiseFx.boulder(), WAX, WAX_HOT, count, at, {"size": 0.12, "out": r * 1.6, "up": 3.2, "life": 0.8, "heat": 0.8, "metal": 0.0, "spin": 0.5}.merged(opts, true))


func _pools(root: Node3D, count: int, r: float, life: float) -> void:
	var pieces := []
	for i in count:
		var a := TAU * i / count + RiseFx.odd(i * 3)
		var big := 0.13 + 0.12 * RiseFx.odd(i * 7)
		pieces.append([Transform3D(Basis.from_scale(Vector3(big * 1.5, 0.05, big)), Vector3(sin(a), 0, cos(a)) * r * (0.35 + 0.6 * RiseFx.odd(i * 5)) + Vector3(0, -0.02, 0)), 0.02 * i])
	RiseFx.up(root, RiseFx.boulder(), WAX, WAX_HOT, pieces, life, 0.8)


## A wing beat: air and down thrown out along the deck.
func _beat(root: Node3D, sc: float, f: int) -> void:
	PuffFx.burst(root, Color("8E7A5C"), Color("FFF4DC"), PuffFx.ring(10, 0.6 * sc, 0.9, 3.6, 0.5), 0.6, 0.35)
	_feathers(root, 4 + 2 * f, Vector3(0, 0.9 * sc, 0), f, {"out": 3.0})


## The way she faces, as a turn for things built with +Z ahead.
func _facing(ev: Dictionary, u) -> float:
	var way := AbilityFx.aim_dir(ev, u)
	return atan2(way.x, way.z)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"flyby", "aphelion":
			PuffFx.burst(root, Color("8E7A5C"), Color("FFF4DC"), PuffFx.ring(10, 0.6 * sc, 0.9, 3.4, 0.5), 0.6, 0.35)
		"corona":
			RibbonFx.strands(root, FIRE, RibbonFx.corona(7, 1.0 * sc, 1.9 * sc, 1.0), 0.6, 0.18, 0.12, 0.4)
			_wax(root, 12, Vector3(0, 0.9 * sc, 0), 1.6 * sc)
		"orbit":
			# Two long feathers of light swing up round her and lock.
			RibbonFx.strands(root, FIRE, [RibbonFx.coil(1.0 * sc, 1.15, 0.15, 1.6 * sc), RibbonFx.coil(1.0 * sc, 1.15, 0.15, 1.6 * sc, PI)], 0.6, 0.3, 0.2, 0.4)
			_feathers(root, 8, Vector3(0, 1.2 * sc, 0))
		_:
			_feathers(root, 3, Vector3(0, 1.1 * sc, 0))
			_wax(root, 4, Vector3(0, 1.0 * sc, 0), 0.8 * sc)


## The wings open behind her: feathers of cream light, then of sun fire.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if rec.ground == "corona":
		super(ev, u, root, rec)
	var f := _form(u)
	var sc := AbilityFx._scale(u)
	if rec.ground in ["flyby", "corona", "aphelion", "orbit"]:
		var turn := Node3D.new()
		root.add_child(turn)
		turn.rotation.y = _facing(ev, u) + (PI if rec.ground == "aphelion" else 0.0)
		turn.position.y = 1.2 * sc
		Myths.wings(turn, CREAM if f < 3 else FIRE, (1.35 + 0.2 * f) * sc, 4 + f, 0.16)
		_feathers(root, 3 * f, Vector3(0, 1.2 * sc, 0), f, {"out": 2.6})


func dash(u, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(u)
	var f := _form(u)
	var lead := WakeFx.lead(u, 1.15 * sc)
	if lead != null:
		# Both wings held wide, their tips drawing lines in the air.
		Myths.wings(lead, CREAM if f < 3 else FIRE, (1.3 + 0.2 * f) * sc, 5 + f, 60.0)
		if f > 1:
			var tongues := []
			for s: float in [-1.0, 1.0]:
				for i in f:
					tongues.append([Vector3((0.5 + 0.45 * i) * s, 0.15 - 0.1 * i, -0.2 - 0.12 * i) * sc, 0.6 * sc, (0.9 + 0.35 * f) * sc, -0.3, Vector3(0.12 * s, 0.1, -1).normalized()])
			FlameFx.light(lead, FIRE, tongues, 60.0, Vector2.ZERO, false)
		if rec.ground == "flyby" and f > 2:
			head(lead, rec, 0.26)
	WakeFx.behind(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		_feathers(root, 1 + f, Vector3(0, 1.1, 0), f, {"out": 1.2, "up": 1.0, "ring": 0.7})
		PuffFx.burst(root, Color("8E7A5C"), Color("FFF4DC"), [[side * 0.9 + Vector3(0, 0.2, 0), side * 1.4 + Vector3.UP * 0.5, 0.8, 0.0], [-side * 0.9 + Vector3(0, 0.2, 0), -side * 1.4 + Vector3.UP * 0.5, 0.8, 0.03]], 0.6, 0.25)
		if f > 1 and n % 2 == 0:
			_wax(root, 3, Vector3(0, 1.0, 0), 0.5, {"up": 0.6}))
	return true


## Swing In: she comes down hard, the wax splashes and the feathers go up.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	var f := _form(area)
	var plumes := []
	for i in 14:
		var a := TAU * i / 14.0
		var near := maxf(cos(a), 0.0)
		var way := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.55 + 0.35 * near)
		plumes.append([Transform3D(way * Basis.from_scale(Vector3(r * 0.7, r * (0.75 - 0.25 * near), r * 0.7)), Vector3(sin(a), 0, cos(a)) * r * 0.55), 0.012 * i])
	RiseFx.up(root, Myths.feather(), DOWN if f < 2 else WAX, PLUME if f < 2 else HOT_PLUME, plumes, 0.7, 0.2 + 0.4 * f)
	if f > 1:
		RibbonFx.strands(root, FIRE, RibbonFx.corona(3 + 2 * f, r * 0.72, r * (0.55 + 0.2 * f), 0.9), 0.55, 0.14, 0.14, 0.4)
	if f > 2:
		FlameFx.light(root, FIRE, FlameFx.ring(10, r * 0.75, r * 0.45, r * 0.6), 0.6)
	_pools(root, 4 + f, r, 0.9)
	_wax(root, 8 + 4 * f, Vector3(0, 0.3, 0), r)
	_feathers(root, 6 + 4 * f, Vector3(0, 0.6, 0), f, {"out": r * 1.8, "up": 4.0, "ring": r * 0.4})
	PuffFx.burst(root, Color("8E7A5C"), Color("FFF4DC"), PuffFx.ring(12, r * 0.6, r * 0.5, r * 1.5, 0.7), 0.7, 0.4)


## Her wings fold round her in front of a hit; Aphelion's warmth climbs in light.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground == "flyby":
		var shell := []
		for row in 2:
			for i in 9:
				var a := TAU * (i + 0.5 * row) / 9.0
				if cos(a) > 0.75:
					continue
				var way := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.18)
				shell.append([Transform3D(way * Basis.from_scale(Vector3(1.1, (1.15 - 0.3 * row), 1.0) * sc), Vector3(sin(a), 0, cos(a)) * (0.95 - 0.1 * row) * sc + Vector3(0, 0.25 * row * sc, 0)), 0.03 * row])
		RiseFx.up(root, Myths.feather(), DOWN, HOT_PLUME, shell, 1.4, 0.5)
	elif rec.ground == "aphelion":
		RibbonFx.strands(root, FIRE, [RibbonFx.coil(0.62 * sc, 1.0, 0.1, 2.0 * sc), RibbonFx.coil(0.62 * sc, 1.0, 0.1, 2.0 * sc, PI)], 0.42, 0.4, 0.15, 0.45)
		_feathers(root, 6, Vector3(0, 0.4, 0), 2, {"up": 4.0, "out": 0.8, "gravity": 1.6})
	return true


## A punch with a wing behind it: feathers fan forward past her fist, and from
## the second form on a ring of sun fire bursts off it.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := int(rec.get("skin_form", 1))
	var reach := clampf(gap - 0.1, 1.0, 1.9)
	SlashFx.cut(pivot, CREAM if f < 2 else FIRE, 1.1, [[SlashFx.at(0.0, reach, 0.0, -0.5), 0.0, -1.0]], 0.24, {"swell": Vector2(0.7, 1.0), "body": 0.7})
	_feathers(pivot, 2 + f, Vector3(0, 0, reach * 0.8), f, {"out": 1.8, "size": 0.26, "life": 0.6})
	if f > 1:
		StrandFx.up(pivot, StrandFx.hoop(), FIRE, [[Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * (0.2 + 0.1 * f)), Vector3(0, 0, reach)), 0.03, 0.16]], 0.26, {"swell": Vector2(0.3, 1.0)})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_feathers(root, 4, Vector3.ZERO, 2, {"out": 2.6, "size": 0.32})
	_wax(root, 5, Vector3.ZERO, 1.2 * sc)
	if rec.ground == "orbit":
		RibbonFx.strands(root, FIRE, RibbonFx.corona(4, 0.6 * sc, 0.9 * sc, 0.9), 0.4, 0.12, 0.08, 0.3)


## This time she makes it: straight up on beating wings.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# She is already over their heads: a beat of air under her, fire behind her
	# and feathers coming down.
	FlameFx.light(root, FIRE, FlameFx.ring(5, 0.3 * sc, 0.7 * sc, 3.4 * sc), 0.7)
	RibbonFx.strands(root, FIRE, [RibbonFx.coil(0.9 * sc, 0.6, 1.6 * sc, 5.2 * sc), RibbonFx.coil(0.9 * sc, 0.6, 1.6 * sc, 5.2 * sc, PI)], 0.5, 0.22, 0.08, 0.35)
	_beat(root, sc, 3)
	_feathers(root, 14, Vector3(0, 2.6 * sc, 0), 2, {"life": 2.4, "gravity": 1.5})
	return true


## The feathers fall for a long time after she does.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# The wings fold wrong (0.26) and spray wax, she hits the floor (0.79) in a
	# burst of down, and the last of it settles once she is gone.
	_wax(root, 9, Vector3(0, 1.4 * sc, 0), 1.0 * sc, {"delay": 0.26})
	_feathers(root, 6, Vector3(0, 1.6 * sc, 0), 2, {"delay": 0.26, "life": 1.3, "up": 1.0, "out": 1.4})
	PuffFx.burst(root, Color("8E7A5C"), Color("FFF4DC"), PuffFx.ring(10, 0.5 * sc, 0.8, 2.0, 0.3, 0.79), 0.7, 0.35)
	_feathers(root, 9, Vector3(0, 0.3 * sc, 0), 1, {"delay": 0.79, "life": 1.3, "up": 2.4, "out": 2.0})
	var late := Node3D.new()
	root.add_child(late)
	MomentKit.later(root, 0.82, func() -> void: _pools(late, 7, 1.1 * sc, 1.9))
	_feathers(root, 14, Vector3(0, 0.6 * sc, 0), 2, {"delay": 1.58, "life": 1.3, "up": 1.6, "out": 1.2, "ring": 0.6})
	return true
