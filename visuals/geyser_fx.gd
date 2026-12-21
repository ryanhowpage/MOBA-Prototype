class_name GeyserFx
extends RefCounted
## Geyser's own effects (The Ice Moon, Voyager Test): glowing ice cracks that
## warn before they blow, white steam eruptions with ice shards, Crackline's
## jagged line and steam wall, Steam Mantle's vented steam dome and scald
## ring, Blowhole's steam column and frost landing, and Cryovolcano's zone
## with its three outward rings. Pale ice-cyan glow, white steam.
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
## Numbers from the design, used when an event leaves one out.
const CRACK_R := 1.5
const CRACK_DELAY := 1.25
const LINE_DELAY := 1.0
const LINE_WIDTH := 1.5
const MANTLE_SECS := 3.0
const MANTLE_SCALD_R := 2.0
const ZONE_R := 6.0
const RING_TIMES := [0.5, 1.0, 1.5]

## Crackline starts by caster: instance id -> {"to": far end, "from": start},
## so the steam wall rises along the same line the warning drew.
static var _lines := {}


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


## Crackline's start: the kit sends it ("sx", "sz"); else where Geyser
## stands; else (unseen caster) the far end, so nothing stretches across the map.
static func _line_start(ev: Dictionary, u, at: Vector3) -> Vector3:
	if ev.has("sx") and ev.has("sz"):
		return Vector3(float(ev.sx), 0.0, float(ev.sz))
	if AbilityFx._ok(u):
		return _ground({}, u)
	return at


static func _rng(at: Vector3) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(roundi(at.x * 10.0), roundi(at.z * 10.0)))
	return r


# ------------------------------------------------------------------ casts

## Draws geyser:Q/W/E/R. Returns true when it handled the cast.
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	match str(ev.get("st", "")):
		"geyser:Q":
			leg_slam(u, rec, 1.0)
			return true
		"geyser:W":
			steam_mantle(u, rec, float(ev.get("dur", MANTLE_SECS)))
			return true
		"geyser:E":
			# The column itself comes with the kit's "jet" event; the cast
			# adds the vent blast at his feet.
			leg_slam(u, rec, 0.7)
			var root := AbilityFx.attach_root(u, 1.0)
			if root != null:
				_steam(root, Vector3(0, 0.6, 0), 0.9, 18)
			return true
		"geyser:R":
			leg_slam(u, rec, 1.4)
			return true
	return false


## A leg slam at his feet: frost ring, a few shards, vent puffs.
static func leg_slam(u, rec: Dictionary, sc: float) -> void:
	if not AbilityFx._ok(u):
		return
	var o: Vector3 = u.global_position
	var root := AbilityFx.spawn_root(Vector3(o.x, 0.0, o.z), 1.0)
	if root == null:
		return
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 1.4 * sc, 0.35, 0.08)
	_shards(root, Vector3(0, 0.1, 0), 8 * sc, 0.6)
	_steam(root, Vector3(0, 0.7, -0.2), 0.6 * sc, 10)


