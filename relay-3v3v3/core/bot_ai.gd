class_name BotAI
extends Node
## A simple laning bot, usable on either team: it farms with last hits, stands
## behind its own minion wave, avoids the enemy tower, trades when its side is
## healthier or outnumbers the enemy, uses its abilities, and recalls when low.
## It shops along the suggested build for its class whenever it stands in its
## fountain or while dead, and recalls to shop once it can afford its next item.
##
## In a shared lane it picks its target among every enemy champion it can
## see, and it leaves last hits to a nearby ally while it holds a utility
## quest item (which pays it for minions it doesn't last-hit).
## It uses its two utility spells (D / F, its class's pair from
## data/spell_rules.tres) on simple triggers: see _try_spells.

## Chance (0-1) that the bot skips an available last hit. Raise to make it easier.
@export var miss_last_hit_chance := 0.15

var champ = null
## The enemy champion it is currently focused on, re-picked every decision.
var enemy = null
## Offset across the lane where it holds behind its wave, so teammates spread out.
var hold_z := 1.5
## The lane it plays (map/lane.gd). Set by core/main.gd from the map data.
var lane = null
## How far away it notices enemy champions.
var awareness_range := 16.0
## 3v3v3: from this match time on it always pushes its wave when healthy
## (before it, only while no enemy champion is near). See _pushing().
@export var push_after_seconds := 600.0
## 3v3v3: from this match time on the whole team plays one lane together,
## the one toward the weaker enemy team (see _group_lane()).
@export var group_after_seconds := 1200.0
var _decide := 0.0
var _ability_delay := 2.0
var _ward_delay := 20.0
var _ward_side := 1.0
var _buff_delay := 5.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _physics_process(delta: float) -> void:
	if champ == null or not is_instance_valid(champ) or Game.game_over:
		return
	if not champ.alive:
		_try_revive()
		# Shop while waiting to respawn, like players can.
		_decide -= delta
		if _decide <= 0.0:
			_decide = 0.2
			_shop()
		return
	_decide -= delta
	_ability_delay -= delta
	_ward_delay -= delta
	_buff_delay -= delta
	if _decide > 0.0:
		return
	_decide = 0.2
	_think()


func _think() -> void:
	if _think_common():
		return
	_think_lane(champ.hp / champ.max_hp)


## The part every bot shares, wherever it plays: skill points, shopping,
## backing off and recalling when low, wards, team buffs, healing up at the
## fountain, base teleport and healing allies. Returns true if it gave an
## order (or should wait), so the caller skips the rest of its turn.
func _think_common() -> bool:
	if champ.skill_points > 0:
		_spend_skill_points()
	# Item actives never interrupt an attack, so using one doesn't end the
	# think. Checked first so a stasis can still save a bot that is recalling.
	if not champ.dashing and not champ.at_fountain():
		enemy = _pick_enemy()
		_try_item_actives(champ.hp / champ.max_hp)
		_try_consumables()
	if champ.is_recalling() or champ.is_channeling() or champ.dashing:
		return true
	if champ.at_fountain():
		_shop()
	var hp_ratio: float = champ.hp / champ.max_hp
	# 5v5 Relay gate: fight in the arena, or go through the gate.
	if Game.in_arena(champ.global_position):
		_arena_think(hp_ratio)
		return true
	if _try_relay_gate(hp_ratio):
		return true
	enemy = _pick_enemy()
	# Spells never wait for an attack to finish, so they don't end the think.
	_try_spells(hp_ratio)

	# Low health: back off, then recall when no one is close.
	if hp_ratio < 0.3:
		if _enemy_valid() and Game.flat_dist(champ.global_position, enemy.global_position) < 9.0:
			_retreat()
		elif not champ.at_fountain():
			champ.start_recall()
		return true

	# Go shopping once the next item on the build is affordable and it is safe.
	if not champ.at_fountain() and _wants_to_shop():
		champ.start_recall()
		return true

	if _ward_delay <= 0.0 and not champ.at_fountain() and _try_ward():
		_ward_delay = _rng.randf_range(20.0, 35.0)

	if _buff_delay <= 0.0:
		_buff_delay = _rng.randf_range(2.5, 4.0)
		if _try_team_buff(hp_ratio):
			_buff_delay = 30.0

	# Heal up fully before walking back to lane.
	if champ.at_fountain() and (hp_ratio < 0.95 or champ.mana < champ.max_mana * 0.6):
		champ.stop()
		return true

	# 5v5: base-teleport toward its lane when that beats the walk.
	if champ.at_fountain() and _try_base_teleport():
		return true
	# Relay Transit to a tower or ward near its lane when the walk is long.
	if champ.at_fountain() and _try_transit():
		return true

	if _ability_delay <= 0.0 and _try_support():
		_ability_delay = _rng.randf_range(0.6, 1.4)
		return true
	return false


