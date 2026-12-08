extends "res://tests/stat_points_server.gd"
## Paired with tests/truss_online_client.tscn. A normal server that levels
## Truss to the cap (stat_points_server) so the client can build everything.
## Run: godot --headless --path . res://tests/truss_online_server.tscn -- --quick-draft --map=prime --port=N


func _boot() -> void:
	# The single client occupies the first Blue seat and needs Truss for every cast.
	DedicatedServer.instance(get_tree())._first_team = Game.TEAM_BLUE
	super._boot()
