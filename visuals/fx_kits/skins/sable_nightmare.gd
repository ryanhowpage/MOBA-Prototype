extends "res://visuals/fx_kits/sable.gd"
## Nightmare: black mist that opens its eyes, and one crescent edge. Every
## width, range and time is Sable's own.

const Midnight := preload("res://visuals/fx_kits/skins/midnight.gd")
## The inside, body and edge of a stroke; behind a tear, its glow, its lip.
const CRESCENT := ["120A2C", "8E74E8", "FFFFFF"]
const DREAD := ["020108", "4A3796", "B9A6FF"]
const MIST := [Color("050309"), Color("2A1F4E")]
const TONGUE := {"tongue": 1.0, "rag": 0.9}


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/sable_nightmare.gdshader")


static func _form(rec: Dictionary) -> int:
	return rec.get("skin_form", 1)


func _mist(root: Node3D, puffs: Array, life: float, thick := 0.6, look := {}) -> void:
	PuffFx.burst(root, MIST[0], MIST[1], puffs, life, thick, look)


## Eyes that look out of the dark round her: more with each form.
func _watch(root: Node3D, count: int, r: float, low: float, high: float, size: float, life: float) -> void:
	Midnight.eyes(root, Midnight.around(count, r, low, high, size, count), life)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _form(rec)
	match rec.ground:
		"moon_throw":
			StrokeFx.sweep(root, CRESCENT, 2.4, 0.42, [[StrokeFx.at(Vector3(0, 1.1, 0) * sc, 0.95 * sc, 0.5, 0.4), 0.0]], 0.3, {"cover": 0.6})
			_mist(root, PuffFx.ring(5, 0.4 * sc, 0.6 * sc, 1.4, 0.3), 0.6, 0.5)
		"night_step":
			_mist(root, PuffFx.ring(10, 0.4 * sc, 1.0 * sc, 1.6, 0.6), 0.9, 0.75)
			RiftFx.open(root, DREAD, RiftFx.ring(6, 0.55 * sc, 0.4 * sc, 1.6 * sc, -0.12), 0.5, TONGUE)
			_watch(root, 1 + 2 * f, 0.6 * sc, 0.5 * sc, 1.7 * sc, 0.34 * sc, 0.75)
		"dead_of_night":
			_no_dawn(root, sc, f)
		_:
			_mist(root, PuffFx.ring(6, 0.4 * sc, 0.8 * sc, 1.6, 0.2), 0.65, 0.6)
			if f >= 2:
				_watch(root, f, 0.7 * sc, 0.5 * sc, 1.5 * sc, 0.28 * sc, 0.55)


