extends FxKit
## Solstice's effects: the longest day and the longest night. Day is a boiling
## sun and its fire, Night a crescent moon with cold mist, and both together
## where the two meet.

## Outer light, body and heart of each.
const SUN := ["E07A08", "FFC436", "FFF7D8"]
const MOON := ["4A30C0", "9C82FF", "F2EDFF"]
const MIST := [Color("3A2A86"), Color("BFB2FF")]
const STONE := Color("3D2F8C")


func _init() -> void:
	shader = preload("res://visuals/fx_kits/solstice.gdshader")
	grounds = ["season", "sunbolt", "moonbolt", "eclipse_bolt", "noon", "moonrise", "twilight", "longest_day"]
	shapes = ["sun", "moon", "sun_and_moon"]


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	match rec.key:
		"solstice:Q", "solstice:W":
			# Both halves of the year wind up around her; acted() adds the one
			# she stands in.
			_wind(root, SUN, 0.0, 0.8 * sc, 1.5 * sc, 0.5)
			_wind(root, MOON, PI, 0.8 * sc, 1.5 * sc, 0.5)
		"solstice:E":
			# Half of the light she leaves behind is day and half is night.
			_halves(root, 0.75 * sc, 1.3 * sc, 0.5)
		"solstice:R":
			# The sun comes up on one side and the moon on the other.
			_rise(root, OrbFx.SUN, Vector3(-1.25, 1.75, -0.45) * sc, 0.42 * sc, 1.15)
			_rise(root, OrbFx.MOON, Vector3(1.25, 1.75, -0.45) * sc, 0.42 * sc, 1.15)
			_halves(root, 1.05 * sc, 1.9 * sc, 0.8)
			RayFx.light(root, SUN, [RayFx.column(Vector3(-1.25, 0, -0.45) * sc, 0.8 * sc, 9.0)], 0.7, {"flow": 5.0, "floor": 0.8 * sc})
			RayFx.light(root, MOON, [RayFx.column(Vector3(1.25, 0, -0.45) * sc, 0.8 * sc, 9.0)], 0.7, {"flow": 5.0, "floor": 0.8 * sc})
		_:
			# Season: the new stance comes up over her shoulder.
			match rec.get("cue", "day"):
				"dual":
					pass
				"night":
					_rise(root, OrbFx.MOON, Vector3(0.85, 1.95, -0.5) * sc, 0.34 * sc, 1.0)
					_mist(root, PuffFx.ring(7, 0.55 * sc, 0.75 * sc, 1.0, 0.5), 0.9, 0.4)
				_:
					_rise(root, OrbFx.SUN, Vector3(0.85, 1.95, -0.5) * sc, 0.34 * sc, 1.0)
					_fire(root, 6, 0.6 * sc, 0.6, 0.85 * sc, 0.55)


## Q and W, in the light of the stance she casts them in.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if not rec.key.begins_with("solstice:Q") and not rec.key.begins_with("solstice:W"):
		return
	var sc: float = AbilityFx._scale(u)
	var stance: String = u.stance_name() if u is Champion else "day"
	var noon: bool = rec.key.begins_with("solstice:W")
	if stance != "night":
		_fire(root, 6, 0.65 * sc, 0.75, 1.05 * sc, 0.45)
		if noon:
			RayFx.light(root, SUN, [RayFx.column(Vector3(0, 0, -0.3) * sc, 0.55 * sc, 8.0)], 0.45, {"flow": 6.0, "floor": 0.7 * sc})
	if stance != "day":
		_mist(root, PuffFx.ring(6, 0.5 * sc, 0.7 * sc, 1.6, 0.6), 0.7, 0.45)
		if noon:
			RayFx.light(root, MOON, [RayFx.column(Vector3(0.25 if stance == "dual" else 0.0, 0, -0.3) * sc, 0.55 * sc, 8.0)], 0.5, {"flow": 4.0, "floor": 0.7 * sc})


