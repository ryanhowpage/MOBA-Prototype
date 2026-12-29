class_name JungleAI
extends BotAI
## A bot that plays the jungle on the 5v5 map instead of a lane. It clears
## the minor camps on its own side (the far side's too once nothing closer is
## up), takes the major camps once it is strong enough and uses the relay
## cell it earned there (Power Cell: overload an allied tower, or cash it in at the
## fountain if no tower is left; Signal Cell: plant a beacon), takes the
## Salvage drones when it is strong enough or has help, picks up the salvage
## they leave, and ganks: it leaves the jungle to jump an enemy champion near
## it when its side has the numbers or the enemy is hurt, and gives up the
## chase after a while or at an enemy tower. With nothing up in the jungle
## soon, or while it is still too weak to clear a camp alone (it estimates
## the fight from both sides' damage and health), it helps out on the lane
## nearest to it. On Relay Prime it routes to the Overclock Sentinel buff camp
## ahead of the others (bot_tuning camp_bonus) unless it still holds most of
## the buff.
##
## The shared parts (shopping, recalling, skill points, team buffs, healing
## allies) come from BotAI. Positionless: any champion can be sent to the
## jungle from the select screen, and nothing here depends on its class.

## Level from which it takes the major camps (relay cells).
@export var major_camp_level := 4

## No dashes at camps with an enemy Voyager in sight this close (meters).
const CAMP_DASH_SAFE_RANGE := 14.0
var _river_target: PrismKoiCamp
var _river_deadline := 0.0
var _river_retry_at := {}
## Where the Koi was last seen and when, so a fish that flees into brush is
## chased to that spot instead of the bot walking back to the camp.
var _koi_seen_at := Vector3.INF
var _koi_seen_time := -INF
## Where a Koi seen fleeing will stop: its last seen spot plus the rest of
## its dash along the river (the scatter cue shows that way). A fish that
## vanishes mid-flee is searched for there, not where it was last seen.
var _koi_search_at := Vector3.INF
## True once the bot has stepped into the brush by the search spot.
var _koi_brush_checked := false
## Level from which it takes the Salvage drones on its own. With an allied
## champion at the pit it starts at `drone_level_with_help`.
@export var drone_level := 9
@export var drone_level_with_help := 6
## How far from itself it looks for an enemy champion to gank.
@export var gank_range := 26.0
## Longest it chases one gank before going back to the jungle (seconds).
@export var gank_give_up := 10.0
## Pause between ganks (seconds).
@export var gank_cooldown := 20.0
## Camps on the enemy's side: see far_side_seconds, far_side_level and
## counter_jungle_level in data/bot_tuning.tres.
## Level from which it ganks.
@export var gank_level := 3
## It walks to wait at a camp that respawns within this many seconds (or
## by the time it gets there); otherwise it helps the nearest lane.
@export var wait_for_camp := 15.0
## It only uses abilities on monsters while its mana is above this share.
@export var clear_mana_floor := 0.35
## It starts a camp only if it expects to finish it with at least this share
## of its health left.
@export var clear_health_margin := 0.3

## The enemy champion it is ganking, or null.
var gank_target = null
## The camp it is clearing (entities/jungle_camp.gd), or null.
var camp = null
var _gank_until := 0.0
var _next_gank_at := 0.0
var _last_hp := 0.0
## Private route estimates for camps seen empty without a witnessed clear.
var _camp_retry_at := {}
var _hurt_at := -99.0


## With a camp up that it is too hurt to clear, it recalls below this health
## share instead of helping a lane.
@export var heal_before_lane_hp := 0.85
## Until this match time (seconds) it waits at its first camp instead of
## helping a lane.
@export var opening_wait_until := 90.0


## Last jungle decision withdrew from combat, even when a camp or gank is still assigned.
var withdrawing := false
## _next_camp() as _jungle_target worked it out this decision, once _soon_known.
var _soon = null
var _soon_known := false


func _retreat() -> void:
	withdrawing = true
	_koi_seen_at = Vector3.INF
	_koi_search_at = Vector3.INF
	super._retreat()


