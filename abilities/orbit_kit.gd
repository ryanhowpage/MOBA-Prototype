class_name OrbitKit
extends RefCounted
## Lagrange's kit, kept in one place so the shared ability runner only needs
## one call per hook (like DuelKits):
##   lock_point     (Q): a gravity buoy that stops at the first enemy Voyager
##                  and collapses after a delay, pulling inward and slowing.
##   co_orbit       (W): a shield on an ally anywhere on the map.
##   mooring_line   (E): reel in; the first enemy Voyager on the way stops you
##                  and is knocked up; leaves a Mooring buoy that gives sight.
##   transfer_orbit (R): wind up, then fly to an ally, allied tower or Mooring
##                  anywhere on the map and land with a knock-up. On a
##                  Mooring, Lagrange lands where the player aimed, anywhere
##                  inside the buoy's sight radius.
## Passive (PassiveData effect "station_keeping", trigger "always"):
##   Held Fast: `amount` less damage taken for each enemy Voyager within
##   `radius`, up to `cap`. (Its Distress Call half is presentation: allies in
##   trouble show to Lagrange's player, core/ally_watch.gd.)
##
## Abilities with cast_range 0 here are global: they pick the target nearest
## the cursor wherever it is (the player can aim them on the minimap or an
## ally portrait, core/player_controller.gd).

## How far the landing ring sits from what Lagrange lands beside.
const LAND_OFFSET := 1.4
## Transfer Orbit: aimed this close to an allied Voyager or tower, the cast
## picks it even inside a Mooring's sight (portrait clicks, bots, minimap).
const ALLY_SNAP := 2.0
## Crew Transfer: allies this close at launch ride along.
const CREW_RANGE := 4.0


static func handles(kind: String) -> bool:
	return kind in ["lock_point", "co_orbit", "mooring_line", "transfer_orbit"]


static func is_global(a: AbilityData) -> bool:
	return a != null and a.kind in ["co_orbit", "transfer_orbit"]


static func execute(caster, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	match a.kind:
		"lock_point":
			_lock_point(caster, a, dir)
		"co_orbit":
			_co_orbit(caster, a, point)
		"mooring_line":
			_mooring_line(caster, a, point, dir)
		"transfer_orbit":
			var t = orbit_target(caster, point)
			if t != null:
				start_windup(caster, a, t, point)


static func why_no_target(caster, a: AbilityData, point: Vector3) -> String:
	if a.kind == "transfer_orbit":
		if caster.get("orbit_windup") != null and caster.orbit_windup > 0.0:
			return "Already in transfer"
		if Game.in_arena(caster.global_position):
			return "Can't transfer from the arena"
		if orbit_target(caster, point) == null:
			return "Nothing to transfer to"
	return ""


# ------------------------------------------------------------ Q Lock Point

## Where the buoy stops: at the first enemy Voyager within the line's width,
## or at cast_range.
static func lock_point_spot(caster, a: AbilityData, dir: Vector3) -> Vector3:
	var origin: Vector3 = Vector3(caster.global_position.x, 0.0, caster.global_position.z)
	var reach := a.cast_range
	var best := reach
	for e in Game.enemies_of(caster.team):
		if not is_instance_valid(e) or not e.counts_as_voyager() or not e.alive or not e.targetable:
			continue
		var rel := Vector3(e.global_position.x - origin.x, 0.0, e.global_position.z - origin.z)
		var along := rel.dot(dir)
		if along < 0.0 or along > reach + e.radius:
			continue
		var off := (rel - dir * along).length()
		if off <= a.width + e.radius and along < best:
			best = along
	return Game.clamp_near(origin, origin + dir * clampf(best, 0.5, reach))


static func _lock_point(caster, a: AbilityData, dir: Vector3) -> void:
	var spot := lock_point_spot(caster, a, dir)
	var zone := AreaEffect.new()
	zone.setup(caster, AbilityRunner.scaled_damage(caster, a), a.radius, a.delay, a)
	Game.world.add_child(zone)
	zone.global_position = spot


# ------------------------------------------------------------ W Co-Orbit

## The allied Voyager nearest `point` anywhere on the map (the caster itself
## when it is nearest).
static func ally_anywhere(caster, point: Vector3):
	var best = caster
	var best_d: float = Game.flat_dist(caster.global_position, point)
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team) or u == caster:
			continue
		if Game.in_arena(u.global_position) != Game.in_arena(caster.global_position):
			continue
		var d: float = Game.flat_dist(u.global_position, point)
		if d < best_d:
			best_d = d
			best = u
	return best


