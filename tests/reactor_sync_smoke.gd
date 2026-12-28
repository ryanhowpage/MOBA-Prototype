extends Node
## Headless round trip of private and spectator Reactor state, without sockets.
var failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, label: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		failures += 1


func _run() -> void:
	reparent(get_tree().root)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_team_size = 5
	Game.picked_champion = setup.blue_team[0]
	get_tree().change_scene_to_file("res://main.tscn")
	for i in 5:
		await get_tree().process_frame
	var server := DedicatedServer.new()
	var c: Champion = Game.player
	var ally: Champion
	var foe: Champion
	for u in Game.units:
		u.set_meta("net_id", u.get_instance_id())
		if u is Champion and u != c:
			if u.team == c.team:
				ally = u
			else:
				foe = u
	var id: int = c.get_meta("net_id")
	var aid: int = ally.get_meta("net_id")
	var eid: int = foe.get_meta("net_id")
	c.reactor_page = ReactorPage.empty_page()
	c.reactor_page.nodes.fast_recall = 1
	c.reactor_page.module = "bulkhead_seal"
	var st := ReactorPage.state(c)
	st.stats = {RelicData.ADAPTIVE: 15.0}
	st.bulkhead_seal = Game.match_time + 23.0
	st.unrelated = {"hidden": true}
	c.add_timed_stats("reactor_hot_barrel", {"attack_speed_pct": 0.2, "ability_haste": 11.0}, 6.0)
	c.add_timed_stats("bulkhead_seal", {"tenacity": 0.2}, 2.0)
	ally.add_timed_stats("signal_boost", {"ability_haste": 8.0}, 0.06)
	foe.add_timed_stats("belt_feed", {"attack_speed_pct": 0.3}, 4.0)
	var private := server._private_state(c)
	var watch := server._watch_state()
	_check(private.reactor_effects.has(aid) and not private.reactor_effects.has(eid)
			and watch.reactor_effects.has(eid), "team bonuses stay private and observers receive both teams")
	_check(not private.reactor_effects[id].has("unrelated") and not watch.has("module_ready_at"),
			"private effect metadata and cooldowns stay out of watch state")
	var client := ClientWorld.new()
	client.net = server
	var own := NetChampion.new()
	own.net = server
	own.apply_data(c.data, c.team)
	own.puppet = true
	own.reactor_page = c.reactor_page.duplicate(true)
	client.player = own
	client._units[id] = own
	var friend := Champion.new()
	friend.apply_data(ally.data, ally.team)
	friend.puppet = true
	friend.reactor_page = ally.reactor_page.duplicate(true)
	friend.recalculate_stats()
	client._units[aid] = friend
	own.set_meta("net_id", id)
	friend.set_meta("net_id", aid)
	Game.voyagers.append_array([own, friend])
	var prior_haste := friend.ability_haste
	friend.add_timed_stats("unrelated", {"armor": 5.0}, 15.0)
	client._apply_private(bytes_to_var(var_to_bytes(private)))
	_check(is_equal_approx(own.attack_damage, c.attack_damage) and is_equal_approx(own.attack_speed, c.attack_speed)
			and is_equal_approx(own.ability_haste, c.ability_haste) and is_equal_approx(own.tenacity, c.tenacity),
			"owner reconstructs stacks, attack speed, haste and tenacity")
	_check(is_equal_approx(friend.ability_haste, prior_haste + 8.0), "ally receives a short-lived aura")
	var panel := ChampionPanel.new()
	panel.champ = own
	_check(is_equal_approx(panel._module_time_left(), 23.0), "fresh HUD recovers cooldown without a cue")
	var old_until: float = private.reactor_effects[aid].timed.signal_boost.until
	ally.timed_stats.signal_boost.until += 0.5
	st.stats.clear()
	st.bulkhead_seal = 0.0
	c.timed_stats.erase("reactor_hot_barrel")
	c.timed_stats.erase("bulkhead_seal")
	c.recalculate_stats()
	_check(private.reactor_effects[id].stats.size() == 1 and private.reactor_effects[aid].timed.signal_boost.until == old_until,
			"new stacks and refreshed auras cannot mutate a prior delta baseline")
	# The server must not count the client's copies as Voyagers of its own.
	Game.voyagers.erase(own)
	Game.voyagers.erase(friend)
	var fresh := server._private_state(c)
	Game.voyagers.append_array([own, friend])
	client._apply_private(fresh)
	_check(is_equal_approx(friend.timed_stats.signal_boost.until, old_until + 0.5)
			and not own.timed_stats.has("bulkhead_seal") and ReactorPage.state(own).stats.is_empty()
			and is_equal_approx(own.attack_damage, c.attack_damage) and panel._module_time_left() == 0.0,
			"refresh, removal and cooldown reset reach the client")
	client.player = null
	client._on_watch(watch)
	_check(own.timed_stats.has("reactor_hot_barrel") and not ReactorPage.state(own).stats.is_empty(),
			"late spectator receives active bonuses")
	client._on_watch({"reactor_effects": {}})
	_check(friend.timed_stats.has("unrelated") and not friend.timed_stats.has("signal_boost")
			and not own.timed_stats.has("reactor_hot_barrel"),
			"empty spectator update clears old bonuses")
	Game.voyagers.erase(own)
	Game.voyagers.erase(friend)
	c.start_recall()
	var hud: Hud = Game.world._match_hud
	hud._process(0.0)
	_check(is_equal_approx(hud._recall.max_value, c.recall_left) and is_zero_approx(hud._recall.value),
			"Fast Recall HUD starts empty with the actual channel duration")
	client._apply_motion_flags(own, DedicatedServer.FLAG_RECALLING, 0)
	var fx := RecallFx.new()
	fx.champ = own
	_check(is_equal_approx(own.recall_left, Champion.recall_time() - 1.5)
			and is_equal_approx(c.recall_left, own.recall_left) and is_zero_approx(fx.progress()),
			"Fast Recall starts at zero for server and remote puppet")
	own.recall_left *= 0.5
	_check(is_equal_approx(fx.progress(), 0.5), "Fast Recall progress uses the adjusted channel")
	var map := Minimap.new()
	map.champ = own
	_check(map._show_reactor_mark(foe.team) and not map._show_reactor_mark(c.team), "player still sees enemy marks only")
	map.champ = null
	Game.spectating = true
	Game.spectate_team = c.team
	_check(map._show_reactor_mark(foe.team) and not map._show_reactor_mark(c.team), "spectator sees enemy Loud Engine only")
	Game.spectate_team = foe.team
	_check(map._show_reactor_mark(c.team) and not map._show_reactor_mark(foe.team), "switching spectator team reverses marks")
	Game.spectate_team = -1
	_check(not map._show_reactor_mark(c.team), "omniscient view does not duplicate marks")
	Game.spectating = false
	for node in [map, fx, panel, own, friend, client, server]:
		node.free()
	print("Reactor sync failures: ", failures)
	get_tree().quit(1 if failures else 0)
