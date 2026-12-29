extends "res://visuals/fx_kits/umbra.gd"
## The Count: his shadow is bats. A wing sweeps the snap and leaves claw
## marks, Totality bursts into bats that fly to every ally it covers, he
## crosses the gap as a flock, and Full Eclipse is a night under a blood moon
## with his castle standing around its edge.

## Body, second paint and light of the bats.
const BAT := ["1C0E1A", "6A1A44", "F0509A"]
const CLAW := ["7A0E42", "E03A86", "FFD2E6"]
const BLOOD := ["4A0628", "B01C62", "F07AB0"]
const WALL := "2A1A2C"
const EDGE := "4A3048"
const LAMP := "F05A9C"


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/umbra_the_count.gdshader")


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.key:
		"umbra:W":
			_shadow(root, PuffFx.ring(14, 0.9 * sc, 1.5, 5.0, 0.4), 0.7, 0.5)
			_burst(root, 16, 3.9, Vector3(0, 1.1, 0) * sc, 0.55)
			var hoops := [[Transform3D(Basis.from_scale(Vector3.ONE * 3.8), Vector3(0, 0.35, 0)), 0.0, 0.34]]
			StrandFx.up(root, StrandFx.hoop(), GOLD, hoops, 0.55, {"swell": Vector2(0.15, 1.0), "taper": 0.0, "wriggle": 0.03})
		"umbra:E":
			_shadow(root, PuffFx.ring(8, 0.55 * sc, 0.95 * sc, 1.2, 0.9), 0.75)
			_burst(root, 9, 2.0, Vector3(0, 1.0, 0) * sc, 0.5)
		"umbra:R":
			_shadow(root, PuffFx.ring(10, 0.7 * sc, 1.1 * sc, 3.2, 0.6), 0.8)
			FlockFx.circle(root, bat(), BAT, 12, 1.1 * sc, 2.0 * sc, 1.8 * sc, 0.6, 0.55, 0.9, {"flap": 0.9, "tail": 0.14, "thick": 0.05, "wide": Vector2(0.4, 1.7)})
		"umbra:Q":
			_shadow(root, PuffFx.ring(5, 0.45 * sc, 0.75 * sc, 1.4, 0.4), 0.5)
		_:
			# Penumbra: the shield gathers as bats that settle around him.
			_shadow(root, PuffFx.ring(8, 0.75 * sc, 0.8 * sc, 0.5, 0.5), 0.8)
			FlockFx.circle(root, bat(), BAT, 7, 0.95 * sc, 1.3 * sc, 1.1 * sc, 0.45, 0.6, 0.85, {"flap": 0.9, "tail": 0.12, "thick": 0.04, "wide": Vector2(1.8, 0.7)})


## Crescent Snap: a wing beats across it, and three claws open the air behind
## it. The longest reaches as far as the ability does.
func cone(strike, root: Node3D, _rec: Dictionary) -> bool:
	var reach: float = strike.length
	var wide := deg_to_rad(float(strike.angle)) * 1.05
	SlashFx.cut(root, CLAW, wide, [[SlashFx.at(0.75, reach * 0.98, 0.0, 0.05), 0.0, 1.0], [SlashFx.at(0.95, reach * 0.77, 0.0, 0.05), 0.035, 1.0], [SlashFx.at(1.15, reach * 0.56, 0.0, 0.05), 0.07, 1.0]],
		0.75, {"swell": Vector2(0.6, 1.0), "sweep": 0.14, "dark": 1.0, "body": 0.16})
	PropFx.play(root, _wing(), 1, 0.42, reach + 1.0, func(_i: int, t: float) -> Transform3D:
		var k := smoothstep(0.0, 0.2, t)
		var turn := lerpf(0.62, -0.62, k) * wide
		var fold := 1.0 - smoothstep(0.2, 0.42, t)
		return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.BACK, 0.35 * sin(t * 14.0)) * Basis.from_scale(Vector3(maxf(fold, 0.02), 1.0, 0.45 + 0.55 * fold) * reach * 0.86), Vector3(0, 0.95, 0)))
	var puffs := []
	for i in 9:
		var a := wide * (i / 8.0 - 0.5)
		var way := Vector3(sin(a), 0, cos(a))
		puffs.append([way * reach * 0.22 + Vector3(0, 0.45, 0), way * reach * 2.2, 0.9 + 0.4 * RiseFx.odd(i), 0.03])
	_shadow(root, puffs, 0.6, 0.5)
	return true