## Laning: trade and use abilities on the focused enemy champion, last-hit,
## and otherwise hold behind its own wave on its lane.
func _think_lane(hp_ratio: float) -> void:
	if _ability_delay <= 0.0 and _enemy_valid() and not _in_enemy_tower_range(enemy.global_position, 1.0):
		if _try_abilities(hp_ratio):
			_ability_delay = _rng.randf_range(0.8, 2.0)
			return

	var lh = _last_hit_target()
	if lh != null:
		champ.order_attack(lh)
		return

	# 3v3v3: its wave is at an enemy structure that is shooting minions: hit it
	# too. And when it is free to (see _pushing), shove the wave instead of
	# only last-hitting, so lanes don't stall in the middle forever.
	if Game.team_count > 2:
		var siege = _siege_target(hp_ratio)
		if siege != null:
			if champ.attack_target != siege:
				champ.order_attack(siege)
			return
		if _pushing(hp_ratio):
			var shove = _shove_target()
			if shove != null:
				if champ.attack_target != shove:
					champ.order_attack(shove)
				return

	if _enemy_valid() and champ.in_attack_range(enemy) and not _in_enemy_tower_range(enemy.global_position, 1.0):
		var enemy_ratio: float = enemy.hp / enemy.max_hp
		# Each extra ally nearby makes it braver; each extra enemy more careful.
		if hp_ratio + 0.15 * _numbers_advantage() >= enemy_ratio - 0.05:
			champ.order_attack(enemy)
			return

	# Keep attacking whatever it is already hitting if that is a minion
	# that will die soon, otherwise hold position behind the wave.
	if champ.is_winding_up():
		return
	var hold := _hold_position()
	if Game.flat_dist(champ.global_position, hold) > 0.6:
		champ.order_move(hold)
	elif champ.attack_target == null:
		var push = _push_target()
		if push != null:
			champ.order_attack(push)


## Spends skill points: R whenever it can be ranked, then an open talent,
## then one rank in each basic ability, then ChampionData.skill_priority
## (Q, W, E order if empty), then leftover points on stats.
func _spend_skill_points() -> void:
	for _i in 8:
		if champ.skill_points <= 0 or not _spend_one_point():
			return


func _spend_one_point() -> bool:
	for k in champ.ability_order:
		if champ.base_abilities[k].is_ultimate() and champ.order_level_ability(k):
			return true
	var tier: TalentTier = champ.pending_talent_tier()
	if tier != null and champ.order_pick_talent(_pick_talent(tier)):
		return true
	for k in champ.ability_order:
		if champ.ability_rank(k) == 0 and champ.order_level_ability(k):
			return true
	var order: Array = Array(champ.data.skill_priority) if not champ.data.skill_priority.is_empty() else champ.ability_order
	for k in order:
		if champ.order_level_ability(k):
			return true
	if champ.has_leftover_point():
		return champ.order_stat_point(_pick_stat_point())
	return false


## Bot stat point weights by option id (data/stat_points.tres); an id not
## listed weighs 1. Points are spread so each option's share follows its weight.
const STAT_WEIGHTS_DAMAGE := {"damage": 3.0, "haste": 2.0, "health": 1.0, "speed": 1.0}
const STAT_WEIGHTS_FRONTLINE := {"health": 3.0, "haste": 2.0, "speed": 1.0, "damage": 1.0}


## The stat option this bot is shortest on for its weights: damage first for
## most kits, health first for classes that start fights or protect allies.
func _pick_stat_point() -> int:
	var weights: Dictionary = STAT_WEIGHTS_FRONTLINE if champ.data.champion_class in ["Engage", "Warden", "Tank"] else STAT_WEIGHTS_DAMAGE
	var options: Array = StatPointRules.get_rules().options
	var best := -1
	var best_score := INF
	for i in options.size():
		if not champ.can_buy_stat_point(i):
			continue
		var w: float = weights.get(options[i].id, 1.0)
		var score := (float(champ.stat_point_picks.get(options[i].id, 0)) + 1.0) / w
		if score < best_score:
			best_score = score
			best = i
	return best


## Champion talents carry a bot_weight (data, per option): the higher one
## wins, and a tie is a coin flip so bots don't all play the same. Options
## without one (the default stat tree) fall back to how the kit scales:
## ability power for spell casters, attack damage and speed for attackers,
## health and armor or energy resist for classes that start fights or
## protect allies.
func _pick_talent(tier: TalentTier) -> int:
	var weighted := []
	var top := -INF
	for i in tier.options.size():
		var w: float = tier.options[i].bot_weight
		if w <= 0.0:
			continue
		if w > top + 0.001:
			top = w
			weighted = [i]
		elif absf(w - top) <= 0.001:
			weighted.append(i)
	if not weighted.is_empty():
		return weighted[randi() % weighted.size()]
	var ad := 0.0
	var ap := 0.0
	for k in champ.ability_order:
		ad += champ.base_abilities[k].ad_ratio
		ap += champ.base_abilities[k].ap_ratio
	var weights := {"ability_power": 1.0, "ability_haste": 0.6, "max_mana": 0.3, "energy_pen": 0.8, "flat_energy_pen": 0.8} if ap > ad else {"attack_damage": 1.0, "attack_speed_pct": 1.0, "armor_pen": 0.8, "flat_armor_pen": 0.8}
	if champ.data.champion_class in ["Engage", "Warden", "Tank"]:
		weights = {"max_hp": 1.0, "armor": 1.0, "energy_resist": 1.0, "ability_haste": 0.6, "move_speed": 0.5}
	var best := 0
	var best_score := -1.0
	for i in tier.options.size():
		var score := 0.0
		for st in tier.options[i].stats:
			score += weights.get(st, 0.1)
		if not tier.options[i].ability_keys().is_empty():
			score += 0.9
		if score > best_score:
			best_score = score
			best = i
	return best


