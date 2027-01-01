extends Node

class TestLobby extends LobbyScreen:
	func _boot() -> void:
		pass


var failed := false
var screen := Control.new()


func check(ok: bool, what: String) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	failed = failed or not ok


func settle() -> void:
	for frame in 6:
		await get_tree().process_frame


func _ready() -> void:
	run.call_deferred()


## A control's rect in window pixels (the offline select's layer is scaled).
func on_screen(select: CanvasLayer, c: Control) -> Rect2:
	var r := c.get_global_rect()
	return Rect2(r.position * select.scale, r.size * select.scale)


func run() -> void:
	get_window().size = Vector2i(1280, 720)
	get_tree().root.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var existing_orphans := Node.get_orphan_node_ids()
	var select := ChampionSelect.new()
	select.setup = load("res://data/match_setup.tres")
	screen.add_child(select)
	var leaked_label := false
	for id in Node.get_orphan_node_ids():
		if not existing_orphans.has(id) and instance_from_id(id) is Label:
			leaked_label = true
	check(not leaked_label, "Opening Voyager Select leaves no orphan labels")
	select._set_team_size(5)
	await settle()
	var bounds := get_viewport().get_visible_rect()
	check(bounds.encloses(on_screen(select, select._start)), "Offline start button fits at 1280x720")
	check(bounds.encloses(on_screen(select, select._bot_controls[1][4].lane)), "Last opposing lane selector fits")
	await info_fits(select._stage, "Offline")
	check(bounds.encloses(on_screen(select, select._start)), "Start still fits after showing every Voyager")
	var mine_card: ArtCard = select._stage.teams[0].cards[0]
	check(mine_card.title.text == select._champions[select._selected].display_name and mine_card.lit and select._stage.info.voyager() == select._champions[select._selected], "Your card and the middle show the chosen Voyager")
	check(select._stage.teams[0].cards.size() == 5 and select._stage.teams[1].cards.size() == 5 and not select._stage.teams[2].visible, "Two teams of five along the top")
	select._set_three_teams()
	await settle()
	check(select._stage.teams[2].is_visible_in_tree() and select._bot_controls[2].size() == 3, "Delta shows three teams of three")
	check(select._bot_controls[2][0].lane == null, "Delta hides 5v5 lane choices")
	check(bounds.encloses(on_screen(select, select._bot_controls[2][2].card)), "Last Delta bot card fits")
	check(not select._random_box.visible, "Delta needs no Random Bot Voyagers box")
	var delta_bots: Array = (select._bot_controls[0] + select._bot_controls[1] + select._bot_controls[2]).filter(func(b): return b != null)
	check(delta_bots.size() == 8 and delta_bots.all(func(b): return b.card.title.text == "Random" and not b.card.disabled and b.card.empty), "Every Delta bot seat starts on Random and can still be picked")
	var mine: int = select._selected
	var other := (mine + 1) % select._champions.size()
	delta_bots[7].card.pressed.emit()
	select._voyagers.clicked.emit(select._champions[other], false)
	await settle()
	check(select.bot_champions[2][2] == select._champions[other] and delta_bots[7].card.title.text == select._champions[other].display_name and not delta_bots[7].card.empty and select._selected == mine, "A Delta bot seat keeps the Voyager you pick")
	check(delta_bots[6].card.title.text == "Random", "The other Delta seats stay random")
	check(select._start.text == "Done" and select._auto.visible and not select._auto.disabled, "Choosing for a bot offers Auto and Done")
	select._start.pressed.emit()
	check(is_instance_valid(select) and select._choosing == ChampionSelect.YOU and select._start.text == "Start Match", "Done goes back to your own pick")
	select._filter.search.text = "does not match any voyager"
	select._filter.search.text_changed.emit(select._filter.search.text)
	check(select._filter.empty.visible and select._selected == mine and not select._start.disabled, "An empty search keeps your Voyager")
	select._set_team_size(4)
	check(select._spire != null, "Spire opens despite an empty grid")
	await settle()
	check(select._spire_panel.get_parent() == select._voyagers.get_parent() and not select._voyagers.visible, "Spire takes the grid's place")
	check(select._spire_panel._choices.get_child_count() == 3, "The personal pool has three portrait cards")
	check(bounds.encloses(on_screen(select, select._spell_picker)) and bounds.encloses(on_screen(select, select._back)), "Offline 4v4 Spire spells and Back fit")
	var offers = select._spire_panel._choices.get_children()
	check(offers[0].global_position.y == offers[2].global_position.y, "All three offline offers fit across one row")
	select._set_team_size(5)
	await settle()
	check(select._start.is_visible_in_tree() and select._filter.is_visible_in_tree(), "Leaving Spire restores the picker")
	# A confirmed draft frees the select screen without returning to the bot picker.
	select.picked_map = MatchSetup.MAP_SPIRE
	select._set_team_size(5)
	select._set_three_teams()
	check(select._spire == null and select._filter.visible and select._stage.teams[2].is_visible_in_tree(),
			"Delta restores the grid and both opposing teams")
	select._set_team_size(5)
	var toggle := weakref(select._random_box) as WeakRef
	select.confirmed.connect(func(_pick, _size): select.queue_free())
	select._spire.tick(select._spire.time_left)
	select._spire.tick(select._spire.time_left)
	await settle()
	check(not is_instance_valid(select) and toggle.get_ref() == null, "Completing Spire frees Random Bot Voyagers after cancel and reopen")
	await online_board()
	print("VOYAGER SELECT ", "FAILED" if failed else "PASSED")
	get_tree().quit(1 if failed else 0)

