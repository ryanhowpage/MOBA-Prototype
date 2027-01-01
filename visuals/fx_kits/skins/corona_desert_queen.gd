extends "res://visuals/fx_kits/corona.gd"
## Desert Queen: her star is a gold sun disc and her fire is sand and wide warm
## rays. The spot, the wait, the shield and every edge are the usual ones.

const CROWN := Vector3(0.64, 0, 0.44)  ## Where the dune closes over her headdress when she dies, on the model.
const Desert := preload("res://visuals/fx_kits/skins/desert.gd")
const SHINE := {"glow": 1.5, "metal": 0.3}


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.key:
		"corona:Q":
			Desert.puff(root, 8, 0.5 * sc, 0.8 * sc, 1.8, 0.7)
			Desert.grains(root, 22, 0.6 * sc, 3.0, 0.7)
		"corona:W":
			# She lifts the sun out of her hands.
			Desert.show(root, Desert.sun(), Vector3(0, 2.1, -0.5) * sc, 0.55 * sc, 0.5, 1.6, SHINE, 1.2 * sc)
			Desert.puff(root, 7, 0.5 * sc, 0.8 * sc, 1.6, 0.6)
		"corona:E":
			Desert.puff(root, 10, 0.9 * sc, 0.8 * sc, -0.8, 0.7)
		"corona:R":
			Desert.puff(root, 14, 0.7 * sc, 1.2 * sc, 3.4, 0.9)
			Desert.grains(root, 40, 0.9 * sc, 4.4, 0.9)
		_:
			Desert.fan(root, Vector3(0, 1.0 * sc, -0.2), 1.1 * sc, 8, 0.4)


func warn(area, tel: Node3D, rec: Dictionary) -> void:
	var r: float = area.radius
	var wait := maxf(area.delay, 0.05)
	if rec.key == "corona:W":
		_sundown(tel, r, wait)
	elif rec.key == "corona:R":
		_sunrise(tel, r, wait)


## Coronal Drop: the disc climbs, turns over and falls edge first on the spot,
## with sand pouring off it all the way.
func _sundown(tel: Node3D, r: float, wait: float) -> void:
	var from := Vector3(0, 3.4, -r * 0.5)
	var where := func(t: float) -> Vector3:
		var k := clampf(t / wait, 0.0, 1.0)
		return from + Vector3(0, 0.5 * sin(minf(k * 2.0, 1.0) * PI * 0.5), 0) if k < 0.5 else (from + Vector3(0, 0.5, 0)).lerp(Vector3(0, 0.5, 0), pow(k * 2.0 - 1.0, 3.0))
	PropFx.play(tel, Desert.sun(), 1, 60.0, 6.0, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / wait, 0.0, 1.0)
		var size := r * 0.52 * clampf(t / (wait * 0.35), 0.05, 1.0)
		return Transform3D(Basis(Vector3.RIGHT, -0.7 - 0.7 * k * k) * Basis(Vector3.BACK, 6.0 * k * k) * Basis.from_scale(Vector3.ONE * size), where.call(t)), SHINE)
	Desert.pour(tel, from + Vector3(0, 0.2, 0), r * 0.4, 40)
	RayFx.light(tel, Desert.SUN, [[Vector3(0, 0.1, 0), from, r * 0.7, wait * 0.25]], wait * 1.2, {"flow": -5.0, "taper": 0.2, "tip": 0.5, "foot": 0.3})


