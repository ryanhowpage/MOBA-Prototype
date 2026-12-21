class_name SpellRunner
extends RefCounted
## Turns a utility spell (SpellData) into something happening in the world.
## Champion.use_spell checks the cooldown and calls run(); run() returns ""
## when the spell went off (or, for Relay Transit, when its channel started)
## and otherwise why not, so a miss costs no cooldown.


## Runs spell `s` for `caster` aimed at `point`. `on_done` is called once the
## spell has fully happened: at once for most, at the end of the channel for
## Relay Transit (and never if the channel is canceled).
static func run(caster, s: SpellData, point: Vector3, on_done: Callable) -> String:
	var why := ""
	match s.kind:
		"blink":
			AbilityRunner.execute(caster, s, point)
		"haste":
			caster.apply_haste(s.move_speed_pct, s.attack_speed_pct, s.duration, s.haste_fades)
			Game.emit_fx("buffed", caster, null, {"ability": s, "source": caster})
		"medkit":
			_medkit(caster, s)
		"team_shield":
			var amount: float = s.amount_at(caster.level)
			for u in allies_near(caster, s.radius):
				AbilityRunner._give_shield(u, amount, s.duration, caster)
				Game.emit_fx("shielded", u, null, {"ability": s, "source": caster})
		"burn":
			var t = enemy_champion_near(caster, point, s.cast_range)
			if t == null:
				return "No enemy Voyager within %d m" % int(s.cast_range)
			caster.face_point(t.global_position)
			t.apply_burn(s.amount_at(caster.level), s.duration, caster, s.damage_type_id())
			if s.wound_pct > 0.0:
				t.apply_wounds(s.wound_pct, s.duration)
			if s.reveal:
				t.reveal_to(caster.team, s.duration)
			Game.emit_fx("spell_hit", t, null, {"ability": s, "source": caster})
		"jammer":
			var t = enemy_champion_near(caster, point, s.cast_range)
			if t == null:
				return "No enemy Voyager within %d m" % int(s.cast_range)
			caster.face_point(t.global_position)
			t.apply_slow(s.slow_pct, s.slow_duration)
			t.apply_jam(s.damage_dealt_cut, s.damage_taken_pct, s.duration)
			t.mark_cc(caster, s.slow_duration, false)
			Game.emit_fx("spell_hit", t, null, {"ability": s, "source": caster})
		"cleanse":
			caster.cleanse(s.immunity)
		"salvage_claw":
			var t = claw_target(caster, point, s.cast_range)
			if t == null:
				return "No monster, drone or enemy minion within %d m" % int(s.cast_range)
			caster.face_point(t.global_position)
			Game.emit_fx("spell_hit", t, null, {"ability": s, "source": caster})
			t.take_damage(s.amount_at(caster.level), caster, s.damage_type_id())
			caster.heal(caster.max_hp * s.heal_max_hp_pct, caster)
		"transit":
			why = _start_transit(caster, s, point, on_done)
			return why
		"revive":
			if caster.alive:
				return "Revive works only while you're dead"
			caster.revive_now()
		_:
			return "Unknown spell kind %s" % s.kind
	if on_done.is_valid():
		on_done.call()
	return ""


## Heals the caster and the most hurt allied champion near it (by share of
## health missing), and speeds both up.
static func _medkit(caster, s: SpellData) -> void:
	var amount: float = s.amount_at(caster.level)
	var who := [caster]
	var worst = null
	var worst_ratio := 2.0
	for u in allies_near(caster, s.radius):
		if u == caster:
			continue
		var r: float = u.hp / maxf(u.max_hp, 1.0)
		if r < worst_ratio:
			worst_ratio = r
			worst = u
	if worst != null:
		who.append(worst)
	for u in who:
		u.heal(amount, caster)
		u.apply_haste(s.move_speed_pct, 0.0, s.duration)
		Relics.on_support(caster, u, "heal")
		Game.emit_fx("healed", u, null, {"ability": s, "source": caster})


