class_name MaserKit
extends VoyagerKit
## Maser, the Tuning Fork. In Phase: attacks deal energy damage (kinetic to
## structures) and hit harder for each one in a row on the same target. Long
## Pulse is held to charge and fires a beam. Hold The Note adds attack speed
## and keeps the count between targets. Kick Pulse blasts the floor and throws
## Maser back. Standing Wave ties a beam to an enemy Voyager that hurts it and
## lowers its Energy Resist until it gets away or a wall cuts it.

## Seconds between two hits of Standing Wave.
const BEAT := 0.5
## Keeps an Energy Resist cut alive between two frames.
const CUT_HOLD := 0.25
## A stun, a knock or any of these stops Long Pulse at a cost.
const BREAKS_PULSE := ["stun", "sleep", "fright", "knock"]

## Attacks in a row on `last`, up to the passive's "steps".
var count := 0
var last = null
## Seconds left of Hold The Note.
var note := 0.0
## Standing Wave's beams: {to: Unit, power: float, t: seconds held, hit: seconds to the next hit}.
## On clients only `to` and `power` are known.
var locks: Array[Dictionary] = []
var _wave: AbilityData
## How long the charge on screen has run, on every machine.
var _charging := 0.0
## Target -> the beam drawn to it.
var _drawn := {}


# ----------------------------------------------------------------- casting

func cast(a: AbilityData, _point: Vector3, dir: Vector3) -> void:
	match a.key:
		"Q":
			_long_pulse(a, dir)
		"W":
			_hold_the_note(a)
		"E":
			_kick_pulse(a, dir)
		"R":
			_standing_wave(a, _point)


func playing() -> bool:
	return not locks.is_empty()


func why_not(a: AbilityData, point: Vector3) -> String:
	if a.key == "R" and _aimed(point, a.cast_range) == null:
		return "No enemy Voyager in range"
	return ""


## `a` already has the damage and reach of the charge; the bonus Kinetic part
## and Broad Beam's width are the kit's to add.
func _long_pulse(a: AbilityData, dir: Vector3) -> void:
	var full: AbilityData = c.abilities["Q"]
	if a.damage < full.damage and LoreBondsT.mirror_charges(c, c.global_position, Game.clamp_to_map(c.global_position + dir * a.cast_range), a.width * 0.5):
		a = full.charged(full.charge_time)
	var shot: AbilityData = a.duplicate()
	if full.damage > 0.0:
		shot.bonus_ad_ratio = full.bonus_ad_ratio * clampf(a.damage / full.damage, 0.0, 1.0)
	var beam := LightBeam.new()
	beam.caster = c
	beam.team = c.team
	beam.ability = shot
	beam.branches = false
	beam.start = Vector3(c.global_position.x, 0.0, c.global_position.z)
	beam.end = Game.clamp_to_map(beam.start + dir * shot.cast_range)
	beam.width = shot.width
	beam.damage = AbilityRunner.scaled_damage(c, shot)
	Game.world.add_child(beam)


func _hold_the_note(a: AbilityData) -> void:
	note = a.duration
	c.apply_haste(0.0, a.attack_speed_pct, a.duration)
	if a.num("clean") > 0.0:
		c._slow_durations.clear()
		c.slow_time = 0.0
		c.slow_pct = 0.0
	moment("note", "W", c, Vector3.INF, {"dur": a.duration})


func _kick_pulse(a: AbilityData, dir: Vector3) -> void:
	var from := c.global_position
	var amount := AbilityRunner.scaled_damage(c, a)
	for u in Game.enemies_of(c.team):
		if _hittable(u) and Game.flat_dist(u.global_position, from) <= a.radius + u.radius:
			AbilityRunner.hit(c, u, amount, a)
	c.start_dash(from - dir * a.cast_range, a.speed)


func _standing_wave(a: AbilityData, point: Vector3) -> void:
	var first = _aimed(point, a.cast_range)
	if first == null:
		return
	_wave = a
	locks.clear()
	_lock(first, 1.0)
	if a.num("pair") > 0.0:
		var second = null
		var best: float = a.num("pair_reach")
		for u in Game.enemies_of(c.team):
			if u == first or not _lockable(u) or Game.flat_dist(u.global_position, c.global_position) > a.num("leash"):
				continue
			var gap := Game.flat_dist(u.global_position, first.global_position)
			if gap <= best:
				best = gap
				second = u
		if second != null:
			_lock(second, a.num("pair"))


func _lock(u, power: float) -> void:
	locks.append({"to": u, "power": power, "t": 0.0, "hit": BEAT})


func _hittable(u) -> bool:
	return is_instance_valid(u) and u.alive and u.targetable and not u.is_structure and not u.is_ward


