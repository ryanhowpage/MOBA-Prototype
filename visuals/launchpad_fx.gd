class_name LaunchpadFx
extends RefCounted
## Launchpad's own effects (Star Command, Voyager Test): rocket fire and
## launch-day hardware. Flame Trench roars a line of fire ahead of him;
## a launch pad's yellow ring and the flame column that throws an ally up;
## Ignition's exhaust plume and the dust crater where he comes down; Go for
## Launch's countdown ring with three lamps that light one by one (both
## teams see it), the exhaust trails of everyone riding up, and Touchdown's
## big landing ring. Safety yellow and rocket orange, white-hot cores.
## Presentation only: AbilityFx calls in here and nothing touches the
## simulation.
##
## Hooks (keyed on the recipe or the champion id "launchpad"):
##   AbilityFx.cast     cast() for launchpad:Q and launchpad:E
##   AbilityFx.passive  on_passive() for the kit's events (abilities/launchpad_kit.gd):
##                      pad_launch (dur), pad_land, ignition_land (px/pz),
##                      countdown (dur, r), liftoff (dur), touchdown (px/pz, r)
##                      (target = "tgt")

const YELLOW := Color(1.0, 0.82, 0.3)
const FLAME := Color(1.0, 0.52, 0.14)
const HOT := Color(1.0, 0.93, 0.7)
const SMOKE := Color(0.55, 0.5, 0.46)
## Numbers from the design, used when an event leaves one out.
const COUNT_SECS := 1.0
const COUNT_R := 5.0
const FLIGHT := 1.25
const TOUCH_R := 4.0
const LAND_R := 2.0


