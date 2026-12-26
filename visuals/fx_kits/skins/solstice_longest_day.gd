extends FxKit
## Longest Day's effects: sunlit tiles on one side of the floor and starlit
## tiles on the other. They are laid at sunrise, hang in the held breath of an
## eclipse, and in the end carry the whole sky. Day is always on her right (-X)
## as she faces the camera, night on her left.

## Outer light, body and heart of day by form, and of night.
const DAY := [["E07A3A", "FFC46A", "FFF6DA"], ["D89A3A", "FFE9B4", "FFFFFF"], ["E89A1A", "FFD24A", "FFF9DC"]]
const NIGHT := [["5A48B8", "B4A6FF", "F4F0FF"], ["4A3CA8", "BDB4FF", "FFFFFF"], ["3A3AB0", "A8B0FF", "F6F8FF"]]
const MIST := [Color("33266E"), Color("BDB4FF")]


func _init() -> void:
	shader = preload("res://visuals/fx_kits/skins/solstice_longest_day.gdshader")
	grounds = ["calendar", "sun_tiles", "star_tiles", "split_tiles", "noon_floor", "midnight_floor", "horizon", "longest_floor"]
	shapes = ["dawn", "midnight", "eclipse"]


static func _f(rec: Dictionary) -> int:
	return clampi(int(rec.get("skin_form", 1)), 1, 3) - 1


# ----------------------------------------------------------------- pieces

## A calendar tile, one unit wide, face to +Z: a gold one with a sun on it, or
## a night one with a star.
static func tile(day: bool) -> ArrayMesh:
	return PropFx.made("longest_tile_%s" % day, func(st: SurfaceTool) -> void:
		var body := PropFx.paint("E8A83C" if day else "2C2470", 0.25 if day else 0.2)
		var edge := PropFx.paint("9A5E1C" if day else "8F86E0", 0.1)
		var mark := PropFx.paint("FFF4CC" if day else "F2F0FF", 1.0)
		var hull := PackedVector2Array([Vector2(-0.38, -0.5), Vector2(0.38, -0.5), Vector2(0.5, -0.38), Vector2(0.5, 0.38), Vector2(0.38, 0.5), Vector2(-0.38, 0.5), Vector2(-0.5, 0.38), Vector2(-0.5, -0.38)])
		PropFx.sheet(st, hull, 0.12, body, Vector3.ZERO, edge)
		for s in [-1.0, 1.0]:
			if day:
				PropFx.sheet(st, PropFx.round_(0.15, 12), 0.03, mark, Vector3(0, 0, 0.07 * s))
				for i in 8:
					var a := TAU * i / 8.0
					var out := Vector2(cos(a), sin(a))
					var side := Vector2(-out.y, out.x) * 0.045
					PropFx.sheet(st, PackedVector2Array([out * 0.21 - side, out * 0.38, out * 0.21 + side]), 0.03, mark, Vector3(0, 0, 0.07 * s))
			else:
				var pts := PackedVector2Array()
				for i in 8:
					var a := TAU * i / 8.0
					pts.append(Vector2(cos(a), sin(a)) * (0.40 if i % 2 == 0 else 0.10))
				PropFx.sheet(st, pts, 0.03, mark, Vector3(0, 0, 0.07 * s)))


## Tiles that stand up in a ring `r` wide, turn over once and lie down again.
## `half` picks which: 0 both, day on the left; 1 all day; -1 all night.
func _tiles(root: Node3D, count: int, r: float, size: float, life: float, half := 0, delay := 0.0, high := 0.35, out := 0.0) -> void:
	for day in [true, false]:
		var spots := []
		for i in count:
			var a := TAU * (i + 0.5) / count
			var mine := half > 0 if half != 0 else sin(a) < 0.0
			if mine == day:
				spots.append([a, i])
		if spots.is_empty():
			continue
		PropFx.play(root, tile(day), spots.size(), life + delay + 0.25, r + out + high + size, func(i: int, t: float) -> Transform3D:
			var a: float = spots[i][0]
			var s := t - delay - 0.025 * float(spots[i][1] % 6)
			if s <= 0.0 or s >= life:
				return PropFx.GONE
			var k := s / life
			var near := maxf(cos(a), 0.0)
			var up := sin(PI * minf(k * 1.15, 1.0)) * high * (1.0 - 0.4 * near)
			var flip := -PI / 2.0 + PI * smoothstep(0.05, 0.75, k)
			var far := r + out * (1.0 - (1.0 - k) * (1.0 - k))
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, flip) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(s, life, 0.1, 0.18)), Vector3(sin(a) * far, 0.1 + up, cos(a) * far)))


