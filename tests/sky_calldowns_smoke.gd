extends Node
## Every "from the sky" ability on the roster, cast in the same frame on a
## real 5v5 Relay Prime match, with both teams' Ordnance calldowns on top:
## Payload (Laser Designator, Paint x3, Danger Close), Capcom (Drop Crate,
## Resupply), Bivouac (Inflate), Summit (Rockfall, Peak Drop), Drogue (Pod
## Spike, Drop), Corona (Coronal Drop, Supernova), Keel (Anchor Drop), Wane
## (Starfall Step), Kessler (Kessler Syndrome), Tachyon (Lead Shot), plus
## Supply Pod and Rail Strike. Then the same landings inside an enemy dome.
## Checks that nobody is left in the air, stuck in a dash or off the map,
## that every strike and crate resolves and frees itself, and that everyone
## can walk afterwards. Script errors show up in the log (run_tests.py fails
## on them through the exit code of the checks below only).

var _failures := 0
const BLUE := ["payload", "capcom", "bivouac", "summit", "drogue"]
const RED := ["corona", "keel", "wane", "kessler", "tachyon"]


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	AbilityFx.force = true
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(game_seconds: float) -> void:
	await get_tree().create_timer(game_seconds, true, false, true).timeout


func _data(id: String) -> ChampionData:
	return load("res://data/%s.tres" % id)


func _champ(id: String) -> Champion:
	for u in Game.units:
		if u.is_champion and u.data != null and u.data.resource_path.get_file().get_basename() == id:
			return u
	return null


func _put(c, p: Vector3) -> void:
	c.global_position = Game.clamp_to_map(p)
	c._last_pos = c.global_position
	c.stop()


func _ready_up(c: Champion) -> void:
	c.gain_xp(1.0e7)
	for k in c.ability_order:
		var a: AbilityData = c.abilities.get(k)
		c.ranks[k] = 3 if k == "R" else 5
		c._refresh_ability(k)
	for k in c.cooldowns:
		c.cooldowns[k] = 0.0
	c.max_hp = 60000.0
	c.hp = 60000.0
	c.mana = 99999.0
	c.max_mana = 99999.0


func _refresh(c: Champion) -> void:
	for k in c.cooldowns:
		c.cooldowns[k] = 0.0
	if c.get("charges") != null:
		for k in c.abilities:
			var a: AbilityData = c.abilities[k]
			if a.charges > 1:
				c.charges[k] = a.charges
	c.mana = 99999.0
	if c.alive:
		c.hp = c.max_hp


func _start_match() -> void:
	var blue := BLUE.map(_data)
	var red := RED.map(_data)
	Game.picked_champion = blue[0]
	Game.picked_team_size = 5
	Game.picked_map = ""
	Game.picked_bot_champions = [[null] + blue.slice(1), red, []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)


func _cast(id: String, key: String, p: Vector3) -> bool:
	var c := _champ(id)
	if c == null:
		_check(false, "%s is in the match" % id)
		return false
	var ok := c.cast(key, p)
	print("  cast %s %s (%s) -> %s" % [id, key, c.abilities[key].display_name if c.abilities.has(key) else "?", ok])
	return ok


func _settle_checks(label: String) -> void:
	var strikes := 0
	for n in Game.world.get_children():
		if n is DelayedStrike and not n.is_queued_for_deletion():
			strikes += 1
	_check(strikes == 0, "%s: every strike landed and freed itself (%d left)" % [label, strikes])
	var falling := 0
	for p in Pickup.live.values():
		if is_instance_valid(p) and not p.is_landed():
			falling += 1
	_check(falling == 0, "%s: no crate is stuck falling (%d)" % [label, falling])
	for u in Game.units:
		if not (is_instance_valid(u) and u.is_champion):
			continue
		var id: String = u.data.resource_path.get_file().get_basename()
		var pos: Vector3 = u.global_position
		_check(pos.is_finite() and is_finite(u.hp) and is_finite(u.shield), "%s: %s has finite position/hp/shield" % [label, id])
		if not u.alive:
			continue
		_check(absf(pos.y) < 0.3, "%s: %s is back on the ground (y %.2f)" % [label, id, pos.y])
		_check(not u.dashing and not u.knocked, "%s: %s is not stuck dashing/knocked" % [label, id])
		_check(Game.flat_dist(pos, Game.clamp_to_map(pos)) < 0.05, "%s: %s is inside the map" % [label, id])


func _walk_check(label: String) -> void:
	var start := {}
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.alive:
			start[u] = u.global_position
			u.order_move(u.global_position + Vector3(3.0, 0.0, 0.0) * (1.0 if u.team == Game.TEAM_BLUE else -1.0))
	await _wait(1.5)
	for u in start:
		if is_instance_valid(u) and u.alive and not u.is_stunned() and not u.is_rooted():
			var id: String = u.data.resource_path.get_file().get_basename()
			_check(Game.flat_dist(u.global_position, start[u]) > 0.5, "%s: %s can walk afterwards" % [label, id])


