extends Node
## Headless Relay Prime calldown regression scenarios.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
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


func _start_match() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)


## Jumps the match clock forward (buff timers run on match time).
func _skip(seconds: float) -> void:
	Game.match_time += seconds
	await _frames(2)


func _put(c, p: Vector3) -> void:
	c.global_position = p
	c._last_pos = p
	c.stop()


func _run() -> void:
	await _start_match()
	var ts: TeamSystems = Game.team_systems
	var me: Champion = Game.player
	var pool: TeamPool = Game.pool
	var t := me.team
	var recon := ts.buff_by_id("recon_satellite")
	var rail := ts.buff_by_id("rail_strike")
	var pod := ts.buff_by_id("supply_pod")
	var walker := ts.buff_by_id("siege_walker")
	var foe = ts._team_champions(1 - t)[0]
	_check(ts.buffs.size() == 4 and ts.why_cannot_buff(me, recon) == "Capture the enemy Jammer", "locked until Jammer capture")
	ts.unlock_calldowns(t)
	ts.unlock_calldowns(t)
	_check(not ts.unlocked_teams[1 - t], "unlock is team-specific")
	me.gold = 150
	pool.gold[t] = 200
	_check(ts.activate_buff(me, recon) == "" and pool.gold[t] == 0 and me.gold == 50, "pool pays first, then caller")
	_check(ts.why_cannot_buff(me, recon) == "Used", "each Ordnance once per team")
	_check(ts.why_cannot_buff(me, rail).begins_with("Ordnance ready in"), "shared lockout")
	var hidden = ts._team_champions(1 - t)[1]
	hidden.targetable = false
	_check(not ts._strike_target(hidden, {"team": t}), "Ordnance skips untargetable Voyagers")
	await _skip(recon.sweep_seconds)
	_check(not ts.scanned_until.has(hidden), "Recon Satellite skips untargetable Voyagers")
	hidden.targetable = true
	_check(foe.is_revealed_to(t) and Game.vision.reveal_wards_until[t] > Game.match_time, "recon reveals Voyagers and wards")
	await _skip(ts.rules.calldown_lockout)
	_check(not foe.is_revealed_to(t) and Game.vision.reveal_wards_until[t] > Game.match_time, "Voyager scan expires before ward reveal")
	me.gold = 2000
	var controller := PlayerController.new()
	controller.champ = me
	Game.team_systems = null
	controller.start_team_buff(1)
	_check(controller.aimed_calldown == -1, "offline Ordnance input ignores modes without TeamSystems")
	Game.team_systems = ts
	controller.teleport_picking = true
	controller.start_team_buff(1)
	_check(not controller.teleport_picking, "ground targeting replaces Teleport pick")
	ts.lockout_until[t] = Game.match_time + 1
	controller._process(0.0)
	_check(controller.aimed_calldown == -1, "shared lockout cancels ground targeting")
	ts.lockout_until[t] = Game.match_time
	controller.start_team_buff(1)
	me.alive = false
	controller._process(0.0)
	me.alive = true
	_check(controller.aimed_calldown == -1, "death cancels ground targeting")
	controller.start_team_buff(1)
	Game.game_over = true
	controller._process(0.0)
	Game.game_over = false
	_check(controller.aimed_calldown == -1, "match end cancels ground targeting")
	controller.start_team_buff(1)
	_check(controller.aimed_calldown == 1, "pod targeting opens")
	controller._try_ground_calldown(me.global_position + Vector3.RIGHT * 40.0)
	_check(controller.aimed_calldown == 1 and me.gold == 2000, "rejected placement keeps the cursor and gold")
	controller.cancel_calldown()
	_check(controller.aimed_calldown == -1 and me.gold == 2000 and not ts.calldown_usage[t].has(pod.id), "cancel targeting preserves gold and use")
	controller.free()
	var center := me.global_position + Vector3.RIGHT
	# Teammates now walk out of the fountain (no early base teleport): keep
	# them clear of the pod so only we collect it.
	for a in ts._team_champions(t):
		if a != me:
			_put(a, me.global_position + Vector3(30, 0, -30))
	_check(ts.activate_buff(me, pod, Vector3.INF) != "" and me.gold == 2000, "missing ground target costs nothing")
	_check(ts.activate_buff(me, pod, center) == "", "place a pod")
	_check(not ts.calldown_state(foe).events.any(func(row): return row.id == pod.id), "hidden pod warning omitted from enemy state")
	_check(ts.calldown_state(me).events.any(func(row): return row.id == pod.id), "own pod warning included")
	me.hp = me.max_hp * 0.5
	await _skip(pod.warning)
	var e: Dictionary = ts.calldown_events.back()
	_check(e.landed and e.seen.has(me), "allied Voyager collects landed pod")
	var granted: float = e.stats.shields
	var before_heal := me.hp
	await _frames()
	_check(me.hp > before_heal and e.stats.get("heals", 0.0) > 0, "pod restores missing health over time")
	_check(e.stats.shields == granted, "shield granted once per ally")
	var box = e.pod
	Game.vision.rebuild()
	_check(not Game.can_see(foe.team, box) and not ts.calldown_state(foe).events.any(func(row): return row.id == pod.id), "fogged landed pod is absent from enemy private state")
	var server := DedicatedServer.new()
	server._peers[2] = {"champ": foe}
	box.set_meta("net_id", 10001)
	_check(is_equal_approx(server._describe(box).get("life", -1.0), box.life), "pod spawn carries its remaining life")
	server._build_tick_view()
	_check(not server._team_view[foe.team].has(box), "server omits the hidden 3D pod from enemy snapshots")
	for effect in ["calldown_pod_fall", "calldown_pod_land", "calldown_pod_open", "calldown_pod_end", "calldown_walker_step"]:
		server._new_fx_events.append(FxDirector.describe(effect, null, center, {"team": t}))
	var visible_fx := server._effects_for(2, foe.team, server._collect_effects())
	_check(visible_fx.is_empty(), "enemy receives no hidden warning, impact or activity")
	server.free()
	box.take_damage(100, foe)
	_check(box.hp == pod.hits, "pod ignores ability damage")
	var ward_kills: int = foe.stats.wards_destroyed
	Unit.pending_source = "double_shot"
	box.take_damage(1, foe)
	_check(box.hp == pod.hits - 1, "follow-up basic shot counts once")
	Unit.pending_source = "attack"
	for hit in pod.hits - 1:
		box.take_damage(1, foe)
	Unit.pending_source = null
	_check(not box.alive, "five attacks destroy supply pod")
	_check(foe.stats.wards_destroyed == ward_kills and not foe.is_revealed_to(t), "pod destruction awards no ward stat or reveal")
	await _skip(ts.rules.calldown_lockout)
	var target_tower = Game.lanes[1].structures[1 - t][0]
	var strike_pos: Vector3 = target_tower.global_position
	_put(me, strike_pos)
	_put(foe, strike_pos)
	await _frames(3)
	Game.vision.rebuild()
	foe.shield = 0.0
	foe.hp = 1
	var tower_hp: float = target_tower.hp
	# An enemy Bivouac dome whose edge overlaps the strike: Rail Strike hits it.
	var shell := ShelterDome.new()
	shell.configure(foe.team, 5.0, 5000.0, 30.0)
	shell.ability = AbilityData.new()
	Game.world.add_child(shell)
	shell.global_position = strike_pos + Vector3(8.0, 0.0, 0.0)
	_check(ts.activate_buff(me, rail, strike_pos) == "", "rail accepts visible ground")
	var state := ts.calldown_state(foe)
	_check(not state.events.is_empty() and state.events.back().id == rail.id, "enemy sees rail warning")
	await _skip(rail.warning)
	_check(not foe.alive, "rail can kill")
	_check(target_tower.hp == tower_hp, "rail leaves the tower at its impact point unharmed")
	var rail_dmg: float = rail.damage + rail.damage_per_level * me.level
	_check(is_instance_valid(shell) and is_equal_approx(shell.max_hp - shell.hp, rail_dmg), "rail hits an enemy Bivouac dome it overlaps for full damage (%.0f of %.0f)" % [shell.max_hp - shell.hp if is_instance_valid(shell) else -1.0, rail_dmg])
	if is_instance_valid(shell):
		shell.queue_free()
	await _skip(ts.rules.calldown_lockout + 12.0 * 60.0)
	var pc: PlayerController = get_tree().root.find_children("*", "PlayerController", true, false)[0]
	var minimap: Minimap = pc.hud._minimap
	var click := InputEventMouseButton.new()
	click.pressed = true
	click.position = minimap.to_map(Game.lanes[1].team_point(t, Game.lanes[1].length() * 0.5))
	pc.start_team_buff(3)
	click.button_index = MOUSE_BUTTON_RIGHT
	minimap._gui_input(click)
	_check(not pc.hud._buffs.choosing_lane and not ts.calldown_usage[t].has(walker.id) and not minimap.is_busy(), "minimap right click cancels without steering")
	pc.start_team_buff(3)
	click.button_index = MOUSE_BUTTON_LEFT
	minimap._gui_input(click)
	_check(ts.calldown_usage[t].has(walker.id), "minimap left click deploys walker in middle lane")
	_check(not Game.units.any(func(u): return u is SiegeWalker), "walker waits for dropship")
	await _skip(walker.warning)
	var ships := Game.units.filter(func(u): return u is SiegeWalker)
	_check(ships.size() == 1 and ships[0].lane == Game.lanes[1] and ships[0].max_hp == walker.health + maxi(0, floori(Game.match_time / 60) - walker.scaling_minute) * walker.health_per_minute, "walker lane and early health")
	if not ships.is_empty():
		var ship: SiegeWalker = ships[0]
		_check(not DedicatedServer._buff_state(foe).has("walkers"), "walker motion is independent of the Ordnance strip")
		var markers: Array = ts.walker_markers()
		_check(markers.size() == 1 and markers[0].pos == ship.global_position, "enemy minimap receives a position without needing a walker puppet")
		var tower = Game.lanes[1].structures[1 - t][0]
		_check(ship._attack_damage_against(tower) == walker.damage and ship._attack_damage_against(me) == walker.damage * walker.champion_fraction, "walker damage by target")
		var killers: Array = ts._team_champions(1 - t).filter(func(u): return u.alive)
		if not killers.is_empty():
			for u in killers:
				_put(u, ship.global_position)
			# Sample after independent minion quest rewards and before the walker's died signal.
			var totals := {"before": 0}
			Game.unit_died.connect(func(_victim, _killer):
				for ally in killers:
					totals.before += ally.gold
			, CONNECT_ONE_SHOT)
			ship.die(killers[0])
			var after_gold := 0
			for u in killers:
				after_gold += u.gold
			_check(after_gold - totals.before == walker.bounty, "walker bounty split among nearby Voyagers")
	var opposing: Champion = ts._team_champions(1 - t).filter(func(u): return u.alive)[0]
	ts.unlock_calldowns(opposing.team)
	opposing.gold = recon.cost
	var vision = Game.vision
	Game.vision = null
	var result := ts.activate_buff(opposing, recon)
	Game.vision = vision
	_check(result == "", "recon tolerates a missing vision service")
	await _bot_cases(ts, me)
	for i in 4:
		_check(InputMap.action_get_events("team_buff_%d" % (i + 1)).is_empty(), "unbound Ordnance %d" % i)

func _bot_cases(ts: TeamSystems, me: Champion) -> void:
	var bot := BotAI.new()
	bot.champ = me
	var t := me.team
	var foes: Array = ts._team_champions(1 - t).filter(func(u): return u.alive)
	var allies: Array = ts._team_champions(t)
	var p: Vector3 = Game.lanes[1].team_point(t, Game.lanes[1].length() * 0.5)
	for u in allies:
		_put(u, p)
		u.hp = u.max_hp * 0.4
	for u in foes:
		_put(u, p + Vector3.RIGHT * 3.0)
		u.apply_root(10.0)
	await _frames(3)
	Game.vision.rebuild()
	bot.enemy = foes[0]
	ts.calldown_usage[t].clear()
	Game.pool.gold[t] = 3000
	for id in ["supply_pod", "rail_strike", "recon_satellite", "siege_walker"]:
		ts.lockout_until[t] = 0
		if id == "recon_satellite":
			ts.drone_timer = 1
		if id == "siege_walker":
			bot.enemy = null
		_check(bot._try_team_buff() and ts.calldown_usage[t].has(id), "bot chooses " + id)
	bot.free()
