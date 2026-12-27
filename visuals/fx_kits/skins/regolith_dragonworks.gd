extends "res://visuals/fx_kits/regolith.gd"
## Dragonworks: Regolith's abilities as a dragon's. Fire grows up with it, from
## the hatchling's sparks to the ember dragon's blaze (`_heat`).

## Golden fire, kept clear of red's hue.
const FIRE := ["E07A12", "FFAE42", "FFF2C8"]
const SPARK := Color(1.9, 1.15, 0.4)
const HORN := Color("E8D6B0")
const SCALE := Color("1E6E70")
const SCALE_EDGE := Color("FFD98A")
const SOIL := Color("5A4A3E")


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/regolith_dragonworks.gdshader")


## How much fire the form that `by` (a unit or anything with a team) wears has.
func _heat(by) -> float:
	var form := 3
	if is_instance_valid(by) and by.get("team") != null:
		form = SkinKit.form_of("regolith", by.team)
	return [0.6, 0.8, 1.0][form - 1]


func _embers(root: Node3D, count: int, at: Vector3, ring: float, opts := {}) -> void:
	AbilityFx.particles(root, {"tex": "spark", "col": SPARK, "size": 0.09, "amount": count, "life": 0.8, "ring": [ring * 0.4, ring],
		"dir": Vector3.UP, "spread": 45.0, "speed": 3.6, "gravity": Vector3(0, -3.5, 0), "pos": at, "once": true}.merged(opts, true))


## One dragon scale: a rounded shield with a keel, standing on its narrow end.
static func _scale_mesh() -> ArrayMesh:
	return RiseFx.cut("dragon_scale", PackedVector2Array([Vector2(-0.22, 0.0), Vector2(-0.5, 0.3), Vector2(-0.48, 0.62), Vector2(-0.28, 0.88),
		Vector2(0.0, 1.0), Vector2(0.28, 0.88), Vector2(0.48, 0.62), Vector2(0.5, 0.3), Vector2(0.22, 0.0)]), 0.14, 0.4)


## A claw or horn: a hooked point one unit tall.
static func _claw_mesh() -> ArrayMesh:
	return RiseFx.cut("dragon_claw", PackedVector2Array([Vector2(-0.28, 0.0), Vector2(-0.24, 0.35), Vector2(-0.08, 0.7), Vector2(0.22, 1.0),
		Vector2(0.12, 0.62), Vector2(0.16, 0.3), Vector2(0.28, 0.0)]), 0.34, 0.15)


func _scales(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, _scale_mesh(), SCALE, SCALE_EDGE, pieces, life, 0.35, 0.72)


func _claws(root: Node3D, pieces: Array, life: float) -> void:
	RiseFx.up(root, _claw_mesh(), SOIL, HORN, pieces, life, 0.15)


## The burning line of claw `j` (0 to 2) on side `s` of Seismic Charge's ring,
## `n` points as shares of its radius. The same curves as gouge() in the shader.
func _gouge(j: int, s: float, n: int) -> Array:
	var x: float = [0.14, 0.33, 0.52][j]
	var mid: float = [-0.05, 0.0, 0.05][j]
	var tall: float = [0.54, 0.52, 0.36][j]
	var out := []
	for i in n:
		var v := lerpf(-0.8, 0.8, float(i) / (n - 1))
		out.append(Vector3(s * (x + 0.10 * (1.0 - v * v)), 0, mid + v * tall))
	return out


