extends FxKit
## Null's effects: the void opened like a door, used like a blade, and shut.
## Event Void's charges and its closing horizon are in visuals/null_fx.gd.

## Behind the tear, its glow, its lip.
const VOID := ["05010C", "A62AE8", "FFD6FF"]
## Glow, body and heart of a line of void light.
const EDGE := ["6A1098", "C94AFF", "FFECFF"]
const SHARD := Color("1C0A2E")
const LIT := Color("C14AFF")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/null.gdshader")
	grounds = ["void_reset", "blink_door", "void_edge", "void_cut", "event_void"]


## Splinters of dark, lit at the tips.
static func shards(root: Node3D, count: int, r: float, size: Vector3, lean: float, life: float, delay := 0.0) -> void:
	RiseFx.up(root, RiseFx.crystal(), SHARD, LIT, RiseFx.ring(count, r, size, lean, delay, 0.6), life, 1.1, 0.72)


## A door cut in the air, `sc` big: the way in and the way out.
static func door(root: Node3D, sc: float, life := 0.6) -> void:
	RiftFx.open(root, VOID, [[Vector3(0, -0.05, -0.12), 0.95 * sc, Vector3(0.12, 2.7, 0) * sc, 0.0]], life, {"rag": 0.7, "stars": 0.35})
	RiftFx.open(root, VOID, [[Vector3(-0.55, 0.3, -0.2) * sc, 0.2 * sc, Vector3(-0.15, 1.5, 0) * sc, 0.05], [Vector3(0.6, 0.45, -0.25) * sc, 0.17 * sc, Vector3(0.2, 1.2, 0) * sc, 0.08]], life * 0.8, {"stars": 0.0})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"blink_door":
			door(root, sc)
			shards(root, 6, 0.6 * sc, Vector3(0.16, 0.6, 0.16) * sc, 0.6, 0.5)
		"void_edge":
			# The blade is drawn out of the dark: a full turn of black light.
			StrokeFx.sweep(root, EDGE, 4.6, 0.42, [[StrokeFx.at(Vector3(0, 0.75, 0) * sc, 1.35 * sc, 0.4, 0.16), 0.0], [StrokeFx.at(Vector3(0, 1.25, 0) * sc, 1.0 * sc, 2.6, -0.2, true), 0.07]], 0.5, {"cover": 0.8})
			RiftFx.open(root, VOID, RiftFx.ring(6, 0.8 * sc, 0.24 * sc, 1.15 * sc, 0.5, 0.05), 0.6, {"stars": 0.0})
		"void_cut":
			StrokeFx.sweep(root, EDGE, 3.0, 0.4, [[StrokeFx.at(Vector3(0, 1.1, 0) * sc, 0.95 * sc, 0.0, 0.35), 0.0]], 0.35, {"cover": 0.8})
		"event_void":
			shards(root, 9, 0.85 * sc, Vector3(0.2, 0.85, 0.2) * sc, 0.55, 0.6)
			RiftFx.open(root, VOID, RiftFx.ring(6, 1.0 * sc, 0.26 * sc, 1.5 * sc, 0.55), 0.6, {"stars": 0.0})
		_:
			# Reset: what was spent falls back in, and time folds after it.
			var hoops := []
			for i in 4:
				hoops.append([Transform3D(Basis.from_scale(Vector3(1.25, 1, 1.25) * sc), Vector3(0, 0.3 + 0.5 * i, 0) * sc), 0.07 * i, 0.17 * sc])
			StrandFx.up(root, StrandFx.arc(4.4), EDGE, hoops, 0.55, {"swell": Vector2(1.25, 0.15), "spin": -9.0})
			shards(root, 8, 0.9 * sc, Vector3(0.18, 0.9, 0.18) * sc, -0.35, 0.75, 0.05)
			RiftFx.sun(root, VOID, [[Vector3(0, 2.7 * sc, -0.35), 0.8 * sc, Vector3.UP, 0.1]], 0.8, {"stars": 0.3})