## Steam Mantle: the vents blast open, a white steam dome wraps him and a
## faint scald ring marks the 2 m he burns while it lasts.
static func steam_mantle(u, rec: Dictionary, secs: float) -> void:
	var root := AbilityFx.attach_root(u, secs + 0.4)
	if root == null:
		return
	var watch := MantleWatch.new()
	watch.had_shield = u.shield > 0.0
	root.add_child(watch)
	AbilityFx.nova(root, Vector3(0, 0.6, 0), STEAM, 1.3, 0.5, 0.0)
	_steam(root, Vector3(0, 0.8, 0), 1.2, 26)
	var ring := AbilityFx._still_ring(root, Vector3.ZERO, Color(ICE, 0.55), MANTLE_SCALD_R, 0.04)
	var tw := ring.create_tween()
	tw.tween_property(ring, "transparency", 0.0, 0.1)
	tw.tween_interval(maxf(secs - 0.5, 0.1))
	tw.tween_property(ring, "transparency", 1.0, 0.4)
	# A slow steam swirl round the shell for the whole shield.
	var swirl := {"tex": "smoke", "col": Color(STEAM, 0.35), "add": false, "amount": 18, "life": 1.1,
		"speed": 0.5, "ring": [0.7, 1.0], "dir": Vector3.UP, "spread": 30.0, "size": 0.5, "grow": 1.8,
		"gravity": Vector3(0, 0.6, 0), "pos": Vector3(0, 0.4, 0)}
	# A weak ref: the swirl can be freed (a match ending) before the timer
	# fires, and a lambda that captured a freed node logs an error.
	var p_ref: WeakRef = weakref(AbilityFx.particles(root, swirl))
	root.get_tree().create_timer(maxf(secs - 0.3, 0.1), false).timeout.connect(func() -> void:
		var p = p_ref.get_ref()
		if p != null:
			p.emitting = false)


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
	var rec := FxCatalog.recipe("passive:geyser")
	var at := _ground(ev, u)
	match str(ev.get("pe", "")):
		"crack":
			crack(at, float(ev.get("r", CRACK_R)), float(ev.get("dur", CRACK_DELAY)), rec)
		"erupt":
			erupt(at, float(ev.get("r", CRACK_R)), rec, 1.0)
		"line":
			var from := _line_start(ev, u, at)
			if AbilityFx._ok(u):
				_lines[u.get_instance_id()] = {"to": at, "from": from}
			crackline(from, at, float(ev.get("r", LINE_WIDTH)), float(ev.get("dur", LINE_DELAY)), rec)
		"line_erupt":
			var from := _line_start(ev, u, at)
			if AbilityFx._ok(u):
				var saved: Dictionary = _lines.get(u.get_instance_id(), {})
				if not saved.is_empty() and Vector2(saved.to.x - at.x, saved.to.z - at.z).length() < 0.6:
					from = saved.from
				_lines.erase(u.get_instance_id())
			steam_wall(from, at, float(ev.get("r", LINE_WIDTH)), rec)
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
				var r := AbilityFx.attach_root(t, 0.8)
				if r != null:
					_steam(r, Vector3(0, 0.2, 0), 0.7, 10)
					AbilityFx.shock_ring(r, Vector3.ZERO, STEAM, 0.9, 0.3, 0.06)
		_:
			return false
	return true


## Thin Crust's crack: a glowing star of fissures that spreads over the
## warning time inside a dashed ring, steam seeping out, brightening just
## before it blows.
static func crack(at: Vector3, r: float, delay: float, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, delay + 0.25)
	if root == null:
		return
	var rng := _rng(at)
	var arms := 6
	for i in arms:
		var ang := TAU * (float(i) + rng.randf_range(-0.25, 0.25)) / float(arms)
		var prev := Vector3(0, 0.07, 0)
		var segs := 3
		for k in segs:
			var d := r * float(k + 1) / float(segs) * rng.randf_range(0.8, 1.0)
			var a2 := ang + rng.randf_range(-0.35, 0.35)
			var p := Vector3(cos(a2) * d, 0.07, sin(a2) * d)
			AbilityFx._crack_seg(root, prev, p, rec.accent if k < 2 else rec.color, 0.07, delay * 0.3 * float(k) / float(segs))
			prev = p
	var edge := AbilityFx._still_ring(root, Vector3.ZERO, Color(rec.accent, 0.5), r, 0.05)
	edge.transparency = 0.6
	var tw := edge.create_tween()
	tw.tween_property(edge, "transparency", 0.0, maxf(delay - 0.15, 0.05))
	# Seeping steam, then a hard bright pulse in the last 0.2 s.
	var seep := {"tex": "smoke", "col": Color(STEAM, 0.3), "add": false, "amount": 8, "life": 0.8,
		"speed": 0.4, "box": Vector3(r * 0.5, 0.02, r * 0.5), "dir": Vector3.UP, "spread": 20.0,
		"size": 0.35, "grow": 1.6, "gravity": Vector3(0, 0.8, 0), "pos": Vector3(0, 0.1, 0)}
	AbilityFx.particles(root, seep)
	var pulse := root.create_tween()
	pulse.tween_interval(maxf(delay - 0.2, 0.0))
	pulse.tween_callback(func() -> void:
		AbilityFx.flash(root, Vector3(0, 0.15, 0), rec.accent, r * 0.9, 0.2))


