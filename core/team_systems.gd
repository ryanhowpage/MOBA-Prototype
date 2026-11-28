class_name TeamSystems
extends Node
## The 5v5 team systems that live on the map: tower ruins (recapture with
## gold), Salvage drones (objective A) with their drop and the pool-item
## unlock, and the G key that interacts with whatever is close. Added by
## core/main.gd on the three-lane map only. Numbers come from
## data/team_rules.tres.

## A Salvage drone pack spawned; `count` is how many have spawned so far.
signal drones_spawned(count)
## A team picked up a pack's salvage.
signal drones_taken(team, packs)
## A team can now buy items with pool gold.
signal pool_items_unlocked(team)

var rules: TeamRules
var ruins: Array = []

## Salvage drones.
var drone_packs_spawned := 0
## Packs each team has taken.
var packs_taken := [0, 0]
var drones: Array = []
var drop: SalvageDrop = null
## Seconds until the next pack spawns; < 0 while a pack (or its drop) is up.
var drone_timer := 0.0
## Base teleports completed this match (for tests and stats).
var teleports_done := 0
## Match time at which each team's pool items unlock (INF until known).
var _unlock_at := [INF, INF]


func _ready() -> void:
	Game.unit_died.connect(_on_unit_died)
	drone_timer = rules.drones_first_spawn
	_unlock_at = [rules.unlock_fallback, rules.unlock_fallback]


func _process(delta: float) -> void:
	if Game.game_over:
		return
	if drone_timer >= 0.0:
		drone_timer -= delta
		if drone_timer <= 0.0:
			drone_timer = -1.0
			_spawn_drones()
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		if not Game.pool.items_unlocked[t] and Game.match_time >= _unlock_at[t]:
			Game.pool.items_unlocked[t] = true
			pool_items_unlocked.emit(t)


# ---------------------------------------------------------- Salvage drones

func _pit() -> Vector3:
	return Game.map_info.get("pits", {}).get("salvage", Vector3.ZERO)


func _spawn_drones() -> void:
	drone_packs_spawned += 1
	drones.clear()
	var centre := _pit()
	for i in rules.drone_count:
		var d := SalvageDrone.new()
		d.configure_drone(rules)
		var a := TAU * i / rules.drone_count
		d.home = centre + Vector3(cos(a), 0.0, sin(a)) * 2.6
		d.camp = self
		d.died.connect(_on_drone_died)
		Game.world.add_child(d)
		d.global_position = d.home
		d.face_point(centre)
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


func _on_drone_died(d, _killer) -> void:
	if drones_alive() > 0:
		# The next-to-last kill marks the final drone, which carries the reward.
		if drones_alive() == 1:
			for o in drones:
				if is_instance_valid(o) and o.alive:
					o.is_last = true
		return
	drop = SalvageDrop.new()
	drop.rules = rules
	drop.on_picked = _on_drop_picked
	drop.on_expired = _on_drop_expired
	Game.world.add_child(drop)
	drop.global_position = Vector3(d.global_position.x, 0.0, d.global_position.z)


func _on_drop_picked(champ) -> void:
	var t: int = champ.team
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == t:
			Game.award_gold(u, rules.drop_gold_each, false)
	Game.pool.add(t, rules.drop_gold_pool)
	packs_taken[t] += 1
	drones_taken.emit(t, packs_taken[t])
	if packs_taken[t] >= rules.packs_to_unlock and _unlock_at[t] > Game.match_time:
		_unlock_at[t] = Game.match_time
		var other := 1 - t
		_unlock_at[other] = minf(_unlock_at[other], Game.match_time + rules.unlock_delay)
	drop = null
	drone_timer = rules.drones_respawn


func _on_drop_expired() -> void:
	drop = null
	drone_timer = rules.drones_respawn


## Seconds until `team` can buy items with pool gold (0 once unlocked).
func pool_unlock_in(team: int) -> float:
	return maxf(0.0, _unlock_at[team] - Game.match_time)


func _on_unit_died(u, killer) -> void:
	if not (u is Tower):
		return
	var destroyer := Game.TEAM_RED if u.team == Game.TEAM_BLUE else Game.TEAM_BLUE
	if u.is_recaptured and u.ruin != null and is_instance_valid(u.ruin):
		u.ruin.on_tower_destroyed(destroyer)
		return
	var r := TowerRuin.new()
	r.rules = rules
	Game.world.add_child(r)
	r.global_position = Vector3(u.global_position.x, 0.0, u.global_position.z)
	ruins.append(r)


## Ruins `team` currently holds with a standing tower (teleport destinations).
func held_ruins(team: int) -> Array:
	return ruins.filter(func(r): return is_instance_valid(r) and r.holder == team and r.has_tower())


## The ruin closest to `p` within `max_dist`, or null.
func nearest_ruin(p: Vector3, max_dist: float):
	var best = null
	var best_d := max_dist
	for r in ruins:
		if not is_instance_valid(r):
			continue
		var d := Game.flat_dist(p, r.global_position)
		if d <= best_d:
			best_d = d
			best = r
	return best


## G: interact with what's nearest to `champ`. Returns a message for the HUD
## ("" when something started).
func interact(champ) -> String:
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
	return Game.match_time < rules.teleport_opening_window or drone_packs_spawned >= 2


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
			out.append({"pos": _arrival_point(best.global_position, fountain), "label": "%s tower" % l.name})
	for r in held_ruins(team):
		out.append({"pos": _arrival_point(r.global_position, fountain), "label": "Ruin"})
	return out


## Lands you just behind a tower (on your base's side), not inside it.
func _arrival_point(p: Vector3, fountain: Vector3) -> Vector3:
	var back := Vector3(fountain.x - p.x, 0.0, fountain.z - p.z).normalized()
	return Game.clamp_to_map(p + back * 2.5)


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
		return "Base teleport opens when the second Salvage drone pack spawns"
	if not champ.at_fountain():
		return "Teleport only from inside your fountain"
	if teleport_destinations(champ.team).is_empty():
		return "No teleport destination"
	return ""


## Starts a base teleport to the destination nearest `p`. While it channels,
## an arrival marker that both teams can see shows where you'll land.
func start_teleport(champ, p: Vector3) -> String:
	var why := why_cannot_teleport(champ)
	if why != "":
		return why
	var dest := nearest_destination(champ.team, p)
	var marker := TeleportMarker.new()
	marker.champ = champ
	marker.team_color = Game.team_color(champ.team)
	if not champ.start_channel(rules.teleport_channel, "Teleporting", _finish_teleport.bind(champ, dest["pos"], marker)):
		marker.free()
		return "Can't teleport right now"
	Game.world.add_child(marker)
	marker.global_position = dest["pos"]
	return ""


func _finish_teleport(champ, dest: Vector3, marker) -> void:
	if is_instance_valid(marker):
		marker.queue_free()
	if not is_instance_valid(champ) or not champ.alive:
		return
	champ.global_position = dest
	champ._last_pos = dest
	champ.stop()
	teleports_done += 1
