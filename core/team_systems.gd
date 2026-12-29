class_name TeamSystems
extends Node
## The 5v5 team systems that live on the map: tower ruins (recapture with
## gold), Salvage drones (objective A) with their drop and the pool-item
## unlock, and the G key that interacts with whatever is close. Added by
## core/main.gd on the three-lane map only. Numbers come from
## data/team_rules.tres.

## A Salvage drone pack spawned; `count` is how many have spawned so far.
signal koi_captured(team: int)
signal calldowns_unlocked(team: int)

signal drones_spawned(count)
## A team picked up a pack's salvage.
signal drones_taken(team, packs)
## A team can now buy items with pool gold.
signal pool_items_unlocked(team)
## `champ` started team buff `buff` (TeamBuffData) for `team`.
signal buff_started(team, buff, champ, point)

## The Relay gate's creature has formed: a fight can start.
const GATE_FIRST_SPAWN := 1080.0
signal hauler_notice(message: String)
signal gate_ready()
## `team` started a Relay Leviathan fight with the first hit.
signal gate_fight_started(team, champ)
## A Relay gate fight ended: `winner` is the team that landed the killing
## blow, or -1 if time ran out.
signal gate_fight_ended(winner)
## A neutral objective is coming up in TeamRules.objective_warning_seconds:
## `kind` is "drones" or "gate". See soon_notice().
signal objective_soon(kind)
## `team` cleared a major camp: its cell is stored, or lost (`kept` false) if
## the store is full. `count` is how many of that kind it has now.
signal cell_stored(team, kind, count, kept)
## `champ` spent one of its team's cells (`action`: TeamCells.action_at).
signal cell_spent(champ, action)
## `champ` finished a channel, but a teammate had spent the last `kind` cell.
signal cell_missed(champ, kind)
## `team` won a late Relay gate fight and starts the Leviathan siege.
signal siege_started(team)

var rules: TeamRules
var lesson_ruin: TowerRuin = null
var ruins: Array = []
## Planted Signal Cell beacons.
var beacons: Array = []
## Voyager instance id -> match time until which G does nothing (interact).
var _cell_pause := {}

## Salvage drones. False on modes without them (ModeRules.salvage_drones):
## then drone_timer stays INF and second_pack_time() stands in for the
## second pack for the base teleport clock.
var drones_on := true
var drone_packs_spawned := 0
var packs_killed := [0, 0, 0]
## True once a team finishes its second drone pack (5v5 river map only):
## from then on the Salvage Hauler docks at the drone pit in place of each
## new drone pack, on the same respawn timer.
var hauler_unlocked := false
## Salvage Haulers docked so far (they take drone pack slots once unlocked).
var hauler_spawns := 0
var hauler: SalvageHauler
var allied_hauler: AlliedHauler
var allied_expires := INF
## Packs each team has taken.
var packs_taken := [0, 0, 0]
var drones: Array = []
var drop: SalvageDrop = null
## Seconds until the next pack spawns; < 0 while a pack (or its drop) is up.
var drone_timer := 0.0
## The capture reactor (The Delta), or null on maps without one.
var reactor: CaptureReactor = null
## Base teleports completed this match (for tests and stats).
var teleports_done := 0
## Match time at which each team's pool items unlock (INF until known).
var _unlock_at := [INF, INF, INF]

## Once-per-team calldowns in HUD order.
var buffs: Array = []
var unlocked_teams := [false, false, false]
var team_size := 5
var calldown_usage: Array = [{}, {}, {}]
var lockout_until := [0.0, 0.0, 0.0]


var calldown_events: Array = []
var deployed_walkers: Array[SiegeWalker] = []
var pod_heals: Array = []
var scanned_until := {}
var calldown_last_seen: Array = [{}, {}, {}]

## Relay gate (objective B): "closed" until 18:00,
## then "ready" (creature formed), "fight" (90 s) and "reforming" (3 min).
## "off" for good on modes without the gate (ModeRules.relay_gate).
var gate_state := "closed"
var gate_fight_ends_at := 0.0
var gate_reform_at := 0.0
## Per team: Voyagers who participated in the running fight.
var gate_entered: Array = [[], [], []]
## Fights won per team this match.
var gate_wins := [0, 0, 0]
var beast: RelayBeast = null
var arena: RelayArena = null
var _gate_label: Label3D = null
## Per team: match time its Leviathan siege ends (0: none yet).
var siege_until := [0.0, 0.0, 0.0]
## Warnings already given: the drone pack number and the gate open time.
var _drone_warned := 0
var _gate_warned_for := -1.0


const JAMMER_SCENE := preload("res://entities/jammer.tscn")
var jammers_enabled := false
var jammers_online := false
var _jammer_warned := false
var _jammer_unlocked := [false, false]

func _unlock_jammer_team(team: int) -> void:
	if not _jammer_unlocked[team]:
		_jammer_unlocked[team] = true
		for jammer in Game.jammers:
			if jammer.team != team:
				jammer.enemy_unlocked = true
		unlock_calldowns(team)

func _spawn_jammers() -> void:
	for team in 2:
		var spot: int = Game.picked_match_setup.get("jammer_spot", {}).get(team, -1)
		if spot < 0 or spot >= Jammer.RULES.spots.size():
			spot = randi_range(0, Jammer.RULES.spots.size() - 1)
		var jammer: Jammer = JAMMER_SCENE.instantiate()
		jammer.team = team
		jammer.position = Jammer.RULES.world(spot, team)
		add_child(jammer)

