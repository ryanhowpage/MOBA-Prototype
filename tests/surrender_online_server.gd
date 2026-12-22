extends "res://net/server_main.gd"
## Test-only server (tests/surrender_online_server.tscn): a normal dedicated
## server whose surrender votes open --surrender-after=SECONDS into the match
## (default 15) instead of at 15:00, for tests/surrender_online_client.gd.

var _after := 15.0


func _boot() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--surrender-after="):
			_after = a.get_slice("=", 1).to_float()
	super._boot()


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	var net := DedicatedServer.instance(get_tree())
	if net.surrender != null:
		var r: SurrenderRules = (load(SurrenderRules.PATH) as SurrenderRules).duplicate()
		r.earliest_seconds = _after
		net.surrender.rules = r
	super.start_drafted_match(per_team, picks, spells, map, pages)