func _think() -> void:
	withdrawing = false
	_soon_known = false
	var hp_ratio: float = champ.hp / champ.max_hp
	if champ.hp < _last_hp - 0.5:
		_hurt_at = Game.match_time
	_last_hp = champ.hp
	# Low and still taking hits (a camp, a tower, minions): walk away first,
	# since a recall under fire only gets canceled; BotAI recalls once clear.
	var under_fire := _monster_on_me() or Game.match_time - _hurt_at < 1.5
	if hp_ratio < clear_health_margin and under_fire and not champ.at_fountain() and not champ.is_channeling() and not champ.dashing \
			and not Game.in_arena(champ.global_position):
		camp = null
		_retreat()
		return
	if _think_common():
		return

	# Caught alone in the jungle and losing: get out.
	if _enemy_valid() and hp_ratio < 0.55 and _odds_at(enemy.global_position, 12.0, enemy.team) * _fight_factor() * temperament < tune.disengage_odds \
			and Game.flat_dist(champ.global_position, enemy.global_position) < 9.0:
		gank_target = null
		_retreat()
		return
	# Jumped by an enemy champion: hit back if it is winning the trade, else
	# leave. Only while the enemy is close: one poking from range and backing
	# off isn't chased out of the jungle (that cost whole camps).
	if _enemy_valid() and enemy.attack_target == champ and gank_target == null \
			and Game.flat_dist(champ.global_position, enemy.global_position) <= champ.attack_range + champ.radius + enemy.radius + 3.0:
		if _wants_fight(enemy, tune.trade_odds):
			if _ability_delay <= 0.0 and _try_abilities(hp_ratio):
				_ability_delay = _rng.randf_range(0.6, 1.4)
			else:
				champ.order_attack(enemy)
		else:
			camp = null
			_retreat()
		return
	if _use_own_cell():
		return
	# 3v3v3, late on: it joins its team on the group lane (BotAI._group_lane).
	if _group_lane() != null:
		camp = null
		gank_target = null
		_think_lane(hp_ratio)
		return
	if _river_objective(hp_ratio):
		return
	if _try_gank(hp_ratio):
		return
	if _try_pick_up():
		return
	var target = _jungle_target(hp_ratio)
	if _camp_too_risky():
		camp = null
		_retreat()
		return
	if target is Vector3:
		champ.order_move(target)
		return
	if target == null and is_instance_valid(camp) and camp.shown_up(champ.team):
		champ.order_move(camp.global_position)
		return
	if target != null:
		_fight_monster(target)
		return
	# Too hurt for any camp that is up: go heal rather than wander into a
	# lane, where it would only get more hurt and miss camps for longer.
	var next = _soon if _soon_known else _next_camp()
	# ...unless it is only a little hurt and a camp it can clear comes back
	# soon: waiting there beats the walk back from the fountain.
	var wait_instead: bool = hp_ratio >= tune.wait_for_camp_hp and next != null and not next.shown_up(champ.team) \
			and _known_wait(next) <= maxf(wait_for_camp, _travel_time(next.global_position) + tune.route_slack)
	if hp_ratio < heal_before_lane_hp and not champ.at_fountain() and Game.match_time - _hurt_at > 2.0 and _camp_up() and not wait_instead:
		_recall_when_clear()
		return
	# Before the first camps spawn it waits at its first one: a level 1 jungle
	# bot sent to a lane on the big map only gets hurt and comes back late.
	var opening: bool = Game.match_time < (30.0 if Game.map_info.has("koi") else opening_wait_until)
	if next != null and (opening or _known_wait(next) <= maxf(wait_for_camp, _travel_time(next.global_position) + tune.route_slack)):
		var spot: Vector3 = _waiting_spot(next)
		if Game.flat_dist(champ.global_position, spot) > 0.8:
			champ.order_move(spot)
		else:
			_think_lane_nearby(hp_ratio, true)
		return
	# Nothing to clear for a while: help out on the nearest lane.
	_think_lane_nearby(hp_ratio, false)


## Laning logic on the lane nearest to it. `stay` keeps it where it is
## (waiting at a camp) and only lets it fight what comes close.
func _think_lane_nearby(hp_ratio: float, stay: bool) -> void:
	if stay:
		if _enemy_valid() and champ.in_attack_range(enemy) and _numbers_advantage() >= 0:
			champ.order_attack(enemy)
		elif champ.attack_target == null:
			champ.stop()
		return
	lane = DroneDruidKit.nearest_team_lane(champ.team, champ.global_position)
	_think_lane(hp_ratio)


