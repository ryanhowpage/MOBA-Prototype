extends Node

var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)


func _ready() -> void:
	empty_custom()
	substitute()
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


func substitute() -> void:
	var s := DedicatedServer.new()
	s.ranked = RankedMatch.new(RankedMatch.UNRANKED)
	s.phase = s.PHASE_DRAFT
	s._account_replacement = true # retain a one-player fixture through disconnect
	var d := Draft.new()
	s.draft = d
	var pool := ChampionSelect.find_champions().slice(0, 4)
	d.setup(s.draft_rules, 2, 2, pool, 0, 123)
	d.bans[1] = [pool[2], pool[3]]
	var slot := {"team": 0, "seat": 0, "ban": -1}
	d.set_human(0, 0, true, 7, "Pilot")
	d.set_locked(0, 0, {pool[1].resource_path: true})
	s._peers[7] = {"name": "Pilot", "team": 0, "seat": 0, "champ": null}
	s._on_peer_disconnected(7)
	check(d._needs_key(0, 0, pool[1]), "reserved seat retains locks")
	d.seats[0][1].hover = pool[0]
	d._bot_act(slot)
	check(d.seats[0][0].pick == pool[0], "substitute uses only eligible Voyager even when hovered")
	d.seats[0][1].hover = null
	d.seats[0][0].pick = pool[0]
	d._bot_act({"team": 1, "seat": 1, "ban": -1})
	check(d.seats[1][1].pick == pool[1], "unowned bot still picks freely")
	d.phase = Draft.PHASE_FINAL
	d.set_human(0, 0, true, 8, "Pilot")
	var spells := ["jammer", "revive"]
	var page := ReactorPage.recommended("Mage" if pool[0].champion_class != "Mage" else "Tank")
	check(d.set_spells(0, 0, spells) == "" and d.set_reactor_page(0, 0, page) == "", "fixture loadout accepted")
	var expected := d.reactor_page_for(0, 0)
	check(expected != ReactorPage.recommended(pool[0].champion_class), "fixture page differs from default")
	s._peers[8] = {"name": "Pilot", "team": 0, "seat": 0, "champ": null}
	s._on_peer_disconnected(8)
	check(d.spells_for(0, 0) == spells and d.reactor_page_for(0, 0) == expected, "substitute keeps final spells and page")
	d.set_human(1, 0, true, 9, "Custom")
	d.set_spells(1, 0, spells)
	d.set_locked(1, 0, {pool[0].resource_path: true})
	d.set_human(1, 0, false)
	check(d.seats[1][0].spells.is_empty() and d.seats[1][0].locked.is_empty(), "custom seat clears choices")
	s.ranked.free()
	s.free()
