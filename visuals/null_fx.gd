class_name NullFx
extends RefCounted
## Looks for Null's reworked Event Void (data/null.tres R): a burst ultimate
## with 1/2/3 charges by rank (+1 with Event Horizon), each recast inside a
## 5 s window. Each cast tears the void wider than the last, the charges left
## orbit Null as small void shards until the window closes, the last charge
## slams the horizon shut, and Quick Collapse's free recasts burn white-hot.
## Presentation only, from AbilityFx primitives and the "null:R" recipe.
##
## Contract with FxDirector.describe (a "cast" event for a burst ability):
##   bn  which charge this cast spent (1 = the opener)
##   bt  how many charges the burst holds (talents included)
##   bw  the recast window in seconds
##   qc  true on a Quick Collapse recast (free, +20% damage)
## All additive keys: an older client draws the plain recipe flash. Online
## puppets get them from the server's event, so every screen shows the same
## charge count without a snapshot bit.

## Quick Collapse's white-hot rim and its magenta spark.
const QUICK := Color("FFE6FF")
const QUICK_SPARK := Color("FF4AC7")
## The horizon closing on the last charge: a deep violet core.
const HORIZON := Color("4A1A8C")
## Seconds after the cast that the dash lands (7 m at 40 m/s, plus a frame).
const LAND_DELAY := 0.2


## Draws Event Void's cast on top of the recipe flash. True when it was Null's.
static func cast(ev: Dictionary, u, rec: Dictionary, root: Node3D) -> bool:
	if ev.get("st", "") != "null:R":
		return false
	var bt := maxi(int(ev.get("bt", 1)), 1)
	var bn := clampi(int(ev.get("bn", bt)), 1, bt)
	var quick := bool(ev.get("qc", false))
	var final := bn >= bt
	var sc := AbilityFx._scale(u)
	# 0 on the opener, 1 on the last charge of a 4-charge Event Horizon burst.
	var step := float(bn - 1) / 3.0
	var col: Color = Color(_hole(true, rec)[2]) if quick else rec.color
	# The tear at the take-off point: wider and brighter with every charge.
	RiftFx.open(root, _hole(quick, rec), [[Vector3(0, -0.05, -0.15), (0.95 + 0.6 * step) * sc, Vector3(-0.15, 2.7 + 0.9 * step, 0) * sc, 0.0]], 0.6, {"rag": 0.8, "stars": 0.35})
	AbilityFx.collapse_ring(root, Vector3(0, 0.05, 0), col, (1.6 + 0.6 * step * 3.0) * sc, 0.32, 0.08 + 0.04 * step)
	if quick:
		_quick_sparks(root, rec, sc)
	charges(u, bt - bn if not final else 0, float(ev.get("bw", 5.0)), rec)
	_land_later(u, rec, bn, bt, quick, sc)
	return true


## Event Void cast by a Null the viewer can't see: nothing drawn at the
## take-off spot, but the charge count stays right (the shards ride on Null
## and hide with it) and the landing still draws if Null arrives in sight.
static func cast_unseen(ev: Dictionary, u, rec: Dictionary) -> void:
	var bt := maxi(int(ev.get("bt", 1)), 1)
	var bn := clampi(int(ev.get("bn", bt)), 1, bt)
	charges(u, bt - bn, float(ev.get("bw", 5.0)), rec)
	_land_later(u, rec, bn, bt, bool(ev.get("qc", false)), AbilityFx._scale(u))


## The dash lands: an implosion where Null arrives. Drawn where Null is, and
## only if the viewer still sees Null, so it never gives away a hidden spot.
static func _land_later(u, rec: Dictionary, bn: int, bt: int, quick: bool, sc: float) -> void:
	if not AbilityFx._ok(u):
		return
	var who: WeakRef = weakref(u)
	u.get_tree().create_timer(LAND_DELAY, false).timeout.connect(func() -> void:
		var n = who.get_ref()
		if n == null or not AbilityFx.viewer_sees(n):
			return
		var p: Vector3 = n.global_position
		var root := AbilityFx.spawn_root(Vector3(p.x, 0.0, p.z), 1.4)
		if root == null:
			return
		land(root, rec, bn, bt, quick, sc))


