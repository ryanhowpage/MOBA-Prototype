class_name DroneDruidKit
extends RefCounted

const KINDS := ["melee", "caster", "cannon"]
const RADIUS := 15.0

static func shift(c, brood: int) -> void:
	if c.druid_brood == brood:
		return
	c.druid_q_cooldowns[c.druid_brood] = c.cooldowns.Q
	c.druid_brood = brood
	for i in 3:
		var key: String = ["Q", "W", "E"][i]
		c.base_abilities[key] = c.data.abilities[i] if brood == 0 else c.data.brood_variants[(brood - 1) * 3 + i]
		c._refresh_ability(key)
	c.cooldowns.Q = c.druid_q_cooldowns[brood]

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

## Brood Maturity: R's per-rank bonus times R ranks learned (0 before level 6).
static func maturity(c) -> float:
	var r = c.abilities.get("R")
	return (r.brood_maturity_pct if r != null else 0.0) * int(c.ranks.get("R", 0))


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

static func spawn(c, point: Vector3) -> void:
	point = Game.clamp_to_map(point)
	var m := Minion.new()
	m.configure(KINDS[c.druid_brood], c.team)
	m.set_lane(nearest_team_lane(c.team, point))
	m.lane_z = randf_range(-1.2, 1.2)
	m.gold_value = roundi(m.gold_value * Game.mode_rules().minion_gold_mult)
	m.druid_spawn_owner = c
	var growth: float = c.abilities.Q.brood_health_pct
	var maturity := maturity(c)
	m.max_hp *= (1.0 + growth) * (1.0 + maturity)
	m.hp = m.max_hp
	m.attack_damage *= 1.0 + maturity
	m.druid_spawn_maturity = maturity
	Game.world.add_child(m)
	# Never hatch inside a rock, wall or tower if he targets one.
	m.global_position = Game.push_out_of_rocks(point, m.radius)

static func execute(c, a: AbilityData, point: Vector3) -> void:
	if a.key == "R":
		shift(c, (c.druid_brood + 1) % 3)
		return
	if a.key == "Q":
		spawn(c, point)
		if a.brood_extra_spawn:
			spawn(c, point)
		return
	var target = focus_target(c, point) if a.key == "E" else null
	for m in nearby(c):
		if m.kind != KINDS[c.druid_brood]:
			continue
		if a.key == "W":
			m.druid_buff(c)
		elif target != null and not m.is_super:
			m.druid_focus(c, target)
