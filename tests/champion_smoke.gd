extends Node
## Headless smoke test for champion select. Run from the project folder:
##   godot --headless --path . res://tests/champion_smoke.tscn
## (A scene rather than `-s`, because `-s` scripts compile before the Game
## autoload exists.) It moves itself to the root so it survives scene changes.
## 1. The select screen appears, a number key picks, Enter starts the match.
## 2. For every champion in res://data/: a match starts with you as that
##    champion, the HUD is wired to it, and Q, W and E each cast and do what
##    their kind says (hit an enemy, dash, shield, heal, empower).
## 3. R after the match keeps the pick; F1 goes back to the select screen.
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	_run()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		ev.keycode = k
		ev.pressed = pressed
		Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await _frames(3)


func _game() -> Node:
	return Game


func _run() -> void:
	var game := _game()
	var champions := ChampionSelect.find_champions()
	_check(champions.size() >= 5, "select screen finds %d champions" % champions.size())

	# 1. Select screen flow.
	game.picked_champion = null
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var select := _find(get_tree().current_scene, "ChampionSelect")
	_check(select != null, "select screen shows when no champion is picked")
	_check(game.player == null, "no match runs behind the select screen")
	var third: ChampionData = champions[2]
	await _key(KEY_3)
	await _key(KEY_ENTER)
	await _frames(5)
	_check(game.player != null and game.player.data == third, "key 3 + Enter starts as %s" % third.display_name)
	_check(_find(get_tree().current_scene, "ChampionSelect") == null, "select screen is gone once the match starts")

	# 2. Every champion.
	for d in champions:
		await _test_champion(d)

	# 3. Restart keeps the pick, F1 picks again.
	var last: ChampionData = champions[-1]
	game.end_match(game.TEAM_RED)
	await _frames(2)
	await _key(KEY_R)
	await _frames(5)
	_check(game.player != null and game.player.data == last, "R after the match replays as %s" % last.display_name)
	await _key(KEY_F1)
	await _frames(5)
	_check(_find(get_tree().current_scene, "ChampionSelect") != null and game.player == null, "F1 returns to champion select")

	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _find(node: Node, class_id: String) -> Node:
	for c in node.get_children():
		if c.get_script() != null and c.get_script().get_global_name() == class_id:
			return c
	return null


func _test_champion(d: ChampionData) -> void:
	var game := _game()
	print("\n== %s (%s)" % [d.display_name, d.champion_class])
	game.picked_champion = d
	game.picked_team_size = 2
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	var main := get_tree().current_scene
	var p = game.player
	_check(p != null and p.data == d and p.is_player, "you play %s" % d.display_name)
	if p == null:
		return
	var blue := []
	var red := []
	for u in game.units:
		if u.is_champion:
			(blue if u.team == game.TEAM_BLUE else red).append(u)
	_check(blue.size() == 2 and red.size() == 2, "2v2: %d blue, %d red" % [blue.size(), red.size()])
	var names := {}
	for u in blue:
		names[u.data.display_name] = true
	_check(names.size() == blue.size(), "no duplicate champion on your team")

	var hud: Hud = _find(main, "Hud")
	_check(hud != null and hud.champ == p, "HUD follows your champion")
	if hud != null:
		_check(hud._panel.champ == p and hud._items.champ == p and hud._shop.champ == p, "HUD panel, item bar and shop use your champion")
		for k in p.ability_order:
			var tip: String = hud._panel._ability_tooltip(p.abilities[k])
			_check(tip.begins_with("[%s] %s" % [k, p.abilities[k].display_name]), "HUD tooltip for %s: %s" % [k, tip.get_slice("\n", 0)])
			_check(tip.get_slice_count("\n") >= 3 and not tip.get_slice("\n", 1).begins_with(p.abilities[k].kind), "HUD tooltip for %s explains it: %s" % [k, tip.get_slice("\n", 1)])

	# Freeze the bots so they don't interfere, then line up a target.
	for n in main.get_children():
		if n is BotAI:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	var ally = blue[1]
	var enemy = red[0]
	for k in p.ability_order:
		await _test_ability(p, ally, enemy, p.abilities[k])


func _place(u, pos: Vector3) -> void:
	u.global_position = pos
	u._last_pos = pos
	u.move_target = null
	u.attack_target = null


