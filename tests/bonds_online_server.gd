extends "res://net/server_main.gd"
## Test-only server (tests/bonds_online_server.tscn -- --quick-draft --port=N)
## for tests/bonds_online_client.tscn: a normal dedicated server that seats
## the human player as Summit, with Capcom beside them, so that team has the
## Beacon pair bond (passive, on all match). Everything else is the real
## server.
## Bots draft at random and can ban or take Summit before the player's turn,
## so the player's own pick is swapped for Summit here once the draft ends;
## without that the client test failed about 1 run in 20.

const SUMMIT := "res://data/summit.tres"
const CAPCOM := "res://data/capcom.tres"


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "") -> void:
	var net := DedicatedServer.instance(get_tree())
	for id in net._peers:
		var p: Dictionary = net._peers[id]
		if p.team < picks.size() and p.seat < picks[p.team].size():
			_seat(picks, p.team, p.seat, SUMMIT)
			if picks[p.team].size() > 1:
				_seat(picks, p.team, (p.seat + 1) % picks[p.team].size(), CAPCOM)
	super.start_drafted_match(per_team, picks, spells, map)


## Puts the Voyager at `path` in `picks[team][seat]`, giving any other seat
## that had it a Voyager nobody picked.
func _seat(picks: Array, team: int, seat: int, path: String) -> void:
	for t in picks.size():
		for i in picks[t].size():
			if (t != team or i != seat) and picks[t][i] != null and picks[t][i].resource_path == path:
				picks[t][i] = _unpicked(picks)
	picks[team][seat] = load(path)


## A Voyager in no seat, never Summit or Capcom.
func _unpicked(picks: Array) -> ChampionData:
	var used := {SUMMIT: true, CAPCOM: true}
	for row in picks:
		for c in row:
			if c != null:
				used[c.resource_path] = true
	for c in ChampionSelect.find_champions():
		if not used.has(c.resource_path):
			return c
	return load("res://data/regolith.tres")
