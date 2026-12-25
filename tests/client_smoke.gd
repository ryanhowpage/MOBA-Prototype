extends Node
## Smoke test for the online game client (net/client.tscn). Start a server
## first, then run one or more of these (each is a separate player):
##   godot --headless --path . res://net/server.tscn -- --port=7777 --quick-draft &
##   godot --headless --path . res://tests/client_smoke.tscn -- --port=7777 --champion=res://data/beepis.tres
## Options: --address=<server>  --port=N  --champion=res://data/x.tres  --stay=SECONDS
##   --fx  build ability and recall effects even headless (they're checked too)
##   --sound  play sound even headless, and check our cast makes our Voyager's
##            own sound and Voyagers' attacks are heard (from server events)
## It joins like the main menu does, opens the real client scene and plays a
## little through the same objects the mouse and keyboard use (NetChampion
## orders, the shop): it checks the HUD and puppets appear, a move order moves
## us, a skill point and a cast reach the server, an item can be bought at the
## fountain, a Plasma Ampoule bought there and drunk outside after a cast
## syncs its stack, restore and cooldown, moving an item between slots syncs,
## shots from the server are drawn (with a window, so are the ability
## effects), every champion is listed, and B recalls us to the fountain (with
## the recall animation, from the server's state and events, given effects);
## on a 5v5 server, T then a click base-teleports us from the fountain.
## It takes Sprint Jets and Barrier Pulse in the draft and checks it plays
## with them, that F reaches the server, and that everyone's spells arrive.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

signal frame_presented

var _sound := false
var _sounds: Array = []
var _failures := 0
var _net: DedicatedServer
var _pilot: DraftAutopilot
var _champion := "res://data/flashpoint.tres"
var _stay := 0.0
var _world: ClientWorld = null
var _effects_seen := 0
## Ability effects drawn from the server's events (only with a display).
var _fx_drawn := 0
## Effect roots, kept to read their names later (names are set after adding).
var _fx_nodes: Array = []
## Teleport landing markers drawn (5v5: bots' base teleports).
var _teleport_markers := 0
const SPELLS := ["sprint_jets", "barrier_pulse"]


func _process(_delta: float) -> void:
	frame_presented.emit()


func _ready() -> void:
	process_priority = 100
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
		elif a.begins_with("--stay="):
			_stay = a.get_slice("=", 1).to_float()
		elif a == "--fx":
			AbilityFx.force = true
		elif a == "--sound":
			_sound = true
			Audio.enabled = true
			Audio.cull_distance = INF
			Audio.played.connect(func(snd: String) -> void: _sounds.append(snd))
	# Never hang a test run: give up after two minutes (plus any --stay).
	get_tree().create_timer(120.0 + _stay).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	_net = DedicatedServer.instance(get_tree())
	_net.draft_received.connect(_pick_test_page)
	_pilot = DraftAutopilot.new()
	var pilot := _pilot
	pilot.net = _net
	pilot.champion = _champion
	pilot.spells = SPELLS
	add_child(pilot)
	_net.rejected.connect(func(reason): _check(false, "server rejected us: " + reason))
	_net.effects_received.connect(func(fx): _effects_seen += fx.size())
	get_tree().node_added.connect(func(n: Node) -> void:
		if n.is_in_group("ability_fx"):
			_fx_drawn += 1
			_fx_nodes.append(n)
			if n is TeleportMarker:
				_teleport_markers += 1)
	_check(_net.start_client(address, port) == OK, "client starts (%s:%d)" % [address, port])
	_run()


