class_name DrogueKit
extends RefCounted
## Drogue, the Drifter drop-pod assassin: vanish, then land on one target.
##   High Orbit (passive "high_orbit", trigger always): after out_of_combat s
##       without dealing or taking damage from enemy Voyagers or towers, the
##       next Q or E reaches range_mult times as far. Drop is never boosted.
##   Pod Spike (Q): a short line strike; from the target's back 180 degrees it
##       hits again for back_hit_share.
##   Radar Blackout (W): unseen for `duration`; the next attack within
##       buff_duration slows.
##   Ripcord (E): drops every slow, then dashes.
##   Drop (R): out of sight for flight_time while a warning ring follows the
##       chosen enemy Voyager, then lands on it (Champion.start_long_jump).

## Seconds between Pod Spike's first hit and the hit from behind.
const BACK_HIT_DELAY := 0.15


static func owns(c) -> bool:
	return c != null and c.get("data") != null and c.data.passive != null and c.data.passive.effect == "high_orbit"


static func handles(kind: String) -> bool:
	return kind in ["pod_spike", "radar_blackout", "ripcord", "drop"]


## High Orbit is ready: out of combat long enough.
static func orbit_ready(c) -> bool:
	return owns(c) and Game.match_time - c.drogue_combat_at >= c.data.passive.out_of_combat


## Combat with an enemy Voyager or tower (dealt or taken) resets High Orbit.
static func note_combat(c, other) -> void:
	if not owns(c) or other == null or not is_instance_valid(other) or other.team == c.team:
		return
	if other.is_pet and other.get("owner_champ") != null:
		other = other.owner_champ
	if other.counts_as_voyager() or other.is_structure:
		var was_ready := orbit_ready(c)
		c.drogue_combat_at = Game.match_time
		if was_ready:
			Game.emit_fx("passive", c, null, {"effect": "spent"})


## Read-only reach for hover previews and casting.
static func cast_range(c, key: String, a: AbilityData) -> float:
	if key in ["Q", "E"] and orbit_ready(c):
		return a.cast_range * c.data.passive.range_mult
	return a.cast_range


## The ability to cast for `key`: Q or E with High Orbit's range when ready
## (and the buff is spent). R and everything else pass through unchanged.
static func boosted(c, key: String, a: AbilityData) -> AbilityData:
	if key not in ["Q", "E"] or not orbit_ready(c):
		return a
	var b := a.duplicate()
	b.cast_range = cast_range(c, key, a)
	# Spending it: the next boost needs another full out-of-combat wait.
	c.drogue_combat_at = Game.match_time
	Game.emit_fx("passive", c, null, {"effect": "boost"})
	return b


## Each frame: tells effects and sound when High Orbit comes up.
static func tick(c) -> void:
	if c.drogue_blackout and Game.match_time > c.drogue_blackout_until:
		c.drogue_blackout = false
	var ready := orbit_ready(c)
	if ready and not c.drogue_orbit_shown:
		Game.emit_fx("passive", c, null, {"effect": "ready"})
	c.drogue_orbit_shown = ready


