extends "res://visuals/fx_kits/gemini.gd"
## Salt And Pepper (Gemini): his usual moves in cream and pepper brown, with
## white grains for whatever Near does, black peppercorns for Far, and a small
## swirl of both where the two mix.

const SALT := ["A09684", "FFF6E2", "FFFFFF"]
const GROUND := ["4A3A2E", "C89A62", "FFE9C8"]
const SHOW := {"rough": 0.6, "glow": 1.5}


## One cube of salt, or one wrinkled peppercorn.
static func grain(pepper: bool) -> ArrayMesh:
	return PropFx.made("shaker_grain_%s" % pepper, func(st: SurfaceTool) -> void:
		if not pepper:
			PropFx.box(st, Vector3.ZERO, Vector3.ONE * 0.8, PropFx.paint("FFFFFF", 0.35))
			return
		PropFx.lathe(st, [[0.0, -0.5, PropFx.paint("1C1614")], [0.34, -0.36, PropFx.paint("3A2E28")], [0.5, -0.08, PropFx.paint("1C1614")], [0.44, 0.22, PropFx.paint("4E4036")], [0.2, 0.46, PropFx.paint("1C1614")], [0.0, 0.5, PropFx.paint("4E4036")]], 7))


## A shake of it from `at`; with `aim`, mostly that way.
func _shake(root: Node3D, pepper: bool, count: int, at: Vector3, out: float, up: float, life := 0.75, aim := Vector3.ZERO, delay := 0.0) -> void:
	var size := 0.15 if pepper else 0.10
	PropFx.play(root, grain(pepper), count, life + delay, 4.0, func(i: int, t: float) -> Transform3D:
		if t <= delay:
			return PropFx.GONE
		var x := PropFx.thrown(i, count, t - delay, at, out, up, size, life)
		x.origin += aim * (t - delay) * (1.4 + 1.6 * RiseFx.odd(i * 5))
		return x, SHOW)


## Both kinds going round each other, `r` wide, up and in.
func _swirl(root: Node3D, r: float, tall: float, life: float, delay := 0.0) -> void:
	for pepper in [false, true]:
		var size := 0.15 if pepper else 0.10
		PropFx.play(root, grain(pepper), 16, life + delay, r + tall + 1.0, func(i: int, t: float) -> Transform3D:
			var k := (t - delay - 0.012 * i) / (life - 0.2)
			if k <= 0.0 or k >= 1.0:
				return PropFx.GONE
			var a := (PI if pepper else 0.0) + k * 9.0 - 0.16 * i
			var wide := r * (0.35 + 0.65 * sin(PI * k))
			return Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), a * 3.0) * Basis.from_scale(Vector3.ONE * size * minf(minf(k, 1.0 - k) * 8.0, 1.0)), Vector3(cos(a) * wide, 0.15 + tall * k, sin(a) * wide)), SHOW)


## Every cast and event keeps his usual picture in the skin's tones; this only
## adds what comes out of the shakers.
func own(ev: Dictionary, u, _rec: Dictionary) -> bool:
	var t = ev.get("tgt")
	match str(ev.get("st", "")):
		"gemini:E":
			var on: Node3D = AbilityFx.attach_root(u, 1.0) if AbilityFx._ok(u) else null
			if on != null:
				_swirl(on, 0.95 * AbilityFx._scale(u), 1.5 * AbilityFx._scale(u), 0.85)
			return false
		"gemini:R":
			var root: Node3D = AbilityFx.spawn_root(u.global_position, 1.2) if AbilityFx._ok(u) else null
			if root != null:
				var sc := AbilityFx._scale(u)
				_shake(root, false, 16, Vector3(0.2, 1.2, 0) * sc, 2.6, 3.0, 0.95)
				_shake(root, true, 14, Vector3(-0.2, 1.2, 0) * sc, 2.6, 3.0, 0.95)
			return false
	match str(ev.get("pe", "")):
		"copilot", "handoff":
			var pepper := int(ev.get("n", 0)) == (0 if ev.pe == "copilot" else 1)
			var at: Node3D = AbilityFx.spawn_root(t.global_position, 1.0) if AbilityFx.viewer_sees(t) else null
			if at != null:
				_shake(at, pepper, 10, Vector3(0, 1.0, 0) * AbilityFx._scale(t), 2.0, 2.4)
				if ev.pe == "handoff":
					_swirl(at, 0.8 * AbilityFx._scale(t), 0.9, 0.7)
		"rejoin":
			var where: Vector3 = Vector3(float(ev.get("px", 0.0)), 0.0, float(ev.get("pz", 0.0))) if ev.has("px") else (u.global_position if AbilityFx._ok(u) else Vector3.INF)
			var mix: Node3D = AbilityFx.spawn_root(where, 1.2) if where != Vector3.INF else null
			if mix != null:
				_swirl(mix, 1.15, 1.5, 0.95)
	return false


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	super(root, rec, sc)
	if rec.key in ["gemini:Q", "gemini:W"]:
		_shake(root, false, 5, Vector3(0.15, 1.0, 0) * sc, 1.2, 1.8, 0.6)
		_shake(root, true, 5, Vector3(-0.15, 1.0, 0) * sc, 1.2, 1.8, 0.6)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	super(ev, u, root, rec)
	var way := AbilityFx.aim_dir(ev, u)
	var sc := AbilityFx._scale(u)
	if rec.key == "gemini:Q":
		if _is_far(u):
			_shake(root, true, 12, Vector3(0, 1.1, 0) * sc + way * 0.9, 0.9, 1.2, 0.6, way)
			return
		var ride := PilotFx.dash(u, sc)
		if ride != null:
			PilotFx.path(ride, 0.5, func(at: Node3D, _way: Vector3, _n: int) -> void:
				_shake(at, false, 5, Vector3(0, 0.9, 0) * sc, 1.0, 1.5, 0.65), 0.8)
	elif rec.key == "gemini:W":
		if _is_far(u):
			_shake(root, true, 14, Vector3(0, 0.4, 0) * sc, 1.4, 2.4, 0.75, way)
			return
		var on := AbilityFx.attach_root(u, 1.0)
		if on != null:
			_swirl(on, 1.05 * sc, 1.2 * sc, 0.9)


## Splitter's bolt with a cloud of peppercorns round it.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	super(node, rec, w)
	PropFx.play(node, grain(true), 9, HandShots.FLIGHT, 3.0, func(i: int, t: float) -> Transform3D:
		var a := t * 9.0 + TAU * i / 9.0
		return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3.ONE * 0.15), Vector3(cos(a) * w * 0.55, sin(a) * w * 0.55, 0.25 - 0.17 * i)), SHOW)


func hit(root: Node3D, rec: Dictionary, sc: float, u, src) -> void:
	super(root, rec, sc, u, src)
	if rec.key == "gemini:Q":
		_shake(root, AbilityFx._ok(src) and _is_far(src), 9, Vector3.ZERO, 2.0, 2.4, 0.7)
