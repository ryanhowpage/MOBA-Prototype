class_name StowawayKit
extends RefCounted
## Stowaway, the Drifter ambush assassin who rides the minion wave.
##   Free Ride (passive "free_ride", trigger always): heals ride_regen_pct of
##       max health per second while inside a minion; her first attack or Gut
##       Hook within exit_crit_window s of leaving one crits (exit_crit_mult).
##   Gut Hook (Q): two stabs on one target; the second deals more to a slowed one.
##   Stow (W): hides inside a lane minion (either team; never cannon, super or
##       jungle) and rides it, untargetable and unseen by enemies. Recast to hop
##       to another minion within hop_range (once per Stow) or to leave. If the
##       minion dies she pops out stunned.
##   Jump Ship (E): leaps onto an enemy and silences it; longer from a minion.
##   Breakout (R): marks an enemy Voyager; recast to burst out of the minion
##       nearest her that stands within burst_range of it, straight onto it.
## While stowed she skips minion collision (Minion.collides_with_minions), so
## the carrier never shoves her out; she pops out beside it.

static func owns(c) -> bool:
	return c != null and c.get("data") != null and c.data.passive != null and c.data.passive.effect == "free_ride"


static func handles(kind: String) -> bool:
	return kind in ["gut_hook", "stow", "jump_ship", "breakout"]


static func stowed(c) -> bool:
	return c != null and c.get("stow_carrier") != null and c.stow_carrier != null


## A lane minion Stowaway can ride: either team, alive, melee or caster, not
## super, and not already carrying someone.
static func can_carry(m, rider = null) -> bool:
	if not (m is Minion) or not is_instance_valid(m) or not m.alive or m.kind == "cannon" or m.is_super:
		return false
	return m.stow_rider == null or m.stow_rider == rider


## The rideable minion nearest `point` within `reach` of `from` (and within
## 3 m of `point`), skipping `exclude`. Null if there is none.
static func carrier_near(c, from: Vector3, point: Vector3, reach: float, exclude = null):
	var best = null
	var best_d := INF
	for m in Game.units:
		if m == exclude or not can_carry(m, c):
			continue
		if Game.flat_dist(from, m.global_position) > reach + m.radius:
			continue
		var d: float = Game.flat_dist(m.global_position, point)
		if d > 3.0 + m.radius or d >= best_d:
			continue
		best_d = d
		best = m
	return best


## Jump Ship's reach right now: longer from inside a minion.
static func leap_range(c, a: AbilityData) -> float:
	# Online puppets don't know their carrier; the stowed flag (stow_left) does.
	var riding: bool = stowed(c) or float(c.get("stow_left") if c.get("stow_left") != null else 0.0) > 0.0
	return a.stowed_cast_range if riding else a.cast_range


## The marked Breakout target while the mark lasts, else null.
static func mark_target(c):
	var t = c.stow_mark_target
	if t == null or not is_instance_valid(t) or not t.alive or Game.match_time > c.stow_mark_until:
		return null
	return t


## The minion Breakout bursts from: her carrier when it stands within
## burst_range of the target, else the rideable minion nearest her within
## cast_range of her that does.
static func burst_minion(c, a: AbilityData, t):
	if t == null:
		return null
	if stowed(c) and Game.flat_dist(c.stow_carrier.global_position, t.global_position) <= a.burst_range + t.radius:
		return c.stow_carrier
	var best = null
	var best_d := INF
	for m in Game.units:
		if not (m is Minion) or not is_instance_valid(m) or not m.alive or m.kind == "cannon" or m.is_super:
			continue
		if Game.flat_dist(m.global_position, t.global_position) > a.burst_range + t.radius:
			continue
		var d: float = Game.flat_dist(c.global_position, m.global_position)
		if d > a.cast_range + m.radius or d >= best_d:
			continue
		best_d = d
		best = m
	return best