## The landing implosion for charge `bn` of `bt`.
static func land(root: Node3D, rec: Dictionary, bn: int, bt: int, quick: bool, sc: float) -> void:
	var col: Color = Color(_hole(true, rec)[2]) if quick else rec.color
	var r := (1.5 + 0.25 * float(bn - 1)) * sc
	# A hole opens where Null stops, and light runs around it as it falls in.
	RiftFx.sun(root, _hole(quick, rec), [[Vector3(0, 1.15 * sc, -0.1), (1.15 + 0.2 * float(bn - 1)) * sc, Vector3.UP, 0.0]], 0.6, {"halo": 1.3, "rag": 0.8, "stars": 0.4})
	var disc := []
	for i in 3:
		disc.append([Transform3D(Basis(Vector3.BACK, 0.32 - 0.1 * i) * Basis.from_scale(Vector3.ONE * r * (1.25 - 0.15 * i)), Vector3(0, 1.1 * sc, 0)), 0.05 * i, 0.2 * sc])
	StrandFx.up(root, StrandFx.arc(4.6), StrandFx.tint(col), disc, 0.5, {"swell": Vector2(1.15, 0.35), "spin": 13.0})
	AbilityFx.burst(root, Vector3(0, 0.9 * sc, 0), rec, 0.7 + 0.15 * float(bn))
	if quick:
		AbilityFx.shock_ring(root, Vector3(0, 0.1, 0), Color(_hole(true, rec)[1]), r, 0.3, 0.05)
		_quick_sparks(root, rec, sc)
	if bn >= bt and bt > 1:
		horizon_close(root, rec, bt, sc)


## The last charge: the horizon slams shut. A dark core swallows a bright
## flash, then a wide violet shockwave rolls out. Bigger with more charges.
static func horizon_close(root: Node3D, rec: Dictionary, bt: int, sc: float) -> void:
	var w := (2.2 + 0.4 * float(bt)) * sc
	AbilityFx.collapse_ring(root, Vector3(0, 0.06, 0), rec.accent if rec.has("skin") else HORIZON.lightened(0.3), w, 0.28, 0.16)
	# Slits of void lean in from all around and shut together.
	RiftFx.open(root, _hole(false, rec), RiftFx.ring(12, w * 0.62, 0.42 * sc, 2.3 * sc, -0.45), 0.55, {"rag": 0.8, "stars": 0.35})
	# A weak reference: the root can be freed before the timer fires (the
	# loading screen's warm-up frees it after one frame), and a lambda that
	# captures a freed node logs an error when called.
	var root_ref: WeakRef = weakref(root)
	root.get_tree().create_timer(0.28, false).timeout.connect(func() -> void:
		var r = root_ref.get_ref()
		if r != null and is_instance_valid(r):
			AbilityFx.shock_ring(r, Vector3(0, 0.08, 0), rec.color, w * 1.4, 0.55, 0.12)
			AbilityFx.shock_ring(r, Vector3(0, 0.12, 0), rec.accent, w, 0.4, 0.06))


## What the void looks like through a tear: white-hot around a Quick Collapse.
static func _hole(quick: bool, rec: Dictionary) -> Array:
	var kit := FxKit.for_rec(rec)
	return (kit.kit if kit is ToneKit else kit).hole(quick)