## Buys along the suggested build until nothing more is affordable, picks
## up the free Sensor Buoy if its ward slot is empty, then restocks
## consumables with what is left. Consumables are sold off when the build
## needs their slot.
func _shop() -> void:
	if champ.inventory.ward == null:
		champ.order_buy("scout_ward")
	for _i in Inventory.ITEM_SLOTS + 1:
		var item := Shop.next_purchase(champ)
		if item == null and _sell_consumables_for_build():
			item = Shop.next_purchase(champ)
		if item == null or not champ.order_buy(item.id):
			break
	_restock_consumables()


## When the next build item is affordable but the slots are full, sells a
## consumable stack to make room. Returns true if it sold one.
func _sell_consumables_for_build() -> bool:
	var inv: Inventory = champ.inventory
	var target := Shop.next_build_target(champ)
	if target == null or target.ward_slot or inv.free_slot_count() > 0:
		return false
	for i in Inventory.ITEM_SLOTS:
		var it: ItemData = inv.slots[i]
		if it == null or not it.is_consumable():
			continue
		var refund := Shop.sell_price(it) * inv.count_at(i)
		if Shop.spendable_gold(champ) + refund < Shop.buy_price(champ, target):
			return false
		while inv.get_slot(i) == it:
			if not champ.order_sell(i):
				return false
		return true
	return false


## Tops consumables back up to the class's starting list
## (ShopRules.starting_consumables) until the bot owns
## bot_restock_until_completed completed items.
func _restock_consumables() -> void:
	var completed := 0
	for it in champ.inventory.items():
		if it.tier == "completed":
			completed += 1
	if completed >= Shop.rules().bot_restock_until_completed:
		return
	# Never take a slot the build still needs: only stack, or use a free slot
	# while the build leaves at least one open.
	var build_left := 0
	for id in Shop.recommended_build(champ):
		var b := Shop.get_item(id)
		if b != null and not b.ward_slot and b.tier != "starter" and not champ.inventory.has_item(id):
			build_left += 1
	var wanted := {}
	for id in Shop.starting_consumables(champ.data, null):
		wanted[id] = int(wanted.get(id, 0)) + 1
		if champ.inventory.consumable_count(id) < wanted[id]:
			var it := Shop.get_item(id)
			var new_slot: bool = champ.inventory.consumable_count(id) == 0
			if new_slot and champ.inventory.free_slot_count() <= 1 and build_left > 0:
				continue
			if not Shop.can_buy(champ, it) or not champ.order_buy(id):
				return


## Drinks a health consumable when hurt and a mana one when low, one of each
## at a time. Never at the fountain or while recalling (both refill anyway).
func _try_consumables() -> bool:
	if champ.is_recalling() or champ.inventory == null:
		return false
	for it: ItemData in champ.inventory.items():
		if not it.is_consumable():
			continue
		if champ.inventory.restore_left(it.id) > 0.0 or champ.inventory.why_cannot_use(it) != "":
			continue
		var hp_gain := it.param("hp", 0.0)
		var mana_gain := it.param("mana", 0.0)
		var hurt: bool = hp_gain > 0.0 and champ.hp < champ.max_hp * 0.6 \
				and champ.max_hp - champ.hp >= hp_gain * 0.8
		var dry: bool = mana_gain > 0.0 and champ.mana < champ.max_mana * 0.35 \
				and champ.max_mana - champ.mana >= mana_gain * 0.8
		if (hurt or dry) and champ.order_use_consumable(it.id):
			return true
	return false


func _wants_to_shop() -> bool:
	var target := Shop.next_build_target(champ)
	if target == null:
		return false
	var price := Shop.buy_price(champ, target)
	# Needs a free slot unless the purchase uses up owned components.
	var fits: bool = target.ward_slot or champ.inventory.free_slot_count() > 0 or price < target.cost \
			or not champ.inventory.consumable_counts().is_empty()
	if Shop.spendable_gold(champ) < price or not fits:
		return false
	return not _enemy_valid() or Game.flat_dist(champ.global_position, enemy.global_position) > 10.0


## The enemy champion to focus: close and hurt beats far and healthy.
func _pick_enemy():
	var best = null
	var best_score := INF
	for e in _visible_enemies():
		if not e.is_champion:
			continue
		var d: float = Game.flat_dist(champ.global_position, e.global_position)
		if d > awareness_range:
			continue
		var score: float = d + 6.0 * (e.hp / e.max_hp)
		if e == enemy:
			score -= 1.0
		# 3v3v3: lean on the weaker of the two enemy teams.
		if e.team == _weaker_enemy_team():
			score -= 2.0
		if score < best_score:
			best_score = score
			best = e
	return best


## With three teams, the enemy team with the fewest structures standing (the
## one closest to losing its core), or -1. Ties and two-team matches: -1.
func _weaker_enemy_team() -> int:
	if Game.team_count < 3:
		return -1
	var counts := {}
	for t in Game.enemy_teams(champ.team):
		counts[t] = 0
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_structure and counts.has(u.team):
			counts[u.team] += 1
	var ts: Array = counts.keys()
	# One enemy team left (the other is knocked out): that one.
	if ts.size() < 2:
		return ts[0] if ts.size() == 1 else -1
	if counts[ts[0]] == counts[ts[1]]:
		return -1
	return ts[0] if counts[ts[0]] < counts[ts[1]] else ts[1]


## Enemy units this bot's team can currently see through the fog of war.
func _visible_enemies() -> Array:
	return Game.visible_enemies_of(champ.team)