func _lockable(u) -> bool:
	return _hittable(u) and u.is_champion and not u.in_stasis() and Game.can_see(c.team, u) and _clear_to(u)


## No wall and no Outer Door between Maser and `u` (seen round a corner is
## clear, as for sight).
func _clear_to(u) -> bool:
	var a := c.global_position
	var b: Vector3 = u.global_position
	return SightBlockers.current().can_see_point(Vector2(a.x, a.z), Vector2(b.x, b.z), u.radius) and not AirlockKit.separated(a, b)


## The enemy Voyager nearest `point` that Standing Wave can reach, or null.
func _aimed(point: Vector3, reach: float):
	var best = null
	var best_gap := INF
	for u in Game.enemies_of(c.team):
		if not _lockable(u) or Game.flat_dist(u.global_position, c.global_position) > reach:
			continue
		var gap := Game.flat_dist(u.global_position, point)
		if gap < best_gap:
			best_gap = gap
			best = u
	return best


# -------------------------------------------------------------- simulation

func tick(delta: float) -> void:
	# In Phase: only the shot that leaves for a structure is kinetic.
	if not is_guest():
		c.attack_damage_type = Unit.DMG_ENERGY
	note = maxf(note - delta, 0.0)
	if not is_instance_valid(last):
		last = null
	for l in locks.duplicate():
		_hold(l, delta)


func _hold(l: Dictionary, delta: float) -> void:
	var u = l.to
	l.t += delta
	if not is_instance_valid(u) or not u.alive:
		locks.erase(l)
		return
	if not u.targetable or not _clear_to(u) or Game.flat_dist(u.global_position, c.global_position) > _wave.num("leash"):
		locks.erase(l)
		moment("r_break", "R", u)
		if lost_sight(u):
			# They got away into the fog: the wave snaps on our end too.
			moment("r_break", "R", c)
		return
	# One step at once and one more each second, so the last second has it all.
	var steps := _wave.duration
	u.apply_energy_cut(_wave.num("cut") * minf(floorf(l.t) + 1.0, steps) / steps, CUT_HOLD)
	l.hit -= delta
	if l.hit <= 0.0001:
		l.hit += BEAT
		AbilityRunner.hit(c, u, AbilityRunner.scaled_damage(c, _wave) * BEAT * l.power, _wave)
	if l.t >= _wave.duration - 0.0001:
		locks.erase(l)


func attack_damage(t, dmg: float) -> float:
	c.attack_damage_type = Unit.DMG_KINETIC if t.is_structure else Unit.DMG_ENERGY
	if t != last and note <= 0.0:
		count = 0
	var step := LoreBondsT.head_start(c, t, count)
	if step > count:
		count = step
		last = t
	if c.attack_damage > 0.0:
		dmg *= 1.0 + pnum("nrg") * c.ability_power / c.attack_damage
	return dmg * (1.0 + pnum("step") * count)


func attack_landed(t, amount: float) -> void:
	if amount <= 0.0:
		return
	if t != last and note <= 0.0:
		count = 0
	last = t
	var before := count
	count = mini(count + 1, int(pnum("steps")))
	# Every attack draws its beam; only a new step sounds.
	var step := ceili(5.0 * count / pnum("steps"))
	moment("passive_phase_%d" % step if count > before else "in_phase", "passive", t, Vector3.INF, {"n": step})


func controlled(what: String) -> void:
	if what == "stasis":
		locks.clear()
	if not is_guest() and c.charging_key == "Q" and what in BREAKS_PULSE:
		var q: AbilityData = c.abilities["Q"]
		c.cancel_charge()
		c.cooldowns["Q"] = c.cooldown_after_haste(q) * q.num("broken")


func died(_killer) -> void:
	count = 0
	last = null
	note = 0.0
	locks.clear()


func move_mult() -> float:
	return 1.0 - num("Q", "drag") if not is_guest() and c.charging_key == "Q" else 1.0


# -------------------------------------------------------------------- bots

func bot_urgent(ai) -> bool:
	# The beam follows the target while it charges.
	if c.charging_key == "Q" and ai._enemy_valid() and Game.can_see(c.team, ai.enemy):
		c.update_charge_aim(ai._predict(0.1))
	return false


