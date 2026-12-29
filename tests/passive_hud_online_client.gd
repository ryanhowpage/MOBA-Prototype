extends Node
## Online test: the passive counters on the player's own HUD (the P box in
## ui/champion_panel.gd) follow the server. Start a server first, then:
##   godot --headless --path . res://tests/first_pick_server.tscn -- --port=7777 --quick-draft --map=prime &
##   godot --headless --path . res://tests/passive_hud_online_client.tscn -- --port=7777 --champion=res://data/beepis.tres
## It joins like the main menu does, opens the real client scene, walks to
## the nearest enemy minion and auto-attacks for a while, sampling our puppet
## champion (the object the HUD draws) every frame. Then it checks what that
## Voyager's passive shows:
## - attack_count (Ballast, Rime, Rivet, Vesper, Tachyon): the pips
##   fill (attack_counter takes more than one value between 1 and count-1).
## - attack_stacks / flux (Coil, Magnetar): the stack count and its timer bar
##   (passive_stacks and passive_stack_left).
## - a passive with a cooldown that attacks set off: the cooldown shade
##   (passive_cooldown_left).
## Passives built by ability hits on enemy Voyagers (Magnetar's Flux,
## Quasar's Feed) learn Q and cast it at the nearest enemy Voyager instead.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0
var _net: DedicatedServer
var _pilot: DraftAutopilot
var _champion := "res://data/beepis.tres"
var _world: ClientWorld = null


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var port := DedicatedServer.DEFAULT_PORT
	var address := "127.0.0.1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--address="):
			address = a.get_slice("=", 1)
		elif a.begins_with("--champion="):
			_champion = a.get_slice("=", 1)
	get_tree().create_timer(210.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	_pilot = DraftAutopilot.new()
	_pilot.net = _net
	_pilot.champion = _champion
	add_child(_pilot)
	_net.rejected.connect(func(reason): _check(false, "server rejected us: " + reason))
	_check(_net.start_client(address, port) == OK, "client starts (%s:%d)" % [address, port])
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _nearest_enemy_minion(me):
	var best = null
	var best_d := INF
	for u in Game.units:
		if not is_instance_valid(u) or not u.alive or u.team == me.team or u.team == Game.TEAM_NEUTRAL:
			continue
		if u.is_champion or u.is_structure or u.is_ward or u.is_monster or u.is_pet:
			continue
		var d := Game.flat_dist(me.global_position, u.global_position)
		if d < best_d:
			best_d = d
			best = u
	return best


func _nearest_enemy_voyager(me):
	var best = null
	var best_d := INF
	for u in Game.units:
		if is_instance_valid(u) and u.alive and u.is_champion and u.team != me.team and u.visible:
			var d := Game.flat_dist(me.global_position, u.global_position)
			if d < best_d:
				best_d = d
				best = u
	return best


func _run() -> void:
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	_check(_net.my_champ_id != 0, "the server gave us a Voyager after the draft")
	if _net.my_champ_id == 0:
		_finish()
		return
	_world = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(_world)
	await _wait(1.0)
	var me: NetChampion = _world.player
	_check(me != null and me.puppet, "our Voyager is on screen as a puppet")
	if me == null:
		_finish()
		return
	var p: PassiveData = me.data.passive
	print("== %s: %s (trigger %s, effect %s, count %d)" % [me.unit_name, p.display_name, p.trigger, p.effect, p.count])
	_check(_world._hud != null and _world._hud.champ == me, "the HUD draws our own Voyager")

	if p.effect == "clock":
		AbilityFx.force = true
		me.order_level_ability("Q")
		for i in 400:
			await _wait(0.1)
			for clock in EpochClock.all_of(me):
				if clock.chimes >= 1 and clock.left > 0.0:
					_check(true, "the server sends the target clock, chimes and time to Epoch's client")
					_finish()
					return
			if i % 5 == 0 and me.alive:
				var target = _nearest_enemy_minion(me)
				if target != null:
					if Game.flat_dist(me.global_position, target.global_position) <= me.abilities.Q.cast_range - 1.0:
						me.cast("Q", target.global_position)
					else:
						me.order_move(target.global_position)
		_check(false, "the online client received and displayed a clock")
		_finish()
		return
	if p.effect == "residue":
		_check(me.ability_rank("R") == 1 and me.skill_points == 1, "free R rank and the initial point reach the client")
		me.order_level_ability("Q")
		await _wait(0.4)
		me.cast("Q", me.global_position)
		await _wait(1.0)
		_check(not me.zerus.fields.is_empty(), "Dust Bank reaches its owner on the real server")
		me.cast("R", me.global_position)
		await _wait(0.8)
		_check(me.zerus_form == "condensed" and me.abilities.Q.kind == "wick", "the server changes the puppet form and ability bar")
		_check(me.cooldowns.Q == 0.0 and me.inactive_cooldowns.Q > 0, "independent cooldowns reach the client")
		_finish()
		return
	if p.effect == "double_shot":
		me.order_level_ability("Q")
		var deadline := get_tree().create_timer(p.duration)
		while me.ability_rank("Q") == 0 and deadline.time_left > 0.0:
			await get_tree().process_frame
		_check(me.ability_rank("Q") > 0, "the server confirms Rail Spike is learned")
		_check(me.cast("Q", me.global_position + Vector3.RIGHT), "Rail Spike casts to arm Courier's Rhythm")
		# The reliable passive effect can arrive after the local cast prediction.
		deadline = get_tree().create_timer(p.duration)
		while float(me.get_meta("rhythm_until", 0.0)) <= Game.match_time and deadline.time_left > 0.0:
			await get_tree().process_frame
		_check(float(me.get_meta("rhythm_until", 0.0)) > Game.match_time, "the server shows Courier's Rhythm armed on our puppet")

	# Attack enemy minions for up to 110 s (bots keep playing around us). On
	# Relay Prime the walk from the fountain to the first wave takes about 55 s.
	var counters := {}
	var max_stacks := 0
	var max_stack_left := 0.0
	var max_pcd := 0.0
	var attacked := 0.0
	t = 0.0
	var order_t := 0.0
	var by_ability: bool = p.trigger == "flux" or p.effect == "feed_core"
	if by_ability:
		me.order_level_ability("Q")
		await _wait(0.5)
		_check(me.ability_rank("Q") >= 1, "Q learned for %s" % p.display_name)
	while t < (90.0 if by_ability else 110.0):
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		order_t -= dt
		if not me.alive:
			continue
		if by_ability:
			if order_t <= 0.0:
				order_t = 0.3
				var v = _nearest_enemy_voyager(me)
				if v != null:
					if Game.flat_dist(me.global_position, v.global_position) < 7.5:
						if me.cooldowns.get("Q", 1.0) <= 0.0 and me.cast("Q", v.global_position):
							attacked += 1.0
					else:
						me.order_move(v.global_position)
			max_stacks = maxi(max_stacks, me.passive_stacks)
			max_stack_left = maxf(max_stack_left, me.passive_stack_left)
			if max_stacks >= 2 and max_stack_left > 0.0:
				break
			continue
		if order_t <= 0.0:
			order_t = 0.4
			var foe = _nearest_enemy_minion(me)
			if foe != null:
				me.order_attack(foe)
				if me.in_attack_range(foe):
					attacked += 0.4
		counters[me.attack_counter] = true
		max_stacks = maxi(max_stacks, me.passive_stacks)
		max_stack_left = maxf(max_stack_left, me.passive_stack_left)
		max_pcd = maxf(max_pcd, me.passive_cooldown_left)
		var enough: bool = attacked > 12.0
		if p.trigger == "attack_count":
			enough = enough and counters.size() >= mini(p.count, 3)
		if enough:
			break
	print("   attacked ~%.0f s; counters seen %s, max stacks %d, max stack time %.1f, max passive cooldown %.1f"
		% [attacked, str(counters.keys()), max_stacks, max_stack_left, max_pcd])
	_check(attacked > 3.0 or (by_ability and max_stacks > 0), "we got into range (%s)" % ("Q casts on enemy Voyagers" if by_ability else "attacks on enemy minions"))
	if p.effect == "double_shot":
		_check(counters.size() == 1 and counters.has(0), "Courier's Rhythm has no attack-count pips")
	match p.trigger:
		"attack_count":
			if p.count > 1:
				var mid := counters.keys().filter(func(k): return k >= 1 and k < p.count)
				_check(mid.size() >= mini(p.count - 1, 2), "%s's attack pips fill online (attack_counter took %s)" % [p.display_name, str(mid)])
		"attack_stacks", "flux", "ability_hit":
			if p.trigger == "ability_hit" and p.effect != "feed_core":
				pass
			else:
				_check(max_stacks > 0, "%s's stack count shows online (up to %d)" % [p.display_name, max_stacks])
			if p.stack_duration > 0.0 and (p.trigger != "ability_hit" or p.effect == "feed_core"):
				_check(max_stack_left > 0.0, "%s's stack timer bar shows online (up to %.1f s)" % [p.display_name, max_stack_left])
	if p.cooldown > 0.0 and p.trigger in ["attack_count", "charged_attack", "attack_stacks"]:
		_check(max_pcd > 0.0, "%s's cooldown shade shows online (up to %.1f s)" % [p.display_name, max_pcd])
	_finish()