func _tick_jammers(delta: float) -> void:
	if not _jammer_warned and Game.match_time >= Jammer.RULES.active_at - Jammer.RULES.warning_seconds:
		_jammer_warned = true
		objective_soon.emit("jammers")
	if not jammers_online and Game.match_time >= Jammer.RULES.active_at:
		jammers_online = true
		hauler_notice.emit("Jammers online")
		for j in Game.jammers:
			j.active = true
		Game.invalidate_walk_obstacles()
	if Game.match_time >= Jammer.RULES.fallback_unlock:
		for t in 2:
			_unlock_jammer_team(t)
		for jammer in Game.jammers:
			jammer.active = false
			jammer.capturing = -1
			jammer.contested = false
			if not jammer.captured:
				jammer.progress = 0.0
	for j in Game.jammers:
		var active_delta := clampf(Game.match_time - Jammer.RULES.active_at, 0.0, delta)
		if j.tick(active_delta):
			var team: int = 1 - j.team
			_unlock_jammer_team(team)
			for champ in _team_champions(team):
				Game.award_gold(champ, Jammer.RULES.capture_gold_each, false, "jammer")
			hauler_notice.emit(KillFeed.title_case("%s captured a Jammer") % Game.team_name(team))
		j.update_visual()

func _ready() -> void:
	if jammers_enabled:
		_spawn_jammers()
	Game.unit_died.connect(_on_unit_died)
	drones_on = Game.mode_rules().salvage_drones
	if drones_on:
		drone_timer = rules.drones_first_spawn
		_unlock_at = [rules.unlock_fallback, rules.unlock_fallback, rules.unlock_fallback]
	else:
		# No drones (The Delta): no pack ever spawns, and pool items unlock
		# for everyone at the mode's time.
		drone_timer = INF
		var at: float = Game.mode_rules().pool_unlock_seconds
		_unlock_at = [at, at, at]
	buffs = load_buffs()
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--unlock-calldowns"):
		for team in Game.teams():
			unlock_calldowns.call_deferred(team)
	var r = Game.map_info.get("reactor")
	reactor = r if r is CaptureReactor else null
	if Game.mode_rules().relay_gate:
		_build_relay_gate()
	else:
		gate_state = "off"


func _process(delta: float) -> void:
	if Game.game_over:
		return
	if jammers_enabled:
		_tick_jammers(delta)
	if reactor != null:
		reactor.tick(delta)
	if drone_timer >= 0.0 and drone_timer < INF:
		drone_timer -= delta
		if drone_timer <= 0.0:
			drone_timer = -1.0
			if hauler_unlocked:
				_spawn_hauler()
			else:
				_spawn_drones()
		elif drone_timer <= rules.objective_warning_seconds and _drone_warned <= drone_packs_spawned + hauler_spawns:
			_drone_warned = drone_packs_spawned + hauler_spawns + 1
			objective_soon.emit("hauler" if hauler_unlocked else "drones")
	for t in Game.teams():
		if not Game.pool.items_unlocked[t] and Game.match_time >= _unlock_at[t]:
			Game.pool.items_unlocked[t] = true
			pool_items_unlocked.emit(t)
	if calldowns_enabled() and unlocked_teams.has(true):
		var observers := Game.teams()
		for u in Game.voyagers:
			if not is_instance_valid(u) or not u.is_champion or not u.alive:
				continue
			var observer: int = 1 - u.team
			if observer in observers and unlocked_teams[observer] and Game.can_see(observer, u):
				calldown_last_seen[observer][u] = Game.match_time
	_tick_calldowns(delta)
	_tick_relay_gate()
	_tick_hauler()


# ---------------------------------------------------------- Salvage drones

## Where the current drone pack sits. On the 3v3v3 triangle each new pack
## moves to the next pocket clockwise, so no pair of teams always has the
## nearer one; elsewhere every pack uses the one salvage pit.
## `pack` counts from 1 (default: the latest pack).
func _pit(pack := -1) -> Vector3:
	if pack < 0:
		pack = drone_packs_spawned
	var pits: Dictionary = Game.map_info.get("pits", {})
	var pockets: Array = pits.get("pockets", [])
	if not pockets.is_empty():
		var order: Array = pits.get("pocket_order", range(pockets.size()))
		return pockets[order[posmod(pack - 1, order.size())]]
	return pits.get("salvage", Vector3.ZERO)


## Where the current pack sits (the first pack's spot before any has
## spawned), for bots and the minimap.
func drone_pit() -> Vector3:
	return _pit(maxi(drone_packs_spawned, 1))


func drone_ward_pit() -> Vector3:
	return _pit(drone_packs_spawned + 1) if drone_timer >= 0.0 else drone_pit()


func _spawn_drones() -> void:
	drone_packs_spawned += 1
	drones.clear()
	var center := _pit()
	for i in rules.drone_count:
		var d := SalvageDrone.new()
		d.configure_drone(rules)
		var a := TAU * i / rules.drone_count
		d.home = center + Vector3(cos(a), 0.0, sin(a)) * 2.6
		d.camp = self
		d.died.connect(_on_drone_died)
		Game.world.add_child(d)
		d.global_position = d.home
		d.face_point(center)
		drones.append(d)
	drones_spawned.emit(drone_packs_spawned)


## Drones aggro together, like a jungle camp (Monster calls this).
func aggro(u) -> void:
	for d in drones:
		if is_instance_valid(d) and d.alive:
			d.take_aggro(u)


func drones_alive() -> int:
	var n := 0
	for d in drones:
		if is_instance_valid(d) and d.alive:
			n += 1
	return n


func _on_drone_died(d, killer) -> void:
	if drones_alive() > 0:
		# The next-to-last kill marks the final drone, which carries the reward.
		if drones_alive() == 1:
			for o in drones:
				if is_instance_valid(o) and o.alive:
					o.is_last = true
		return
	if Game.map_info.get("pits", {}).get("hauler", false) and is_instance_valid(killer) and Game.is_team(killer.team):
		packs_killed[killer.team] += 1
		if packs_killed[killer.team] == 2 and not hauler_unlocked:
			hauler_unlocked = true
			hauler_notice.emit("Salvage Hauler unlocked: it docks in place of the next Salvage drone pack")
	drop = SalvageDrop.new()
	drop.rules = rules
	drop.on_picked = _on_drop_picked
	drop.on_expired = _on_drop_expired
	Game.world.add_child(drop)
	drop.global_position = Vector3(d.global_position.x, 0.0, d.global_position.z)