## The whole calendar turning slowly round someone at height `y`.
func _calendar(root: Node3D, r: float, y: float, size: float, life: float, laps := 0.16) -> void:
	for day in [true, false]:
		PropFx.play(root, tile(day), 6, life, r + y + 1.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * (i + 0.5 + (0.0 if day else 6.0)) / 12.0 + TAU * laps * t + PI
			var near := maxf(cos(a), 0.0)
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.15) * Basis.from_scale(Vector3.ONE * size * PropFx.pop(t - 0.03 * i, life - 0.03 * i, 0.2, 0.3)), Vector3(sin(a) * r, y * (1.0 - 0.25 * near), cos(a) * r)))


func _orb(root: Node3D, day: bool, f: int, at: Vector3, r: float, life: float, look := {}) -> OrbFx.Orbs:
	var kind := OrbFx.MOON if not day else OrbFx.ECLIPSE if f == 1 else OrbFx.SUN
	var o := OrbFx.hang(root, kind, DAY[f] if day else NIGHT[f], [[Vector3.ZERO, r, 0.0, 0.7 if day else 2.4]], life, look)
	o.position = at
	return o


## The sun or the moon coming up beside her and holding there.
func _rise(root: Node3D, day: bool, f: int, to: Vector3, r: float, life: float) -> void:
	var o := _orb(root, day, f, Vector3(to.x, 0.25, to.z), r, life, {"dawn": 0.12, "dusk": 0.35})
	o.create_tween().tween_property(o, "position", to, minf(0.45, life * 0.5)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Sun rays that fan up from the deck on one side, star lines on the other.
func _fans(root: Node3D, f: int, r: float, tall: float, life: float, half := 0) -> void:
	var rays := []
	var lines := []
	for i in 14:
		var a := TAU * (i + 0.5) / 14.0
		var way := Vector3(sin(a), 0, cos(a))
		var high := tall * (0.7 + 0.5 * RiseFx.odd(i * 3)) * (1.0 - 0.45 * maxf(way.z, 0.0))
		var day := half > 0 if half != 0 else way.x < 0.0
		if day:
			rays.append([way * r * 0.8, way * r * 0.35 + Vector3(0, high, 0), 0.32, 0.02 * i])
		else:
			lines.append([Transform3D(Basis.from_scale(Vector3(1, high, 1)), way * r), 0.02 * i, 0.16])
	if not rays.is_empty():
		var light := RayFx.light(root, DAY[f], rays, life, {"flow": 4.0, "foot": 0.1, "tip": 0.7, "taper": 0.4})
		light.power = 0.7
	if not lines.is_empty():
		StrandFx.up(root, StrandFx.line(), NIGHT[f], lines, life, {"climb": 0.8, "beads": 3.0, "bead_speed": 1.0})
		AbilityFx.particles(root, {"tex": "star", "col": Color(1.4, 1.35, 1.9, 1.0), "ring": [r * 0.6, r * 1.1], "pos": Vector3(0, 0.4, 0), "amount": 12, "life": life, "speed": 0.7, "dir": Vector3.UP, "spread": 30.0, "size": 0.17, "once": true})


# ------------------------------------------------------------------ casts

func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	var f := _f(rec)
	match rec.key:
		"solstice:Q", "solstice:W":
			_tiles(root, 8 + 2 * f, 0.85 * sc, 0.36 * sc, 0.5, 0, 0.0, 0.5 * sc)
		"solstice:E":
			_tiles(root, 10 + 2 * f, 0.8 * sc, 0.42 * sc, 0.55, 0, 0.0, 0.8 * sc, 0.5 * sc)
			_fans(root, f, 0.8 * sc, 1.3 * sc, 0.45)
		"solstice:R":
			# The whole year stands up round her: sun on one side, moon on the other.
			_rise(root, true, f, Vector3(-1.3, 1.8, -0.45) * sc, 0.44 * sc, 1.2)
			_rise(root, false, f, Vector3(1.3, 1.8, -0.45) * sc, 0.44 * sc, 1.2)
			_tiles(root, 12, 1.15 * sc, 0.55 * sc, 0.9, 0, 0.0, 1.0 * sc)
			_tiles(root, 18, 1.75 * sc, 0.5 * sc, 0.9, 0, 0.12, 0.55 * sc)
			_fans(root, f, 1.3 * sc, 2.0 * sc, 0.9)
			if f == 2:
				_dome(root, 1.9 * sc, 1.0)
		_:
			match rec.get("cue", "day"):
				"dual":
					_tiles(root, 12, 0.9 * sc, 0.4 * sc, 0.7, 0, 0.0, 0.7 * sc)
				"night":
					_rise(root, false, f, Vector3(0.85, 1.95, -0.5) * sc, 0.34 * sc, 1.0)
					_tiles(root, 9, 0.8 * sc, 0.38 * sc, 0.7, -1, 0.0, 0.6 * sc)
				_:
					_rise(root, true, f, Vector3(-0.85, 1.95, -0.5) * sc, 0.34 * sc, 1.0)
					_tiles(root, 9, 0.8 * sc, 0.38 * sc, 0.7, 1, 0.0, 0.6 * sc)


## Two halves of a sky close over her and open again (form 3).
func _dome(root: Node3D, r: float, life: float) -> void:
	for s in [-1.0, 1.0]:
		var ribs := []
		for i in 6:
			var turn := Basis(Vector3.UP, -PI / 2.0 * s + (i - 2.5) * 0.5)
			ribs.append([Transform3D(turn * Basis(Vector3.RIGHT, -PI / 2.0) * Basis.from_scale(Vector3(r, 1, r)), Vector3(0, 0.05, 0)), 0.03 * i, 0.10])
		StrandFx.up(root, StrandFx.arc(PI * 0.96), DAY[2] if s < 0.0 else NIGHT[2], ribs, life, {"swell": Vector2(0.4, 1.0), "taper": 0.2, "beads": 4.0, "bead_speed": 0.6, "strength": 0.8})


## Q and W, in the light of the stance she casts them in.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	if not rec.key.begins_with("solstice:Q") and not rec.key.begins_with("solstice:W"):
		return
	var f := _f(rec)
	var sc: float = AbilityFx._scale(u)
	var stance: String = u.stance_name() if u is Champion else "day"
	_fans(root, f, 0.7 * sc, 1.2 * sc, 0.45, 1 if stance == "day" else -1 if stance == "night" else 0)


## Night Noon: the moon climbs over the spot, and one tile after another lights.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	if tel.get("mat") != null:
		tel.mat.set_shader_parameter("form", _f(rec) + 1)
	if rec.key != "solstice:W/night":
		return
	var f := _f(rec)
	var r: float = area.radius
	var wait := maxf(area.delay, 0.05)
	var moon := _orb(tel, false, f, Vector3(0, 1.6, -r * 0.45), r * 0.24, 60.0, {"dawn": wait * 0.6})
	moon.create_tween().tween_property(moon, "position:y", 3.3, wait).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tiles(tel, 10, r * 0.72, r * 0.2, wait, -1, 0.0, 0.25)


func land(area, root: Node3D, rec: Dictionary, mat: ShaderMaterial) -> void:
	var f := _f(rec)
	var r: float = area.radius
	if mat != null:
		mat.set_shader_parameter("form", f + 1)
	if rec.key == "solstice:W/night":
		# Night tiles stand up round whoever it caught, for as long as it holds.
		var held: float = area.ability.root_duration if area.ability != null and area.ability.root_duration > 0.0 else 1.0
		held = clampf(held, 0.6, 1.4)
		_orb(root, false, f, Vector3(0, 3.3, -r * 0.45), r * 0.24, 0.6, {"dawn": 0.01, "dusk": 0.4, "swell": Vector2(1.0, 1.35)})
		RayFx.light(root, NIGHT[f], [[Vector3(0, 3.2, -r * 0.45), Vector3(0, -3.2, r * 0.45), r * 1.2, 0.0]], 0.6, {"flow": 5.0, "foot": 0.1, "tip": 0.95, "taper": 0.1, "floor": r * 0.7})
		for ring in 2:
			var far := r * (0.46 if ring == 0 else 0.80)
			var count := 7 if ring == 0 else 12
			PropFx.play(root, tile(false), count, held + 0.2, r + 1.5, func(i: int, t: float) -> Transform3D:
				var a := TAU * (i + 0.5 * ring) / count
				var s := t - 0.05 * ring
				var up := PropFx.pop(s, held, 0.12, 0.2)
				var size := r * (0.30 - 0.06 * ring) * (1.0 - 0.35 * maxf(cos(a), 0.0))
				return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.28 * up) * Basis.from_scale(Vector3(size, size * 1.5 * maxf(up, 0.01), size)), Vector3(sin(a) * far, size * 0.72 * up, cos(a) * far)) if up > 0.0 else PropFx.GONE)
		PuffFx.burst(root, MIST[0], MIST[1], PuffFx.ring(10, r * 0.55, 0.9, 1.5, 0.5), 0.9, 0.35, {"glow": 0.35})
		return
	# Twilight: she steps out where day meets night.
	_tiles(root, 14, r * 0.45, r * 0.24, 0.6, 0, 0.0, 0.7, r * 0.42)
	_fans(root, f, r * 0.62, r * 0.7, 0.55)
	StrandFx.up(root, StrandFx.line(), ["FFE0A0", "FFFFFF", "FFFFFF"], [[Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(1, r * 1.8, 1)), Vector3(0, 0.12, -r * 0.9)), 0.0, 0.2]], 0.5, {"swell": Vector2(0.2, 1.0)})
	if f == 2:
		_dome(root, r * 0.85, 0.65)