## A relay cell it earned or salvage lying near it comes before the team's
## objective call (BotAI._before_objective).
func _before_objective() -> bool:
	if TeamCells.KINDS.any(func(kind: String) -> bool: return Game.pool != null and Game.pool.earned_cell(champ, kind)):
		gank_target = null
	return super._before_objective() or (_objective_foe(champ.global_position) == null and _try_pick_up())


## Walking to a camp never needs a base teleport; lanes bots take care of towers.
func _try_base_teleport() -> bool:
	return false


# -------------------------------------------------------------- camps

func _camps() -> Array:
	return Game.map_info.get("camps", [])


## True if `p` is nearer this bot's fountain than any enemy fountain.
func _own_side(p: Vector3) -> bool:
	var d_own := Game.flat_dist(p, Game.map_info[champ.team]["fountain"])
	for t in Game.enemy_teams(champ.team):
		if Game.flat_dist(p, Game.map_info[t]["fountain"]) < d_own:
			return false
	return true


func _river_objective(hp_ratio: float) -> bool:
	if not Game.map_info.has("koi"):
		return false
	if is_instance_valid(_river_target):
		if _enemy_champion_count_near(_river_target.global_position, tune.koi_danger_radius) >= 2 \
				or (_koi_seen_at.is_finite() and _enemy_champion_count_near(_koi_seen_at, tune.koi_danger_radius) >= 2):
			_leave_river(true)
			_retreat()
			return true
		if Game.match_time >= _river_deadline:
			_leave_river(true)
	if hp_ratio <= tune.koi_min_hp or _needs_retreat(hp_ratio):
		_leave_river(true)
		return false
	if is_instance_valid(_river_target) and not _koi_due(_river_target):
		_leave_river()
	if not is_instance_valid(_river_target):
		# Finish a visible camp clear before committing to either river half.
		if is_instance_valid(camp) and camp.is_alive() and _weakest(camp.monsters) != null:
			return false
		_river_target = _safe_koi()
		_koi_seen_at = Vector3.INF
		_koi_search_at = Vector3.INF
		if _river_target == null:
			return false
		var travel := _travel_time(_river_target.global_position)
		_river_deadline = Game.match_time + travel + tune.koi_rally_lead + gank_give_up
	camp = _river_target
	gank_target = null
	var fish = _weakest(camp.monsters)
	if fish == null:
		# A fleeing fish can swim into brush (the river strips by mid). Check
		# where it vanished before giving up on it.
		var goal := _koi_search_at if _koi_search_at.is_finite() else _koi_seen_at
		var searching := goal.is_finite() and Game.match_time - _koi_seen_time <= gank_give_up
		if searching and Game.flat_dist(champ.global_position, goal) <= 1.0 and not _koi_brush_checked:
			# Still hidden where it should be: it sits in brush. Step in.
			_koi_brush_checked = true
			var bush := _brush_near(goal)
			if bush.is_finite():
				_koi_search_at = bush
				goal = bush
		if searching and Game.flat_dist(champ.global_position, goal) > 1.0:
			champ.order_move(goal)
		else:
			_koi_seen_at = Vector3.INF
			_koi_search_at = Vector3.INF
			champ.order_move(camp.global_position)
	else:
		_koi_seen_at = fish.global_position
		_koi_seen_time = Game.match_time
		_koi_search_at = _koi_seen_at
		_koi_brush_checked = false
		if fish.brain is PrismKoiBrain and Game.match_time < fish.brain.flee_until:
			var ahead: float = PrismKoiBrain.FLEE_SPEED * (fish.brain.flee_until - Game.match_time) + 2.0
			_koi_search_at = camp.clamp_swim_position(_koi_seen_at + PrismKoiBrain.ALONG * fish.brain.direction * ahead, fish.radius) \
					if camp is PrismKoiCamp else Game.clamp_to_map(_koi_seen_at + PrismKoiBrain.ALONG * fish.brain.direction * ahead)
		if fish.brain is PrismKoiBrain:
			_river_deadline = maxf(_river_deadline, fish.brain.last_hit + gank_give_up)
		_fight_monster(fish)
	return true


