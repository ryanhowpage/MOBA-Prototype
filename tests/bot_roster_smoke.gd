extends Node
## Headless bot soak test for the whole roster. Run from the project folder:
##   godot --headless --path . res://tests/bot_roster_smoke.tscn
## Plays 3v3 bot matches at 4x speed, rotating every champion in res://data/
## through the bot slots, and checks that every bot casts at least MIN_CASTS
## of its three basic abilities (it prints the ones it skipped, with their kind),
## nobody ends up off the map or with broken health, and the match keeps going.
## Watch the output for SCRIPT ERROR lines too.
## Add `-- names=capcom,rover` for a short run with only those Voyagers (they
## fill all five bot slots, repeating).
## Prints PASS/FAIL lines and exits with code 1 if anything failed.

const GAME_SECONDS := 70.0
## Bots that haven't cast yet by GAME_SECONDS (on the bigger maps a bot can
## spend that long walking without meeting an enemy) get more time, in steps,
## up to this much game time in all. On The Spire the last bot jungles in its
## own home yard, so it can take minutes to meet its first enemy.
const MAX_GAME_SECONDS := 480.0
## Basic abilities (Q, W, E) every bot must have used. Some kinds only fire in
## a narrow moment (a shield when hurt, a dash to escape), so not all three.
const MIN_CASTS := 2
const EXTRA_STEP := 10.0
const SPEED := 4.0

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


func _run() -> void:
	var champions := ChampionSelect.find_champions()
	# The player's Voyager idles; with names= it is one outside the list.
	var idler = null
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("names="):
			var want := arg.substr(6).split(",")
			var others := champions.filter(func(d): return not d.resource_path.get_file().get_basename() in want)
			idler = others[0] if not others.is_empty() else null
			champions = champions.filter(func(d): return d.resource_path.get_file().get_basename() in want)
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var old_blue := setup.blue_team.duplicate()
	var old_red := setup.red_team.duplicate()
	# Five bots per match (two allies, three enemies); the player idles.
	var i := 0
	while i < champions.size():
		var group: Array = []
		for j in 5:
			group.append(champions[(i + j) % champions.size()])
		i += 5
		setup.blue_team = [idler if idler != null else champions[(i + 7) % champions.size()], group[0], group[1]]
		setup.red_team = [group[2], group[3], group[4]]
		await _play(group)
	setup.blue_team = old_blue
	setup.red_team = old_red
	Engine.time_scale = 1.0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _play(group: Array) -> void:
	var names := PackedStringArray()
	for d in group:
		names.append(d.display_name)
	print("\n== Bots: %s" % ", ".join(names))
	Game.picked_champion = load("res://data/match_setup.tres").blue_team[0]
	Game.picked_team_size = 3
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://main.tscn")
	for f in 5:
		await get_tree().process_frame
	# Abilities start unlearned (one skill point per level), so start everyone
	# at level 4 to give the bots one rank in each basic ability to play with.
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion:
			while u.level < 4:
				u.gain_xp(u.xp_to_next())
	Engine.time_scale = SPEED
	await get_tree().create_timer(GAME_SECONDS / SPEED, true, false, true).timeout
	var played := GAME_SECONDS
	while played < MAX_GAME_SECONDS and _bots_without_casts() > 0:
		await get_tree().create_timer(EXTRA_STEP / SPEED, true, false, true).timeout
		played += EXTRA_STEP
	if played > GAME_SECONDS:
		print("(played %d game seconds so every bot could use its abilities)" % int(played))
	Engine.time_scale = 1.0
	for u in Game.units:
		if not (is_instance_valid(u) and u.is_champion) or u.is_player:
			continue
		var cast := _basic_casts(u)
		var skipped := PackedStringArray()
		for k in ["Q", "W", "E"]:
			if not u.seen_abilities.has(k):
				skipped.append("%s %s (%s)" % [k, u.base_abilities[k].display_name, u.base_abilities[k].kind])
		_check(cast >= MIN_CASTS, "%s (%s) cast %d of 3 basic abilities%s" % [u.data.display_name, "blue" if u.team == Game.TEAM_BLUE else "red", cast,
			"" if skipped.is_empty() else ", skipped " + ", ".join(skipped)])
		var p: Vector3 = u.global_position
		_check(absf(p.x) <= Game.map_half.x + 0.01 and absf(p.z) <= Game.map_half.y + 0.01 and is_finite(u.hp) and u.hp <= u.max_hp + 0.01, "%s stays on the map with sane health" % u.data.display_name)


## Living or dead bot champions that haven't cast MIN_CASTS basic abilities yet.
func _bots_without_casts() -> int:
	var n := 0
	for u in Game.units:
		if is_instance_valid(u) and u.is_champion and not u.is_player and _basic_casts(u) < MIN_CASTS:
			n += 1
	return n


## How many of Q, W and E the other team has seen `u` use.
func _basic_casts(u) -> int:
	var n := 0
	for k in ["Q", "W", "E"]:
		if u.seen_abilities.has(k):
			n += 1
	return n