## Gold the current pack's salvage pays: [per Voyager, to the pool]. Later
## packs pay more (TeamRules.drop_gold_each_step / drop_gold_pool_step).
func drop_reward(pack := -1) -> Array:
	if pack < 0:
		pack = drone_packs_spawned
	var steps := clampi(pack - 1, 0, rules.drop_growth_packs)
	return [rules.drop_gold_each + rules.drop_gold_each_step * steps, rules.drop_gold_pool + rules.drop_gold_pool_step * steps]


func _on_drop_picked(champ) -> void:
	var t: int = champ.team
	var reward := drop_reward()
	for u in Game.voyagers:
		if is_instance_valid(u) and u.is_champion and u.team == t:
			Game.award_gold(u, reward[0], false, "drone")
	Game.pool.add(t, reward[1], "drone")
	_count_pack_taken(t)
	drop = null
	drone_timer = rules.drones_respawn


## Counts a pack taken by `t` (salvage picked up) toward unlocking pool items.
func _count_pack_taken(t: int) -> void:
	packs_taken[t] += 1
	drones_taken.emit(t, packs_taken[t])
	if packs_taken[t] >= rules.packs_to_unlock and _unlock_at[t] > Game.match_time:
		_unlock_at[t] = Game.match_time
		for other in Game.enemy_teams(t):
			_unlock_at[other] = minf(_unlock_at[other], Game.match_time + rules.unlock_delay)


func _on_drop_expired() -> void:
	drop = null
	drone_timer = rules.drones_respawn


## True once the second Salvage drone pack has spawned or, without drones,
## once the match reaches the time it would have (6:00 + 5:00 by default).
func second_pack_passed() -> bool:
	if drones_on:
		return drone_packs_spawned >= 2
	return Game.match_time >= second_pack_time()


## Match time of the second drone pack on the schedule (drones off: when the
## Relay gate and base teleport open).
func second_pack_time() -> float:
	return rules.drones_first_spawn + rules.drones_respawn


## "11:00": when the Relay gate and base teleport open without drones.
func _open_clock() -> String:
	var t := int(second_pack_time())
	return "%d:%02d" % [t / 60, t % 60]


## Seconds until `team` can buy items with pool gold (0 once unlocked).
func pool_unlock_in(team: int) -> float:
	return maxf(0.0, _unlock_at[team] - Game.match_time)


func _on_unit_died(u, killer) -> void:
	if not (u is Tower):
		return
	var destroyer := Game.destroyer_team(u, killer)
	if u.is_recaptured and u.ruin != null and is_instance_valid(u.ruin):
		u.ruin.on_tower_destroyed(destroyer)
		return
	var r := TowerRuin.new()
	r.rules = rules
	r.origin_team = u.team
	r.origin_tier = u.tier
	for lane in Game.lanes:
		if u in lane.structures[u.team]:
			r.lane = lane
			break
	var info = Game.map_info.get(u.team)
	if info is Dictionary and info.has("core_towers"):
		r.core_tower_index = info["core_towers"].find(u)
	Game.world.add_child(r)
	r.global_position = Vector3(u.global_position.x, 0.0, u.global_position.z)
	ruins.append(r)


## Ruins `team` currently holds with a standing tower (teleport destinations).
func held_ruins(team: int) -> Array:
	return ruins.filter(func(r): return is_instance_valid(r) and r.holder == team and r.has_tower())


## The ruin closest to `p` within `max_dist`, or null.
func nearest_ruin(p: Vector3, max_dist: float, empty_only := false):
	var best = null
	var best_d := max_dist
	for r in ruins:
		if not is_instance_valid(r) or (empty_only and r.has_tower()):
			continue
		var d := Game.flat_dist(p, r.global_position)
		if d <= best_d:
			best_d = d
			best = r
	return best


## G: interact with what's nearest to `champ`: salvage, then a stored Power
## Cell where one works, then a ruin for gold, then a stored Signal Cell.
## Returns why not, or "" when it worked or started.
func interact(champ) -> String:
	if not champ.can_start_interaction():
		return "Cannot interact right now"
	if drop != null and is_instance_valid(drop):
		if Game.flat_dist(champ.global_position, drop.global_position) <= rules.drop_pickup_range + champ.radius:
			var why_drop: String = drop.why_cannot_pick_up(champ)
			if why_drop == "":
				drop.start_pickup(champ)
			return why_drop
	# Overload and cash are instant: a double press must not spend another cell
	# or the gold for a ruin.
	if Game.match_time < float(_cell_pause.get(champ.get_instance_id(), 0.0)):
		return ""
	var action := TeamCells.action_at(champ)
	if not action.is_empty():
		var why_cell := use_cell(champ, action)
		if why_cell == "" and action.action in ["cash", "overload"]:
			_cell_pause[champ.get_instance_id()] = Game.match_time + rules.cell_use_pause
		return why_cell
	var r = nearest_ruin(champ.global_position, rules.recapture_range + champ.radius)
	if r != null:
		var why: String = r.why_cannot_recapture(champ)
		if why == "":
			r.start_recapture(champ)
		return why
	if TeamCells.stored(champ.team, "power") > 0:
		return "Use a Power Cell at a ruin, an allied tower or your fountain"
	return "Nothing to interact with here"


# ------------------------------------------------------------ base teleport

## Base teleport is open at the start of the match (opening window), then off
## until the second Salvage drone pack spawns, then on for good.
func teleport_available() -> bool:
	return Game.match_time < rules.teleport_opening_window or second_pack_passed()


## Where `team` can teleport to: every Signal Cell beacon it has planted,
## plus (when the rules allow) the furthest standing allied tower on each lane
## and every ruin the team holds. Each is {"pos", "target", "label"}.
func teleport_destinations(team: int) -> Array:
	var out := []
	var fountain: Vector3 = Game.map_info[team]["fountain"]
	var seen := []
	for l in (Game.lanes if rules.teleport_to_towers else []):
		if l in seen:
			continue  # The Delta's side lane fills two slots.
		seen.append(l)
		var best = null
		var best_s := -INF
		for u in l.structures[team]:
			if is_instance_valid(u) and u.alive and u is Tower:
				var s: float = l.team_progress(team, u.global_position)
				if s > best_s:
					best_s = s
					best = u
		if best != null:
			out.append({"pos": _arrival_point(best.global_position, fountain), "target": best, "label": "%s tower" % l.name})
	for r in (held_ruins(team) if rules.teleport_to_ruins else []):
		out.append({"pos": _arrival_point(r.global_position, fountain), "target": r.tower, "label": "Ruin"})
	for b in team_beacons(team):
		out.append({"pos": _arrival_point(b.global_position, fountain), "target": b, "label": "Beacon"})
	return out


