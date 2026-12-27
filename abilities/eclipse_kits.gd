class_name EclipseKits
extends RefCounted
## Umbra's and Kessler's kit mechanics, kept in one place so the shared
## ability runner only needs one call per hook (like DuelKits).
##
## Umbra, The Eclipse (Warden):
##   penumbra   (passive): enemy Voyagers near him get less healing and
##              shielding; each second near them builds his Eclipse shield
##              (his normal shield, capped), and healing he blocks adds to it.
##              While it holds, allies near him take less damage.
##   totality   (W): spends the Eclipse shield, cleansing allies near him
##              (himself too) and splitting the shield between them.
##   eclipse_step (E): dashes to a unit. Enemy: hit, knock-up, Eclipse shield.
##              Ally: lands between it and the nearest enemy and clears slows.
##   full_eclipse (R): hits enemies around him and leaves a dome (a
##              FieldEffect with kit_zone "full_eclipse") that blocks enemy
##              healing and shielding, cleanses allies on first entry and
##              feeds the Eclipse shield, with a higher cap while it stands.
##
## Kessler, The Cascade (Mage):
##   cascade    (passive): ability hits on enemy Voyagers add scrap shards
##              (passive_stacks); her next ability hit spends them for bonus
##              energy damage. Debris Field adds one per cast per Voyager and
##              never spends them.
##   debris_field (W, a "field" with kit_zone "debris_field"): cuts enemy
##              healing and shielding inside; what it stops goes to allies
##              inside.
##   clear_orbit (E): spends the shards to cleanse and shield an ally or her.
##   kessler_syndrome (R): a SignalHop chain between enemies, with extra
##              bounces from hits on low-health Voyagers, a per-Voyager hit
##              cap, and a shield lock on everyone hit.
##
## The shared rule (Ryan, 2026-12-05): healing and shield cuts never stack;
## only the strongest on a Voyager applies (Champion.add_heal_cut).

## Seconds between Penumbra's pulses.
const PULSE := 1.0


static func handles(kind: String) -> bool:
	return kind in ["totality", "eclipse_step", "full_eclipse", "clear_orbit", "kessler_syndrome"]


static func is_umbra(c) -> bool:
	return c != null and is_instance_valid(c) and c.is_champion and c.data != null and c.data.passive != null \
			and c.data.passive.effect == "penumbra"


static func is_kessler(c) -> bool:
	return c != null and is_instance_valid(c) and c.is_champion and c.data != null and c.data.passive != null \
			and c.data.passive.effect == "cascade"


## Champion._process hook (server and offline only).
static func tick(c, _delta: float) -> void:
	if c.puppet or not c.alive:
		return
	if is_umbra(c):
		if Game.match_time >= c.eclipse_pulse_at:
			c.eclipse_pulse_at = Game.match_time + PULSE
			_penumbra_pulse(c)
	elif is_kessler(c):
		if c.passive_stacks > 0 and Game.match_time >= c.shards_until:
			c.passive_stacks = 0


# ------------------------------------------------------------ Umbra

static func _penumbra_pulse(c) -> void:
	var r: float = c.passive_value("radius")
	var near := 0
	for e in Game.enemies_of(c.team):
		if not (is_instance_valid(e) and e.alive and e.is_champion and e.targetable):
			continue
		if Game.flat_dist(c.global_position, e.global_position) > r + e.radius:
			continue
		near += 1
		e.add_heal_cut("penumbra@%d" % c.get_instance_id(), c.passive_value("cut_pct"), PULSE + 0.25, c, true, true)
	if near > 0:
		var per: float = c.passive_value("amount") + c.passive_value("bonus_hp_ratio") * c.bonus_health()
		add_eclipse(c, per * near)
	if c.shield > 0.0 and c.passive_value("ally_damage_cut") > 0.0:
		var ar: float = c.passive_value("ally_radius")
		for u in Game.units:
			if is_instance_valid(u) and u.alive and u.is_champion and u.team == c.team and u != c \
					and Game.flat_dist(c.global_position, u.global_position) <= ar + u.radius:
				u.apply_damage_cut(c.passive_value("ally_damage_cut"), PULSE + 0.25)