## A point inside the brush within `reach` m of `p` (nearest first), or INF.
func _brush_near(p: Vector3, reach := 4.0) -> Vector3:
	var blk = Game.vision._blk if Game.vision is Vision else null
	if blk == null or blk.clouds.is_empty():
		return Vector3.INF
	if blk.cloud_at(Vector2(p.x, p.z)) >= 0:
		return p
	for r in [1.0, 2.0, 3.0, reach]:
		for i in 12:
			var q: Vector3 = p + Vector3(cos(TAU * i / 12.0), 0.0, sin(TAU * i / 12.0)) * r
			if blk.cloud_at(Vector2(q.x, q.z)) >= 0:
				return Game.clamp_to_map(q)
	return Vector3.INF


func _leave_river(defer_retry := false) -> void:
	if defer_retry and is_instance_valid(_river_target):
		_river_retry_at[_river_target] = Game.match_time + _river_target.respawn_s
	if camp == _river_target:
		camp = null
	_river_target = null
	_koi_seen_at = Vector3.INF
	_koi_search_at = Vector3.INF


func _koi_due(c: PrismKoiCamp) -> bool:
	if c.shown_up(champ.team):
		return true
	var remaining: float = c.known_spawn_at[champ.team] - Game.match_time
	return remaining > 0.0 and remaining <= _travel_time(c.global_position) + tune.koi_rally_lead


func _safe_koi() -> PrismKoiCamp:
	var far: PrismKoiCamp
	for c in Game.map_info.get("koi", []):
		if not is_instance_valid(c) or not _camps().has(c) or Game.match_time < _river_retry_at.get(c, 0.0):
			continue
		if not _koi_due(c) or _enemy_champion_count_near(c.global_position, tune.koi_danger_radius) >= 2:
			continue
		if c.side == champ.team:
			return c
		if c.shown_up(champ.team):
			far = c
	if far != null:
		var next = _next_camp()
		var distance := Game.flat_dist(champ.global_position, far.global_position)
		if distance <= tune.koi_far_detour and (next == null or distance < Game.flat_dist(champ.global_position, next.global_position)):
			return far
	return null


func _can_take(c) -> bool:
	if c is PrismKoiCamp:
		return false  # The dedicated objective check handles these.
	if c.is_major and champ.level < major_camp_level:
		return false
	if _buff_held(c):
		return false
	# The buff camp is one tough monster: a weak bot loses most of a minute
	# on it and has to back off empty-handed.
	if _buff_id(c) != "" and champ.level < tune.buff_camp_level:
		return false
	if not _own_side(c.global_position) and champ.level < tune.far_side_level:
		# Earlier when the enemy who farms there is busy elsewhere.
		if champ.level < tune.counter_jungle_level or not _enemy_farmer_away(c.global_position):
			return false
	return true


## Seconds it takes to walk to `p`.
func _travel_time(p: Vector3) -> float:
	return Game.flat_dist(champ.global_position, p) / maxf(champ.move_speed, 1.0)


## The enemy champion who has taken the most monsters (the scoreboard shows
## it) is dead, or seen at least 30 m from `p`. Without post-game stats:
## no enemy champion is seen within 30 m of `p`.
func _enemy_farmer_away(p: Vector3) -> bool:
	var farmer = null
	for u in Game.voyagers:
		if not (is_instance_valid(u) and u.is_champion and u.team != champ.team) or u.get("stats") == null:
			continue
		if farmer == null or u.stats.monsters > farmer.stats.monsters:
			farmer = u
	if farmer == null:
		for e in _visible_enemies():
			if e.is_champion and Game.flat_dist(e.global_position, p) < 30.0:
				return false
		return true
	if not farmer.alive:
		return true
	return Game.can_see(champ.team, farmer) and Game.flat_dist(farmer.global_position, p) >= 30.0


## How long a camp takes to reach and start on, in seconds, for routing:
## the walk (or the wait for it to spawn, whichever is longer), plus the
## far-side cost, minus the bonus for a major camp and for Relay Prime's
## typed camps (bot_tuning camp_bonus: the Overclock Sentinel buff first).
func _known_wait(c) -> float:
	if c.shown_up(champ.team):
		_camp_retry_at.erase(c)
		return 0.0
	var spawn: float = c.known_spawn_at[champ.team]
	if spawn >= 0.0:
		_camp_retry_at.erase(c)
	else:
		# Use the team's last look when first planning. An unseen clear can
		# also touch _seen_at, so only a fresh look can renew an estimate.
		if not _camp_retry_at.has(c) or (Game.match_time >= _camp_retry_at[c] and c._spot_seen(champ.team)):
			_camp_retry_at[c] = c._seen_at[champ.team] + c.respawn_s
		spawn = _camp_retry_at[c]
	return maxf(0.0, spawn - Game.match_time)