## Lands you just behind a tower (on your base's side), not inside it.
func _arrival_point(p: Vector3, fountain: Vector3) -> Vector3:
	var back := Vector3(fountain.x - p.x, 0.0, fountain.z - p.z).normalized()
	return Game.push_out_of_rocks(Game.clamp_to_map(p + back * 2.5), 0.5, fountain)


## The destination for `team` closest to `p`, or {} if there is none.
func nearest_destination(team: int, p: Vector3) -> Dictionary:
	var best := {}
	var best_d := INF
	for d in teleport_destinations(team):
		var dist := Game.flat_dist(p, d["pos"])
		if dist < best_d:
			best_d = dist
			best = d
	return best


## Why `champ` can't base-teleport now, or "".
func why_cannot_teleport(champ) -> String:
	if not teleport_available():
		if not drones_on:
			return "Base teleport opens at %s" % _open_clock()
		return "Base teleport opens when the second Salvage drone pack spawns"
	if not champ.at_fountain():
		return "Teleport only from inside your fountain"
	if teleport_destinations(champ.team).is_empty():
		return "No beacon to teleport to: plant a Signal Cell" if not (rules.teleport_to_towers or rules.teleport_to_ruins) else "No teleport destination"
	return ""


## Starts a base teleport to the destination nearest `p`. While it channels,
## an arrival marker that both teams can see shows where you'll land
## (TeleportMarker, drawn from the "teleport_start" effect event).
func start_teleport(champ, p: Vector3) -> String:
	var why := why_cannot_teleport(champ)
	if why != "":
		return why
	var dest := nearest_destination(champ.team, p)
	if not champ.start_channel(rules.teleport_channel, "Teleporting", _finish_teleport.bind(champ, dest["pos"], weakref(dest.target)),
			"base", dest["pos"]):
		return "Can't teleport right now"
	champ.base_teleport_anchor = weakref(dest.target)
	return ""


func _finish_teleport(champ, dest: Vector3, target: WeakRef) -> void:
	if not is_instance_valid(champ) or not champ.alive:
		return
	var anchor = target.get_ref()
	if not is_instance_valid(anchor) or anchor.is_queued_for_deletion() or not anchor.alive or anchor.team != champ.team:
		return
	Game.emit_fx("recall_depart", champ)
	champ.teleport_to(dest)
	champ._last_pos = dest
	champ.stop()
	Game.emit_fx("recall_done", champ)
	teleports_done += 1


# ------------------------------------------------------------- relay cells

## `killer` cleared a major camp at `p`: its team stores the cell. Nobody
## gets it if no team landed the last hit.
func store_cell(kind: String, killer, p: Vector3) -> void:
	if killer == null or not is_instance_valid(killer) or not Game.is_team(killer.team):
		return
	var team: int = killer.team
	var kept := Game.pool.store_cell(team, kind, _cell_earner(killer, p))
	if kept:
		Game.emit_fx("cell_stored", null, p, {"team": team, "cell": kind})
	cell_stored.emit(team, kind, TeamCells.stored(team, kind), kept)


## The Voyager a cell counts as earned by: the killer, a pet's owner, or the
## closest teammate when something else landed the last hit. A bot spends the
## cells it earned and leaves the rest to its team (BotAI._use_own_cell).
func _cell_earner(killer, p: Vector3):
	if killer.is_pet and is_instance_valid(killer.owner_champ):
		return killer.owner_champ
	if killer is Champion:
		return killer
	var best = null
	for u in Game.voyagers:
		if is_instance_valid(u) and u.alive and u.team == killer.team \
				and (best == null or Game.flat_dist(u.global_position, p) < Game.flat_dist(best.global_position, p)):
			best = u
	return best


## Spends a stored cell as `action` says (TeamCells.action_at). Returns why
## not, or "" when it worked or its channel started. A channel spends the
## cell when it ends, so a cancelled one costs nothing.
func use_cell(champ, action: Dictionary, own_only := false) -> String:
	if not champ.can_start_interaction():
		return "Cannot use a cell right now"
	# The Delta lesson's cell is for its ruin only.
	if is_instance_valid(lesson_ruin) and action.kind == "power" and action.target != lesson_ruin:
		return "Use this Power Cell at the marked ruin."
	match action.action:
		"rebuild":
			return "" if action.target.start_recapture(champ, true, own_only) else action.target.why_cannot_recapture(champ, true)
		"plant":
			return "" if champ.start_channel(rules.plant_channel, "Planting", _finish_plant.bind(champ, own_only)) else "Can't plant right now"
		"cash":
			if Game.pool.spend_cell(champ, "power", own_only):
				Game.pool.add(champ.team, rules.cell_cash_pool, "cell")
				cell_spent.emit(champ, "cash")
		"overload":
			if Game.pool.spend_cell(champ, "power", own_only):
				action.target.apply_overload(rules.overload_seconds, rules.overload_damage_mult, rules.overload_range_mult)
				cell_spent.emit(champ, "overload")
	return ""


func _finish_plant(champ, own_only := false) -> void:
	if not is_instance_valid(champ) or not champ.alive:
		return
	if not Game.pool.spend_cell(champ, "signal", own_only):
		cell_missed.emit(champ, "signal")
		return
	var b := SignalBeacon.new()
	b.configure(champ.team, rules)
	Game.world.add_child(b)
	b.global_position = Vector3(champ.global_position.x, 0.0, champ.global_position.z)
	beacons.append(b)
	b.tree_exiting.connect(func(): beacons.erase(b), CONNECT_ONE_SHOT)
	cell_spent.emit(champ, "plant")