## Dead of Night: the mist rolls out as far as it reaches, and it is full of
## eyes. Over her stands a thin horned moon.
func _no_dawn(root: Node3D, sc: float, f: int) -> void:
	var moon := Node3D.new()
	root.add_child(moon)
	moon.position = Vector3(0, 2.0, -0.8) * sc
	moon.rotation = Vector3(-0.7, 0, PI / 2.0)
	AbilityFx._mesh(moon, _crescent(), DarkRelay.glow_mat(EDGE, 1.7), Vector3.ZERO, Vector3.ZERO)
	moon.scale = Vector3.ONE * 0.05
	var tw := moon.create_tween()
	tw.tween_property(moon, "scale", Vector3.ONE * (0.6 + 0.08 * f) * sc, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(moon, "position:y", 3.1 * sc, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(0.5)
	tw.tween_property(moon, "scale", Vector3(0.02, 1.2, 1.0) * sc, 0.25).set_ease(Tween.EASE_IN)
	_mist(root, PuffFx.ring(26, 1.0 * sc, 2.6 * sc, 19.0, 0.3), 1.2, 0.42, {"drag": 2.4})
	RiftFx.open(root, DREAD, RiftFx.ring(9, 0.95 * sc, 0.42 * sc, 1.6 * sc, 0.35), 0.9, TONGUE)
	StrokeFx.sweep(root, CRESCENT, 5.8, 0.2, [[StrokeFx.at(Vector3(0, 0.6, 0), 2.6 * sc), 0.05]], 0.6, {"cover": 0.6})
	for i in f + 1:
		_watch(root, 5 + i, (1.5 + 1.1 * i) * sc, 0.4 * sc, 1.9 * sc, (0.42 + 0.05 * i) * sc, 1.25)


## Cut: one crescent out to its real reach, with mist closing behind it.
func cone(cone, root: Node3D, rec: Dictionary) -> bool:
	var long: float = cone.length
	var wide := deg_to_rad(float(cone.angle))
	var f := _form(rec)
	StrokeFx.sweep(root, CRESCENT, wide * 1.08, 0.5, [[StrokeFx.at(Vector3(0, 0.95, 0), long, 0.0, 0.10), 0.0]], 0.42, {"cover": 0.9, "draw": 0.4})
	StrokeFx.sweep(root, CRESCENT, wide * 0.95, 0.3, [[StrokeFx.at(Vector3(0, 0.6, 0), long * 0.82, 0.0, -0.10), 0.05]], 0.42, {"cover": 0.6, "draw": 0.45})
	var puffs := []
	var spots := []
	for i in 6:
		var a := wide * 0.46 * (1.0 - 2.0 * (i + 0.5) / 6.0)
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * long * (0.4 + 0.4 * RiseFx.odd(i)) + Vector3(0, 0.4, 0), way * 0.8 + Vector3(0, 0.4, 0), long * 0.34, 0.04 + 0.02 * i])
		if i % 2 == 0 and spots.size() < f:
			spots.append([way * long * (0.55 + 0.2 * RiseFx.odd(i * 3)) + Vector3(0, 0.75, 0), 0.4])
	_mist(root, puffs, 0.7, 0.55)
	if not spots.is_empty():
		Midnight.eyes(root, spots, 0.55)
	return true


## Night Step: hooves on wood. She runs as mist, and hoof prints of light stay
## behind.
func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "night_step":
		return false
	var sc := AbilityFx._scale(u)
	var f := _form(rec)
	TrackFx.dash(u, 0.8, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.24 if n % 2 == 0 else -0.24)
		_mist(root, [[Vector3(0, 0.45, 0), way * 1.5, 1.2 * sc, 0.0], [side + Vector3(0, 0.9, 0), way * 0.8, 1.0 * sc, 0.04]], 0.75, 0.7)
		RiftFx.open(root, DREAD, [[side, 0.5 * sc, Vector3(0, 1.5, 0) * sc - way * 0.8, 0.0]], 0.5, TONGUE)
		var hoof := Transform3D(Basis(Vector3.UP, atan2(way.x, way.z) + PI) * Basis.from_scale(Vector3.ONE * 0.17 * sc), side * 0.9 + Vector3(0, 0.06, 0))
		StrandFx.up(root, StrandFx.arc(4.4), CRESCENT, [[hoof, 0.0, 0.07]], 0.7, {"taper": 0.0})
		if f >= 2 and n % 2 == 0:
			Midnight.eyes(root, [[Vector3(0, 1.1 * sc, 0) - side, 0.36 * sc]], 0.6))
	return true


