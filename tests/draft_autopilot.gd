class_name DraftAutopilot
extends Node
## Test helper: plays the online lobby and draft for a test client. Add it as
## a child once DedicatedServer exists. It presses Ready in the lobby, bans
## the first free champion, and locks `champion` (or the first free one if
## that's taken) when it's our turn to pick. With `spells` set, it sends
## those two utility spell ids once the draft starts. Bots draft at random,
## so an enemy bot can take `champion` before our turn: tests compare
## against `locked`, the champion we actually locked, not `champion`.
## Single-client tests that require a particular Voyager should instead run
## tests/first_pick_server.tscn (or extend its script) with --quick-draft.

var net: DedicatedServer
## Resource path of the champion to pick.
var champion := "res://data/flashpoint.tres"
## Press Start as well as Ready (only works for the lobby leader).
var press_start := true
## Optional map for smokes that require a specific Voyager from the full roster.
var requested_map := ""
## Utility spell ids to take (empty: leave the class pair).
var spells: Array = []
## Resource path of the champion we locked in the latest draft ("" before).
var locked := ""
var _spells_sent := false


func _ready() -> void:
	net.lobby_received.connect(_on_lobby)
	net.draft_received.connect(_on_draft)


func _on_lobby(info: Dictionary) -> void:
	if info.get("phase", "") != DedicatedServer.PHASE_LOBBY:
		return
	if requested_map != "" and info.map != requested_map and info.get("admin", false):
		net.send_lobby_settings(requested_map, info.team_size)
		return
	var seat: Dictionary = info.seats[info.team][info.seat]
	if not seat.ready:
		net.send_ready(true)
	if press_start and info.leader == info.you and info.countdown < 0.0:
		net.send_start()


func _on_draft(state: Dictionary) -> void:
	var lobby := net.lobby
	if state.is_empty():
		_spells_sent = false
	elif not spells.is_empty() and not _spells_sent:
		_spells_sent = true
		net.send_spells(spells)
	if state.get("spire", false):
		var team := int(lobby.get("team", -1))
		var seat := int(lobby.get("seat", -1))
		if team < 0 or team >= state.teams.size() or seat < 0 or seat >= state.teams[team].size():
			return
		var mine: String = state.teams[team][seat].pick
		# The timer can confirm an earlier pick while a swap is in flight.
		if state.confirmed or state.phase == Draft.PHASE_FINAL:
			locked = mine
			return
		var options: Array = state.options
		if options.is_empty() or state.phase != Draft.PHASE_PICK:
			return
		var want: String = champion if options.has(champion) else (mine if options.has(mine) else options[0])
		if state.shared or mine != want:
			net.send_lock(want)
		return
	for a in state.get("active", []):
		if a[0] != lobby.get("team", -1) or a[1] != lobby.get("seat", -1):
			continue
		var taken := {}
		for row in state.teams:
			for s in row:
				taken[s.pick] = true
		for row in state.bans:
			for b in row:
				taken[b] = true
		var want := champion
		if a[2] >= 0 or taken.has(want):
			for c in ChampionSelect.find_champions():
				if not taken.has(c.resource_path) and c.resource_path != champion:
					want = c.resource_path
					break
		if a[2] < 0:
			locked = want
		net.send_lock(want)
		return