## Umbra's Eclipse shield cap: the passive's, or Full Eclipse's while its
## dome stands.
static func eclipse_cap(c) -> float:
	var bonus: float = c.bonus_health()
	var cap: float = c.rule("cap") + c.rule("cap_hp_ratio") * bonus
	if c.eclipse_dome_until > Game.match_time and c.eclipse_dome_cap > 0.0:
		cap = maxf(cap, c.eclipse_dome_cap + c.eclipse_dome_cap_ratio * bonus)
	return cap


## Adds `amount` to Umbra's Eclipse shield (his shield), up to the cap. It
## fades `fade_after` seconds after the last gain. Shield cuts on him apply.
static func add_eclipse(c, amount: float) -> void:
	if amount <= 0.0 or not c.alive:
		return
	var before: float = c.shield
	# Through add_shield: cuts apply and pay their owner; a locked gain
	# doesn't refresh the fade timer.
	var gained: float = c.add_shield(amount, c.rule("fade_after"), c, eclipse_cap(c), false)
	if before <= 0.0 and gained > 0.0:
		Game.emit_fx("passive", c, null, {"effect": "penumbra"})


## True while Debris Field hands out redistributed healing or shield, so
## a second (enemy) Debris Field can still cut it without paying it out
## again. Other payouts (Penumbra, Full Eclipse) are not blocked.
static var _splashing := false


## The winning cut `key`, owned by `owner`, stopped `prevented` healing or
## shield on `target`. Only the effect that won pays out: Penumbra and Full
## Eclipse turn blocked healing (not shields) into Eclipse shield, and only
## Debris Field redistributes to Kessler's allies.
static func on_cut(owner, target, prevented: float, shield_gain: bool, key := "") -> void:
	if prevented <= 0.0 or owner.puppet:
		return
	if is_umbra(owner) or (owner is Champion and owner.borrowing == "umbra"):
		if not shield_gain and (key == "penumbra" or key == "full_eclipse"):
			add_eclipse(owner, prevented)
	elif is_kessler(owner):
		# The guard only stops Debris Field re-splashing redistributed healing;
		# other cuts (an enemy Umbra's Penumbra) still pay out on it.
		if key == "debris_field" and not _splashing:
			_debris_splash(owner, target, prevented, shield_gain)
	elif RocheKit.owns(owner):
		# Tidal Tithe and Roche Limit (redistributed healing can be stolen too).
		if key == RocheKit.TITHE_KEY or key == "roche_limit":
			RocheKit.on_steal(owner, prevented, shield_gain)


static func _totality(c, a: AbilityData) -> void:
	var bonus: float = c.bonus_health()
	var pool: float = c.shield
	if pool <= 0.0:
		pool = a.empty_share + a.empty_share_hp_ratio * bonus
	c.shield = 0.0
	c.shield_time = 0.0
	var allies := []
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == c.team \
				and Game.flat_dist(c.global_position, u.global_position) <= a.radius + u.radius:
			allies.append(u)
	if allies.is_empty():
		allies.append(c)
	var share := pool / float(allies.size())
	for u in allies:
		u.cleanse(0.0)
		var got := AbilityRunner.ally_amount(c, u, share)
		u.grant_shield(got, a.duration, c)
		if a.ally_heal_share > 0.0 and u != c:
			# Full Share: allies are also healed for part of what they got.
			u.heal(got * a.ally_heal_share, c)
		Game.emit_fx("shielded", u, null, {"ability": a, "source": c})
		Relics.on_support(c, u, "shield")
	Game.emit_fx("buffed", c, null, {"ability": a, "source": c})


## Eclipse Step's target: the unit nearest `point` within cast_range, an
## allied Voyager (never Umbra) or any enemy he can see and target.
static func step_target(c, point: Vector3, max_range: float):
	var best = null
	var best_d := INF
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive) or u == c or u.is_structure or u.is_ward:
			continue
		if u.team == c.team:
			if not u.is_champion:
				continue
		elif not (u.targetable and Game.can_see(c.team, u)):
			continue
		if Game.flat_dist(c.global_position, u.global_position) > max_range + u.radius:
			continue
		var d := Game.flat_dist(u.global_position, point)
		if d < best_d:
			best_d = d
			best = u
	return best


