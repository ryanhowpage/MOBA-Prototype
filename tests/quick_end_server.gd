extends "res://net/server_main.gd"
## Test-only server (tests/quick_end_server.tscn): a normal dedicated server
## whose match ends (blue wins) --end-after=SECONDS after it starts (after
## the draft), so the end-of-match banner and the return to the lobby can be
## tested quickly. --knockout-after=SECONDS (The Delta) knocks red out first.
## With --by-surrender red gives up instead, so its buildings leave the map.

var _end_after := 15.0
var _knockout_after := -1.0


func _boot() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--end-after="):
			_end_after = a.get_slice("=", 1).to_float()
		elif a.begins_with("--knockout-after="):
			_knockout_after = a.get_slice("=", 1).to_float()
	super._boot()


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	super.start_drafted_match(per_team, picks, spells, map, pages)
	get_tree().create_timer(_end_after).timeout.connect(func() -> void:
		if is_inside_tree() and not Game.game_over:
			if "--by-surrender" in OS.get_cmdline_user_args():
				# As long as in a real match (--quick-draft cuts it to 10 s).
				DedicatedServer.instance(get_tree()).draft_rules.results_time = 30.0
				Game.eliminate_team(Game.TEAM_RED, Game.TEAM_BLUE)
			else:
				Game.end_match(Game.TEAM_BLUE))
	if _knockout_after >= 0.0:
		get_tree().create_timer(_knockout_after).timeout.connect(func() -> void:
			if is_inside_tree() and not Game.game_over:
				Game.eliminate_team(Game.TEAM_RED, Game.TEAM_BLUE))