## Night Noon: the moon comes up over the spot and its light gathers.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	if rec.key != "solstice:W/night":
		return
	var r: float = area.radius
	var wait := maxf(area.delay, 0.05)
	var moon := OrbFx.hang(tel, OrbFx.MOON, MOON, [[Vector3.ZERO, r * 0.24, 0.0, 2.4]], 60.0, {"dawn": wait * 0.6})
	moon.position = Vector3(0, 1.6, -r * 0.45)
	moon.create_tween().tween_property(moon, "position:y", 3.3, wait).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	var beam := RayFx.light(tel, MOON, [[Vector3(0, 3.2, -r * 0.45), Vector3(0, -3.2, r * 0.45), r * 1.1, 0.0]], 60.0, {"flow": 1.5, "foot": 0.1, "tip": 0.9, "taper": 0.1})
	beam.power = 0.0
	beam.create_tween().tween_property(beam, "power", 0.6, wait).set_ease(Tween.EASE_IN)
	_mist(tel, PuffFx.disc(6, r * 0.6, 0.9, 0.4), wait + 0.3, 0.25)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	var r: float = area.radius
	if rec.key == "solstice:W/night":
		# Moonlight pins whoever it falls on: horns of moonstone close in and
		# stand for as long as the root.
		var held: float = area.ability.root_duration if area.ability != null and area.ability.root_duration > 0.0 else 1.0
		OrbFx.hang(root, OrbFx.MOON, MOON, [[Vector3(0, 3.3, -r * 0.45), r * 0.24, 0.0, 2.4]], 0.6, {"dawn": 0.01, "dusk": 0.4, "swell": Vector2(1.0, 1.35)})
		RayFx.light(root, MOON, [[Vector3(0, 3.2, -r * 0.45), Vector3(0, -3.2, r * 0.45), r * 1.25, 0.0]], 0.6, {"flow": 6.0, "foot": 0.1, "tip": 0.95, "taper": 0.1, "floor": r * 0.75})
		RiseFx.up(root, horn(), STONE, Color(MOON[1]), RiseFx.ring(7, r * 0.46, Vector3(0.95, 1.25, 0.95), 0.0, 0.0, 0.25), minf(held, 1.2), 1.0)
		RiseFx.up(root, horn(), STONE, Color(MOON[1]), RiseFx.ring(11, r * 0.78, Vector3(0.65, 0.7, 0.65), 0.0, 0.07, 0.4), minf(held, 1.2) * 0.8, 0.9)
		_mist(root, PuffFx.ring(12, r * 0.55, 1.0, 1.5, 0.5), 1.0, 0.45)
		return
	# Twilight: day breaks on one side of the landing and night falls on the other.
	_halves(root, r * 0.66, r * 0.72, 0.6)
	SlashFx.cut(root, SUN, 3.0, [[SlashFx.at(0.55, r * 0.98, -PI / 2.0, 0.12), 0.0, 1.0]], 0.5)
	SlashFx.cut(root, MOON, 3.0, [[SlashFx.at(0.55, r * 0.98, PI / 2.0, -0.12), 0.0, 1.0]], 0.5)


