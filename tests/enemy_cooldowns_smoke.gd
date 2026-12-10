extends Node
## Headless test for enemy cooldowns over champion heads. Run from the project folder:
##   godot --headless --path . res://tests/enemy_cooldowns_smoke.tscn
## 1. Only 1v1 single player allows the option; team sizes above 1 and online
##    never do.
## 2. By default (option off) an enemy's seen ability and spell cooldowns don't
##    show over its head, in 1v1 or 5v5.
## 3. With the option on, 1v1 shows them; 2v2 still hides them.
## 4. Champion select: the checkbox starts off, shows only at 1v1 offline (not
##    at 2v2, not online), and the choice reaches the match.
## 5. Ally and own champions never get a cooldown line.
## 6. Online: Game.reset() (which the online client runs) turns it off, and
##    the server's public roster carries no ability cooldowns.
## Exits 1 on any failure.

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


func _start_match(team_size: int, option: bool) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	Game.picked_champion = setup.blue_team[0]
	Game.picked_team_size = team_size
	Game.picked_enemy_cooldowns = option
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "BotAI", true, false):
		n.queue_free()
	await _frames(1)


func _champs(team: int) -> Array:
	var out := []
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and u.team == team:
			out.append(u)
	return out


## Marks Q and the D spell of `c` as seen and puts them on cooldown.
func _mark_seen(c) -> void:
	var k: String = c.ability_order[0]
	c.ranks[k] = maxi(1, c.ranks.get(k, 0))
	c.seen_abilities[k] = true
	c.cooldowns[k] = 7.0
	if c.spells.size() > 0:
		c.seen_spells[0] = true
		c.spell_cooldowns[0] = 50.0


func _overhead(c) -> String:
	return c._cd_label.text if c._cd_label != null else ""


func _run() -> void:
	print("\n== Which modes allow it")
	_check(Game.enemy_cooldowns_allowed(1, false), "1v1 single player allows it")
	for n in [2, 3, 5]:
		_check(not Game.enemy_cooldowns_allowed(n, false), "%dv%d single player does not" % [n, n])
	_check(not Game.enemy_cooldowns_allowed(1, true), "1v1 online does not")
	_check(not Game.picked_enemy_cooldowns, "the option starts off")

	print("\n== Off by default")
	for size in [1, 5]:
		await _start_match(size, false)
		_check(not Game.show_enemy_cooldowns, "%dv%d: off" % [size, size])
		var foe = _champs(Game.TEAM_RED)[0]
		_mark_seen(foe)
		await _frames(2)
		_check(foe._seen_cooldown_text() == "" and _overhead(foe) == "", "%dv%d: no cooldowns over an enemy's head (%s)" % [size, size, _overhead(foe)])

	print("\n== Option on")
	await _start_match(1, true)
	_check(Game.show_enemy_cooldowns, "1v1: on")
	var foe1 = _champs(Game.TEAM_RED)[0]
	_mark_seen(foe1)
	await _frames(2)
	var k: String = foe1.ability_order[0]
	_check(_overhead(foe1).contains("%s 7" % k), "1v1: a seen ability's cooldown shows over the enemy (%s)" % _overhead(foe1))
	if foe1.spells.size() > 0:
		_check(_overhead(foe1).contains("%s 50" % foe1.spells[0].short_name), "1v1: a seen spell's cooldown shows too")
	var me = Game.player
	_mark_seen(me)
	await _frames(1)
	_check(_overhead(me) == "", "your own Voyager never gets the line")
	await _start_match(2, true)
	_check(not Game.show_enemy_cooldowns, "2v2 with the option picked: still off")
	var foe2 = _champs(Game.TEAM_RED)[0]
	_mark_seen(foe2)
	await _frames(2)
	_check(_overhead(foe2) == "", "2v2: no cooldowns over an enemy's head")
	var ally = null
	for c in _champs(Game.TEAM_BLUE):
		if c != Game.player:
			ally = c
	if ally != null:
		_mark_seen(ally)
		await _frames(1)
		_check(_overhead(ally) == "", "an ally never gets the line")

	print("\n== Voyager select")
	Game.picked_enemy_cooldowns = false
	var select := ChampionSelect.new()
	select.setup = load("res://data/match_setup.tres")
	add_child(select)
	await _frames(2)
	select._set_team_size(1)
	_check(select._enemy_cd_box.visible and not select._enemy_cd_box.button_pressed, "1v1: the checkbox shows, unchecked")
	select._set_team_size(2)
	_check(not select._enemy_cd_box.visible, "2v2: the checkbox is hidden")
	select._set_team_size(1)
	select._enemy_cd_box.button_pressed = true
	_check(select.show_enemy_cooldowns, "checking it turns the option on")
	select.queue_free()
	var online := ChampionSelect.new()
	online.setup = load("res://data/match_setup.tres")
	online.online = true
	online.lobby = {"team_size": 1}
	add_child(online)
	await _frames(2)
	online._set_team_size(1)
	_check(not online._enemy_cd_box.visible, "online: the checkbox is hidden even at 1v1")
	online.queue_free()
	# The choice reaches the match through Main._on_champion_confirmed.
	Game.picked_champion = null
	Game.picked_team_size = 1
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(3)
	var sel: ChampionSelect = get_tree().root.find_children("*", "ChampionSelect", true, false)[0]
	_check(not sel._enemy_cd_box.button_pressed, "a fresh select screen starts unchecked")
	sel._enemy_cd_box.button_pressed = true
	sel._confirm()
	await _frames(2)
	var personal := sel._spire.choices(0, 0)
	_check(not personal.is_empty(), "the 1v1 Spire draft offers a personal pick")
	if not personal.is_empty():
		var pick: ChampionData = personal[0]
		var buttons := sel._spire_panel._choices.get_children()
		_check(buttons.size() == personal.size(), "Spire shows one card per offered Voyager")
		for j in mini(buttons.size(), personal.size()):
			var card := buttons[j] as Button
			var art: Array = card.find_children("*", "TextureRect", true, false)
			_check(not art.is_empty() and art[0].texture == AbilityIcons.portrait(personal[j]) and art[0].custom_minimum_size.x >= 80,
					"Spire card shows the offered Voyager's large portrait")
		(buttons[0] as Button).pressed.emit()
		await _frames(3)
		sel._spire_panel.chosen.emit(pick.resource_path)
	await _frames(5)
	_check(Game.picked_enemy_cooldowns and Game.show_enemy_cooldowns, "the checked box turns it on for the 1v1 match")

	print("\n== Online")
	# The server's roster goes to every client: it must not carry ability
	# cooldowns (those only travel in each player's own private state).
	var i := 0
	for c in Game.units:
		if c.is_champion:
			c.set_meta("net_id", 1000 + i)
			_mark_seen(c)
			i += 1
	var server := DedicatedServer.new()
	var rows: Array = server._roster_rows()
	var leaks := false
	for r in rows:
		for v in r:
			if v is Dictionary and v.has(k):
				leaks = true
	_check(rows.size() >= 2 and not leaks, "the public roster carries no ability cooldowns (%d rows)" % rows.size())
	server.free()
	Game.reset()
	_check(not Game.show_enemy_cooldowns, "Game.reset() (run by the online client) turns it off")
	Game.picked_enemy_cooldowns = false