func _run() -> void:
	await _start_match()
	_check(Game.team_systems != null and Game.team_systems.calldowns_enabled(), "5v5 Relay Prime with Ordnance on")
	for id in BLUE + RED:
		var c := _champ(id)
		_check(c != null, "%s is in the match" % id)
		if c != null:
			_ready_up(c)
	var mid: Vector3 = (Game.map_info[0].fountain + Game.map_info[1].fountain) * 0.5
	mid.y = 0.0
	var P := Game.clamp_to_map(mid + Vector3(-4.0, 0.0, 0.0))  # blue cluster
	var T := Game.clamp_to_map(mid + Vector3(4.0, 0.0, 0.0))   # red cluster
	print("mid %s  P %s  T %s" % [mid, P, T])

	for round_i in 3:
		var label := "round %d" % (round_i + 1)
		print("\n== %s: everything from the sky at once" % label)
		var k := 0
		for id in BLUE:
			_put(_champ(id), P + Vector3(0.0, 0.0, (k - 2) * 0.8))
			k += 1
		k = 0
		for id in RED:
			_put(_champ(id), T + Vector3(0.0, 0.0, (k - 2) * 0.8))
			k += 1
		for id in BLUE + RED:
			_refresh(_champ(id))
		await _frames(2)
		var ts = Game.team_systems
		ts.unlock_calldowns(Game.TEAM_BLUE)
		ts.unlock_calldowns(Game.TEAM_RED)
		ts.calldown_usage = [{}, {}, {}]
		ts.lockout_until = [0.0, 0.0, 0.0]
		Game.pool.gold[Game.TEAM_BLUE] = 50000
		Game.pool.gold[Game.TEAM_RED] = 50000

		# Round 2: an enemy (red) dome sits right where blue lands.
		if round_i == 1:
			var biv := _champ("bivouac")
			var shell := ShelterDome.new()
			shell.configure(Game.TEAM_RED, 5.0, 5000.0, 5.0)
			shell.ability = biv.abilities.R
			shell.maker = _champ("corona")
			Game.world.add_child(shell)
			shell.global_position = T

		# Same frame: blue on T, red on P.
		_cast("bivouac", "R", P)          # Inflate over the blue cluster
		_cast("payload", "Q", T)
		_cast("payload", "Q", T + Vector3(0.5, 0, 0))
		_cast("payload", "Q", T + Vector3(-0.5, 0, 0))
		_cast("payload", "W", T)
		_cast("payload", "R", T)
		_cast("capcom", "Q", P)           # crate inside the dome
		_cast("capcom", "R", P)
		_cast("summit", "Q", T)
		_cast("summit", "R", T)
		_cast("drogue", "Q", T)
		_cast("drogue", "R", T)
		_cast("corona", "W", P)
		_cast("corona", "R", P)
		_cast("keel", "E", P)
		_cast("wane", "E", P)
		_cast("kessler", "R", P)
		_cast("tachyon", "Q", P)
		var why_pod: String = ts.activate_buff(_champ("capcom"), ts.buff_by_id("supply_pod"), P)
		var why_rail: String = ts.activate_buff(_champ("keel"), ts.buff_by_id("rail_strike"), P)
		print("  supply pod: '%s'  rail strike: '%s'" % [why_pod, why_rail])
		# Laser Designator: Payload's 3rd attack on a red Voyager.
		var pay := _champ("payload")
		var tgt := _champ("corona")
		for i in 3:
			pay._release_attack(tgt)
		await _wait(0.4)
		if round_i == 2:
			# Round 3: casters and targets die while everything is in the air,
			# and every dome is popped (knockback on whoever is inside).
			print("  round 3: killing casters/targets mid-flight, popping domes")
			for id in ["payload", "capcom", "corona", "wane"]:
				var u := _champ(id)
				u.take_damage(1.0e7, null, Unit.DMG_TRUE)
			for s in ShelterDome.active.duplicate():
				if is_instance_valid(s) and s.alive:
					s.take_damage(1.0e7, null, Unit.DMG_TRUE)
		# Mid-air recasts/abilities while things are falling.
		_cast("capcom", "Q", P + Vector3(0, 0, 1.0))
		_cast("bivouac", "W", P)
		await _wait(6.0)
		_settle_checks(label)
		await _walk_check(label)
		await _wait(3.0)
		var domes := 0
		for s in ShelterDome.active:
			if is_instance_valid(s) and s.alive:
				domes += 1
		_check(domes == 0, "%s: every dome deflated (%d left)" % [label, domes])
		await _wait(0.5)