## Shows every Voyager in the middle: its text stays above the bottom bar, and
## clear of the panel on the right.
func info_fits(stage: VoyagerSelectStage, where: String) -> void:
	var was := stage.info.voyager()
	var lowest := 0.0
	var who := ""
	for d: ChampionData in ChampionSelect.find_champions():
		stage.show_voyager(d)
		stage.arrange()
		if stage.info.position.y + stage.info.bottom() > lowest:
			lowest = stage.info.position.y + stage.info.bottom()
			who = d.display_name
	stage.show_voyager(was)
	await settle()
	check(lowest <= stage.bar_panel.position.y, "%s: every Voyager's text ends above the bar (%s at %d of %d px)" % [where, who, lowest, stage.bar_panel.position.y])


func online_board() -> void:
	var lobby := TestLobby.new()
	screen.add_child(lobby)
	# The lobby sizes and scales itself to the window.
	var net := DedicatedServer.new()
	lobby.net = net
	var pick: ChampionData = lobby._champions[0]
	var team_seats := []
	var draft_seats := []
	for team in 3:
		var seats := []
		var draft := []
		for slot in 3:
			seats.append({"name": "Player", "peer": team * 3 + slot + 1, "ready": true})
			draft.append({"pick": pick.resource_path if slot == 0 else "", "hover": "", "spells": [], "human": true, "name": "Player"})
		team_seats.append(seats)
		draft_seats.append(draft)
	net.lobby = {"first_team": 0, "referee": true, "referees": ["Tournament referee"], "comp": {"draft": "tournament", "series": 3}, "phase": DedicatedServer.PHASE_DRAFT, "map": MatchSetup.MAP_DELTA, "team_size": 3, "team_count": 3,
			"seats": team_seats, "you": 4, "leader": 1, "team": 1, "seat": 0}
	net.draft_state = {"phase": Draft.PHASE_PICK, "teams": draft_seats, "bans": [[], [], []], "active": [],
			"picking_team": 0, "banning_team": -1, "reserve": [], "team_locks": [[], [], []], "turn": 0, "turns": 3}
	lobby._selected = pick.resource_path
	lobby._time_left = 45
	lobby._refresh()
	await settle()
	check(lobby._stage.teams[1].global_position.x < minf(lobby._stage.teams[0].global_position.x, lobby._stage.teams[2].global_position.x), "Online puts the local red team on the left")
	check(lobby._stage.teams.all(func(row: VoyagerTeamRow) -> bool: return row.is_visible_in_tree()) and lobby._stage.clock.visible, "Online Delta shows three teams and the turn clock")
	check(lobby._stage.info.voyager() == pick, "Online shows the selected Voyager in the middle")
	var bounds := get_viewport().get_visible_rect()
	check((lobby._stage.get_global_rect().size - bounds.size).length() < 2.0, "Online fixture fills the real window (%s; window %s)" % [lobby._stage.get_global_rect(), bounds.size])
	check(bounds.encloses(lobby._lock_btn.get_global_rect()) and bounds.encloses(lobby._spell_picker.get_global_rect()), "Tournament Delta draft actions and spells fit")
	check(lobby._voyagers.scroll.size.y >= 145, "Draft grid reserves room for a card row")
	await info_fits(lobby._stage, "Online")
	net.lobby.phase = DedicatedServer.PHASE_LOBBY
	lobby._refresh()
	await settle()
	check(lobby._lobby_panel.comp_row.get_global_rect().end.x <= bounds.end.x and bounds.encloses(lobby._ready_btn.get_global_rect()), "Tournament lobby controls wrap above the fixed actions")
	net.lobby.phase = DedicatedServer.PHASE_DRAFT
	net.draft_state.spire = true
	net.draft_state.shared = true
	net.draft_state.confirmed = false
	net.draft_state.options = lobby._champions.slice(0, 9).map(func(d): return d.resource_path)
	lobby._refresh()
	await settle()
	check(bounds.encloses(lobby._spell_picker.get_global_rect()) and bounds.encloses(lobby._lock_btn.get_parent().get_global_rect()), "Nine Spire offers leave spells and footer visible")
	net.lobby.team_size = 5
	net.lobby.map = MatchSetup.MAP_SPIRE
	lobby._draw_loadout(pick)
	check(not lobby._loadout.relics.visible, "Spire 5v5 omits relics from the draft")
	net.lobby.map = MatchSetup.MAP_PRIME
	net.draft_state.spire = false
	lobby._draw_loadout(pick)
	check(lobby._loadout.relics.visible, "Relay Prime 5v5 still shows relics")
	lobby.queue_free()
	await settle()
	net.free()