## Allied champions near this bot minus enemy champions near its target.
func _numbers_advantage() -> int:
	var n := 0
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_champion) or u == champ:
			continue
		if u.team == champ.team and Game.flat_dist(u.global_position, champ.global_position) <= 10.0:
			n += 1
		elif u.team != champ.team and u != enemy and _enemy_valid() and Game.flat_dist(u.global_position, enemy.global_position) <= 10.0:
			n -= 1
	return n


## Nearest living allied champion other than itself, within `max_dist`.
func _ally_near(max_dist: float):
	var best = null
	var best_d := max_dist
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team and u != champ:
			var d: float = Game.flat_dist(u.global_position, champ.global_position)
			if d <= best_d:
				best_d = d
				best = u
	return best


func _enemy_valid() -> bool:
	return enemy != null and is_instance_valid(enemy) and enemy.alive


## 5v5: starts a team buff when the moment fits, paid only from pool gold
## (bots never top up from their own). Shield Lattice when a fight goes badly,
## Overcharge when its side outnumbers the enemy in a fight, and with a rich
## pool late on, Reinforced Wave or Relay Sweep. Returns true if one started.
func _try_team_buff(hp_ratio: float) -> bool:
	var ts = Game.team_systems
	if ts == null or ts.active_buff[champ.team] != null:
		return false
	var cost: int = Game.rules.buff_cost
	var pool: int = Game.pool.available(champ.team)
	if pool < cost:
		return false
	var pick := ""
	if _enemy_valid() and Game.flat_dist(champ.global_position, enemy.global_position) <= 10.0:
		if hp_ratio < 0.6 and _numbers_advantage() <= 0:
			pick = "shield_lattice"
		elif _numbers_advantage() >= 1:
			pick = "overcharge"
	elif pool >= cost * 2 and Game.match_time > 900.0:
		pick = "reinforced_wave" if _rng.randf() < 0.6 else "relay_sweep"
	if pick == "":
		return false
	var b = ts.buff_by_id(pick)
	if b == null or ts.why_cannot_buff(champ, b) != "":
		return false
	return ts.activate_buff(champ, b) == ""


## In the Relay gate arena: fight an enemy champion that's close and weaker,
## otherwise the creature; leave through its exit portal when low.
func _arena_think(hp_ratio: float) -> void:
	var ts = Game.team_systems
	if ts == null:
		return
	if hp_ratio < 0.25 or ts.beast == null or not is_instance_valid(ts.beast):
		var exit: Vector3 = ts.arena.spawn_point(champ.team)
		if ts.near_arena_exit(champ):
			ts.use_gate(champ)
		else:
			champ.order_move(exit)
		return
	enemy = ts.beast
	for e in _visible_enemies():
		if e.is_champion and e.alive and Game.in_arena(e.global_position):
			if Game.flat_dist(champ.global_position, e.global_position) < 6.0 and e.hp / e.max_hp < hp_ratio:
				enemy = e
	if _ability_delay <= 0.0 and _try_abilities(hp_ratio):
		_ability_delay = _rng.randf_range(0.8, 1.6)
		return
	if champ.attack_target != enemy:
		champ.order_attack(enemy)


## 5v5: walks to the Relay gate and goes in when it's worth it, paying from
## pool gold only. It starts a fight when the pool holds enough for a few
## entries and it's close by, and follows any running fight when healthy and
## near. Returns true while it is busy with the gate.
func _try_relay_gate(hp_ratio: float) -> bool:
	var ts = Game.team_systems
	if ts == null or champ.carried_cell != null or hp_ratio < 0.6:
		return false
	var pool: int = Game.pool.available(champ.team)
	var gate: Vector3 = ts.gate_exit_point(champ.team)
	var d: float = Game.flat_dist(champ.global_position, gate)
	var go := false
	if ts.gate_state == "ready":
		go = pool >= Game.rules.gate_start_cost * 3 and d < 35.0 and hp_ratio > 0.75
	elif ts.gate_state == "fight":
		go = pool >= ts.gate_entry_cost(champ) and d < 40.0
	if not go:
		return false
	if ts.near_gate(champ):
		return ts.use_gate(champ) == ""
	champ.order_move(gate)
	return true


## Teleports to the destination nearest its hold point if that saves a long
## walk. Returns true if a teleport started.
func _try_base_teleport() -> bool:
	var ts = Game.team_systems
	if ts == null or ts.why_cannot_teleport(champ) != "":
		return false
	var hold := _hold_position()
	var walk: float = Game.flat_dist(champ.global_position, hold)
	if walk < 35.0:
		return false
	var dest: Dictionary = ts.nearest_destination(champ.team, hold)
	if dest.is_empty() or Game.flat_dist(dest["pos"], hold) > walk - 25.0:
		return false
	return ts.start_teleport(champ, dest["pos"]) == ""


func _lane_dir() -> float:
	return 1.0 if champ.team == Game.TEAM_BLUE else -1.0


func _lane():
	var g = _group_lane()
	if g != null:
		return g
	if lane != null:
		return lane
	return Game.nearest_lane(champ.global_position)


