class_name LobbyPanel
extends VBoxContainer
## The panel in the middle of the online lobby, before the draft: the map and
## team size, the draft format, series and team names, and how many players are
## ready. Everyone sees the choices; the lobby leader or a referee can change
## them. It only shows what the server says (`display`) and reports what was
## asked for.

## The leader wants this map and team size.
signal settings_asked(map: String, size: int)
signal next_map_asked
## The leader wants these competition rules (net/competition.gd).
signal rules_asked(rules: Dictionary)
signal series_reset_asked
signal draft_remove_asked

const FIELD_H := 38.0

var settings_row := HBoxContainer.new()
var comp_row := HFlowContainer.new()
var selection_row := HFlowContainer.new()
var map_pick := _dropdown(200.0)
var size_pick := _dropdown(110.0)
var next_map := Button.new()
var draft_pick := _dropdown(150.0)
var series_pick := _dropdown(90.0)
var name_edits: Array[LineEdit] = []
var reset_series := Button.new()
var swap_sides := Button.new()
var first_pick := Button.new()
var remove_draft := Button.new()
var ready_count := DarkRelay.title_label("", 64)
var waiting_head := DarkRelay.title_label("", 24, DarkRelay.TEXT_2)
var waiting_mode := DarkRelay.label("", 17, DarkRelay.SIGNAL)
var waiting_hint := DarkRelay.label("", 16, DarkRelay.TEXT_2)
## Game, score in team colors, referee, password.
var comp_info := RichTextLabel.new()
var _pick_info := Label.new()
var _head := PanelHead.new("Lobby")
var _info := {}


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_head)
	for row: Control in [settings_row, comp_row, selection_row]:
		add_child(row)
	settings_row.alignment = BoxContainer.ALIGNMENT_CENTER
	settings_row.add_theme_constant_override("separation", 12)
	for flow: HFlowContainer in [comp_row, selection_row]:
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
		flow.add_theme_constant_override("h_separation", 12)
		flow.add_theme_constant_override("v_separation", 8)
	_build_settings()
	_build_comp()
	_build_waiting()


static func _dropdown(width: float) -> OptionButton:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(width, FIELD_H)
	o.focus_mode = Control.FOCUS_NONE
	o.clip_text = true
	return o


static func _word(text: String) -> Label:
	var l := DarkRelay.label(text, 16, DarkRelay.TEXT_2)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.custom_minimum_size.y = FIELD_H
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func _dress(b: Button, text: String) -> void:
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = FIELD_H


func _build_settings() -> void:
	for id in MatchSetup.MAPS:
		map_pick.add_item(MatchSetup.map_title(id))
		map_pick.set_item_metadata(map_pick.item_count - 1, id)
	map_pick.item_selected.connect(func(i: int) -> void:
		settings_asked.emit(map_pick.get_item_metadata(i), _size()))
	_dress(next_map, "Next Map")
	next_map.pressed.connect(next_map_asked.emit)
	for n in range(1, DedicatedServer.MAX_TEAM_SIZE + 1):
		size_pick.add_item("%dv%d" % [n, n])
		size_pick.set_item_metadata(size_pick.item_count - 1, n)
	size_pick.item_selected.connect(func(i: int) -> void:
		settings_asked.emit(_map(), size_pick.get_item_metadata(i)))
	for c: Control in [_word("Map"), map_pick, next_map, _word("  Team Size"), size_pick]:
		settings_row.add_child(c)


