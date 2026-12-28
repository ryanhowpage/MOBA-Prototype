class_name GeyserFx
extends RefCounted
## Geyser's own effects (The Ice Moon): crust that splits and lifts before it
## blows, columns of steam and meltwater, plates of ice heaved up round them,
## Steam Mantle's rolling cloud, Blowhole's launch and landing, and
## Cryovolcano's smoking cone with its three outward rings. His cast flash and
## floor patterns are in visuals/fx_kits/geyser.gd.
## Presentation only: AbilityFx calls in here and nothing touches the
## simulation. The warning parts (cracks, Crackline's line, Cryovolcano's
## rings) are drawn for every viewer who sees the event, so the delayed
## knock-ups read before they land.
##
## Hooks (all keyed on the recipe or the champion id "geyser"):
##   AbilityFx.cast     cast() for geyser:Q, geyser:W, geyser:E and geyser:R
##   AbilityFx.passive  on_passive() for the kit's events (abilities/geyser_kit.gd):
##                      crack, erupt, line, line_erupt, jet, land, volcano,
##                      ring, knockup (position = the event's x/z; keys dur, r, n)

const ICE := Color(0.56, 0.91, 1.0)
const STEAM := Color(0.93, 0.97, 1.0)
## The moon's own ice, and the shaded side of a cloud over it.
const DEEP := Color("1E8791")
const SHADE := Color("9FD3DA")
## Steam and meltwater: edge, body, heart.
const WATER := ["2C98A3", "C4F1F5", "FFFFFF"]
## Numbers from the design, used when an event leaves one out.
const CRACK_R := 1.5
const CRACK_DELAY := 1.25
const LINE_DELAY := 1.0
const LINE_WIDTH := 1.5
const MANTLE_SECS := 3.0
const MANTLE_SCALD_R := 2.0
const ZONE_R := 6.0
const RING_TIMES := [0.5, 1.0, 1.5]

## The worn skin's own effects while its event is drawn, when they have
## plates() and chips() to put in place of the ice (or null).
static var _dress: FxKit = null


## Draws what follows in the skin recipe `rec` was dyed in: the skin's own
## pieces if it has them, its tones if not. _undress() ends it.
static func _wear(rec: Dictionary) -> void:
	if not rec.has("skin"):
		return
	var kit := FxKit.script_for(rec)
	if kit != null and kit.has_method("plates"):
		_dress = kit
		SkinKit.painting = null


static func _undress() -> void:
	_dress = null
	SkinKit.painting = null


## True for a unit built from data/geyser.tres.
static func is_geyser(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "geyser"


static func _ground(ev: Dictionary, u) -> Vector3:
	if ev.has("x") and ev.has("z"):
		return Vector3(float(ev.x), 0.0, float(ev.z))
	if AbilityFx._ok(u):
		var p: Vector3 = u.global_position
		return Vector3(p.x, 0.0, p.z)
	return Vector3.ZERO


static func is_ground_event(ev: Dictionary) -> bool:
	return ev.get("e") == "passive" and ev.get("st") == "passive:geyser" \
		and ev.get("pe") in ["crack", "erupt", "line", "line_erupt", "jet", "land", "volcano", "ring"]


static func is_crackline(ev: Dictionary) -> bool:
	return is_ground_event(ev) and ev.pe in ["line", "line_erupt"] and ev.has("sx") and ev.has("sz")


## Sample the center line every quarter metre. Keep separate runs so a wall
## between two visible ends never becomes a bridge through fog.
static func visible_lines(ev: Dictionary, team: int, caster) -> Array:
	var start := Vector2(ev.sx, ev.sz)
	var end := Vector2(ev.x, ev.z)
	var known: bool = is_instance_valid(caster) and caster.alive and Game.can_see(team, caster)
	var steps := maxi(1, ceili(start.distance_to(end) * 4.0))
	var runs := []
	var first := -1
	var a := start
	var b := start
	for i in range(steps + 1):
		var point := end if i == steps else start.lerp(end, float(i) / steps)
		# A concealed unit can stand on visible ground. Don't identify its
		# exact launch point even when the terrain itself is in sight.
		if i == 0 and not known:
			point = start.lerp(end, 0.5 / steps)
		if Game.vision == null or Game.vision.point_seen(team, point):
			if first < 0:
				first = i
				a = point
			b = point
			if i < steps:
				continue
		if first < 0:
			continue
		if known and first == 0 and i == steps and b == end:
			return [ev]
		var part := ev.duplicate()
		for key in ["u", "s", "t", "unit", "src", "tgt"]:
			part.erase(key)
		part.sx = a.x
		part.sz = a.y
		part.x = b.x
		part.z = b.y
		runs.append(part)
		first = -1
	return runs


static func _line_start(ev: Dictionary, at: Vector3) -> Vector3:
	return Vector3(ev.get("sx", at.x), 0.0, ev.get("sz", at.z))


static func _rng(at: Vector3) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(roundi(at.x * 10.0), roundi(at.z * 10.0)))
	return r