## A crack (or any small spot) erupting: steam pillar, ring, shards.
static func erupt(at: Vector3, r: float, rec: Dictionary, sc: float) -> void:
	var root := AbilityFx.spawn_root(at, 1.4)
	if root == null:
		return
	AbilityFx.pillar(root, Vector3.ZERO, STEAM, 2.8 * sc, r * 0.6, 0.5)
	AbilityFx.pillar(root, Vector3.ZERO, ICE, 2.0 * sc, r * 0.3, 0.4)
	AbilityFx.nova(root, Vector3(0, 0.4, 0), STEAM, r * 0.8, 0.35)
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, r * 1.1, 0.35, 0.1)
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(STEAM, 0.6), "add": false, "amount": 18,
		"life": 0.9, "speed": 5.0 * sc, "sphere": r * 0.25, "dir": Vector3.UP, "spread": 12.0,
		"size": 0.5 * sc, "grow": 2.0, "gravity": Vector3(0, -2.0, 0), "damping": 1.8, "once": true,
		"explosive": 0.7, "pos": Vector3(0, 0.2, 0)})
	AbilityFx.flash(root, Vector3(0, 0.5, 0), STEAM, r * 0.9, 0.2)
	_steam(root, Vector3(0, 0.6, 0), r * 0.6 * sc, 16)
	_shards(root, Vector3(0, 0.15, 0), 10 * sc, r * 0.4)


## Crackline's warning: a jagged cyan crack drawn fast from his feet to the
## far end, inside a faint band the width of the line, steam seeping along it.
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
	for i in steps:
		var z := -len * float(i + 1) / float(steps)
		var p := Vector3(rng.randf_range(-0.18, 0.18) * width, 0.07, z)
		AbilityFx._crack_seg(root, prev, p, rec.accent, 0.1, 0.25 * float(i) / float(steps))
		if i % 2 == 0:
			var side := -1.0 if rng.randf() < 0.5 else 1.0
			AbilityFx._crack_seg(root, p, p + Vector3(side * width * 0.4, 0.0, rng.randf_range(-0.3, 0.3)), rec.color, 0.05, 0.25 * float(i) / float(steps) + 0.03)
		prev = p
	# The band: two faint edge lines the width of the hit area, brightening.
	for side in [-1.0, 1.0]:
		var a: Vector3 = root.global_transform * Vector3(side * width * 0.5, 0.06, 0.0)
		var b: Vector3 = root.global_transform * Vector3(side * width * 0.5, 0.06, -len)
		AbilityFx.beam(a, b, Color(rec.accent, 0.6), delay, 0.04)
	var seep := {"tex": "smoke", "col": Color(STEAM, 0.28), "add": false, "amount": 14, "life": 0.7,
		"speed": 0.5, "box": Vector3(width * 0.25, 0.02, len * 0.5), "dir": Vector3.UP, "spread": 15.0,
		"size": 0.35, "grow": 1.6, "gravity": Vector3(0, 0.9, 0), "pos": Vector3(0, 0.1, -len * 0.5)}
	AbilityFx.particles(root, seep)


