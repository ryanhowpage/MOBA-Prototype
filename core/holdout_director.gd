class_name HoldoutDirector
extends Node
## Runs a Holdout match (co-op survival): lands the waves and their bosses, pays
## the team after each one, runs the breaks, the Reactor, the relic picks, the
## ruins of fallen towers and the markers of fallen teammates, and decides when
## the match is won. The match is lost when the last Core falls (HoldoutCore).
##
## Simulation only, and the whole state the screens read (ui/holdout_hud.gd).
## Numbers: data/holdout/rules.tres. Game.holdout is this node.

signal wave_landed(wave: int)
## Wave `wave` is over: killed, or the next one is landing on top of it.
signal wave_over(wave: int)
## Everything of this wave is dead, and the break begins.
signal break_started(next_wave: int)
signal boss_landed(boss)
signal boss_fell(boss, wave: int)
signal tower_lost(tower)
signal relics_offered()

var rules := HoldoutRules.get_rules()
var map: HoldoutMapData = null
var hard := false
## How many Voyagers play, bots included: fixed for the whole match.
var players := 1
## "break", "wave" or "over".
var phase := "break"
## The newest wave that has landed (0 before the first).
var wave := 0
## Seconds left of the break.
var break_left := 0.0
## Seconds the newest wave has been on the map.
var wave_time := 0.0
## Enemies on the map, and the boss among them (null without one).
var foes: Array = []
var boss = null
## Voyagers who pressed Ready in this break.
var ready_list: Array = []
## Voyager -> the relic cards it can pick from: [RelicData, tier] each.
var offers := {}
var offers_until := 0.0
var markers: Array[HoldoutMarker] = []
var ruins: Array = []
## The highest wave the team has cleared.
var cleared := 0
## Towers and gates lost, and teammates brought back, for the results.
var lost_towers := 0
var revives := 0
var boss_kills := 0
var destroyed := 0
var captures := 0
## Voyager -> how many teammates it brought back.
var revived_by := {}

## Waiting to land: one line of foe ids per landing, in order.
var _queues := []
var _gaps := PackedFloat32Array()
var _packs := {}
var _reactor_opened := 0
var _rng := RandomNumberGenerator.new()


func setup(data: HoldoutMapData, is_hard: bool, count: int, rng_seed := -1) -> void:
	map = data
	hard = is_hard
	players = count
	if rng_seed >= 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	break_left = rules.first_break
	for i in landings().size():
		_queues.append([])
		_gaps.append(0.0)
	var reactor: HoldoutReactor = Game.map_info.reactor
	reactor.next_wave = rules.next_reactor_wave(0)
	reactor.captured.connect(_on_reactor_captured)


func _ready() -> void:
	name = "HoldoutDirector"
	Game.unit_died.connect(_on_unit_died)


func _exit_tree() -> void:
	if Game.unit_died.is_connected(_on_unit_died):
		Game.unit_died.disconnect(_on_unit_died)


func landings() -> Array:
	return Game.map_info.landings


## The map's own part (map/holdout/holdout_trick.gd).
func trick() -> HoldoutTrick:
	return Game.map_info.trick


func cores() -> Array:
	return Game.map_info.cores


func wave_count() -> int:
	return rules.wave_count()


## Who still has to land at landing `at`, in order.
func waiting(at: int) -> Array:
	return _queues[at]


## Enemies still to beat: on the map and waiting to land.
func left() -> int:
	var n := foes.size()
	for q in _queues:
		n += q.size()
	return n


func team() -> Array:
	return Game.voyagers.filter(func(c): return is_instance_valid(c) and c.team == Game.TEAM_BLUE)


func tick(delta: float) -> void:
	if phase == "over" or Game.game_over:
		return
	foes = foes.filter(func(u): return is_instance_valid(u) and u.alive)
	_keep_on_deck()
	Game.map_info.reactor.tick(delta)
	trick().tick(delta)
	_tick_markers(delta)
	if not offers.is_empty() and Game.match_time >= offers_until:
		for c in offers.keys():
			pick_relic(c, 0)
	if phase == "break":
		break_left -= delta
		if break_left <= 0.0 or _all_ready():
			_start_wave(wave + 1)
		return
	wave_time += delta
	_land(delta)
	if left() == 0:
		_finish_wave()
		if wave >= wave_count():
			phase = "over"
			Game.end_match(Game.TEAM_BLUE)
			return
		phase = "break"
		break_left = rules.boss_break_seconds if rules.boss(wave) != "" else rules.break_seconds
		ready_list.clear()
		trick().break_started(wave + 1)
		break_started.emit(wave + 1)
	elif wave_time >= rules.wave_seconds and wave < wave_count() and not boss_alive():
		_finish_wave()
		_start_wave(wave + 1)