# ------------------------------------------------------------------ casts

## Draws geyser:Q/W/E/R. Returns true when it handled the cast.
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	var st := str(ev.get("st", ""))
	if not st in ["geyser:Q", "geyser:W", "geyser:E", "geyser:R"]:
		return false
	if AbilityFx.viewer_sees(u):
		var o: Vector3 = u.global_position
		var root := AbilityFx.spawn_root(Vector3(o.x, 0.0, o.z), 1.2)
		if root != null:
			AbilityFx.cast_form(root, rec, AbilityFx._scale(u))
	if st == "geyser:W":
		_wear(rec)
		steam_mantle(u, float(ev.get("dur", MANTLE_SECS)))
		_undress()
	return true


## Steam Mantle: the vents blast open, then steam pours off his back and rolls
## down over him for as long as it lasts, out to the 2 m he scalds.
static func steam_mantle(u, secs: float) -> void:
	var root := AbilityFx.attach_root(u, secs + 0.6)
	if root == null:
		return
	var watch := MantleWatch.new()
	watch.had_shield = u.shield > 0.0
	root.add_child(watch)
	JetFx.burst(root, WATER, JetFx.ring(6, 0.55, 1.0, 1.9, 0.0, 0.45), 0.7)
	_steam(root, PuffFx.ring(14, 0.7, 0.9, 4.5, 0.8), 0.9, 0.6)
	# He turns under it, so the drift is drawn in the world's own directions.
	var drift := []
	var count := int(secs * 9.0)
	for i in count:
		var odd := RiseFx.odd(i * 3 + 5)
		var a := i * 2.39996
		var way := Vector3(cos(a), 0, sin(a))
		drift.append([way * 0.45 + Vector3(0, 0.9 + 0.3 * odd, 0), way * (2.4 + 1.6 * odd) + Vector3(0, 0.9, 0), 0.75 + 0.35 * odd, maxf(secs - 0.7, 0.1) * i / count])
	_steam(root, drift, 1.2, 0.42, {"drag": 2.2, "rise": -0.35})
	var jets := []
	for i in int(secs * 3.0):
		var a := i * 2.39996 + 0.7
		var way := Vector3(cos(a), 0, sin(a) - 0.3)
		jets.append([way * 0.4 + Vector3(0, 0.8, 0), 0.5, 1.0 + 0.4 * RiseFx.odd(i), maxf(secs - 0.8, 0.1) * RiseFx.odd(i * 7 + 1), Vector3.UP + way * 0.5])
	JetFx.burst(root, WATER, jets, 0.6)
	var ring := AbilityFx._still_ring(root, Vector3.ZERO, Color(ICE, 0.55), MANTLE_SCALD_R, 0.04)
	var tw := ring.create_tween()
	tw.tween_property(ring, "transparency", 0.0, 0.1)
	tw.tween_interval(maxf(secs - 0.5, 0.1))
	tw.tween_property(ring, "transparency", 1.0, 0.4)