## Beacons `team` has standing (base-teleport destinations).
func team_beacons(team: int) -> Array:
	return beacons.filter(func(b): return is_instance_valid(b) and b.alive and b.team == team)


# -------------------------------------------------------------- team buffs

const BUFF_DIR := "res://data/team_buffs/"


## Every TeamBuffData in data/team_buffs/, sorted by `order`.
static func load_buffs() -> Array:
	var out := []
	var dir := DirAccess.open(BUFF_DIR)
	if dir == null:
		return out
	for f in dir.get_files():
		var file := f.trim_suffix(".remap")
		if file.ends_with(".tres"):
			var res = load(BUFF_DIR + file)
			if res is TeamBuffData:
				out.append(res)
	out.sort_custom(func(a, b): return a.order < b.order)
	return out


func buff_by_id(id: String) -> TeamBuffData:
	for b in buffs:
		if b.id == id:
			return b
	return null


func calldowns_enabled() -> bool:
	return team_size == 5 and Game.map_id == MatchSetup.MAP_PRIME and Game.mode_rules().calldowns


func unlock_calldowns(team: int) -> void:
	if not calldowns_enabled() or not Game.is_team(team) or unlocked_teams[team]:
		return
	unlocked_teams[team] = true
	calldowns_unlocked.emit(team)
	Game.emit_fx("calldowns_unlocked", null, Vector3.ZERO, {"team": team})


func why_cannot_buff(champ, buff: TeamBuffData) -> String:
	if buff == null or not calldowns_enabled():
		return "Ordnance unavailable"
	var t: int = champ.team
	if not unlocked_teams[t]:
		return "Capture the enemy Jammer"
	if calldown_usage[t].has(buff.id):
		return "Used"
	if not champ.alive:
		return "Cannot call while dead"
	if Game.match_time < lockout_until[t]:
		return "Ordnance ready in %d s" % ceili(lockout_until[t] - Game.match_time)
	if not Game.pool.can_afford(champ, buff.cost):
		return "Not enough gold: %s costs %d (pool first, then yours)" % [buff.display_name, buff.cost]
	return ""


func activate_buff(champ, buff: TeamBuffData, point := Vector3.INF, lane_index := -1) -> String:
	var why := why_cannot_buff(champ, buff)
	if why != "":
		return why
	if buff.id in ["supply_pod", "rail_strike"]:
		if not point.is_finite() or not point.is_equal_approx(Game.clamp_to_map(point)):
			return "Pick a point on the map"
		if buff.id == "supply_pod" and Game.flat_dist(champ.global_position, point) > buff.cast_range:
			return "Supply Pod is out of range"
		if buff.id == "rail_strike" and (Game.vision == null or not Game.vision.point_seen(champ.team, Vector2(point.x, point.z))):
			return "Pick visible ground"
	elif buff.id == "siege_walker" and (lane_index < 0 or lane_index >= Game.lanes.size()):
		return "Pick a lane"
	if not Game.pool.pay(champ, buff.cost):
		return "Not enough gold"
	var t: int = champ.team
	lockout_until[t] = Game.match_time + rules.calldown_lockout
	var stats := {"time": Game.match_time}
	calldown_usage[t][buff.id] = stats
	var event := {"buff": buff, "team": t, "caller": champ, "level": champ.level,
		"point": point, "start": Game.match_time, "landed": false, "seen": {}, "stats": stats}
	match buff.id:
		"recon_satellite":
			event.point = Game.map_info[t].fountain
			event["end_point"] = Game.map_info[1 - t].fountain
			Game.emit_fx("calldown_recon", null, event.point, {"end_point": event.end_point, "duration": buff.sweep_seconds})
			if Game.vision != null:
				Game.vision.reveal_wards_until[t] = Game.match_time + buff.ward_reveal_seconds
		"supply_pod":
			Game.emit_fx("calldown_pod_fall", null, point, {"team": t, "radius": buff.radius, "duration": buff.warning})
		"rail_strike":
			Game.emit_fx("calldown_rail_warn", null, point, {"radius": buff.radius, "duration": buff.warning})
		"siege_walker":
			var lane = Game.lanes[lane_index]
			var pos: Vector3 = Game.map_info[t].minion_spawns[lane_index]
			for tower in lane.structures[t]:
				if is_instance_valid(tower) and tower is Tower and tower.alive:
					pos = tower.global_position
					break
			event.point = pos
			event["lane"] = lane
			Game.emit_fx("calldown_walker_drop", null, pos, {"duration": buff.warning, "team": t})
	calldown_events.append(event)
	Game.story.on_ordnance(Game.match_time, t, buff.id)
	buff_started.emit(t, buff, champ, event.point)
	return ""


func calldown_state(c) -> Dictionary:
	if not calldowns_enabled():
		return {}
	var t: int = c.team
	var rows := []
	var enemy_used := []
	for b in buffs:
		var why := why_cannot_buff(c, b)
		var state := "Ready"
		if not unlocked_teams[t]:
			state = "Locked"
		elif calldown_usage[t].has(b.id):
			state = "Used"
		elif lockout_until[t] > Game.match_time:
			state = "Lockout %d s" % ceili(lockout_until[t] - Game.match_time)
		rows.append({"id": b.id, "name": b.display_name, "color": b.color, "cost": b.cost,
			"state": state, "why": why, "range": b.cast_range, "radius": b.radius})
		if calldown_usage[1 - t].has(b.id):
			enemy_used.append(b.id)
	var events := []
	for e in calldown_events:
		var b: TeamBuffData = e.buff
		var data := {"id": b.id, "team": e.team, "pos": e.point, "start": e.start,
			"land_at": e.start + b.warning, "expires_at": e.start + b.warning + b.duration,
			"radius": b.radius, "landed": e.landed}
		if b.id == "recon_satellite":
			data["end_point"] = e.end_point
			data.expires_at = e.start + b.sweep_seconds
		elif b.id == "supply_pod":
			if e.team != t:
				if e.landed and (not is_instance_valid(e.pod) or not Game.can_see(t, e.pod)):
					continue
				if not e.landed and Game.vision != null and not Game.vision.point_seen(t, Vector2(e.point.x, e.point.z)):
					continue
			data["pod_id"] = int(e.pod.get_meta("net_id", e.pod.get_instance_id())) if e.has("pod") and is_instance_valid(e.pod) else 0
			data["hits_left"] = e.pod.hp if e.has("pod") and is_instance_valid(e.pod) else b.hits
		events.append(data)
	var marks := {}
	for u in scanned_until.keys():
		if not is_instance_valid(u):
			scanned_until.erase(u)
			continue
		if u.team == t and Game.match_time < scanned_until[u]:
			marks[int(u.get_meta("net_id", u.get_instance_id()))] = scanned_until[u]
	return {"scanned": marks, "rows": rows, "pool": Game.pool.available(t), "enemy": enemy_used, "events": events,
		"unlocked": unlocked_teams[t], "lockout": maxf(0, lockout_until[t] - Game.match_time)}


