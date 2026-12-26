extends "res://visuals/fx_kits/sharkbite.gd"
## Deep King's effects (Sharkbite), which grow with him: a reef crew's clear
## water and black tipped fins, war sharks under banners, then an old sea with
## hulls broken in it. Presentation only.

const Water := preload("res://visuals/fx_kits/skins/deep_water.gd")
const Sea := preload("res://visuals/fx_kits/skins/sea.gd")
## Shallow blue, war blue, old green-blue: [deep, lit, foam].
const SEAS := [["1668A8", "5CC0F0", "FFFFFF"], ["1C3E80", "4C8CE0", "F4FAFF"], ["0E5868", "58B8C8", "F4FFFC"]]
const JAW := ["A86A10", "FFC458", "FFF8E0"]
const IVORY := Color("D8CCA8")
const IVORY_LIT := Color("FFFFF4")

## The form being drawn: the shared pieces below are not told.
var _now := 0


func _water() -> Array:
	return SEAS[_now].map(func(c: String) -> Color: return Color(c))


func _splash(root: Node3D, r: float, size: float, out: float, up: float, life := 0.85, drops := 14, delay := 0.0) -> void:
	Water.own(func() -> void:
		var sea := _water()
		PuffFx.burst(root, (sea[1] as Color).lerp(sea[2], 0.3), sea[2], PuffFx.ring(maxi(int(r * 8.0), 7), r, size, out, up, delay), life, 0.45, {"rise": -0.4, "drag": 2.4})
		if drops > 0:
			Sea.splash(root, sea, Vector3(0, 0.15, 0), size * 1.1, drops + 4 * _now, delay))


## Curling waves in place of the default's thin jets.
func _crown(root: Node3D, r: float, tall: float, life: float, count := 13, delay := 0.0) -> void:
	Water.own(func() -> void:
		var n := clampi(int(count * 0.5), 5, 10)
		Water.breakers(root, _water(), n, r * 0.9, maxf(r * 5.4 / n, 0.5), tall * 0.72, life + 0.15, delay)
		if delay <= 0.0:
			JetFx.burst(root, SEAS[_now], JetFx.ring(n, r * 0.8, 0.4 * minf(tall, 1.6), tall * 0.8, 0.0, 0.3), life))


func _jaws(root: Node3D, r: float, high: float, life: float, delay := 0.0, _colors := BITE, count := 9) -> void:
	Water.own(func() -> void:
		for row in 1 + int(_now > 1):
			# The old king has a second row behind the first.
			var far := r * (1.0 + 0.3 * row)
			var lower := []
			var upper := []
			for i in count:
				var a := TAU * (i + 0.5 + 0.5 * row) / count
				var way := Vector3(sin(a), 0, cos(a))
				var near := maxf(way.z, 0.0)
				var tooth := Vector3(r * 0.66, high * (0.58 - 0.26 * near), r * 0.62) * (1.0 - 0.25 * row)
				var lean := way.cross(Vector3.UP).normalized()
				lower.append([Transform3D(Basis(lean, 0.42) * Basis(Vector3.UP, a) * Basis.from_scale(tooth), way * far), delay + 0.02 * absf(i - count * 0.5) / count])
				if way.z < 0.75:
					upper.append([Transform3D(Basis(lean, -0.42) * Basis(Vector3.RIGHT, PI) * Basis(Vector3.UP, a) * Basis.from_scale(tooth), way * far * 0.95 + Vector3(0, high, 0)), delay + 0.03])
			RiseFx.up(root, _tooth(), IVORY, IVORY_LIT, lower, life, 0.15)
			RiseFx.up(root, _tooth(), IVORY, IVORY_LIT, upper, life, 0.15)
		Water.hoops(root, JAW, [[r * 1.12, 0.06, delay, 0.24], [r * 1.12, high, delay, 0.24]], life, Vector2(1.25, 0.9), {"wriggle": 0.06}))