func boss_alive() -> bool:
	return boss != null and is_instance_valid(boss) and boss.alive


## Seconds until the next wave lands on top of this one, or -1 while a boss
## holds it back or there is none.
func next_in() -> float:
	if phase != "wave" or wave >= wave_count() or boss_alive() or (rules.boss(wave) != "" and wave_time < 2.0):
		return -1.0
	return maxf(0.0, rules.wave_seconds - wave_time)


# ------------------------------------------------------------------- waves

## The landings wave `w` comes from, as indexes into landings().
func landings_of(w: int) -> Array:
	var open := []
	for i in map.landing_from_wave.size():
		if map.landing_from_wave[i] <= w:
			open.append(i)
	var most := map.landings_at_once_small if players <= 2 and map.landings_at_once_small > 0 else map.landings_at_once
	if most <= 0 or open.size() <= most:
		return trick().landings_used(w, open)
	# The newest one first on its own wave, then they take turns.
	var out := []
	for k in most:
		out.append(open[(w + open.size() - 1 - k) % open.size()])
	out.sort()
	return trick().landings_used(w, out)


## Who comes from where on wave `w`: landing -> {foe: how many}, the boss with
## the first landing. What the break shows is what lands.
func plan(w: int) -> Dictionary:
	var out := {}
	var at := landings_of(w)
	for i in at:
		out[i] = {}
	var crowd := rules.crowd(w, players)
	var turn := 0
	for id in crowd:
		var left_to_place: int = crowd[id]
		var step := rules.raider_pack if id == "raider" else 1
		while left_to_place > 0:
			var n := mini(step, left_to_place)
			var slot: Dictionary = out[at[turn % at.size()]]
			slot[id] = slot.get(id, 0) + n
			left_to_place -= n
			turn += 1
	if rules.boss(w) != "":
		out[at[0]][rules.boss(w)] = 1
	return out


## A Raider or a boss down counts as a takedown for everyone who hit it lately:
## resets, relics and items go off as they do for an enemy Voyager.
func _takedown(u: Unit, killer) -> void:
	if killer is Pet or killer is Decoy:
		killer = killer.get("owner_champ") if killer is Pet else killer.maker
	var by = killer if is_instance_valid(killer) and killer is Champion else null
	var team := MatchStats.takedown_champions(u, by, Game.TEAM_RED)
	if is_instance_valid(Game.synergies):
		Game.synergies.on_takedown(u, by, team.filter(func(c): return c != by))
	for c in team:
		if c == by:
			c.on_takedown(u)
		elif c.alive:
			c.on_assist(u)


func _start_wave(w: int) -> void:
	wave = w
	phase = "wave"
	wave_time = 0.0
	_packs.clear()
	var by_landing := plan(w)
	for i in by_landing:
		# The boss walks in behind the first few.
		var line: Array = []
		for id in by_landing[i]:
			if id != rules.boss(w):
				for k in by_landing[i][id]:
					line.append(id)
		if by_landing[i].has(rules.boss(w)):
			line.insert(mini(6, line.size()), rules.boss(w))
		_queues[i].append_array(line)
	if w in rules.reactor_waves:
		var reactor: HoldoutReactor = Game.map_info.reactor
		reactor.open_for(_reactor_opened % reactor.places.size(), rules.reactor_seconds)
		reactor.next_wave = rules.next_reactor_wave(w)
		_reactor_opened += 1
	trick().wave_started(w)
	wave_landed.emit(w)


## Everyone is paid the same for the wave, whoever landed the hits.
func _finish_wave() -> void:
	cleared = wave
	for c in team():
		Game.award_gold(c, rules.gold_for(wave), false, "wave")
		_raise(c, rules.level_after(wave))
	wave_over.emit(wave)


## Gives `c` the XP it takes to reach `level` (7.5: halfway from 7 to 8).
func _raise(c, level: float) -> void:
	var table := LevelingRules.get_rules()
	while c.level < floori(level) and c.level < c.max_level():
		c.gain_xp(c.xp_to_next() - c.xp)
	if c.level == floori(level):
		c.gain_xp(maxf(0.0, (level - floorf(level)) * table.xp_for_level(c.level) - c.xp))


func _land(delta: float) -> void:
	for i in _queues.size():
		_gaps[i] -= delta
		if _queues[i].is_empty() or _gaps[i] > 0.0 or foes.size() >= rules.max_alive:
			continue
		_gaps[i] = rules.landing_gap
		land(_queues[i].pop_front(), i)