## Why a cast at `point` would do nothing, or "" if it can go.
static func why_no_target(c, a: AbilityData, point: Vector3) -> String:
	if c == null or not handles(a.kind):
		return ""
	match a.kind:
		"gut_hook":
			if stowed(c):
				return "Leave the minion first"
			if AbilityRunner.pet_leap_target(c, point, a.cast_range) == null:
				return "No enemy in range"
		"stow":
			if carrier_near(c, c.global_position, point, a.cast_range) == null:
				return "No minion in range"
		"jump_ship":
			if AbilityRunner.pet_leap_target(c, point, leap_range(c, a)) == null:
				return "No enemy in range"
		"breakout":
			if AbilityRunner.strike_target(c, point, a.cast_range) == null:
				return "No enemy Voyager in range"
	return ""


static func execute(c, a: AbilityData, point: Vector3, _dir: Vector3) -> void:
	match a.kind:
		"gut_hook":
			var t = AbilityRunner.pet_leap_target(c, point, a.cast_range)
			if t != null:
				gut_hook(c, a, t)
		"stow":
			var m = carrier_near(c, c.global_position, point, a.cast_range)
			if m != null:
				enter(c, a, m)
		"jump_ship":
			var t = AbilityRunner.pet_leap_target(c, point, leap_range(c, a))
			if t == null:
				return
			if stowed(c):
				leave(c, false)
			c.note_dash()
			AbilityRunner.dash_to_unit(c, t, maxf(a.speed, 18.0), _leap_landed.bind(weakref(c), weakref(t), a))
		"breakout":
			var t = AbilityRunner.strike_target(c, point, a.cast_range)
			if t == null:
				return
			c.stow_mark_target = t
			c.stow_mark_until = Game.match_time + a.duration
			c.stow_bursts_left = maxi(a.bursts, 1)
			c.stow_mark_ability = a
			c._recast_until["R"] = c.stow_mark_until
			Game.emit_fx("passive", c, null, {"target": t, "effect": "mark", "dur": a.duration})


# ------------------------------------------------------------------ Gut Hook

static func gut_hook(c, a: AbilityData, t) -> void:
	var dmg := AbilityRunner.scaled_damage(c, a)
	var crit := spend_crit(c)
	if crit > 0.0:
		dmg *= crit
	AbilityRunner.hit(c, t, dmg, a)
	if a.slow_pct > 0.0 and a.slow_duration > 0.0 and is_instance_valid(t) and t.alive:
		t.apply_slow(a.slow_pct, a.slow_duration)
		t.mark_cc(c, a.slow_duration, false)
	c.get_tree().create_timer(maxf(a.stab_delay, 0.01), false).timeout.connect(_second_stab.bind(weakref(c), weakref(t), dmg, a))


static func _second_stab(cref: WeakRef, tref: WeakRef, base: float, a: AbilityData) -> void:
	var c = cref.get_ref()
	var t = tref.get_ref()
	if c == null or t == null or not c.alive or not t.alive or not t.targetable:
		return
	if Game.flat_dist(c.global_position, t.global_position) > a.cast_range + t.radius + 1.0:
		return
	var dmg := base
	if t.is_slowed():
		dmg *= 1.0 + a.slowed_bonus
	Game.emit_fx("passive", c, null, {"target": t, "effect": "second_stab", "slowed": t.is_slowed()})
	AbilityRunner.hit(c, t, dmg, a)


# ---------------------------------------------------------------------- Stow

static func enter(c, a: AbilityData, m) -> void:
	c.stow_carrier = m
	m.stow_rider = c
	c.stow_until = Game.match_time + a.duration
	c.stow_hops_left = a.hops
	c.stow_ability = a
	c.cancel_recall()
	c.targetable = false
	c.attack_target = null
	c.move_target = null
	c.cancel_attack()
	c._recast_until["W"] = c.stow_until
	_snap(c)
	Game.emit_fx("passive", c, null, {"target": m, "effect": "stow"})


## Recast inside the window: hop to another minion within hop_range of the
## carrier near `point` while hops are left, else leave. Always true.
static func recast(c, a: AbilityData, point: Vector3) -> bool:
	if not stowed(c):
		return false
	# Grounded or rooted, she can only leave the minion in place.
	if c.stow_hops_left > 0 and not c.is_grounded():
		var m = carrier_near(c, c.stow_carrier.global_position, point, a.hop_range, c.stow_carrier)
		if m != null and Game.flat_dist(m.global_position, point) <= 1.5 + m.radius:
			c.stow_hops_left -= 1
			c.stow_carrier.stow_rider = null
			c.stow_carrier = m
			m.stow_rider = c
			_snap(c)
			Game.emit_fx("passive", c, null, {"target": m, "effect": "hop"})
			return true
	leave(c, false)
	return true