static func _nearest_enemy_champion(team: int, from: Vector3, max_range: float):
	var best = null
	var best_d := max_range
	for e in Game.enemies_of(team):
		if is_instance_valid(e) and e.alive and e.is_champion:
			var d := Game.flat_dist(from, e.global_position)
			if d < best_d:
				best_d = d
				best = e
	return best


static func _eclipse_step(c, a: AbilityData, point: Vector3) -> void:
	var t = step_target(c, point, a.cast_range)
	if t == null:
		return
	var here: Vector3 = c.global_position
	var dest: Vector3
	if t.team == c.team:
		# Step in front of the ally, on the side of the nearest enemy.
		var foe = _nearest_enemy_champion(c.team, t.global_position, 10.0)
		var side := Vector3(here.x - t.global_position.x, 0.0, here.z - t.global_position.z)
		if foe != null:
			side = Vector3(foe.global_position.x - t.global_position.x, 0.0, foe.global_position.z - t.global_position.z)
		if side.length() < 0.05:
			side = Vector3(1, 0, 0)
		dest = t.global_position + side.normalized() * (t.radius + c.radius + 0.4)
	else:
		var back := Vector3(here.x - t.global_position.x, 0.0, here.z - t.global_position.z)
		if back.length() < 0.05:
			back = Vector3(-1, 0, 0)
		dest = t.global_position + back.normalized() * (t.radius + c.radius + 0.2)
	dest.y = here.y
	if not AbilityRunner.arrival_clear(here, dest, c.team):
		c.start_dash(dest, maxf(a.speed, 16.0))
		return
	var target_ref: WeakRef = weakref(t)
	c.start_dash(dest, maxf(a.speed, 16.0), func():
		var target = target_ref.get_ref()
		if not is_instance_valid(c) or not c.alive or not is_instance_valid(target) or not target.alive:
			return
		if target.team == c.team:
			target.slow_time = 0.0
			if a.empty_share > 0.0:
				# Shield Step: the ally is shielded too.
				target.grant_shield(AbilityRunner.ally_amount(c, target, a.empty_share + a.empty_share_hp_ratio * c.bonus_health()), 2.5, c)
				Relics.on_support(c, target, "shield")
				Game.emit_fx("shielded", target, null, {"ability": a, "source": c})
			Game.emit_fx("buffed", target, null, {"ability": a, "source": c})
		else:
			if not AbilityRunner.arrival_clear(c.global_position, target.global_position):
				return
			if not AbilityRunner.hit(c, target, AbilityRunner.scaled_damage(c, a), a):
				return
			add_eclipse(c, a.eclipse_gain + a.eclipse_gain_hp_ratio * c.bonus_health())
			Game.emit_fx("shielded", c, null, {"ability": a, "source": c}))


static func _full_eclipse(c, a: AbilityData) -> void:
	var at := Vector3(c.global_position.x, 0.0, c.global_position.z)
	var base := AbilityRunner.scaled_damage(c, a)
	for e in Game.enemies_of(c.team):
		if not (is_instance_valid(e) and e.alive and not e.is_structure and not e.is_ward):
			continue
		if Game.flat_dist(at, e.global_position) <= a.radius + e.radius:
			AbilityRunner.hit(c, e, base, a)
	c.eclipse_dome_until = Game.match_time + a.delay + a.duration
	c.eclipse_dome_cap = a.eclipse_cap
	c.eclipse_dome_cap_ratio = a.eclipse_cap_hp_ratio
	var field := FieldEffect.new()
	field.setup(c, 0.0, a)
	Game.world.add_child(field)
	field.global_position = at


# ------------------------------------------------------------ zones