## Stand a little behind the most advanced allied minion on its lane, and
## never inside the enemy tower's reach. Distances are measured along the
## lane from its own base, so this works on bent lanes too.
func _hold_position() -> Vector3:
	var l = _lane()
	if l == null:
		return champ.global_position
	var t: int = champ.team
	var front_s := -INF
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Minion and u.team == t and u.lane == l:
			front_s = maxf(front_s, l.team_progress(t, u.global_position))
	var s: float
	if front_s > -INF:
		# 3v3v3: pushing, it walks level with its front minion.
		s = front_s - (0.5 if Game.team_count > 2 and _pushing(champ.hp / champ.max_hp) else 2.5)
	else:
		s = _own_front_tower_progress(l) - 2.0
	for e in Game.enemies_of(t):
		if e is Tower and l.distance_to(e.global_position) < 8.0:
			var safe: float = e.attack_range + e.radius + champ.radius + 1.0
			var ts: float = l.team_progress(t, e.global_position)
			if s > ts - safe and s < ts + safe:
				s = ts - safe
	s = clampf(s, 0.0, l.length())
	var p: Vector3 = l.team_point(t, s)
	var n: Vector3 = l.normal_at(l.progress(p))
	return Game.clamp_to_map(p + n * hold_z)


## How far along the lane its own furthest standing tower is (0 if none).
func _own_front_tower_progress(l) -> float:
	var best := 0.0
	for u in l.structures[champ.team]:
		if is_instance_valid(u) and u.alive and u is Tower:
			best = maxf(best, l.team_progress(champ.team, u.global_position))
	return best


func _in_enemy_tower_range(p: Vector3, margin: float) -> bool:
	for t in Game.enemies_of(champ.team):
		if t is Tower and Game.flat_dist(p, t.global_position) <= t.attack_range + t.radius + margin:
			return true
	return false


func _last_hit_target():
	# Holding a utility quest item, it earns more by letting a nearby ally
	# take the last hit than by stealing it.
	if champ.inventory.find_effect("utility_quest") != null and _ally_near(10.0) != null:
		return null
	var best = null
	var best_hp := INF
	for e in _visible_enemies():
		if not (e is Minion):
			continue
		if Game.flat_dist(champ.global_position, e.global_position) > champ.attack_range + champ.radius + e.radius + 1.5:
			continue
		if _in_enemy_tower_range(e.global_position, 0.5):
			continue
		var dmg: float = champ.damage_after_resist(champ.attack_damage, e, champ.attack_damage_type)
		if e.hp <= dmg and e.hp < best_hp:
			best = e
			best_hp = e.hp
	if best != null and best != champ.attack_target and _rng.randf() < miss_last_hit_chance:
		return null
	return best


## 3v3v3, late on: the lane its whole team groups on, toward the enemy team
## with the fewest structures left (on that lane, if the teams are level;
## its outgoing lane if that is level too). Null before group_after_seconds
## and in two-team matches.
func _group_lane():
	# Once a team is knocked out, the lane toward it is empty: group at once.
	if Game.team_count < 3 or (Game.match_time < group_after_seconds and Game.eliminated.is_empty()):
		return null
	var own: Array = Game.map_info[champ.team]["lanes"]
	var weak := _weaker_enemy_team()
	var best = Game.lanes[own[0]]
	var best_n := INF
	for li in own:
		var l: Lane = Game.lanes[li]
		var foe := l.enemy_of(champ.team)
		if weak >= 0:
			if foe == weak:
				return l
			continue
		var n := 0
		for u in l.structures[foe]:
			if is_instance_valid(u) and u.alive:
				n += 1
		if n < best_n:
			best_n = n
			best = l
	return best


## 3v3v3: true when it should push its wave rather than wait behind it:
## healthy, and either past push_after_seconds or with no enemy champion near.
func _pushing(hp_ratio: float) -> bool:
	if hp_ratio < 0.5:
		return false
	if Game.match_time >= push_after_seconds:
		return true
	for e in _visible_enemies():
		if e.is_champion and Game.flat_dist(champ.global_position, e.global_position) < 18.0:
			return false
	return true


## The lowest-health enemy minion it can reach in a step or two, outside
## enemy tower range.
func _shove_target():
	var best = null
	var best_hp := INF
	for e in _visible_enemies():
		if e is Minion and Game.flat_dist(champ.global_position, e.global_position) <= champ.attack_range + champ.radius + e.radius + 3.0 \
				and not _in_enemy_tower_range(e.global_position, 0.5) and e.hp < best_hp:
			best = e
			best_hp = e.hp
	return best


## An enemy tower, gate or core near its lane that it can safely hit: the
## structure can be attacked (the ones in front of it are down), at least two
## of its own minions stand in the structure's reach to take the shots, the
## structure isn't shooting it, and no enemy champion is close and healthier.
func _siege_target(hp_ratio: float):
	if hp_ratio < 0.45:
		return null
	if _enemy_valid() and Game.flat_dist(champ.global_position, enemy.global_position) < 8.0 and enemy.hp / enemy.max_hp > hp_ratio:
		return null
	var best = null
	var best_d := 14.0
	for e in Game.enemies_of(champ.team):
		if not e.is_structure or not e.targetable:
			continue
		var d: float = Game.flat_dist(champ.global_position, e.global_position)
		if d > best_d:
			continue
		if e.attack_target == champ:
			continue
		var reach: float = maxf(e.attack_range, 6.0) + e.radius
		var tanks := 0
		for u in Game.units:
			if is_instance_valid(u) and u.alive and u is Minion and u.team == champ.team and Game.flat_dist(u.global_position, e.global_position) <= reach:
				tanks += 1
		if tanks >= 2:
			best = e
			best_d = d
	return best


## With nothing better to do, slowly push: hit the lowest-health minion in range.
func _push_target():
	var best = null
	var best_hp := INF
	for e in _visible_enemies():
		if e is Minion and champ.in_attack_range(e) and not _in_enemy_tower_range(e.global_position, 0.5):
			if e.hp < best_hp:
				best = e
				best_hp = e.hp
	return best