func _route_cost(c) -> float:
	var travel := _travel_time(c.global_position)
	if PrismKoiCamp.current_at(champ.team, champ.global_position.lerp(c.global_position, 0.5)):
		travel /= 1.3
	var t := maxf(travel, _known_wait(c))
	if not _own_side(c.global_position):
		t += tune.far_side_seconds
	if c.is_major:
		t -= tune.major_camp_bonus
	t -= camp_bonus(c)
	# Between two camps about as far, the one worth more XP.
	if c.data != null:
		t -= tune.camp_xp_seconds * c.data.xp * c.data.count / 100.0
	return t


## Which kind of camp `c` is: its CampData file name without the extension
## ("overclock_sentinel_camp", "raider_pack_camp", "scrap_scouts_camp",
## "minor_camp", ...), or "" for data that isn't saved to a file. The file
## name, not the model id, so a placeholder model still counts.
static func camp_kind(c) -> String:
	if c == null or not is_instance_valid(c) or c.data == null:
		return ""
	return c.data.resource_path.get_file().get_basename()


## Seconds closer `c` counts as for routing (bot_tuning camp_bonus), from
## bot_tuning camp_bonus_level on.
func camp_bonus(c) -> float:
	if champ.level < tune.camp_bonus_level:
		return 0.0
	return float(tune.camp_bonus.get(camp_kind(c), 0.0))


## `c` is a buff camp (Overclock Sentinel) whose buff this bot still holds
## for longer than bot_tuning buff_camp_hold_seconds.
func _buff_held(c) -> bool:
	var buff := _buff_id(c)
	if buff == "":
		return false
	var field := "%s_time" % buff
	if not field in champ:
		return false
	return float(champ.get(field)) > tune.buff_camp_hold_seconds


## A monster is fighting it.
func _monster_on_me() -> bool:
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_monster and u.attack_target == champ:
			return true
	return false


func _camp_too_risky() -> bool:
	if not is_instance_valid(camp) or not camp.shown_up(champ.team):
		return false
	for e in Game.visible_enemies_of(champ.team):
		if e.is_champion and Game.flat_dist(e.global_position, champ.global_position) <= tune.camp_threat_range and not _wants_fight(e, tune.trade_odds):
			var visible: Array = camp.monsters.filter(func(m): return is_instance_valid(m) and Game.can_see(champ.team, m))
			return champ.hp - _clear_cost(visible, camp.data) < champ.max_hp * tune.camp_threat_hp
	return false


## Whether it expects to clear `monsters` alone, hitting the weakest first,
## and keep `clear_health_margin` of its health. When the camp hasn't spawned
## yet, `data` (CampData) stands in for it.
func _can_clear(monsters: Array, data: CampData = null, threats := _camp_threats()) -> bool:
	var cost := _clear_cost(monsters, data)
	for threat in threats:
		cost += threat
	return champ.hp - cost >= champ.max_hp * clear_health_margin


## What each enemy Voyager near it could take from it during a clear.
func _camp_threats() -> Array:
	var out := []
	for e in Game.visible_enemies_of(champ.team):
		if e.is_champion and Game.flat_dist(e.global_position, champ.global_position) <= tune.camp_threat_range:
			out.append(_power(e).y * 3.0)
	return out