## The steam stops the moment his shield breaks.
class MantleWatch extends Node:
	var had_shield := false

	func _process(_delta: float) -> void:
		var unit := get_parent().get_parent()
		# A puppet's cast can arrive before its shield snapshot.
		if unit.get("shield") > 0.0:
			had_shield = true
		elif had_shield or unit.get("puppet") != true:
			get_parent().queue_free()


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:geyser":
		return false
	var rec := FxCatalog.recipe("passive:geyser", "", u)
	var at := _ground(ev, u)
	_wear(rec)
	match str(ev.get("pe", "")):
		"crack":
			crack(at, float(ev.get("r", CRACK_R)), float(ev.get("dur", CRACK_DELAY)), rec)
		"erupt":
			erupt(at, float(ev.get("r", CRACK_R)), rec, 1.0)
		"line":
			var from := _line_start(ev, at)
			var width := float(ev.get("r", LINE_WIDTH))
			var delay := float(ev.get("dur", LINE_DELAY))
			if from.distance_to(at) < 0.1:
				crack(at, width * 0.5, delay, rec)
			else:
				crackline(from, at, width, delay, rec)
		"line_erupt":
			var from := _line_start(ev, at)
			var width := float(ev.get("r", LINE_WIDTH))
			if from.distance_to(at) < 0.1:
				erupt(at, width * 0.5, rec, 1.0)
			else:
				steam_wall(from, at, width, rec)
		"jet":
			jet(u, at, float(ev.get("dur", 0.75)), rec)
		"land":
			land(at, float(ev.get("r", CRACK_R)), rec)
		"volcano":
			volcano(at, float(ev.get("r", ZONE_R)), float(ev.get("dur", RING_TIMES[-1])), rec)
		"ring":
			var n := clampi(int(ev.get("n", 1)), 1, 3)
			var outer := float(ev.get("r", ZONE_R * n / 3.0))
			ring(at, outer * float(n - 1) / float(n), outer, rec)
		"knockup":
			var t = ev.get("tgt")
			if AbilityFx._ok(t):
				# Water and steam under whoever it threw.
				var r := AbilityFx.attach_root(t, 1.0)
				if r != null:
					_steam(r, PuffFx.ring(7, 0.3, 0.5, 1.4, -0.6), 0.7, 0.5)
		_:
			_undress()
			return false
	_undress()
	return true


## Thin Crust's crack: the crust splits and lifts over the warning time. Plates
## tip up round a glowing hole and steam hisses out harder and harder.
static func crack(at: Vector3, r: float, delay: float, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, delay + 0.25)
	if root == null:
		return
	_split(root, r, delay, rec)
	_plates(root, RiseFx.ring(7, r * 0.42, Vector3(r * 0.42, r * 0.34, r * 0.5), 0.95, delay * 0.25), delay * 0.85)
	var hiss := []
	for i in 9:
		var t := sqrt((i + 0.5) / 9.0)
		var a := i * 2.39996
		hiss.append([Vector3(cos(a), 0, sin(a)) * r * 0.3 * RiseFx.odd(i), 0.4 + 0.4 * t, (0.4 + 0.9 * t) * r * 0.7, delay * t * 0.85])
	JetFx.burst(root, WATER, hiss, 0.4)
	_steam(root, _seep(int(6 + delay * 6), Vector3(r * 0.5, 0, r * 0.5), delay), 0.9, 0.35)


## Glowing cracks running out from the middle of `root`, `r` long.
static func _split(root: Node3D, r: float, delay: float, rec: Dictionary) -> void:
	var rng := _rng(root.global_position)
	for i in 6:
		var ang := TAU * (float(i) + rng.randf_range(-0.25, 0.25)) / 6.0
		var prev := Vector3(0, 0.08, 0)
		for k in 3:
			var d := r * float(k + 1) / 3.0 * rng.randf_range(0.7, 0.88)
			var a2 := ang + rng.randf_range(-0.35, 0.35)
			var p := Vector3(cos(a2) * d, 0.08, sin(a2) * d)
			AbilityFx._crack_seg(root, prev, p, rec.accent, 0.09 - 0.02 * k, delay * 0.3 * float(k) / 3.0)
			prev = p


## A crack (or any small spot) erupting: a column of steam and meltwater, the
## broken crust thrown out round it.
static func erupt(at: Vector3, r: float, _rec: Dictionary, sc: float) -> void:
	var root := AbilityFx.spawn_root(at, 1.5)
	if root == null:
		return
	JetFx.burst(root, WATER, [[Vector3(0, 0, -0.1), r * 1.5, 3.3 * sc, 0.0], [Vector3(0.15, 0, 0.05), r * 1.1, 2.5 * sc, 0.06]]
			+ JetFx.ring(6, r * 0.38, r * 0.75, 1.7 * sc, 0.03, 0.4), 0.85)
	_plates(root, RiseFx.ring(8, r * 0.62, Vector3(r * 0.46, r * 0.5, r * 0.55), 0.75), 0.75)
	_steam(root, PuffFx.ring(10, r * 0.4, r * 0.55, r * 2.2, 0.8, 0.04), 1.0, 0.55)
	_chips(root, int(9 * sc), Vector3(0, 0.2, 0), {"ring": r * 0.3})