## True for a unit built from data/launchpad.tres.
static func is_launchpad(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "launchpad"


static func _ground(ev: Dictionary, u) -> Vector3:
	if ev.has("px") and ev.has("pz"):
		return Vector3(float(ev.px), 0.0, float(ev.pz))
	if ev.has("x") and ev.has("z"):
		return Vector3(float(ev.x), 0.0, float(ev.z))
	if AbilityFx._ok(u):
		var p: Vector3 = u.global_position
		return Vector3(p.x, 0.0, p.z)
	return Vector3.ZERO


# ------------------------------------------------------------------ casts

## Draws launchpad:Q and launchpad:E. Returns true when it handled the cast.
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	if not AbilityFx._ok(u):
		return false
	match str(ev.get("st", "")):
		"launchpad:Q":
			# Flame Trench: a roaring line of fire from his front lip toward
			# the aim (the burning ground itself is the ability's zone).
			var o := _ground({}, u)
			var aim := Vector3(float(ev.get("px", o.x)), 0.0, float(ev.get("pz", o.z)))
			var d := aim - o
			if d.length() < 0.3:
				d = -u.global_basis.z
				d.y = 0.0
			d = d.normalized()
			var root := AbilityFx.spawn_root(o, 1.2)
			if root != null:
				AbilityFx.flash(root, d * 0.8 + Vector3(0, 0.4, 0), HOT, 1.3, 0.2)
				AbilityFx.particles(root, {"tex": "smoke", "col": FLAME, "amount": 40, "life": 0.55,
					"speed": 9.0, "dir": d, "spread": 10.0, "size": 0.45, "grow": 1.8, "damping": 1.5,
					"once": true, "explosive": 0.4, "pos": d * 0.8 + Vector3(0, 0.35, 0)})
				AbilityFx.particles(root, {"tex": "spark", "col": HOT, "amount": 24, "life": 0.4,
					"speed": 10.0, "dir": d, "spread": 8.0, "size": 0.14, "once": true, "explosive": 0.4,
					"pos": d * 0.8 + Vector3(0, 0.35, 0)})
			return true
		"launchpad:E":
			# Ignition: the whole deck blasts off on four exhaust plumes.
			plume(u, 0.6, 1.0)
			return true
	return false


## Exhaust under a unit for `secs`: a flame cone, sparks and rolling smoke
## at the launch spot.
static func plume(u, secs: float, sc: float) -> void:
	var at := _ground({}, u)
	var root := AbilityFx.spawn_root(at, secs + 1.2)
	if root != null:
		AbilityFx.flash(root, Vector3(0, 0.3, 0), HOT, 1.8 * sc, 0.25)
		AbilityFx.shock_ring(root, Vector3.ZERO, YELLOW, 1.8 * sc, 0.4, 0.1)
		AbilityFx.particles(root, {"tex": "smoke", "col": Color(SMOKE, 0.55), "amount": 26, "life": 1.3,
			"speed": 2.6 * sc, "dir": Vector3.UP, "spread": 85.0, "size": 0.6 * sc, "grow": 2.4,
			"damping": 2.0, "once": true, "explosive": 1.0, "gravity": Vector3(0, 0.4, 0), "pos": Vector3(0, 0.2, 0)})
	var ride := AbilityFx.attach_root(u, secs)
	if ride != null:
		AbilityFx.particles(ride, {"tex": "smoke", "col": FLAME, "amount": 30, "life": 0.35, "speed": 5.0 * sc,
			"dir": Vector3.DOWN, "spread": 12.0, "size": 0.35 * sc, "grow": 1.6, "pos": Vector3(0, 0.2, 0)})


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:launchpad":
		return false
	var rec := FxCatalog.recipe("passive:launchpad")
	var t = ev.get("tgt")
	match str(ev.get("pe", "")):
		"pad_launch":
			if AbilityFx._ok(t):
				var root := AbilityFx.spawn_root(_ground({}, t), 1.2)
				if root != null:
					AbilityFx.pillar(root, Vector3.ZERO, FLAME, 3.0, 0.6, 0.5)
					AbilityFx.shock_ring(root, Vector3.ZERO, YELLOW, 1.4, 0.35, 0.08)
				trail(t, float(ev.get("dur", 0.6)), 0.7)
		"pad_land":
			if AbilityFx._ok(t):
				# Clear the Pad: a yellow safety ring settles round the lander.
				var root := AbilityFx.attach_root(t, 2.0)
				if root != null:
					AbilityFx.shock_ring(root, Vector3.ZERO, YELLOW, 1.1, 0.3, 0.08)
					var ring := AbilityFx._still_ring(root, Vector3.ZERO, Color(YELLOW, 0.55), 0.8, 0.06)
					var tw := ring.create_tween()
					tw.tween_interval(1.6)
					tw.tween_property(ring, "transparency", 1.0, 0.35)
		"ignition_land":
			land(_ground(ev, u), float(ev.get("r", LAND_R)), rec, 1.0)
		"countdown":
			if AbilityFx._ok(u):
				countdown(u, float(ev.get("dur", COUNT_SECS)), float(ev.get("r", COUNT_R)))
		"liftoff":
			if AbilityFx._ok(t):
				if t == u:
					plume(t, 0.5, 1.3)
				else:
					var root := AbilityFx.spawn_root(_ground({}, t), 1.0)
					if root != null:
						AbilityFx.flash(root, Vector3(0, 0.3, 0), HOT, 1.0, 0.2)
				trail(t, float(ev.get("dur", FLIGHT)), 1.0)
		"touchdown":
			land(_ground(ev, u), float(ev.get("r", TOUCH_R)), rec, 1.6)
		_:
			return false
	return true


## An exhaust trail riding a launched unit for its flight.
static func trail(t, secs: float, sc: float) -> void:
	var root := AbilityFx.attach_root(t, secs + 0.6)
	if root == null:
		return
	var p := AbilityFx.particles(root, {"tex": "smoke", "col": FLAME, "amount": 28, "life": 0.45,
		"speed": 2.0, "dir": Vector3.DOWN, "spread": 20.0, "size": 0.35 * sc, "grow": 2.0,
		"world": true, "pos": Vector3(0, 0.1, 0)})
	var s := AbilityFx.particles(root, {"tex": "smoke", "col": Color(SMOKE, 0.4), "amount": 20, "life": 1.0,
		"speed": 0.5, "dir": Vector3.DOWN, "spread": 40.0, "size": 0.5 * sc, "grow": 2.4,
		"world": true, "pos": Vector3(0, 0.0, 0)})
	root.get_tree().create_timer(maxf(secs, 0.05), false).timeout.connect(func() -> void:
		for e in [p, s]:
			if is_instance_valid(e):
				e.emitting = false)


## A landing: a white flash, a dust crater ring at `r` and debris.
static func land(at: Vector3, r: float, rec: Dictionary, sc: float) -> void:
	var root := AbilityFx.spawn_root(at, 1.5)
	if root == null:
		return
	AbilityFx.flash(root, Vector3(0, 0.4, 0), HOT, 1.6 * sc, 0.22)
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, r, 0.55, 0.14)
	AbilityFx.shock_ring(root, Vector3.ZERO, FLAME, r * 0.6, 0.4, 0.1)
	var scorch := AbilityFx._still_ring(root, Vector3.ZERO, Color(FLAME, 0.7), r, 0.08)
	var tw := scorch.create_tween()
	tw.tween_interval(0.3)
	tw.tween_property(scorch, "transparency", 1.0, 0.6)
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(SMOKE, 0.55), "amount": int(20 * sc), "life": 1.0,
		"speed": r * 1.6, "ring": [0.3, 0.6], "dir": Vector3.UP, "spread": 80.0, "size": 0.55, "grow": 2.0,
		"damping": 3.0, "once": true, "explosive": 1.0, "pos": Vector3(0, 0.2, 0)})
	AbilityFx.particles(root, {"tex": "shard", "col": Color(0.5, 0.45, 0.4), "amount": int(12 * sc), "life": 0.7,
		"speed": 4.0, "dir": Vector3.UP, "spread": 60.0, "size": 0.14, "gravity": Vector3(0, -12, 0),
		"once": true, "explosive": 1.0, "pos": Vector3(0, 0.2, 0)})


## Go for Launch: a yellow ring at the launch radius around him and three
## lamps on it that light one by one over the countdown, the ring flashing
## white at zero.
static func countdown(u, secs: float, r: float) -> void:
	var root := AbilityFx.attach_root(u, secs + 0.4)
	if root == null:
		return
	var ring := AbilityFx._still_ring(root, Vector3.ZERO, Color(YELLOW, 0.8), r, 0.03)
	var tw := ring.create_tween()
	tw.tween_interval(maxf(secs - 0.05, 0.05))
	tw.tween_property(ring, "scale", Vector3(r * 1.05, 1, r * 1.05), 0.05)
	tw.tween_property(ring, "transparency", 1.0, 0.3)
	for k in 3:
		var a := PI * 0.5 + TAU * k / 3.0
		var lamp := AbilityFx.sprite(Color(1.0, 0.3, 0.2), 0.7, "dot", Vector3(cos(a) * r, 0.5, sin(a) * r))
		lamp.transparency = 0.8
		root.add_child(lamp)
		var lt := lamp.create_tween()
		lt.tween_interval(secs * (k + 1) / 4.0)
		lt.tween_property(lamp, "transparency", 0.0, 0.05)
	AbilityFx.particles(root, {"tex": "smoke", "col": Color(SMOKE, 0.35), "amount": 16, "life": 1.0,
		"speed": 0.8, "ring": [0.5, 0.9], "dir": Vector3.UP, "spread": 60.0, "size": 0.5, "grow": 2.0,
		"pos": Vector3(0, 0.15, 0)})