## A crowd or a shove can press someone through a rail. Whoever stands beyond
## it, not flying or carried past in a dash or a throw, steps back onto the deck.
func _keep_on_deck() -> void:
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive or u.is_structure or u.knocked or u.get("dashing") == true or u.get("carry") != null:
			continue
		if u is HoldoutBeast and u.flies():
			continue
		if not Game.on_floor(u.global_position):
			var back := Game.clamp_to_map(u.global_position)
			u.global_position = Game.push_out_of_rocks(Vector3(back.x, u.global_position.y, back.z), u.radius)


## One enemy of kind `id` lands at landing `at`.
func land(id: String, at: int) -> Unit:
	var spot: Array = landings()[at]
	var lane: Lane = Game.lanes[spot[0]]
	var off := _rng.randf_range(-1.4, 1.4)
	var p: Vector3 = spot[2] + lane.normal_at(spot[1]) * off
	return _add(id, lane, p, off, at)


func _add(id: String, lane: Lane, p: Vector3, off: float, at: int) -> Unit:
	var tough := rules.hp_mult(maxi(1, wave), hard)
	var u: Unit
	match id:
		"grunt", "gunner", "cannon", "super":
			var m := Minion.new()
			m.configure({"grunt": "melee", "gunner": "caster", "cannon": "cannon", "super": "melee"}[id], Game.TEAM_RED)
			if id == "super":
				m.make_super(rules.super_hp, rules.super_damage)
			m.unit_name = HoldoutRules.foe_name(id)
			m.lane_z = off
			m.set_lane(lane)
			u = m
		"walker":
			u = HoldoutWalker.make(lane)
		"relay_beast":
			var beast := HoldoutLeviathan.make()
			beast.lane = lane
			u = beast
		_:
			var b := HoldoutBeast.make(id)
			b.lane = lane
			b.lane_off = off
			if id == "raider":
				var pack: HoldoutPack = _packs.get(at)
				if pack == null or pack.monsters.size() >= rules.raider_pack:
					pack = HoldoutPack.new()
					_packs[at] = pack
				pack.monsters.append(b)
				b.pack = pack
			elif id == "major":
				b.split.connect(_on_split.bind(b))
			u = b
	var is_boss := id in rules.bosses.values()
	u.max_hp *= rules.boss_hp_mult(players, hard) if is_boss else tough
	u.hp = u.max_hp
	var harm := rules.damage_mult(1 if is_boss else maxi(1, wave), hard)
	u.attack_damage *= harm
	if u is HoldoutLeviathan:
		u.scale_moves(harm)
	u.gold_value = 0
	u.xp_value = 0
	u.set_meta("foe", id)
	Game.world.add_child(u)
	if not u is SiegeWalker:
		u.global_position = p
	else:
		u.teleport_to(p)
	var goal = HoldoutMarch.nearest_core(p)
	if goal != null:
		u.face_point(lane.point_at(maxf(0.0, lane.length() - lane.team_progress(Game.TEAM_RED, p) - 4.0)))
	foes.append(u)
	if Game.presentation:
		_show_landing(p, is_boss)
	if is_boss:
		boss = u
		boss_landed.emit(u)
	return u


## Presentation: a ring where one touches down; a boss comes down in a beam.
func _show_landing(p: Vector3, is_boss: bool) -> void:
	var fx := AbilityFx.spawn_root(p, 1.2)
	var col := Game.team_color(Game.TEAM_RED)
	if fx != null:
		AbilityFx.shock_ring(fx, Vector3.ZERO, col, 6.0 if is_boss else 1.5, 0.9 if is_boss else 0.4, 0.12)
		if is_boss:
			AbilityFx.pillar(fx, Vector3.ZERO, col, 14.0, 2.0, 0.9)
	if is_boss:
		Audio.play_at("calldown_pod_land", p)


## The Hull Crawler lets out its mites.
func _on_split(at: Vector3, crawler: HoldoutBeast) -> void:
	for k in rules.crawler_mites:
		var a := TAU * k / rules.crawler_mites
		var p := Game.push_out_of_rocks(at + Vector3(cos(a), 0, sin(a)) * (crawler.radius + 0.8), 0.5)
		_add("mite", crawler.lane, p, 0.0, 0)


# ------------------------------------------------------------------ breaks

func _all_ready() -> bool:
	return team().all(func(c): return ready_list.has(c))


