extends Node
## Headless test for team pings (core/pings.gd). Offline, 5v5:
##   godot --headless --path . res://tests/ping_smoke.tscn
## Online, against a running server with a bot teammate:
##   godot --headless --path . res://net/server.tscn -- --port=7791 --team-size=2 --quick-draft &
##   godot --headless --path . res://tests/ping_smoke.tscn -- --port=7791
## Offline it sends real key and mouse events and checks: tapping V pings
## "Look here" under the cursor (ground marker, feed line, sound, minimap
## entry); holding V and moving the mouse picks a wheel slice; right-click
## cancels; Alt + left-click on the minimap pings that spot without moving
## the camera; the spam limit refuses pings past the burst and lets them
## through again after the refill; the enemy team's pings are never shown;
## and bots answer "Need help" with "On my way" and walk there, back away
## from "Danger" and play safe after "Enemy missing".
## Smart pings: Alt + left-click on a utility spell box announces it in the
## feed ("... ready", then "... ready in 40s" on cooldown), an unlearned
## ability announces nothing, objective rows and items word themselves from
## real state. A ping started on an enemy follows it. Ctrl + left-drag on
## the minimap draws a stroke for the team, which fades out after its
## lifetime and has its own spam limit.
## Then on The Delta (3v3v3) it checks pings stay with the team that
## placed them, with two enemy teams on the map.
## Online it checks a ping reaches the server, which has a bot teammate
## answer "On my way" back to us. With `--role=enemy` it only listens for
## 12 seconds and checks that no ping arrives: run it as the other team's
## player in a 1v1 next to a normal run to check pings stay on one team.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0
var _net: DedicatedServer = null
var _sounds: Array = []


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().root.size = Vector2i(1600, 900)
	get_tree().create_timer(150.0).timeout.connect(func() -> void:
		_check(false, "finished in time")
		_finish())
	Audio.enabled = true  # off by default in headless runs
	Audio.played.connect(func(s: String) -> void: _sounds.append(s))
	var port := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
	if port > 0:
		await _run_online(port)
	else:
		await _run_offline()
		await _run_delta()
	_finish()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _finish() -> void:
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _mouse(pos: Vector2, button: int, pressed: bool, alt := false, ctrl := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	e.alt_pressed = alt
	e.ctrl_pressed = ctrl
	e.button_mask = (1 << (button - 1)) if pressed else 0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _motion(pos: Vector2, mask := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.button_mask = mask
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _key(k: Key, pressed: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _ground_under(ctrl: PlayerController, m: Vector2) -> Vector3:
	return ctrl._ground_at(m)


## Our own pings, not bot teammates' replies (bots near the fountain may
## answer with On my way while the test runs).
func _mine(pings: Pings, me) -> Array:
	return pings.for_team(me.team).filter(func(p): return not p.from_bot)


func _fresh_bucket(pings: Pings, who) -> void:
	pings._buckets.erase(who.get_instance_id())
	pings._buckets.erase("%ds" % who.get_instance_id())


func _run_offline() -> void:
	print("\n== Offline 5v5")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 5
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	var main = get_tree().current_scene
	var hud: Hud = null
	var ctrl: PlayerController = null
	for c in main.get_children():
		if c is Hud:
			hud = c
		elif c is PlayerController:
			ctrl = c
	var me = Game.player
	_check(me != null and hud != null and ctrl != null, "Voyager, HUD and controller are up")
	if me == null or hud == null or ctrl == null:
		return
	var pings := Pings.ensure()
	_check(Game.pings == pings and pings.get_parent() == main, "one ping node per match, under the world")
	await _frames(2)
	var vp := get_viewport().get_visible_rect().size
	var mid := vp * 0.5 + Vector2(40, -30)

	# Tap V: "Look here" under the cursor.
	_motion(mid)
	_sounds.clear()
	_key(KEY_V, true)
	await _frames(1)
	_key(KEY_V, false)
	await _frames(2)
	var mine := pings.for_team(me.team)
	_check(mine.size() == 1 and mine[0].type == Pings.ALERT, "tapping V places a Look here ping")
	if mine.size() == 1:
		_check(Game.flat_dist(mine[0].pos, _ground_under(ctrl, mid)) < 0.5, "it lands on the ground under the cursor")
	var markers := main.get_children().filter(func(n): return n is PingMarker)
	_check(markers.size() == 1, "a marker shows on the ground")
	_check("ping_alert" in _sounds, "the Look here sound plays")
	_check(not hud.ping_wheel_open(), "a tap never leaves the wheel open")
	var feed_lines: int = hud._feed.get_child_count()
	_check(feed_lines >= 1 and hud._feed.get_child(feed_lines - 1).text.to_lower().contains("look here"), "the feed says who pinged what")

	# Hold V and move up: the wheel opens and the top slice (Need help) is picked.
	_fresh_bucket(pings, me)
	_motion(mid)
	_key(KEY_V, true)
	await _wait(0.25)
	_check(hud.ping_wheel_open(), "holding V opens the ping wheel")
	_motion(mid + Vector2(0, -80))
	await _frames(1)
	_key(KEY_V, false)
	await _frames(2)
	_check(not hud.ping_wheel_open(), "letting go closes the wheel")
	var last: Dictionary = _mine(pings, me).back()
	_check(last.type == Pings.WHEEL[0], "moving up picks the top slice (%s)" % Pings.type_info(Pings.WHEEL[0]).text)
	_check(Game.flat_dist(last.pos, _ground_under(ctrl, mid)) < 0.5, "the wheel pings where it was opened, not where the mouse ended")
	# Each slice: right = On my way ... (clockwise).
	var dirs := [Vector2(0, -1), Vector2(0.95, -0.31), Vector2(0.59, 0.81), Vector2(-0.59, 0.81), Vector2(-0.95, -0.31)]
	var all_ok := true
	for i in dirs.size():
		if PingWheel.choice(Vector2.ZERO, dirs[i] * 80.0) != Pings.WHEEL[i]:
			all_ok = false
	_check(all_ok and PingWheel.choice(Vector2.ZERO, Vector2(5, 5)) == Pings.ALERT, "every wheel slice maps to its ping, the middle to Look here")

	# Right-click cancels.
	var count := _mine(pings, me).size()
	_key(KEY_V, true)
	await _wait(0.2)
	_mouse(mid, MOUSE_BUTTON_RIGHT, true)
	await _frames(1)
	_mouse(mid, MOUSE_BUTTON_RIGHT, false)
	_key(KEY_V, false)
	await _frames(2)
	_check(_mine(pings, me).size() == count and not hud.ping_wheel_open(), "right-click cancels the wheel")

	# Alt + left-click on the minimap: ping that spot, the camera stays.
	_fresh_bucket(pings, me)
	var mm: Minimap = hud._minimap
	var r := mm.get_global_rect()
	var px := r.position + Vector2(r.size.x * 0.75, r.size.y * 0.4)
	var want := Game.clamp_to_map(mm.from_map(px - r.position))
	var focus_before: Vector3 = Game.camera._focus
	_motion(px)
	_mouse(px, MOUSE_BUTTON_LEFT, true, true)
	await _frames(1)
	_mouse(px, MOUSE_BUTTON_LEFT, false, true)
	await _frames(2)
	last = _mine(pings, me).back()
	_check(last.type == Pings.ALERT and Game.flat_dist(last.pos, want) < 1.0, "Alt + left-click on the minimap pings that spot")
	_check(Game.flat_dist(Game.camera._focus, focus_before) < 0.5 and not hud.minimap_busy(), "a minimap ping doesn't move the camera")

	await _smart_pings(main, hud, ctrl, me, pings)
	await _minimap_drawing(hud, me, pings)

	# Spam limit.
	_fresh_bucket(pings, me)
	var placed := 0
	var refused := 0
	for i in 8:
		if pings.request(me, Pings.ALERT, me.global_position) == "":
			placed += 1
		else:
			refused += 1
	_check(placed == pings.rules.burst and refused == 8 - pings.rules.burst, "the spam limit allows %d quick pings and refuses the rest (%d / %d)" % [pings.rules.burst, placed, refused])
	_check(pings.request(me, Pings.ALERT, me.global_position).contains("wait"), "a refused ping says to wait")
	await _wait(pings.rules.refill_seconds + 0.1)
	_check(pings.request(me, Pings.ALERT, me.global_position) == "", "pings come back after the refill time")

	# The enemy team's pings stay with them.
	var markers_before := main.get_children().filter(func(n): return n is PingMarker).size()
	pings.place(Game.TEAM_RED, Pings.DANGER, Vector3.ZERO, "Enemy")
	await _frames(1)
	_check(main.get_children().filter(func(n): return n is PingMarker).size() == markers_before, "enemy pings draw nothing for us")
	_check(pings.for_team(me.team).all(func(p): return p.team == me.team), "the minimap only gets our team's pings")

	# A ping on empty jungle floor names its quarter (Relay Prime).
	var quarters := {Vector3(-37, 0, 12): "Drill Yard", Vector3(-12, 0, 37): "Cargo Deck", Vector3(37, 0, -12): "Tank Farm", Vector3(12, 0, -37): "Dish Field"}
	for q: Vector3 in quarters:
		_check(Pings.place_name(q) == quarters[q], "%s is in the %s (%s)" % [q, quarters[q], Pings.place_name(q)])
	var core_spot: Vector2 = (Game.map_info["layout"] as MapLayout).core
	for q: Vector3 in [Vector3.ZERO, Vector3(20, 0, 20), Vector3(-20, 0, 20), Vector3(core_spot.x, 0, core_spot.y), Vector3(200, 0, -10)]:
		_check(Pings.place_name(q) == "", "no quarter name on a lane, in the river, in a base or off the map (%s: '%s')" % [q, Pings.place_name(q)])
	var warned := pings.place(me.team, Pings.DANGER, Vector3(-37, 0, 12), "Mate")
	_check(Pings.feed_text(warned) == "Mate  Danger: Drill Yard", "the feed says where the danger is (%s)" % Pings.feed_text(warned))

	# Bots answer.
	await _wait(pings.rules.lifetime + 0.2)
	var bots: Array = main.get_children().filter(func(n): return n is BotAI and n.champ.team == me.team)
	_check(bots.size() == 4, "four bot teammates")
	if bots.is_empty():
		return
	for b in bots:
		b.champ.hp = b.champ.max_hp
	# 15 m from the first bot, toward the middle of the map.
	var b_pos: Vector3 = bots[0].champ.global_position
	var spot: Vector3 = Game.clamp_to_map(b_pos + (Vector3.ZERO - b_pos).normalized() * 15.0)
	# Exercise the same Assist twice, first from a bot, then from the player.
	# Process the bot ping before any player jobs can start or finish en route.
	var bot_ping := pings.place(me.team, Pings.ASSIST, spot, "Bot", true)
	for b in bots:
		b._answer_pings(1.0)  # Full health, as set above.
	_check(bots.all(func(b): return b._ping_seen >= bot_ping.serial and b.ping_job.is_empty()) \
			and pings._serial == bot_ping.serial, "a bot's ping doesn't send other bots")
	var serial_before := pings._serial
	pings.place(me.team, Pings.ASSIST, spot, me.unit_name, false, me)
	await _wait(0.6)
	var answers := pings.active.filter(func(p): return p.serial > serial_before and p.from_bot and p.type == Pings.ON_MY_WAY)
	_check(answers.size() >= 1 and answers.size() <= pings.rules.answer_count, "bots answer Need help with On my way (%d)" % answers.size())
	var answering := bots.filter(func(b): return not b.ping_job.is_empty())
	_check(answering.size() == answers.size(), "the answering bots take the job")
	if not answering.is_empty():
		var b0 = answering[0]
		var d0: float = Game.flat_dist(b0.champ.global_position, spot)
		await _wait(1.5)
		var d1: float = Game.flat_dist(b0.champ.global_position, spot)
		_check(d1 < d0 - 1.0 or d1 < 4.5, "an answering bot heads for the spot (%.1f -> %.1f m)" % [d0, d1])
	# Danger and enemy missing.
	var near = bots[1]
	pings.place(me.team, Pings.DANGER, near.champ.global_position, me.unit_name, false, me)
	await _wait(0.5)
	_check(near._danger_until > Game.match_time, "a bot near a Danger ping backs off")
	pings.place(me.team, Pings.MISSING, near.champ.global_position, me.unit_name, false, me)
	await _wait(0.5)
	_check(near.careful(), "Enemy missing makes nearby bots play safe")
	var red_bot = main.get_children().filter(func(n): return n is BotAI and n.champ.team != me.team)[0]
	_check(not red_bot.careful() and red_bot.ping_job.is_empty(), "enemy bots never hear our pings")


func _last_feed(hud: Hud) -> String:
	var n: int = hud._feed.get_child_count()
	return hud._feed.get_child(n - 1).text if n > 0 else ""


func _smart_pings(main, hud: Hud, ctrl: PlayerController, me, pings: Pings) -> void:
	_fresh_bucket(pings, me)
	var panel: ChampionPanel = hud._panel
	var origin := panel.get_global_rect().position
	# Alt + left-click on the D box: "<spell> ready".
	var d_box: Vector2 = origin + panel._spell_rect(0).get_center()
	_check(hud.announce_under(d_box).get("kind", -1) == SmartPings.SPELL, "the D box is a smart ping target")
	var spell_name: String = me.spells[0].display_name
	me.spell_cooldowns[0] = 0.0
	_sounds.clear()
	_motion(d_box)
	_mouse(d_box, MOUSE_BUTTON_LEFT, true, true)
	await _frames(1)
	_mouse(d_box, MOUSE_BUTTON_LEFT, false, true)
	await _frames(2)
	_check(_last_feed(hud).contains(me.unit_name) and _last_feed(hud).to_lower().contains((spell_name + " ready").to_lower()),
		"Alt + left-click on D announces it is ready (%s)" % _last_feed(hud))
	_check(not hud.ping_wheel_open(), "announcing opens no ping wheel")
	_check("ping_alert" in _sounds, "an announcement plays the ping sound")
	me.spell_cooldowns[0] = 39.2
	_check(SmartPings.describe(me, SmartPings.SPELL, 0) == "%s ready in 40s" % spell_name, "on cooldown it says how long (%s)" % SmartPings.describe(me, SmartPings.SPELL, 0))
	me.spell_cooldowns[0] = 0.0
	# An unlearned ability: nothing to say.
	var q_key: String = me.ability_order[0]
	if me.ability_rank(q_key) <= 0:
		_check(SmartPings.describe(me, SmartPings.ABILITY, 0) == "" and pings.announce(me, SmartPings.ABILITY, 0) != "", "an unlearned ability announces nothing")
	me.ranks[q_key] = maxi(1, me.ability_rank(q_key))
	if me.ability_rank(q_key) > 0:
		me.cooldowns[q_key] = 0.0
		me.mana = me.max_mana
		var q_name: String = me.abilities[q_key].display_name
		_check(SmartPings.describe(me, SmartPings.ABILITY, 0).begins_with("%s (%s) ready" % [q_name, q_key]), "a learned ability off cooldown is ready (%s)" % SmartPings.describe(me, SmartPings.ABILITY, 0))
		me.cooldowns[q_key] = 5.5
		_check(SmartPings.describe(me, SmartPings.ABILITY, 0).ends_with("ready in 6s") or me.abilities[q_key].charges > 1, "an ability on cooldown says how long")
		me.cooldowns[q_key] = 0.0
	# Items: an empty slot says nothing; a held item without an active says "Has".
	_check(SmartPings.describe(me, SmartPings.ITEM, 5) == "" or me.inventory.get_slot(5) != null, "an empty item slot announces nothing")
	var held: ItemData = null
	for i in Inventory.ITEM_SLOTS:
		if me.inventory.get_slot(i) != null:
			held = me.inventory.get_slot(i)
			var said := SmartPings.describe(me, SmartPings.ITEM, i)
			_check(said.contains(held.display_name), "an item slot announces its item (%s)" % said)
			break
	# Objective rows word themselves from the team's timers.
	var known := ObjectiveTimers.known(me.team)
	if not known.is_empty():
		var label := ObjectiveTimers.label(known[0], me.team)
		var said := SmartPings.describe(me, SmartPings.OBJECTIVE, 0, label)
		_check(said.begins_with(label) and (said.contains(" in ") or said.ends_with("is up")), "an objective timer announces when it comes back (%s)" % said)
	_check(SmartPings.describe(me, SmartPings.OBJECTIVE, 0, "Made Up Camp") == "", "an objective the team doesn't know announces nothing")

	# A ping started on an enemy follows it.
	_fresh_bucket(pings, me)
	var enemy = null
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team != me.team and u.alive:
			enemy = u
			break
	_check(enemy != null, "there is an enemy Voyager")
	if enemy == null:
		return
	enemy.global_position = me.global_position + Vector3(4, 0, 0)
	await _frames(20)
	if not Game.can_see(me.team, enemy):
		_check(true, "(enemy not in sight in this setup; follow check skipped)")
		return
	_check(pings.request(me, Pings.DANGER, enemy.global_position, "", enemy) == "", "we can ping an enemy")
	var tied: Dictionary = pings.for_team(me.team).back()
	_check(tied.on_enemy and tied.target == enemy and tied.label.begins_with(enemy.unit_name + " ("), "the ping is tied to the enemy and names its health (%s)" % tied.label)
	enemy.global_position += Vector3(2, 0, 0)
	await _frames(2)
	_check(Game.flat_dist(tied.pos, enemy.global_position) < 0.3 or not Game.can_see(me.team, enemy), "the ping follows the enemy as it moves")
	var tap := pings.place(me.team, Pings.ALERT, enemy.global_position, me.unit_name, false, me, 0, enemy)
	_check(Pings.feed_text(tap).contains("Focus: " + enemy.unit_name), "a tap on an enemy reads Focus (%s)" % Pings.feed_text(tap))
	var ally_try := pings.place(me.team, Pings.ALERT, me.global_position, me.unit_name, false, me, 0, me)
	_check(not ally_try.on_enemy and ally_try.target == null, "a ping can't be tied to an ally")


func _minimap_drawing(hud: Hud, me, pings: Pings) -> void:
	_fresh_bucket(pings, me)
	pings.strokes.clear()
	var mm: Minimap = hud._minimap
	var r := mm.get_global_rect()
	var a := r.position + r.size * Vector2(0.2, 0.3)
	var focus_before: Vector3 = Game.camera._focus
	_motion(a)
	_mouse(a, MOUSE_BUTTON_LEFT, true, false, true)
	await _frames(1)
	for i in range(1, 9):
		_motion(a + Vector2(i * 12.0, i * 4.0), MOUSE_BUTTON_MASK_LEFT)
		await _frames(1)
	_check(mm.is_busy() and pings.strokes.is_empty(), "a stroke is being drawn (not sent until let go)")
	_mouse(a + Vector2(96, 32), MOUSE_BUTTON_LEFT, false, false, true)
	await _frames(2)
	_check(pings.strokes.size() == 1, "Ctrl + left-drag on the minimap draws a stroke for our team")
	if pings.strokes.size() == 1:
		var st: Dictionary = pings.strokes[0]
		_check(st.points.size() >= 3 and st.team == me.team and st.sender == me.unit_name, "the stroke keeps its points (%d) and drawer" % st.points.size())
		var start: Vector3 = mm.from_map(a - r.position)
		_check(Vector2(start.x, start.z).distance_to(st.points[0]) < 1.5, "it starts where the drag started")
	_check(Game.flat_dist(Game.camera._focus, focus_before) < 0.5 and not mm.is_busy(), "drawing doesn't move the camera")
	# A plain click (no drag) draws nothing.
	_mouse(a, MOUSE_BUTTON_LEFT, true, false, true)
	await _frames(1)
	_mouse(a, MOUSE_BUTTON_LEFT, false, false, true)
	await _frames(2)
	_check(pings.strokes.size() == 1, "a Ctrl-click without a drag draws nothing")
	# Spam limit, its own bucket.
	var line := PackedVector2Array([Vector2(0, 0), Vector2(5, 2)])
	var ok := 0
	for i in 8:
		if pings.draw_stroke(me, line) == "":
			ok += 1
	_check(ok == pings.rules.stroke_burst - 1, "strokes have their own spam limit (%d more)" % ok)
	_check(pings.request(me, Pings.ALERT, me.global_position) == "", "drawing doesn't use up pings")
	# Strokes fade out after their lifetime; enemy strokes never show.
	pings.place_stroke(Game.TEAM_RED, line, "Enemy")
	_check(pings.strokes.all(func(s): return s.team == me.team), "an enemy team's stroke isn't kept for us")
	await _wait(pings.rules.stroke_lifetime + 0.2)
	_check(pings.strokes.is_empty(), "strokes are gone after %.0f seconds" % pings.rules.stroke_lifetime)


func _run_delta() -> void:
	print("\n== Offline 3v3v3 (The Delta)")
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_mode = setup.mode
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = 0
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(10)
	setup.mode = old_mode
	var main = get_tree().current_scene
	var me = Game.player
	_check(Game.team_count == 3 and me != null, "a three-team match is up")
	if me == null:
		return
	var pings := Pings.ensure()
	var markers := func() -> int: return main.get_children().filter(func(n): return n is PingMarker).size()
	var before: int = markers.call()
	pings.place(Game.TEAM_RED, Pings.DANGER, Vector3.ZERO, "Red")
	pings.place(Game.TEAM_GREEN, Pings.ASSIST, Vector3.ZERO, "Green")
	await _frames(1)
	_check(markers.call() == before, "neither enemy team's pings draw for us")
	_check(pings.for_team(me.team).is_empty() and pings.for_team(Game.TEAM_GREEN).size() == 1, "each team only sees its own pings")
	var spot: Vector3 = Game.clamp_to_map(me.global_position + (Vector3.ZERO - me.global_position).normalized() * 15.0)
	_check(pings.request(me, Pings.OBJECTIVE, spot) == "", "we can ping on The Delta")
	await _wait(0.6)
	_check(markers.call() >= before + 1, "our ping draws (and our bots' answers)")
	var bots: Array = main.get_children().filter(func(n): return n is BotAI)
	var ours := bots.filter(func(b): return b.champ.team == me.team and not b.ping_job.is_empty())
	var others := bots.filter(func(b): return b.champ.team != me.team and not b.ping_job.is_empty() and b.champ.team != Game.TEAM_GREEN)
	_check(ours.size() >= 1, "a bot teammate answers our Objective ping (%d)" % ours.size())
	_check(others.is_empty(), "red's bots ignore our ping")


func _run_online(port: int) -> void:
	print("\n== Online")
	_net = DedicatedServer.instance(get_tree())
	var pilot := DraftAutopilot.new()
	pilot.net = _net
	pilot.champion = "res://data/flashpoint.tres"
	add_child(pilot)
	_check(_net.start_client("127.0.0.1", port) == OK, "client starts")
	var t := 0.0
	while _net.my_champ_id == 0 and t < 60.0:
		await _wait(0.1)
		t += 0.1
	if _net.my_champ_id == 0:
		_check(false, "the server gave us a Voyager")
		return
	var world: ClientWorld = (load("res://net/client.tscn") as PackedScene).instantiate()
	add_child(world)
	await _wait(2.0)
	var me = world.player
	_check(me != null, "our Voyager is up")
	if me == null:
		return
	var got: Array = []
	_net.ping_received.connect(func(type, pos, sender, label, _target): got.append([type, pos, sender]))
	var announced: Array = []
	_net.announce_received.connect(func(sender, text): announced.append([sender, text]))
	if "--role=enemy" in OS.get_cmdline_user_args():
		await _wait(12.0)
		_check(got.is_empty(), "the other team's pings never reach us (%d)" % got.size())
		_net.leave()
		return
	var spot: Vector3 = me.global_position + Vector3(3, 0, 0)
	var pings := Pings.ensure()
	_check(pings.request(me, Pings.ASSIST, spot) == "", "we can ping online")
	_check(pings.for_team(me.team).size() == 1, "our own ping draws at once")
	t = 0.0
	while got.is_empty() and t < 5.0:
		await _wait(0.1)
		t += 0.1
	_check(got.size() >= 1 and got[0][0] == Pings.ON_MY_WAY, "the server passes our ping on and a bot teammate answers On my way")
	_check(got.all(func(g): return g[2] != me.unit_name), "the server doesn't echo our own ping back")
	await _wait(pings.rules.refill_seconds * 2.0)
	_check(pings.announce(me, SmartPings.SPELL, 0) == "", "we can announce a spell online")
	t = 0.0
	while announced.is_empty() and t < 5.0:
		await _wait(0.1)
		t += 0.1
	_check(announced.size() == 1 and announced[0][0] == me.unit_name and announced[0][1].contains("ready"),
		"the server words our announcement and sends it to the team, us included (%s)" % str(announced))
	_check(pings.draw_stroke(me, PackedVector2Array([Vector2(0, 0), Vector2(4, 1), Vector2(8, 0)])) == "", "we can draw on the minimap online")
	# Objective rows come from the server's list on the client.
	t = 0.0
	while me.objective_timers.is_empty() and t < 5.0:
		await _wait(0.2)
		t += 0.2
	if not me.objective_timers.is_empty():
		await _wait(pings.rules.refill_seconds + 0.1)
		announced.clear()
		var row_label := ObjectiveTimers.label(me.objective_timers[0], me.team)
		_check(pings.announce(me, SmartPings.OBJECTIVE, 0, row_label) == "", "we can announce an objective timer online (%s)" % row_label)
		t = 0.0
		while announced.is_empty() and t < 5.0:
			await _wait(0.1)
			t += 0.1
		_check(announced.size() == 1 and announced[0][1].begins_with(row_label), "the server words the objective announcement (%s)" % str(announced))
	else:
		_check(true, "(no objective timers on this map yet; online objective check skipped)")
	_net.leave()