func _clear_cost(monsters: Array, data: CampData = null) -> float:
	var hps: Array = []
	var dps: Array = []
	for m in monsters:
		if is_instance_valid(m) and m.alive:
			hps.append(m.hp)
			dps.append(m.damage_after_resist(m.attack_damage, champ, Unit.DMG_KINETIC) * m.current_attack_speed())
	if hps.is_empty() and data != null:
		var mit: float = 100.0 / (100.0 + maxf(0.0, champ.armor))
		for i in data.count:
			var mult := data.lead_scale if i == 0 else 1.0
			hps.append(data.max_hp * mult)
			dps.append(data.attack_damage * mult * data.attack_speed * mit)
	if hps.is_empty():
		return INF
	var their_armor: float = data.armor if data != null and monsters.is_empty() else 0.0
	for m in monsters:
		if is_instance_valid(m) and m.alive:
			their_armor = m.armor
			break
	var mine: float = champ.attack_damage * champ.current_attack_speed() * 100.0 / (100.0 + maxf(0.0, their_armor * (1.0 - champ.armor_pen) - champ.flat_armor_pen))
	for k in champ.ability_order:
		if champ.ability_rank(k) > 0:
			mine *= 1.15
	# Weakest first: each one takes hp / mine seconds while all still alive hit back.
	var order: Array = range(hps.size())
	order.sort_custom(func(a, b): return hps[a] < hps[b])
	# The Raider pack's Pack Frenzy: each kill speeds up the survivors' attacks.
	var frenzy := RaiderBrain.FRENZY_ATTACK_SPEED if _camp_model(monsters, data) == "raider" else 0.0
	var incoming := 0.0
	for x in dps:
		incoming += x
	# A pulsing monster (the Overclock Sentinel) adds a stronger hit every few attacks.
	var cd: CampData = data
	for m in monsters:
		if cd == null and is_instance_valid(m) and m.get("camp") != null and is_instance_valid(m.camp):
			cd = m.camp.data
	if cd != null and cd.pulse_every > 0:
		incoming *= 1.0 + cd.pulse_damage_mult / float(cd.pulse_every)
	var taken := 0.0
	var kills := 0
	for i in order:
		taken += incoming * (1.0 + frenzy * kills) * hps[i] / maxf(mine, 1.0)
		incoming -= dps[i]
		kills += 1
	return taken


## The buff `c` grants when cleared (CampData.buff_id), or "".
func _buff_id(c) -> String:
	var buff = c.data.get("buff_id") if c.data != null else null
	return "" if buff == null else str(buff)


## The model id of the camp `monsters` (or `data`) belong to, for camps with
## their own behavior (entities/monster_brains.gd).
func _camp_model(monsters: Array, data: CampData) -> String:
	for m in monsters:
		if is_instance_valid(m) and m.has_method("model_id"):
			return m.model_id()
	return data.model_id if data != null else ""


## The monster to hit next: the current camp's weakest monster while it is
## up, otherwise the best camp (or the Salvage drones) to start on.
func _jungle_target(hp_ratio: float):
	if camp != null and is_instance_valid(camp) and camp.shown_up(champ.team) and not _contested(camp.global_position):
		return _weakest(camp.monsters)
	camp = null
	var drones = _drone_target(hp_ratio)
	var best = null
	var best_score := INF
	var home_major = null
	var major_score := INF
	var threats := _camp_threats()
	for c in _camps():
		if not is_instance_valid(c) or not c.shown_up(champ.team) or not _can_take(c):
			continue
		if _contested(c.global_position) or not _can_clear(c.monsters.filter(func(m): return is_instance_valid(m) and Game.can_see(champ.team, m)), c.data, threats):
			continue
		var score: float = _route_cost(c)
		if Game.map_info.has("koi") and c.is_major and c.side == champ.team and score < major_score:
			home_major = c
			major_score = score
		if score < best_score:
			best_score = score
			best = c
	if home_major != null:
		best = home_major
		best_score = major_score
	if drones != null:
		var destination: Vector3 = drones if drones is Vector3 else drones.global_position
		if best == null or _travel_time(destination) - 5.0 < best_score:
			return drones
	if best == null:
		return null
	# A camp about to spawn on the way beats a far one that is up: go wait there.
	_soon = _next_camp()
	_soon_known = true
	if home_major == null and _soon != null and not _soon.shown_up(champ.team) and _route_cost(_soon) + 2.0 < best_score:
		return null
	camp = best
	return _weakest(best.monsters)


## Enemy champions it can see near `p` outnumber its allies there.
func _contested(p: Vector3) -> bool:
	var foes := 0
	for e in _visible_enemies():
		if e.is_champion and Game.flat_dist(e.global_position, p) <= 10.0:
			foes += 1
	if foes == 0:
		return false
	return foes > _allies_near(p, 12.0)


## Allied champions (itself included) within `r` of `p`.
func _allies_near(p: Vector3, r: float) -> int:
	var n := 0
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team:
			if u == champ or Game.flat_dist(u.global_position, p) <= r:
				n += 1
	return n