## Eclipse Step: there is nobody there, only the flock.
func dash(u, _rec: Dictionary) -> bool:
	var f := AbilityFx.Follow.new()
	f.target = u
	f.offset = Vector3(0, 0.15, 0)
	f.until_not_dashing = true
	f.face_motion = true
	f.max_time = 1.5
	f.linger = 0.5
	if not AbilityFx.spawn_into_world(f, u.global_position + f.offset):
		return true
	var seen := Seen.new()
	seen.unit = u
	f.add_child(seen)
	AbilityFx.particles(f, {"tex": "smoke", "col": Color(0.07, 0.02, 0.05, 0.85), "add": false, "pos": Vector3(0, 0.8, 0), "sphere": 0.5, "amount": 40, "life": 0.55,
		"speed": 0.5, "spread": 180.0, "size": 0.75, "grow": 1.5, "world": true})
	FlockFx.circle(f, bat(), BAT, 16, 0.85, 0.95, 1.5, 0.62, 0.42, 1.6, {"flap": 0.9, "tail": 0.16, "thick": 0.05, "wide": Vector2(1.0, 1.0)})
	return true


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if rec.key != "umbra:E":
		return
	# The flock comes up under them and he forms again out of it.
	var here := AbilityFx.spawn_root(Vector3(root.global_position.x, 0.0, root.global_position.z), 1.3)
	if here == null:
		return
	_shadow(here, PuffFx.ring(9, 0.6 * sc, 1.0 * sc, 2.4, 1.2), 0.8)
	var runs := []
	for i in 13:
		var a := TAU * (i + 0.5 * RiseFx.odd(i)) / 13.0
		var way := Vector3(cos(a), 0, sin(a))
		runs.append([way * 0.35 * sc, way * 1.5 * sc + Vector3(0, 0.6, 0) * sc, way * 0.8 * sc + Vector3(0, 3.2 + RiseFx.odd(i * 3), 0) * sc, 0.03 * RiseFx.odd(i * 5), 0.5 + 0.2 * RiseFx.odd(i * 7)])
	FlockFx.fly(here, bat(), BAT, runs, 0.62 * sc, {"flap": 0.9, "tail": 0.16, "thick": 0.06})
	_crown(here, 6, 0.55 * sc, 1.7 * sc, 0.45)


## Totality on each ally: bats carry it over from him and settle.
func help(root: Node3D, rec: Dictionary, sc: float, u, src) -> bool:
	if rec.key != "umbra:W":
		return false
	if rec.cue != "shielded":
		return true
	if AbilityFx.viewer_sees(src) and u != src:
		var from: Vector3 = src.global_position - root.global_position + Vector3(0, 1.1, 0)
		var side := from.cross(Vector3.UP).normalized()
		var runs := []
		for i in 5:
			runs.append([from, from * 0.5 + side * (i - 2.0) * 0.8 + Vector3(0, 1.0, 0), Vector3(0, 0.7 + 0.25 * i, 0) * sc, 0.04 * i, 0.34])
		FlockFx.fly(root, bat(), BAT, runs, 0.55, {"flap": 0.9, "tail": 0.2, "thick": 0.06})
	FlockFx.circle(root, bat(), BAT, 7, 0.9 * sc, 1.2 * sc, 1.3 * sc, 0.45, 0.6, 1.0, {"flap": 0.9, "tail": 0.12, "thick": 0.04, "wide": Vector2(1.5, 0.75), "delay": 0.25 if u != src else 0.0})
	_shadow(root, PuffFx.ring(7, 0.6 * sc, 0.8 * sc, 0.5, 1.5), 0.8)
	return true


