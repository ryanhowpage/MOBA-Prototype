extends "res://tests/lobby_screenshot.gd"
## Headless checks of the Voyager select layout both screens share
## (ui/voyager_select_stage.gd): the damage filter, a backdrop and a large
## model for every Voyager, everything inside the window at each size, and the
## Locked In step.

const WINDOWS := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(3440, 1440), Vector2i(1280, 960)]


func _run() -> void:
	_filters()
	var lobby := _draft_fixture()
	await _backdrops(lobby)
	for window: Vector2i in WINDOWS:
		get_window().size = window
		lobby.net.draft_state.phase = Draft.PHASE_PICK
		lobby.net.draft_state.erase("jammer")
		lobby._on_draft(lobby.net.draft_state)
		await _settle()
		_fits(lobby, window, "picking")
		await _locked_in(lobby, window)
	lobby.net.free()
	print("DONE  %d failure(s)" % _failures)
	get_tree().quit(int(_failures > 0))


func _settle() -> void:
	for f in 4:
		await get_tree().process_frame


func _filters() -> void:
	var all := ChampionSelect.find_champions()
	var grid := VoyagerGrid.new()
	add_child(grid)
	grid.setup(all)
	var counts := {}
	for kind: String in VoyagerDamage.COLORS:
		grid.filter._toggle(kind)
		counts[kind] = grid.shown().size()
		_check(grid.shown().all(func(t: VoyagerTile) -> bool: return VoyagerDamage.of(t.voyager) == kind), "the %s filter shows only Voyagers with %s abilities (%d)" % [kind, kind, counts[kind]])
		grid.filter._toggle(kind)
	_check(counts[VoyagerDamage.KINETIC] > 10 and counts[VoyagerDamage.ENERGY] > 10 and counts[VoyagerDamage.KINETIC] + counts[VoyagerDamage.ENERGY] == all.size(), "every Voyager is under Kinetic or Energy")
	_check(VoyagerDamage.of(load(_path("rivet"))) == VoyagerDamage.KINETIC and VoyagerDamage.of(load(_path("epoch"))) == VoyagerDamage.ENERGY, "Rivet is Kinetic, Epoch is Energy")
	for word in [VoyagerDamage.ENERGY, "Ranged", "Mage"]:
		grid.filter._toggle(word)
	var mages := grid.shown()
	_check(not mages.is_empty() and mages.all(func(t: VoyagerTile) -> bool: return t.voyager.attack_style() == "Ranged" and "Mage" in [t.voyager.champion_class, t.voyager.secondary_class]), "damage, reach and class work together")
	grid.filter.clear()
	_check(grid.shown().size() == all.size(), "All shows every Voyager again")
	grid.queue_free()


func _backdrops(lobby: TestLobby) -> void:
	var stage := lobby._stage
	var missing := PackedStringArray()
	for d: ChampionData in ChampionSelect.find_champions():
		stage.show_voyager(d)
		if stage._family == "" and stage._wanted == "" or stage.hero.voyager() != d:
			missing.append(d.display_name)
	_check(missing.is_empty(), "every Voyager stands large in front of a backdrop %s" % ", ".join(missing))
	await _settle()


func _fits(lobby: TestLobby, window: Vector2i, step: String) -> void:
	var stage := lobby._stage
	var view := get_viewport().get_visible_rect().grow(1.0)
	var outside := PackedStringArray()
	for c: Control in [stage.teams[0], stage.teams[1], stage.plate, stage.clock, stage.turn, stage.info, stage.panel, stage.bar_panel, lobby._lock_btn, lobby._leave_btn]:
		if c.is_visible_in_tree() and not view.encloses(c.get_global_rect()):
			outside.append("%s %s" % [c.get_class(), c.get_global_rect()])
	_check(outside.is_empty(), "%s: everything is inside a %dx%d window %s" % [step, window.x, window.y, ", ".join(outside)])
	_check(stage.info.position.y + stage.info.bottom() <= stage.bar_panel.position.y and stage.panel.position.x > stage.info.position.x + 300.0, "%s: the text is clear of the bar and the panel" % step)
	_check(stage.teams[0].get_global_rect().end.x < stage.teams[1].global_position.x, "%s: your team on the left, theirs on the right" % step)


func _locked_in(lobby: TestLobby, window: Vector2i) -> void:
	var st := lobby.net.draft_state
	st.teams[0][0].pick = _path("comet")
	st.phase = Draft.PHASE_FINAL
	st.time_left = 30.0
	st.jammer = {"spot": -1, "hover": -1, "captain_seat": 0, "time_left": 30.0}
	lobby._on_draft(st)
	_check(lobby._jammer.visible and not lobby._locked_panel.visible, "the captain places the Jammer first")
	st.jammer.spot = 2
	lobby._on_draft(st)
	await _settle()
	var panel := lobby._locked_panel
	_check(panel.is_visible_in_tree() and not lobby._voyagers.visible and lobby._final_row.visible and not lobby._lock_btn.visible, "then the Locked In step takes the grid's place")
	_check(panel.is_ancestor_of(lobby._spell_picker) and panel.is_ancestor_of(lobby._reactor_tile) and lobby._spell_picker.is_visible_in_tree(), "spells and Reactor move into it")
	_check(panel.skins.count() == SkinStrip.looks(load(_path("comet"))).size(), "with a card for every look")
	_fits(lobby, window, "Locked In")
	var room := lobby._stage.panel.get_global_rect().grow(1.0)
	_check(room.encloses(panel.get_global_rect()) and room.encloses(lobby._spell_picker.get_global_rect()) and room.encloses(lobby._loadout.relics.get_global_rect()), "its loadout fits the panel at %dx%d" % [window.x, window.y])
	st.teams[0][0].pick = ""
	lobby._jammer_placed = false