## FieldEffect hook for fields with a kit_zone (once per tick, server only).
static func field_tick(field, tick: float) -> void:
	if field.visual_only:
		return
	var c = field.caster
	if c == null or not is_instance_valid(c):
		return
	var a: AbilityData = field.ability
	var inside_enemies := 0
	for e in Game.enemies_of(field.team):
		if not (is_instance_valid(e) and e.alive and e.is_champion):
			continue
		if Game.flat_dist(field.global_position, e.global_position) > a.radius + e.radius:
			continue
		inside_enemies += 1
		e.add_heal_cut("%s@%d" % [a.kit_zone, c.get_instance_id()], a.zone_cut_pct, tick + 0.15, c, true, true)
	match a.kit_zone:
		"roche_limit":
			RocheKit.zone_tick(field)
		"full_eclipse":
			if inside_enemies > 0 and c.alive:
				add_eclipse(c, (a.eclipse_gain + a.eclipse_gain_hp_ratio * c.bonus_health()) * inside_enemies * tick)
			if not field.has_meta("cleansed"):
				field.set_meta("cleansed", {})
			var done: Dictionary = field.get_meta("cleansed")
			for u in Game.units:
				if is_instance_valid(u) and u.alive and u.is_champion and u.team == field.team and not done.has(u) \
						and Game.flat_dist(field.global_position, u.global_position) <= a.radius + u.radius:
					done[u] = true
					u.cleanse(0.0)
					Game.emit_fx("buffed", u, null, {"ability": a, "source": c})
			if a.end_burst and c.alive and field._next_tick + FieldEffect.TICK > a.delay + a.duration + 0.001 \
					and not field.has_meta("burst"):
				field.set_meta("burst", true)
				var base := AbilityRunner.scaled_damage(c, a)
				for e in Game.enemies_of(field.team):
					if is_instance_valid(e) and e.alive and not e.is_structure and not e.is_ward \
							and Game.flat_dist(field.global_position, e.global_position) <= a.radius + e.radius:
						AbilityRunner.hit(c, e, base, a)
		"debris_field":
			var live: Array = c.get_meta("debris_fields", [])
			if not live.has(field):
				live = live.filter(func(f): return is_instance_valid(f))
				live.append(field)
				c.set_meta("debris_fields", live)


## Debris Field: healing or shield its cut stopped on `target` goes, split
## evenly, to Kessler's allied Voyagers standing in the same field.
static func _debris_splash(k, target, prevented: float, shield_gain: bool) -> void:
	for f in k.get_meta("debris_fields", []):
		if not is_instance_valid(f) or f.ability == null:
			continue
		var r: float = f.ability.radius
		if Game.flat_dist(f.global_position, target.global_position) > r + target.radius:
			continue
		var allies := []
		for u in Game.units:
			if is_instance_valid(u) and u.alive and u.is_champion and u.team == k.team \
					and Game.flat_dist(f.global_position, u.global_position) <= r + u.radius:
				allies.append(u)
		if allies.is_empty():
			return
		var share := prevented / float(allies.size())
		_splashing = true
		for u in allies:
			if shield_gain:
				u.add_shield(share, 2.0, k)
			else:
				u.heal(share, k)
		_splashing = false
		return


# ------------------------------------------------------------ Kessler

## AbilityRunner.apply_talent_hit hook: Cascade shards.
static func on_hit(src, target, a: AbilityData, _dealt: float) -> void:
	if a == null or not is_kessler(src) or src.puppet or target == null or not is_instance_valid(target):
		return
	if not target.is_champion or target.team == src.team:
		return
	var field_tick := a.kind == "field"
	if not field_tick and src.passive_stacks > 0 and target.alive:
		var bonus: float = float(src.passive_stacks) * (src.passive_value("amount") + src.passive_value("ap_ratio") * src.ability_power)
		src.passive_stacks = 0
		var was = Unit.pending_source
		Unit.pending_source = src.data.passive
		target.take_damage(bonus, src, Unit.DMG_ENERGY)
		Unit.pending_source = was
		Game.emit_fx("passive", src, null, {"effect": "cascade_spend", "target": target})
	if field_tick:
		# Debris Field: one shard per cast per Voyager, however many ticks.
		var seen: Dictionary = src.get_meta("debris_seen", {})
		var key: int = target.get_instance_id()
		if float(seen.get(key, -1.0)) > Game.match_time:
			return
		seen[key] = Game.match_time + a.delay + a.duration + 0.1
		src.set_meta("debris_seen", seen)
	gain_shard(src)