func is_ready(champ) -> bool:
	return ready_list.has(champ)


func set_ready(champ) -> void:
	if phase == "break" and not ready_list.has(champ):
		ready_list.append(champ)


# ------------------------------------------------------------------ relics

func _offer_relics() -> void:
	offers_until = Game.match_time + rules.relic_pick_seconds
	for c in team():
		if c.relic_loadout.is_empty():
			c.relic_loadout = Relics.default_loadout(c.data.champion_class)
		var cards := []
		if c.relic != null and c.relic_tier < Relics.MAX_TIER:
			cards.append([c.relic, c.relic_tier + 1])
		for r in c.relic_loadout:
			if cards.size() < 3 and (c.relic == null or r.id != c.relic.id):
				cards.append([r, maxi(1, c.relic_tier)])
		offers[c] = cards
	relics_offered.emit()


## `champ` takes card `index` of its offer.
func pick_relic(champ, index: int) -> bool:
	if not offers.has(champ):
		return false
	var cards: Array = offers[champ]
	offers.erase(champ)
	if not is_instance_valid(champ) or cards.is_empty():
		return false
	var card: Array = cards[clampi(index, 0, cards.size() - 1)]
	var same: bool = champ.relic != null and champ.relic.id == card[0].id
	champ.relic = card[0]
	champ.relic_tier = card[1]
	champ.recalculate_stats()
	Game.emit_fx("relic", champ, null, {"relic": card[0], "cue": "upgraded" if same else "won"})
	return true


# ------------------------------------------------- the Reactor and fallen ones

func _on_reactor_captured(_team: int) -> void:
	captures += 1
	for core in cores():
		if is_instance_valid(core) and core.alive:
			core.hp = minf(core.max_hp, core.hp + core.max_hp * rules.reactor_core_heal)
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Tower and u.team == Game.TEAM_BLUE:
			u.hp = minf(u.max_hp, u.hp + u.max_hp * rules.reactor_tower_heal)


func _tick_markers(delta: float) -> void:
	for m in markers.duplicate():
		if not m.tick(delta):
			if m.held >= rules.revive_seconds:
				revives += 1
				revived_by[m.helper] = revived_by.get(m.helper, 0) + 1
			markers.erase(m)
			m.queue_free()


func _on_unit_died(u, killer) -> void:
	if u.team == Game.TEAM_RED:
		destroyed += 1
		if u.elite:
			_takedown(u, killer)
		if u == boss:
			boss = null
			boss_kills += 1
			boss_fell.emit(u, wave)
			if wave < wave_count():
				_offer_relics()
			trick().boss_fell(wave)
		return
	if u.is_champion and u.team == Game.TEAM_BLUE:
		var m := HoldoutMarker.new()
		m.fallen = u
		markers.append(m)
		Game.world.add_child(m)
		m.global_position = Vector3(u.global_position.x, 0.0, u.global_position.z)
	elif u is Tower:
		lost_towers += 1
		tower_lost.emit(u)
		_leave_ruin(u, killer)


## A fallen tower leaves a ruin the team can rebuild for gold (TowerRuin).
func _leave_ruin(u: Tower, killer) -> void:
	if u.is_recaptured and u.ruin != null and is_instance_valid(u.ruin):
		u.ruin.on_tower_destroyed(Game.destroyer_team(u, killer))
		return
	var r := TowerRuin.new()
	r.rules = Game.rules
	r.origin_team = u.team
	r.origin_tier = u.tier
	r.lane = Game.nearest_lane(u.global_position)
	Game.world.add_child(r)
	r.global_position = Vector3(u.global_position.x, 0.0, u.global_position.z)
	ruins.append(r)


## G: the map's own thing (a hatch, a switch, a bed), then a ruin for gold.
## Returns why not, or "" when it worked or started.
func interact(champ) -> String:
	if not champ.can_start_interaction():
		return "Cannot interact right now"
	var said = trick().interact(champ)
	if said is String:
		return said
	var best = nearest_ruin(champ.global_position, Game.rules.recapture_range + champ.radius)
	if best == null:
		return "Nothing to interact with here"
	var why: String = best.why_cannot_recapture(champ)
	if why == "":
		best.start_recapture(champ)
	return why


## The closest ruin without a tower on it within `reach` of `p`, or null.
func nearest_ruin(p: Vector3, reach: float):
	var best = null
	var best_d := reach
	for r in ruins:
		if is_instance_valid(r) and not r.has_tower():
			var d := Game.flat_dist(p, r.global_position)
			if d <= best_d:
				best_d = d
				best = r
	return best
