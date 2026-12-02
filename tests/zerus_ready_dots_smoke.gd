extends Node3D
## Headless test for N48: the Zerus HUD draws its other-form "Ready" dot only
## under learned abilities. Run from the project folder:
##   godot --headless --path . res://tests/zerus_ready_dots_smoke.tscn
## Prints PASS/FAIL lines; exits 1 on any failure.

var failures := 0


func check(ok: bool, description: String) -> void:
	print(("PASS " if ok else "FAIL ") + description)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.reset()
	Game.presentation = false
	Game.world = self
	var c := Champion.new()
	c.apply_data(load("res://data/zerus.tres"), Game.TEAM_BLUE)
	add_child(c)
	for k in ["Q", "W", "E"]:
		check(c.inactive_cooldowns.has(k), "%s has an other-form cooldown" % k)
		check(not ChampionPanel.shows_inactive_dot(c, k), "no Ready dot under unlearned %s at level 1" % k)
	c.ranks.Q = 1
	c._refresh_ability("Q")
	check(ChampionPanel.shows_inactive_dot(c, "Q"), "Ready dot appears once Q is learned")
	check(not ChampionPanel.shows_inactive_dot(c, "W"), "W still has no dot")
	check(not ChampionPanel.shows_inactive_dot(c, "R"), "R has no other-form dot")
	var g := Champion.new()
	g.apply_data(load("res://data/glass.tres"), Game.TEAM_RED)
	add_child(g)
	g.ranks.Q = 1
	check(not ChampionPanel.shows_inactive_dot(g, "Q"), "Voyagers without forms draw no dot")
	print("Zerus ready dots failures: %d" % failures)
	get_tree().quit(1 if failures > 0 else 0)
