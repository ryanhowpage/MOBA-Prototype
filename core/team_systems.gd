class_name TeamSystems
extends Node
## The 5v5 team systems that live on the map: tower ruins (recapture with
## gold), Salvage drones (objective A) with their drop and the pool-item
## unlock, and the G key that interacts with whatever is close. Added by
## core/main.gd on the three-lane map only. Numbers come from
## data/team_rules.tres.

## A Salvage drone pack spawned; `count` is how many have spawned so far.
signal koi_captured(team: int)
signal drones_spawned(count)
## A team picked up a pack's salvage.
signal drones_taken(team, packs)
## A team can now buy items with pool gold.
signal pool_items_unlocked(team)
## `champ` started team buff `buff` (TeamBuffData) for `team`.
signal buff_started(team, buff, champ)
## `team`'s buff ran out.
signal buff_ended(team, buff)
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
## `team` won a late Relay gate fight and starts the Leviathan siege.
signal siege_started(team)

var rules: TeamRules
var ruins: Array = []
## Relay cells on the map (on the ground or carried).
var cells: Array = []
## Planted Signal Cell beacons.
var beacons: Array = []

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

## Team buffs (data/team_buffs/), in HUD / F5..F8 order.
var buffs: Array = []
## Per team: the running TeamBuffData, or null.
var active_buff: Array = [null, null, null]
## Per team: match time the running buff ends.
var buff_ends_at := [0.0, 0.0, 0.0]
## Per team: buff id -> match time it can be bought again.
var buff_ready_at: Array = [{}, {}, {}]
## Per team: reinforced waves still to spawn (Reinforced Wave).
var reinforced_waves := [0, 0, 0]

## Relay gate (objective B): "closed" until 18:00,
## then "ready" (creature formed), "fight" (90 s) and "reforming" (3 min).
## "off" for good on modes without the gate (ModeRules.relay_gate).
var gate_state := "closed"
## The team that started the running fight (-1 when none).
var gate_starting_team := -1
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
signal calldowns_unlocked(team: int)

# TODO: Replace this signal-only hook with the paired Team Calldowns implementation.
func unlock_calldowns(team: int) -> void:
	calldowns_unlocked.emit(team)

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
				Game.award_gold(champ, Jammer.RULES.capture_gold_each, false)
			hauler_notice.emit("%s captured the enemy Jammer" % Game.team_name(team))
			print("Jammer captured: team=%d time=%.2f" % [team, Game.match_time])
		j.update_visual()

func _ready() -> void:
	if jammers_enabled:
		_spawn_jammers()
	Game.picked_match_setup.erase("jammer_spot")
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
		if active_buff[t] != null and Game.match_time >= buff_ends_at[t]:
			_end_buff(t)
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
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == t:
			Game.award_gold(u, reward[0], false)
	Game.pool.add(t, reward[1])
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


## G: interact with what's nearest to `champ`. Returns a message for the HUD
## ("" when something started).
func interact_notice(champ) -> String:
	var power: bool = is_instance_valid(champ.carried_cell) and champ.carried_cell.kind == "power"
	var result := interact(champ)
	if result == "" and power and champ.carried_cell == null:
		return "Power Cell cashed in for team gold" if champ.at_fountain() else "Allied tower overloaded"
	return result


func interact(champ) -> String:
	if not champ.can_start_interaction():
		return "Cannot interact right now"
	if champ.carried_cell != null and is_instance_valid(champ.carried_cell):
		return use_cell(champ)
	var cell = nearest_cell(champ.global_position, rules.cell_pickup_range + champ.radius, champ.team)
	if cell != null:
		if not champ.start_channel(rules.cell_pickup_channel, "Picking up", _finish_cell_pickup.bind(champ, cell)):
			return "Can't pick it up right now"
		return ""
	if drop != null and is_instance_valid(drop):
		if Game.flat_dist(champ.global_position, drop.global_position) <= rules.drop_pickup_range + champ.radius:
			var why_drop: String = drop.why_cannot_pick_up(champ)
			if why_drop == "":
				drop.start_pickup(champ)
			return why_drop
	var r = nearest_ruin(champ.global_position, rules.recapture_range + champ.radius)
	if r != null:
		var why: String = r.why_cannot_recapture(champ)
		if why == "":
			r.start_recapture(champ)
		return why
	return "Nothing to interact with here"


# ------------------------------------------------------------ base teleport