func acted(ev: Dictionary, u, _root: Node3D, rec: Dictionary) -> void:
	if rec.ground != "blink_door":
		return
	var to := AbilityFx.blink_dest(ev, u.global_position)
	if not Game.viewer_sees_landing(u.team, to):
		return
	var out := AbilityFx.spawn_root(to, 1.0)
	if out == null:
		return
	var sc := AbilityFx._scale(u)
	door(out, sc, 0.7)
	shards(out, 9, 0.75 * sc, Vector3(0.18, 0.7, 0.18) * sc, 0.75, 0.6, 0.04)
	StrandFx.up(out, StrandFx.hoop(), EDGE, [[Transform3D(Basis.from_scale(Vector3(1.3, 1, 1.3) * sc), Vector3(0, 0.25, 0)), 0.0, 0.2]], 0.45, {"swell": Vector2(0.2, 1.0), "taper": 0.0, "wisp": 0.5})


## Blink's shield: splinters of the door close around the body.
func help(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> bool:
	if rec.ground != "blink_door":
		return false
	shards(root, 7, 0.85 * sc, Vector3(0.24, 0.95, 0.2) * sc, -0.12, 1.3)
	return true


## Void Edge ready: slits of dark follow the feet and one hangs off the blade.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	RiftFx.open(root, VOID, RiftFx.ring(6, 0.72 * sc, 0.2 * sc, 0.8 * sc, 0.2, 0.3), life, {"tongue": 1.0, "stars": 0.0, "rag": 0.9})
	StrandFx.up(root, StrandFx.arc(2.6), EDGE, [[Transform3D(Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3(0.85, 1, 0.85) * sc), Vector3(0, 1.0 * sc, 0)), 0.3, 0.15 * sc]], life, {"spin": 6.0})


## Void Edge's mark hangs over its target; when they fall, a door stands open
## on the spot until Null comes through it. A skin draws it all in its own way:
## hole(), cast() and shards of its own.
func moment(what: String, ev: Dictionary, u, target, root: Node3D, _rec: Dictionary) -> void:
	var life := maxf(float(ev.get("dur", 0.0)), 0.5)
	match what:
		"mark":
			var on := PilotFx.held(target, life) if target != null else null
			if on == null:
				return
			var sc := AbilityFx._scale(target)
			RiftFx.sun(on, hole(false), [[Vector3(0, 2.75 * sc, 0), 0.34 * sc, Vector3.UP, 0.0]], life, {"stars": 0.3})
			RiftFx.open(on, hole(false), [[Vector3(-0.42, 2.75, 0) * sc, 0.1 * sc, Vector3(0.84, 0, 0) * sc, 0.0]], life, {"stars": 0.0, "rag": 0.4})
		"door":
			RiftFx.open(root, hole(false), RiftFx.ring(7, 0.7, 0.24, 1.0, -0.3), life, {"stars": 0.3, "rag": 0.8})
			RiftFx.open(root, hole(false), [[Vector3(0, -0.05, 0), 0.5, Vector3(0.08, 1.7, 0), 0.1]], life, {"stars": 0.4, "rag": 0.7})
		"leave":
			cast(root, {"ground": "blink_door"}, 1.0)
		"follow":
			cast(root, {"ground": "blink_door"}, 1.0)
			cast(root, {"ground": "void_edge"}, 1.0)
			if AbilityFx._ok(u) and u.model != null:
				# Out of the door the way Blink comes out of one.
				u.model.cast_key = "Q"
				u.model.on_cast("blink")


func moment_life(what: String) -> float:
	return 3.5 if what == "door" else 2.0


func dash(u, rec: Dictionary) -> bool:
	if rec.ground != "event_void":
		return false
	var sc := AbilityFx._scale(u)
	TrackFx.dash(u, 0.85, func(root: Node3D, way: Vector3, n: int) -> void:
		var side := way.cross(Vector3.UP) * (0.2 if n % 2 == 0 else -0.2)
		RiftFx.open(root, VOID, [[side, 0.42 * sc, Vector3(0, 1.9, 0) * sc - way * 0.7, 0.0]], 0.5, {"stars": 0.3, "rag": 0.8}))
	return true


