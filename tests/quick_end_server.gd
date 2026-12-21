extends "res://net/server_main.gd"
## Test-only server (tests/quick_end_server.tscn): a normal dedicated server
## whose match ends (blue wins) --end-after=SECONDS after it starts (after
## the draft), so the end-of-match banner and the return to the lobby can be
## tested quickly.

var _end_after := 15.0


func _boot() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--end-after="):
			_end_after = a.get_slice("=", 1).to_float()
	super._boot()


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	super.start_drafted_match(per_team, picks, spells, map, pages)
	get_tree().create_timer(_end_after).timeout.connect(func() -> void:
		if is_inside_tree() and not Game.game_over:
			Game.end_match(Game.TEAM_BLUE))