## Supernova, the whole wait long: her sun comes up behind her, bigger and
## bigger, while sand is drawn in along the deck. Behind and above, so she is
## never hidden.
func _sunrise(tel: Node3D, r: float, wait: float) -> void:
	PropFx.play(tel, Desert.sun(), 1, 60.0, 9.0, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / wait, 0.0, 1.0)
		var on := 1.0 - pow(1.0 - k, 2.0)
		return Transform3D(Basis(Vector3.RIGHT, -0.65) * Basis(Vector3.BACK, 1.2 * t) * Basis.from_scale(Vector3.ONE * (0.35 + 1.15 * on)), Vector3(0, 1.4 + 2.0 * on, -1.5)), SHINE)
	var rays := []
	var face := Basis(Vector3.RIGHT, -0.7)
	for i in 14:
		var way := face * Vector3(cos(TAU * i / 14.0), sin(TAU * i / 14.0), 0)
		rays.append([Vector3(0, 3.2, -1.6) + way * 1.3, way * (1.9 if i % 2 == 0 else 1.2), 0.42, wait * (0.35 + 0.03 * i)])
	RayFx.light(tel, Desert.SUN, rays, wait * 0.9, {"taper": 0.3, "tip": 0.8, "foot": 0.2})
	AbilityFx.particles(tel, {"tex": "dot", "col": Desert.GRAIN, "ring": [r * 0.6, r * 0.95], "ring_axis": Vector3.UP, "pos": Vector3(0, 0.25, 0),
		"amount": 60, "life": 0.6, "speed": 0.0, "radial": -14.0, "gravity": Vector3(0, 1.5, 0), "size": 0.10})
	Desert.puff(tel, 14, r * 0.85, 1.1, -2.6, wait, 0.0, 0.4)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	if rec.key == "corona:W":
		Desert.heaps(root, [[Vector3.ZERO, Vector3(r * 0.62, r * 0.55, r * 0.62), 0.0]] + Desert.ring_of(9, r * 0.70, Vector3(r * 0.30, r * 0.42, r * 0.30), 0.04), 0.85)
		Desert.stand(root, Desert.ray(), 9, r * 0.42, Vector3(0.75, r * 0.72, 0.75), 0.55, 0.55, 0.0, 0.0, SHINE)
		Desert.puff(root, 16, r * 0.45, 1.3, 3.2, 0.85)
		Desert.grains(root, 46, r * 0.5, 5.2, 0.9)
		Desert.fan(root, Vector3(0, 0.7, 0), r * 0.95, 10, 0.4)
		return
	if rec.key != "corona:R":
		return
	# Daybreak: rays as wide as doors, then a wall of sand running to the edge.
	var rays := []
	for i in 12:
		var a := TAU * (i + 0.5) / 12.0
		var way := Vector3(cos(a), 0.30 + 0.45 * maxf(-sin(a), 0.0), sin(a)).normalized()
		rays.append([Vector3(0, 0.9, 0) + way * 0.5, way * r * (0.88 if i % 2 == 0 else 0.7), 1.15, 0.015 * (i % 3)])
	RayFx.light(root, Desert.SUN, rays, 0.6, {"flow": 5.0, "foot": 0.3, "tip": 0.45, "taper": -0.4, "boil": 0.15})
	Desert.show(root, Desert.sun(), Vector3(0, 3.2, -1.5), r * 0.30, 0.55, 2.4, SHINE)
	Desert.heaps(root, Desert.ring_of(9, r * 0.36, Vector3(1.0, 0.9, 1.0), 0.03) + Desert.ring_of(16, r * 0.70, Vector3(1.15, 1.1, 1.15), 0.12), 1.0)
	Desert.puff(root, 24, r * 0.35, 2.0, 9.0, 1.1, 0.03, 0.42)
	StrokeFx.sweep(root, Desert.SUN, 5.8, 0.16, [[StrokeFx.at(Vector3(0, 0.5, 0), r * 0.95), 0.04], [StrokeFx.at(Vector3(0, 0.8, 0), r * 0.7, 2.6, 0.0, true), 0.10]], 0.55, {"cover": 0.6})
	Desert.grains(root, 80, r * 0.45, 6.5, 1.1)