## Event Void's landing: the ground around it is pulled up into the hole that
## NullFx.land opens.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	shards(root, 12, r * 0.78, Vector3(0.24, 0.9, 0.24), -0.5, 0.6)
	RiftFx.open(root, VOID, RiftFx.ring(8, r * 0.95, 0.3, 1.35, -0.45), 0.6, {"stars": 0.3})


## Void Cut: a seam torn open along the middle of the strike, where the blade
## bites deepest, with black light sweeping out to its real reach.
func cone(cone, root: Node3D, _rec: Dictionary) -> bool:
	var long: float = cone.length
	var wide := deg_to_rad(float(cone.angle))
	var tears := []
	for i in 6:
		var z := long * (0.24 + 0.145 * i)
		tears.append([Vector3(0.07 if i % 2 == 0 else -0.07, -0.03, z), 0.34, Vector3(0.1 if i % 2 == 0 else -0.1, 1.15 + 0.13 * i, 0.25), 0.03 * i])
	RiftFx.open(root, VOID, tears, 0.65, {"rag": 0.8, "stars": 0.35})
	var waves := []
	for i in 3:
		waves.append([StrokeFx.at(Vector3(0, 0.35 + 0.25 * i, 0), long * (0.5 + 0.25 * i), 0.0, 0.0, i == 1), 0.04 * i])
	StrokeFx.sweep(root, EDGE, wide, 0.32, waves, 0.45, {"cover": 0.75})
	var row := []
	for i in 8:
		var a := wide * 0.45 * (1.0 if i % 2 == 0 else -1.0)
		var z := long * (0.4 + 0.07 * i)
		row.append([Transform3D(Basis(Vector3.BACK, -a * 1.2) * Basis.from_scale(Vector3(0.2, 0.55 + 0.05 * i, 0.2)), Vector3(sin(a) * z, 0, cos(a) * z)), 0.03 * i])
	RiseFx.up(root, RiseFx.crystal(), SHARD, LIT, row, 0.6, 1.1, 0.72)
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	match rec.ground:
		"void_edge":
			# The blade goes through and leaves the wound open behind it.
			var way := Vector3(2.0, 1.7, 0) * sc
			RiftFx.open(root, VOID, [[-way * 0.5 + Vector3(0, 0, 0.2), 0.5 * sc, way, 0.03]], 0.6, {"rag": 0.7, "stars": 0.4})
			StrokeFx.sweep(root, EDGE, 2.4, 0.5, [[StrokeFx.across(Vector3(0, 0, 0.1), 1.45 * sc, 2.4), 0.0]], 0.4, {"cover": 0.8})
			_splinters(root, 9, sc)
		"void_cut":
			RiftFx.open(root, VOID, [[Vector3(-0.15, -0.9, 0.15) * sc, 0.26 * sc, Vector3(0.3, 1.9, 0) * sc, 0.0]], 0.45, {"stars": 0.0})
		"blink_door", "event_void":
			var way := Vector3(-1.5, 1.5, 0) * sc
			RiftFx.open(root, VOID, [[-way * 0.5 + Vector3(0, 0, 0.2), 0.36 * sc, way, 0.0]], 0.5, {"rag": 0.7, "stars": 0.3})
			_splinters(root, 6, sc)


## What Event Void's tears look like (visuals/null_fx.gd): the void, its glow and
## its lip, `quick` for Quick Collapse. A skin's kit may answer with its own.
func hole(quick: bool) -> Array:
	return ["12030F", NullFx.QUICK_SPARK, NullFx.QUICK] if quick else VOID


func _splinters(root: Node3D, count: int, sc: float) -> void:
	TossFx.fling(root, TossFx.shard(), SHARD, LIT, count, Vector3.ZERO, {"size": 0.3 * sc, "out": 3.6, "up": 3.4, "life": 0.7, "heat": 1.0, "metal": 0.1, "deck": -0.95 * sc})
