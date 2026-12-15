class_name FlybyFx
extends RefCounted
## Flyby's own effects (Halcyon, Voyager Test): orbital mechanics in violet.
## Gravity Assist's slingshot ring and speed streak when a dash grazes an
## enemy, and the charged hit after it; Escape Velocity's loop (a ring of
## light around the target while she swings behind), the kick's arc to its
## landing point with a comet trail on the flung Voyager, a crash ring on
## landing (bigger and with debris when it hits a wall) and a flash on
## everyone it bowls through. Indigo and pale violet, white cores.
## Presentation only: AbilityFx calls in here and nothing touches the
## simulation.
##
## Hooks (keyed on the recipe or the champion id "flyby"):
##   AbilityFx.cast     cast() for flyby:Q, flyby:E and flyby:R
##   AbilityFx.passive  on_passive() for the kit's events (abilities/flyby_kit.gd):
##                      assist, assist_hit, orbit_loop (dur), kick (dur, px/pz),
##                      kick_land (wall), kick_hit (target = "tgt")

const VIOLET := Color(0.66, 0.62, 1.0)
const INDIGO := Color(0.3, 0.28, 0.75)
const WHITE := Color(0.95, 0.95, 1.0)
const LOOP_SECS := 0.4
const KICK_SECS := 0.5


## True for a unit built from data/flyby.tres.
static func is_flyby(u) -> bool:
	return u != null and is_instance_valid(u) and FxCatalog.champion_id(u) == "flyby"


# ------------------------------------------------------------------ casts

## Draws flyby:Q, flyby:E and flyby:R. Returns true when it handled the cast.
static func cast(ev: Dictionary, u, rec: Dictionary) -> bool:
	if not AbilityFx._ok(u):
		return false
	match str(ev.get("st", "")):
		"flyby:Q", "flyby:R":
			# A dash: the rings flare and a violet streak follows her.
			var root := AbilityFx.spawn_root(u.global_position, 0.8)
			if root != null:
				AbilityFx.flash(root, Vector3(0, 0.9, 0), rec.accent, 1.2, 0.2)
				AbilityFx.shock_ring(root, Vector3.ZERO, rec.color, 1.2, 0.3, 0.06)
			AbilityFx.dash_trail(u, rec)
			return true
		"flyby:E":
			# Retroburn: a back-flip on a retro burn, a puff of exhaust ahead.
			var root := AbilityFx.spawn_root(u.global_position, 1.0)
			if root != null:
				var f: Vector3 = -u.global_basis.z
				f.y = 0.0
				AbilityFx.flash(root, f * 0.4 + Vector3(0, 0.8, 0), WHITE, 1.3, 0.2)
				AbilityFx.particles(root, {"tex": "smoke", "col": Color(VIOLET, 0.6), "amount": 18, "life": 0.6,
					"speed": 4.0, "dir": f, "spread": 25.0, "size": 0.35, "grow": 1.8, "damping": 3.0,
					"once": true, "explosive": 1.0, "pos": Vector3(0, 0.8, 0)})
			AbilityFx.dash_trail(u, rec)
			return true
	return false


# --------------------------------------------------------------- passives

## The kit's passive events. Returns true when handled.
static func on_passive(ev: Dictionary, u) -> bool:
	if str(ev.get("st", "")) != "passive:flyby":
		return false
	var rec := FxCatalog.recipe("passive:flyby")
	var t = ev.get("tgt")
	match str(ev.get("pe", "")):
		"assist":
			assist(u, t, rec)
		"assist_hit":
			if AbilityFx._ok(t):
				var root := AbilityFx.attach_root(t, 0.6)
				if root != null:
					AbilityFx.flash(root, Vector3(0, 1.0, 0), VIOLET, 1.2, 0.18)
					AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 1.0, 0.3, 0.07)
		"orbit_loop":
			if AbilityFx._ok(t):
				orbit_loop(t, float(ev.get("dur", LOOP_SECS)))
		"kick":
			if AbilityFx._ok(t):
				kick(t, ev, float(ev.get("dur", KICK_SECS)))
		"kick_land":
			var at := Vector3.ZERO
			if AbilityFx._ok(t):
				at = t.global_position
			elif ev.has("x"):
				at = Vector3(float(ev.x), 0.0, float(ev.z))
			kick_land(Vector3(at.x, 0.0, at.z), bool(ev.get("wall", false)), rec)
		"kick_hit":
			if AbilityFx._ok(t):
				var root := AbilityFx.attach_root(t, 0.6)
				if root != null:
					AbilityFx.flash(root, Vector3(0, 0.9, 0), WHITE, 1.3, 0.2)
					AbilityFx.shock_ring(root, Vector3.ZERO, VIOLET, 1.2, 0.3, 0.08)
		_:
			return false
	return true