## Fire standing in all six gouges, `high` at its tallest. It runs down each
## one, and stays low toward the camera so it hides nobody.
func _burning_paws(r: float, wide: float, high: float, n: int, run: float) -> Array:
	var tongues := []
	for s: float in [1.0, -1.0]:
		for j in 3:
			var line := _gouge(j, s, n)
			for i in n:
				var at: Vector3 = line[i]
				var odd := RiseFx.odd(i * 7 + j * 3 + int(s))
				tongues.append([at * r, wide * (0.8 + 0.4 * odd), high * (0.6 + 0.5 * odd) * clampf(0.75 - at.z, 0.35, 1.1), run * i / n])
	return tongues


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"ram_track":
			# It digs its claws in and kicks off.
			_dust(root, PuffFx.ring(8, 0.6 * sc, 0.9, 2.8, 0.7), 0.6, 0.45)
			_throw(root, 5, Vector3(0, 0.2, 0))
		"charge_pit":
			_dust(root, PuffFx.ring(6, 0.5 * sc, 0.7, 1.5, 0.5), 0.5, 0.45)
		"ore_plate":
			_embers(root, 14, Vector3(0, 0.3, 0), 0.8 * sc)
		"bore_hole":
			# One beat of the wings and it is off the floor.
			_dust(root, PuffFx.ring(16, 0.7 * sc, 1.1, 5.0, 0.6), 0.75, 0.5)
			_throw(root, 7, Vector3(0, 0.3, 0))
		_:
			_scales(root, RiseFx.ring(8, 0.8 * sc, Vector3(0.36, 0.5, 0.36) * sc, 0.35), 0.8)
			_embers(root, 12, Vector3(0, 0.3, 0), 0.8 * sc)


