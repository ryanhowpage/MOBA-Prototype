class_name PayloadKit
extends RefCounted
## Payload, the Kestrel orbital spotter: every strike she calls lands a beat
## after a visible warning.
##   Laser Designator (passive "designator", trigger attack_count): every 3rd
##       attack paints the target; a strike follows it and lands strike_delay
##       later as ability damage (DelayedStrike "unit" mode, as_ability).
##   Paint (Q, kind "paint"): a ground spot struck after `delay`; recast within
##       recast_window for up to paint_spots spots. Overlapping spots never hit
##       a unit twice at once, and a later strike of the same cast on the same
##       unit deals paint_repeat_mult.
##   Overwatch (W): attack speed, and every strike of hers lands strike_cut
##       sooner while it lasts, pending ones included (DelayedStrike reads it).
##   Evac (E): dash, leaving a slow zone where she started.
##   Danger Close (R): kind "delayed_shot" (Tachyon's Lead Shot engine).

## Seconds within which two strikes count as "the same moment" (overlap).
const SAME_MOMENT := 0.05


static func owns(c) -> bool:
	return c != null and c.get("data") != null and c.data.passive != null and c.data.passive.effect == "designator"


static func handles(kind: String) -> bool:
	return kind in ["paint", "overwatch", "evac"]


## The AbilityData the Laser Designator strike hits with (ability damage).
static func strike_ability(c) -> AbilityData:
	if c.payload_strike_hit == null:
		var a := AbilityData.new()
		a.key = "passive"
		a.display_name = c.data.passive.display_name
		a.damage_type = "kinetic"
		c.payload_strike_hit = a
	return c.payload_strike_hit


## Seconds every strike of `c` lands sooner right now (Overwatch).
static func strike_cut(c) -> float:
	if c == null or not is_instance_valid(c) or c.get("timed_stats") == null or not c.timed_stats.has("overwatch"):
		return 0.0
	var w: AbilityData = c.abilities.get("W")
	return w.strike_cut if w != null else 0.0


## Laser Designator: paints `t`; it is struck strike_delay later.
static func paint_target(c, t) -> void:
	if t == null or not is_instance_valid(t) or not t.alive or t.team == c.team or t.is_structure or t.is_ward:
		return
	var p: PassiveData = c.data.passive
	var strike := DelayedStrike.new()
	strike.setup_unit(c, t, p.amount_for(c), Unit.DMG_KINETIC, p.strike_delay, strike_ability(c))
	strike.as_ability = true
	strike.fx_style = "passive:%s/strike" % FxCatalog.champion_id(c)
	Game.world.add_child(strike)
	strike.global_position = Vector3(t.global_position.x, 0.0, t.global_position.z)
	Game.emit_fx("passive", c, null, {"target": t, "effect": "paint"})


static func execute(c, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.kind:
		"paint":
			c.payload_paint_cast += 1
			c.payload_paint_hits.clear()
			c.payload_paint_left = maxi(a.paint_spots - 1, 0)
			place_spot(c, a, point)
		"overwatch":
			c.add_timed_stats("overwatch", {"attack_speed_pct": a.attack_speed_pct}, a.duration)
			Game.emit_fx("buffed", c, null, {"ability": a, "source": c})
		"evac":
			var origin: Vector3 = c.global_position
			var zone := FieldEffect.new()
			zone.setup(c, 0.0, a)
			Game.world.add_child(zone)
			zone.global_position = Vector3(origin.x, 0.0, origin.z)
			var distance := clampf(Game.flat_dist(origin, point), 1.0, a.cast_range)
			c.start_dash(Game.clamp_near(origin, origin + dir * distance), a.speed)


## A Paint recast: one more spot while any are left. True if it placed one.
static func recast(c, a: AbilityData, point: Vector3) -> bool:
	if c.payload_paint_left <= 0 or AbilityRunner.why_no_target(c, a, point) != "":
		return false
	ReactorPage.on_ability_cast(c, a)
	c.payload_paint_left -= 1
	place_spot(c, a, point)
	return true


## Whether the Paint recast window should stay open after a recast.
static func keeps_recast(c, a: AbilityData) -> bool:
	return a.kind == "paint" and c.payload_paint_left > 0


static func place_spot(c, a: AbilityData, point: Vector3) -> void:
	var origin: Vector3 = c.global_position
	var target := Vector3(point.x, 0.0, point.z)
	if Game.flat_dist(origin, target) > a.cast_range:
		var dir: Vector3 = (target - Vector3(origin.x, 0.0, origin.z))
		dir = Vector3.FORWARD if dir.is_zero_approx() else dir.normalized()
		target = Vector3(origin.x, 0.0, origin.z) + dir * a.cast_range
	var strike := DelayedStrike.new()
	strike.setup_point(c, AbilityRunner.scaled_damage(c, a), a)
	strike.paint_cast = c.payload_paint_cast
	Game.world.add_child(strike)
	strike.global_position = target


## Paint's damage on `e` from a strike of cast `serial`: 0 when another spot
## of the same cast hit it this same moment, paint_repeat_mult when one hit it
## earlier, full otherwise. Records the hit.
static func paint_share(c, e, serial: int, a: AbilityData) -> float:
	if c == null or not is_instance_valid(c):
		return 1.0
	var id: int = e.get_instance_id()
	var prev: Dictionary = c.payload_paint_hits.get(id, {})
	var now: float = Game.match_time
	var share := 1.0
	if prev.get("cast", -1) == serial:
		if now - float(prev.get("t", -100.0)) <= SAME_MOMENT:
			return 0.0
		share = a.paint_repeat_mult
	c.payload_paint_hits[id] = {"cast": serial, "t": now}
	return share


## A Paint strike of cast `serial` landed: once no spot of that cast is left
## to place or still falling, its hit records are dropped.
static func spot_resolved(c, serial: int) -> void:
	if c == null or not is_instance_valid(c) or c.payload_paint_cast != serial or c.payload_paint_left > 0:
		return
	for n in Game.world.get_children():
		if n is DelayedStrike and n.caster == c and n.paint_cast == serial and not n._landed:
			return
	c.payload_paint_hits.clear()


static func on_death(c) -> void:
	# Spots already falling keep their hit records (the 50% repeat rule still
	# holds); a new cast or the last landing clears them.
	c.payload_paint_left = 0
	if c.timed_stats.has("overwatch"):
		c.timed_stats.erase("overwatch")
		c.recalculate_stats()
