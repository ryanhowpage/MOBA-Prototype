extends "res://visuals/fx_kits/solstice.gd"
## Sun And Moon Dance's effects: day is a gold fan and night a silver one.
## They snap open where she casts, fly, stand up out of the deck and trail silk
## ribbons. The reach, timing, warnings and stances are all Solstice's own.

## Outer light, body and heart of each half of the dance.
const DAWN := ["C67C12", "FFCB5A", "FFF9E2"]
const DUSK := ["5A72C8", "C8D6FF", "FFFFFF"]
const HAZE := [Color("6C7CB4"), Color("E6ECFF")]
const LOOK := {"glow": 0.8, "rough": 0.45}


func _init() -> void:
	super()
	shader = preload("res://visuals/fx_kits/skins/solstice_sun_and_moon_dance.gdshader")
	motes = false


static func gold_silk() -> ArrayMesh:
	return DanceFx.silk("sun", "FFC54A", "FFF3CC", 1.1, 0.16)


static func silver_silk() -> ArrayMesh:
	return DanceFx.silk("moon", "AFC0F0", "FFFFFF", 1.1, 0.16)


static func fan_of(day: bool) -> ArrayMesh:
	return DanceFx.sun_fan() if day else DanceFx.moon_fan()


## A ribbon of each color winding round the body.
static func ribbons(root: Node3D, r: float, tall: float, life: float, day := true, night := true, spin := 6.0) -> void:
	if day:
		DanceFx.whirl(root, gold_silk(), Vector3(r * 0.6, tall * 0.5, r * 0.6), Vector3(r, tall, r), life, {"spin": spin, "y": 0.15, "look": LOOK})
	if night:
		DanceFx.whirl(root, silver_silk(), Vector3(r * 0.6, tall * 0.5, r * 0.6), Vector3(r, tall, r), life, {"spin": spin, "y": 0.15, "turn": PI, "look": LOOK})


## One fan that flicks open standing at `at`, holds and folds shut again, its
## face to the camera, rolled by `roll`.
static func flick(root: Node3D, day: bool, at: Vector3, size: float, life: float, roll := 0.0, delay := 0.0, rise := 0.0) -> void:
	PropFx.play(root, fan_of(day), 1, life + delay, at.length() + size * 1.5 + rise, func(_i: int, t: float) -> Transform3D:
		var k := t - delay
		if k <= 0.0 or k >= life:
			return PropFx.GONE
		var wide := maxf(minf(PropFx.pop(k, life, 0.16, 0.16), 1.15), 0.04)
		return Transform3D(Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, roll) * Basis.from_scale(Vector3(wide, 1, 1) * size), at + Vector3(0, rise * (1.0 - (1.0 - k / life) * (1.0 - k / life)), 0)), LOOK)


func cast(root: Node3D, rec: Dictionary, sc: float) -> void:
	SkinKit.painting = null
	match rec.key:
		"solstice:Q", "solstice:W":
			ribbons(root, 0.95 * sc, 1.1 * sc, 0.55)
		"solstice:E":
			# She steps out between the fans: they lie open on the deck behind her.
			DanceFx.ring(root, fan_of(true), 2, 0.12 * sc, Vector3.ONE * 1.15 * sc, 0.6, {"flat": true, "y": 0.07, "turn": -PI / 2.0 - 0.7, "spin": 0.0, "step": 0.02, "look": LOOK})
			ribbons(root, 0.9 * sc, 1.2 * sc, 0.6)
		"solstice:R":
			# Both fans go up, one on each side, and the whole circle opens.
			flick(root, true, Vector3(-1.15, 1.25, -0.5) * sc, 1.05 * sc, 1.15, 0.5, 0.05, 0.5 * sc)
			flick(root, false, Vector3(1.15, 1.25, -0.5) * sc, 1.05 * sc, 1.15, -0.5, 0.05, 0.5 * sc)
			_circle(root, 1.35 * sc, 1.15)
			ribbons(root, 1.3 * sc, 2.0 * sc, 1.05, true, true, 7.0)
			RayFx.light(root, DAWN, [RayFx.column(Vector3(-1.15, 0, -0.5) * sc, 0.5 * sc, 9.0)], 0.6, {"flow": 5.0, "floor": 0.7 * sc})
			RayFx.light(root, DUSK, [RayFx.column(Vector3(1.15, 0, -0.5) * sc, 0.5 * sc, 9.0)], 0.6, {"flow": 5.0, "floor": 0.7 * sc})
		_:
			# Season: the fan of the new stance opens over her shoulder.
			match rec.get("cue", "day"):
				"dual":
					pass
				"night":
					flick(root, false, Vector3(0.75, 1.7, -0.5) * sc, 0.8 * sc, 1.0, -0.45)
					ribbons(root, 0.85 * sc, 1.0 * sc, 0.7, false, true)
				_:
					flick(root, true, Vector3(-0.75, 1.7, -0.5) * sc, 0.8 * sc, 1.0, 0.45)
					ribbons(root, 0.85 * sc, 1.0 * sc, 0.7, true, false)