## The crew itself, not just their fins.
func _circle(root: Node3D, r: float, tall: float, count: int, life: float, rate := 4.5) -> void:
	Water.own(func() -> void:
		var n := count + int(_now > 0)
		Water.pack(root, _now, n, r, 0.42 * tall + 0.15, tall * 1.25, life, rate / TAU)
		Water.hoops(root, SEAS[_now], [[r * 1.12, 0.09, 0.0, 0.2], [r * 0.8, 0.09, 0.08, 0.14]], life, Vector2(0.8, 1.05), {"spin": rate, "wisp": 0.5}))


func _banners(root: Node3D, count: int, r: float, size: float, life: float) -> void:
	var places := []
	for i in count:
		var a := TAU * (i + 0.5) / count + PI
		places.append([Transform3D(Basis(Vector3.UP, 0.35 * sin(a)) * Basis.from_scale(Vector3.ONE * size * (1.0 - 0.3 * maxf(cos(a), 0.0))), Vector3(sin(a) * r, 0, cos(a) * r)), 0.03 * i])
	Water.Finds.stand(root, Water.banner(), places, life, {"sway": 0.09})


func _wrecks(root: Node3D, count: int, r: float, size: float, life: float) -> void:
	for kind in 2:
		var places := []
		for i in range(kind, count, 2):
			var a := TAU * i / count + 0.3
			places.append([Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.25) * Basis.from_scale(Vector3.ONE * size * (1.0 - 0.4 * maxf(cos(a), 0.0))), Vector3(sin(a) * r, 0, cos(a) * r)), 0.03 * i])
		if not places.is_empty():
			Water.Finds.stand(root, Water.wreck(kind), places, life, {"sway": 0.03})


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	_now = Water.form(rec)
	super(root, rec, sc)
	SkinKit.painting = null
	var big: bool = rec.ground in ["surface", "dive", "deep_dive", "thrash", "blood_trail", "last_bite"]
	Sea.pool(root, _water(), (1.7 if big else 1.1) * sc, 0.9, {"thick": 0.5, "spread": 0.2})
	if rec.ground == "surface":
		Water.leap(root, _now, Vector3(-1.6, 0, 0.2) * sc, Vector3.RIGHT, 3.2 * sc, 1.6 * sc, 1.3 * sc, 0.75)
	if big and _now == 1:
		_banners(root, 4, 1.5 * sc, 1.7 * sc, 0.95)
	elif big and _now == 2:
		_wrecks(root, 6, 1.6 * sc, 1.35 * sc, 1.0)


func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	_now = Water.form(rec)
	super(ev, u, root, rec)
	SkinKit.painting = null
	if rec.ground == "circling" and _now > 0:
		_banners(root, 3, 1.0, 1.35, 0.8)
	elif rec.ground == "thrash":
		var r := float(ev.get("ar", 2.5))
		TideFx.wave(root, SEAS[_now], r * 0.3, r * 0.85, 0.7 + 0.2 * _now, 0.6, {"curl": 1.0, "swirl": 1.2})


