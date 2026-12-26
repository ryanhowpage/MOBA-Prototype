extends FxKit
## Epoch's effects: solid clockwork in brass and ivory that climbs out of the
## deck, keeps time and comes apart. visuals/epoch_fx.gd times most of it.

## Halo, body and heart of the light off a clock face.
const FACE := ["0A6E84", "4DF3FF", "F2FFFF"]
const BRASS := Color("C9973E")
const DARK_BRASS := Color("5E431C")
const IVORY := Color("F4EBD0")
const GLASS := [Color("1C7F92"), Color("C9FBFF")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/epoch.gdshader")
	grounds = ["escapement", "wound_dial", "skipped_tick", "midnight_dial", "hour_struck"]


## Cogs standing up out of the deck.
func cogs(root: Node3D, count: int, r: float, size: float, life: float, lean := 0.35, delay := 0.0) -> void:
	RiseFx.up(root, cog(), DARK_BRASS, BRASS.lightened(0.15), RiseFx.ring(count, r, Vector3(size, size, size), lean, delay), life, 0.35)


## The twelve hours, coming up one after another over `secs`, clockwise from
## the far side.
func hours(root: Node3D, r: float, tall: float, secs: float, life: float) -> void:
	var out := []
	for i in 12:
		var a := TAU * i / 12.0
		var way := Vector3(sin(a), 0, -cos(a))
		var big := (1.25 if i % 3 == 0 else 0.85) * (1.0 - 0.35 * maxf(way.z, 0.0)) * tall
		var girth := (0.42 if i % 3 == 0 else 0.3) * tall
		out.append([Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(girth, big, girth)), way * r), secs * i / 12.0])
	RiseFx.up(root, hour(), BRASS, IVORY, out, life, 0.9, 0.8)


func hoops(root: Node3D, r: float, at: Array, wait: float, life: float, swell := Vector2(0.25, 1.0), width := 0.2) -> void:
	var rings := []
	for i in at.size():
		rings.append([Transform3D(Basis.from_scale(Vector3(r, 1, r)), Vector3(0, at[i], 0)), wait * i, width])
	StrandFx.up(root, StrandFx.hoop(), FACE, rings, life, {"swell": swell, "taper": 0.0})


func parts(root: Node3D, count: int, at: Vector3, size: float, out: float, up: float, delay := 0.0) -> void:
	TossFx.fling(root, cog(), BRASS, Color(FACE[1]), count, at, {"size": size, "out": out, "up": up, "life": 0.95, "heat": 0.35, "metal": 0.35, "delay": delay})


## For skins: what a clock striking rings with, over the target. True when it
## stands in for the bell.
func hour_strikes(_root: Node3D, _sc: float, _n: int) -> bool:
	return false


## For skins: what stays where she skipped from. True when it stands in for the
## glass.
func moment_skipped(_root: Node3D, _sc: float) -> bool:
	return false


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.ground:
		"wound_dial":
			hours(root, 0.85 * sc, 0.55 * sc, 0.2, 0.55)
			hoops(root, 0.95 * sc, [0.5], 0.0, 0.4)
		"skipped_tick":
			cogs(root, 6, 0.95 * sc, 0.62 * sc, 0.55, 0.45)
		"midnight_dial":
			hours(root, 1.25 * sc, 0.9 * sc, 0.8, 1.2)
		_:
			# The escapement lets go: cogs turn up and one tooth jumps.
			cogs(root, 5, 0.7 * sc, 0.55 * sc, 0.5)
			hoops(root, 1.0 * sc, [0.9, 1.2], 0.06, 0.4)
			parts(root, 4, Vector3(0, 0.6, -0.4) * sc, 0.2, 1.8, 3.6)