## Full Eclipse: the castle stands around the edge, windows lit, under a blood
## moon. What is nearest the camera stays low, and all of it is inside the
## real edge.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var last := maxf(field.ability.duration, 0.3)
	var wall := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.top_radius = r * 0.93
	tube.bottom_radius = r * 0.93
	tube.height = 2.2
	tube.cap_top = false
	tube.cap_bottom = false
	tube.radial_segments = 64
	tube.rings = 1
	wall.mesh = tube
	wall.position.y = 1.1
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var veil := ShaderMaterial.new()
	veil.shader = preload("res://visuals/fx_kits/skins/umbra_the_count_veil.gdshader")
	wall.material_override = veil
	zone.add_child(wall)
	var tw := wall.create_tween()
	tw.tween_method(func(v: float) -> void: veil.set_shader_parameter("shown", v), 0.0, 1.0, 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(last - 0.8, 0.0))
	tw.tween_method(func(v: float) -> void: veil.set_shader_parameter("shown", v), 1.0, 0.0, 0.45)
	# Towers with stretches of wall between them, all the way around.
	var count := 14
	for kind in 3:
		var every := []
		for i in count:
			if kind == 2 or i % 2 == kind:
				every.append(i)
		PropFx.play(zone, [_tower(), _keep(), _curtain()][kind], every.size(), last, r + 4.0, func(k: int, t: float) -> Transform3D:
			var i: int = every[k]
			var a := TAU * (i + (0.5 if kind == 2 else 0.0)) / count
			var out := Vector3(sin(a), 0, cos(a))
			var low := 1.0 - 0.62 * smoothstep(-0.2, 0.8, cos(a))
			var up := PropFx.pop(t - 0.05 - 0.02 * absf(i - count * 0.5), last, 0.32, 0.4)
			var high := low * (0.85 + 0.35 * RiseFx.odd(i * 3 + kind)) * minf(up, 1.12)
			var wide := TAU * r * 0.90 / count
			return Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(wide * (1.02 if kind == 2 else 0.42), maxf(high, 0.001) * r * (0.13 if kind == 2 else 0.36), 0.3 if kind == 2 else 0.5)), out * r * 0.885), {"glow": 2.0, "rough": 0.8})
	var moon := OrbFx.hang(zone, OrbFx.SUN, BLOOD, [[Vector3.ZERO, 0.72, 0.0]], last, {"dawn": 0.3, "dusk": 0.5, "reach": 2.2, "boil": 0.15, "power": 0.75})
	moon.position = Vector3(0, 1.6, -r * 0.40)
	moon.create_tween().tween_property(moon, "position:y", 3.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_shadow(zone, PuffFx.disc(16, r * 0.8, 1.7, 0.5), minf(last, 1.6), 0.4)
	FlockFx.circle(zone, bat(), BAT, 9, r * 0.62, 3.0, 1.4, 0.6, 2.6, last, {"flap": 0.8, "tail": 0.1, "thick": 0.04, "wide": Vector2(0.6, 1.2)})


## Dark red mist at his feet instead of plain shadow, and no gold.
func idle(root: Node3D, _rec: Dictionary, champ) -> void:
	var sc: float = AbilityFx._scale(champ)
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(0.07, 0.015, 0.045, 0.5), "add": false, "ring": [0.35 * sc, 0.6 * sc], "pos": Vector3(0, 0.12, 0),
		"amount": 9, "life": 1.3, "speed": 0.25, "dir": Vector3.UP, "spread": 40.0, "size": 0.55 * sc, "grow": 1.4, "world": true})


## Bats thrown out all around, `r` far from `at`.
func _burst(root: Node3D, count: int, r: float, at: Vector3, size: float) -> void:
	var runs := []
	for i in count:
		var a := TAU * (i + 0.6 * RiseFx.odd(i)) / count
		var way := Vector3(cos(a), 0, sin(a))
		var far := r * (0.75 + 0.25 * RiseFx.odd(i * 3))
		runs.append([at, at + way.rotated(Vector3.UP, 0.7) * far * 0.6 + Vector3(0, 1.1, 0), way * far + Vector3(0, 0.9 + RiseFx.odd(i * 5), 0), 0.05 * RiseFx.odd(i * 7), 0.5 + 0.15 * RiseFx.odd(i * 9)])
	FlockFx.fly(root, bat(), BAT, runs, size, {"flap": 0.9, "tail": 0.18, "thick": 0.06})


# ----------------------------------------------------------------- shapes

## A bat one unit across, nose at +Z (see FlockFx for what the colors mean).
static func bat() -> ArrayMesh:
	return RiseFx._made("count_bat", func(st: SurfaceTool) -> void:
		var fur := Color(0, 0.25, 0)
		FlockFx._hull(st, [Vector2(0.02, -0.20), Vector2(0.085, -0.08), Vector2(0.10, 0.04), Vector2(0.065, 0.13), Vector2(0.09, 0.20), Vector2(0.0, 0.31)], [fur, fur, fur, fur, Color(0.25, 0.4, 0)], 1.0, 0.95)
		for s in [-1.0, 1.0]:
			# Ears and lit eyes.
			FlockFx._wing(st, [Vector3(0.02 * s, 0.05, 0.19), Vector3(0.05 * s, 0.22, 0.17), Vector3(0.10 * s, 0.05, 0.18), Vector3(0.06 * s, 0.03, 0.2)], Color(0, 0.5, 0))
			FlockFx._wing(st, [Vector3(0.025 * s, 0.05, 0.27), Vector3(0.07 * s, 0.075, 0.24), Vector3(0.075 * s, 0.045, 0.24), Vector3(0.03 * s, 0.03, 0.275)], Color(1, 0, 0))
			# Three fingers of wing, scalloped behind.
			var arm := Vector3(0.05 * s, 0.03, 0.12)
			var wrist := Vector3(0.24 * s, 0.05, 0.22)
			var tips := [Vector3(0.50 * s, 0.05, 0.10), Vector3(0.40 * s, 0.05, -0.14), Vector3(0.21 * s, 0.05, -0.20), Vector3(0.05 * s, 0.03, -0.10)]
			var dips := [Vector3(0.40 * s, 0.05, 0.02), Vector3(0.28 * s, 0.05, -0.07), Vector3(0.12 * s, 0.04, -0.07)]
			for i in 3:
				FlockFx._wing(st, [wrist if i < 2 else arm, tips[i], dips[i], tips[i + 1]], Color(0, 0.75, 1))
			FlockFx._wing(st, [arm, wrist, tips[2], tips[3]], Color(0, 0.6, 1))
			FlockFx._wing(st, [wrist, Vector3(0.25 * s, 0.055, 0.25), Vector3(0.51 * s, 0.055, 0.115), tips[0]], Color(0.35, 0, 1)))