## Throw: the crescent off her brow, whirling.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var spin := AbilityFx.Spin.new()
	spin.rate = 19.0
	node.add_child(spin)
	var flat := Node3D.new()
	flat.rotation.x = -PI / 2.0
	spin.add_child(flat)
	AbilityFx._mesh(flat, _crescent(), DarkRelay.glow_mat(EDGE, 1.8), Vector3.ZERO, Vector3.ZERO)
	flat.scale = Vector3.ONE * w * 0.9
	RiftFx.open(node, DREAD, [[Vector3.ZERO, w * 0.9, Vector3(0, 0, -2.4), 0.0]], 60.0, TONGUE)
	TrackFx.shot(node, 1.3, func(root: Node3D, way: Vector3, n: int) -> void:
		_mist(root, [[Vector3.ZERO, way * 0.6, 0.6, 0.0]], 0.55, 0.55)
		if _form(rec) >= 2 and n % (4 - _form(rec)) == 0:
			Midnight.eyes(root, [[Vector3(0, 0.15, 0), 0.26]], 0.45), 0.8)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var f := _form(rec)
	match rec.ground:
		"moon_cut":
			StrokeFx.sweep(root, CRESCENT, 2.2, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.1), 1.5 * sc, 0.5), 0.0]], 0.35, {"cover": 0.7})
		"moon_throw":
			StrokeFx.sweep(root, CRESCENT, 2.2, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.1), 1.5 * sc, 0.7), 0.0], [StrokeFx.across(Vector3(0, 0, 0.1), 1.5 * sc, 2.4, true), 0.07]], 0.4, {"cover": 0.7})
		"night_step":
			StrokeFx.sweep(root, CRESCENT, 2.4, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.2), 1.6 * sc, 1.57), 0.04]], 0.4, {"cover": 0.7})
		"dead_of_night":
			# The biggest eye of all opens over them, and three cuts fall out of it.
			Midnight.eyes(root, [[Vector3(0, 1.75, -0.2) * sc, (0.9 + 0.12 * f) * sc]], 0.9)
			StrokeFx.sweep(root, CRESCENT, 2.3, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.2), 1.9 * sc, 0.6), 0.12], [StrokeFx.across(Vector3(0, 0, 0.2), 1.9 * sc, 1.57, true), 0.18], [StrokeFx.across(Vector3(0, 0, 0.2), 1.9 * sc, 2.5), 0.24]], 0.45, {"cover": 0.8})
	_mist(root, PuffFx.ring(3 + 2 * f, 0.25 * sc, 0.6 * sc, 1.6, 0.3), 0.6, 0.5)
	if f >= 2 and rec.ground != "dead_of_night":
		_watch(root, f, 0.6 * sc, -0.2 * sc, 0.7 * sc, 0.26 * sc, 0.5)


## The dream is over: the mist sinks into the deck and its last eye shuts.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	# Where the folded dark has risen to.
	var up := Node3D.new()
	root.add_child(up)
	up.position.y = 1.1 * sc
	_mist(up, PuffFx.disc(8, 0.5 * sc, 0.6 * sc, 0.4), 1.0, 0.65, {"rise": 0.2})
	RiftFx.open(up, DREAD, [[Vector3(0, -0.2, 0) * sc, 0.4 * sc, Vector3(0, 1.4 * sc, 0), 0.0]], 0.6, TONGUE)
	_watch(up, 1 + 2 * _form(rec), 0.5 * sc, -0.1 * sc, 0.5 * sc, 0.3 * sc, 0.8)
	return true


## Every eye round her shuts, one after another, and morning light comes
## across the floor.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var count := 3 + 2 * _form(rec)
	_mist(root, PuffFx.ring(9, 0.5 * sc, 0.8 * sc, 0.8, 0.3), 1.2, 0.6)
	Midnight.eyes_shut(root, Midnight.around(count, 0.8 * sc, 0.3 * sc, 1.4 * sc, 0.3 * sc), 0.18, 0.75, 1.58)
	MomentKit.later(root, 1.58, func() -> void:
		var dawn := []
		for i in 4:
			dawn.append([Vector3(-1.5, 0.06, -0.55 + 0.36 * i) * sc, Vector3(3.0 * sc, 0, 0.35), 0.24 * sc, 0.06 * i])
		RayFx.light(root, ["B07A2C", "FFDE9A", "FFF8E6"], dawn, 1.1, {"flow": 3.0, "tip": 0.6, "taper": 0.0, "foot": 0.05, "boil": 0.1}).power = 0.7
		_mist(root, PuffFx.disc(6, 0.7 * sc, 0.7 * sc, 0.6), 0.8, 0.4))
	return true