## Wind Up: the hours climb out around the rim while a real hand goes round
## and the key over the middle winds down.
func warn(area, tel: Node3D, _rec: Dictionary) -> void:
	var r: float = area.radius
	var wait: float = maxf(area.delay, 0.1)
	hours(tel, r * 0.74, 0.85, wait * 0.85, wait + 0.35)
	var arm := Node3D.new()
	arm.position = Vector3(0, 0.32, 0)
	tel.add_child(arm)
	solid_hand(arm, r * 0.66, 0.5)
	arm.create_tween().tween_property(arm, "rotation:y", -TAU, wait).from(0.0)
	var key := Node3D.new()
	tel.add_child(key)
	var brass := metal(BRASS)
	AbilityFx._mesh(key, AbilityFx._cyl(0.09, 0.9), brass, Vector3(0, 0.45, 0), Vector3.ZERO)
	AbilityFx._mesh(key, AbilityFx._cyl(0.17, 0.12), metal(DARK_BRASS), Vector3(0, 0.72, 0), Vector3.ZERO)
	for s in [-1.0, 1.0]:
		var loop := TorusMesh.new()
		loop.inner_radius = 0.13
		loop.outer_radius = 0.25
		loop.rings = 18
		loop.ring_segments = 8
		AbilityFx._mesh(key, loop, brass, Vector3(s * 0.23, 1.02, 0), Vector3(90, 0, 0))
	key.position.y = 1.5
	var tw := key.create_tween().set_parallel()
	tw.tween_property(key, "rotation:y", -TAU * 1.5, wait).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(key, "position:y", 0.0, wait).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## The spring lets go: the works burst up through the dial.