## Gravity Assist: a slingshot ring round the enemy she grazed and a burst
## of speed streaks off her.
static func assist(u, t, rec: Dictionary) -> void:
	if AbilityFx._ok(t):
		var root := AbilityFx.attach_root(t, 0.7)
		if root != null:
			var ring := AbilityFx._still_ring(root, Vector3(0, 0.6, 0), Color(VIOLET, 0.8), 1.0, 0.06)
			ring.rotation.x = 0.5
			var tw := ring.create_tween().set_parallel()
			tw.tween_property(ring, "rotation:y", TAU, 0.5)
			tw.tween_property(ring, "transparency", 1.0, 0.5)
	if AbilityFx._ok(u):
		var root := AbilityFx.attach_root(u, 0.8)
		if root != null:
			AbilityFx.particles(root, {"tex": "spark", "col": rec.accent, "amount": 14, "life": 0.4,
				"speed": 2.5, "dir": Vector3.BACK, "spread": 25.0, "size": 0.2, "once": true,
				"explosive": 0.6, "pos": Vector3(0, 0.8, 0)})


## Escape Velocity's loop: a tilted ring of light whips once round the
## target while she swings behind it.
static func orbit_loop(t, secs: float) -> void:
	var root := AbilityFx.attach_root(t, secs + 0.3)
	if root == null:
		return
	var pivot := Node3D.new()
	pivot.position = Vector3(0, 0.9 * AbilityFx._scale(t), 0)
	pivot.rotation = Vector3(0.35, 0, 0.2)
	root.add_child(pivot)
	var ring := AbilityFx._still_ring(pivot, Vector3(0, -0.07, 0), Color(VIOLET, 0.9), 1.1, 0.05)
	var comet := AbilityFx.sprite(WHITE, 0.6, "dot", Vector3(1.1, 0, 0))
	pivot.add_child(comet)
	var tw := pivot.create_tween()
	tw.tween_property(pivot, "rotation:y", TAU, maxf(secs, 0.1))
	var fade := ring.create_tween()
	fade.tween_interval(maxf(secs - 0.1, 0.05))
	fade.tween_property(ring, "transparency", 1.0, 0.25)


## The kick: a dashed arrow on the ground to the landing point and a comet
## trail on the flung Voyager for the flight.
static func kick(t, ev: Dictionary, secs: float) -> void:
	var from: Vector3 = t.global_position
	var root := AbilityFx.spawn_root(Vector3(from.x, 0.0, from.z), 0.9)
	if root != null:
		AbilityFx.flash(root, Vector3(0, 0.9, 0), WHITE, 1.6, 0.2)
		AbilityFx.nova(root, Vector3(0, 0.9, 0), VIOLET, 1.0, 0.3)
	if ev.has("px"):
		var to := Vector3(float(ev.px), 0.05, float(ev.pz))
		AbilityFx.beam(Vector3(from.x, 0.1, from.z), to, Color(VIOLET, 0.8), secs + 0.2, 0.06)
	var ride := AbilityFx.attach_root(t, secs + 0.5)
	if ride == null:
		return
	var p := AbilityFx.particles(ride, {"tex": "dot", "col": VIOLET, "amount": 40, "life": 0.4, "speed": 0.3,
		"dir": Vector3.UP, "spread": 180.0, "size": 0.35, "world": true, "pos": Vector3(0, 0.8, 0)})
	ride.get_tree().create_timer(maxf(secs, 0.05), false).timeout.connect(func() -> void:
		if is_instance_valid(p):
			p.emitting = false)


## The kicked Voyager lands: a violet crash ring, or a hard white impact
## with debris when a wall stopped it.
static func kick_land(at: Vector3, wall: bool, rec: Dictionary) -> void:
	var root := AbilityFx.spawn_root(at, 1.2)
	if root == null:
		return
	var sc := 1.4 if wall else 1.0
	AbilityFx.flash(root, Vector3(0, 0.6, 0), WHITE if wall else VIOLET, 1.4 * sc, 0.2)
	AbilityFx.shock_ring(root, Vector3.ZERO, rec.accent, 1.5 * sc, 0.4, 0.1)
	if wall:
		AbilityFx.particles(root, {"tex": "shard", "col": Color(0.55, 0.55, 0.62), "amount": 16, "life": 0.7,
			"speed": 4.0, "dir": Vector3.UP, "spread": 70.0, "size": 0.15, "gravity": Vector3(0, -12, 0),
			"once": true, "explosive": 1.0, "pos": Vector3(0, 0.6, 0)})
