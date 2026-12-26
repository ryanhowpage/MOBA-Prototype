extends "res://visuals/fx_kits/cinder.gd"
## Torchbearer's effects: long ribbons of flame off a torch that never goes out,
## white-hot footprints where she ran, and laurel leaves lit gold. The ribbons
## get longer and whiter with each form. Reach, timing and warnings are Cinder's own.

const Myths := preload("res://visuals/fx_kits/skins/myths.gd")
const FLAME := ["D8780E", "FFB83C", "FFF6D6"]
const PURE := ["F2A026", "FFE08A", "FFFFFF"]
const LEAF := Color("C98A1E")
const LEAF_LIT := Color("FFE48A")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/cinder_torchbearer.gdshader")
	motes = false


func _form(by) -> int:
	return Myths.form("cinder", by)


func _laurel(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	Myths.drift(root, Myths.leaf(), LEAF, LEAF_LIT, count, at, {"size": 0.24, "life": 1.1}.merged(opts, true))


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"slash":
			FlameFx.light(root, FLAME, FlameFx.ring(3, 0.4 * sc, 0.5, 0.7 * sc), 0.35)
		"flashover":
			# The torch goes up: a column, two ribbons wound round it, a ring of laurel.
			FlameFx.light(root, PURE, FlameFx.ring(4, 0.25 * sc, 1.0 * sc, 2.4 * sc), 0.5)
			RibbonFx.strands(root, FLAME, [RibbonFx.coil(0.9 * sc, 1.3, 0.1, 2.0 * sc), RibbonFx.coil(0.9 * sc, 1.3, 0.1, 2.0 * sc, PI)], 0.7, 0.28, 0.12, 0.35)
			var wreath := []
			for i in 16:
				var a := TAU * i / 16.0
				var way := Basis(Vector3.UP, a + PI * 0.5) * Basis(Vector3.RIGHT, 0.75 if i % 2 == 0 else 1.05)
				wreath.append([Transform3D(way * Basis.from_scale(Vector3.ONE * 0.62 * sc), Vector3(sin(a), 0.03, cos(a)) * 1.25 * sc), 0.012 * i])
			RiseFx.up(root, Myths.leaf(), LEAF, LEAF_LIT, wreath, 0.7, 1.3)
			AbilityFx.flash(root, Vector3(0, 1.0 * sc, 0), Color(PURE[1]), 1.4 * sc, 0.2)
		"reentry_bow":
			RibbonFx.strands(root, FLAME, [RibbonFx.coil(0.7 * sc, 0.8, 0.05, 0.9 * sc), RibbonFx.coil(0.7 * sc, 0.8, 0.05, 0.9 * sc, PI)], 0.45, 0.16, 0.05, 0.25)
		"burnout":
			FlameFx.light(root, PURE, FlameFx.ring(5, 0.35 * sc, 1.1 * sc, 2.4 * sc), 0.48)
			RibbonFx.strands(root, PURE, [RibbonFx.coil(1.2 * sc, 0.9, 0.05, 1.6 * sc), RibbonFx.coil(1.2 * sc, 0.9, 0.05, 1.6 * sc, TAU / 3.0), RibbonFx.coil(1.2 * sc, 0.9, 0.05, 1.6 * sc, TAU * 2.0 / 3.0)], 0.7, 0.22, 0.1, 0.4)
			_laurel(root, 12, Vector3(0, 0.8 * sc, 0), {"out": 3.6, "up": 3.4})
			PuffFx.burst(root, Color("5A4632"), Color("D8C29A"), PuffFx.ring(10, 0.7 * sc, 0.8, 3.2, 0.5), 0.7, 0.4)
		_:
			RibbonFx.strands(root, FLAME, [RibbonFx.coil(0.65 * sc, 0.9, 0.05, 1.1 * sc)], 0.4, 0.2, 0.08, 0.3)
			_laurel(root, 4, Vector3(0, 1.0 * sc, 0), {"out": 1.4})


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	super(ev, u, root, rec)
	if rec.ground == "flashover" and _form(u) > 1:
		_laurel(root, 6 * _form(u), Vector3(0, 1.2, 0), {"out": 2.6, "up": 3.2})


## Ember Slash: the torch swept across, dragging a ribbon that lags behind it.
func cone(strike, root: Node3D, _rec: Dictionary) -> bool:
	var reach: float = strike.length
	var half := deg_to_rad(float(strike.angle) * 0.5)
	var f := _form(strike.get("caster"))
	var hang := Node3D.new()
	root.add_child(hang)
	hang.position.y = 0.9
	hang.rotation = Vector3(0.10, 0, 0.08)
	RibbonFx.slash(hang, PURE, reach * 0.97, reach * 0.24, half, -half, 0.11, 0.06, 0.22)
	var paths := []
	for k in 1 + f:
		# Each ribbon waves along the arc, further in than the last.
		var pts := []
		for i in 19:
			var t := i / 18.0
			var a := lerpf(half, -half, t)
			var far := reach * (0.90 - 0.17 * k + 0.05 * sin(t * 9.0 + k * 1.7))
			pts.append(Vector3(sin(a) * far, 0.10 * sin(t * 8.0 + k) - 0.10 * k, cos(a) * far))
		paths.append(pts)
	RibbonFx.strands(hang, FLAME, paths, 0.42, 0.13, 0.12, 0.35)
	var tongues := []
	for i in 9:
		var t := (i + 0.5) / 9.0
		var a := lerpf(half, -half, t) * 0.93
		var way := Vector3(sin(a), 0, cos(a))
		tongues.append([way * reach * (0.88 if i % 2 == 0 else 0.6), 0.6, 0.7 + 0.18 * f, 0.03 + 0.10 * t, (Vector3.UP + way * 0.6).normalized()])
	FlameFx.light(root, FLAME, tongues, 0.55, Vector2(sin(half) * reach * 0.7, reach * 0.5))
	if f > 1:
		_laurel(root, 3 * f, Vector3(0, 0.8, reach * 0.6), {"out": 1.8, "ring": reach * 0.3})
	return true


## Re-Entry's bow: the torch held out in front, its flame laid flat by the wind.
func head(node: Node3D, _rec: Dictionary, w: float) -> void:
	var streams := []
	for i in 5:
		var a := TAU * i / 5.0
		var off := Vector3(cos(a), sin(a), 0) * w
		var pts := []
		for k in 11:
			var t := k / 10.0
			pts.append(off * (0.12 + 0.75 * t) + Vector3(0.12 * sin(t * 7.0 + a) * w, 0.12 * cos(t * 6.0 + a) * w, 0.95 - 3.0 * t))
		streams.append(pts)
	RibbonFx.strands(node, PURE, streams, 0.36 * w, 0.04, 9.0, 0.1)
	node.add_child(AbilityFx.sprite(Color(PURE[1]), 1.3 * w, "dot", Vector3(0, 0, 0.8)))


func dash(u, rec: Dictionary) -> bool:
	var big: bool = rec.ground == "burnout"
	var f := _form(u)
	var lead := WakeFx.lead(u, 0.95)
	if lead != null:
		head(lead, rec, 1.0 if big else 0.7)
		var tongues := []
		for s: float in [-1.0, 1.0]:
			tongues.append([Vector3(0.25 * s, 0.1, 0.4), 0.7, (2.4 if big else 1.6) + 0.3 * f, -0.3, Vector3(0.12 * s, 0.12, -1).normalized()])
		if big:
			for s: float in [-1.0, 1.0]:
				for i in 2:
					tongues.append([Vector3(0.4 * s, 0.1 * i, 0.1 - 0.3 * i), 0.9, 2.0 - 0.4 * i, -0.3, Vector3(0.75 * s, 0.25, -0.8).normalized()])
		FlameFx.light(lead, FLAME, tongues, 60.0, Vector2.ZERO, false)
		AbilityFx.particles(lead, {"tex": "spark", "col": Color(1.9, 1.4, 0.6), "size": 0.08, "amount": 22 + 6 * f, "life": 0.6, "ring": [0.1, 0.5],
			"dir": Vector3(0, 0.5, -1), "spread": 28.0, "speed": 3.0, "gravity": Vector3(0, 1.0, 0), "world": true})
	var steps := [0]
	WakeFx.behind(u, 0.7, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (1.0 if n % 2 == 0 else -1.0)
		Myths.prints(root, PURE, [[side * 0.22 + Vector3(0, 0.05, 0), way, 1.0 if n % 2 == 0 else -1.0, 0.0]], 1.6 + 0.4 * f, 0.62)
		steps[0] += 1
		if big and n % 2 == 0:
			_laurel(root, 3, Vector3(0, 0.9, 0), {"out": 1.6}))
	return true


## Afterburn: the bed of fire, with the prints of a runner white-hot in it.
func trail(zone, root: Node3D, rec: Dictionary) -> bool:
	super(zone, root, rec)
	for fire in root.find_children("Fire*", "", true, false):
		# The same bed of fire, in the torch's own gold.
		for i in 3:
			fire.mat.set_shader_parameter(["deep", "mid", "hot"][i], Color(FLAME[i]))
	var length: float = zone.a.distance_to(zone.b)
	var n := clampi(int(length / 0.8), 2, 14)
	var spots := []
	for i in n:
		var s := 1.0 if i % 2 == 0 else -1.0
		spots.append([Vector3(0.24 * s, 0.06, length * ((i + 0.5) / n - 0.5)), Vector3.BACK, s, 0.02 * i])
	Myths.prints(root, PURE, spots, zone.duration, 0.7)
	return true


## The torch swept across: a wide band of flame, with laurel leaves off its end
## from the second form on.
func swung(pivot: Node3D, rec: Dictionary, gap: float) -> bool:
	var f := int(rec.get("skin_form", 1))
	var reach := clampf(gap - 0.1, 1.0, 1.9)
	SlashFx.cut(pivot, FLAME, 1.7, [[SlashFx.at(0.0, reach, 0.0, 0.3), 0.0, 1.0]], 0.26, {"swell": Vector2(0.85, 1.0), "body": 0.75})
	FlameFx.light(pivot, FLAME, [[Vector3(0, -0.15, reach), 0.24 + 0.05 * f, 0.55 + 0.15 * f, 0.03, Vector3.UP]], 0.34, Vector2.ZERO, false)
	if f > 1:
		_laurel(pivot, 1 + f, Vector3(0, 0, reach), {"out": 1.6, "life": 0.6})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	RibbonFx.strands(root, PURE, [[Vector3(-0.8, -0.35, 0.2) * sc, Vector3(-0.2, 0.15, 0.4) * sc, Vector3(0.3, 0.2, 0.4) * sc, Vector3(0.85, 0.6, 0.1) * sc]], 0.42 * sc, 0.06, 0.05, 0.2)
	if rec.ground in ["burnout", "flashover"]:
		_laurel(root, 4, Vector3.ZERO, {"out": 2.0})


## The bowl takes her: a tall flame, and leaves coming down after it.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	FlameFx.light(root, PURE, FlameFx.ring(6, 0.35 * sc, 1.1 * sc, 3.0 * sc), 0.9)
	RibbonFx.strands(root, FLAME, [RibbonFx.coil(0.8 * sc, 1.6, 0.3, 3.4 * sc), RibbonFx.coil(0.8 * sc, 1.6, 0.3, 3.4 * sc, PI)], 0.6, 0.35, 0.15, 0.4)
	_laurel(root, 14, Vector3(0, 1.8 * sc, 0), {"life": 1.6})
	return true


## She goes down and the torch does not: one steady flame ahead of her stays lit.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	# Her laurel comes loose as she stumbles (0.34) and flies as she falls (1.31).
	# When she is gone one steady flame is left where she lay.
	_laurel(root, 3, Vector3(0, 1.6 * sc, 0), {"life": 1.2, "delay": 0.34})
	_laurel(root, 10, Vector3(0, 0.4 * sc, 0), {"life": 1.6, "delay": 1.31})
	PuffFx.burst(root, Color("8E7A5C"), Color("FFF4DC"), PuffFx.ring(8, 0.4 * sc, 0.6, 1.4, 0.3, 1.31), 0.6, 0.3)
	FlameFx.light(root, FLAME, FlameFx.ring(6, 0.45 * sc, 0.4, 0.6 * sc, 1.58), 0.6)
	FlameFx.light(root, PURE, [[Vector3.ZERO, 0.45 * sc, 1.1 * sc, 1.60, Vector3.UP]], 1.2, Vector2.ZERO, false)
	return true
