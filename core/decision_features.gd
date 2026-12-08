class_name DecisionFeatures
extends RefCounted
## Visible combat context used by both the decision recorder and the learned fight policy.

static func collect(visible_by_team: Dictionary, fronts: Dictionary) -> void:
	for team in Game.team_count:
		visible_by_team[team] = []
		fronts[team] = {}
	for unit in Game.units:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		if not (unit.is_champion or unit is Tower or unit is Minion):
			continue
		for team in Game.team_count:
			if Game.can_see(team, unit):
				visible_by_team[team].append(unit)
		if unit is Minion and unit.lane != null and fronts.has(unit.team):
			var team_fronts: Dictionary = fronts[unit.team]
			var progress: float = unit.lane.team_progress(unit.team, unit.global_position)
			team_fronts[unit.lane] = maxf(team_fronts.get(unit.lane, -INF), progress)


static func build(c: Champion, visible: Array, fronts: Dictionary, powers: Dictionary, three_teams_of_three: bool) -> PackedFloat32Array:
	var p := c.global_position
	var values := PackedFloat32Array([c.hp / maxf(c.max_hp, 1), c.mana / maxf(c.max_mana, 1), c.level / 18.0])
	for key in ["Q", "W", "E", "R"]:
		values.append(int(c.can_cast(key)))
	for index in 2:
		values.append(int(c.can_use_spell(index)))
	values.append(c.gold / 3000.0)
	var allies := []
	var enemies := []
	var near_allies := 0
	var near_enemies := 0
	var own_tower := INF
	var enemy_tower := INF
	var tower_threat := false
	var own_wave := 0
	var enemy_wave := 0
	var lane = Game.nearest_lane(p)
	var front: float = fronts.get(lane, -INF)
	var mine := Vector2.ZERO
	var theirs := Vector2.ZERO
	var minion_weight := BotTuning.for_team(c.team).minion_odds_weight
	for u in visible:
		var d := Game.flat_dist(u.global_position, p)
		var allied: bool = u.team == c.team
		var in_fight: bool = d <= u.attack_range + u.radius + 1.0 if u is Tower else d <= 12.0
		if in_fight:
			if not powers.has(u):
				powers[u] = BotAI._power(u)
			var strength: Vector2 = powers[u]
			if u is Minion:
				strength *= minion_weight
			if allied:
				mine += strength
			else:
				theirs += strength
		if u == c:
			continue
		if u.is_champion:
			if allied:
				allies.append([d, u])
				near_allies += int(d <= 12.0)
			else:
				enemies.append([d, u])
				near_enemies += int(d <= 12.0)
		elif u is Tower:
			if allied:
				own_tower = minf(d, own_tower)
			else:
				enemy_tower = minf(d, enemy_tower)
				tower_threat = tower_threat or u.in_attack_range(c)
		elif u is Minion:
			if allied:
				own_wave += int(d <= 8.0)
			else:
				enemy_wave += int(d <= 8.0)
	for group in [enemies, allies]:
		group.sort_custom(func(a, b): return a[0] < b[0])
	for i in 3:
		values.append(enemies[i][0] / 20.0 if i < enemies.size() else -1.0)
		values.append(enemies[i][1].hp / maxf(enemies[i][1].max_hp, 1) if i < enemies.size() else -1.0)
		values.append((enemies[i][1].level - c.level) / 18.0 if i < enemies.size() else -1.0)
	for i in 2:
		values.append(allies[i][0] / 20.0 if i < allies.size() else -1.0)
		values.append(allies[i][1].hp / maxf(allies[i][1].max_hp, 1) if i < allies.size() else -1.0)
	var odds := BotAI.fight_odds_from_power(mine, theirs)
	values.append_array(PackedFloat32Array([near_enemies, near_allies, odds,
		enemy_tower / 20.0 if is_finite(enemy_tower) else -1.0, int(tower_threat),
		own_tower / 20.0 if is_finite(own_tower) else -1.0, own_wave, enemy_wave,
		absf(front - lane.team_progress(c.team, p)) / 20.0 if is_finite(front) else -1.0,
		Game.match_time / 2400.0, int(three_teams_of_three)]))
	return values