static func _co_orbit(caster, a: AbilityData, point: Vector3) -> void:
	var t = ally_anywhere(caster, point)
	var amount := AbilityRunner.scaled_damage(caster, a)
	if a.bonus_hp_ratio > 0.0 and caster.has_method("bonus_health"):
		amount += a.bonus_hp_ratio * caster.bonus_health()
	AbilityRunner._give_shield(t, AbilityRunner.ally_amount(caster, t, amount), a.duration, caster)
	Game.emit_fx("shielded", t, null, {"ability": a, "source": caster})
	if a.removes_slows:
		t.slow_time = 0.0
	if t != caster:
		if a.coorbit_time > 0.0:
			t.set_meta("co_orbit_until", Game.match_time + a.coorbit_time)
			t.set_meta("co_orbit_by", caster.get_instance_id())
			# Co-Orbit's own data holds how much faster Transfer Orbit winds up.
			t.set_meta("co_orbit_cut", a.coorbit_cut)
		if a.ally_self_share > 0.0 and Game.flat_dist(caster.global_position, t.global_position) <= a.ally_share_range + t.radius:
			caster.grant_shield(amount * a.ally_self_share, a.duration, caster)
		if caster.has_method("note_buffed"):
			caster.note_buffed(t, a.duration)
	if a.move_speed_pct > 0.0 and a.haste_duration > 0.0:
		caster.apply_haste(a.move_speed_pct, 0.0, a.haste_duration)
	Game.emit_fx("buffed", caster, null, {"ability": a, "source": caster, "target": t})


static func is_co_orbiting(u, caster) -> bool:
	return u != null and is_instance_valid(u) and u.has_meta("co_orbit_until") \
		and float(u.get_meta("co_orbit_until")) > Game.match_time \
		and int(u.get_meta("co_orbit_by", 0)) == caster.get_instance_id()


# ------------------------------------------------------------ E Mooring Line

## Where the reel stops: short of the first enemy Voyager on the path, or at
## the cursor (up to cast_range). Returns [dest, enemy or null].
static func mooring_stop(caster, a: AbilityData, point: Vector3, dir: Vector3) -> Array:
	var origin: Vector3 = Vector3(caster.global_position.x, 0.0, caster.global_position.z)
	var reach := clampf(Game.flat_dist(origin, point), 1.0, a.cast_range)
	var hit = null
	var best := reach
	for e in Game.enemies_of(caster.team):
		if not is_instance_valid(e) or not e.counts_as_voyager() or not e.alive or not e.targetable:
			continue
		var rel := Vector3(e.global_position.x - origin.x, 0.0, e.global_position.z - origin.z)
		var along := rel.dot(dir)
		if along < 0.0 or along > reach + e.radius:
			continue
		if (rel - dir * along).length() <= a.width + e.radius and along < best + e.radius:
			best = maxf(along - (caster.radius + e.radius + 0.1), 0.3)
			hit = e
	return [origin + dir * best, hit]


static func _mooring_line(caster, a: AbilityData, point: Vector3, dir: Vector3) -> void:
	var stop := mooring_stop(caster, a, point, dir)
	var hit: WeakRef = weakref(stop[1]) if stop[1] != null and AbilityRunner.arrival_clear(caster.global_position, stop[0], caster.team) else null
	caster.start_dash(stop[0], a.speed, func(): _mooring_arrive(caster, a, hit.get_ref() if hit != null else null))


static func _mooring_arrive(caster, a: AbilityData, hit) -> void:
	if not is_instance_valid(caster) or not caster.alive:
		return
	if hit != null and is_instance_valid(hit) and hit.alive \
			and AbilityRunner.arrival_clear(caster.global_position, hit.global_position) \
			and Game.flat_dist(caster.global_position, hit.global_position) <= caster.radius + hit.radius + a.width + 0.6:
		AbilityRunner.hit(caster, hit, AbilityRunner.scaled_damage(caster, a), a)
	plant_mooring(caster, a, Vector3(caster.global_position.x, 0.0, caster.global_position.z))