## Fans lying in a circle, gold on her right and silver on her left, tips out.
static func _circle(root: Node3D, r: float, life: float, delay := 0.0, low := 0.07) -> void:
	for day in [true, false]:
		PropFx.play(root, fan_of(day), 3, life + delay, r * 2.0, func(i: int, t: float) -> Transform3D:
			var s := PropFx.pop(t - delay - 0.04 * i, life - 0.12, 0.18, 0.2)
			if s <= 0.0:
				return PropFx.GONE
			var a := (-PI / 2.0 if day else PI / 2.0) + (i - 1) * 1.02
			var way := Vector3(sin(a), 0, cos(a))
			return Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, PI / 2.0 - 0.12) * Basis.from_scale(Vector3(minf(s, 1.0) * 0.62, 0.72, 0.8) * r), way * r * 0.3 + Vector3(0, low, 0)), LOOK)


## Q and W, with the fan of the stance she casts them in.
func acted(ev: Dictionary, u, root: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	var quick: bool = rec.key.begins_with("solstice:Q")
	if not quick and not rec.key.begins_with("solstice:W"):
		return
	var sc: float = AbilityFx._scale(u)
	var stance: String = u.stance_name() if u is Champion else "day"
	var way := AbilityFx.aim_dir(ev, u)
	for day in [true, false]:
		if stance == ("night" if day else "day"):
			continue
		var glow: Array = DAWN if day else DUSK
		var side := 0.0 if stance != "dual" else (-1.0 if day else 1.0)
		if quick:
			# The flick of the wrist that throws it: a crescent of light.
			var f := PilotFx.aimed(root, way)
			SlashFx.cut(f, glow, 2.6, [[SlashFx.at(0.9 * sc, 1.25 * sc, 0.35 * side, 0.3 if day else -0.3), 0.0, 1.0]], 0.36)
		else:
			flick(root, day, Vector3(0.55 * side, 1.9, -0.45) * sc, 0.85 * sc, 0.7, -0.35 * side, 0.0, 0.5 * sc)
			RayFx.light(root, glow, [RayFx.column(Vector3(0.45 * side, 0, -0.4) * sc, 0.4 * sc, 8.0)], 0.45, {"flow": 6.0, "floor": 0.6 * sc})


## Night Noon: the silver fan opens over the spot, leaf by leaf, as the moon.
func warn(area, tel: Node3D, rec: Dictionary) -> void:
	SkinKit.painting = null
	if rec.key != "solstice:W/night":
		return
	var r: float = area.radius
	var wait := maxf(area.delay, 0.05)
	PropFx.play(tel, DanceFx.moon_fan(), 1, 60.0, 6.0, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / wait, 0.0, 1.0)
		var open := maxf(1.0 - (1.0 - k) * (1.0 - k), 0.04)
		return Transform3D(Basis(Vector3.RIGHT, -0.35) * Basis.from_scale(Vector3(open, 1, 1) * r * 0.5), Vector3(0, 1.2 + 1.6 * k, -r * 0.55)), LOOK)
	var beam := RayFx.light(tel, DUSK, [[Vector3(0, 3.2, -r * 0.45), Vector3(0, -3.2, r * 0.45), r * 1.1, 0.0]], 60.0, {"flow": 1.5, "foot": 0.1, "tip": 0.9, "taper": 0.1})
	beam.power = 0.0
	beam.create_tween().tween_property(beam, "power", 0.5, wait).set_ease(Tween.EASE_IN)