## Day Noon: the sun stands overhead and beats down for as long as it lasts.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	var up := Vector3(0, 3.5, -r * 0.42)
	var sun := OrbFx.hang(zone, OrbFx.SUN, SUN, [[Vector3.ZERO, r * 0.23, 0.0]], from + last, {"dawn": maxf(from, 0.1), "dusk": 0.4})
	sun.position = Vector3(0, 1.8, -r * 0.42)
	sun.create_tween().tween_property(sun, "position", up, maxf(from, 0.1)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	var glare := RayFx.light(zone, SUN, [[up, -up + Vector3(0, 0.05, 0), r * 1.5, from]], last, {"flow": 2.2, "foot": 0.12, "tip": 0.95, "taper": 0.05, "boil": 0.4})
	glare.power = 0.55
	# The deck burns at the rim, where it hides nobody.
	FlameFx.light(zone, SUN, FlameFx.ring(11, r * 0.72, 0.62, 0.8, from), last * 1.15)
	_embers(zone, SUN, r * 0.7, 18)


## Both halves of the year circle her.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	var spin := AbilityFx.Spin.new()
	spin.rate = 3.2
	spin.position = Vector3(0, 1.15 * sc, 0)
	root.add_child(spin)
	var far := 1.05 * sc
	OrbFx.hang(spin, OrbFx.SUN, SUN, [[Vector3(far, 0.15, 0), 0.2 * sc]], life, {"reach": 2.2})
	OrbFx.hang(spin, OrbFx.MOON, MOON, [[Vector3(-far, 0.15, 0), 0.2 * sc, 0.0, 2.4]], life, {"reach": 2.2})
	# Each drags a wake of its own light around her.
	var wake := Basis.from_scale(Vector3(far, 1, far))
	StrandFx.up(spin, StrandFx.arc(2.0), SUN, [[Transform3D(Basis(Vector3.UP, 0.62) * wake, Vector3(0, 0.15, 0)), 0.0, 0.34 * sc]], life, {"wisp": 0.6})
	StrandFx.up(spin, StrandFx.arc(2.0), MOON, [[Transform3D(Basis(Vector3.UP, 0.62 + PI) * wake, Vector3(0, 0.15, 0)), 0.0, 0.34 * sc]], life, {"wisp": 0.6})


## A small sun, the moon, or the sun half behind it, each trailing its light.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var back := Vector3.FORWARD
	if rec.shape != "moon":
		OrbFx.hang(node, OrbFx.SUN if rec.shape == "sun" else OrbFx.ECLIPSE, SUN, [[Vector3.ZERO, w * 0.5, 0.0, 0.8]], 60.0, {"dawn": 0.05, "boil": 2.2})
		FlameFx.light(node, SUN, [[Vector3.ZERO, w * 1.5, w * 3.6, 0.0, back], [Vector3(w * 0.25, 0.05, 0), w * 0.9, w * 2.4, 0.0, back],
			[Vector3(-w * 0.25, 0.05, 0), w * 0.9, w * 2.7, 0.0, back]], 60.0)
	if rec.shape != "sun":
		if rec.shape == "moon":
			OrbFx.hang(node, OrbFx.MOON, MOON, [[Vector3.ZERO, w * 0.55, 0.0, 0.5]], 60.0, {"dawn": 0.05})
		# Moonlight winds off behind it, with cold mist and stars.
		var fly := Basis(Vector3.RIGHT, -PI / 2.0)
		StrandFx.up(node, StrandFx.helix(1.6, 0.15), MOON, [[Transform3D(fly * Basis.from_scale(Vector3(w * 0.6, w * 4.2, w * 0.6)), Vector3.ZERO), 0.0, w * 0.4],
			[Transform3D(fly * Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(w * 0.6, w * 4.2, w * 0.6)), Vector3.ZERO), 0.0, w * 0.4]], 60.0, {"spin": 9.0, "wisp": 0.4})
		AbilityFx.particles(node, {"tex": "smoke", "col": Color(0.55, 0.45, 1.0, 0.45), "sphere": w * 0.3, "amount": 22, "life": 0.6,
			"speed": 0.3, "spread": 180.0, "size": 0.45, "grow": 1.7, "world": true})
		AbilityFx.particles(node, {"tex": "star", "col": Color(1.4, 1.3, 1.9, 1.0), "sphere": w * 0.4, "amount": 14, "life": 0.7,
			"speed": 0.4, "spread": 180.0, "size": 0.14, "world": true})


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	var feet := Vector3(root.global_position.x, 0.0, root.global_position.z)
	match rec.key:
		"solstice:Q", "solstice:Q/dual", "solstice:Q/night":
			var here := AbilityFx.spawn_root(feet, 1.2)
			if here == null:
				return
			if rec.key != "solstice:Q/night":
				_fire(here, 6, 0.5 * sc, 0.8, 1.4 * sc, 0.45)
			if rec.key != "solstice:Q":
				_mist(here, PuffFx.ring(7, 0.45 * sc, 0.75 * sc, 1.3, 0.8), 0.8, 0.45)
				RiseFx.up(here, horn(), STONE, Color(MOON[1]), RiseFx.ring(5, 0.62 * sc, Vector3(0.36, 0.5, 0.36) * sc, 0.0), 0.6, 0.5)


