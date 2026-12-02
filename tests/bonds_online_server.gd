extends "res://net/server_main.gd"
## Test-only server (tests/bonds_online_server.tscn -- --quick-draft --port=N)
## for tests/bonds_online_client.tscn: a normal dedicated server that seats
## Capcom next to whoever drafted Summit, so that team has the Beacon pair
## bond (passive, on all match). Everything else is the real server.

const SUMMIT := "res://data/summit.tres"
const CAPCOM := "res://data/capcom.tres"


func start_drafted_match(per_team: int, picks: Array, spells: Array = [], map := "") -> void:
	for row in picks:
		var paths: Array = row.map(func(c): return c.resource_path if c != null else "")
		var at := paths.find(SUMMIT)
		if at < 0 or paths.has(CAPCOM):
			continue
		# Take Capcom off any other team, then seat it next to Summit.
		for other in picks:
			for i in other.size():
				if other[i] != null and other[i].resource_path == CAPCOM:
					other[i] = load("res://data/regolith.tres")
		row[(at + 1) % row.size()] = load(CAPCOM)
	super.start_drafted_match(per_team, picks, spells, map)