func _build_comp() -> void:
	draft_pick.add_item("Standard")
	draft_pick.set_item_metadata(0, Competition.FORMAT_STANDARD)
	draft_pick.add_item("Tournament")
	draft_pick.set_item_metadata(1, Competition.FORMAT_TOURNAMENT)
	draft_pick.mouse_entered.connect(_draft_tip)
	_draft_tip()
	draft_pick.item_selected.connect(func(i: int) -> void: rules_asked.emit({"draft": draft_pick.get_item_metadata(i)}))
	for n in Competition.SERIES_LENGTHS:
		series_pick.add_item("Bo%d" % n)
		series_pick.set_item_metadata(series_pick.item_count - 1, n)
	series_pick.item_selected.connect(func(i: int) -> void: rules_asked.emit({"series": series_pick.get_item_metadata(i)}))
	for c: Control in [_word("Draft"), draft_pick, _word("  Series"), series_pick, _word("  Team Names")]:
		comp_row.add_child(c)
	for t in 3:
		var e := LineEdit.new()
		e.custom_minimum_size = Vector2(150, FIELD_H)
		e.max_length = Competition.MAX_NAME_LENGTH
		e.placeholder_text = Game.side_name(t)
		e.tooltip_text = "Name for the %s team (Enter to set)" % Game.side_name(t).to_lower()
		var color := VoyagerSelectLayout.team_color(t).lerp(Color.WHITE, 0.38)
		e.add_theme_color_override("font_color", color)
		e.add_theme_color_override("font_uneditable_color", color)
		e.text_submitted.connect(func(_text: String) -> void: _send_names())
		e.focus_exited.connect(_send_names)
		comp_row.add_child(e)
		name_edits.append(e)
	_dress(reset_series, "Reset Series")
	reset_series.pressed.connect(series_reset_asked.emit)
	comp_row.add_child(reset_series)
	comp_info.bbcode_enabled = true
	comp_info.fit_content = true
	comp_info.scroll_active = false
	comp_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	comp_info.add_theme_font_size_override("normal_font_size", 16)
	comp_info.add_theme_font_size_override("bold_font_size", 16)
	comp_info.add_theme_color_override("default_color", DarkRelay.TEXT_2)
	add_child(comp_info)
	move_child(selection_row, -1)
	_pick_info.add_theme_font_size_override("font_size", 16)
	_pick_info.custom_minimum_size.y = FIELD_H
	_pick_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dress(swap_sides, "Swap Sides")
	swap_sides.pressed.connect(func() -> void: rules_asked.emit({"swap_sides": true}))
	_dress(first_pick, "")
	first_pick.tooltip_text = "Give First Selection to the other team"
	first_pick.pressed.connect(func() -> void: rules_asked.emit({"selection_team": 1 - int(_info.get("selection_team", 0))}))
	for c: Control in [_pick_info, swap_sides, first_pick]:
		selection_row.add_child(c)