## Crackline's warning: a jagged crack drawn fast from his feet to the far
## end, inside a faint band the width of the line. Its edges lift and steam
## hisses out along it.
static func crackline(from: Vector3, to: Vector3, width: float, delay: float, rec: Dictionary) -> void:
	var d := to - from
	d.y = 0.0
	var len := d.length()
	if len < 0.1:
		return
	var root := AbilityFx.spawn_root(from, delay + 0.3)
	if root == null:
		return
	root.basis = Basis.looking_at(d.normalized(), Vector3.UP)
	var rng := _rng(to)
	var steps := maxi(6, int(len / 0.7))
	var prev := Vector3(0, 0.07, 0)
	var plates := []
	var hiss := []
	for i in steps:
		var z := -len * float(i + 1) / float(steps)
		var wait := 0.25 * float(i) / float(steps)
		var p := Vector3(rng.randf_range(-0.18, 0.18) * width, 0.07, z)
		AbilityFx._crack_seg(root, prev, p, rec.accent, 0.1, wait)
		var side := -1.0 if i % 2 == 0 else 1.0
		AbilityFx._crack_seg(root, p, p + Vector3(side * width * 0.4, 0.0, rng.randf_range(-0.3, 0.3)), rec.color, 0.05, wait + 0.03)
		plates.append(_lifted(p + Vector3(side * width * 0.2, -0.07, 0), side, width * rng.randf_range(0.28, 0.4), 0.8, wait + delay * 0.3))
		hiss.append([Vector3(p.x, 0, p.z + 0.2), 0.4, rng.randf_range(0.5, 1.0), delay * rng.randf_range(0.35, 0.85)])
		prev = p
	_plates(root, plates, delay * 0.65)
	JetFx.burst(root, WATER, hiss, 0.4)
	# The band: two faint edge lines the width of the hit area.
	for side in [-1.0, 1.0]:
		var a: Vector3 = root.global_transform * Vector3(side * width * 0.5, 0.06, 0.0)
		var b: Vector3 = root.global_transform * Vector3(side * width * 0.5, 0.06, -len)
		AbilityFx.beam(a, b, Color(rec.accent, 0.6), delay, 0.04)
	var seep := _seep(int(len * 2.0), Vector3(width * 0.3, 0, len * 0.5), delay)
	for puff: Array in seep:
		puff[0].z -= len * 0.5
	_steam(root, seep, 0.9, 0.3)


## Crackline's eruption: columns go up one after another along the whole line,
## and the crust heaves out to both sides.
static func steam_wall(from: Vector3, to: Vector3, width: float, rec: Dictionary) -> void:
	var d := to - from
	d.y = 0.0
	var len := d.length()
	if len < 0.1:
		erupt(to, width, rec, 1.0)
		return
	var root := AbilityFx.spawn_root(from, 1.5)
	if root == null:
		return
	root.basis = Basis.looking_at(d.normalized(), Vector3.UP)
	var rng := _rng(to)
	var jets := []
	var plates := []
	var clouds := []
	var n := maxi(5, int(len / 0.75))
	for i in n:
		var z := -len * (float(i) + 0.5) / float(n)
		var wait := 0.022 * i
		jets.append([Vector3(rng.randf_range(-0.15, 0.15) * width, 0, z), width * rng.randf_range(0.9, 1.3), rng.randf_range(1.7, 3.2), wait])
		for side in [-1.0, 1.0]:
			# The camera sees the near side's plates edge on: few and low there,
			# so they never join into one flat wall in front of the steam.
			var near: bool = side * root.basis.x.z > 0.3
			if not near or i % 3 != 2:
				plates.append(_lifted(Vector3(side * width * rng.randf_range(0.26, 0.5), 0, z + rng.randf_range(-0.2, 0.2)), side,
						width * rng.randf_range(0.38, 0.55) * (0.6 if near else 1.0), 1.05 if near else 0.55, wait))
			clouds.append([Vector3(side * width * 0.2, 0.3, z), Vector3(side * rng.randf_range(1.6, 3.0), 0.7, 0), 0.75, wait + 0.04])
	JetFx.burst(root, WATER, jets, 0.85)
	_plates(root, plates, 0.75)
	_steam(root, clouds, 0.95, 0.5)
	for k in 3:
		_chips(root, 6, Vector3(0, 0.2, -len * (k + 0.5) / 3.0), {"ring": len / 7.0, "delay": 0.05 * k})