## Quick Collapse: white-hot sparks spraying up and out.
static func _quick_sparks(root: Node3D, rec: Dictionary, sc: float) -> void:
	var hot := _hole(true, rec)
	AbilityFx.particles(root, {"pos": Vector3(0, 0.6 * sc, 0), "col": Color(hot[2]), "tex": "spark", "amount": 18, "life": 0.35,
		"speed": 5.0 * sc, "size": 0.12 * sc, "spread": 70.0, "once": true})
	AbilityFx.particles(root, {"pos": Vector3(0, 0.6 * sc, 0), "col": Color(hot[1]), "amount": 10, "life": 0.45,
		"speed": 3.5 * sc, "size": 0.16 * sc, "spread": 90.0, "once": true})


# ------------------------------------------------------------ charge shards

## Shows `left` void shards orbiting Null for `window` seconds (0 clears
## them). Each cast replaces the count, so the orbit always matches the
## charges Null still has. Rides on the unit, so fog hides it with Null.
static func charges(u, left: int, window: float, rec := {}) -> void:
	if not AbilityFx._ok(u):
		return
	var s: ChargeShards = u.get_node_or_null("NullCharges")
	if left > 0 and u.get("alive") == false:
		return
	if left <= 0:
		if s != null:
			s.pop()
		return
	if s == null:
		if rec.is_empty():
			rec = FxCatalog.recipe("null:R")
		s = ChargeShards.new()
		s.name = "NullCharges"
		s.rec = rec
		s.sc = AbilityFx._scale(u)
		u.add_child(s)
	s.set_count(left, window)


## The shards left in an Event Void burst, circling Null's chest. They spin
## faster and flicker as the window runs out, then fade.
class ChargeShards extends Node3D:
	var rec: Dictionary
	var sc := 1.0
	var count := 0
	var _left := 0.0
	var _window := 5.0
	var _spin := 0.0
	var _shards: Array[MeshInstance3D] = []
	var _popping := false

	func set_count(n: int, window: float) -> void:
		position = Vector3(0, 1.1 * sc, 0)
		while _shards.size() < n:
			var m := AbilityFx.sprite(rec.color, 0.45 * sc, "dot", Vector3.ZERO)
			# A splinter of void inside the glow.
			var chip := AbilityFx._mesh(m, RiseFx.crystal(), DarkRelay.glow_mat(rec.color, 1.4), Vector3(0, -0.19, 0) * sc, Vector3(0, 0, 0))
			chip.scale = Vector3(0.13, 0.38, 0.13) * sc
			add_child(m)
			_shards.append(m)
		count = n
		_window = maxf(window, 0.5)
		_left = _window
		for i in _shards.size():
			_shards[i].visible = i < count
			_shards[i].scale = Vector3.ONE

	## The burst ended (or Null died): the shards fall in and vanish. The
	## node gives up its name at once, so a new burst builds fresh shards
	## instead of reviving these ones mid-fade.
	func pop() -> void:
		if _popping:
			return
		_popping = true
		count = 0
		name = "NullChargesFading"
		var tw := create_tween().set_parallel()
		for m in _shards:
			tw.tween_property(m, "scale", Vector3.ONE * 0.05, 0.15)
		tw.chain().tween_callback(queue_free)

	func _process(delta: float) -> void:
		if count <= 0:
			return
		var holder := get_parent()
		if holder == null or not is_instance_valid(holder) or holder.get("alive") == false:
			pop()
			return
		_left -= delta
		if _left <= 0.0:
			pop()
			return
		var urgency := 1.0 - _left / _window
		_spin += delta * (2.0 + 4.0 * urgency)
		var r := 0.62 * sc
		var flicker := 1.0 if _left > 1.0 else (0.55 + 0.45 * absf(sin(_left * 18.0)))
		for i in count:
			var a := _spin + TAU * float(i) / float(count)
			var m := _shards[i]
			m.position = Vector3(cos(a) * r, sin(_spin * 1.3 + float(i)) * 0.1 * sc, sin(a) * r)
			var mat := m.material_override as StandardMaterial3D
			if mat != null:
				var c: Color = rec.accent if urgency > 0.7 else rec.color
				mat.albedo_color = Color(c.r * 1.6, c.g * 1.6, c.b * 1.6, 0.95 * flicker)