## Crackline's eruption: a wall of steam rising along the whole line, ice
## shards thrown up, a frost flash on the ground.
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
	var n := maxi(4, int(len / 1.0))
	for i in n:
		var z := -len * (float(i) + 0.5) / float(n)
		var tw := root.create_tween()
		tw.tween_interval(0.02 * i)
		tw.tween_callback(func() -> void:
			AbilityFx.pillar(root, Vector3(0, 0, z), STEAM, 2.2, width * 0.4, 0.45)
			AbilityFx.flash(root, Vector3(0, 0.4, z), rec.accent, width * 0.7, 0.18))
	var wall := {"tex": "smoke", "col": Color(STEAM, 0.55), "add": false, "amount": 40, "life": 0.9,
		"speed": 3.0, "box": Vector3(width * 0.3, 0.02, len * 0.5), "dir": Vector3.UP, "spread": 12.0,
		"size": 0.6, "grow": 2.2, "gravity": Vector3(0, -1.5, 0), "damping": 2.0, "once": true,
		"explosive": 0.6, "pos": Vector3(0, 0.1, -len * 0.5)}
	AbilityFx.particles(root, wall)
	var shards := {"tex": "shard", "col": STEAM, "pos": Vector3(0, 0.15, -len * 0.5), "amount": int(len * 4.0),
		"life": 0.7, "speed": 4.5, "dir": Vector3.UP, "spread": 25.0, "size": 0.14, "gravity": Vector3(0, -9, 0),
		"once": true, "box": Vector3(width * 0.3, 0.05, len * 0.45), "explosive": 0.8}
	AbilityFx.particles(root, shards).angular_velocity_max = 300.0


## Blowhole's take-off: a tall steam column where he stood and a frost
## landing ring (hazard look, both teams) at the spot for the air time.
static func jet(u, dest: Vector3, air: float, rec: Dictionary) -> void:
	if AbilityFx._ok(u):
		var o: Vector3 = u.global_position
		var root := AbilityFx.spawn_root(Vector3(o.x, 0.0, o.z), 1.4)
		if root != null:
			AbilityFx.pillar(root, Vector3.ZERO, STEAM, 4.5, 0.7, 0.7)
			AbilityFx.pillar(root, Vector3.ZERO, ICE, 3.0, 0.35, 0.5)
			AbilityFx.shock_ring(root, Vector3.ZERO, STEAM, 1.4, 0.4, 0.1)
			var col := {"tex": "smoke", "col": Color(STEAM, 0.6), "add": false, "amount": 30, "life": 0.9,
				"speed": 6.0, "sphere": 0.3, "dir": Vector3.UP, "spread": 8.0, "size": 0.55, "grow": 2.0,
				"gravity": Vector3(0, -2.0, 0), "damping": 1.5, "once": true, "explosive": 0.4, "pos": Vector3(0, 0.2, 0)}
			AbilityFx.particles(root, col)
	var mark := AbilityFx.spawn_root(dest, air + 0.1)
	if mark != null:
		AbilityFx._still_ring(mark, Vector3.ZERO, Color(rec.accent, 0.8), CRACK_R, 0.06)
		AbilityFx.collapse_ring(mark, Vector3.ZERO, STEAM, CRACK_R, air, 0.05)


## Blowhole's landing: a frost ring, a crunch of shards and a steam puff.
static func land(at: Vector3, r: float, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, 1.2)
	if root == null:
		return
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, r * 1.2, 0.4, 0.12)
	AbilityFx.shock_ring(root, Vector3.ZERO, STEAM, r * 0.8, 0.3, 0.06)
	AbilityFx.ground_flash(root, rec, r, rec.accent)
	_shards(root, Vector3(0, 0.12, 0), 14, r * 0.5)
	_steam(root, Vector3(0, 0.4, 0), r * 0.5, 12)


## Cryovolcano's zone: the outer edge and both inner ring lines, fissures
## radiating from the center, all brightening until the last ring.
static func volcano(at: Vector3, r: float, total: float, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, total + 0.4)
	if root == null:
		return
	var edge := AbilityFx._still_ring(root, Vector3.ZERO, Color(rec.accent, 0.85), r, 0.035)
	for k in [1, 2]:
		AbilityFx._still_ring(root, Vector3.ZERO, Color(rec.color, 0.5), r * k / 3.0, 0.03)
	var rng := _rng(at)
	for i in 9:
		var ang := TAU * (float(i) + rng.randf_range(-0.3, 0.3)) / 9.0
		var prev := Vector3(0, 0.07, 0)
		for k in 4:
			var d := r * float(k + 1) / 4.0
			var a2 := ang + rng.randf_range(-0.2, 0.2)
			var p := Vector3(cos(a2) * d, 0.07, sin(a2) * d)
			# Each fissure reaches a ring band just as that band erupts.
			AbilityFx._crack_seg(root, prev, p, rec.accent if k % 2 == 0 else rec.color, 0.08, RING_TIMES[mini(k, 2)] * 0.6)
			prev = p
	var tw := edge.create_tween()
	tw.tween_property(edge, "transparency", 0.3, 0.1)
	tw.tween_property(edge, "transparency", 0.0, maxf(total - 0.1, 0.1))
	_steam(root, Vector3(0, 0.3, 0), 1.0, 14)