func _try_abilities(hp_ratio: float) -> bool:
	var dist: float = Game.flat_dist(champ.global_position, enemy.global_position)
	for k in champ.ability_order:
		if not champ.can_cast(k):
			continue
		var a: AbilityData = champ.abilities[k]
		match a.kind:
			"skillshot":
				if dist <= a.cast_range:
					var lead := dist / maxf(a.speed, 0.1)
					return champ.cast(k, _predict(lead))
			"area":
				if a.cast_range <= 0.0:
					# Lands on itself: only worth it with the enemy already close.
					if dist <= a.radius + enemy.radius - 0.3:
						return champ.cast(k, champ.global_position)
				elif dist <= a.cast_range + a.radius * 0.5:
					return champ.cast(k, _predict(a.delay * 0.8))
			"engage_dash":
				# Go in only when healthy, not outnumbered, and the target isn't under its tower.
				if dist <= a.cast_range and dist > 2.0 and hp_ratio > 0.5 and _numbers_advantage() >= 0:
					return champ.cast(k, _predict(dist / maxf(a.speed, 0.1)))
			"shield":
				if hp_ratio < 0.65 and dist < 8.0:
					return champ.cast(k, champ.global_position)
			"empower":
				if champ.in_attack_range(enemy):
					return champ.cast(k, enemy.global_position)
			"hook":
				# Pull only when healthy and not outnumbered, and not out from under its tower.
				# Healthy enough, it also pulls when outnumbered by one or the target is low.
				var enemy_low: bool = enemy.hp < enemy.max_hp * 0.4
				var odds_ok: bool = _numbers_advantage() >= 0 or (_numbers_advantage() >= -1 and (hp_ratio > 0.7 or enemy_low))
				if dist <= a.cast_range and dist > 2.5 and hp_ratio > 0.45 and odds_ok and not _in_enemy_tower_range(enemy.global_position, 0.0):
					return champ.cast(k, _predict(dist / maxf(a.speed, 0.1)))
			"field":
				if a.cast_range <= 0.0:
					if dist <= a.radius + enemy.radius - 0.3:
						return champ.cast(k, champ.global_position)
				elif dist <= a.cast_range + a.radius * 0.5:
					return champ.cast(k, _predict(a.delay + 0.3))
			"repulse":
				if a.knockback < 0.0:
					# A pull: drag in an enemy who is in reach but not yet in melee.
					if dist > 2.5 and dist <= a.radius + enemy.radius - 0.3 and hp_ratio > 0.5:
						return champ.cast(k, champ.global_position)
					continue
				# Peel when hurt, or knock away an enemy already on top of it.
				if dist <= a.radius + enemy.radius - 0.2 and (hp_ratio < 0.6 or a.damage > 0.0):
					return champ.cast(k, champ.global_position)
			"haste":
				# Speed up to chase, or to catch up an ally to the fight.
				if dist <= 9.0 and not champ.in_attack_range(enemy) and hp_ratio > 0.4:
					return champ.cast(k, champ.global_position)
				if dist <= 6.0 and a.attack_speed_pct > 0.0 and champ.in_attack_range(enemy):
					return champ.cast(k, champ.global_position)
			"dash", "blink":
				pass
	return false


## Uses item actives (Z / X) when their simple trigger is met. Returns true
## if it used one.
func _try_item_actives(hp_ratio: float) -> bool:
	for i in champ.inventory.active_items().size():
		if not champ.can_use_active(i):
			continue
		var a: AbilityData = champ.active_item(i).active
		match a.kind:
			"skillshot":
				# A poke at an enemy champion that isn't nearly dead already.
				if not _enemy_valid() or not enemy.is_champion or _in_enemy_tower_range(enemy.global_position, 1.0):
					continue
				var dist: float = Game.flat_dist(champ.global_position, enemy.global_position)
				if dist <= a.cast_range and enemy.hp > enemy.max_hp * 0.3:
					return champ.use_active(i, _predict(dist / maxf(a.speed, 0.1)))
			"haste":
				# Burst of attack speed on a champion or a tower it is already hitting.
				var t = champ.attack_target
				if t != null and is_instance_valid(t) and t.alive and (t.is_champion or t.is_structure) \
						and t.team != champ.team and champ.in_attack_range(t):
					return champ.use_active(i, champ.global_position)
			"ally_amplify":
				var ally = _ally_fighting_champion(a.cast_range)
				if ally != null:
					return champ.use_active(i, ally.global_position)
			"stasis":
				# Last resort: nearly dead with an enemy champion on top of it.
				if hp_ratio < 0.2 and _enemy_champion_near(champ, 7.0):
					return champ.use_active(i, champ.global_position)
			"ally_stasis":
				var ally = _ally_in_danger(a.cast_range, 0.25, 6.0)
				if ally != null:
					return champ.use_active(i, ally.global_position)
			"ally_dash":
				# Only while healthy enough to soak some of the damage.
				var ally = _ally_in_danger(a.cast_range, 0.4, 4.0)
				if ally != null and hp_ratio > 0.5:
					return champ.use_active(i, ally.global_position)
			"grapple":
				# Chase down a low enemy champion that is just out of reach.
				if not _enemy_valid() or not enemy.is_champion or _in_enemy_tower_range(enemy.global_position, 0.0):
					continue
				var dist: float = Game.flat_dist(champ.global_position, enemy.global_position)
				if dist >= 5.0 and dist <= a.cast_range and enemy.hp < enemy.max_hp * 0.4 and hp_ratio > 0.5:
					return champ.use_active(i, _predict(dist / maxf(a.speed, 0.1)))
			"reveal":
				var spot = _scan_spot(a.cast_range)
				if spot != null:
					return champ.use_active(i, spot)
	return false