func bot(ai, _hp_ratio: float) -> bool:
	# Stay on the target the count is for while it is in reach.
	if count >= 2 and last != null and is_instance_valid(last) and last.alive and last.targetable and last.is_champion \
			and Game.can_see(c.team, last) and c.in_attack_range(last):
		ai.enemy = last
	if not ai._enemy_valid():
		return false
	var foe = ai.enemy
	if not foe.is_champion or not Game.can_see(c.team, foe):
		return false
	var gap := Game.flat_dist(c.global_position, foe.global_position)
	var near = _nearest_foe()
	var near_gap: float = Game.flat_dist(c.global_position, near.global_position) if near != null else INF
	# Kick away from a melee enemy, but never back into a tower's reach.
	if near != null and near_gap <= 2.5 and near.projectile_speed <= 0.0 and c.can_cast("E"):
		var away: Vector3 = c.global_position - c.global_position.direction_to(near.global_position) * c.abilities["E"].cast_range
		if not ai._in_enemy_tower_range(away, 0.0) and c.cast("E", near.global_position):
			return true
	if c.can_cast("R") and _bot_wave(foe):
		return true
	if gap <= c.attack_range + 1.0 and c.can_cast("W") and (count >= 2 or ai._enemy_champions_within(8.0) >= 2):
		return c.cast("W", c.global_position)
	if c.can_cast("Q"):
		var q: AbilityData = c.abilities["Q"]
		if near_gap > 4.0 and gap <= q.cast_range - 0.5:
			return c.begin_charge("Q", ai._predict(q.charge_time))
		if gap <= q.charge_min_range - 0.5 and not c.in_attack_range(foe):
			return c.begin_charge("Q", ai._predict(0.15), 0.15)
	return false


## Standing Wave: the toughest enemy Voyager in a fight of two or more, the
## closest one alone, and never one about to die anyway.
func _bot_wave(foe) -> bool:
	var a: AbilityData = c.abilities["R"]
	var close := []
	for u in Game.visible_enemies_of(c.team):
		if _lockable(u) and Game.flat_dist(u.global_position, c.global_position) <= a.cast_range - 0.5:
			close.append(u)
	if close.is_empty():
		return false
	var pick = foe if foe in close else close[0]
	if close.size() >= 2:
		for u in close:
			if u.hp * (100.0 + u.energy_resist) > pick.hp * (100.0 + pick.energy_resist):
				pick = u
	if pick.hp < pick.max_hp * 0.2:
		return false
	return c.cast("R", pick.global_position)


func _nearest_foe():
	var best = null
	var gap := INF
	for u in Game.visible_enemies_of(c.team):
		if u.is_champion and u.alive and u.targetable:
			var d := Game.flat_dist(c.global_position, u.global_position)
			if d < gap:
				gap = d
				best = u
	return best


# -------------------------------------------------------- shown on clients

func public_state(team: int, id_of: Callable) -> Dictionary:
	var out := {}
	if count > 0:
		out["n"] = count
	if note > 0.0:
		out["w"] = snappedf(note, 0.1)
	var ties := []
	for l in locks:
		if is_instance_valid(l.to) and (team < 0 or Game.can_see(team, l.to)):
			ties.append([id_of.call(l.to), l.power])
	if not ties.is_empty():
		out["r"] = ties
	return out


func apply_public(state: Dictionary, unit_of: Callable) -> void:
	count = int(state.get("n", 0))
	note = float(state.get("w", 0.0))
	var before := locks
	locks = []
	for row in state.get("r", []):
		var u = unit_of.call(row[0])
		if u == null or not is_instance_valid(u):
			continue
		var held := 0.0
		for l in before:
			if l.to == u:
				held = l.t
		locks.append({"to": u, "power": float(row[1]), "t": held, "hit": BEAT})


func present(delta: float) -> void:
	if is_guest():
		_draw_beams()
		return
	c.attack_damage_type = Unit.DMG_ENERGY
	_charging = _charging + delta if c.charging_key == "Q" and c.alive else 0.0
	var m = c.model
	if m != null and is_instance_valid(m) and "in_phase" in m:
		m.in_phase = move_toward(m.in_phase, count / maxf(pnum("steps"), 1.0), delta * 4.0)
		m.charge = c.abilities["Q"].charge_fraction(_charging) if _charging > 0.0 else 0.0
		m.note = note
	_draw_beams()


func _draw_beams() -> void:
	if not AbilityFx.enabled():
		return
	for u in _drawn.keys():
		if not is_instance_valid(u) or not is_instance_valid(_drawn[u]) or not _tied_to(u):
			_drawn.erase(u)
	for l in locks:
		if is_instance_valid(l.to) and not _drawn.has(l.to):
			var to = l.to
			# Drawn in the skin they wear.
			var beam = FxKit.script_for(FxCatalog.recipe("maser:R", "", c)).hold(c, to, ult().duration - l.t, func() -> bool: return _tied_to(to), l.power)
			SkinKit.painting = null
			if beam != null:
				_drawn[to] = beam


func _tied_to(u) -> bool:
	return locks.any(func(l: Dictionary) -> bool: return l.to == u)


func plate_text() -> String:
	return "%d/%d" % [count, int(pnum("steps"))] if count > 0 else ""
