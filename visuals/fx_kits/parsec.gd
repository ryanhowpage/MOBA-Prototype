extends FxKit
## Parsec's effects: a jump drive bolted to a dive suit. Space folds violet
## in triangles, the jets burn gold, the springs steam, and he lands heavy.

## Halo, body and heart of folded space, and of his jets.
const WARP := ["4A1D9E", "A874FF", "F3EAFF"]
const JET := ["B5560A", "FFC042", "FFF4D0"]
const STEAM := [Color("6A6280"), Color("DCD4EE")]
const HATCH := Color("5A5474")
const DECK := Color("59637A")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/parsec.gdshader")
	grounds = ["ram", "provoke", "hop", "parsec_jump", "distance", "dash_guard"]


## The mark on his shield, standing up: two triangles that don't quite agree.
func _parallax() -> ArrayMesh:
	return StrandFx.sign_of("parsec_parallax", [Vector2(-0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.0, 0.92)])


## `count` triangles standing in a ring `r` wide, facing out, that spread as `swell` says.
func _signs(root: Node3D, count: int, r: float, size: float, life: float, swell: Vector2, delay := 0.0, colors := WARP) -> void:
	var parts := []
	for i in count:
		var a := TAU * i / count
		var way := Vector3(sin(a), 0, cos(a))
		var big := size * (1.0 - 0.3 * maxf(way.z, 0.0))
		parts.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * big), way * r + Vector3(0, 0.08, 0)), delay + 0.015 * i, 0.2 * size])
	StrandFx.up(root, _parallax(), colors, parts, life, {"swell": swell, "taper": 0.0, "beads": 3.0, "bead_speed": 2.0})


func _steam(root: Node3D, count: int, r: float, size: float, out: float, life := 0.9, up := 0.8) -> void:
	PuffFx.burst(root, STEAM[0], STEAM[1], PuffFx.ring(count, r, size, out, up), life, 0.5)


## Torn deck, thrown up around a landing.
func _torn(root: Node3D, count: int, r: float, size: Vector3, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.slab(), DECK, Color(WARP[1]), RiseFx.ring(count, r, size, 0.6, delay), life, 0.9, 0.8)


