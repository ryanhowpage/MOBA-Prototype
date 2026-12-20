extends "res://net/server_main.gd"
## Test-only server (tests/reactor_watch_server.tscn -- --quick-draft --port=N,
## default map The Spire, or --map=delta) for tests/reactor_watch_client.tscn:
## the real server, but the map's capture objective (The Spire's Beacon, The
## Delta's Reactor) opens 4 s into the match instead of minutes in.


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "", pages: Array = []) -> void:
	super.start_drafted_match(per_team, picks, spells, map, pages)
	_open_soon.call_deferred()


func _open_soon() -> void:
	var r := Game.reactor()
	if r == null:
		push_warning("TEST SERVER: this map has no capture objective")
		return
	r.opens_at = Game.match_time + 4.0
	print("TEST SERVER: the capture objective opens at %.1f s" % r.opens_at)