func _weakest(list: Array):
	var best = null
	for m in list:
		if is_instance_valid(m) and Game.can_see(champ.team, m) and m.alive and (best == null or m.hp < best.hp):
			best = m
	return best


## A Salvage drone to hit, if it is strong enough (or has help at the pit)
## and the enemy team isn't there in greater numbers.
func _drone_target(hp_ratio: float):
	var ts = Game.team_systems
	if ts == null or not ts.drones_on or ts.drone_timer >= 0.0:
		return null
	var pit: Vector3 = ts.drone_pit()
	var helpers := _allies_near(pit, 14.0) - (1 if Game.flat_dist(champ.global_position, pit) > 14.0 else 0)
	var need := drone_level_with_help if helpers >= 2 else drone_level
	if champ.level < need or hp_ratio < 0.7 or _contested(pit):
		return null
	var target = _weakest(ts.drones)
	if target == null and Game.vision != null and not Game.vision.point_seen(champ.team, Vector2(pit.x, pit.z)):
		return pit
	return target


## A camp it may take is up (it just isn't healthy enough for it).
func _camp_up() -> bool:
	for c in _camps():
		if is_instance_valid(c) and c.shown_up(champ.team) and _can_take(c) and not _contested(c.global_position):
			return true
	return false


## The camp it can reach and start on soonest (_route_cost), or null.
func _next_camp():
	var best = null
	var best_t := INF
	var threats := _camp_threats()
	for c in _camps():
		if not is_instance_valid(c) or not _can_take(c) or not _can_clear([], c.data, threats):
			continue
		var t: float = _route_cost(c)
		if t < best_t:
			best_t = t
			best = c
	return best


## Just off the camp, on the side of its own base, so it is there on spawn.
func _waiting_spot(c) -> Vector3:
	var home: Vector3 = champ.spawn_point
	var back := Vector3(home.x - c.global_position.x, 0.0, home.z - c.global_position.z).normalized()
	return Game.clamp_to_map(c.global_position + back * 3.0)


## Hits `m`, opening with damage abilities while mana allows. A monster
## still hidden in the fog can't be targeted yet, so it walks up first.
func _fight_monster(m) -> void:
	if not Game.can_see(champ.team, m):
		champ.order_move(m.home)
		return
	if _ability_delay <= 0.0 and (champ.shark != null or champ.mana >= champ.max_mana * clear_mana_floor) and _cast_on_monster(m):
		_ability_delay = _rng.randf_range(0.6, 1.2)
		return
	champ.order_attack(m)


func _cast_on_monster(m) -> bool:
	var dist: float = Game.flat_dist(champ.global_position, m.global_position)
	for k in champ.ability_order:
		if not champ.can_cast(k):
			continue
		var a: AbilityData = champ.abilities[k]
		if a.is_ultimate():
			continue
		if a.damage > 0.0 and _wave_in_range(a, m, dist):
			return champ.cast(k, _wave_point(a, m))
		match a.kind:
			"empower":
				if champ.in_attack_range(m):
					return champ.cast(k, m.global_position)
			"shield":
				if champ.hp < champ.max_hp * 0.6 and dist < 4.0:
					return champ.cast(k, champ.global_position)
			"ram":
				# A charge that hits on the way (Q.U.I.N.N.'s Ram, Accretor's Roll):
				# drive through the monster from close range.
				if dist <= a.cast_range and dist > 1.0:
					return champ.cast(k, m.global_position)
			"engage_dash", "slip":
				if dist <= a.cast_range and dist > 1.0 and _camp_dash(a):
					return champ.cast(k, m.global_position)
			"fortify":
				# Harden while a camp is hitting us (Accretor's Dense).
				if champ.hp < champ.max_hp * 0.85 and dist < 4.0:
					return champ.cast(k, champ.global_position)
			"gather":
				# Pull our own debris in through the monster (Accretor's Gather).
				if dist <= a.cast_range and not Pickup.near(champ.global_position, a.cast_range, ["debris"], champ).is_empty():
					return champ.cast(k, m.global_position)
	return false