static func plant_mooring(caster, a: AbilityData, at: Vector3) -> MooringBuoy:
	var b := MooringBuoy.new()
	b.configure_mooring(caster.team, caster, a.mooring_life, a.mooring_sight, a.mooring_hits)
	Game.world.add_child(b)
	b.global_position = Game.push_out_of_rocks(at, 0.3, caster.global_position)
	Game.emit_fx("ward_place", b)
	var list: Array = caster.get_meta("moorings", [])
	list = list.filter(func(x): return is_instance_valid(x) and x.alive)
	list.append(b)
	while list.size() > maxi(a.mooring_max, 1):
		list.pop_front().die(null)
	caster.set_meta("moorings", list)
	return b


static func moorings_of(caster) -> Array:
	var list: Array = caster.get_meta("moorings", []) if caster != null and is_instance_valid(caster) else []
	return list.filter(func(x): return is_instance_valid(x) and x.alive)


# ------------------------------------------------------------ R Transfer Orbit

## What Transfer Orbit flies to for an aim at `point`, anywhere on the map:
## an allied Voyager or tower within ALLY_SNAP of it, else the own Mooring
## whose sight radius holds it (Lagrange then lands at `point`), else the
## allied Voyager, allied tower or own Mooring nearest it. Never the caster,
## dead allies, recalling allies, allies in the fountain or in the Relay Gate
## arena. Null when there is none.
static func orbit_target(caster, point: Vector3):
	var best = null
	var best_d := INF
	for u in orbit_targets(caster):
		var d: float = Game.flat_dist(u.global_position, point)
		if d < best_d:
			best_d = d
			best = u
	if best != null and not best is MooringBuoy and best_d <= ALLY_SNAP:
		return best
	var m = mooring_covering(caster, point)
	return m if m != null else best


## The caster's own Mooring whose sight radius holds `point` (the nearest
## when several do), or null.
static func mooring_covering(caster, point: Vector3):
	var best = null
	var best_d := INF
	for m in moorings_of(caster):
		var d: float = Game.flat_dist(m.global_position, point)
		if d <= m.sight_radius and d < best_d:
			best_d = d
			best = m
	return best


static func orbit_targets(caster) -> Array:
	var out := []
	for u in Game.units:
		if not is_instance_valid(u) or u == caster or not u.alive or u.team != caster.team:
			continue
		if Game.in_arena(u.global_position):
			continue
		if u.counts_as_voyager():
			if (u.has_method("is_recalling") and u.is_recalling()) or (u.has_method("at_fountain") and u.at_fountain()):
				continue
			if u.has_method("in_stasis") and u.in_stasis():
				continue
			out.append(u)
		elif u is Tower:
			out.append(u)
	out.append_array(moorings_of(caster))
	return out


## Where Lagrange lands for target `t`. On a Mooring: at the aimed `point`,
## pulled in to the buoy's sight radius when it lies outside it. Otherwise
## (or with no aim): a step from `t` toward the caster's side.
static func landing_spot(caster, t, point = null) -> Vector3:
	if t is MooringBuoy and point is Vector3:
		var c := Vector3(t.global_position.x, 0.0, t.global_position.z)
		var off: Vector3 = Vector3(point.x, 0.0, point.z) - c
		if off.length() > t.sight_radius:
			off = off.normalized() * t.sight_radius
		return Game.push_out_of_rocks(Game.clamp_to_map(c + off), 0.5, c)
	var to: Vector3 = Vector3(caster.global_position.x - t.global_position.x, 0.0, caster.global_position.z - t.global_position.z)
	var off := Vector3.ZERO
	if to.length() > 0.1:
		off = to.normalized() * (LAND_OFFSET + (t.radius if t is Tower else 0.0))
	var p: Vector3 = Vector3(t.global_position.x, 0.0, t.global_position.z) + off
	return Game.push_out_of_rocks(Game.clamp_to_map(p), 0.5, t.global_position)