## The coils in his boots, letting go.
func _springs(root: Node3D, sc: float, tall: float, life: float) -> void:
	var coils := []
	for s in [-1.0, 1.0]:
		coils.append([Transform3D(Basis.from_scale(Vector3(0.24, tall, 0.24) * sc), Vector3(s * 0.24 * sc, 0.02, 0)), 0.0, 0.17])
	StrandFx.up(root, StrandFx.helix(4.0), JET, coils, life, {"swell": Vector2(0.35, 1.15), "taper": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"ram":
			_springs(root, sc, 0.9, 0.35)
			FlameFx.light(root, JET, FlameFx.ring(6, 0.5 * sc, 0.6 * sc, 1.0 * sc), 0.4)
			_steam(root, 10, 0.5 * sc, 0.9 * sc, 3.4)
		"provoke":
			# The shield comes down like a hatch.
			_signs(root, 3, 0.55 * sc, 1.7 * sc, 0.6, Vector2(0.45, 1.1))
			_steam(root, 8, 0.6 * sc, 0.8 * sc, 3.0)
		"hop":
			_springs(root, sc, 1.3, 0.45)
			_steam(root, 9, 0.35 * sc, 0.75 * sc, 2.8, 0.8, 0.4)
			FlameFx.light(root, JET, FlameFx.ring(4, 0.35 * sc, 0.55 * sc, 0.8 * sc), 0.35)
		"parsec_jump":
			# The drive winds up: space folds in around him, layer on layer.
			for i in 3:
				_signs(root, 3, 0.75 * sc, (2.3 - 0.5 * i) * sc, 0.8, Vector2(1.25, 0.6), 0.1 * i, WARP if i % 2 == 0 else JET)
			RayFx.light(root, WARP, [RayFx.column(Vector3.ZERO, 1.5 * sc, 10.0)], 0.8, {"flow": 10.0, "floor": 1.2 * sc})
			_springs(root, sc, 1.6, 0.7)
			_steam(root, 13, 0.8 * sc, 1.1 * sc, 4.0, 1.1)
		_:
			# Distance braces him: hatch plates slide up and hold a moment.
			RiseFx.up(root, RiseFx.plate(), HATCH, Color(WARP[1]), RiseFx.ring(6, 0.85 * sc, Vector3(0.62, 1.0, 0.6) * sc, -0.1), 0.8, 0.9, 0.85)
			_signs(root, 3, 0.95 * sc, 1.0 * sc, 0.6, Vector2(0.7, 1.05), 0.08)


## A Hop that bends Ram lights the jets again in midair, and one that drags a
## crowd along folds space around each of them. Drawn with cast(), so a skin
## shows them its own way.
func moment(what: String, _ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> void:
	var sc := AbilityFx._scale(target) if target != null else 1.0
	match what:
		"bend":
			cast(root, {"ground": "ram"}, sc)
		"drag":
			cast(root, {"ground": "provoke"}, 0.75 * sc)


## Provoke holds for three seconds: the hatch plates stay up around him.
func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "provoke":
		return
	var long := clampf(float(ev.get("dur", 3.0)), 0.8, 4.0)
	var on := PilotFx.held(u, long + 0.3)
	if on == null:
		return
	var sc := AbilityFx._scale(u)
	RiseFx.up(on, RiseFx.plate(), HATCH, Color(WARP[1]), RiseFx.ring(5, 0.95 * sc, Vector3(0.6, 0.85, 0.6) * sc, -0.12, 0.1), long, 0.9, 0.86)


## Ram: the shield pushes a prow of folded space ahead of it and the jets
## burn behind. Hop is only the jets and the springs.
func dash(u, rec: Dictionary) -> bool:
	var ram: bool = rec.ground == "ram"
	if not ram and rec.ground != "hop":
		return false
	var f := PilotFx.dash(u, 0.0)
	if f == null:
		return true
	var down := Vector3(0, -0.55 if not ram else -0.2, -1).normalized()
	var tongues := []
	for s in [-1.0, 1.0]:
		tongues.append([Vector3(s * 0.22, 1.05, -0.25), 0.7, 2.1 if ram else 1.4, 0.0, down])
		tongues.append([Vector3(s * 0.22, 1.05, -0.25), 0.4, 1.3 if ram else 0.9, 0.0, (down + Vector3(s * 0.25, 0, 0)).normalized()])
	FlameFx.light(f, JET, tongues, 60.0)
	if ram:
		var prow := []
		for i in 3:
			# Laid back, so it reads as an arrow from above.
			prow.append([Transform3D(Basis(Vector3.RIGHT, 1.05) * Basis.from_scale(Vector3.ONE * (1.1 + 0.5 * i)), Vector3(0, 1.0 - 0.12 * i, 0.75 - 0.45 * i)), 0.0, 0.22])
		StrandFx.up(f, _parallax(), WARP, prow, 60.0, {"taper": 0.0, "beads": 3.0, "bead_speed": 4.0})
		var edge := []
		for s in [-1.0, 1.0]:
			for i in 3:
				edge.append([Vector3(s * 0.12, 0.35 + 0.55 * i, 1.35), Vector3(s * (0.95 - 0.2 * i), 0, -2.6), 0.5 - 0.08 * i, 0.0])
		RayFx.light(f, WARP, edge, 60.0, {"flow": 13.0, "foot": 0.05, "tip": 0.7, "taper": 0.6})
	else:
		var hoops := []
		for i in 3:
			hoops.append([Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.5 + 0.2 * i, 1, 0.5 + 0.2 * i)), Vector3(0, 0.95, 0.5 - 0.35 * i)), 0.0, 0.17])
		StrandFx.up(f, StrandFx.hoop(), WARP, hoops, 60.0, {"taper": 0.0})
	PilotFx.path(f, 0.7, func(root: Node3D, _way: Vector3, n: int) -> void:
		PuffFx.burst(root, STEAM[0], STEAM[1], [[Vector3(0.25, 0.3, 0), Vector3(0.8, 0.5, -0.5), 0.9, 0.0], [Vector3(-0.25, 0.25, -0.2), Vector3(-0.8, 0.5, -0.4), 0.8, 0.03]], 0.85, 0.45)
		if ram:
			var rows := []
			for s in [-1.0, 1.0]:
				rows.append([Transform3D(Basis(Vector3.BACK, -s * 0.5) * Basis.from_scale(Vector3(0.45, 0.42 + 0.12 * RiseFx.odd(n), 0.45)), Vector3(s * 0.5, 0, 0)), 0.02])
			RiseFx.up(root, RiseFx.slab(), DECK, Color(WARP[1]), rows, 0.6, 0.9, 0.8), 1.1)
	return true


