class_name DroneDruidKit
extends RefCounted

const KINDS := ["melee", "caster", "cannon"]
const RADIUS := 15.0

## Brood Shift (Q) swaps the brood's spawn (R), W and E. Each spawn keeps its
## own cooldown in druid_q_cooldowns (named before spawns moved to R).
const BROOD_KEYS := ["R", "W", "E"]
const SPAWN_KINDS := ["sprout", "hornet_nest", "carapace_hatch"]

static func shift(c, brood: int) -> void:
	if c.druid_brood == brood:
		return
	c.druid_q_cooldowns[c.druid_brood] = c.cooldowns.R
	c.druid_brood = brood
	for i in 3:
		var key: String = BROOD_KEYS[i]
		c.base_abilities[key] = _base_of(c.data, key) if brood == 0 else c.data.brood_variants[(brood - 1) * 3 + i]
		c._refresh_ability(key)
	c.cooldowns.R = c.druid_q_cooldowns[brood]

static func _base_of(d, key: String):
	for a in d.abilities:
		if a != null and a.key == key:
			return a
	return null

static func is_spawn(a) -> bool:
	return a != null and a.kind in SPAWN_KINDS

static func tick(c, delta: float) -> void:
	for i in 3:
		if i != c.druid_brood:
			c.druid_q_cooldowns[i] = maxf(0.0, c.druid_q_cooldowns[i] - delta)
	if not c.alive:
		c.druid_aura_elapsed = 0.0
		return
	c.druid_aura_elapsed += delta
	if c.druid_aura_elapsed < 0.25:
		return
	# Brood Shift passive: nearby minions of the current brood take less
	# damage from Voyagers (needs a Q rank).
	var q = c.abilities.get("Q")
	if q != null and q.brood_guard_pct > 0.0 and int(c.ranks.get("Q", 0)) > 0:
		for m in nearby(c):
			if m.kind == KINDS[c.druid_brood]:
				if Game.match_time >= m.druid_guard_until:
					m.druid_guard_pct = 0.0
				m.druid_guard_pct = maxf(m.druid_guard_pct, q.brood_guard_pct)
				m.druid_guard_until = Game.match_time + 0.35
	var p: PassiveData = c.data.passive
	if p.move_speed_pct <= 0.0 and p.regen_pct <= 0.0:
		# Hive Tending no longer heals or speeds up minions (12/7); the aura
		# stays in code so the numbers can come back from data.
		c.druid_aura_elapsed = 0.0
		return
	for m in nearby(c):
		var elapsed := minf(c.druid_aura_elapsed, Game.match_time - m.druid_healed_at)
		m.druid_tended_until = Game.match_time + 0.3
		m.druid_tended_speed = p.move_speed_pct
		m.hp = minf(m.max_hp, m.hp + m.max_hp * p.regen_pct * maxf(elapsed, 0.0))
		m.druid_healed_at = Game.match_time
	c.druid_aura_elapsed = 0.0

## Brood Maturity: Q's per-rank bonus times Q ranks learned.
static func maturity(c) -> float:
	var q = c.abilities.get("Q")
	return (q.brood_maturity_pct if q != null else 0.0) * int(c.ranks.get("Q", 0))


## "Nearby" for every spell and Hive Tending: the passive's radius (15 m).
static func radius(c) -> float:
	return c.data.passive.radius if c.data != null and c.data.passive != null else RADIUS


static func nearby(c) -> Array:
	var out := []
	var r := radius(c)
	for u in Game.units:
		if u is Minion and not (u is AlliedHauler) and u.alive and u.team == c.team and Game.flat_dist(c.global_position, u.global_position) <= r:
			out.append(u)
	return out

static func focus_target(c, point: Vector3):
	var best = null
	var distance := INF
	var r := radius(c)
	for u in Game.visible_enemies_near(c.team, c.global_position, r):
		if u.is_champion and u.targetable and Game.flat_dist(c.global_position, u.global_position) <= r:
			var d := Game.flat_dist(point, u.global_position)
			if d < distance:
				best = u
				distance = d
	return best

static func nearest_team_lane(team: int, point: Vector3):
	var best = null
	var distance := INF
	for lane in Game.lanes:
		if lane.has_team(team) and lane.distance_to(point) < distance:
			distance = lane.distance_to(point)
			best = lane
	return best

## `a`: the hatching ability, his own R or a copy on tape.
static func spawn(c, point: Vector3, a: AbilityData) -> void:
	point = Game.clamp_to_map(point)
	var m := Minion.new()
	m.configure(KINDS[SPAWN_KINDS.find(a.kind)], c.team)
	m.set_lane(nearest_team_lane(c.team, point))
	m.lane_z = randf_range(-1.2, 1.2)
	m.gold_value = roundi(m.gold_value * Game.mode_rules().minion_gold_mult)
	m.druid_spawn_owner = c
	var growth: float = a.brood_health_pct
	var power: float = a.brood_damage_pct
	var maturity := maturity(c)
	m.max_hp *= (1.0 + growth) * (1.0 + maturity)
	m.hp = m.max_hp
	m.attack_damage *= (1.0 + power) * (1.0 + maturity)
	m.druid_spawn_maturity = maturity
	Game.world.add_child(m)
	# Never hatch inside a rock, wall or tower if he targets one.
	m.global_position = Game.push_out_of_rocks(point, m.radius)

static func execute(c, a: AbilityData, point: Vector3) -> void:
	if a.kind == "brood_shift":
		shift(c, (c.druid_brood + 1) % 3)
		return
	if is_spawn(a):
		for i in int(a.get_meta(&"brood", 2 if a.brood_extra_spawn else 1)):
			spawn(c, point, a)
		return
	var target = focus_target(c, point) if a.key == "E" else null
	for m in nearby(c):
		if m.kind != KINDS[c.druid_brood]:
			continue
		if a.key == "W":
			m.druid_buff(c)
		elif target != null and not m.is_super:
			m.druid_focus(c, target)