## Transfer Orbit's wind-up on `t`: shorter on an ally this caster's
## Co-Orbit marked. The cut comes from Co-Orbit (W), which sets it; the R
## resource's own coorbit_cut is only a fallback.
static func windup_for(caster, a: AbilityData, t) -> float:
	var windup := a.delay
	if is_co_orbiting(t, caster):
		windup = maxf(windup - float(t.get_meta("co_orbit_cut", a.coorbit_cut)), 0.25)
	return windup


static func start_windup(caster, a: AbilityData, t, point = null) -> void:
	var windup := windup_for(caster, a, t)
	caster.cancel_recall()
	caster.stop_motion()
	caster.orbit_windup = windup
	caster.orbit_target = t
	caster.orbit_ability = a
	var spot := landing_spot(caster, t, point)
	var zone := AreaEffect.new()
	zone.setup(caster, AbilityRunner.scaled_damage(caster, a), a.radius, windup + a.flight_time, a)
	zone.follow_unit = t
	zone.follow_time = windup
	zone.follow_offset = spot - Vector3(t.global_position.x, 0.0, t.global_position.z)
	zone.show_all = true
	Game.world.add_child(zone)
	zone.global_position = spot
	caster.orbit_zone = zone
	Game.emit_fx("teleport_start", caster, null, {"kind": "orbit", "dur": windup + a.flight_time, "point": spot})


## Per-frame wind-up (Champion._simulate). True while it holds the caster.
## Losing the target mid wind-up doesn't cancel it: Lagrange lands where the
## ring last was.
static func tick_windup(c, delta: float) -> bool:
	if c.orbit_windup <= 0.0:
		return false
	var a: AbilityData = c.orbit_ability
	var t = c.orbit_target
	if not c.alive or c.is_stunned() or c.is_silenced() or c.is_frightened() or c.knocked or a == null:
		cancel_windup(c, true)
		return false
	if t != null and (not is_instance_valid(t) or not t.alive):
		# The target died (an ally killed, a Mooring or tower destroyed): the
		# transfer goes on, and the ring stays where it was to land there.
		c.orbit_target = null
		if c.orbit_zone != null and is_instance_valid(c.orbit_zone):
			c.orbit_zone.follow_unit = null
	c.orbit_windup -= delta
	if c.orbit_windup > 0.0:
		return true
	c.orbit_windup = 0.0
	_launch(c, a)
	return false


## Cuts the wind-up short: the ring goes, and with `refund` the caster gets
## windup_refund of the cooldown back.
static func cancel_windup(c, refund: bool) -> void:
	var a: AbilityData = c.orbit_ability
	c.orbit_windup = 0.0
	c.orbit_target = null
	if c.orbit_zone != null and is_instance_valid(c.orbit_zone):
		c.orbit_zone.cancel()
	c.orbit_zone = null
	if refund and a != null and c.cooldowns.has("R"):
		c.cooldowns["R"] = c.cooldowns["R"] * (1.0 - a.windup_refund)
	Game.emit_fx("teleport_cancel", c, null, {"kind": "orbit"})


static func _launch(c, a: AbilityData) -> void:
	var zone = c.orbit_zone
	var dest: Vector3 = zone.global_position if zone != null and is_instance_valid(zone) else c.global_position
	c.orbit_target = null
	if zone != null and is_instance_valid(zone):
		zone.follow_unit = null
	var crew = null
	if a.crew_transfer:
		var best_d := CREW_RANGE
		for u in Game.units:
			if is_instance_valid(u) and u != c and u.alive and u.is_champion and u.team == c.team \
					and u.has_method("start_long_jump") and u.stow_until <= 0.0 and not u.in_stasis() \
					and u.jump_time <= 0.0 and Game.flat_dist(u.global_position, c.global_position) <= best_d:
				best_d = Game.flat_dist(u.global_position, c.global_position)
				crew = u
	Game.emit_fx("recall_depart", c)
	c.start_long_jump(dest, a.flight_time)
	if crew != null:
		var side := Vector3(1.2, 0.0, 0.0).rotated(Vector3.UP, randf() * TAU)
		crew.start_long_jump(Game.push_out_of_rocks(dest + side, 0.4, dest), a.flight_time)