## Day Noon: the sun stands over a floor of gold tiles that turn over and over.
func fill(field, zone: Node3D, rec: Dictionary) -> void:
	var f := _f(rec)
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	if zone.get("mat") != null:
		zone.mat.set_shader_parameter("form", f + 1)
	var up := Vector3(0, 3.5, -r * 0.42)
	var sun := _orb(zone, true, f, Vector3(0, 1.8, -r * 0.42), r * [0.22, 0.28, 0.25][f], from + last, {"dawn": maxf(from, 0.1), "dusk": 0.4})
	sun.create_tween().tween_property(sun, "position", up, maxf(from, 0.1)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	var glare := RayFx.light(zone, DAY[f], [[up, -up + Vector3(0, 0.05, 0), r * 1.5, from]], last, {"flow": 2.2, "foot": 0.12, "tip": 0.95, "taper": 0.05, "boil": 0.3})
	glare.power = 0.5
	PilotFx.beat(zone, 0.5, last, 0.9, func(at: Node3D, n: int) -> void:
		_tiles(at, 9 + 2 * f, r * (0.78 if n % 2 == 0 else 0.62), r * 0.17, 0.7, 1, 0.0, 0.4), from)
	if f > 0:
		_fans(zone, f, r * 0.82, 0.9, from + last, 1)


## Both halves of the year circle her: the calendar in the air, the sun and the
## moon at its two ends.
func aura(root: Node3D, rec: Dictionary, life: float, sc: float) -> void:
	var f := _f(rec)
	_calendar(root, 1.05 * sc, 1.05 * sc, (0.24 + 0.03 * f) * sc, life)
	var spin := AbilityFx.Spin.new()
	spin.rate = TAU * 0.16
	spin.position = Vector3(0, 1.35 * sc, 0)
	root.add_child(spin)
	var far := 1.12 * sc
	OrbFx.hang(spin, OrbFx.ECLIPSE if f == 1 else OrbFx.SUN, DAY[f], [[Vector3(-far, 0.2, 0), 0.2 * sc]], life, {"reach": 2.0})
	OrbFx.hang(spin, OrbFx.MOON, NIGHT[f], [[Vector3(far, 0.2, 0), 0.2 * sc, 0.0, 2.4]], life, {"reach": 2.0})
	if f > 0:
		var wake := Basis.from_scale(Vector3(far, 1, far))
		StrandFx.up(spin, StrandFx.arc(2.6), DAY[f], [[Transform3D(Basis(Vector3.UP, -PI / 2.0 - 1.4) * wake, Vector3(0, 0.2, 0)), 0.0, 0.26 * sc]], life, {"wisp": 0.4})
		StrandFx.up(spin, StrandFx.arc(2.6), NIGHT[f], [[Transform3D(Basis(Vector3.UP, PI / 2.0 - 1.4) * wake, Vector3(0, 0.2, 0)), 0.0, 0.26 * sc]], life, {"wisp": 0.4})


# ------------------------------------------------------------------ shots

func head(node: Node3D, rec: Dictionary, w: float) -> void:
	var f := _f(rec)
	var day: bool = rec.shape != "midnight"
	var night: bool = rec.shape != "dawn"
	if day:
		_orb(node, true, f, Vector3(-w * 0.22 if night else 0.0, 0, 0), w * (0.42 if night else 0.52), 60.0, {"dawn": 0.05, "boil": 1.6})
		HandShots.streak(node, DAY[f], w * 4.2, w * 0.8, Vector3(-w * 0.15 if night else 0.0, 0, 0))
	if night:
		_orb(node, false, f, Vector3(w * 0.24 if day else 0.0, 0, 0), w * (0.42 if day else 0.55), 60.0, {"dawn": 0.05})
		HandShots.threads(node, NIGHT[f], 4, w * 0.35, w * 4.0, w * 0.28)
		AbilityFx.particles(node, {"tex": "star", "col": Color(1.4, 1.35, 1.9, 1.0), "sphere": w * 0.4, "amount": 14, "life": 0.7, "speed": 0.4, "spread": 180.0, "size": 0.15, "world": true})
	# Two or three tiles are carried along in a ring round it.
	var spin := HandShots.spinner(node, 7.0)
	for d in [true, false]:
		if (d and not day) or (not d and not night):
			continue
		var count := 2 + f if not (day and night) else 2
		PropFx.play(spin, tile(d), count, 60.0, w * 2.0, func(i: int, t: float) -> Transform3D:
			var a := TAU * i / count + (0.0 if d else PI / count)
			return Transform3D(Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, t * 5.0) * Basis.from_scale(Vector3.ONE * w * 0.36), Vector3(sin(a) * w * -0.72, cos(a) * w * 0.72, -w * 0.25)))


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	if not rec.key.begins_with("solstice:Q"):
		return
	var f := _f(rec)
	var here := AbilityFx.spawn_root(Vector3(root.global_position.x, 0.0, root.global_position.z), 1.2)
	if here == null:
		return
	var half: int = 1 if rec.key == "solstice:Q" else -1 if rec.key == "solstice:Q/night" else 0
	_tiles(here, 8 + 2 * f, 0.4 * sc, 0.36 * sc, 0.55, half, 0.0, 1.0 * sc, 0.7 * sc)
	_fans(here, f, 0.6 * sc, 1.3 * sc, 0.45, half)


