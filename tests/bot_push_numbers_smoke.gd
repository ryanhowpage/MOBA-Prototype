extends Node
## Headless test for the bots' push call. Run from the project folder:
##   godot --headless --path . res://tests/bot_push_numbers_smoke.tscn
## Online and default matches leave Game.picked_team_size at 0; a 5v5 team
## there must still need push_numbers (not push_numbers_small) to push.
## Exits 1 on any failure.

class FakeChamp extends Node:
	var is_champion := true
	var team := 0

var _failures := 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	Game.reset()
	var tune := BotTuning.get_rules()
	var plan := BotTeamPlan.new()
	plan.team = Game.TEAM_BLUE
	var fakes := []
	for t in [Game.TEAM_BLUE, Game.TEAM_RED]:
		for i in 5:
			var c := FakeChamp.new()
			c.team = t
			add_child(c)
			fakes.append(c)
			Game.units.append(c)
			Game.voyagers.append(c)
	Game.picked_team_size = 0
	_check(plan.team_size() == 5, "unset team size counts the team's champions (%d)" % plan.team_size())
	_check(plan.push_need(tune) == tune.push_numbers, "5v5 with team size unset needs push_numbers (%d)" % plan.push_need(tune))
	Game.picked_team_size = 3
	_check(plan.push_need(tune) == tune.push_numbers_small, "a picked 3v3 needs push_numbers_small")
	Game.picked_team_size = 5
	_check(plan.push_need(tune) == tune.push_numbers, "a picked 5v5 needs push_numbers")
	var member = fakes[0]
	plan.squad = [member]
	plan.objective = "push"
	plan.pos = Vector3.RIGHT * 10.0
	plan.give_up()
	_check(not plan.has(member), "Back off from the lost push")
	plan.objective = "defend_structure"
	plan._reset_call()
	_check(plan.has(member), "Answer an immediate defense call")
	plan.objective = "push"
	plan.pos = Vector3.LEFT * 10.0
	_check(plan.has(member), "Another lane can still push")
	plan.pos = Vector3.RIGHT * 10.0 + Vector3.BACK * 8.9
	_check(not plan.has(member), "A structure next door is the same lost fight")
	plan.pos = Vector3.RIGHT * 10.0
	_check(not plan.has(member), "Returning to the same push respects the remaining backoff")
	Game.match_time = plan.backoff_until
	_check(plan.has(member), "The same push reopens when the wait expires")
	for c in fakes:
		Game.units.erase(c)
		Game.voyagers.erase(c)
		c.queue_free()
	Game.picked_team_size = 0
	print("\n%s: %d failure(s)" % ["FAILED" if _failures > 0 else "ALL PASSED", _failures])
	get_tree().quit(1 if _failures > 0 else 0)