func _test_ability(p, ally, enemy, a: AbilityData) -> void:
	var game := _game()
	var fwd := Vector3(1, 0, 0)
	var me := Vector3(-6, 0, 0)
	_place(p, me)
	_place(ally, me + Vector3(0, 0, 2.0))
	enemy.hp = enemy.max_hp
	enemy.stun_time = 0.0
	enemy.slow_time = 0.0
	enemy.shield = 0.0
	enemy.knocked = false
	p.haste_time = 0.0
	ally.haste_time = 0.0
	var dist := clampf(minf(4.0, a.cast_range - 1.0), 1.0, 4.0)
	if a.kind == "repulse" or (a.kind in ["area", "field"] and a.cast_range <= 0.0):
		dist = 1.0
	if a.kind == "hook":
		dist = clampf(a.cast_range - 1.5, 3.0, 6.0)
	_place(enemy, me + fwd * dist)
	ally.hp = ally.max_hp * 0.5
	ally.shield = 0.0
	p.shield = 0.0
	p.cooldowns[a.key] = 0.0
	p.mana = p.max_mana
	p.stun_time = 0.0

	var target: Vector3 = enemy.global_position
	if a.kind in ["ally_heal", "ally_shield"] or (a.kind == "haste" and a.cast_range > 0.0):
		target = ally.global_position
	var mana_before: float = p.mana
	var hp_before: float = enemy.hp
	var ally_hp_before: float = ally.hp
	var ok: bool = p.cast(a.key, target)
	var label := "%s %s (%s)" % [a.key, a.display_name, a.kind]
	_check(ok, label + ": casts")
	if not ok:
		return
	_check(p.cooldowns[a.key] > 0.0 and is_equal_approx(p.mana, mana_before - a.mana_cost), label + ": cooldown starts, mana spent")
	match a.kind:
		"skillshot", "area", "engage_dash":
			# Watch every frame, since a stun can wear off before the wait ends.
			var was_stunned := false
			var until := Time.get_ticks_msec() + int((a.delay + 0.8) * 1000.0)
			while Time.get_ticks_msec() < until:
				was_stunned = was_stunned or enemy.stun_time > 0.0
				await get_tree().process_frame
			_check(enemy.hp < hp_before, label + ": hits the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			if a.stun_duration > 0.0:
				_check(was_stunned, label + ": stuns")
			if a.slow_pct > 0.0:
				_check(enemy.slow_time > 0.0, label + ": slows")
			if a.kind == "engage_dash":
				_check(_flat(p.global_position, me) > 1.0, label + ": dashes in")
		"hook":
			var gap_before := _flat(p.global_position, enemy.global_position)
			await _wait(0.9)
			_check(enemy.hp < hp_before, label + ": hits the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			var gap_after := _flat(p.global_position, enemy.global_position)
			_check(gap_after < gap_before - 0.5, label + ": pulls the enemy in (%.1f -> %.1f m)" % [gap_before, gap_after])
			if a.slow_pct > 0.0:
				_check(enemy.slow_time > 0.0, label + ": slows")
		"field":
			var was_slowed := false
			var was_stunned := false
			var until := Time.get_ticks_msec() + int((a.delay + 1.2) * 1000.0)
			while Time.get_ticks_msec() < until:
				was_slowed = was_slowed or enemy.slow_time > 0.0
				was_stunned = was_stunned or enemy.stun_time > 0.0
				await get_tree().process_frame
			if a.damage > 0.0:
				_check(enemy.hp < hp_before, label + ": burns the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			if a.slow_pct > 0.0:
				_check(was_slowed, label + ": slows")
			if a.stun_duration > 0.0:
				_check(was_stunned, label + ": stuns")
		"repulse":
			var gap_before := _flat(p.global_position, enemy.global_position)
			await _wait(0.6)
			if a.damage > 0.0:
				_check(enemy.hp < hp_before, label + ": hits the enemy (%d -> %d)" % [int(hp_before), int(enemy.hp)])
			var gap_after := _flat(p.global_position, enemy.global_position)
			_check(gap_after > gap_before + 0.5, label + ": knocks the enemy away (%.1f -> %.1f m)" % [gap_before, gap_after])
		"haste":
			var who = ally if a.cast_range > 0.0 else p
			_check(who.haste_time > 0.0 and who.current_move_speed() > who.move_speed, label + ": speeds up %s (%.1f -> %.1f)" % ["the ally" if who == ally else "you", who.move_speed, who.current_move_speed()])
			if a.also_caster and who != p:
				_check(p.haste_time > 0.0, label + ": speeds you up too")
		"blink":
			await _frames(2)
			_check(_flat(p.global_position, me) > 1.0, label + ": teleports you %.1f m" % _flat(p.global_position, me))
		"dash":
			await _wait(0.8)
			_check(_flat(p.global_position, me) > 1.0, label + ": moves you %.1f m" % _flat(p.global_position, me))
		"empower":
			_check(p.bonus_next_attack > 0.0 and p.empower_time > 0.0, label + ": next attack empowered")
		"shield":
			_check(p.shield > 0.0, label + ": shields you (%d)" % int(p.shield))
		"ally_shield":
			_check(ally.shield > 0.0, label + ": shields the ally (%d)" % int(ally.shield))
			if a.also_caster:
				_check(p.shield > 0.0, label + ": shields you too")
		"ally_heal":
			_check(ally.hp > ally_hp_before, label + ": heals the ally (%d -> %d)" % [int(ally_hp_before), int(ally.hp)])
		_:
			_check(false, label + ": unknown kind, not tested")


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