func land(area, root: Node3D, rec: Dictionary, _mat: ShaderMaterial) -> void:
	SkinKit.painting = null
	var r: float = area.radius
	if rec.key == "solstice:W/night":
		# The fan snaps shut and silver fans stand up round whoever it pinned,
		# for as long as the root.
		var held: float = area.ability.root_duration if area.ability != null and area.ability.root_duration > 0.0 else 1.0
		held = minf(held, 1.2)
		RayFx.light(root, DUSK, [[Vector3(0, 3.2, -r * 0.45), Vector3(0, -3.2, r * 0.45), r * 1.25, 0.0]], 0.5, {"flow": 6.0, "foot": 0.1, "tip": 0.95, "taper": 0.1, "floor": r * 0.75})
		DanceFx.ring(root, DanceFx.moon_fan(), 7, r * 0.72, Vector3(0.62, 0.8, 0.8), held, {"y": 0.02, "lean": 0.55, "step": 0.015, "rise": 0.16, "sink": 0.22, "look": LOOK})
		DanceFx.whirl(root, silver_silk(), Vector3(r * 0.3, 0.6, r * 0.3), Vector3(r * 0.86, 0.45, r * 0.86), held, {"spin": 5.0, "y": 0.1, "look": LOOK})
		PuffFx.burst(root, HAZE[0], HAZE[1], PuffFx.ring(9, r * 0.5, 0.7, 1.4, 0.4), 0.7, 0.3, {"glow": 0.3})
		return
	# Twilight: she lands in the middle of the open circle, day and night.
	_circle(root, r * 0.86, 0.75)
	SlashFx.cut(root, DAWN, 3.0, [[SlashFx.at(0.4, r * 0.98, -PI / 2.0, 0.12), 0.0, 1.0]], 0.5)
	SlashFx.cut(root, DUSK, 3.0, [[SlashFx.at(0.4, r * 0.98, PI / 2.0, -0.12), 0.0, 1.0]], 0.5)


## Day Noon: the gold fan stands open overhead and the light comes through its
## leaves for as long as it lasts.
func fill(field, zone: Node3D, _rec: Dictionary) -> void:
	SkinKit.painting = null
	var r: float = field.ability.radius
	var from: float = field.ability.delay
	var last := maxf(field.ability.duration, 0.3)
	var whole := from + last
	PropFx.play(zone, DanceFx.sun_fan(), 1, whole, 6.0, func(_i: int, t: float) -> Transform3D:
		var k := clampf(t / maxf(from, 0.12), 0.0, 1.0)
		var open := maxf(minf(1.0 - (1.0 - k) * (1.0 - k), (whole - t) / 0.2), 0.04)
		return Transform3D(Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.BACK, 0.06 * sin(t * 5.0)) * Basis.from_scale(Vector3(open, 1, 1) * r * 0.55), Vector3(0, 1.2 + 1.5 * k, -r * 0.6)), LOOK)
	var up := Vector3(0, 3.6, -r * 0.5)
	var shafts := []
	for i in 5:
		var a := (i - 2) * 0.42
		shafts.append([up + Vector3(sin(a), 0.1 * cos(a), 0) * r * 0.4, -up + Vector3(sin(a) * r * 0.5, 0.05, r * 0.15), r * 0.42, from + 0.03 * i])
	var glare := RayFx.light(zone, DAWN, shafts, last, {"flow": 2.2, "foot": 0.3, "tip": 0.95, "taper": 0.05})
	glare.power = 0.5
	DanceFx.ring(zone, DanceFx.sun_fan(), 9, r * 0.84, Vector3(0.45, 0.55, 0.6), last, {"y": 0.02, "lean": 0.8, "delay": from, "step": 0.02, "spin": 0.5, "sink": 0.25, "look": LOOK})
	DanceFx.whirl(zone, gold_silk(), Vector3(r * 0.4, 0.4, r * 0.4), Vector3(r * 0.8, 0.4, r * 0.8), last, {"spin": 3.0, "y": 0.1, "delay": from, "look": LOOK})
	_embers(zone, DAWN, r * 0.7, 14)


## Both fans go round her, each with its ribbon.
func aura(root: Node3D, _rec: Dictionary, life: float, sc: float) -> void:
	SkinKit.painting = null
	for day in [true, false]:
		PropFx.play(root, fan_of(day), 1, life, 3.0 * sc, func(_i: int, t: float) -> Transform3D:
			var s := PropFx.pop(t, life, 0.25, 0.3)
			if s <= 0.0:
				return PropFx.GONE
			var a := t * 3.2 + (0.0 if day else PI)
			var way := Vector3(cos(a), 0, -sin(a))
			return Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.BACK, 0.35 * sin(t * 4.0)) * Basis.from_scale(Vector3(minf(s, 1.0), 1, 1) * 0.5 * sc), way * 1.05 * sc + Vector3(0, (0.8 + 0.12 * sin(t * 4.0 + (0.0 if day else PI))) * sc, 0)), LOOK)
	var spin := AbilityFx.Spin.new()
	spin.rate = 3.2
	spin.position = Vector3(0, 0.9 * sc, 0)
	root.add_child(spin)
	var wake := Basis.from_scale(Vector3(1.05 * sc, 1, 1.05 * sc))
	StrandFx.up(spin, StrandFx.arc(2.2), DAWN, [[Transform3D(Basis(Vector3.UP, 0.4) * wake, Vector3(0, 0.1, 0)), 0.0, 0.2 * sc]], life, {"wisp": 0.3})
	StrandFx.up(spin, StrandFx.arc(2.2), DUSK, [[Transform3D(Basis(Vector3.UP, 0.4 + PI) * wake, Vector3(0, 0.1, 0)), 0.0, 0.2 * sc]], life, {"wisp": 0.3})