# ----------------------------------------------------------- basic attack

func _dark(u) -> bool:
	return u != null and is_instance_valid(u) and u.get("night_stance") != null and float(u.night_stance) > 0.0


## One tile off her calendar, spinning edge on, with its own light behind it.
func bolt(node: Node3D, rec: Dictionary, u) -> void:
	var f := _f(rec)
	var night := _dark(u)
	PropFx.play(node, tile(not night), 1, HandShots.FLIGHT, 1.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, t * 14.0) * Basis.from_scale(Vector3.ONE * 0.32), Vector3(0, 0, 0.1)))
	_orb(node, not night, f, Vector3(0, 0, -0.02), 0.13 + 0.02 * f, HandShots.FLIGHT, {"dawn": 0.02})
	if night:
		HandShots.threads(node, NIGHT[f], 3, 0.12, 0.9, 0.10)
	else:
		HandShots.streak(node, DAY[f], 1.0, 0.28, Vector3(0, 0, 0.05))


func loose(at: Node3D, rec: Dictionary, u) -> void:
	var c: Array = NIGHT[_f(rec)] if _dark(u) else DAY[_f(rec)]
	HandShots.hoop(at, c, 0.32, 0.26)
	HandShots.burst(at, c, 6, 0.4, 0.1, 0.2)