static func gain_shard(k) -> void:
	var cap := int(round(k.passive_value("count")))
	k.passive_stacks = mini(k.passive_stacks + 1, maxi(cap, 1))
	k.passive_stack_left = k.passive_value("stack_duration")
	k.shards_until = Game.match_time + k.passive_stack_left
	Game.emit_fx("passive", k, null, {"effect": "cascade"})


static func _clear_orbit(k, a: AbilityData, point: Vector3) -> void:
	var t = AbilityRunner.ally_target(k, point, a.cast_range)
	var amount := AbilityRunner.scaled_damage(k, a) + a.per_shard_shield * float(k.passive_stacks)
	k.passive_stacks = 0
	t.cleanse(0.0)
	t.grant_shield(AbilityRunner.ally_amount(k, t, amount), a.duration, k)
	Game.emit_fx("shielded", t, null, {"ability": a, "source": k})
	Relics.on_support(k, t, "shield")
	if t != k and a.also_caster:
		# Shared Orbit: Kessler keeps half.
		k.grant_shield(amount * 0.5, a.duration, k)
		Relics.on_support(k, k, "shield")
		Game.emit_fx("shielded", k, null, {"ability": a, "source": k})


## Kessler Syndrome's first target: the enemy nearest `point` within range.
static func chain_target(k, point: Vector3, max_range: float):
	var best = null
	var best_d := INF
	for e in Game.visible_enemies_of(k.team):
		if not (is_instance_valid(e) and e.alive and e.targetable) or e.is_structure or e.is_ward:
			continue
		if Game.flat_dist(k.global_position, e.global_position) > max_range + e.radius:
			continue
		var d := Game.flat_dist(e.global_position, point)
		if d < best_d:
			best_d = d
			best = e
	return best


static func _kessler_syndrome(k, a: AbilityData, point: Vector3) -> void:
	var first = chain_target(k, point, a.cast_range)
	if first == null:
		return
	var state := {"hits": {}, "budget": a.bounces, "done": 0, "base": AbilityRunner.scaled_damage(k, a)}
	SignalHop.launch(k, k.global_position + Vector3(0, 1.3, 0), first, a, 26.0, func(t): _chain_arrive(k, a, state, t))


static func _chain_arrive(k, a: AbilityData, state: Dictionary, t) -> void:
	if not is_instance_valid(k) or not is_instance_valid(t) or not t.alive:
		return
	var low: bool = t.is_champion and t.hp < t.max_hp * a.bounce_below_hp
	var landed := AbilityRunner.hit(k, t, state.base, a)
	state.done += 1
	if t.is_champion:
		state.hits[t] = int(state.hits.get(t, 0)) + 1
		if landed and is_instance_valid(t) and t.alive and a.shield_lock_duration > 0.0:
			t.add_heal_cut("kessler_syndrome", 1.0, a.shield_lock_duration, k, false, true)
		if landed and low:
			state.budget = mini(int(state.budget) + 1, a.max_bounces)
	if int(state.done) >= int(state.budget) or not is_instance_valid(t):
		return
	var next = _next_bounce(k, a, state, t)
	if next == null:
		return
	SignalHop.launch(k, t.global_position + Vector3(0, 1.0, 0), next, a, 26.0, func(n): _chain_arrive(k, a, state, n))


## The next unit the chain jumps to: an enemy within bounce_range of `from`
## (never `from` itself), Voyagers first, skipping Voyagers at the hit cap.
## Minion and monster hits don't count toward any cap.
static func _next_bounce(k, a: AbilityData, state: Dictionary, from):
	var best = null
	var best_score := INF
	for e in Game.visible_enemies_of(k.team):
		if not (is_instance_valid(e) and e.alive and e.targetable) or e == from or e.is_structure or e.is_ward:
			continue
		if e.is_champion and int(state.hits.get(e, 0)) >= a.hits_per_target:
			continue
		var d := Game.flat_dist(from.global_position, e.global_position)
		if d > a.bounce_range + e.radius:
			continue
		var score := d - (100.0 if e.is_champion else 0.0)
		if score < best_score:
			best_score = score
			best = e
	return best