## A fan thrown flat, spinning, with its ribbon behind; both for the eclipse.
func head(node: Node3D, rec: Dictionary, w: float) -> void:
	SkinKit.painting = null
	for day in [true, false]:
		if rec.shape == ("moon" if day else "sun"):
			continue
		var pair: bool = rec.shape == "sun_and_moon"
		_flying(node, day, w * (1.0 if not pair else 0.85), HandShots.FLIGHT, PI if pair and not day else 0.0)
		HandShots.streak(node, DAWN if day else DUSK, w * 3.4, w * 0.8, Vector3(w * (0.0 if not pair else (0.3 if day else -0.3)), 0, 0))


static func _flying(node: Node3D, day: bool, size: float, life: float, turn: float) -> void:
	PropFx.play(node, fan_of(day), 1, life, size * 3.0, func(_i: int, t: float) -> Transform3D:
		# It turns round the middle of its leaves, not round its pin.
		var b := Basis(Vector3.RIGHT, 0.25) * Basis(Vector3.UP, t * 13.0 * (1.0 if day else -1.0) + turn) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3.ONE * size)
		return Transform3D(b, b * Vector3(0, -0.5, 0)), LOOK)
	var tail := HandShots.BACK * Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(size * 0.55, size * 3.4, size * 0.55))
	PropFx.play(node, gold_silk() if day else silver_silk(), 1, life, size * 4.0, func(_i: int, t: float) -> Transform3D:
		return Transform3D(HandShots.BACK * Basis(Vector3.UP, turn + t * 9.0) * Basis.from_scale(tail.get_scale() * clampf(t / 0.15, 0.05, 1.0)), Vector3(0, 0, -size * 0.3)), LOOK)


func hit(root: Node3D, rec: Dictionary, sc: float, _u, _src) -> void:
	SkinKit.painting = null
	if not rec.key.begins_with("solstice:Q"):
		return
	var here := AbilityFx.spawn_root(Vector3(root.global_position.x, 0.0, root.global_position.z), 1.2)
	if here == null:
		return
	# The fan snaps open on them.
	var night: bool = rec.key == "solstice:Q/night"
	if not night:
		DanceFx.ring(here, DanceFx.sun_fan(), 3, 0.5 * sc, Vector3(0.7, 0.85, 0.7) * sc, 0.55, {"y": 0.05, "lean": 0.75, "turn": PI / 3.0, "out": 1.35, "look": LOOK})
		HandShots.burst(root, DAWN, 9, 1.0 * sc, 0.16, 0.3, 0.0)
	if rec.key != "solstice:Q":
		DanceFx.ring(here, DanceFx.moon_fan(), 3, 0.5 * sc, Vector3(0.7, 0.85, 0.7) * sc, 0.65, {"y": 0.05, "lean": 0.75, "turn": 0.0, "out": 1.1, "look": LOOK})
		HandShots.burst(root, DUSK, 9, 0.9 * sc, 0.16, 0.3, 0.0)


## Basic attack: a small fan of the stance she is in, spinning flat.
func bolt(node: Node3D, _rec: Dictionary, u) -> void:
	SkinKit.painting = null
	var night := _dark(u)
	_flying(node, not night, 0.34, HandShots.FLIGHT, 0.0)
	HandShots.streak(node, DUSK if night else DAWN, 0.9, 0.16)


func loose(f: Node3D, _rec: Dictionary, u) -> void:
	SkinKit.painting = null
	SlashFx.cut(f, DUSK if _dark(u) else DAWN, 2.4, [[SlashFx.at(0.0, 0.5, 0.0, 0.3), 0.0, 1.0]], 0.24)


func landed(root: Node3D, _rec: Dictionary, u) -> void:
	SkinKit.painting = null
	var glow: Array = DUSK if _dark(u) else DAWN
	StrandFx.up(root, StrandFx.arc(2.6), glow, [[Transform3D(Basis(Vector3.RIGHT, 0.9) * Basis.from_scale(Vector3.ONE * 0.5), Vector3.ZERO), 0.0, 0.16]], 0.3, {"swell": Vector2(0.4, 1.0)})
	HandShots.burst(root, glow, 7, 0.5, 0.12, 0.24, -0.6)