## He skims over the water with one of the crew alongside.
func dash(u, rec: Dictionary) -> bool:
	if not rec.ground in ["fin_hop", "chomp", "javelin_pull"]:
		return false
	_now = Water.form(rec)
	var f := PilotFx.dash(u, 0.0)
	if f == null:
		return true
	var now := _now
	var sea := _water()
	Water.own(func() -> void:
		RayFx.light(f, SEAS[now], [[Vector3(0.18, 0.15, 0.3), Vector3(0.7, 0.35, -2.0), 0.5, 0.0], [Vector3(-0.18, 0.15, 0.3), Vector3(-0.7, 0.35, -2.0), 0.5, 0.0]], 60.0, {"flow": 11.0, "foot": 0.05, "tip": 0.75, "taper": -0.4, "boil": 1.5})
		PropFx.play(f, Water.shark(now), 1 + int(now > 0), 60.0, 3.0, func(i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, 0.25 * sin(t * 14.0 + i * 2.0)) * Basis.from_scale(Vector3.ONE * 0.95), Vector3(0.95 if i == 0 else -0.95, 0.35 + 0.1 * sin(t * 9.0 + i), -0.3))))
	PilotFx.path(f, 0.7, func(root: Node3D, way: Vector3, _n: int) -> void:
		Water.own(func() -> void:
			PuffFx.burst(root, sea[1], sea[2], [[Vector3(0.2, 0.15, 0), Vector3(1.5, 1.2, 0), 0.7, 0.0], [Vector3(-0.2, 0.15, 0), Vector3(-1.5, 1.2, 0), 0.7, 0.02]], 0.6, 0.45, {"rise": -0.4})
			for s: float in [-1.0, 1.0]:
				var w := Sea.curl(root, sea, 1.25, 0.34 + 0.08 * now)
				w.life = 0.45
				w.position.x = 0.42 * s
				w.rotation.y = PI * 0.5 * s - 0.35 * s
				w.create_tween().tween_property(w, "scale:y", 0.02, 0.4).set_ease(Tween.EASE_IN)), 1.0)
	return true


func head(node: Node3D, rec: Dictionary, w: float) -> void:
	_now = Water.form(rec)
	var trail: bool = rec.shape == "trail_javelin"
	Water.own(func() -> void:
		node.add_child(_javelin())
		var back := Vector3(0, 0, -1)
		var glow: Array = JAW if trail else SEAS[_now]
		RayFx.light(node, glow, [[Vector3(0, 0, 0.9), back * 3.2, maxf(w, 0.5) * 0.9, 0.0]], 60.0, {"flow": 11.0, "foot": 0.15, "tip": 0.7, "taper": 0.3})
		StrandFx.up(node, StrandFx.helix(2.0, 0.4), glow, [[Transform3D(Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(0.32, 2.6, 0.32)), Vector3(0, 0, 0.6)), 0.0, 0.16]], 60.0, {"spin": 14.0, "taper": 1.0})
		if _now > 0:
			# A sworn banner flies from it.
			var flag: ArrayMesh = Water.pennant("5A48C0", "F2C050") if _now == 1 else Water.pennant("E8DDB8", "3E8C88")
			PropFx.play(node, flag, 1, 60.0, 3.0, func(_i: int, t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.BACK, 0.5 * sin(t * 9.0)) * Basis.from_scale(Vector3(1.6, 1.8, 1.5)), Vector3(0, 0.05, 0.5)))
		if trail:
			Water.pack(node, _now, 2 + int(_now > 1), 0.7, 0.0, 0.75, 60.0, 1.4)
		var foam: Color = _water()[2]
		AbilityFx.particles(node, {"tex": "smoke", "col": Color(foam, 0.7), "add": false, "pos": back * 0.6, "sphere": 0.15, "amount": 24, "life": 0.45, "speed": 0.8, "spread": 180.0, "size": 0.22, "grow": 1.8, "world": true}))