## True if a visible enemy champion is within `dist` of `u`.
func _enemy_champion_near(u, dist: float) -> bool:
	for e in _visible_enemies():
		if e.is_champion and Game.flat_dist(e.global_position, u.global_position) <= dist:
			return true
	return false


## Another allied champion within `max_range` below `below` health share
## with a visible enemy champion within `enemy_dist` of it, or null.
func _ally_in_danger(max_range: float, below: float, enemy_dist: float):
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team) or u == champ:
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > max_range + u.radius:
			continue
		if u.hp < u.max_hp * below and _enemy_champion_near(u, enemy_dist):
			return u
	return null


## Where to send a scan: a spot up the lane in the fog, out of combat, with
## no allied sight source near it. Null when there is none or it's fighting.
func _scan_spot(max_range: float):
	if champ.at_fountain() or champ.is_recalling() or champ.is_channeling() or (_enemy_valid() and enemy.is_champion):
		return null
	var l = _lane()
	if l == null:
		return null
	var ts: float = l.team_progress(champ.team, champ.global_position) + minf(max_range * 0.6, 14.0)
	var p: Vector3 = Game.clamp_to_map(l.team_point(champ.team, ts))
	for s in Game.vision.sight_sources(champ.team):
		if s != champ and Game.flat_dist(s.global_position, p) < 8.0:
			return null
	return p


# ---------------------------------------------------------- utility spells

## Slot (0 or 1) of the bot's ready spell of `kind`, or -1.
func _spell_slot(kind: String) -> int:
	for i in champ.spells.size():
		var sp = champ.spells[i]
		if sp != null and sp.kind == kind and champ.can_use_spell(i):
			return i
	return -1


## Uses a utility spell when its simple trigger is met. Returns true if it used one.
## Escapes and heals when low with an enemy close, finishers on a hurt enemy,
## Jammer on an enemy hitting its team, System Purge out of a stun, and
## Salvage Claw to finish a monster or minion it can kill outright.
func _try_spells(hp_ratio: float) -> bool:
	if champ.spells.is_empty():
		return false
	var near: bool = _enemy_valid() and enemy.is_champion
	var dist: float = Game.flat_dist(champ.global_position, enemy.global_position) if near else INF
	var threat: bool = near and dist < 7.0
	var i := -1
	# Out of a stun, slow or silence while an enemy is on it.
	i = _spell_slot("cleanse")
	if i >= 0 and (champ.stun_time > 0.5 or (threat and hp_ratio < 0.6 and (champ.is_slowed() or champ.is_silenced()))):
		return champ.use_spell(i, champ.global_position)
	# Low and in danger: heal, shield, then run.
	if threat and hp_ratio < 0.35:
		i = _spell_slot("medkit")
		if i >= 0:
			return champ.use_spell(i, champ.global_position)
		i = _spell_slot("team_shield")
		if i >= 0:
			return champ.use_spell(i, champ.global_position)
	if threat and hp_ratio < 0.25:
		i = _spell_slot("blink")
		if i >= 0:
			return champ.use_spell(i, champ.spawn_point)
		i = _spell_slot("haste")
		if i >= 0:
			champ.use_spell(i, champ.global_position)
			champ.order_move(champ.spawn_point)
			return true
	# A teammate in trouble next to it.
	i = _spell_slot("medkit")
	if i >= 0 and threat and _hurt_ally_near(champ.spells[i].radius, 0.3):
		return champ.use_spell(i, champ.global_position)
	i = _spell_slot("team_shield")
	if i >= 0 and threat and _hurt_ally_near(champ.spells[i].radius, 0.4):
		return champ.use_spell(i, champ.global_position)
	if near:
		var enemy_ratio: float = enemy.hp / maxf(enemy.max_hp, 1.0)
		# Finish a hurt enemy champion.
		i = _spell_slot("burn")
		if i >= 0 and dist <= champ.spells[i].cast_range + champ.radius + enemy.radius and enemy_ratio < 0.35:
			return champ.use_spell(i, enemy.global_position)
		# Jam an enemy that is hitting its team.
		i = _spell_slot("jammer")
		if i >= 0 and dist <= champ.spells[i].cast_range + champ.radius + enemy.radius:
			var t = enemy.attack_target
			if t != null and is_instance_valid(t) and t.is_champion and t.team == champ.team:
				return champ.use_spell(i, enemy.global_position)
		# Close the gap on a nearly dead enemy just out of reach.
		if enemy_ratio < 0.2 and hp_ratio > 0.4 and not _in_enemy_tower_range(enemy.global_position, 1.0):
			var reach: float = champ.attack_range + champ.radius + enemy.radius
			i = _spell_slot("blink")
			if i >= 0 and dist > reach and dist <= reach + champ.spells[i].cast_range:
				champ.use_spell(i, enemy.global_position)
				champ.order_attack(enemy)
				return true
			i = _spell_slot("haste")
			if i >= 0 and dist > reach and dist < 9.0:
				champ.use_spell(i, champ.global_position)
				champ.order_attack(enemy)
				return true
	# Salvage Claw: finish a monster, drone or big minion (cannon, super) it
	# can kill outright; small minions aren't worth a 90 s cooldown.
	i = _spell_slot("salvage_claw")
	if i >= 0:
		var sp: SpellData = champ.spells[i]
		var t = SpellRunner.claw_target(champ, champ.global_position, sp.cast_range)
		var mine = champ.attack_target
		if mine != null and is_instance_valid(mine) and mine.alive and (mine.is_monster or mine is Minion) and mine.team != champ.team:
			t = mine
		if t != null and Game.flat_dist(champ.global_position, t.global_position) <= sp.cast_range + champ.radius + t.radius \
				and t.hp <= champ.damage_after_armor(sp.amount_at(champ.level), t) and (t.is_monster or t.max_hp >= 400.0):
			return champ.use_spell(i, t.global_position)
	return false


