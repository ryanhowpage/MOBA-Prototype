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
	for m in nearby(c):
		var elapsed := minf(c.druid_aura_elapsed, Game.match_time - m.druid_healed_at)
		m.druid_tended_until = Game.match_time + 0.3
		m.hp = minf(m.max_hp, m.hp + m.max_hp * 0.02 * maxf(elapsed, 0.0))
		m.druid_healed_at = Game.match_time
	c.druid_aura_elapsed = 0.0

static func nearby(c) -> Array:
	var out := []
	for u in Game.units:
		if u is Minion and u.alive and u.team == c.team and Game.flat_dist(c.global_position, u.global_position) <= RADIUS:
			out.append(u)
	return out

static func focus_target(c, point: Vector3):
	var best = null
	var distance := INF
	for u in Game.visible_enemies_near(c.team, c.global_position, RADIUS):
		if u.is_champion and u.targetable and Game.flat_dist(c.global_position, u.global_position) <= RADIUS:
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
	var growth := 0.1 * (int(c.ranks.Q) - 1)
	growth += c.abilities.Q.brood_health_pct
	var maturity := 0.15 * int(c.ranks.R)
	m.max_hp *= (1.0 + growth) * (1.0 + maturity)
	m.hp = m.max_hp
	m.attack_damage *= 1.0 + maturity
	m.druid_spawn_maturity = maturity
	Game.world.add_child(m)
	m.global_position = point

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