## Blowhole's take-off: a tall column throws him up from where he stood, and
## frost gathers at the landing spot (drawn for both teams) for the air time.
static func jet(u, dest: Vector3, air: float, rec: Dictionary) -> void:
	if AbilityFx.viewer_sees(u):
		var o: Vector3 = u.global_position
		var root := AbilityFx.spawn_root(Vector3(o.x, 0.0, o.z), 1.6)
		if root != null:
			JetFx.burst(root, WATER, [[Vector3.ZERO, 1.9, 5.4, 0.0], [Vector3(0.1, 0, 0.1), 1.3, 4.2, 0.05]] + JetFx.ring(7, 0.45, 0.9, 1.6, 0.0, 0.6), 1.0)
			_plates(root, RiseFx.ring(8, 0.95, Vector3(0.6, 0.6, 0.7), 0.7), 0.7)
			_steam(root, PuffFx.ring(12, 0.5, 0.85, 4.0, 0.9), 1.1, 0.6)
			_chips(root, 10, Vector3(0, 0.3, 0), {"up": 5.5})
	var mark := AbilityFx.spawn_root(dest, air + 0.1)
	if mark != null:
		AbilityFx._still_ring(mark, Vector3.ZERO, Color(rec.accent, 0.8), CRACK_R, 0.06)
		AbilityFx.collapse_ring(mark, Vector3.ZERO, STEAM, CRACK_R, air, 0.05)
		# Spray falls on the spot he is about to hit.
		RiseFx.up(mark, RiseFx.crystal(), DEEP, STEAM, RiseFx.ring(9, CRACK_R * 0.8, Vector3(0.18, 0.34, 0.18), 0.4, air * 0.35), air * 0.65, 0.35)
		_steam(mark, _seep(10, Vector3(CRACK_R * 0.7, 0, CRACK_R * 0.7), air), 0.6, 0.3)


## Blowhole's landing: his weight stamps the crust down and it rears up all
## round him under a skirt of steam.
static func land(at: Vector3, r: float, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, 1.4)
	if root == null:
		return
	AbilityFx.ground_flash(root, rec, r, rec.accent)
	_plates(root, RiseFx.ring(10, r * 0.8, Vector3(r * 0.45, r * 0.55, r * 0.5), 0.75), 0.8)
	JetFx.burst(root, WATER, JetFx.ring(8, r * 0.65, r * 0.6, r * 0.95, 0.03, 0.7), 0.65)
	_steam(root, PuffFx.ring(13, r * 0.6, 0.8, r * 2.4, 0.6), 0.9, 0.55)
	_chips(root, 12, Vector3(0, 0.2, 0), {"ring": r * 0.5, "out": 3.5})


## Cryovolcano's zone: the outer edge and both inner ring lines on the floor,
## and in the middle a cone of ice that shoulders up and smokes until the last
## ring has gone.
static func volcano(at: Vector3, r: float, total: float, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, total + 0.5)
	if root == null:
		return
	var rng := _rng(at)
	for i in 9:
		var ang := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / 9.0
		var prev := Vector3(0, 0.07, 0)
		for k in 4:
			var d := r * float(k + 1) / 4.0 * 0.94
			var a2 := ang + rng.randf_range(-0.2, 0.2)
			var p := Vector3(cos(a2) * d, 0.07, sin(a2) * d)
			# Each fissure reaches a ring band just as that band erupts.
			AbilityFx._crack_seg(root, prev, p, rec.accent if k % 2 == 0 else rec.color, 0.08, RING_TIMES[mini(k, 2)] * 0.6)
			prev = p
	# The cone: slabs leaning in on each other round an open throat.
	_plates(root, RiseFx.ring(9, 0.85, Vector3(0.75, 0.95, 0.9), -0.6, 0.0, 0.3), total + 0.35)
	_plates(root, RiseFx.ring(11, 1.25, Vector3(0.7, 0.55, 0.8), -0.75, 0.08, 0.4), total + 0.3)
	AbilityFx.flash(root, Vector3(0, 0.8, 0), rec.accent, 1.0, total)
	var puffs := []
	for i in int(total * 9.0):
		var odd := RiseFx.odd(i * 3 + 1)
		puffs.append([Vector3(0, 0.8, -0.1), Vector3((odd - 0.5) * 1.6, 3.0 + odd, (RiseFx.odd(i) - 0.6) * 1.2), 0.6 + 0.4 * odd, total * i / (total * 9.0)])
	_steam(root, puffs, 0.95, 0.5)