## True if an allied champion other than this one, within `r`, is below `ratio` health.
func _hurt_ally_near(r: float, ratio: float) -> bool:
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team) or u == champ:
			continue
		if Game.flat_dist(u.global_position, champ.global_position) <= r + u.radius and u.hp < u.max_hp * ratio:
			return true
	return false


## Revive when the respawn wait is long (sieges and late fights).
func _try_revive() -> void:
	if champ.respawn_left < 12.0:
		return
	var i := _spell_slot("revive")
	if i >= 0:
		champ.use_spell(i, champ.spawn_point)


## Relay Transit from the fountain to the allied tower or ward nearest its
## hold spot, when that saves a long walk. Returns true if the channel started.
func _try_transit() -> bool:
	var i := _spell_slot("transit")
	if i < 0 or champ.hp < champ.max_hp * 0.9:
		return false
	var hold := _hold_position()
	if Game.flat_dist(champ.global_position, hold) < 40.0:
		return false
	var dest = SpellRunner.transit_destination(champ, hold)
	if dest == null or Game.flat_dist(dest.global_position, hold) > Game.flat_dist(champ.global_position, hold) * 0.5:
		return false
	return champ.use_spell(i, hold)


## An allied champion within `max_range` (others before itself) that is
## attacking an enemy champion in its attack range, or null.
func _ally_fighting_champion(max_range: float):
	var self_ok = null
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > max_range + u.radius:
			continue
		var t = u.attack_target
		if t == null or not is_instance_valid(t) or not t.alive or not t.is_champion or t.team == champ.team:
			continue
		if not u.in_attack_range(t):
			continue
		if u != champ:
			return u
		self_ok = u
	return self_ok


## Drops a ward off to the side of the lane ahead of it, where enemies
## could walk up unseen. Alternates sides. Returns true if it placed one.
func _try_ward() -> bool:
	if champ.inventory.ward_charges <= 0:
		return false
	var l = _lane()
	if l == null:
		return false
	var ts: float = l.team_progress(champ.team, champ.global_position) + 4.0
	var p: Vector3 = l.team_point(champ.team, ts)
	var n: Vector3 = l.normal_at(l.progress(p))
	var spot: Vector3 = Game.clamp_to_map(p + n * _ward_side * (l.width * 0.5 + 2.5))
	_ward_side = -_ward_side
	return champ.order_place_ward(spot)


## Heals and shields for allies (or itself). Returns true if it cast one.
func _try_support() -> bool:
	for k in champ.ability_order:
		if not champ.can_cast(k):
			continue
		var a: AbilityData = champ.abilities[k]
		match a.kind:
			"ally_heal":
				var t = _hurt_ally(maxf(a.cast_range, a.ally_radius), 0.6)
				if t != null:
					return champ.cast(k, t.global_position)
			"ally_shield":
				var t = _threatened_ally(maxf(a.cast_range, a.ally_radius))
				if t != null:
					return champ.cast(k, t.global_position)
	return false


## The most hurt allied champion (itself included) within `max_range`
## whose health share is below `below`.
func _hurt_ally(max_range: float, below: float):
	var best = null
	var best_ratio := below
	for u in Game.units:
		if not (is_instance_valid(u) and u.alive and u.is_champion and u.team == champ.team):
			continue
		if Game.flat_dist(u.global_position, champ.global_position) > max_range:
			continue
		var r: float = u.hp / u.max_hp
		if r < best_ratio:
			best_ratio = r
			best = u
	return best


## An allied champion (itself included) within `max_range` that is below 75%
## health with an enemy champion close to it.
func _threatened_ally(max_range: float):
	var best = _hurt_ally(max_range, 0.75)
	if best == null:
		return null
	for e in _visible_enemies():
		if e.is_champion and Game.flat_dist(e.global_position, best.global_position) <= 6.0:
			return best
	return null


func _predict(seconds: float) -> Vector3:
	var v = enemy.get("velocity")
	var p: Vector3 = enemy.global_position + (v if v is Vector3 else Vector3.ZERO) * seconds
	return Game.clamp_to_map(p)


func _retreat() -> void:
	var home: Vector3 = champ.spawn_point
	for k in champ.ability_order:
		var a: AbilityData = champ.abilities[k]
		if a.kind in ["dash", "blink"] and champ.can_cast(k):
			champ.cast(k, home)
			return
		if a.kind == "haste" and champ.can_cast(k):
			champ.cast(k, champ.global_position)
		if a.kind == "shield" and champ.can_cast(k):
			champ.cast(k, champ.global_position)
	champ.order_move(home)