func walker_markers() -> Array:
	var markers := []
	for walker in deployed_walkers:
		if walker.alive:
			markers.append({"team": walker.team, "pos": walker.global_position})
	return markers


func _tick_calldowns(delta: float) -> void:
	for i in range(pod_heals.size() - 1, -1, -1):
		var h: Dictionary = pod_heals[i]
		if not is_instance_valid(h.target) or not h.target.alive:
			pod_heals.remove_at(i)
			continue
		var step := minf(delta, h.left)
		var before: float = h.target.hp
		h.target.heal(h.rate * step, h.caller)
		h.stats["heals"] = float(h.stats.get("heals", 0.0)) + maxf(0.0, h.target.hp - before)
		h.left -= step
		if h.left <= 0.0:
			pod_heals.remove_at(i)
	for i in range(calldown_events.size() - 1, -1, -1):
		var e: Dictionary = calldown_events[i]
		var b: TeamBuffData = e.buff
		var elapsed: float = Game.match_time - e.start
		if b.id == "recon_satellite":
			var line: Vector3 = e.end_point - e.point
			var progress := clampf(elapsed / b.sweep_seconds, 0.0, 1.0)
			for u in _team_champions(1 - e.team):
				var along: float = (u.global_position - e.point).dot(line) / maxf(line.length_squared(), 0.001)
				if u.alive and u.targetable and (not u.stealthed or Game.can_see(e.team, u)) and not e.seen.has(u) and clampf(along, 0.0, 1.0) <= progress:
					e.seen[u] = true
					u.reveal_to(e.team, b.reveal_seconds)
					Game.emit_fx("calldown_reveal_mark", u, u.global_position, {"duration": b.reveal_seconds})
					scanned_until[u] = Game.match_time + b.reveal_seconds
					e.stats["reveals"] = e.seen.size()
			if progress >= 1.0:
				calldown_events.remove_at(i)
			continue
		if elapsed < b.warning:
			continue
		if b.id == "siege_walker":
			var walker := SiegeWalker.new()
			walker.deploy(e.team, b, e.lane, e.stats)
			Game.world.add_child(walker)
			walker.global_position = e.point
			deployed_walkers.append(walker)
			walker.tree_exiting.connect(func(): deployed_walkers.erase(walker), CONNECT_ONE_SHOT)
			calldown_events.remove_at(i)
			continue
		if not e.landed:
			e.landed = true
			_calldown_impact(e)
		if elapsed >= b.warning + b.duration or (b.id == "supply_pod" and (not is_instance_valid(e.pod) or not e.pod.alive)):
			calldown_events.remove_at(i)
			continue
		if b.id == "supply_pod":
			for u in _team_champions(e.team):
				if u.alive and not e.seen.has(u) and Game.flat_dist(e.point, u.global_position) <= b.touch_range:
					e.seen[u] = true
					Game.emit_fx("calldown_pod_open", e.pod, e.point)
					var shield: float = b.shield + b.shield_per_level * e.level
					var old_shield: float = u.shield
					u.grant_shield(shield, b.shield_seconds, e.caller)
					pod_heals.append({"target": u, "caller": e.caller, "left": b.heal_seconds, "rate": u.max_hp * b.heal_fraction / b.heal_seconds, "stats": e.stats})
					u.apply_haste(b.haste, 0.0, b.haste_seconds)
					e.stats["shields"] = float(e.stats.get("shields", 0.0)) + maxf(0.0, u.shield - old_shield)
		else:
			for u in Game.units:
				if _strike_target(u, e) and Game.flat_dist(e.point, u.global_position) <= b.radius:
					u.apply_slow(b.slow, delta)


func _strike_target(u, e: Dictionary) -> bool:
	return is_instance_valid(u) and u.alive and u.targetable and u.team != e.team and not u.is_structure and not u is RelayBeast and (u.is_champion or u is Minion or u.is_monster)


func _calldown_impact(e: Dictionary) -> void:
	var b: TeamBuffData = e.buff
	var pod := b.id == "supply_pod"
	Game.emit_fx("calldown_pod_land" if pod else "calldown_rail_hit", null, e.point, {"radius": b.radius, "duration": b.duration, "team": e.team})
	if pod:
		var supply := SupplyPod.new()
		supply.setup_pod(e.team, b)
		Game.world.add_child(supply)
		supply.global_position = e.point
		e["pod"] = supply
	for u in Game.units.duplicate():
		# Rail Strike also hits enemy Bivouac domes (full damage, as every
		# other strike does); the Supply Pod's push never touches them.
		var dome: bool = not pod and u is ShelterDome and is_instance_valid(u) and u.alive and u.team != e.team
		if not (dome or _strike_target(u, e)) or Game.flat_dist(e.point, u.global_position) > b.radius + (u.radius if dome else 0.0):
			continue
		var damage: float = b.damage + b.damage_per_level * e.level
		if not pod and not u.is_champion and not dome:
			damage *= b.unit_fraction
		var was_source = Unit.pending_source
		Unit.pending_source = "reflect"
		var dealt: float = u.take_damage_as(b.display_name, damage, e.caller, Unit.DMG_ENERGY)
		Unit.pending_source = was_source
		e.stats["damage"] = float(e.stats.get("damage", 0.0)) + dealt
		if not u.alive:
			e.stats["kills"] = int(e.stats.get("kills", 0)) + 1
		elif pod:
			var away: Vector3 = (u.global_position - e.point).normalized()
			u.knock_to(Game.clamp_to_map(u.global_position + away * b.knockback), b.knockback_speed)


