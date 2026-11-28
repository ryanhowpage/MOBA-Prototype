class_name DraftAutopilot
extends Node
## Test helper: plays the online lobby and draft for a test client. Add it as
## a child once DedicatedServer exists. It presses Ready in the lobby, bans
## the first free champion, and locks `champion` (or the first free one if
## that's taken) when it's our turn to pick.

var net: DedicatedServer
## Resource path of the champion to pick.
var champion := "res://data/ember.tres"
## Press Start as well as Ready (only works for the lobby leader).
var press_start := true


func _ready() -> void:
	net.lobby_received.connect(_on_lobby)
	net.draft_received.connect(_on_draft)


func _on_lobby(info: Dictionary) -> void:
	if info.get("phase", "") != DedicatedServer.PHASE_LOBBY:
		return
	var seat: Dictionary = info.seats[info.team][info.seat]
	if not seat.ready:
		net.send_ready(true)
	if press_start and info.leader == info.you and info.countdown < 0.0:
		net.send_start()


func _on_draft(state: Dictionary) -> void:
	var lobby := net.lobby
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
		net.send_lock(want)
		return