## Sunspot: a sun laid out on the deck in standing gold rays, sand blowing off
## their points, for as long as the spot stays.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	Desert.stand(zone, Desert.ray(), 16, r * 0.80, Vector3(0.62, 0.62, 0.62), last, 0.85, 0.16, from, SHINE)
	PropFx.play(zone, Desert.sun(), 1, last + from, r + 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, 0.35 * t) * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3.ONE * maxf(r * 0.42 * PropFx.pop(t - from, last, 0.25, 0.25), 0.001)), Vector3(0, 0.10, 0)), SHINE)
	var rays := []
	var beat := 0
	while beat == 0 or beat * 0.30 < last - 0.4:
		var a := beat * 2.39996 + 0.6
		var here := Vector3(cos(a), 0, sin(a)) * r * (0.35 + 0.35 * RiseFx.odd(beat * 3))
		rays.append([here, Vector3(0, r * (0.85 - 0.35 * maxf(sin(a), 0.0)), 0), 0.55, from + beat * 0.30])
		beat += 1
	RayFx.light(zone, Desert.SUN, rays, 0.9, {"flow": 3.0, "taper": -0.3, "tip": 0.8, "foot": 0.1})
	AbilityFx.particles(zone, {"tex": "dot", "col": Desert.GRAIN, "ring": [r * 0.5, r * 0.9], "ring_axis": Vector3.UP, "pos": Vector3(0, 0.3, 0),
		"amount": 34, "life": 0.9, "speed": 1.3, "dir": Vector3(0.8, 0.7, 0), "spread": 25.0, "gravity": Vector3(0, -1.5, 0), "size": 0.08})


## Flux Shield: gold rays open round her feet like a lotus and bands of blown
## sand hold round her.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	Desert.stand(root, Desert.ray(), 12, 0.88 * sc, Vector3(0.85, 0.85, 0.85) * sc, life, 0.5, 0.12, 0.0, SHINE)
	var bands := []
	for i in 3:
		bands.append([Transform3D(Basis(Vector3.UP, TAU * i / 3.0) * Basis.from_scale(Vector3(1.12, 2.1, 1.12) * sc), Vector3(0, 0.05, 0)), 0.05 * i, 0.20])
	StrandFx.up(root, StrandFx.helix(0.8, 0.72), Desert.SUN, bands, life, {"spin": 2.2, "wisp": 0.5, "draw_time": 0.3})
	Desert.wheel(root, Desert.sun(), 4, 0.95 * sc, 2.25 * sc, 0.17 * sc, life, 1.3, SHINE)


func star(_rec: Dictionary) -> Array:
	return Desert.SUN


## Afterglow: a gold sun disc circles them while they glow.
func glow_look(root: Node3D, life: float, sc: float, _rec: Dictionary) -> void:
	PropFx.play(glow_seat(root, sc), Desert.sun(), 1, life, 4.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, t * 1.8) * Basis.from_scale(Vector3.ONE * maxf(0.34 * sc * PropFx.pop(t, life), 0.001)), Vector3.ZERO), SHINE)
	var bands := []
	for i in 2:
		bands.append([Transform3D(Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.78, 1.8, 0.78) * sc), Vector3(0, 0.05, 0)), 0.05 * i, 0.16])
	StrandFx.up(root, StrandFx.helix(0.8, 0.72), Desert.SUN, bands, life, {"spin": 2.0, "wisp": 0.5, "draw_time": 0.3})


## Flux Shield's flare: the lotus of rays snaps open and throws the sand off.
func flare_out(root: Node3D, _rec: Dictionary, r: float, strong: float) -> void:
	Desert.stand(root, Desert.ray(), 14, r * 0.72, Vector3(0.7, 0.7 + 0.5 * strong, 0.7), 0.55, 1.0, 0.0, 0.0, SHINE)
	Desert.puff(root, 14, r * 0.35, 1.1, 5.0, 0.6)
	Desert.grains(root, 26 + roundi(30 * strong), r * 0.35, 4.6, 0.7)
	StrandFx.up(root, StrandFx.hoop(), Desert.SUN, [[Transform3D(Basis.from_scale(Vector3.ONE * r * 0.96), Vector3(0, 0.2, 0)), 0.0, 0.32]], 0.5, {"swell": Vector2(0.2, 1.0), "taper": 0.0})


func hit(root: Node3D, rec: Dictionary, sc: float, u, _src) -> void:
	if rec.key != "corona:Q" and AbilityFx._ok(u):
		Desert.grains(root, 18, 0.35 * sc, 3.0, 0.6, Vector3.ZERO)
		Desert.fan(root, Vector3.ZERO, 0.9 * sc, 6, 0.3)