## Damage multiplier for structures hit by `source`'s team: the Leviathan
## siege and a held Reactor (ReactorRules.structure_damage_bonus).
func attacker_structure_mult(source) -> float:
	if source == null or not is_instance_valid(source):
		return 1.0
	var t = source.get("team")
	if t == null or not Game.is_team(int(t)):
		return 1.0
	var m := 1.0
	if siege_active(int(t)):
		m *= rules.siege_structure_damage_mult
	if reactor != null and reactor.holds(int(t)):
		m *= 1.0 + reactor.rules.structure_damage_bonus
	return m


## True while `team`'s Leviathan siege runs.
func siege_active(team: int) -> bool:
	return Game.is_team(team) and Game.match_time < siege_until[team]


## Called once per wave per team by the wave spawner: true (and one fewer
## left) if this wave spawns reinforced. Fills `mults` with the hp and damage
## multipliers.
func take_reinforced_wave(team: int, mults: Dictionary) -> bool:
	if siege_active(team):
		# Save finite wave boosts for after the siege.
		mults["hp"] = maxf(float(mults.get("hp", 1.0)), rules.siege_minion_hp_mult)
		mults["damage"] = maxf(float(mults.get("damage", 1.0)), rules.siege_minion_damage_mult)
		return true
	return reactor != null and reactor.take_wave(team, mults)


func _team_champions(t: int) -> Array:
	return Game.voyagers.filter(func(u): return is_instance_valid(u) and u.is_champion and u.team == t)


# -------------------------------------------------------------- Relay gate

func _tick_hauler() -> void:
	if Game.match_time >= allied_expires:
		if is_instance_valid(allied_hauler):
			allied_hauler.queue_free()
		allied_hauler = null
		allied_expires = INF


## Once unlocked, the Hauler takes the drone pack's slot: same pit, same
## timer (the next slot is scheduled when it is defeated).
func _spawn_hauler() -> void:
	hauler_spawns += 1
	hauler = SalvageHauler.new()
	hauler.configure_hauler(Game.match_time)
	hauler.home = _pit()
	hauler.died.connect(_hauler_taken)
	Game.world.add_child(hauler)
	hauler.global_position = hauler.home
	hauler_notice.emit("The Salvage Hauler has docked in the river")


func hauler_lane(team: int):
	var best = null
	var most := -1
	var rebuilt := held_ruins(1 - team)
	for lane in Game.lanes:
		var count := 0
		for tower in lane.structures[1 - team]:
			if is_instance_valid(tower) and tower is Tower and tower.alive:
				count += 1
		for ruin in rebuilt:
			if ruin.lane == lane:
				count += 1
		if count > most or (count == most and lane.name == "Middle"):
			most = count
			best = lane
	return best


func _hauler_taken(ship, killer) -> void:
	hauler = null
	drone_timer = rules.drones_respawn
	if not is_instance_valid(killer) or not Game.is_team(killer.team):
		return
	var t: int = killer.team
	for c in _team_champions(t):
		Game.award_gold(c, 150, false, "hauler")
		c.gain_xp(300)
	hauler_notice.emit(KillFeed.title_case("%s killed the Salvage Hauler") % Game.team_name(t))
	allied_hauler = AlliedHauler.new()
	allied_hauler.configure_ship(t, ship.max_hp * 0.75)
	allied_hauler.set_lane(hauler_lane(t))
	allied_hauler.died.connect(_allied_hauler_died)
	Game.world.add_child(allied_hauler)
	allied_hauler.global_position = Game.map_info[t].fountain
	allied_expires = Game.match_time + 120.0


func _allied_hauler_died(ship, killer) -> void:
	allied_hauler = null
	allied_expires = INF
	hauler_notice.emit("%s's Hauler was destroyed" % Game.team_name(ship.team))
	if is_instance_valid(killer) and killer.team == 1 - ship.team:
		var winners := _team_champions(killer.team)
		for i in winners.size():
			Game.award_gold(winners[i], floori(100.0 / winners.size()) + int(i < 100 % winners.size()), false, "hauler")


func _gate_pos() -> Vector3:
	return Game.map_info.get("pits", {}).get("relay", Vector3.ZERO)


func _build_relay_gate() -> void:
	_gate_label = Label3D.new()
	_gate_label.font_size = 64
	_gate_label.outline_size = 10
	_gate_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_gate_label.no_depth_test = true
	_gate_label.modulate = ThreeLaneMap.PIT_GLOW.lightened(0.3)
	Game.world.add_child(_gate_label)
	_gate_label.global_position = _gate_pos() + Vector3(0, 6.2, 0)


func _tick_relay_gate() -> void:
	if gate_state == "off":
		return
	_warn_gate()
	match gate_state:
		"closed":
			if Game.match_time >= GATE_FIRST_SPAWN:
				_form_creature()
		"fight":
			if is_instance_valid(beast):
				for fighter in beast._fighters():
					if Game.flat_dist(fighter.global_position, _gate_pos()) <= rules.gate_use_range + fighter.radius and not gate_entered[fighter.team].has(fighter):
						gate_entered[fighter.team].append(fighter)
			if Game.match_time >= gate_fight_ends_at:
				_end_fight(-1)
		"reforming":
			if Game.match_time >= gate_reform_at:
				_form_creature()
	if _gate_label != null:
		_gate_label.text = gate_status_text()


## The creature's next forming time, if it is on a known clock: reforming,
## or closed without drones (with drones the pack warning covers it).
func _warn_gate() -> void:
	if rules.objective_warning_seconds <= 0.0:
		return
	var at := -1.0
	if gate_state == "reforming":
		at = gate_reform_at
	elif gate_state == "closed":
		at = GATE_FIRST_SPAWN
	if at < 0.0 or at == _gate_warned_for or at - Game.match_time > rules.objective_warning_seconds:
		return
	_gate_warned_for = at
	if at > Game.match_time:
		objective_soon.emit("gate")


