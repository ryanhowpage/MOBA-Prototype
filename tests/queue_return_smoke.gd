extends Node

var failures := 0


func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", label)


func _ready() -> void:
	empty_custom()
	repeat_watch_series()
	substitute()
	late_load()
	ping_privacy()
	draft_grace()
	slow_load_rejoin()
	guest_handover()
	for guest in [true, false]:
		for state in ["live", "team", "referee", "countdown", "disconnect", "missing", "draft"]:
			tournament_handover(guest, state)
	expected_match()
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
	s.spectator_delay = 12.0
	s._read_args()
	s.spectator_delay = 600.0
	s.comp.first_team = 1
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
	check(s.spectator_delay == 12.0 and s.comp.first_team == -1, "referee overrides cleared")
	check(s.is_free_for_queue(), "empty tournament lobby advertises again")
	check(s.comp.series_length == 1 and not s.comp.pauses_always and s.comp.team_names[0] == "Home", "startup rules restored")
	check(s.map_id == "prime" and s._seats.size() == 2 and s._seats[0].size() == 4, "startup seats restored")
	s.comp.draft_format = "tournament"
	s._peers[7] = {"name": "Pilot", "team": 0, "seat": 0, "champ": null}
	check(s.is_lobby_waiting(), "custom tournament gets queue warning")
	s._referees[9] = true
	check(not s.is_open_to_queue(), "referee keeps tournament private")
	s._referees.clear()
	s._on_peer_disconnected(7)
	check(s.is_free_for_queue(), "last player leaving restores the queue")
	for bots in [false, true]:
		s.comp.draft_format = "tournament"
		s.phase = s.PHASE_SELECTION
		s._selection = {"holder": 0}
		s._selection_bots_only = bots
		if bots:
			s._spectators[7] = {"name": "Watcher"}
		else:
			s._peers[7] = {"name": "Pilot", "team": 0, "seat": 0, "champ": null}
		s._on_peer_disconnected(7)
		check(s._selection.is_empty() and s.is_free_for_queue() and not s._tournament(), "empty selection cancelled")
	s.phase = s.PHASE_DRAFT
	s.draft = Draft.new()
	s.draft.setup(s.draft_rules, 2, 1, ChampionSelect.find_champions(), 0, 123)
	s._return_watchers["guest:viewer"] = 1
	s._peers[7] = {"name": "Pilot", "team": 0, "seat": 0, "champ": null}
	s._on_peer_disconnected(7)
	check(s.phase == s.PHASE_LOBBY and s._return_seats.is_empty() and s._return_watchers.is_empty(), "abandoning a draft clears returns before the map changes")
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


class LocalRPC extends MultiplayerAPIExtension:
	var states := {}

	func _get_remote_sender_id() -> int:
		return 7

	func _rpc(_peer: int, _object: Object, _method: StringName, _args: Array) -> Error:
		if _method == &"_draft":
			states[_peer] = _args[0]
		return OK


func repeat_watch_series() -> void:
	var s := DedicatedServer.new()
	s.name = "SeriesFixture"
	var path := NodePath(str(get_path()) + "/SeriesFixture")
	get_tree().set_multiplayer(LocalRPC.new(), path)
	add_child(s)
	s.is_server = true
	s._build_seats()
	s._spectators[7] = s._new_spectator("Watcher", 0)
	for length in [1, 3, 5]:
		s.comp.set_rules({"series": length})
		s.comp.series_over = true
		s._watch_bots = false
		s._spectators[7].tokens = 9.0
		s.rpc_lobby_start()
		check(s._watch_bots and s._watch_series == (length > 1), "restart Watch Bots best of %d" % length)
	s.free()
	get_tree().set_multiplayer(null, path)


class Pilot extends RefCounted:
	var team := 0
	var is_champion := true
	var player_name := ""
	var unit_name := "Pilot"
	var data = null

	func stop() -> void:
		pass


var takeovers := 0


func take_bot(_champ) -> void:
	takeovers += 1


func late_load() -> void:
	var s := DedicatedServer.new()
	s.name = "LoadFixture"
	var path := NodePath(str(get_path()) + "/LoadFixture")
	get_tree().set_multiplayer(LocalRPC.new(), path)
	add_child(s)
	s.is_server = true
	s.world = self
	s.phase = s.PHASE_MATCH
	s._load_left = -1.0
	var pilot := Pilot.new()
	pilot.set_meta("bot_slot", 0)
	Game.units.append(pilot)
	s._peers[7] = {"name": "Pilot", "team": 0, "seat": 0, "champ": null, "loaded": false, "account": "alpha"}
	s._assign_champion(7)
	check(takeovers == 0 and not pilot.has_meta("human_peer") and s._accounts_here(true).is_empty(), "late loader keeps substitute until ack")
	s.rpc_loaded()
	s.rpc_loaded()
	check(takeovers == 1 and pilot.get_meta("human_peer", 0) == 7 and s._accounts_here(true) == ["alpha"], "one takeover after ack")
	s.comp.draft_format = "tournament"
	s._account_replacement = true
	s._on_peer_disconnected(7)
	check(s.comp.paused and s._held_seats.has("@alpha") and not pilot.has_meta("human_peer"), "replacement pauses and holds the seat")
	Game.paused = false
	Game.units.erase(pilot)
	s.free()
	get_tree().set_multiplayer(null, path)