## Afterglow: a small sun comes up over whoever she seared.
func struck(_ev: Dictionary, _u, target, root: Node3D, _rec: Dictionary) -> bool:
	var sc: float = AbilityFx._scale(target)
	Desert.show(root, Desert.sun(), Vector3(0, 1.5, -0.35) * sc, 0.5 * sc, 0.5, 1.6, SHINE, 0.7 * sc)
	Desert.fan(root, Vector3(0, 1.9, -0.4) * sc, 1.25 * sc, 10, 0.42)
	Desert.grains(root, 16, 0.45 * sc, 2.6, 0.6)
	return true


## Basic attack: a small sun disc thrown spinning, on a ray of its own.
func bolt(node: Node3D, _rec: Dictionary, _u) -> void:
	PropFx.play(node, Desert.sun(), 1, 60.0, 1.5, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.5) * Basis(Vector3.BACK, t * 16.0) * Basis.from_scale(Vector3.ONE * 0.24), Vector3(0, 0, 0.12)), SHINE)
	HandShots.streak(node, Desert.SUN, 1.2, 0.3, Vector3(0, 0, 0.1))


func loose(f: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(f, Desert.SUN, 7, 0.45, 0.14, 0.2)
	HandShots.hoop(f, Desert.SUN, 0.32)


func landed(root: Node3D, _rec: Dictionary, _u) -> void:
	HandShots.burst(root, Desert.SUN, 8, 0.55, 0.15, 0.28, -0.6)
	PuffFx.burst(root, Desert.SAND[0], Desert.SAND[1], HandShots.puffs(5, 0.3, 1.4, 0.7), 0.45, 0.45)
	Desert.grains(root, 8, 0.12, 2.0, 0.45, Vector3.ZERO)


## The shrine has gone up with her: light through the open doors, and the sand
## it stood on runs out.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	RayFx.light(root, Desert.SUN, [RayFx.column(Vector3.ZERO, 2.0 * sc, 12.0)], 0.7, {"flow": -8.0, "floor": 1.5 * sc})
	Desert.fan(root, Vector3(0, 1.6, -0.2) * sc, 2.1 * sc, 12, 0.6, 0.22)
	Desert.heaps(root, [[Vector3.ZERO, Vector3(1.25, 0.45, 1.25) * sc, 0.0]], 1.3)
	Desert.puff(root, 12, 0.8 * sc, 1.0 * sc, 2.2, 0.9)
	AbilityFx.particles(root, {"tex": "dot", "col": Desert.GRAIN, "sphere": 0.7 * sc, "pos": Vector3(0, 3.2, 0), "amount": 50, "life": 1.0,
		"speed": 0.6, "dir": Vector3.DOWN, "spread": 40.0, "gravity": Vector3(0, -7, 0), "size": 0.08, "once": true})
	return true


## The model sinks her and closes a dune over her headdress. The last light goes
## down behind that dune, and then the wind takes it.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	Desert.puff(root, 8, 0.7 * sc, 0.8 * sc, 1.0, 1.0, 0.4, 0.4)
	var who := Desert.fallen(root)
	MomentKit.later(root, 1.2, func() -> void:
		var crown := Desert.lies(root, who, CROWN)
		PropFx.play(root, Desert.sun(), 1, 1.1, 4.0, func(_i: int, t: float) -> Transform3D:
			return Transform3D(Basis(Vector3.RIGHT, -0.65) * Basis.from_scale(Vector3.ONE * maxf(0.62 * sc * PropFx.pop(t, 1.1, 0.2, 0.3), 0.001)), crown + Vector3(0, 1.25 - 0.9 * smoothstep(0.2, 1.1, t), -0.7) * sc), SHINE)
		Desert.fan(root, crown + Vector3(0, 1.0, -0.8) * sc, 1.7 * sc, 12, 0.8))
	MomentKit.later(root, Desert.HIDES, func() -> void:
		var crown := Desert.lies(root, who, CROWN)
		Desert.heaps(root, [[crown, Vector3(1.0, 0.42, 0.9) * sc, 0.0]], 1.15)
		Desert.grains(root, 30, 0.6 * sc, 2.4, 0.9, crown + Vector3(0, 0.2, 0)))
	return true