## A fallback pick can have Spell Battery on its Recommended page. Draft
## zero points explicitly so Barrier Pulse always uses its base cooldown.
func _pick_test_page(state: Dictionary) -> void:
	if state.is_empty():
		return
	_net.draft_received.disconnect(_pick_test_page)
	_net.send_reactor_page(ReactorPage.empty_page())


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _finish() -> void:
	print("\nALL PASSED: 0 failure(s)" if _failures == 0 else "\n%d FAILURE(S)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _run() -> void:
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	_check(not _net.lobby.is_empty(), "the server sent its lobby (team size %s)" % _net.lobby.get("team_size"))
	_check(_net.my_champ_id != 0, "the server gave us a Voyager after the draft")
	if _net.my_champ_id == 0:
		_finish()
		return

	_world = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(_world)
	await _wait(1.0)
	var me: NetChampion = _world.player
	_check(me != null and is_instance_valid(me), "our Voyager is on screen")
	if me == null:
		_finish()
		return
	_check(me.reactor_page == ReactorPage.empty_page(), "the server kept our zero-point Reactor page")
	_check(me.data.resource_path == _pilot.locked, "it is the Voyager we picked (%s)" % me.unit_name)
	_check(Game.player == me and me.puppet, "it is the player and a puppet (the server simulates)")
	_check(_world._hud != null and Game.camera != null, "HUD and camera are up")
	var towers := 0
	var cores := 0
	var allies := 0
	for u in Game.units:
		if u is Tower:
			towers += 1
		elif u is CoreStructure:
			cores += 1
		elif u.is_champion and u.team == me.team:
			allies += 1
	_check(towers >= 4 and cores == int(_net.lobby.get("team_count", 2)), "structures come from the server (%d towers, %d cores)" % [towers, cores])
	_check(allies == int(_net.lobby.get("team_size", 1)), "our whole team is drawn (%d)" % allies)
	if me.data.pet != null:
		# A pet Voyager (Goobler): its pet arrives as a puppet tied to us.
		await get_tree().create_timer(1.0).timeout
		var pet = me.get("pet")
		_check(pet != null and is_instance_valid(pet) and pet is Pet and pet.puppet and pet.owner_champ == me and pet.visible,
			"our pet is drawn and follows us (%s)" % (pet.unit_name if pet != null else "none"))
	_check(me.gold > 0 and me.max_mana >= 0.0, "private state applied (gold %d)" % me.gold)

	# Shop at the fountain, through the same call the shop panel makes.
	# (If a bot played this slot before us, it may have spent the gold and the
	# first skill point already; then sell an item and cast a learned ability.)
	var item := _cheapest_buyable(me)
	if item != null:
		var gold_before := me.gold
		me.order_buy(item.id)
		await _wait(0.6)
		_check(me.inventory.has_item(item.id) and me.gold < gold_before,
			"bought %s at the fountain (gold %d -> %d)" % [item.display_name, gold_before, me.gold])
	else:
		var slot := -1
		for i in Inventory.ITEM_SLOTS:
			if me.inventory.get_slot(i) != null:
				slot = i
		var gold_before := me.gold
		_check(slot >= 0 and me.order_sell(slot), "nothing affordable, so sell an item instead")
		await _wait(0.6)
		_check(me.gold > gold_before, "selling at the fountain pays us (gold %d -> %d)" % [gold_before, me.gold])

	var key := ""
	var aim := me.global_position + Vector3(4.0, 0.0, 0.0)
	for k in me.ability_order:
		# Skip abilities that can't go off at an empty spot (Gather needs
		# Accretor's debris, Tow Cable needs an ally in range, and so on) or
		# that are held to charge, so the cast below can go through. The draft
		# gives this test a random Voyager.
		if not _castable_here(me, k, aim):
			continue
		if me.can_level_ability(k):
			key = k
			break
	if key != "":
		var rank := me.ability_rank(key)
		me.order_level_ability(key)
		await _wait(0.5)
		_check(me.ability_rank(key) == rank + 1, "learning %s reached the server (rank %d)" % [key, me.ability_rank(key)])
	else:
		for k in me.ability_order:
			if me.ability_rank(k) > 0 and _castable_here(me, k, aim):
				key = k
		_check(key != "", "an ability that can go off here is learned (by us or the bot before us)")
	if key != "":
		await _wait(0.2)
		_check(me.can_cast(key), "%s is ready to cast (mana %.0f)" % [key, me.mana])
		me.cast(key, aim)
		# Shown at once, before any answer could come back from the server.
		_check(me.cooldowns.get(key, 0.0) > 0.0, "casting %s starts its cooldown on screen at once" % key)
		await _wait(0.5)
		_check(me.cooldowns.get(key, 0.0) > 0.0, "casting %s put it on cooldown (%.1f s)" % [key, me.cooldowns.get(key, 0.0)])
		if _sound:
			var own := "champions/%s_%s" % [Audio.voice_id(me), key.to_lower()]
			var t2 := 0.0
			while not _sounds.has(own) and t2 < 3.0:
				await _wait(0.25)
				t2 += 0.25
			_check(_sounds.has(own), "our %s makes our Voyager's own sound online (%s)" % [key, own])
			await _wait(1.0)
			_check(_sounds.count(own) == 1, "it plays once, not again when the server's echo arrives (%d)" % _sounds.count(own))

	# Utility spells chosen in the draft; F (Barrier Pulse) goes to the server.
	await _wait(0.5)
	_check(Spells.ids_of(me.spells) == SPELLS, "we play the spells we drafted (%s)" % [Spells.ids_of(me.spells)])
	_check(me.use_spell(1, me.global_position), "Barrier Pulse is sent")
	await _wait(0.6)
	_check(me.spell_cooldown(1) > 200.0, "the server started its cooldown (%.0f s)" % me.spell_cooldown(1))
	var with_spells := 0
	for u in Game.units:
		if u.is_champion and u.spells.size() == 2:
			with_spells += 1
	_check(with_spells == int(_net.lobby.get("team_count", 2)) * int(_net.lobby.get("team_size", 1)), "every Voyager's spells arrive for the scoreboard (%d)" % with_spells)

	# Consumables: buy a Plasma Ampoule at the fountain (if a bot playing this
	# seat before us left the gold). It is drunk later, away from the fountain.
	var vial := Shop.get_item("plasma_ampoule")
	var held := me.inventory.consumable_count(vial.id)
	if held < vial.max_stack and me.gold >= vial.cost:
		me.order_buy(vial.id)
		await _wait(0.6)
		_check(me.inventory.consumable_count(vial.id) == held + 1, "bought a Plasma Ampoule: stack %d -> %d" % [held, me.inventory.consumable_count(vial.id)])
		held = me.inventory.consumable_count(vial.id)

	# G at the fountain: the server answers why nothing happened.
	var notices := []
	_net.notice_received.connect(func(text, _c): notices.append(text))
	me.order_interact()
	await _wait(0.5)
	_check(not notices.is_empty(), "G reaches the server and it answers (\"%s\")" % (notices[0] if notices.size() > 0 else ""))

	# Walk toward the middle, steering every frame like a held right-click.
	var start := me.global_position
	var dest := Vector3(0.0, 0.0, start.z)
	for i in 60:
		me.order_move(dest)
		await get_tree().process_frame
	await _wait(1.5)
	var moved := Game.flat_dist(start, me.global_position)
	_check(moved > 3.0, "move orders move us (%.1f units)" % moved)

	# Right-click a far enemy: we start walking to it at once on screen
	# (predicted), not a round trip later. Stop before we get there.
	var far_foe = null
	for u in Game.units:
		if is_instance_valid(u) and u is Tower and u.team != me.team and u.alive:
			if far_foe == null or Game.flat_dist(me.global_position, u.global_position) \
					< Game.flat_dist(me.global_position, far_foe.global_position):
				far_foe = u
	if far_foe != null and not me.in_attack_range(far_foe):
		me.order_attack(far_foe)
		var chase := me.can_predict_chase()
		var before := me.global_position
		await get_tree().process_frame
		await get_tree().process_frame
		_check(chase and Game.flat_dist(before, me.global_position) > 0.0,
			"an attack order on a far enemy starts walking at once (predicted)")
		me.stop()
		await _wait(0.3)
	else:
		print("SKIP  no enemy tower out of range to test the predicted chase")

	# Out of the fountain: cast again to spend mana, drink the ampoule and
	# watch the server's answer come back in our private state.
	if held > 0 and key != "":
		var waited := 0.0
		while me.at_fountain() and waited < 4.0:
			me.order_move(dest)
			await _wait(0.2)
			waited += 0.2
		# Our champion is predicted a round trip ahead of the server: walk on
		# a little so the server has us out of the fountain too.
		me.order_move(dest)
		await _wait(0.5)
		waited = 0.0
		# Wait out the whole cooldown: Astronaut's Q is over 15 s.
		var wait_cap := maxf(8.0, me.cooldowns.get(key, 0.0) + 1.0)
		# The puppet counts cooldowns down between snapshots. Wait for the server
		# to clear the first cast before testing the mana cost of a fresh cast.
		while waited < wait_cap and (not me.can_cast(key) or _server_cooldown(key) > 0.0):
			await _wait(0.2)
			waited += 0.2
		# A dash toward the old aim can put us back inside the fountain.
		aim = me.global_position + me.spawn_point.direction_to(me.global_position) * 4.0
		_check(_server_cooldown(key) == 0.0, "the server finished the first %s cooldown" % key)
		_check(me.cast(key, aim), "the second %s cast is sent" % key)
		await _wait(0.5)
		var mana_before := me.mana
		_check(not me.at_fountain() and me.mana < me.max_mana, "out of the fountain with mana spent (%.0f / %.0f)" % [me.mana, me.max_mana])
		_check(me.order_use_consumable(vial.id), "drinking a Plasma Ampoule is sent to the server")
		await _wait(1.0)
		_check(me.inventory.consumable_count(vial.id) == held - 1, "the stack drops to %d" % me.inventory.consumable_count(vial.id))
		_check(me.inventory.restore_left(vial.id) > 0.0 and me.inventory.active_cooldown(vial) > 0.0,
			"its restore (%.1f s) and cooldown (%.1f s) arrive from the server" % [me.inventory.restore_left(vial.id), me.inventory.active_cooldown(vial)])
		_check(me.mana > mana_before, "mana climbs (%.0f -> %.0f)" % [mana_before, me.mana])
	else:
		print("SKIP  no Plasma Ampoule or ability to test with (a bot spent the gold)")

	# Drag an item to another slot: the swap goes to the server and comes back.
	var from_slot := -1
	var to_slot := -1
	for i in Inventory.ITEM_SLOTS:
		if me.inventory.get_slot(i) != null and from_slot < 0:
			from_slot = i
		elif me.inventory.get_slot(i) == null:
			to_slot = i
	if from_slot >= 0 and to_slot >= 0:
		var moving: ItemData = me.inventory.get_slot(from_slot)
		var n := me.inventory.count_at(from_slot)
		_check(me.order_swap_slots(from_slot, to_slot), "moving %s from slot %d to %d is sent" % [moving.display_name, from_slot + 1, to_slot + 1])
		await _wait(0.6)
		_check(me.inventory.get_slot(to_slot) == moving and me.inventory.get_slot(from_slot) == null and me.inventory.count_at(to_slot) == n,
			"the server moved it (slot %d now holds %s)" % [to_slot + 1, me.inventory.get_slot(to_slot).display_name if me.inventory.get_slot(to_slot) else "nothing"])
	else:
		print("SKIP  no item and free slot to test moving")

	# Minion waves start after 5 s: wait for their shots.
	t = 0.0
	while _effects_seen == 0 and t < 25.0:
		await _wait(0.5)
		t += 0.5
	var drawn := 0
	for n in _world.get_children():
		if n is Projectile or n is Skillshot or n is AreaEffect or n is FieldEffect:
			drawn += 1
	_check(_effects_seen > 0, "shots and zones arrive from the server (%d so far, %d on screen)" % [_effects_seen, drawn])
	if AbilityFx.enabled():
		_check(_fx_drawn > 0, "the cast and spell effects are drawn from the server's events (%d)" % _fx_drawn)
	var minions := 0
	for u in Game.units:
		if u is Minion:
			minions += 1
	_check(minions > 0, "minions are drawn (%d)" % minions)

	# Smoothness: follow a walking minion frame by frame at 60 fps. Its speed
	# on screen should stay even (snapshots are interpolated), not lurch each
	# time a packet lands.
	# Take the minion farthest from mid: it is still walking, not stopped
	# where the waves meet (slower Voyagers reach this step later).
	var walker = null
	for u in Game.units:
		if u is Minion and u.alive and is_instance_valid(u):
			if walker == null or absf(u.global_position.x) > absf(walker.global_position.x):
				walker = u
	if walker != null:
		var fps_before := Engine.max_fps
		Engine.max_fps = 60
		var steps: Array[float] = []
		var last: Vector3 = walker.global_position
		var last_usec := Time.get_ticks_usec()
		for i in 90:
			await frame_presented
			if not is_instance_valid(walker):
				break
			var now := Time.get_ticks_usec()
			var dt := (now - last_usec) / 1000000.0
			if dt > 0.0:
				steps.append(Game.flat_dist(last, walker.global_position) / dt)
			last = walker.global_position
			last_usec = now
		Engine.max_fps = fps_before
		# Measure only while it walks: drop the first step (no motion yet) and
		# stop where it halts (reached the wave fight), which isn't a lurch.
		var walking: Array[float] = []
		for i in range(1, steps.size()):
			if steps[i] < 0.3 and i + 2 < steps.size() and steps[i + 1] < 0.3 and steps[i + 2] < 0.3:
				break
			walking.append(steps[i])
		# Still in the slow-down: trim the last few steps before the halt.
		if walking.size() < steps.size() - 1:
			walking = walking.slice(0, maxi(0, walking.size() - 8))
		if walking.size() >= 20:
			steps = walking
		var mean := 0.0
		for v in steps:
			mean += v
		mean /= maxf(1.0, steps.size())
		var spread := 0.0
		for v in steps:
			spread += (v - mean) * (v - mean)
		spread = sqrt(spread / maxf(1.0, steps.size()))
		if mean > 0.5:
			print("INFO  minion on-screen speed %.2f, frame-to-frame spread %.2f (%.0f%%)" % [mean, spread, 100.0 * spread / mean])
			_check(spread / mean < 0.5, "a walking minion moves smoothly on screen (speed spread %.0f%%)" % (100.0 * spread / mean))
		else:
			print("SKIP  the minion we watched stood still")
	var listed := 0
	for u in Game.units:
		if u.is_champion:
			listed += 1
	_check(listed == int(_net.lobby.get("team_count", 2)) * int(_net.lobby.get("team_size", 1)), "every Voyager is listed for the scoreboard (%d)" % listed)

	await _test_recall(me)
	if int(_net.lobby.get("team_size", 1)) >= 5:
		await _test_base_teleport(me)

	await _test_predicted_windup(me)
	await _test_move_after_dash(me)
	await _test_attack_move(me)

	if _sound:
		var is_attack := func(x): return (String(x).begins_with("champions/") and String(x).ends_with("_attack")) \
			or (String(x).begins_with("attacks/") and not String(x).begins_with("attacks/hit_"))
		var t3 := 0.0
		# Bots reach the lanes and start trading within a few seconds.
		while _sounds.filter(is_attack).is_empty() and t3 < 25.0:
			await _wait(0.5)
			t3 += 0.5
		var attacks := _sounds.filter(is_attack)
		_check(attacks.size() > 0, "Voyagers' basic attacks are heard online (%d)" % attacks.size())
		# Lane minions' attacks and deaths come from server events too (their
		# puppets never fire or die themselves); cannons have their own shot.
		var is_minion_death := func(x) -> bool: return String(x).begins_with("minions/") and String(x).ends_with("_death")
		var t4 := 0.0
		while not (_sounds.has("minions/melee_attack") and _sounds.has("minions/caster_attack") and _sounds.has("cannon_shot") \
				and _sounds.any(is_minion_death)) and t4 < 60.0:
			await _wait(0.5)
			t4 += 0.5
		_check(_sounds.has("minions/melee_attack") and _sounds.has("minions/caster_attack"), "minions' melee and caster attacks are heard online")
		_check(_sounds.has("cannon_shot"), "cannon minions fire with their own sound online")
		_check(_sounds.any(is_minion_death), "minion deaths are heard online")
	if _stay > 0.0:
		print("Staying %.0f s..." % _stay)
		await _wait(_stay)
	_finish()


## B: the server channels the recall, our champion shows it (recall_left
## from the private state, the animation on it) and lands in the fountain,
## where the arrival flash comes from the server's event. Minions or towers
## hitting us cancel it, so it gets a few tries.
func _test_recall(me) -> void:
	if not me.alive or me.at_fountain():
		print("SKIP  recall (dead or already home)")
		return
	# Step back out of the fight first: a long cooldown wait (Astronaut) can
	# leave us trading in lane, and every hit cancels the recall.
	var back: Vector3 = me.spawn_point + (me.global_position - me.spawn_point).normalized() * 14.0
	if Game.flat_dist(me.global_position, me.spawn_point) > 16.0:
		me.order_move(back)
		var walked := 0.0
		while Game.flat_dist(me.global_position, back) > 1.5 and walked < 8.0:
			await _wait(0.2)
			walked += 0.2
		me.stop()
		await _wait(1.0)
	var shown := false
	var home := false
	for attempt in 3:
		me.start_recall()
		var t := 0.0
		while not me.is_recalling() and t < 3.0:
			await _wait(0.1)
			t += 0.1
		if attempt == 0:
			_check(me.is_recalling(), "B reaches the server and we start recalling")
		var r = me.get_node_or_null("RecallFx")
		t = 0.0
		while me.is_recalling() and t < 10.0:
			if r != null and r.showing() and r.progress() > 0.0:
				shown = true
			await _wait(0.2)
			t += 0.2
		await _wait(0.5)
		if me.at_fountain():
			home = true
			break
		print("NOTE  recall %d was canceled; trying again" % (attempt + 1))
	_check(home, "the recall takes us to the fountain")
	if AbilityFx.enabled():
		_check(shown, "the recall animation charges on our Voyager")
		var names := []
		for n in _fx_nodes:
			if is_instance_valid(n):
				names.append(String(n.name).rstrip("0123456789"))
		_check(names.has("RecallArrive"), "the server's event draws the arrival flash at the fountain")


## T then a click (5v5): the server sends the destinations and whether we
## can go, a pick outside the fountain gets a notice back, and from the
## fountain we channel and land at the destination (with its marker, given
## effects).
func _test_base_teleport(me) -> void:
	await _wait(0.5)
	if me.teleport_dests.is_empty():
		# Only planted Signal Cell beacons are destinations now, and there are
		# none this early: the server says so.
		_check(me.teleport_why != "", "no beacon yet: the server says why T can't teleport (%s)" % me.teleport_why)
		return
	if me.teleport_why != "":
		print("SKIP  base teleport closed right now (%s)" % me.teleport_why)
		return
	var dest: Vector3 = me.teleport_dests[0].pos
	var notices: Array = []
	var on_notice := func(text, _color): notices.append(text)
	_net.notice_received.connect(on_notice)
	var markers_before := _teleport_markers
	# Press T the way a player does, then pick the destination.
	var pc: PlayerController = _world.find_children("*", "PlayerController", true, false)[0]
	var key := InputEventKey.new()
	key.keycode = KEY_T
	key.physical_keycode = KEY_T
	key.pressed = true
	Input.parse_input_event(key)
	await _wait(0.1)
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await _wait(0.1)
	_check(pc.teleport_picking, "T in the fountain starts picking a destination")
	pc._pick_teleport(dest)
	var t := 0.0
	while not me.is_channeling() and t < 3.0:
		await _wait(0.1)
		t += 0.1
	_check(me.is_channeling() and me.channel_label == "Teleporting", "T reaches the server and the base teleport channels (%s)" % [notices])
	t = 0.0
	while Game.flat_dist(me.global_position, dest) > 1.0 and t < 6.0:
		await _wait(0.2)
		t += 0.2
	_check(Game.flat_dist(me.global_position, dest) < 1.0, "we land at the destination (%.1f m off)" % Game.flat_dist(me.global_position, dest))
	if AbilityFx.enabled():
		_check(_teleport_markers > markers_before, "our landing marker was drawn")
	notices.clear()
	me.order_base_teleport(dest)
	await _wait(1.0)
	_check(not me.is_channeling() and notices.size() > 0, "outside the fountain the server says why not (\"%s\")" % (notices[0] if notices.size() > 0 else ""))
	_net.notice_received.disconnect(on_notice)


func _cheapest_buyable(c) -> ItemData:
	var best: ItemData = null
	for it in Shop.all_items():
		if it.cost > 0 and not it.is_consumable() and Shop.can_buy(c, it) and (best == null or it.cost < best.cost):
			best = it
	return best


## Right-click an enemy minion and walk up to it: the moment it is in range
## the wind-up (nose glow, then the swing) starts on our screen, not a round
## trip later. Last, since it walks us into the lane.
## A move clicked during a dash is ignored by the server, so the client keeps
## it and gives it again when the dash ends. The dash is faked here (the next
## snapshot clears the flag), which is all the client sees of a real one.
func _test_move_after_dash(me) -> void:
	if not me.alive:
		print("SKIP  move after a dash (dead)")
		return
	me.stop()
	await _wait(0.3)
	var from: Vector3 = me.global_position
	me.dashing = true
	var step := _clear_step(me, from)
	me.order_move(from + step)
	var kept: bool = me._after_dash_move != null and me.predict_target == null
	# A unit whose row hasn't changed is only resent every FULL_EVERY ticks
	# (a quarter second at 60 ticks/s), so the faked flag can take that long
	# to clear; a real dash ends with a flag change, which is sent at once.
	await _wait(1.0)
	_check(kept and Game.flat_dist(from, me.global_position) > 0.5,
		"a move clicked during a dash is carried out when the dash ends (%.1f units)" % Game.flat_dist(from, me.global_position))
	me.stop()


## A + left-click on open ground past an enemy minion: the server walks us
## there and picks the minion (or another enemy) up on the way, and the
## target it picked reaches our screen (rpc_attack_move, protocol 77).
func _test_attack_move(me) -> void:
	if not me.alive:
		print("SKIP  attack-move online (dead)")
		return
	var toward = null
	for u in Game.units:
		if is_instance_valid(u) and u is Tower and u.team != me.team:
			toward = u.global_position
	var foe = null
	var looked := 0.0
	while foe == null and looked < 30.0:
		for u in Game.units:
			if is_instance_valid(u) and u is Minion and u.team != me.team and u.alive and u.visible:
				if foe == null or Game.flat_dist(me.global_position, u.global_position) \
						< Game.flat_dist(me.global_position, foe.global_position):
					foe = u
		if foe == null:
			if toward != null:
				me.order_move(toward)
			await _wait(0.25)
			looked += 0.25
	if foe == null or not me.alive:
		print("SKIP  no enemy minion to test attack-move online")
		return
	# Walk past the nearest enemy (re-aimed every few seconds, as it moves);
	# the check counts only once an enemy has stood in our attack range.
	var t := 0.0
	var aimed := -10.0
	var came_in_range := false
	while t < 20.0 and me.alive and (me.attack_target == null or me.attack_target.team == me.team):
		if t - aimed >= 3.0 and is_instance_valid(foe) and foe.alive:
			var dir: Vector3 = foe.global_position - me.global_position
			dir.y = 0.0
			me.order_attack_move(foe.global_position + dir.normalized() * 2.0)
			aimed = t
		await _wait(0.1)
		t += 0.1
		for u in Game.visible_enemies_of(me.team):
			if not u.is_ward and not u is ShelterDome and me.in_attack_range(u):
				came_in_range = true
			if not (is_instance_valid(foe) and foe.alive) and u is Minion:
				foe = u
	if not came_in_range and me.attack_target == null:
		print("SKIP  attack-move online: no enemy came into range (walk blocked or too far)")
	else:
		_check(me.attack_target != null and me.attack_target.team != me.team,
			"attack-move online: the server picks up an enemy on the way (%s)" % (me.attack_target.unit_name if me.attack_target != null else "none"))
	me.stop()


## A 3 m step from `from` with open ground all the way: no lane wall, rock
## or map edge on the line and none at its end. The steps before the dash
## test can leave us anywhere in the lane, and the straight line toward our
## base (the old pick) often ran into a jungle wall a meter or less ahead, so
## the Voyager stopped at the wall and the check failed now and then.
## Directions toward our base are tried first.
func _clear_step(me, from: Vector3) -> Vector3:
	var home: Vector3 = me.spawn_point - from
	home.y = 0.0
	var base_dir := home.normalized() if home.length() > 0.1 else Vector3(0.0, 0.0, -1.0)
	for i in 16:
		# 0, +22.5, -22.5, +45, -45 ... degrees off the way home.
		var ang := ceili(i / 2.0) * (PI / 8.0) * (1.0 if i % 2 == 1 else -1.0)
		var step := base_dir.rotated(Vector3.UP, ang) * 3.0
		if _walk_is_clear(me, from, from + step):
			return step
	return base_dir * 3.0


func _walk_is_clear(me, from: Vector3, to: Vector3) -> bool:
	if Game.clamp_to_map(to).distance_to(to) > 0.01:
		return false
	if Game.walls != null and Game.walls.aim(from, to).distance_to(to) > 0.01:
		return false  # a wall in the way, or the end inside one
	for k in range(1, 7):
		var p := from.lerp(to, k / 6.0)
		if Game.push_out_of_rocks(p, me.radius + 0.2).distance_to(p) > 0.01:
			return false
	return true


func _test_predicted_windup(me) -> void:
	var foe = null
	var toward = null
	for u in Game.units:
		if is_instance_valid(u) and u is Tower and u.team != me.team:
			toward = u.global_position
	var looked := 0.0
	while foe == null and looked < 30.0:
		for u in Game.units:
			if is_instance_valid(u) and u is Minion and u.team != me.team and u.alive and u.visible:
				if foe == null or Game.flat_dist(me.global_position, u.global_position) \
						< Game.flat_dist(me.global_position, foe.global_position):
					foe = u
		if foe == null:
			if toward != null:
				me.order_move(toward)
			await _wait(0.25)
			looked += 0.25
	if foe != null:
		me.order_attack(foe)
		var waited := 0.0
		var reordered := 0.0
		while is_instance_valid(foe) and foe.alive and not me.in_attack_range(foe) and waited < 12.0:
			# Re-give the order a few times a second, as a player clicking
			# would. Every frame (thousands a second headless) emptied the
			# server's order allowance (ORDER_RATE), and the stop and the
			# dash test's moves that came next were dropped on slow machines.
			if waited - reordered >= 0.25:
				me.order_attack(foe)
				reordered = waited
			await get_tree().process_frame
			waited += get_process_delta_time()
		if is_instance_valid(foe) and foe.alive and me.in_attack_range(foe):
			await get_tree().process_frame
			await get_tree().process_frame
			_check(me.is_winding_up(), "an attack winds up the moment the enemy is in range (predicted)")
			# Moving right after the swing: we walk at once on screen, but the
			# move is held a moment so it can't cancel that hit on the server.
			var t := 0.0
			while me.is_winding_up() and t < 2.0:
				await get_tree().process_frame
				t += get_process_delta_time()
			me.order_move(me.global_position + Vector3(0.0, 0.0, 3.0))
			_check(me.hold_left() > 0.0 and me.can_predict_move(),
				"a move right after a swing walks at once but lets the server land the hit (held %.0f ms)" % (me.hold_left() * 1000.0))
			# The server still reports the old attack target until the move
			# reaches it; that must not stop our walk (it used to, for about
			# a round trip plus the hold).
			var z0: float = me.global_position.z
			var tt := 0.0
			var stalled := 0.0
			var last_z := z0
			while tt < 0.3 and me.global_position.z - z0 < 2.5:
				await get_tree().process_frame
				var dt := get_process_delta_time()
				tt += dt
				if me.global_position.z - last_z < 0.001:
					stalled += dt
				last_z = me.global_position.z
			_check(stalled < 0.05 and me.attack_target == null,
				"after a swing our move keeps walking while the server catches up (stalled %.0f ms)" % (stalled * 1000.0))
		else:
			print("SKIP  could not reach an enemy minion to test the predicted wind-up")
		me.stop()
	else:
		print("SKIP  no enemy minion to test the predicted wind-up")


func _server_cooldown(key: String) -> float:
	return _net._private_whole.get("cooldowns", {}).get(key, INF)


## Pick a mana spender we can use both at the fountain and alone in lane.
func _castable_here(me, k: String, aim: Vector3) -> bool:
	var a: AbilityData = me.abilities[k]
	if a == null or a.mana_cost <= 0.0 or a.is_charged():
		return false
	# A passing ally makes these look usable while we allocate the skill point.
	# That ally can leave before the cast or the second cast for the ampoule.
	if a.kind in ["bounce_signal", "ally_pull"]:
		return false
	return AbilityRunner.why_no_target(me, a, aim) == ""