## The landing (AreaEffect hit the enemies): allies in the ring take less damage.
static func on_landed(c, a: AbilityData) -> void:
	if a == null or a.landing_cut_pct <= 0.0:
		return
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == c.team \
				and Game.flat_dist(u.global_position, c.global_position) <= a.radius + u.radius:
			u.apply_damage_cut(a.landing_cut_pct, a.landing_cut_duration)
			Game.emit_fx("shielded", u, null, {"ability": a, "source": c})


# ------------------------------------------------------------ passive

## Held Fast: the damage cut for the enemy Voyagers near `c` right now.
static func held_fast(c) -> float:
	var p: PassiveData = c.data.passive if c.data != null else null
	if p == null or p.effect != "station_keeping" or not c.alive:
		return 0.0
	var n := 0
	for e in Game.voyager_likes():
		if is_instance_valid(e) and e.alive and e.targetable and e.team != c.team \
				and Game.flat_dist(e.global_position, c.global_position) <= p.radius + e.radius:
			n += 1
	var cap: float = c.passive_value("cap") if c.has_method("passive_value") else p.cap
	return minf(p.amount * n, cap if cap > 0.0 else 1.0)


# ------------------------------------------------------------ tooltips

static func effect_text(a: AbilityData, dmg: String, rng: String, rad: String, dur: String, rank := 0) -> String:
	match a.kind:
		"lock_point":
			return "Throws a gravity buoy up to %s m that stops at the first enemy Voyager. After %s s it collapses: enemies within %s m take %s damage, are pulled %s m inward and slowed by %s%% for %s s." % [rng, AbilityText._n(a.delay), rad, dmg, AbilityText._n(a.center_pull), AbilityText._n(a.slow_pct * 100), AbilityText._n(a.slow_duration)]
		"co_orbit":
			return "Shields the allied Voyager nearest the cursor anywhere on the map (aim on the minimap or an ally portrait), or yourself, for %s for %s s. Within %s m you get %d%% of it too. You gain %d%% move speed for %s s. For %s s, Transfer Orbit winds up %s s faster when targeting that ally." % [dmg, dur, AbilityText._n(a.ally_share_range), roundi(a.ally_self_share * 100.0), roundi(a.move_speed_pct * 100.0), AbilityText._n(a.haste_duration), AbilityText._n(a.coorbit_time), AbilityText._n(a.coorbit_cut)]
		"mooring_line":
			return "Reels you up to %s m toward the cursor. The first enemy Voyager on the way stops you, takes %s damage and is knocked up for %s s (it cannot move, attack or cast). You leave a Mooring buoy (%s m sight for %s s, %d at a time) that Transfer Orbit can land on." % [rng, dmg, AbilityText._ranked(a, "stun_duration", "stun_per_rank", rank), AbilityText._n(a.mooring_sight), AbilityText._n(a.mooring_life), a.mooring_max]
		"transfer_orbit":
			var kit: ChampionData = load("res://data/lagrange.tres")
			var co_orbit: AbilityData = kit.abilities.filter(func(spell): return spell.kind == "co_orbit").front()
			return "Pick an allied Voyager, allied tower or your Mooring anywhere on the map; on a Mooring you land wherever you aim within its sight. Wind up for %s s, or %s s on your Co-Orbited ally (a stun, silence or knock-up cancels it and gives back %d%% of the cooldown), then fly %s s out of sight (you still land if the target is destroyed or dies first). Every team sees the %s m landing ring. Enemies there take %s damage and are knocked up for %s s. Allies there take %d%% less damage for %s s." % [AbilityText._n(a.delay), AbilityText._n(maxf(a.delay - co_orbit.coorbit_cut, 0.25)), roundi(a.windup_refund * 100.0), AbilityText._n(a.flight_time), rad, dmg, AbilityText._ranked(a, "stun_duration", "stun_per_rank", rank), roundi(a.landing_cut_pct * 100.0), AbilityText._n(a.landing_cut_duration)]
	return a.kind