## A dash worth spending on a camp: it hurts, is back soon, and isn't the stun
## a gank opens with. Kept while an enemy Voyager is near.
func _camp_dash(a: AbilityData) -> bool:
	return a.damage > 0.0 and a.cooldown <= tune.ability_last_hit_max_cd and a.stun_duration <= 0.0 and not a.knockup \
		and _enemy_champions_near(champ.global_position, CAMP_DASH_SAFE_RANGE) == 0


# ------------------------------------------------------------- salvage

## Walks to the salvage lying near it and picks it up (G).
func _try_pick_up() -> bool:
	var ts = Game.team_systems
	if ts == null:
		return false
	var spot = null
	if ts.drop != null and is_instance_valid(ts.drop) and _point_visible(ts.drop.global_position) and Game.flat_dist(champ.global_position, ts.drop.global_position) <= 22.0 and not _contested(ts.drop.global_position):
		spot = ts.drop
	if spot == null:
		return false
	if Game.flat_dist(champ.global_position, spot.global_position) <= Game.rules.drop_pickup_range + champ.radius - 0.3:
		ts.interact(champ)
	else:
		champ.order_move(spot.global_position)
	return true


# -------------------------------------------------------------- ganks

## Keeps on a gank in progress, or starts one on the best enemy champion in
## reach: not under an enemy tower, and either hurt or already fighting one
## of its allies, with its own side not outnumbered there.
func _try_gank(hp_ratio: float) -> bool:
	if _gank_valid():
		if Game.match_time > _gank_until or _in_enemy_tower_range(gank_target.global_position, 1.0) or hp_ratio < 0.45:
			_end_gank()
			return false
		enemy = gank_target
		if _ability_delay <= 0.0 and _try_abilities(hp_ratio):
			_ability_delay = _rng.randf_range(0.6, 1.4)
			return true
		champ.order_attack(gank_target)
		return true
	if gank_target != null:
		_end_gank()
	if Game.match_time < _next_gank_at or hp_ratio < 0.7 or champ.level < gank_level:
		return false
	var best = null
	var best_score := INF
	for e in _visible_enemies():
		if not e.is_champion:
			continue
		var d: float = Game.flat_dist(champ.global_position, e.global_position)
		if d > gank_range or _in_enemy_tower_range(e.global_position, 3.0):
			continue
		var ratio: float = e.hp / e.max_hp
		var foes := 0
		for o in _visible_enemies():
			if o.is_champion and Game.flat_dist(o.global_position, e.global_position) <= 10.0:
				foes += 1
		var allies_there := _allies_near(e.global_position, 10.0) - (1 if d > 10.0 else 0)
		# Worth it if an ally is already on them, or they are hurt and it
		# has more health left than they do.
		if allies_there == 0 and (ratio > 0.55 or e.hp > champ.hp * 0.8):
			continue
		if allies_there + 1 < foes or _odds_at(e.global_position, 12.0, e.team) * _fight_factor() * temperament < tune.trade_odds:
			continue
		var score := d + 20.0 * ratio
		if score < best_score:
			best_score = score
			best = e
	if best == null:
		return false
	gank_target = best
	camp = null
	_gank_until = Game.match_time + gank_give_up
	return _try_gank(hp_ratio)


func _gank_valid() -> bool:
	return gank_target != null and is_instance_valid(gank_target) and gank_target.alive \
			and Game.can_see(champ.team, gank_target)


func _end_gank() -> void:
	gank_target = null
	_next_gank_at = Game.match_time + gank_cooldown
	champ.stop()


## Wards toward the nearest river objective pit when it is close to one, to
## watch the way into its jungle.
func _try_ward() -> bool:
	if champ.inventory.ward_charges <= 0:
		return false
	var pits: Dictionary = Game.map_info.get("pits", {})
	var best = null
	var best_d := 25.0
	var spots: Array = pits.get("pockets", []).duplicate()
	for k in ["salvage", "relay"]:
		if pits.has(k):
			spots.append(pits[k])
	for p in spots:
		var d := Game.flat_dist(champ.global_position, p)
		# An allied ward already watches this pit: try the next one.
		if _ally_ward_near(p, WARD_OVERLAP + 2.0):
			continue
		if d < best_d:
			best_d = d
			best = p
	if best == null:
		return false
	var to: Vector3 = best - champ.global_position
	to.y = 0.0
	var spot: Vector3 = champ.global_position + to.normalized() * minf(best_d - 4.0, 8.0)
	return champ.order_place_ward(Game.clamp_to_map(spot))