## Starts the Relay Transit channel toward the destination nearest `point`.
static func _start_transit(caster, s: SpellData, point: Vector3, on_done: Callable) -> String:
	if caster.get("carried_cell") != null:
		return "Can't transit while carrying a relay cell"
	var dest = transit_destination(caster, point)
	if dest == null:
		return "No allied tower, minion or ward to transit to"
	# Held weakly: a ward can expire during the channel, and a lambda that
	# captured it directly logs an engine error when it runs.
	var dest_ref: WeakRef = weakref(dest)
	var landing: Vector3 = arrival_spot(caster, dest)
	var arrive := func() -> void:
		if not is_instance_valid(caster) or not caster.alive:
			return
		# The destination may have fallen during the channel: pick again.
		var held = dest_ref.get_ref()
		var d = held if (held != null and held.alive) else transit_destination(caster, point)
		if d == null:
			return
		# A minion walks on during the channel: land where the marker showed
		# (both teams saw it, and the camera preview and fog used it), as long
		# as that minion still stands.
		var spot: Vector3 = landing if (d == held and d is Minion) else arrival_spot(caster, d)
		Game.emit_fx("recall_depart", caster)
		ReactorPage.move_self(caster, Vector3(spot.x, caster.global_position.y, spot.z), true)
		caster._last_pos = caster.global_position
		caster.move_target = null
		Game.emit_fx("recall_done", caster)
		if on_done.is_valid():
			on_done.call()
	if not caster.start_channel(s.delay, "Relay Transit", arrive, "transit", landing):
		return "Busy"
	return ""


## Allied champions (the caster included) within `r` meters of the caster.
static func allies_near(caster, r: float) -> Array:
	var out := []
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == caster.team):
			continue
		if u == caster or Game.flat_dist(u.global_position, caster.global_position) <= r + u.radius:
			out.append(u)
	if not out.has(caster) and caster.alive:
		out.push_front(caster)
	return out


## The visible enemy champion nearest `point` that is within `reach` of the
## caster (edge to edge), or null.
static func enemy_champion_near(caster, point: Vector3, reach: float):
	var best = null
	var best_d := INF
	for e in Game.visible_enemies_of(caster.team):
		if not (e.is_champion and e.alive and e.targetable):
			continue
		if Game.flat_dist(caster.global_position, e.global_position) > reach + caster.radius + e.radius:
			continue
		var d: float = Game.flat_dist(point, e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


## Both bot target selection and the cast must agree on what the Claw can hit.
static func can_claw(caster, u, reach: float) -> bool:
	return is_instance_valid(u) and u.alive and u.targetable and u.team != caster.team \
		and not (u is AlliedHauler) and (u.is_monster or u is Minion) \
		and Game.can_see(caster.team, u) \
		and Game.flat_dist(caster.global_position, u.global_position) <= reach + caster.radius + u.radius


## Salvage Claw's target: the monster, Salvage drone or enemy minion nearest
## `point` within `reach` of the caster. Never a champion, tower or ward.
static func claw_target(caster, point: Vector3, reach: float):
	var best = null
	var best_d := INF
	for u in Game.units:
		if not can_claw(caster, u, reach):
			continue
		var d: float = Game.flat_dist(point, u.global_position)
		if d < best_d:
			best_d = d
			best = u
	return best


## Relay Transit's destination: the allied tower (recaptured ruins hold one),
## lane minion or ward nearest `point`, or null. For a minion the caster
## lands where it stood when the channel began (the marker's spot).
static func transit_destination(caster, point: Vector3):
	var best = null
	var best_d := INF
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.team == caster.team):
			continue
		if not (u is Tower or u.is_ward or u is Minion) or u is SupplyPod or u is AlliedHauler:
			continue
		var d: float = Game.flat_dist(point, u.global_position)
		if d < best_d:
			best_d = d
			best = u
	return best


## Where a transit to `dest` lands: just beside it, on the side toward the
## caster's own fountain, out of any rock.
static func arrival_spot(caster, dest) -> Vector3:
	var home: Vector3 = caster.spawn_point - dest.global_position
	home.y = 0.0
	if home.length() < 0.1:
		home = Vector3(1, 0, 0)
	var spot: Vector3 = dest.global_position + home.normalized() * (dest.radius + caster.radius + 0.8)
	spot = Game.clamp_to_map(spot)
	return Game.push_out_of_rocks(spot, caster.radius)