## Feed line for an objective_soon `kind`.
static func soon_notice(kind: String, seconds: float, team_count := 2) -> String:
	var s := int(round(seconds))
	match kind:
		"jammers":
			return "Jammers come online in %d s" % s
		"drones":
			return KillFeed.title_case("Salvage drones spawn %s in %d s: group up" % ["in the river" if team_count == 2 else "in the next pocket", s])
		"hauler":
			return "The Salvage Hauler docks in the river in %d s: group up" % s
		"gate":
			return "The Relay gate creature forms in %d s: group up" % s
	return ""


## Feed line when `w` wins a Relay gate fight (`ts.gate_wins` already counts it).
static func gate_won_notice(w: int, ts) -> String:
	var won := 0
	for n in ts.gate_wins:
		won += n
	var gold: int = ts.gate_win_gold(won)
	if gold > 0:
		return KillFeed.title_case("%s killed the Leviathan (+%d gold)") % [Game.team_name(w), gold]
	return KillFeed.title_case("%s killed the Leviathan") % Game.team_name(w)


static func drone_wave_notice(team_count: int) -> String:
	return "Salvage Drones Have Spawned in the River" if team_count == 2 else "Salvage Drones Have Spawned in the Next Pocket"


## Feed line when the Leviathan forms at the gate.
static func gate_ready_notice() -> String:
	return KillFeed.title_case("The Relay Leviathan has formed at the gate")


## Feed line when `who` starts the gate fight.
static func gate_engaged_notice(who) -> String:
	return KillFeed.title_case("%s engaged the Leviathan") % KillFeed.short_name(who.unit_name)


## Feed line when the gate fight times out with no winner.
static func gate_timeout_notice() -> String:
	return KillFeed.title_case("Nobody killed the Leviathan")


## Feed line when `t` starts the Leviathan siege.
static func siege_notice(t: int, r: TeamRules) -> String:
	return KillFeed.title_case("%s Leviathan siege: +%d%% structure damage (%d s)") % [
		Game.team_name(t), roundi((r.siege_structure_damage_mult - 1.0) * 100.0), int(r.siege_seconds)]


## One line for the label over the gate (and the HUD).
func gate_status_text() -> String:
	match gate_state:
		"closed":
			return "Relay Leviathan\nforms at 18:00"
		"ready":
			return "Relay Leviathan ready"
		"fight":
			return "Relay Leviathan: %d s" % ceili(gate_fight_ends_at - Game.match_time)
		"reforming":
			return "Relay gate\nreforms in %d s" % ceili(gate_reform_at - Game.match_time)
	return ""


func _form_creature() -> void:
	gate_state = "ready"
	gate_entered = [[], [], []]
	beast = RelayBeast.new()
	beast.configure_beast(rules)
	beast.home = _gate_pos()
	beast.engaged.connect(_on_beast_engaged)
	beast.died.connect(_on_beast_died)
	Game.world.add_child(beast)
	beast.global_position = beast.home
	Game.emit_fx("relay_gate_spawn", null, _gate_pos())
	gate_ready.emit()


func near_gate(champ) -> bool:
	if gate_state == "off":
		return false
	return not Game.in_arena(champ.global_position) and Game.flat_dist(champ.global_position, _gate_pos()) <= rules.gate_use_range + champ.radius


func _on_beast_engaged(attacker) -> void:
	var champ = _gate_actor(attacker)
	if not is_instance_valid(champ) or not Game.is_team(champ.team):
		return
	if gate_state == "ready":
		gate_state = "fight"
		gate_fight_ends_at = Game.match_time + rules.gate_fight_seconds
		gate_fight_started.emit(champ.team, champ)
	if champ.is_champion and not gate_entered[champ.team].has(champ):
		gate_entered[champ.team].append(champ)


func _on_beast_died(_b, killer) -> void:
	var winner := gate_winner(killer)
	beast = null
	_end_fight.call_deferred(winner)


## Resolve the Voyager participating through a summon, or the team unit itself.
static func _gate_actor(unit):
	if not is_instance_valid(unit):
		return null
	if unit.is_pet:
		return unit.get("owner_champ")
	if unit is Decoy:
		return unit.maker
	if unit is Minion:
		if is_instance_valid(unit.druid_claim_owner):
			return unit.druid_claim_owner
		if is_instance_valid(unit.druid_spawn_owner):
			return unit.druid_spawn_owner
	return unit


static func gate_winner(killer) -> int:
	var actor = _gate_actor(killer)
	return actor.team if is_instance_valid(actor) and Game.is_team(actor.team) else -1


## Gold each winner gets for the `nth` gate fight won this match (from 1).
func gate_win_gold(nth: int) -> int:
	return rules.gate_win_gold_each + rules.gate_win_gold_step * maxi(0, nth - 1)


## Award the winning team and schedule the next on-map fight.
func _end_fight(winner: int) -> void:
	if gate_state != "fight":
		return
	if beast != null and is_instance_valid(beast):
		beast.queue_free()
	beast = null
	if Game.is_team(winner):
		var won_before := 0
		for w in gate_wins:
			won_before += w
		gate_wins[winner] += 1
		for c in gate_entered[winner]:
			if is_instance_valid(c):
				Relics.award(c, rules.relic_pick_seconds)
		var gold := gate_win_gold(won_before + 1)
		if gold > 0:
			for u in _team_champions(winner):
				Game.award_gold(u, gold, false, "leviathan")
		Game.emit_fx("relay_gate_taken", null, _gate_pos(), {"team": winner})
		if rules.siege_from_win > 0 and won_before + 1 >= rules.siege_from_win:
			siege_until[winner] = Game.match_time + rules.siege_seconds
			siege_started.emit(winner)
	gate_state = "reforming"
	gate_reform_at = Game.match_time + rules.gate_reform_seconds
	gate_fight_ended.emit(winner)