# ------------------------------------------------------------ runner hooks

static func execute(caster, a: AbilityData, point: Vector3, _dir: Vector3) -> void:
	match a.kind:
		"totality":
			_totality(caster, a)
		"eclipse_step":
			_eclipse_step(caster, a, point)
		"full_eclipse":
			_full_eclipse(caster, a)
		"clear_orbit":
			_clear_orbit(caster, a, point)
		"kessler_syndrome":
			_kessler_syndrome(caster, a, point)


static func why_no_target(caster, a: AbilityData, point: Vector3) -> String:
	if a == null or caster == null:
		return ""
	if a.kind == "eclipse_step" and step_target(caster, point, a.cast_range) == null:
		return "No target in range"
	if a.kind == "kessler_syndrome" and chain_target(caster, point, a.cast_range) == null:
		return "No enemy in range"
	return ""


## Tooltip text for this file's kinds (AbilityText.effect).
static func effect_text(a: AbilityData, dmg: String, rng: String, rad: String, dur: String, _rank := 0) -> String:
	match a.kind:
		"totality":
			return "Spends your Eclipse shield: allied Voyagers within %s m, you included, are cleansed of stuns, roots, slows, silences, knock-ups, grounding, tethers and sight caps and share the shield evenly for %s s. With no shield, %s (+%s%% bonus health) is shared instead." \
					% [rad, dur, AbilityText._n(a.empty_share), AbilityText._n(a.empty_share_hp_ratio * 100.0)] \
					+ (" Allies are also healed for %d%% of what they get." % roundi(a.ally_heal_share * 100.0) if a.ally_heal_share > 0.0 else "")
		"eclipse_step":
			var s := "Dashes to a unit within %s m. An enemy takes %s damage and is knocked up for %s s, and you gain %s (+%s%% bonus health) Eclipse shield. An allied Voyager has its slows removed and you land between it and the nearest enemy." \
					% [rng, dmg, AbilityText._n(a.stun_duration), AbilityText._n(a.eclipse_gain), AbilityText._n(a.eclipse_gain_hp_ratio * 100.0)]
			if a.empty_share > 0.0:
				s += " The ally is also shielded for %s (+%s%% bonus health) for 2.5 s." % [AbilityText._n(a.empty_share), AbilityText._n(a.empty_share_hp_ratio * 100.0)]
			return s
		"full_eclipse":
			var s2 := "Slams down a %s m dome around you for %s s. Enemies inside take %s damage on cast, are slowed by %d%% while inside and receive no healing or shielding (fountains still heal). Each second, you gain %s (+%s%% bonus health) Eclipse shield per enemy Voyager inside, up to %s (+%s%% bonus health). Allied Voyagers are cleansed the first time they enter." \
					% [rad, dur, dmg, roundi(a.slow_pct * 100.0), AbilityText._n(a.eclipse_gain), AbilityText._n(a.eclipse_gain_hp_ratio * 100.0), AbilityText._n(a.eclipse_cap), AbilityText._n(a.eclipse_cap_hp_ratio * 100.0)]
			if a.end_burst:
				s2 += " When it ends, enemies inside take the cast damage again."
			return s2
		"clear_orbit":
			return "Sends your Cascade shards to an allied Voyager within %s m (or you): cleanses stuns, roots, slows, silences, knock-ups, grounding, tethers and sight caps, then shields for %s plus %s per shard for %s s. Spends the shards." \
					% [rng, dmg, AbilityText._n(a.per_shard_shield), dur] \
					+ (" Shielding an ally also shields you for half." if a.also_caster else "")
		"kessler_syndrome":
			return "Fires a cascade at an enemy within %s m that bounces to the nearest enemy within %s m, %d hits in all, each for %s damage. A hit on an enemy Voyager below %d%% health adds a bounce (up to %d). Each enemy Voyager is hit at most %d times per cast. Enemies hit can't gain shields for %s s." \
					% [rng, AbilityText._n(a.bounce_range), a.bounces, dmg, roundi(a.bounce_below_hp * 100.0), a.max_bounces, a.hits_per_target, AbilityText._n(a.shield_lock_duration)]
	return a.kind