## Whether Stow's recast window should stay open after a recast (a hop).
static func keeps_recast(c, a: AbilityData) -> bool:
	if a.kind == "stow":
		return stowed(c)
	if a.kind == "breakout":
		return c.stow_bursts_left > 0 and mark_target(c) != null
	return false


## Pops out beside the carrier. `stunned`: it died under her.
static func leave(c, stunned: bool) -> void:
	var m = c.stow_carrier
	if m == null:
		return
	var at: Vector3 = m.global_position if is_instance_valid(m) else c.global_position
	if is_instance_valid(m) and m.get("stow_rider") == c:
		m.stow_rider = null
		m.stow_carry_left = 0.0
	c.stow_carrier = null
	c.stow_left = 0.0
	c.stow_until = 0.0
	c._recast_until.erase("W")
	c.targetable = true
	# Step out on the side facing the nearest enemy Voyager (else forward),
	# just clear of the minion so collision doesn't shove her.
	var out := Vector3(sin(c.rotation.y), 0.0, cos(c.rotation.y))
	var foe = _nearest_enemy_voyager(c, at, 8.0)
	if foe != null:
		var to := Vector3(foe.global_position.x - at.x, 0.0, foe.global_position.z - at.z)
		if to.length() > 0.05:
			out = to.normalized()
	var r: float = (m.radius if is_instance_valid(m) else 0.45) + c.radius
	var dest: Vector3 = Game.push_out_of_rocks(Vector3(at.x, 0.0, at.z) + out * r, c.radius)
	c.teleport_to(Vector3(dest.x, c.global_position.y, dest.z))
	c._last_pos = c.global_position
	c.reset_model_motion()
	c.stow_crit_until = Game.match_time + c.data.passive.exit_crit_window if owns(c) else 0.0
	Game.emit_fx("passive", c, null, {"effect": "exit", "stunned": stunned})
	if stunned and c.stow_ability != null:
		c.apply_stun(c.stow_ability.stun_duration)


