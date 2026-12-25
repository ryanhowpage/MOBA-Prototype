extends Node
## Headless check of camp knowledge and routing without running a match.
class Camp extends JungleCamp:
	var seen := true

	func _spot_seen(_team: int) -> bool:
		return seen


var failures := 0


func _check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _ready() -> void:
	Game.reset()
	var c := Champion.new()
	c.apply_data(load("res://data/glass.tres"), Game.TEAM_BLUE)
	add_child(c)
	c.attack_damage = 500.0
	var bot := JungleAI.new()
	bot.champ = c
	add_child(bot)
	var camp := Camp.new()
	camp.setup(load("res://data/map/minor_camp.tres"), false)
	add_child(camp)
	Game.map_info = {"camps": [camp]}
	for team in Game.teams():
		Game.map_info[team] = {"fountain": Vector3.ZERO if team == c.team else Vector3.RIGHT * 100.0}
	Game.match_time = 500.0
	camp.known_spawn_at[c.team] = -1.0
	camp.seen = false
	_check(bot._known_wait(camp) == 0.0, "An unseen clear does not reveal an empty camp")
	camp.seen = true
	_check(bot._known_wait(camp) == camp.respawn_s, "Seeing it empty starts a one-respawn estimate")
	camp.seen = false
	Game.match_time += camp.respawn_s - 1.0
	_check(bot._known_wait(camp) == 1.0, "The estimate counts down in fog")
	Game.match_time += 1.0
	_check(bot._known_wait(camp) == 0.0 and bot._next_camp() == camp, "The camp returns to the route without new vision")
	_check(not camp.shown_up(c.team) and camp.known_spawn_at[c.team] < 0.0, "The estimate does not change the team's map or timer")
	# A second hidden clear can update the camp's internal timestamp.
	camp._seen_at[c.team] = Game.match_time
	_check(bot._known_wait(camp) == 0.0, "Another unseen clear cannot postpone the visit")
	camp.seen = true
	_check(bot._known_wait(camp) == camp.respawn_s, "A new look at an empty camp starts another estimate")
	camp.known_spawn_at[c.team] = Game.match_time + 7.0
	_check(bot._known_wait(camp) == 7.0, "A witnessed clear takes precedence")
	print("Camp routing failures: ", failures)
	get_tree().quit(1 if failures else 0)