## The harpoon he carries in this form.
func _javelin() -> Node3D:
	var now := _now
	var mesh := PropFx.made("deep_king_javelin%d" % now, func(st: SurfaceTool) -> void:
		var shaft := PropFx.paint(["9A6A38", "6A3E8A", "8A7048"][now])
		Water.Finds.tube(st, [Vector3(0, 0, -1.25), Vector3(0, 0, -1.1), Vector3(0, 0, 0.7)], [0.01, 0.04, 0.04], func(_v: float) -> Color: return shaft, 7)
		for z: float in [-0.9, -0.2, 0.55]:
			PropFx.box(st, Vector3(0, 0, z), Vector3(0.11, 0.11, 0.07), PropFx.paint(["F2DCA8", "F2C050", "E8B848"][now], 0.1))
		var pale: Callable = Water.Finds._blend(["E4D2A8", "E09A3C", "E4D2A8"][now], ["FFFDF0", "FFE6A0", "FFFFF4"][now], 0.35)
		Water.Finds.tube(st, [Vector3(0, 0, 0.62), Vector3(0, 0, 0.78), Vector3(0, 0, 1.0), Vector3(0, 0, 1.4)], [0.05, 0.17, 0.13, 0.005], pale, 7, 0.4)
		if now > 0:
			for s: float in [-1.0, 1.0]:
				Water.Finds.tube(st, [Vector3(0.05 * s, 0, 0.66), Vector3(0.24 * s, 0, 0.72), Vector3(0.28 * s, 0, 0.96)], [0.05, 0.045, 0.004], pale, 6))
	var out := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = PropFx.SHADER
	body.material_override = mat
	out.add_child(body)
	return out


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	_now = Water.form(rec)
	SkinKit.painting = null
	var feet := Node3D.new()
	feet.position.y = -1.0 * sc
	root.add_child(feet)
	_crown(feet, 0.45 * sc, 1.2 * sc, 0.45, 9)
	_splash(feet, 0.45 * sc, 0.7 * sc, 2.6, 0.9, 0.75, 8)
	if rec.ground in ["chomp", "last_bite", "blood_trail"]:
		var cuts := []
		for i in 4:
			cuts.append([Vector3((i - 1.5) * 0.24 - 0.12, 0.75, 0.25) * sc, Vector3(0.3, -1.4, 0.15) * sc, 0.2 * sc, 0.025 * i])
		RayFx.light(root, JAW, cuts, 0.4, {"flow": 12.0, "foot": 0.3, "tip": 0.4, "taper": 0.4})
	if _now > 1:
		Water.Deep.toss(root, Water.plank(false), 4, Vector3.ZERO, 2.4, 3.2, 0.5, 0.8)


func struck(ev: Dictionary, u, target, root: Node3D, rec: Dictionary) -> bool:
	_now = Water.form(rec)
	return super(ev, u, target, root, rec)


## The crew has closed over him and the water has turned (his own recall).
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_now = Water.form(rec)
	Sea.pool(root, _water(), 1.5 * sc, 1.7, {"thick": 0.7, "spread": 0.2})
	Sea.splash(root, _water(), Vector3(0, 0.9, 0) * sc, 0.6 * sc, 10)
	Water.hoops(root, SEAS[_now], [[1.4 * sc, 0.09, 0.0, 0.26], [1.0 * sc, 0.09, 0.12, 0.2]], 0.9, Vector2(1.0, 0.1), {"spin": 6.0})
	Sea.bubbles(root, _water()[2], 12, 0.6 * sc, 1.2 * sc, 1.0, 0.16)
	return true


## His knees hit at 0.77 s, he falls forward at 1.17 s and the crew comes under
## him (his own death). Once they have him, the water shuts over the place.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	_now = Water.form(rec)
	var now := _now
	var sea := _water()
	MomentKit.later(root, 0.3, func() -> void:
		Sea.pool(root, sea, 1.9 * sc, 2.5, {"thick": 0.6, "spread": 0.8}))
	Sea.splash(root, sea, Vector3(0, 0.2, 0), 0.6 * sc, 10, 0.77)
	Sea.splash(root, sea, Vector3(0, 0.2, 0), 0.9 * sc, 14 + 4 * now, 1.17)
	MomentKit.later(root, 1.56, func() -> void:
		Water.hoops(root, SEAS[now], [[1.5 * sc, 0.09, 0.0, 0.24], [1.1 * sc, 0.09, 0.14, 0.18]], 0.9, Vector2(1.0, 0.1), {"spin": 5.0})
		Sea.bubbles(root, sea[2], 14, 0.7 * sc, 1.2 * sc, 1.1, 0.18))
	return true