## Base teleport is open at the start of the match (opening window), then off
## until the second Salvage drone pack spawns, then on for good.
func teleport_available() -> bool:
	return Game.match_time < rules.teleport_opening_window or second_pack_passed()


## Where `team` can teleport to: the furthest standing allied tower on each
## lane, and every ruin the team holds. Each is {"pos", "label"}.
func teleport_destinations(team: int) -> Array:
	var out := []
	var fountain: Vector3 = Game.map_info[team]["fountain"]
	for l in Game.lanes:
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
	for r in held_ruins(team):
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
	if champ.carried_cell != null:
		return "Can't teleport while carrying a relay cell"
	if teleport_destinations(champ.team).is_empty():
		return "No teleport destination"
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

## A major camp was cleared: its cell drops at `p`.
func spawn_cell(kind: String, p: Vector3) -> RelayCell:
	var c := RelayCell.new()
	c.kind = kind
	c.rules = rules
	Game.world.add_child(c)
	c.global_position = p
	cells.append(c)
	return c


## The cell lying on the ground closest to `p` within `max_dist`, or null.
func nearest_cell(p: Vector3, max_dist: float, viewer := -1):
	var best = null
	var best_d := max_dist
	for c in cells:
		if not is_instance_valid(c) or c.is_queued_for_deletion() or c.carrier != null:
			continue
		if viewer >= 0 and Game.vision != null and not Game.vision.point_seen(viewer, Vector2(c.global_position.x, c.global_position.z)):
			continue
		var d := Game.flat_dist(p, c.global_position)
		if d <= best_d:
			best_d = d
			best = c
	return best


func _finish_cell_pickup(champ, cell) -> void:
	if not is_instance_valid(cell) or cell.carrier != null or not champ.alive or champ.carried_cell != null:
		return
	cell.carry(champ)


## G while carrying: use the cell where you stand. Returns "" on success.
func use_cell(champ) -> String:
	if not champ.can_start_interaction():
		return "Cannot use a cell right now"
	var cell = champ.carried_cell
	if cell.kind == "signal":
		if not champ.start_channel(rules.plant_channel, "Planting", _finish_plant.bind(champ, cell)):
			return "Can't plant right now"
		return ""
	# Power Cell.
	if champ.at_fountain():
		Game.pool.add(champ.team, rules.cell_cash_pool)
		cell.consume()
		return ""
	var r = nearest_ruin(champ.global_position, rules.cell_use_range + champ.radius, true)
	if r != null:
		return "" if r.start_recapture(champ, cell) else r.why_cannot_recapture(champ, true)
	var t = _allied_tower_near(champ)
	if t != null:
		t.apply_overload(rules.overload_seconds, rules.overload_damage_mult, rules.overload_range_mult)
		cell.consume()
		return ""
	return "Use a Power Cell at a ruin, an allied tower or your fountain"


func _allied_tower_near(champ):
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u is Tower and u.team == champ.team:
			if Game.flat_dist(u.global_position, champ.global_position) <= rules.cell_use_range + u.radius + champ.radius:
				return u
	return null


func _finish_plant(champ, cell) -> void:
	if not is_instance_valid(cell) or cell.carrier != champ:
		return
	var b := SignalBeacon.new()
	b.configure(champ.team, rules)
	Game.world.add_child(b)
	b.global_position = Vector3(champ.global_position.x, 0.0, champ.global_position.z)
	beacons.append(b)
	b.tree_exiting.connect(func(): beacons.erase(b), CONNECT_ONE_SHOT)
	cell.consume()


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


## Seconds left on `team`'s running buff (0 if none).
func buff_time_left(team: int) -> float:
	if active_buff[team] == null:
		return 0.0
	return maxf(0.0, buff_ends_at[team] - Game.match_time)


## Seconds until `team` may buy `buff` again after it last ran (0 if ready).
func buff_cooldown_left(team: int, buff: TeamBuffData) -> float:
	return maxf(0.0, float(buff_ready_at[team].get(buff.id, 0.0)) - Game.match_time)