class GraceServer extends DedicatedServer:
	var cancelled := []

	func _call_off(reason: String, who: Array, _message: String) -> void:
		cancelled = [reason, who]


func draft_grace() -> void:
	for status in ["absent", "loading", "loaded"]:
		var back: bool = status != "absent"
		var s := GraceServer.new()
		s.ranked = RankedMatch.new()
		s.ranked.players = {"missing": {}, "present": {}}
		s.ranked.is_loaded = true
		s.phase = s.PHASE_DRAFT
		s._peers[9] = {"account": "present", "loaded": false}
		s._ranked_process(4.0)
		s.phase = s.PHASE_MATCH
		s._load_left = 60.0
		s._ranked_process(40.0)
		check(s.cancelled.is_empty(), "no early draft penalty")
		if back:
			s._peers[7] = {"account": "missing", "loaded": status == "loaded"}
		s._ranked_process(1.0)
		check(s.cancelled == ([] if back else ["draft", ["missing"]]), "draft grace during load: " + status)
		s._ranked_process(45.0)
		check(s.cancelled == ([] if back else ["draft", ["missing"]]), "ordinary loaders get their normal deadline")
		s.ranked.free()
		s.free()


class RejoinServer extends DedicatedServer:
	func _broadcast_lobby() -> void:
		pass

	func _check_join_build(_peer_id: int, _build: String, _data_hash: String) -> bool:
		return true

	func _admit_account(_peer_id: int, _ticket: String) -> Dictionary:
		return {"account": "alpha", "name": "Pilot"}


func slow_load_rejoin() -> void:
	# E125: a seven-second load can inflate the first retry to seven
	# seconds. If it is lost too, ENet doubles the next wait.
	var s := RejoinServer.new()
	check(s.PEER_TIMEOUT_MS > 7000 + 14000 and s.PEER_TIMEOUT_MIN_MS == 10000,
		"post-load retries have time without raising the minimum for silent peers")
	s.name = "RejoinFixture"
	var path := NodePath(str(get_path()) + "/RejoinFixture")
	get_tree().set_multiplayer(LocalRPC.new(), path)
	add_child(s)
	s.is_server = true
	s.phase = s.PHASE_MATCH
	s._seats = [[8], [9]]
	s._peers[8] = {"account": "alpha", "name": "Pilot", "team": 0, "seat": 0, "champ": null}
	s._pending[7] = 0.0
	s.rpc_hello(s.PROTOCOL_VERSION)
	check(s._seats[0][0] == 7 and not s._peers.has(8) and s._account_peer(s._peers, "alpha") == 7,
		"returning account replaces a still-connected peer in a full match")
	s._on_peer_disconnected(8)
	check(s._seats[0][0] == 7, "old disconnect cannot evict the replacement")
	s.free()
	get_tree().set_multiplayer(null, path)


class GuestServer extends RejoinServer:
	func _admit_account(_peer_id: int, _ticket: String) -> Dictionary:
		return {}