# ----------------------------------------------------------------- pieces

func _fire(root: Node3D, count: int, r: float, wide: float, tall: float, life: float) -> void:
	FlameFx.light(root, SUN, FlameFx.ring(count, r, wide, tall), life)


func _mist(root: Node3D, puffs: Array, life: float, thick: float) -> void:
	PuffFx.burst(root, MIST[0], MIST[1], puffs, life, thick, {"glow": 0.35, "rise": 0.35, "dense": 0.2})


## A ribbon of light winding up around the body.
func _wind(root: Node3D, colors: Array, turn: float, r: float, tall: float, life: float) -> void:
	StrandFx.up(root, StrandFx.helix(0.9, 0.6), colors, [[Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(r, tall, r)), Vector3(0, 0.1, 0)), 0.0, 0.3]],
		life, {"spin": 5.0, "wisp": 0.3})


## Fire on one side (toward -X) and cold mist on the other, in one ring.
func _halves(root: Node3D, r: float, tall: float, life: float) -> void:
	var day := []
	for f: Array in FlameFx.ring(14, r, 0.85, tall):
		if f[0].x < 0.0:
			day.append(f)
	FlameFx.light(root, SUN, day, life)
	var night := []
	for p: Array in PuffFx.ring(14, r, 0.95, 0.7, 1.4):
		if p[0].x > 0.0:
			night.append(p)
	_mist(root, night, life * 1.3, 0.55)
	var lines := []
	for i in 5:
		var a := -PI / 2.0 + PI * (i + 0.5) / 5.0
		lines.append([Transform3D(Basis.from_scale(Vector3(1, tall * (0.75 + 0.5 * RiseFx.odd(i * 3)) * (1.0 - 0.35 * maxf(sin(a), 0.0)), 1)), Vector3(cos(a), 0, sin(a)) * r), 0.03 * i, 0.3])
	StrandFx.up(root, StrandFx.line(), MOON, lines, life, {"climb": 0.8, "wriggle": 0.1})