## Why `champ` can't start `buff` now, or "".
func why_cannot_buff(champ, buff: TeamBuffData) -> String:
	if buff == null:
		return "No such buff"
	if not champ.alive:
		return "Can't start a team buff while dead"
	var t: int = champ.team
	if active_buff[t] != null:
		return "%s is already running (one team buff at a time)" % active_buff[t].display_name
	var cd := buff_cooldown_left(t, buff)
	if cd > 0.0:
		return "%s is on cooldown (%d s)" % [buff.display_name, ceili(cd)]
	if not Game.pool.can_afford(champ, rules.buff_cost):
		return "Not enough gold: %s costs %d (pool first, then yours)" % [buff.display_name, rules.buff_cost]
	return ""


## Pays for and starts `buff` for `champ`'s team. Returns "" on success,
## otherwise why not (nothing is paid).
func activate_buff(champ, buff: TeamBuffData) -> String:
	var why := why_cannot_buff(champ, buff)
	if why != "":
		return why
	if not Game.pool.pay(champ, rules.buff_cost):
		return "Not enough gold"
	var t: int = champ.team
	active_buff[t] = buff
	buff_ends_at[t] = Game.match_time + buff.duration
	match buff.effect:
		"stats":
			for c in _team_champions(t):
				c.buff_stats = buff.stats.duplicate()
				c.recalculate_stats()
		"lattice":
			for c in _team_champions(t):
				if c.alive:
					var amt: float = buff.shield_base + buff.shield_per_level * (c.level - 1)
					c.grant_shield(amt, buff.duration)
		"sweep":
			if Game.vision != null:
				Game.vision.reveal_all_until[t] = Game.match_time + buff.reveal_seconds
				Game.vision.reveal_wards_until[t] = Game.match_time + buff.ward_reveal_seconds
		"wave":
			reinforced_waves[t] = buff.waves
	buff_started.emit(t, buff, champ)
	return ""


func _end_buff(t: int) -> void:
	var buff: TeamBuffData = active_buff[t]
	active_buff[t] = null
	buff_ready_at[t][buff.id] = Game.match_time + rules.buff_cooldown
	if buff.effect == "stats":
		for c in _team_champions(t):
			c.buff_stats = {}
			c.recalculate_stats()
	if buff.effect == "wave":
		reinforced_waves[t] = 0
	buff_ended.emit(t, buff)


## Damage multiplier for `team`'s towers and recaptured ruins (Shield Lattice).
func structure_damage_mult(team: int) -> float:
	if not Game.is_team(team):
		return 1.0
	var b = active_buff[team]
	if b != null and b.effect == "lattice":
		return b.structure_damage_taken
	return 1.0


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
	return _take_wave_boost(team, mults)


func _take_wave_boost(team: int, mults: Dictionary) -> bool:
	var b = active_buff[team]
	if reinforced_waves[team] <= 0 or b == null or b.effect != "wave":
		# A reactor capture (The Delta) empowers waves too.
		return reactor != null and reactor.take_wave(team, mults)
	reinforced_waves[team] -= 1
	mults["hp"] = b.minion_hp_mult
	mults["damage"] = b.minion_damage_mult
	return true


func _team_champions(t: int) -> Array:
	return Game.units.filter(func(u): return is_instance_valid(u) and u.is_champion and u.team == t)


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
		Game.award_gold(c, 150, false)
		c.gain_xp(300)
	hauler_notice.emit("%s defeated the Salvage Hauler" % Game.team_name(t))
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
			Game.award_gold(winners[i], floori(100.0 / winners.size()) + int(i < 100 % winners.size()), false)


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
			return "Salvage drones spawn %s in %d s: group up" % ["in the river" if team_count == 2 else "in the next pocket", s]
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
		return "%s won the Relay gate fight: relics for everyone who fought, +%d gold each" % [Game.team_name(w), gold]
	return "%s won the Relay gate fight: relics for everyone who fought" % Game.team_name(w)


## Feed line when `t` starts the Leviathan siege.
static func siege_notice(t: int, r: TeamRules) -> String:
	return "%s won the Leviathan siege: stronger waves and +%d%% structure damage for %d s" % [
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
	gate_starting_team = -1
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
		gate_starting_team = champ.team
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
				Game.award_gold(u, gold, false)
		Game.emit_fx("relay_gate_taken", null, _gate_pos(), {"team": winner})
		if rules.siege_from_win > 0 and won_before + 1 >= rules.siege_from_win:
			siege_until[winner] = Game.match_time + rules.siege_seconds
			siege_started.emit(winner)
	gate_state = "reforming"
	gate_reform_at = Game.match_time + rules.gate_reform_seconds
	gate_starting_team = -1
	gate_fight_ended.emit(winner)