func guest_handover() -> void:
	var proof := "0123456789abcdef".repeat(2)
	var spells := ["jammer", "revive"]
	for mode in ["match", "draft", "tournament"]:
		var selecting: bool = mode == "draft"
		var s := GuestServer.new()
		s.name = "GuestFixture"
		var path := NodePath(str(get_path()) + "/GuestFixture")
		get_tree().set_multiplayer(LocalRPC.new(), path)
		add_child(s)
		s.is_server = true
		s.phase = s.PHASE_DRAFT if selecting else s.PHASE_MATCH
		s._seats = [[8], [9]]
		s._peers[8] = {"name": "Pilot", "team": 0, "seat": 0, "champ": null, "guest_proof": proof}
		if selecting:
			s.draft = Draft.new()
			s.draft.setup(s.draft_rules, 2, 1, ChampionSelect.find_champions(), 0, 123)
			s.draft.set_human(0, 0, true, 8, "Pilot")
			s.draft.set_spells(0, 0, spells)
		elif mode == "tournament":
			s.comp.draft_format = Competition.FORMAT_TOURNAMENT
		else:
			for invalid in ["z".repeat(32), "+" + proof.left(31)]:
				s._peers[8].guest_proof = invalid
				s._pending[7] = 0.0
				s.rpc_hello(s.PROTOCOL_VERSION, "Pilot", "", "", "", "guest:" + invalid)
				check(s._seats[0][0] == 8, "even a matching malformed proof cannot take a seat")
			s._peers[8].guest_proof = proof
			for ticket in ["", "guest:" + proof.left(31) + "0", "guest:" + proof + "0"]:
				s._pending[7] = 0.0
				s.rpc_hello(s.PROTOCOL_VERSION, "Pilot", "", "", "", ticket)
				check(s._seats[0][0] == 8 and not s._peers.has(7), "name or incorrect proof cannot replace a guest")
			s._peers[8].account = "alpha"
			s._pending[7] = 0.0
			s.rpc_hello(s.PROTOCOL_VERSION, "Pilot", "", "", "", "guest:" + proof)
			check(s._seats[0][0] == 8, "guest proof cannot replace an account")
			s._peers[8].erase("account")
			s._pending[7] = 0.0
			s.rpc_spectate(s.PROTOCOL_VERSION, "Viewer", "", "", "", "guest:" + proof)
			check(s._spectators.has(7) and s._seats[0][0] == 8, "spectating with proof leaves the player seated")
			s._on_peer_disconnected(7)
		s._pending[7] = 0.0
		s.rpc_hello(s.PROTOCOL_VERSION, "Renamed", "", "", "", "guest:" + proof)
		check(s._seats[0][0] == 7 and not s._peers.has(8), "E127 guest reclaims occupied seat in " + mode)
		s._on_peer_disconnected(8)
		check(s._seats[0][0] == 7, "old guest disconnect leaves replacement seated")
		check(s._held_seats.is_empty(), "handover leaves no stale seat reservation")
		if selecting:
			check(s.draft != null and s.draft.seats[0][0].peer == 7 and s.draft.seats[0][0].spells == spells,
				"guest handover preserves Voyager select loadout")
		s.free()
		get_tree().set_multiplayer(null, path)


func tournament_handover(guest: bool, state: String) -> void:
	var s: RejoinServer = GuestServer.new() if guest else RejoinServer.new()
	s.name = "TournamentFixture"
	var path := NodePath(str(get_path()) + "/TournamentFixture")
	get_tree().set_multiplayer(LocalRPC.new(), path)
	add_child(s)
	s.is_server = true
	s.comp.draft_format = Competition.FORMAT_TOURNAMENT
	s.phase = s.PHASE_DRAFT if state == "draft" else s.PHASE_MATCH
	s._seats = [[8], [9]]
	s._leader = 8
	var proof := "ab".repeat(16)
	s._peers[8] = {"name": "Pilot", "team": 0, "seat": 0, "champ": null, "loaded": true}
	s._peers[9] = {"name": "Other", "team": 1, "seat": 0, "champ": null, "loaded": true, "joined_at": 1}
	if guest:
		s._peers[8].guest_proof = proof
	else:
		s._peers[8].account = "alpha"
	var pilot := Pilot.new()
	if state == "draft":
		s.draft = Draft.new()
		s.draft.setup(s.draft_rules, 2, 1, ChampionSelect.find_champions(), 0, 123)
		s.draft.set_human(0, 0, true, 8, "Pilot")
		s.draft.set_human(1, 0, true, 9, "Other")
		s.draft.set_spells(0, 0, ["jammer", "revive"])
	else:
		s.world = self
		if state != "missing":
			pilot.set_meta("bot_slot", 0)
			pilot.set_meta("human_peer", 8)
			Game.units.append(pilot)
			s._peers[8].champ = pilot
		if state == "live":
			s.surrender = SurrenderVote.new()
			s.surrender.start(0, 8, "Pilot", 3600.0)
			s.surrender.cast(0, 8, guest)
		elif state == "disconnect":
			s._pause_for_disconnect("Pilot")
		elif state != "missing":
			s.comp.try_pause(0, "Official" if state == "referee" else "Pilot", state == "referee")
			if state == "countdown":
				s.comp.try_resume(0, false)
				s.comp.tick(0.5)
			s._set_frozen(true)
	var before := [s.comp.paused, s.comp.paused_team, s.comp.paused_by, s.comp.pause_reason, s.comp.resume_left, Game.paused]
	s._pending[7] = 0.0
	s.rpc_hello(s.PROTOCOL_VERSION, "Pilot", "", "", "", "guest:" + proof if guest else "")
	s._on_peer_disconnected(8)
	var label := ("guest " if guest else "account ") + state
	check(s._leader == 7 and s._seats[0][0] == 7 and s._held_seats.is_empty(), label + " retains leadership and seat")
	if state == "missing":
		check(s.comp.paused and s.comp.pause_reason == "disconnect", label + " pauses without a Voyager")
	else:
		if state == "live":
			check(s.comp.paused and s.comp.pause_reason == "disconnect" and Game.paused, label + " pauses while the player loads")
		else:
			check(before == [s.comp.paused, s.comp.paused_team, s.comp.paused_by, s.comp.pause_reason, s.comp.resume_left, Game.paused], label + " preserves pause")
		if state == "draft":
			check(s.draft.seats[0][0].peer == 7 and s.draft.seats[0][0].spells == ["jammer", "revive"], label + " preserves loadout")
		else:
			check(s._peers[7].champ == pilot, label + " gets Voyager")
		if state == "live":
			check(s.surrender.view(0, [7], 3600.0, 7).mine == ("yes" if guest else "no") and s.surrender.view(0, [8], 3600.0, 8).mine == "", label + " transfers ballot")
		if state in ["team", "disconnect"]:
			check(s._request_resume(7, 0) == "" and s.comp.resume_left > 0.0, label + " can resume")
	s._set_frozen(false)
	Game.units.erase(pilot)
	s.free()
	get_tree().set_multiplayer(null, path)


