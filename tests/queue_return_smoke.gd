extends Node

var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)


func _ready() -> void:
	empty_custom()
	print("queue_return_smoke: ", failures, " failures")
	get_tree().quit(int(failures > 0))


func empty_custom() -> void:
	var s := DedicatedServer.new()
	s.is_server = true
	s.accounts = GameAccountService.new()
	s.accounts.mode = "required"
	s.accounts.instance_name = "beta"
	s.accounts.tickets.audiences.append("localhost")
	s.map_id = "prime"
	s.team_size = 4
	s.comp.team_names[0] = "Home"
	s._read_args()
	s.world_ready(self)
	for keep in ["event", "reserved", "local", "referee", "replacement", "empty"]:
		s.comp.event_match = "cup" if keep == "event" else ""
		s._held_seats = {"pilot": [1, 0]} if keep == "reserved" else {}
		s._referees = {9: true} if keep == "referee" else {}
		s._account_replacement = keep == "replacement"
		s.idle_timeout = 60 if keep == "local" else 0
		s.comp.set_rules({"draft": "tournament", "team_names": ["Away"], "series": 3, "pauses": true})
		s.team_size = 2
		s.map_id = "delta"
		s._build_seats()
		s._spectators[8] = {"name": "Watcher"}
		s._on_peer_disconnected(8)
		if keep != "empty":
			check(s._tournament(), keep + " keeps its lobby")
	check(s.is_free_for_queue(), "empty tournament lobby advertises again")
	check(s.comp.series_length == 1 and not s.comp.pauses_always and s.comp.team_names[0] == "Home", "startup rules restored")
	check(s.map_id == "prime" and s._seats.size() == 2 and s._seats[0].size() == 4, "startup seats restored")
	s.comp.draft_format = "tournament"
	s._peers[7] = {"name": "Pilot", "team": 0, "seat": 0, "champ": null}
	s._on_peer_disconnected(7)
	check(s.is_free_for_queue(), "last player leaving restores the queue")
	s.accounts.free()
	s.free()
