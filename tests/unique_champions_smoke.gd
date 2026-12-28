extends Node
## Headless test: each champion plays at most once per match (no mirror picks),
## in 5v5 sizes and 3v3v3. Run from the project folder:
##   godot --headless --path . res://tests/unique_champions_smoke.tscn
## Checks MatchSetup.match_lineups for every player pick at every size, with
## random bot picks (including picks of a champion on another team), then
## starts real 5v5 and 3v3v3 matches with a champion from red's roster
## (so red must replace it) and checks the spawned champions are all different.
## Prints PASS/FAIL lines; exits 1 on any failure.

var _failures := 0


func _ready() -> void:
	_start.call_deferred()


func _start() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	await _run()
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _unique(lineups: Array) -> bool:
	var seen := {}
	for list in lineups:
		for d in list:
			if d == null or seen.has(d.resource_path):
				return false
			seen[d.resource_path] = true
	return true


func _run() -> void:
	var setup: MatchSetup = load("res://data/match_setup.tres")
	var pool := ChampionSelect.find_champions()
	_check(pool.size() >= 10, "at least 10 Voyagers to choose from (%d)" % pool.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	print("\n== Lineups")
	var bad := 0
	var wrong_size := 0
	var lost_pick := 0
	var lost_bot := 0
	for three in [false, true]:
		var teams: Array = [0, 1, 2] if three else [0, 1]
		var sizes: Array = [3] if three else [1, 2, 3, 4, 5]
		for size in sizes:
			for pick in pool:
				for trial in 6:
					var overrides := [[], [], []]
					for t in teams:
						for i in 5:
							overrides[t].append(pool[rng.randi() % pool.size()] if rng.randf() < 0.3 else null)
					var lineups := setup.match_lineups(teams, pick, size, overrides, pool)
					if not _unique(lineups):
						bad += 1
					for t in teams:
						if lineups[t].size() != size:
							wrong_size += 1
					if lineups[0][0] != pick:
						lost_pick += 1
					# The first bot pick (in team order) that isn't the player's champion is honored.
					var claimed := {pick.resource_path: true}
					for t in teams:
						for i in size:
							var o = overrides[t][i]
							if o == null or (t == 0 and i == 0) or claimed.has(o.resource_path):
								continue
							claimed[o.resource_path] = true
							if lineups[t].find(o) < 0:
								lost_bot += 1
	_check(bad == 0, "no Voyager twice in a match, any size or pick (%d bad)" % bad)
	_check(wrong_size == 0, "every team is full (%d short)" % wrong_size)
	_check(lost_pick == 0, "your pick is always yours (%d lost)" % lost_pick)
	_check(lost_bot == 0, "an uncontested bot pick plays for its team (%d dropped)" % lost_bot)
	var red_pick = setup.red_team[0]
	var classic := setup.match_lineups([0, 1], red_pick, 5, [], pool)
	_check(classic[0][0] == red_pick and classic[1].find(red_pick) < 0, "picking a Voyager on red's roster takes it off red")

	print("\n== Random bots on The Delta")
	var kept := [[null, pool[3], null, pool[9], null], [null, null, null, null, null], [pool[5], null, null, null, null]]
	var seen := {}
	var random_ok := true
	for trial in 40:
		var lineups := setup.match_lineups([0, 1, 2], red_pick, 3, kept, pool, true)
		random_ok = random_ok and _unique(lineups) and lineups.all(func(l): return l.size() == 3) \
			and lineups[0][0] == red_pick and lineups[0][1] == pool[3] and lineups[2][0] == pool[5]
		seen[lineups[1].map(func(d): return d.resource_path)] = true
	_check(random_ok, "your pick and your bot picks stay, and nobody plays twice")
	_check(seen.size() > 30, "the seats left on Auto change every match (%d of 40 red teams differ)" % seen.size())

	print("\n== Real matches")
	for three in [false, true]:
		setup.mode = MatchSetup.Mode.THREE_TEAMS if three else MatchSetup.Mode.CLASSIC
		Game.picked_champion = red_pick
		Game.picked_team_size = 5
		Game.picked_bot_champions = [[], [], []]
		get_tree().change_scene_to_file("res://main.tscn")
		for i in 6:
			await get_tree().process_frame
		var by_team := [[], [], []]
		for u in Game.units:
			if is_instance_valid(u) and u is Champion and u.data != null:
				by_team[u.team].append(u.data)
		var label := "3v3v3" if three else "5v5"
		var count := 9 if three else 10
		_check(by_team[0].size() + by_team[1].size() + by_team[2].size() == count, "%s: %d Voyagers spawned" % [label, count])
		_check(_unique(by_team), "%s: every Voyager in the match is different" % label)
		var names := []
		for list in by_team:
			for d in list:
				names.append(d.display_name)
		print("      ", ", ".join(names))
	setup.mode = MatchSetup.Mode.CLASSIC