func land(area, root: Node3D, _rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	hours(root, r * 0.74, 0.85, 0.0, 0.7)
	cogs(root, 5, r * 0.3, r * 0.42, 0.95, 0.35)
	cogs(root, 9, r * 0.6, r * 0.27, 0.85, 0.5, 0.06)
	hoops(root, r * 0.85, [0.15, 0.6, 1.05], 0.07, 0.45, Vector2(0.15, 1.0), 0.3)
	RayFx.light(root, FACE, [[Vector3(0, 0.05, 0), Vector3(0, 3.6, 0), r * 0.5, 0.0]], 0.5, {"flow": -7.0, "tip": 0.75, "taper": 0.4, "floor": r * 0.4})
	parts(root, 14, Vector3(0, 0.5, 0), 0.3, 3.8, 5.2)


## Second Hand going in: a tick of light and loose teeth.
func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.ground != "escapement":
		return
	hoops(root, 1.0 * sc, [-0.3, 0.1], 0.06, 0.35)
	TossFx.fling(root, cog(), BRASS, Color(FACE[1]), 6, Vector3.ZERO, {"size": 0.22, "out": 2.8, "up": 3.4, "life": 0.7, "heat": 0.4, "metal": 0.35, "deck": -0.95 * sc})


static func metal(c: Color) -> StandardMaterial3D:
	var m := DarkRelay.hull_mat(c)
	m.roughness = 0.35
	m.metallic = 0.3
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.25
	return m


## A solid clock hand along -Z under `arm`, `long` m, with a glowing edge.
## `hub` sizes the brass it turns on.
static func solid_hand(arm: Node3D, long: float, wide := 1.0, hub := 1.0) -> void:
	var lay := Vector3(-90, 0, 0)
	var body := AbilityFx._mesh(arm, hand(), metal(IVORY), Vector3.ZERO, lay)
	body.scale = Vector3(wide * 0.9, long, wide * 0.9)
	var under := AbilityFx._mesh(arm, hand(), DarkRelay.glow_mat(SkinKit.toned(Color(FACE[1])), 1.8), Vector3(0, -0.05, 0.02), lay)
	under.scale = Vector3(wide * 1.25, long * 1.05, wide * 0.4)
	AbilityFx._mesh(arm, AbilityFx._cyl((0.13 * wide + 0.06) * hub, 0.14 * lerpf(hub, 1.0, 0.3)), metal(SkinKit.toned(BRASS)), Vector3.ZERO, Vector3.ZERO)


static var _made := {}


## A cog standing on its rim, one unit tall, facing +Z.
static func cog() -> ArrayMesh:
	if not _made.has("cog"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var teeth := 9
		var rim := []
		for i in teeth:
			for p in [[0.0, 0.37], [0.12, 0.5], [0.42, 0.5], [0.54, 0.37]]:
				var a: float = TAU * (i + p[0]) / teeth
				rim.append(Vector2(sin(a), cos(a)) * p[1] + Vector2(0, 0.5))
		var n := rim.size()
		for i in n:
			var a: Vector2 = rim[i]
			var b: Vector2 = rim[(i + 1) % n]
			var mid := Vector2(0, 0.5)
			var ia := mid + (a - mid).normalized() * 0.2
			var ib := mid + (b - mid).normalized() * 0.2
			for z in [0.08, -0.08]:
				# A dished web: the hub ring stands proud of the rim.
				var f := [Vector3(ia.x, ia.y, z * 0.4), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(ib.x, ib.y, z * 0.4)]
				var hub := [Vector3(0, 0.5, z * 1.8), Vector3(ia.x, ia.y, z * 0.4), Vector3(ib.x, ib.y, z * 0.4)]
				if z < 0.0:
					f.reverse()
					hub.reverse()
				RiseFx._face(st, f)
				RiseFx._face(st, hub)
			RiseFx._face(st, [Vector3(a.x, a.y, 0.08), Vector3(a.x, a.y, -0.08), Vector3(b.x, b.y, -0.08), Vector3(b.x, b.y, 0.08)])
		_made["cog"] = st.commit()
	return _made["cog"]


## An hour marker: a tapered baton with a cut point, one unit tall.
static func hour() -> ArrayMesh:
	if not _made.has("hour"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var foot := [Vector3(-0.34, 0, 0.3), Vector3(-0.34, 0, -0.3), Vector3(0.34, 0, -0.3), Vector3(0.34, 0, 0.3)]
		var neck := foot.map(func(v: Vector3) -> Vector3: return Vector3(v.x * 1.35, 0.78, v.z * 1.2))
		var tip := Vector3(0, 1.0, 0)
		for i in 4:
			var j := (i + 1) % 4
			RiseFx._face(st, [foot[j], neck[j], neck[i], foot[i]])
			RiseFx._face(st, [neck[j], tip, neck[i]])
		_made["hour"] = st.commit()
	return _made["hour"]


## A clock hand standing on its hub, one unit tall, ridged down the middle.
static func hand() -> ArrayMesh:
	if not _made.has("hand"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var side := [Vector2(0.0, -0.34), Vector2(0.13, -0.26), Vector2(0.05, -0.1), Vector2(0.085, 0.0), Vector2(0.05, 0.62),
			Vector2(0.15, 0.74), Vector2(0.0, 1.0)]
		for i in side.size() - 1:
			var a: Vector2 = side[i]
			var b: Vector2 = side[i + 1]
			for s in [1.0, -1.0]:
				for z in [0.07, -0.07]:
					var f := [Vector3(0, a.y, z), Vector3(0, b.y, z), Vector3(b.x * s, b.y, 0), Vector3(a.x * s, a.y, 0)]
					if s * z < 0.0:
						f.reverse()
					RiseFx._face(st, f)
		_made["hand"] = st.commit()
	return _made["hand"]


## Basic attack: the clock hand (visuals/epoch_fx.gd) leaves his fingers with
## a tick, and a sweep of light runs behind it.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	# The hand points along -Z, every other bolt along +Z.
	var behind := Node3D.new()
	behind.rotation.y = PI
	node.add_child(behind)
	HandShots.streak(behind, FACE, 0.9, 0.2, Vector3(0, 0, 0.05), 9.0)
	for i in 3:
		StrandFx.up(behind, StrandFx.line(), FACE, [[Transform3D(Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3(1, 0.26 - 0.05 * i, 1)), Vector3(0.13 - 0.025 * i, 0, -0.22 - 0.2 * i)), 0.0, 0.08]], HandShots.FLIGHT, {"taper": 0.0})


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.hoop(f, FACE, 0.28, 0.24)
	TossFx.fling(f, cog(), DARK_BRASS, BRASS, 2, Vector3.ZERO, {"size": 0.12, "aim": f.global_basis.z, "out": 1.2, "up": 1.6, "life": 0.45, "metal": 0.6})


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	# A dial flashes up, and a cog or two is knocked loose.
	var ticks := []
	for i in 12:
		var a := TAU * i / 12.0
		var way := Basis(Vector3.RIGHT, -0.6) * Vector3(cos(a), sin(a), 0)
		ticks.append([way * 0.34, way * (0.16 if i % 3 == 0 else 0.08), 0.09, 0.008 * i])
	RayFx.light(root, FACE, ticks, 0.28, {"foot": 0.1, "tip": 0.2, "boil": 0.0})
	TossFx.fling(root, cog(), DARK_BRASS, BRASS, 4, Vector3.ZERO, {"size": 0.16, "out": 2.0, "up": 2.6, "life": 0.55, "metal": 0.6})