## A great wing lying flat along +Z, one unit long, its leading edge at -X.
static func _wing() -> ArrayMesh:
	return PropFx.made("count_wing", func(st: SurfaceTool) -> void:
		var bone := PropFx.paint("2E1A2C")
		var skin := PropFx.paint("7A1448", 0.12)
		var skin2 := PropFx.paint("5A0E36", 0.08)
		var root := Vector3(0, 0, 0.02)
		var wrist := Vector3(-0.10, 0.05, 0.42)
		var tips := [Vector3(0.02, 0, 1.0), Vector3(0.26, -0.02, 0.88), Vector3(0.40, -0.03, 0.62), Vector3(0.38, -0.02, 0.30), Vector3(0.06, 0, 0.02)]
		var dips := [Vector3(0.10, 0.02, 0.84), Vector3(0.27, 0.01, 0.70), Vector3(0.32, 0.0, 0.44), Vector3(0.18, 0.0, 0.16)]
		for i in 4:
			var hub: Vector3 = wrist if i < 3 else root
			PropFx.face(st, [hub, tips[i], dips[i]], skin if i % 2 else skin2)
			PropFx.face(st, [hub, dips[i], tips[i + 1]], skin if i % 2 else skin2)
		PropFx.face(st, [root, wrist, tips[3]], skin)
		for b: Array in [[root, wrist, 0.03], [wrist, tips[0], 0.022], [wrist, tips[1], 0.016], [wrist, tips[2], 0.016], [wrist, tips[3], 0.016]]:
			var way: Vector3 = b[1] - b[0]
			var side := way.cross(Vector3.UP).normalized() * float(b[2])
			var up := Vector3(0, float(b[2]), 0)
			PropFx.face(st, [b[0] + side, b[0] + up, b[1] + up * 0.3, b[1] + side * 0.3], bone)
			PropFx.face(st, [b[0] + up, b[0] - side, b[1] - side * 0.3, b[1] + up * 0.3], bone))


## A thin tower with a pointed roof, one unit tall.
static func _tower() -> ArrayMesh:
	return PropFx.made("count_tower", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.30, 0), Vector3(0.62, 0.60, 0.62), PropFx.paint(WALL), 0.9)
		PropFx.box(st, Vector3(0, 0.62, 0), Vector3(0.78, 0.08, 0.78), PropFx.paint(EDGE))
		PropFx.box(st, Vector3(0, 0.83, 0), Vector3(0.74, 0.34, 0.74), PropFx.paint("5A1238"), 0.02)
		for z in [-1.0, 1.0]:
			PropFx.box(st, Vector3(0, 0.44, 0.30 * z), Vector3(0.16, 0.12, 0.04), PropFx.paint(LAMP, 1.0)))


## A broad keep: battlements and one round spire, one unit tall.
static func _keep() -> ArrayMesh:
	return PropFx.made("count_keep", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.24, 0), Vector3(1.2, 0.48, 0.7), PropFx.paint(WALL), 0.95)
		for x in [-0.48, -0.16, 0.16, 0.48]:
			PropFx.box(st, Vector3(x, 0.52, 0), Vector3(0.18, 0.09, 0.7), PropFx.paint(EDGE))
		PropFx.box(st, Vector3(0.24, 0.62, 0), Vector3(0.34, 0.26, 0.34), PropFx.paint(WALL))
		PropFx.box(st, Vector3(0.24, 0.87, 0), Vector3(0.46, 0.26, 0.46), PropFx.paint("5A1238"), 0.02)
		for z in [-1.0, 1.0]:
			for x in [-0.32, 0.0, 0.32]:
				PropFx.box(st, Vector3(x, 0.30, 0.34 * z), Vector3(0.12, 0.09, 0.04), PropFx.paint(LAMP, 1.0 if x != 0.0 else 0.3)))


## A stretch of wall with battlements, one unit wide and tall.
static func _curtain() -> ArrayMesh:
	return PropFx.made("count_curtain", func(st: SurfaceTool) -> void:
		PropFx.box(st, Vector3(0, 0.38, 0), Vector3(1.0, 0.76, 0.6), PropFx.paint(WALL))
		for i in 5:
			PropFx.box(st, Vector3(-0.4 + 0.2 * i, 0.88, 0), Vector3(0.11, 0.24, 0.6), PropFx.paint(EDGE)))