## The jump comes in: the sky opens over the spot and folds shut toward it.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	if rec.ground != "parsec_jump":
		return
	var r: float = area.radius
	var fall := maxf(area.delay, 0.2)
	var shaft := RayFx.light(tel, WARP, [RayFx.column(Vector3.ZERO, r * 0.55, 11.0)], 60.0, {"flow": -8.0, "floor": r * 0.45})
	shaft.power = 0.15
	shaft.create_tween().tween_property(shaft, "power", 1.1, fall).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	# Frames of folded space drop down the shaft, one after another.
	var frames := []
	for i in 5:
		var at := fall * 0.17 * i
		frames.append([Transform3D(Basis(Vector3.UP, 0.42 * i) * Basis.from_scale(Vector3(r, 1, r) * (0.72 - 0.07 * i)), Vector3(0, 7.0, 0)), at, 0.36])
	StrandFx.up(tel, _flat(), WARP, frames, fall * 0.42, {"taper": 0.0, "climb": -6.8 / (fall * 0.42), "swell": Vector2(1.25, 0.8), "spin": 1.2})
	# The rim lifts: triangles stand up all around, the last just before he lands.
	var parts := []
	for i in 10:
		var a := TAU * i / 10.0
		var way := Vector3(sin(a), 0, cos(a))
		parts.append([Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * (1.15 - 0.35 * maxf(way.z, 0.0))), way * r * 0.84 + Vector3(0, 0.06, 0)), fall * 0.07 * i, 0.2])
	StrandFx.up(tel, _parallax(), WARP, parts, fall * 1.6, {"taper": 0.0, "beads": 3.0, "bead_speed": 1.5})


static var _flat_mesh: ArrayMesh


## A triangle lying flat, one unit from its middle to each corner.
func _flat() -> ArrayMesh:
	if _flat_mesh == null:
		var pts := []
		for i in 3:
			var a := Vector3(sin(TAU * i / 3.0), 0, cos(TAU * i / 3.0))
			var b := Vector3(sin(TAU * (i + 1) / 3.0), 0, cos(TAU * (i + 1) / 3.0))
			for u in [0.03, 0.35, 0.65, 0.97]:
				pts.append(a.lerp(b, u))
		pts.append(pts[0])
		_flat_mesh = StrandFx.strip(pts)
	return _flat_mesh


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	match rec.ground:
		"provoke":
			# Every enemy in reach hears it: the sign rolls out and turns to them.
			_signs(root, 9, r * 0.42, r * 0.44, 0.7, Vector2(0.45, 1.75))
			_torn(root, 9, r * 0.78, Vector3(0.45, 0.5, 0.45), 0.65, 0.08)
			_steam(root, 12, r * 0.45, r * 0.42, 4.2, 0.9)
		"parsec_jump":
			# He lands like a dropped anchor.
			RayFx.light(root, WARP, [RayFx.column(Vector3.ZERO, r * 0.6, 11.0)], 0.5, {"flow": 12.0, "floor": r * 0.5})
			FlameFx.light(root, JET, FlameFx.ring(9, r * 0.24, r * 0.3, r * 0.5), 0.7)
			FlameFx.light(root, WARP, FlameFx.ring(15, r * 0.66, r * 0.24, r * 0.32, 0.08), 0.75)
			_torn(root, 9, r * 0.36, Vector3(1.0, 1.25, 0.9), 1.1)
			_torn(root, 15, r * 0.74, Vector3(0.9, 0.95, 0.8), 1.0, 0.09)
			_signs(root, 9, r * 0.45, r * 0.3, 0.8, Vector2(0.4, 1.7), 0.03)
			TossFx.fling(root, TossFx.shard(), DECK, Color(WARP[1]), 22, Vector3(0, 0.3, 0), {"size": 0.42, "ring": r * 0.3, "out": 4.6, "up": 6.5, "life": 1.1, "heat": 0.5})
			PuffFx.burst(root, STEAM[0], STEAM[1], PuffFx.ring(16, r * 0.42, r * 0.36, 5.0, 0.9, 0.04), 1.15, 0.55)
		"ram":
			_signs(root, 5, r * 0.4, r * 0.7, 0.55, Vector2(0.5, 1.5))
			FlameFx.light(root, WARP, FlameFx.ring(8, r * 0.55, r * 0.45, r * 0.75), 0.5)
			_torn(root, 8, r * 0.7, Vector3(0.55, 0.75, 0.55), 0.75)
			TossFx.fling(root, TossFx.shard(), DECK, Color(WARP[1]), 12, Vector3(0, 0.3, 0), {"size": 0.3, "out": 3.6, "up": 4.6, "life": 0.85, "heat": 0.6})
			_steam(root, 9, r * 0.4, r * 0.55, 3.0)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	# The fold snaps shut on them.
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	_signs(feet, 3, 0.5 * sc, 1.5 * sc, 0.5, Vector2(1.3, 0.7), 0.0, WARP if rec.ground != "provoke" else JET)
	PilotFx.sparks(root, Color(WARP[1]), Vector3.ZERO, Vector3.ZERO, 12, 5.0)


## The brace is all on Parsec.
func struck(_ev: Dictionary, _u, _target, _root: Node3D, _rec: Dictionary) -> bool:
	return true