## Brings one body up from the deck to `to`, where it hangs until it fades.
func _rise(root: Node3D, kind: int, to: Vector3, size: float, life: float) -> void:
	var orb := OrbFx.hang(root, kind, MOON if kind == OrbFx.MOON else SUN, [[Vector3.ZERO, size, 0.0, 2.4 if to.x > 0.0 else 0.7]], life, {"dawn": 0.12, "dusk": 0.35})
	orb.position = Vector3(to.x, 0.3, to.z)
	orb.create_tween().tween_property(orb, "position", to, minf(0.45, life * 0.5)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _embers(root: Node3D, colors: Array, r: float, count: int) -> void:
	var c := Color(colors[1])
	AbilityFx.particles(root, {"tex": "dot", "col": Color(c.r * 1.5, c.g * 1.5, c.b * 1.5, 1.0), "ring": [r * 0.3, r], "amount": count, "life": 1.0,
		"speed": 0.9, "dir": Vector3.UP, "spread": 18.0, "size": 0.09})


## A horn of moonstone one unit tall: it stands on the deck and curls in over
## whoever is in the middle (toward -Z, as RiseFx.ring places it).
static func horn() -> ArrayMesh:
	return RiseFx._made("horn", func(st: SurfaceTool) -> void:
		var rings := []
		var steps := 7
		for i in steps + 1:
			var u := float(i) / steps
			var a := u * 1.75
			# Out first, then back over the middle, thinning to a point.
			var mid := Vector3(0, sin(a) / sin(1.55) * 0.98, 0.30 * sin(u * PI) - 0.42 * u * u)
			var fat := 0.21 * pow(1.0 - u, 0.75)
			var ahead := Vector3(0, cos(a), 0.30 * PI * cos(u * PI) / 1.75 - 0.84 * u / 1.75).normalized()
			var side := Vector3.RIGHT
			var out := side.cross(ahead).normalized()
			var ring := []
			for k in 4:
				var b := TAU * k / 4.0
				ring.append(mid + side * cos(b) * fat * 0.6 + out * sin(b) * fat)
			rings.append(ring)
		for i in steps:
			for k in 4:
				var n := (k + 1) % 4
				RiseFx._face(st, [rings[i][k], rings[i][n], rings[i + 1][n], rings[i + 1][k]]))


## Basic attack: by day a small sun with a tail of fire, by night the
## crescent with moonlight winding off it.
func bolt(node: Node3D, _rec: Dictionary, u) -> void:
	if _dark(u):
		OrbFx.hang(node, OrbFx.MOON, MOON, [[Vector3(0, 0, 0.1), 0.17, 0.0, 0.5]], HandShots.FLIGHT, {"dawn": 0.02})
		for i in 2:
			StrandFx.up(node, StrandFx.helix(1.4, 0.2), MOON, [[Transform3D(HandShots.BACK * Basis(Vector3.UP, PI * i) * Basis.from_scale(Vector3(0.17, 1.0, 0.17)), Vector3(0, 0, 0.1)), 0.0, 0.14]], HandShots.FLIGHT, {"spin": 9.0, "wisp": 0.4})
		AbilityFx.particles(node, {"tex": "star", "col": Color(1.4, 1.3, 1.9), "sphere": 0.1, "amount": 7, "life": 0.45, "speed": 0.3, "spread": 180.0, "size": 0.1, "world": true})
		return
	OrbFx.hang(node, OrbFx.SUN, SUN, [[Vector3(0, 0, 0.1), 0.15, 0.0]], HandShots.FLIGHT, {"dawn": 0.02, "boil": 2.2})
	HandShots.flame(node, SUN, [[Vector3(0, 0, 0.1), 0.36, 1.0, Vector3.FORWARD], [Vector3(0.07, 0, 0.05), 0.2, 0.7, Vector3.FORWARD], [Vector3(-0.07, 0, 0.05), 0.2, 0.8, Vector3.FORWARD]], HandShots.FLIGHT)


## True while `u` stands in Night.
func _dark(u) -> bool:
	return u != null and is_instance_valid(u) and u.get("night_stance") != null and float(u.night_stance) > 0.0


func loose(f: Node3D, _rec: Dictionary, u) -> void:
	var glow: Array = MOON if _dark(u) else SUN
	HandShots.hoop(f, glow, 0.32, 0.26)
	HandShots.burst(f, glow, 6, 0.4, 0.1, 0.2)


func landed(root: Node3D, _rec: Dictionary, u) -> void:
	if _dark(u):
		StrandFx.up(root, StrandFx.arc(2.6), MOON, [[Transform3D(Basis(Vector3.RIGHT, 0.9) * Basis.from_scale(Vector3.ONE * 0.5), Vector3.ZERO), 0.0, 0.2]], 0.35, {"swell": Vector2(0.4, 1.0)})
		_mist(root, HandShots.puffs(5, 0.32, 1.1, 0.5), 0.4, 0.4)
	else:
		FlameFx.light(root, SUN, FlameFx.ring(6, 0.22, 0.32, 0.6).map(func(t: Array) -> Array: return [t[0] - Vector3(0, 0.35, 0), t[1], t[2], t[3]]), 0.35)
	HandShots.burst(root, MOON if _dark(u) else SUN, 7, 0.55, 0.13, 0.26, -0.6)
