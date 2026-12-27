extends Node
## Headless test for The Spire's mode rules (data/modes/spire.tres). Run from
## the project folder:
##   godot --headless --path . res://tests/spire_rules_smoke.tscn
## 1. The Spire loads its own ModeRules; Relay Prime keeps the defaults.
## 2. Pace: shorter respawns, a 6 s recall and the starting gold bonus.
## 3. Waves grow with team size (wave_extra_minions, cannon_every_by_size).
## 4. Overtime: from overtime_seconds every minion comes out super and
##    structures take more damage, more each minute; the kill feed says so once.
## 5. Single player can pick The Spire at 5v5 (Game.picked_map); a plain
##    5v5 still plays Relay Prime.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	reparent(get_tree().root)
	get_tree().root.size = Vector2i(1280, 720)
	await _spire(1)
	await _spire(4)
	Game.picked_map = MatchSetup.MAP_SPIRE
	await _spire(5)
	_check(Game.player != null and Game.player.team == Game.TEAM_BLUE
		and Game.units.filter(func(u): return is_instance_valid(u) and u is Champion).size() == 10,
		"a 5v5 on The Spire spawns ten Voyagers")
	Game.picked_map = ""
	await _prime()
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_team_size = 0
	Game.picked_map = ""
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame


func _load_match(size: int) -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.CLASSIC
	Game.picked_champion = setup.blue_team[0]
	Game.picked_bot_champions = [[], [], []]
	Game.picked_bot_lanes = [[], [], []]
	Game.picked_team_size = size
	get_tree().change_scene_to_file("res://main.tscn")
	await _frames(5)
	for n in get_tree().root.find_children("*", "", true, false):
		if n is BotAI or n is JungleAI:
			n.queue_free()
	await _frames(1)
	# Check the map respawn timer without Second Wind.
	for u in Game.units:
		if u is Champion:
			u.reactor_page = {}
			u.recalculate_stats()


## Clears the lane, sends one wave and returns blue's new minions.
func _one_wave() -> Array:
	for u in Game.units.duplicate():
		if is_instance_valid(u) and u is Minion:
			u.queue_free()
	Game.world._wave_timer = 999.0
	await _frames(2)
	Game.world._spawn_wave()
	await get_tree().create_timer(9.0).timeout
	return Game.units.filter(func(u): return is_instance_valid(u) and u is Minion and u.team == Game.TEAM_BLUE)


func _spire(size: int) -> void:
	print("\n== The Spire %dv%d" % [size, size])
	await _load_match(size)
	var rules := Game.mode_rules()
	_check(Game.map_id == MatchSetup.MAP_SPIRE, "a %dv%d plays The Spire" % [size, size])
	_check(rules.resource_path == Game.SPIRE_RULES_PATH, "The Spire uses its own rules (%s)" % rules.resource_path)
	var me: Champion = Game.player
	_check(me.gold == Shop.starting_gold() + rules.starting_gold_bonus and rules.starting_gold_bonus > 0,
		"Voyagers start with the bonus gold (%d)" % me.gold)
	_check(me.gold == 900, "Voyagers start with 900 gold on The Spire (%d)" % me.gold)
	_check(is_equal_approx(Champion.recall_time(), rules.recall_time) and rules.recall_time < ModeRules.new().recall_time,
		"recall takes %.1f s" % Champion.recall_time())
	me.start_recall()
	_check(is_equal_approx(me.recall_left, rules.recall_time), "a recall starts at that time")
	me.cancel_recall()
	me.level = 10
	me.take_damage(1.0e6, null)
	await _frames(1)
	var want := rules.respawn_base + rules.respawn_per_level * 10
	_check(not me.alive and absf(me.respawn_left - want) < 0.2, "a level 10 death waits %.1f s (want %.1f)" % [me.respawn_left, want])
	me.respawn_left = 0.01
	await _frames(3)

	var extra := ModeRules.by_size(rules.wave_extra_minions, size, 0)
	var wave := await _one_wave()
	var cannons := wave.filter(func(m): return m.kind == "cannon").size()
	_check(wave.size() - cannons == 6 + extra, "a wave has %d lane minions besides cannons (want %d)" % [wave.size() - cannons, 6 + extra])
	_check(wave.all(func(m): return not m.is_super), "before overtime no minion is super")

	print("-- overtime")
	_check(not Game.in_overtime(), "no overtime at %.0f s" % Game.match_time)
	var tower: Tower = Game.map_info[Game.TEAM_RED]["outer"]
	var hp0 := tower.hp
	tower.take_damage(100.0, null)
	var before := hp0 - tower.hp
	Game.match_time = rules.overtime_seconds + 1.0
	_check(Game.in_overtime(), "overtime from %.0f s" % rules.overtime_seconds)
	var hp1 := tower.hp
	tower.take_damage(100.0, null)
	var after := hp1 - tower.hp
	_check(after > before * (rules.overtime_structure_damage_mult - 0.05), "towers take x%.2f damage (%.0f vs %.0f)" % [after / maxf(before, 0.01), after, before])
	Game.match_time = rules.overtime_seconds + 300.0
	var want_mult := rules.overtime_structure_damage_mult + rules.overtime_ramp_per_minute * 5.0
	_check(rules.overtime_ramp_per_minute > 0.0 and is_equal_approx(Game.structure_damage_taken_mult(), want_mult),
		"five minutes in, structures take x%.2f (want x%.2f)" % [Game.structure_damage_taken_mult(), want_mult])
	await _frames(3)
	var feed: KillFeed = null
	for n in get_tree().root.find_children("*", "", true, false):
		if n is KillFeed:
			feed = n
	var lines := 0
	if feed != null:
		for c in feed.get_children():
			if c is Label and c.text.begins_with("Overtime"):
				lines += 1
	_check(lines == 1, "the kill feed announces overtime once (%d)" % lines)
	wave = await _one_wave()
	_check(not wave.is_empty() and wave.all(func(m): return m.is_super), "every overtime minion is super")


func _prime() -> void:
	print("\n== Relay Prime")
	await _load_match(5)
	var rules := Game.mode_rules()
	_check(Game.map_id == MatchSetup.MAP_PRIME, "a 5v5 plays Relay Prime")
	_check(rules.resource_path == "" and rules.overtime_seconds == 0.0, "Relay Prime keeps the default rules")
	_check(is_equal_approx(Champion.recall_time(), ModeRules.new().recall_time), "recall stays %.0f s" % ModeRules.new().recall_time)
	Game.match_time = 4000.0
	_check(not Game.in_overtime(), "and has no overtime")
	var wave := await _one_wave()
	var cannons := wave.filter(func(m): return m.kind == "cannon").size()
	_check(wave.size() - cannons == 6 * Game.lanes.size(), "waves keep 6 lane minions a lane (%d)" % (wave.size() - cannons))