## She is gone behind the closed fans. They fly up side by side in a spiral,
## opening as they go, with both ribbons after them.
func leaves(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	var life := 1.35
	for day in [true, false]:
		PropFx.play(root, fan_of(day), 1, life, 12.0, func(_i: int, t: float) -> Transform3D:
			var k := t / life
			var a := (PI if day else 0.0) + 8.0 * k
			var r := (0.2 + 0.7 * k) * sc
			var s := clampf((1.0 - k) / 0.15, 0.02, 1.0) * 0.62 * sc
			return Transform3D(Basis(Vector3.UP, a + PI / 2.0) * Basis(Vector3.RIGHT, -0.3) * Basis.from_scale(Vector3(clampf(k * 3.0, 0.08, 1.0), 1, 1) * s), Vector3(sin(a) * r, (1.35 + 6.0 * k * k) * sc, cos(a) * r)), LOOK)
		PropFx.play(root, gold_silk() if day else silver_silk(), 1, life, 12.0, func(_i: int, t: float) -> Transform3D:
			var k := t / life
			var s := clampf((1.0 - k) / 0.2, 0.02, 1.0)
			return Transform3D(Basis(Vector3.UP, (PI if day else 0.0) + 8.0 * k) * Basis.from_scale(Vector3(0.75 * s, 1.0 + 1.6 * k, 0.75 * s) * sc), Vector3(0, (0.4 + 4.4 * k * k) * sc, 0)), LOOK)
	StrandFx.up(root, StrandFx.helix(1.6, 1.2), DAWN, [[Transform3D(Basis.from_scale(Vector3(0.8, 4.0, 0.8) * sc), Vector3(0, 0.3, 0)), 0.1, 0.12]], 0.9, {"spin": 6.0})
	StrandFx.up(root, StrandFx.helix(1.6, 1.2), DUSK, [[Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(0.8, 4.0, 0.8) * sc), Vector3(0, 0.3, 0)), 0.1, 0.12]], 0.9, {"spin": 6.0})
	return true


## The fans lie open on the deck and one bell is still rolling. When she is
## gone the light goes out of the fans, and the bell rolls away from the ribbons.
func dies(root: Node3D, _rec: Dictionary, sc: float) -> bool:
	SkinKit.painting = null
	MomentKit.later(root, VoyagerMoments.BODY_GONE, func() -> void:
		SkinKit.painting = null
		for day in [true, false]:
			var side := -1.0 if day else 1.0
			PropFx.play(root, fan_of(day), 1, 1.35, 3.0 * sc, func(_i: int, t: float) -> Transform3D:
				var s := clampf((1.35 - t) / 0.5, 0.02, 1.0)
				return Transform3D(Basis(Vector3.UP, 0.7 * side) * Basis(Vector3.RIGHT, PI / 2.0 - 0.08) * Basis.from_scale(Vector3(s, 1, 1) * 0.75 * sc), Vector3(0.55 * side, 0.06, 0.05) * sc), LOOK)
			PropFx.play(root, gold_silk() if day else silver_silk(), 1, 1.2, 3.0 * sc, func(_i: int, t: float) -> Transform3D:
				var s := clampf((1.2 - t) / 0.4, 0.02, 1.0)
				return Transform3D(Basis(Vector3.UP, 1.4 * side) * Basis.from_scale(Vector3(0.75, 0.12 * s, 0.75) * sc), Vector3(0, 0.03, 0)), LOOK)
		PropFx.play(root, DanceFx.bell(), 1, 1.5, 3.0 * sc, func(_i: int, t: float) -> Transform3D:
			# Slower and slower, on a curve that opens outward.
			var gone := 2.4 * (t - 0.28 * t * t)
			var r := (0.45 + 0.22 * gone) * sc
			var at := Vector3(sin(gone), 0, cos(gone)) * r + Vector3(0, 0.07 * sc, 0)
			var way := Vector3(cos(gone), 0, -sin(gone))
			var s := clampf((1.5 - t) / 0.15, 0.02, 1.0) * 0.14 * sc
			return Transform3D(Basis(way.cross(Vector3.UP).normalized(), -gone * r / (0.07 * sc)) * Basis(Vector3.BACK, PI / 2.0) * Basis.from_scale(Vector3.ONE * s), at), {"rough": 0.2, "glow": 1.0}))
	return true