class HelloServer extends DedicatedServer:
	var result := ""

	func _disconnect_account(_peer_id: int, why: String) -> void:
		result = why

	func _check_join_build(_peer_id: int, _build: String, _data_hash: String) -> bool:
		result = "ordinary handshake"
		return false


func expected_match() -> void:
	var s := HelloServer.new()
	s.accounts = GameAccountService.new()
	s._peers[7] = {"account": "alpha", "issued": 1}
	s.accounts.tickets.valid_after["alpha"] = 2
	s._kick_revoked_accounts()
	check(s.result.begins_with("You were signed out."), "revocation without ban")
	s.accounts.tickets.banned["alpha"] = true
	s._kick_revoked_accounts()
	check(s.result == "This account is banned.", "ban notice")
	s._peers.clear()
	s.accounts.free()
	s.accounts = null
	s.name = "HelloFixture"
	var path := NodePath(str(get_path()) + "/HelloFixture")
	get_tree().set_multiplayer(LocalRPC.new(), path)
	add_child(s)
	s.is_server = true
	for current in ["", "other", "assigned"]:
		if current != "":
			s.ranked = RankedMatch.new(RankedMatch.UNRANKED)
			s.ranked.id = current
		s._pending[7] = 0.0
		s.result = ""
		s.rpc_hello(s.PROTOCOL_VERSION, "Pilot", "", "", "", "", "assigned")
		check(s.result == ("ordinary handshake" if current == "assigned" else "That match is no longer running."), "queue hello on " + current)
		if s.ranked != null:
			s.ranked.free()
			s.ranked = null
	s._pending[7] = 0.0
	s.rpc_hello(s.PROTOCOL_VERSION)
	check(s.result == "ordinary handshake", "ordinary joins unchanged")
	s.free()
	get_tree().set_multiplayer(null, path)


func give_bot(_champ) -> void:
	check(false, "no tournament bot")


func ping_privacy() -> void:
	var s := DedicatedServer.new()
	s.name = "PingFixture"
	var path := NodePath(str(get_path()) + "/PingFixture")
	var capture := LocalRPC.new()
	get_tree().set_multiplayer(capture, path)
	add_child(s)
	s.is_server = true
	s.phase = s.PHASE_DRAFT
	s.ranked = RankedMatch.new()
	s.draft = Draft.new()
	s.draft.setup(s.draft_rules, 2, 2, ChampionSelect.find_champions(), 0, 123)
	s.draft.phase = Draft.PHASE_FINAL
	s.draft.jammer_enabled = true
	s.draft.jammer_left = 5
	for i in 2:
		var nick: String = ["Ann", "Bob"][i]
		s.draft.set_human(0, i, true, 7 + i, nick)
		s._peers[7 + i] = {"account": nick, "team": 0, "seat": i, "tokens": 1.0}
		s.ranked.players[nick] = {"name": nick, "team": 0, "seat": i, "pair": 0}
	s.rpc_draft_jammer_ping(0)
	check(capture.states.size() == 2, "both teammates get the ping")
	for id in capture.states:
		var row: Dictionary = capture.states[id]
		check(row.has("held") and row.teams[0][8 - id].name == "Player %d" % (9 - id), "ping hides other player")
	s.ranked.free()
	s.free()
	get_tree().set_multiplayer(null, path)