## The ready count, the match and what starts the draft. With a captain draft
## loaded (net/loaded_draft.gd): its series, and Remove Draft.
func _build_waiting() -> void:
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	center.add_child(col)
	ready_count.name = "ReadyCount"
	waiting_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	waiting_hint.custom_minimum_size.x = 720
	for l: Label in [waiting_head, ready_count, waiting_mode, waiting_hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	_dress(remove_draft, "Remove Draft")
	remove_draft.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	remove_draft.tooltip_text = "Go back to a normal lobby, where everyone drafts"
	remove_draft.pressed.connect(draft_remove_asked.emit)
	col.add_child(remove_draft)


func _draft_tip() -> void:
	draft_pick.tooltip_text = "Standard: hidden bans all at once, then picks.\nTournament: one ban at a time, seen by everyone, in two phases around the picks; teams can pause (Menu > Pause, or %s)." % Keybinds.labels("pause_match")


func fit(sizes: Dictionary, small: bool) -> void:
	add_theme_constant_override("separation", sizes.gap + 3)
	_head.fit(sizes)
	ready_count.add_theme_font_size_override("font_size", 52 if small else 64)


func _map() -> String:
	return str(_info.get("map", MatchSetup.default_map(_size())))


func _size() -> int:
	return int(_info.get("team_size", 1))


## The players seated, and how many of them are ready.
static func seated(info: Dictionary) -> Vector2i:
	var out := Vector2i.ZERO
	for row in info.get("seats", []):
		for seat in row:
			if seat.peer != 0:
				out += Vector2i(1, int(seat.get("ready", false)))
	return out


## Shows the server's lobby message. `leads`: this client may change things;
## `watching`: it has no seat; `queue`: the queue the match came from ("" for
## none); `title`: the match's own name.
func display(info: Dictionary, leads: bool, watching: bool, queue: String, title: String) -> void:
	_info = info
	_head.show_words("Lobby" if queue == "" else "%s Match" % queue.capitalize(), title)
	var loaded: Dictionary = info.get("loaded", {})
	settings_row.visible = queue == "" and loaded.is_empty()
	comp_row.visible = settings_row.visible and not info.get("comp", {}).is_empty()
	_show_settings(leads)
	_show_comp(leads)
	_show_selection()
	_show_waiting(loaded, watching, queue)


func _show_settings(leads: bool) -> void:
	var map := _map()
	for i in map_pick.item_count:
		if map_pick.get_item_metadata(i) == map:
			map_pick.select(i)
	var humans := seated(_info).x
	var teams: int = _info.get("team_count", 2)
	for i in size_pick.item_count:
		var n: int = size_pick.get_item_metadata(i)
		size_pick.set_item_text(i, MatchSetup.size_label(n, map))
		if n == _size():
			size_pick.select(i)
		# Too small for everyone in the lobby, or too big for the map.
		size_pick.set_item_disabled(i, n * teams < humans or n > MatchSetup.max_size_on(map))
	map_pick.disabled = not leads
	next_map.visible = leads
	next_map.tooltip_text = "Press M"
	size_pick.disabled = not leads
	map_pick.tooltip_text = "The next match's map" if leads else "The lobby leader picks the map"
	size_pick.tooltip_text = "The next match's team size" if leads else "The lobby leader picks the team size"


func _show_comp(leads: bool) -> void:
	comp_info.visible = false
	if not comp_row.visible:
		return
	var c: Dictionary = _info.comp
	var series := int(c.get("series", 1))
	for i in draft_pick.item_count:
		if draft_pick.get_item_metadata(i) == c.get("draft", ""):
			draft_pick.select(i)
	for i in series_pick.item_count:
		if int(series_pick.get_item_metadata(i)) == series:
			series_pick.select(i)
	draft_pick.disabled = not leads
	series_pick.disabled = not leads
	var names: Array = c.get("team_names", ["", "", ""])
	var teams: int = _info.get("team_count", 2)
	for t in name_edits.size():
		var e := name_edits[t]
		e.visible = t < teams
		e.editable = leads
		if not e.has_focus():
			e.text = str(names[t]) if t < names.size() else ""
	reset_series.visible = leads and series > 1
	var parts: Array = []
	if series > 1:
		var wins: Array = c.get("series_wins", [0, 0, 0])
		var score: Array = []
		for t in teams:
			score.append("[color=#%s]%s[/color] %d" % [VoyagerSelectLayout.team_color(t).lerp(Color.WHITE, 0.38).to_html(false), Game.team_name(t).replace("[", "[lb]"), int(wins[t])])
		var head := "Series Over" if c.get("series_over", false) else "Game %d Of %d" % [int(c.get("games", 0)) + 1, series]
		parts.append(head + "    " + "  –  ".join(score))
	if c.get("fearless", false) and c.get("draft") == Competition.FORMAT_TOURNAMENT:
		parts.append("Fearless")
	var refs: Array = _info.get("referees", [])
	if not refs.is_empty():
		parts.append("Referee: " + ", ".join(refs).replace("[", "[lb]"))
	if c.get("password", false):
		parts.append("Password Set")
	comp_info.text = "[center]%s[/center]" % "      ·      ".join(parts)
	comp_info.visible = not parts.is_empty()


## Who chooses a side or the draft order first, in a two-team tournament.
func _show_selection() -> void:
	selection_row.visible = comp_row.visible and _info.comp.get("draft") == Competition.FORMAT_TOURNAMENT and _info.get("team_count") == 2
	if not selection_row.visible:
		return
	var holder := int(_info.get("selection_team", -1))
	var fixed := bool(_info.get("order_fixed", false))
	var team := int(_info.get("first_team", 0)) if fixed or holder < 0 else holder
	# The referee or event can fix the draft order: then there is no First Selection.
	_pick_info.text = ("%s Drafts First" if fixed or holder < 0 else "First Selection: %s chooses a side or the draft order") % Game.team_name(team)
	_pick_info.add_theme_color_override("font_color", VoyagerSelectLayout.team_color(team).lerp(Color.WHITE, 0.38))
	first_pick.text = "First Selection: %s" % Game.team_name(maxi(holder, 0))
	first_pick.visible = _info.get("referee", false) and not fixed
	swap_sides.visible = first_pick.visible


func _show_waiting(loaded: Dictionary, watching: bool, queue: String) -> void:
	var players := seated(_info)
	var size := _size()
	var map := str(_info.get("map", ""))
	var tournament: bool = _info.get("comp", {}).get("draft") == Competition.FORMAT_TOURNAMENT
	ready_count.text = "%d Of %d Ready" % [players.y, players.x]
	ready_count.add_theme_color_override("font_color", DarkRelay.GOOD if players.x > 0 and players.x == players.y else DarkRelay.SIGNAL)
	ready_count.visible = loaded.is_empty() or players.x > 0
	remove_draft.visible = loaded.get("can_remove", false)
	waiting_head.text = "Waiting For The Draft" if loaded.is_empty() else "Captain Draft Loaded"
	waiting_mode.text = "%s  ·  %s  ·  %s" % [MatchSetup.size_label(size, map), MatchSetup.map_name(size, map), "Tournament Draft" if tournament else "Standard Draft"]
	if not loaded.is_empty():
		waiting_mode.text = loaded_line(loaded)
		if players.x == 0 and watching:
			waiting_hint.text = "There is no second draft. Press Watch Bots and bots play both teams while you all watch the same game. The result goes back to your series."
		else:
			waiting_hint.text = "There is no second draft. You get %d seconds to choose spells, your Reactor page%s, then the match starts. The result goes back to your series." % [
				LoadedDraft.CHOOSE, " and the Jammer spot" if JammerRules.enabled(map, size, 2) else ""]
	elif queue != "":
		var ranked := queue == RankedMatch.RANKED
		ready_count.text = "%d Of %d Here" % [players.x, 2 * size] if ranked else "%d Player%s Here" % [players.x, "" if players.x == 1 else "s"]
		waiting_mode.text = "%s  ·  %s  ·  %s" % [queue.capitalize(), MatchSetup.size_label(size, map), MatchSetup.map_name(size, map)]
		waiting_hint.text = "The draft starts when everyone is here." + ("\nNames of other players show once the match loads." if ranked else "")
	else:
		waiting_hint.text = "The referee starts the draft once every seat is filled." if tournament \
			else "The draft starts when every player is ready, or when the lobby leader presses Start Now."
		if not watching:
			waiting_hint.text += "\nClick an open seat to move there."


## "Ryan vs Driftwood · Game 2 Of 5 · Ryan Leads 1-0"
static func loaded_line(loaded: Dictionary) -> String:
	var parts := ["%s vs %s" % loaded.names]
	if int(loaded.best) > 1:
		parts.append("Game %d Of %d" % [loaded.game, loaded.best])
		var wins: Array = loaded.wins
		if wins[0] + wins[1] > 0:
			parts.append("Tied %d-%d" % wins if wins[0] == wins[1] else "%s Leads %d-%d" % [loaded.names[0 if wins[0] > wins[1] else 1], wins.max(), wins.min()])
	return "  ·  ".join(parts)


func _send_names() -> void:
	var names: Array = name_edits.map(func(e: LineEdit) -> String: return e.text)
	var have: Array = _info.get("comp", {}).get("team_names", ["", "", ""])
	if name_edits[0].editable and names.map(func(n: String) -> String: return Competition.clean_name(n)) != have:
		rules_asked.emit({"team_names": names})