static func _nearest_enemy_voyager(c, at: Vector3, reach: float):
	var best = null
	var best_d := reach
	for e in Game.visible_enemies_of(c.team):
		if not e.is_champion or not e.alive:
			continue
		var d: float = Game.flat_dist(at, e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


## Rides along: stays on the carrier, can't move or attack.
static func _snap(c) -> void:
	var m = c.stow_carrier
	c.global_position = Vector3(m.global_position.x, c.global_position.y, m.global_position.z)
	c._last_pos = c.global_position
	m.stow_carry_left = maxf(0.0, c.stow_until - Game.match_time)
	c.stow_left = m.stow_carry_left


## Each frame (server and offline): ride, heal, and pop out when it ends.
static func tick(c, delta: float) -> void:
	if c.stow_mark_target != null and mark_target(c) == null:
		c.stow_mark_target = null
		c.stow_bursts_left = 0
	if not stowed(c):
		return
	var m = c.stow_carrier
	if not is_instance_valid(m) or not m.alive:
		leave(c, true)
		return
	if Game.match_time >= c.stow_until:
		leave(c, false)
		return
	c.attack_target = null
	c.move_target = null
	_snap(c)
	if owns(c) and c.hp < c.max_hp:
		c.hp = minf(c.max_hp, c.hp + c.max_hp * c.data.passive.ride_regen_pct * delta)


# ------------------------------------------------------------------- Bots

## The minion a bot should Stow into (or hop to while riding) to close on
## `enemy`, or null: outside, the healthiest rideable minion within reach that
## stands closer to the enemy than she does (enemy 3-10 m away); inside, a
## minion within hop range clearly closer to the enemy than her carrier.
static func bot_carrier(c, a: AbilityData, enemy):
	var ep: Vector3 = enemy.global_position
	if stowed(c):
		if c.stow_hops_left <= 0:
			return null
		var here: float = Game.flat_dist(c.stow_carrier.global_position, ep)
		var best = null
		var best_d := here - 1.0
		for m in Game.units:
			if m == c.stow_carrier or not can_carry(m, c):
				continue
			if Game.flat_dist(c.stow_carrier.global_position, m.global_position) > a.hop_range + m.radius:
				continue
			var d: float = Game.flat_dist(m.global_position, ep)
			if d < best_d:
				best_d = d
				best = m
		return best
	var dist: float = Game.flat_dist(c.global_position, ep)
	if dist < 3.0 or dist > 10.0:
		return null
	var pick = null
	var pick_hp := 0.0
	for m in Game.units:
		if not can_carry(m, c):
			continue
		if Game.flat_dist(c.global_position, m.global_position) > a.cast_range + m.radius - 0.2:
			continue
		if Game.flat_dist(m.global_position, ep) >= dist:
			continue
		if m.hp > pick_hp:
			pick_hp = m.hp
			pick = m
	return pick


# ---------------------------------------------------------------- Free Ride

## The Free Ride crit multiplier if it is ready (and spends it), else 0.
static func spend_crit(c) -> float:
	if not owns(c) or Game.match_time > c.stow_crit_until:
		return 0.0
	c.stow_crit_until = 0.0
	Game.emit_fx("passive", c, null, {"effect": "crit"})
	return c.data.passive.exit_crit_mult


# ---------------------------------------------------------------- Jump Ship

static func _leap_landed(cref: WeakRef, tref: WeakRef, a: AbilityData) -> void:
	var c = cref.get_ref()
	var t = tref.get_ref()
	if c == null or t == null or not c.alive or not t.alive or not t.targetable:
		return
	AbilityRunner.hit(c, t, AbilityRunner.scaled_damage(c, a), a)
	if a.silence_duration > 0.0 and t.alive:
		t.apply_silence(a.silence_duration)
		# A bond (Stowed in the Hold) can lengthen the silence inside hit();
		# record the silence the target actually has.
		t.mark_cc(c, maxf(a.silence_duration, t.silence_time), false)


# ----------------------------------------------------------------- Breakout

## Recast while the mark holds: burst out of a minion near the target and
## land on it. True if it went.
static func burst(c, a: AbilityData) -> bool:
	var t = mark_target(c)
	if t == null or c.stow_bursts_left <= 0:
		return false
	var m = burst_minion(c, a, t)
	if m == null:
		return false
	c.stow_bursts_left -= 1
	if stowed(c):
		leave(c, false)
	c.note_dash()
	var at: Vector3 = m.global_position
	c.teleport_to(Vector3(at.x, c.global_position.y, at.z))
	c._last_pos = c.global_position
	Game.emit_fx("passive", c, null, {"target": m, "effect": "burst"})
	AbilityRunner.dash_to_unit(c, t, 24.0, _burst_landed.bind(weakref(c), weakref(t), a))
	return true


static func _burst_landed(cref: WeakRef, tref: WeakRef, a: AbilityData) -> void:
	var c = cref.get_ref()
	var t = tref.get_ref()
	if c == null or t == null or not c.alive or not t.alive or not t.targetable:
		return
	AbilityRunner.hit(c, t, AbilityRunner.scaled_damage(c, a), a)


## A takedown (kill or assist) on the marked target while the mark holds.
static func on_takedown(c, victim) -> void:
	var a: AbilityData = c.stow_mark_ability
	if a == null or victim == null or victim != c.stow_mark_target or Game.match_time > c.stow_mark_until:
		return
	c.refund_cooldown_share(a, a.mark_takedown_refund)
	if a.takedown_camo > 0.0:
		c.start_phase(a.takedown_camo)
	c.stow_mark_target = null
	c.stow_bursts_left = 0
	c._recast_until.erase("R")


static func on_death(c) -> void:
	if stowed(c):
		var m = c.stow_carrier
		if is_instance_valid(m) and m.get("stow_rider") == c:
			m.stow_rider = null
			m.stow_carry_left = 0.0
	c.stow_carrier = null
	c.stow_left = 0.0
	c.stow_until = 0.0
	c.stow_crit_until = 0.0
	c.stow_mark_target = null
	c.stow_bursts_left = 0
	c.targetable = true