static func execute(c, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.kind:
		"pod_spike":
			pod_spike(c, a, dir)
		"radar_blackout":
			c.start_phase(a.duration)
			c.drogue_blackout = true
			c.drogue_blackout_until = Game.match_time + a.buff_duration
			Game.emit_fx("buffed", c, null, {"ability": a, "source": c})
		"ripcord":
			clear_slows(c, a)
			var origin: Vector3 = c.global_position
			var distance := clampf(Game.flat_dist(origin, point), 1.0, a.cast_range)
			c.start_dash(Game.clamp_near(origin, origin + dir * distance), a.speed)
		"drop":
			var t = AbilityRunner.strike_target(c, point, a.cast_range)
			if t == null:
				return
			c.drogue_drop_target = t
			c.drogue_drop_last = Vector3(t.global_position.x, 0.0, t.global_position.z)
			c.drogue_drop_ability = a
			t.drop_marked_until = Game.match_time + a.flight_time
			c.start_long_jump(c.drogue_drop_last, a.flight_time, a)


## Ripcord: removes slows only (stuns, roots and silences stay).
static func clear_slows(c, a: AbilityData) -> void:
	c.slow_time = 0.0
	c.slow_pct = 0.0
	c._slow_durations.clear()
	Game.emit_fx("buffed", c, null, {"ability": a, "source": c})


## True when `from` stands in `t`'s back 180 degrees (relative to its facing).
static func behind(t, from: Vector3) -> bool:
	var facing := Vector3(sin(t.rotation.y), 0.0, cos(t.rotation.y))
	var to := Vector3(from.x - t.global_position.x, 0.0, from.z - t.global_position.z)
	if to.is_zero_approx():
		return true
	return facing.dot(to) < 0.0


static func pod_spike(c, a: AbilityData, dir: Vector3) -> void:
	var origin: Vector3 = c.global_position
	var flat_dir := Vector3(dir.x, 0.0, dir.z)
	flat_dir = Vector3(sin(c.rotation.y), 0.0, cos(c.rotation.y)) if flat_dir.is_zero_approx() else flat_dir.normalized()
	var start := Vector3(origin.x, 0.0, origin.z)
	var end := start + flat_dir * a.cast_range
	var dmg := AbilityRunner.scaled_damage(c, a)
	for e in Game.enemies_of(c.team):
		if not is_instance_valid(e) or e.is_structure or e.is_ward or not e.alive or not e.targetable:
			continue
		var p := Vector3(e.global_position.x, 0.0, e.global_position.z)
		if AbilityRunner._seg_dist(start, end, p) > a.width * 0.5 + e.radius:
			continue
		var from_behind := behind(e, start)
		var landed := AbilityRunner.hit(c, e, dmg, a)
		if landed and from_behind and a.back_hit_share > 0.0:
			Game.match_timer(BACK_HIT_DELAY).timeout.connect(_back_hit.bind(weakref(c), weakref(e), dmg * a.back_hit_share, a))


static func _back_hit(cref: WeakRef, eref: WeakRef, amount: float, a: AbilityData) -> void:
	var c = cref.get_ref()
	var e = eref.get_ref()
	if c == null or e == null or not e.alive or not e.targetable or not c.alive:
		return
	Game.emit_fx("passive", c, null, {"target": e, "effect": "back_hit"})
	AbilityRunner.hit(c, e, amount, a)


## Radar Blackout's empowered attack: slows the target, once.
static func attack_landed(c, t) -> void:
	if not c.drogue_blackout or (is_instance_valid(t) and (t.is_ward or t.is_structure)):
		return
	c.drogue_blackout = false
	if Game.match_time > c.drogue_blackout_until or t == null or not is_instance_valid(t) or not t.alive or t.team == c.team:
		return
	var w: AbilityData = c.abilities.get("W")
	if w == null or w.kind != "radar_blackout":
		return
	t.apply_slow(w.slow_pct, w.slow_duration)
	t.mark_cc(c, w.slow_duration, false)
	Game.emit_fx("passive", c, null, {"target": t, "effect": "blackout_hit"})


## Attacking or casting ends Radar Blackout's stealth (not its empowered attack).
static func break_stealth(c) -> void:
	if c.phase_until > Game.match_time and c.drogue_blackout and Game.match_time <= c.drogue_blackout_until:
		c.phase_until = 0.0
		c.stealthed = false
		c.reveal_radius = 0.0


## While Drop flies: the landing spot follows the target while it can be seen.
static func track_drop(c) -> void:
	var t = c.drogue_drop_target
	if t == null:
		return
	if is_instance_valid(t) and t.alive and t.targetable and Game.can_see(c.team, t):
		c.drogue_drop_last = Vector3(t.global_position.x, 0.0, t.global_position.z)
		c.jump_dest = c.drogue_drop_last
		# Seen again after a gap: the warning comes back for the rest of the flight.
		t.drop_marked_until = Game.match_time + c.jump_time
	elif is_instance_valid(t):
		t.drop_marked_until = 0.0


## Drop lands: hits every enemy within its radius of the landing spot.
static func drop_landed(c) -> void:
	var a: AbilityData = c.drogue_drop_ability
	var t = c.drogue_drop_target
	c.drogue_drop_target = null
	c.drogue_drop_ability = null
	if t != null and is_instance_valid(t):
		t.drop_marked_until = 0.0
	if a == null:
		return
	var at := Vector3(c.global_position.x, 0.0, c.global_position.z)
	var dmg := AbilityRunner.scaled_damage(c, a)
	for e in Game.enemies_of(c.team):
		if not is_instance_valid(e) or e.is_structure or e.is_ward or not e.alive or not e.targetable:
			continue
		if Game.flat_dist(at, e.global_position) > a.radius + e.radius:
			continue
		AbilityRunner.hit(c, e, dmg, a)


static func on_death(c) -> void:
	c.drogue_blackout = false
	if c.drogue_drop_target != null and is_instance_valid(c.drogue_drop_target):
		c.drogue_drop_target.drop_marked_until = 0.0
	c.drogue_drop_target = null
	c.drogue_drop_ability = null