func landed(root: Node3D, rec: Dictionary, u) -> void:
	var night := _dark(u)
	var c: Array = NIGHT[_f(rec)] if night else DAY[_f(rec)]
	PropFx.play(root, tile(not night), 3, 0.45, 2.0, func(i: int, t: float) -> Transform3D:
		return PropFx.thrown(i, 3, t, Vector3.ZERO, 1.6, 2.2, 0.17, 0.45))
	HandShots.burst(root, c, 7, 0.55, 0.13, 0.26, -0.6)
	HandShots.hoop(root, c, 0.4, 0.28, 0.0)


# ---------------------------------------------------------- leaving, dying

## The sun has set on one sleeve and risen on the other, and she is gone (the
## model's own recall): the horizon closes to a line, and her tiles lie down.
func leaves(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	_tiles(root, 12, 0.95 * sc, 0.4 * sc, 0.9, 0, 0.0, 0.9 * sc)
	StrandFx.up(root, StrandFx.hoop(), DAY[f], [[Transform3D(Basis.from_scale(Vector3.ONE * 1.2 * sc), Vector3(0, 0.12, 0)), 0.0, 0.18]], 0.9, {"swell": Vector2(1.0, 0.1), "taper": 0.0})
	StrandFx.up(root, StrandFx.hoop(), NIGHT[f], [[Transform3D(Basis.from_scale(Vector3.ONE * 1.35 * sc), Vector3(0, 0.12, 0)), 0.08, 0.16]], 0.9, {"swell": Vector2(1.0, 0.1), "taper": 0.0})
	_fans(root, f, 0.7 * sc, 1.6 * sc, 0.8)
	return true


## Both halves of the sky go gray and close: ash gray tiles fall, half from
## each side as she kneels (1.12 s), and once she has bowed (1.54 s) the last
## light goes out between them.
func dies(root: Node3D, rec: Dictionary, sc: float) -> bool:
	var f := _f(rec)
	MomentKit.later(root, 1.05, func() -> void:
		var gray := ["6E6E7C", "C4C4D0", "FFFFFF"]
		StrandFx.up(root, StrandFx.arc(PI), gray, [[Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.2 * sc), Vector3(0, 0.12, 0)), 0.0, 0.16], [Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis.from_scale(Vector3.ONE * 1.2 * sc), Vector3(0, 0.12, 0)), 0.0, 0.16]], 0.7, {"swell": Vector2(1.0, 0.05), "taper": 0.0})
		PuffFx.burst(root, Color("4A4A58"), Color("B8B8C6"), PuffFx.ring(9, 0.9 * sc, 0.8 * sc, -0.9, 0.2), 1.0, 0.35))
	MomentKit.later(root, 1.6, func() -> void:
		RayFx.light(root, DAY[f], [RayFx.column(Vector3(-0.06, 0, 0), 0.16, 4.0)], 0.5, {"flow": 1.0})
		RayFx.light(root, NIGHT[f], [RayFx.column(Vector3(0.06, 0, 0), 0.16, 4.0)], 0.5, {"flow": 1.0}))
	return true