## One Cryovolcano ring erupting between `inner` and `outer` meters: a
## shockwave out to the edge and steam jets all round the band.
static func ring(at: Vector3, inner: float, outer: float, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, 1.4)
	if root == null:
		return
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, outer, 0.35, 0.12)
	AbilityFx.shock_ring(root, Vector3.ZERO, STEAM, outer * 0.97, 0.45, 0.05)
	var mid := (inner + outer) * 0.5
	var band := maxf(outer - inner, 1.0)
	var jets := maxi(5, int(TAU * mid / 1.4))
	var rng := _rng(at + Vector3(outer, 0, 0))
	for i in jets:
		var ang := TAU * (float(i) + rng.randf_range(-0.2, 0.2)) / float(jets)
		var d := mid + rng.randf_range(-0.3, 0.3) * band
		var p := Vector3(cos(ang) * d, 0.0, sin(ang) * d)
		AbilityFx.pillar(root, p, STEAM, rng.randf_range(1.6, 2.4), 0.45, 0.4)
	if inner < 0.1:
		AbilityFx.pillar(root, Vector3.ZERO, STEAM, 3.0, 0.8, 0.5)
	var puff := {"tex": "smoke", "col": Color(STEAM, 0.5), "add": false, "amount": 18 + jets * 2, "life": 0.9,
		"speed": 2.4, "ring": [maxf(inner, 0.2), outer], "dir": Vector3.UP, "spread": 18.0, "size": 0.6,
		"grow": 2.0, "gravity": Vector3(0, -1.0, 0), "damping": 2.0, "once": true, "explosive": 0.6,
		"pos": Vector3(0, 0.1, 0)}
	AbilityFx.particles(root, puff)
	var shards := {"tex": "shard", "col": STEAM, "pos": Vector3(0, 0.15, 0), "amount": 10 + jets,
		"life": 0.7, "speed": 4.0, "dir": Vector3.UP, "spread": 30.0, "size": 0.14, "gravity": Vector3(0, -9, 0),
		"once": true, "ring": [maxf(inner, 0.2), outer], "explosive": 0.8}
	AbilityFx.particles(root, shards).angular_velocity_max = 300.0


# ------------------------------------------------------------- pieces

## A puff of white steam rising from `pos`.
static func _steam(root: Node3D, pos: Vector3, sc: float, amount: int) -> void:
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(STEAM, 0.55), "add": false, "amount": amount,
		"life": 0.8, "speed": 2.2 * sc, "sphere": 0.2 * sc, "dir": Vector3.UP, "spread": 35.0,
		"size": 0.45 * sc, "grow": 2.0, "gravity": Vector3(0, -1.0, 0), "damping": 2.0, "once": true,
		"explosive": 0.7, "pos": pos})


## Ice shards thrown up from `pos`.
static func _shards(root: Node3D, pos: Vector3, amount: float, spread_r: float) -> void:
	var s := {"tex": "shard", "col": STEAM, "pos": pos, "amount": maxi(int(amount), 3), "life": 0.65,
		"speed": 3.6, "dir": Vector3.UP, "spread": 35.0, "size": 0.13, "gravity": Vector3(0, -9, 0),
		"once": true, "sphere": maxf(spread_r, 0.1), "explosive": 0.85}
	AbilityFx.particles(root, s).angular_velocity_max = 300.0