## One Cryovolcano ring erupting between `inner` and `outer` meters: columns
## and rearing ice all round the band, and a shot from the throat.
static func ring(at: Vector3, inner: float, outer: float, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, 1.4)
	if root == null:
		return
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, outer, 0.3, 0.05)
	var mid := (inner + outer) * 0.5
	var band := maxf(outer - inner, 1.0)
	var count := clampi(int(TAU * mid / 1.35), 6, 24)
	var jets := JetFx.ring(count, mid, band * 0.72, band * 1.05, 0.0, 0.25)
	jets.append([Vector3(0, 0.6, 0), 1.3, 2.6 if inner < 0.1 else 1.6, 0.0])
	JetFx.burst(root, WATER, jets, 0.75)
	_plates(root, RiseFx.ring(count, mid + band * 0.12, Vector3(band * 0.36, band * 0.36, band * 0.42), 0.6, 0.02), 0.65)
	_steam(root, PuffFx.ring(count + 4, mid, band * 0.5, band * 1.2, 0.7, 0.05), 0.95, 0.45)
	_chips(root, clampi(count, 8, 20), Vector3(0, 0.2, 0), {"ring": mid, "out": 1.8, "up": 4.5})


# ------------------------------------------------------------- pieces

## Steam: white, with the cold sea's color underneath.
static func _steam(root: Node3D, puffs: Array, life: float, thick: float, look := {}) -> void:
	PuffFx.burst(root, SHADE, STEAM, puffs, life, thick, {"glow": 0.12, "rise": 0.6}.merged(look, true))


## `count` slow puffs leaking out of the ground over `secs`, within `half`.
static func _seep(count: int, half: Vector3, secs: float) -> Array:
	var out := []
	for i in count:
		var odd := RiseFx.odd(i * 5 + 2)
		out.append([Vector3((odd * 2.0 - 1.0) * half.x, 0.1, (RiseFx.odd(i * 11 + 3) * 2.0 - 1.0) * half.z), Vector3(0, 0.8 + odd, 0), 0.45 + 0.3 * odd, maxf(secs - 0.4, 0.05) * RiseFx.odd(i * 7)])
	return out


## Broken crust standing up out of the ground.
static func _plates(root: Node3D, pieces: Array, life: float) -> void:
	if _dress != null:
		_dress.call("plates", root, pieces, life)
		return
	RiseFx.up(root, RiseFx.slab(), DEEP, STEAM, pieces, life, 0.3)


## One plate at `at` tipped about `lean` radians toward `side` (+X or -X), no
## two alike.
static func _lifted(at: Vector3, side: float, size: float, lean: float, delay: float) -> Array:
	var odd := RiseFx.odd(int(at.z * 37.0) + int(side) * 5)
	lean *= 0.6 + 0.9 * odd
	size *= 0.6 + 0.7 * RiseFx.odd(int(at.z * 53.0))
	return [Transform3D(Basis(Vector3.UP, side * PI / 2.0 + 1.5 * (odd - 0.5)) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3(size * 1.2, size, size)), at), delay]


## Chips of ice thrown up from `at`.
static func _chips(root: Node3D, count: int, at: Vector3, opts := {}) -> void:
	if _dress != null:
		_dress.call("chips", root, count, at, opts)
		return
	TossFx.fling(root, TossFx.shard(), DEEP.lerp(STEAM, 0.65), STEAM, maxi(count, 3), at,
			{"size": 0.42, "out": 2.4, "up": 4.2, "life": 0.95, "heat": 0.5, "metal": 0.0, "rough": 0.25}.merged(opts, true))