func acted(_ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	var sc := AbilityFx._scale(u)
	var hot := _heat(u)
	match rec.ground:
		"ram_track":
			FlameFx.light(root, FIRE, FlameFx.ring(5, 0.5 * sc, 0.7 * hot, 1.1 * sc * hot), 0.45)
		"bore_hole":
			FlameFx.light(root, FIRE, FlameFx.ring(9, 0.7 * sc, 0.75 * hot, 1.6 * sc * hot), 0.55)


## Both front feet come down: the claw marks light up and smoulder.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	if rec.ground != "charge_pit":
		return
	var r: float = area.radius
	FlameFx.light(tel, FIRE, _burning_paws(r, 0.3, 0.45 * _heat(area), 5, area.delay * 0.6), area.delay + 0.15)
	_throw(tel, 14, Vector3(0, 0.05, 0), {"size": 0.1, "out": 0.6, "up": 3.0, "ring": r * 0.6, "life": area.delay + 0.25})


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	var hot := _heat(area)
	match rec.ground:
		"charge_pit":
			# Walls of fire rip up out of the gouges, claws of deck beside them.
			FlameFx.light(root, FIRE, _burning_paws(r, r * 0.24, r * 0.72 * hot, 7, 0.08), 0.75)
			_claws(root, _torn(r), 0.85)
			_dust(root, PuffFx.ring(14, r * 0.7, r * 0.45, r * 0.9, 1.2), 0.9, 0.4)
			_throw(root, 16, Vector3(0, 0.4, 0), {"out": r * 1.5, "up": 7.0, "size": 0.26, "ring": r * 0.35})
			_embers(root, 34, Vector3(0, 0.3, 0), r * 0.7, {"speed": 6.0, "life": 0.95})
		"bore_hole":
			_crash(root, r, hot)
		_:
			# The headbutt: a bow of horns shoved up, fire bursting past them.
			var bow := RiseFx.ring(9, r * 0.74, Vector3(r * 0.24, r * 0.46, r * 0.24), 0.65)
			_claws(root, bow, 0.75)
			FlameFx.light(root, FIRE, FlameFx.ring(10, r * 0.55, r * 0.42 * hot, r * 0.8 * hot), 0.55)
			_dust(root, PuffFx.ring(12, r * 0.6, r * 0.6, r * 1.6, 0.9), 0.8, 0.45)
			_throw(root, 8, Vector3(0, 0.3, 0), {"out": r * 2.0, "up": 4.5})
			_embers(root, 30, Vector3(0, 0.6, 0), r * 0.5, {"speed": 6.5, "spread": 70.0})


## Hooked claws of deck torn up along the outer gouges, points outward.
func _torn(r: float) -> Array:
	var out := []
	for s: float in [1.0, -1.0]:
		var line := _gouge(2, s, 5)
		for i in 5:
			var at: Vector3 = line[i] * r + Vector3(s * r * 0.07, 0, 0)
			var big := r * (0.32 + 0.14 * RiseFx.odd(i * 3 + int(s))) * (1.0 if i < 3 else 0.7)
			var way := Basis(Vector3.UP, 0.0 if s > 0.0 else PI) * Basis(Vector3.BACK, -0.35)
			out.append([Transform3D(way * Basis.from_scale(Vector3(big * 0.6, big, big * 0.6)), at), 0.03 + 0.015 * i])
	return out


## Core Drill's landing: the bit goes in and fire winds out from it.
func _crash(root: Node3D, r: float, hot: float) -> void:
	var drill := _drill(1.0)
	root.add_child(drill)
	drill.scale = Vector3.ONE * r * 0.42
	drill.basis = Basis(Vector3.RIGHT, PI / 2.0).scaled(drill.scale)
	drill.position = Vector3(0, r * 0.75, -r * 0.16)
	var tw := drill.create_tween()
	tw.tween_property(drill, "position:y", r * 0.2, 0.12).set_ease(Tween.EASE_IN)
	tw.tween_property(drill, "position:y", -r * 0.05, 0.55)
	tw.tween_property(drill, "position:y", -r * 0.9, 0.25).set_ease(Tween.EASE_IN)
	var tongues := []
	var torn := []
	for i in 33:
		# Three arms winding outward.
		var u := (i / 3) / 10.0
		var a := TAU * (i % 3) / 3.0 + u * 1.9
		var here := Vector3(sin(a), 0, cos(a)) * r * (0.26 + 0.56 * u)
		var near := maxf(cos(a), 0.0)
		var big := (0.75 + 0.5 * RiseFx.odd(i)) * (1.0 - 0.5 * near)
		tongues.append([here, r * 0.24, r * (0.62 - 0.2 * u) * big * hot, 0.22 * u, (Vector3.UP + here.normalized() * 0.25).normalized()])
		if i % 3 == 0 or u > 0.75:
			var way := Basis(Vector3.UP, a - PI / 2.0) * Basis(Vector3.BACK, -0.5 * (1.0 - 0.8 * near))
			var tall := r * 0.3 * (0.8 + 0.5 * RiseFx.odd(i * 5)) * (1.0 - 0.3 * near)
			torn.append([Transform3D(way * Basis.from_scale(Vector3(tall * 0.6, tall, tall * 0.6)), here * 1.05), 0.2 * u])
	FlameFx.light(root, FIRE, tongues, 1.05)
	_claws(root, torn, 1.1)
	_dust(root, PuffFx.ring(16, r * 0.8, r * 0.36, r * 0.8, 1.2, 0.04), 1.0, 0.4)
	_throw(root, 18, Vector3(0, 0.4, 0), {"out": r * 1.3, "up": 7.5, "size": 0.3, "ring": r * 0.35})
	_embers(root, 48, Vector3(0, 0.3, 0), r * 0.7, {"speed": 7.5, "life": 1.1})


## Ore Plating: scales snap shut round the body, one row at a time, from the
## feet up, each with a spark. They stay above the team ring and
## open toward the camera, so the ring and the body show.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	for row in 3:
		var hinge := Node3D.new()
		root.add_child(hinge)
		var n: int = [13, 12, 10][row]
		var r: float = [0.8, 0.94, 0.88][row] * sc
		var size: float = [0.44, 0.52, 0.46][row] * sc
		var wait := 0.12 * row
		var pieces := []
		for i in n:
			var a := TAU * (i + 0.5 * (row % 2)) / n
			if cos(a) > [2.0, 0.6, 0.3][row]:
				continue
			var way := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.3 - 0.28 * row)
			pieces.append([Transform3D(way * Basis.from_scale(Vector3(size, size * 1.15, size)), Vector3(sin(a), 0, cos(a)) * r + Vector3(0, (0.26 + 0.38 * row) * sc, 0)), wait])
		_scales(hinge, pieces, maxf(life - wait, 0.3))
		hinge.scale = Vector3(1.3, 1.0, 1.3)
		var tw := hinge.create_tween()
		tw.tween_interval(wait + 0.05)
		tw.tween_property(hinge, "scale", Vector3.ONE, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(_embers.bind(root, 12, Vector3(0, (0.35 + 0.42 * row) * sc, 0), r, {"ring": [r * 0.95, r], "speed": 1.8, "life": 0.4}))


func help(root: Node3D, _rec: Dictionary, sc: float, _u, _src) -> bool:
	_embers(root, 12, Vector3(0, 0.3, 0), 0.85 * sc)
	return false


## Three claws across whoever it catches.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground in ["ram_track", "charge_pit", "bore_hole"]:
		var cuts := []
		for i in 3:
			var way := Basis(Vector3.RIGHT, 1.0) * Basis(Vector3.BACK, 0.7)
			cuts.append([Transform3D(way.scaled(Vector3.ONE * 0.85 * sc), Vector3(0.26 * (i - 1), 0.1 + 0.2 * (1 - i), 0.3) * sc), 0.03 * i, 1.0])
		SlashFx.cut(root, FIRE, 1.5, cuts, 0.32, {"body": 0.22})
		_throw(root, 5, Vector3.ZERO, {"size": 0.16, "up": 3.0, "deck": 0.05})


func dash(u, rec: Dictionary) -> bool:
	var sc := AbilityFx._scale(u)
	var deep: bool = rec.ground == "bore_hole"
	var hot := _heat(u)
	var lead := WakeFx.lead(u, (0.95 if deep else 0.8) * sc)
	if lead != null:
		# Fire streams back off the shoulders and folded wings.
		var tail := (2.8 if deep else 2.1) * sc * hot
		var tongues := []
		for i in (7 if deep else 5):
			var a := lerpf(-1.5, 1.5, i / (6.0 if deep else 4.0))
			var off := Vector3(sin(a), cos(a) * 0.7, 0)
			tongues.append([(off * 0.55 + Vector3(0, 0.05, -0.1)) * sc, 0.6 * sc, tail * (0.7 + 0.3 * RiseFx.odd(i)), -0.3, (Vector3.FORWARD + off * 0.12).normalized()])
		FlameFx.light(lead, FIRE, tongues, 60.0, Vector2.ZERO, false)
		AbilityFx.particles(lead, {"tex": "spark", "col": SPARK, "size": 0.09, "amount": 40 if deep else 26, "life": 0.7, "ring": [0.2 * sc, 0.6 * sc],
			"dir": Vector3(0, 0.6, -1), "spread": 35.0, "speed": 3.0, "gravity": Vector3(0, -1.5, 0), "world": true})
		if deep:
			_dive(lead, sc)
	WakeFx.behind(u, 0.9, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP)
		var s := 1.0 if n % 2 == 0 else -1.0
		var wide := 0.62 if deep else 0.34
		# Embers catch where it passed: two lines under the wings of the dive,
		# or the claws' furrows.
		var small := (0.75 if deep else 0.55) * hot
		FlameFx.light(root, FIRE, [[side * wide, 0.5 * small, 1.0 * small, 0.0], [-side * wide + way * 0.3, 0.45 * small, 0.8 * small, 0.05]], 0.6)
		_embers(root, 5, Vector3(0, 0.25, 0), wide + 0.2, {"speed": 1.6, "life": 0.9, "gravity": Vector3(0, 0.6, 0)})
		_dust(root, [[side * s * 0.4 + Vector3(0, 0.15, 0), side * s * 2.0 + Vector3.UP * 0.7, 0.85, 0.0]], 0.7, 0.35)
		if not deep and n % 2 == 0:
			_throw(root, 3, Vector3(0, 0.2, 0), {"size": 0.16, "up": 4.0, "out": 2.0}))
	return true


## The dive's nose: the drill with fire wound round it.
func _dive(lead: Node3D, sc: float) -> void:
	var drill := _drill(1.15 * sc)
	drill.position = Vector3(0, -0.1, 0.6) * sc
	lead.add_child(drill)
	var twist := Node3D.new()
	twist.position = drill.position
	lead.add_child(twist)
	# Coils climb Y; tipped over, they run down the drill from point to collar.
	var coils := [RibbonFx.coil(0.15 * sc, 1.4, 0.0, 2.3 * sc, 0.0, 0.75 * sc), RibbonFx.coil(0.15 * sc, 1.4, 0.0, 2.3 * sc, PI, 0.75 * sc)]
	var wound := Node3D.new()
	wound.rotation.x = -PI / 2.0
	wound.position.z = 1.6 * sc
	twist.add_child(wound)
	RibbonFx.strands(wound, FIRE, coils, 0.2 * sc, 0.12, 60.0, 0.2)
	var tw := twist.create_tween().set_loops()
	tw.tween_property(twist, "rotation:z", TAU, 0.45).from(0.0)
