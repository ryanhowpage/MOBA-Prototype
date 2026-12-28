class_name CaptainDraftScreen
extends CanvasLayer
## A live captain draft over the whole window (core/captain_drafts.gd runs
## it): the waiting room, First Selection, the draft board and what comes
## after each draft. Opened by the Draft Tool's Captain Draft tab
## (ui/captain_draft.gd), which closes it when the draft ends.
##
## Someone who isn't a captain sees the same pages without the buttons.

const PAD := DarkRelay.SP_5
const FOOTER_H := 76
const CONTENT_W := 800.0
const LOW_CLOCK := 10.0
const NOTICE_SECONDS := 5.0
## How far apart the two teams' sim scores are before the bots "favor" one.
const EVEN := 0.02
const CLEAR := 0.08

## Kept while the game runs.
static var chimes := true

var drafts: CaptainDrafts
var store: DraftToolStore
var board: DraftBoard

var _root := Control.new()
var _fit := MarginContainer.new()
var _room := VBoxContainer.new()
var _live := VBoxContainer.new()
var _after := VBoxContainer.new()
var _selection := FirstSelectionPanel.new()
var _offline: Label
var _drawn := ""
## The game shown after a draft, or -1 for the last one.
var _shown_game := -1
var _notice := ""
## Actions on their way to the service: a second press would act on whatever
## comes next.
var _sending := {}
var _notice_left := 0.0
var _notice_line: Label
## Say Who Won was pressed: its card asks which captain.
var _saying := false
var _after_small := false
## On the way to the online server with this draft.
var _connecting := false
var _seen_phase := ""
var _seen_turn := -1

# The live page.
var _series: Label
var _score := HBoxContainer.new()
var _code_line: Label
var _clock: Label
var _turn_line: Label
var _turn_sub: Label
var _plans: OptionButton
var _lock: Button
var _plan := {}
var _plan_panel: PanelContainer = null
var _board_game := -1
var _friend_list: PopupMenu

# Lost connection and leaving.
var _over: Control
var _over_kind := ""
var _over_text: Label
var _waited := false


func _init(client: CaptainDrafts, tool_store: DraftToolStore) -> void:
	drafts = client
	store = tool_store
	layer = 5
	name = "CaptainDraftScreen"


func _ready() -> void:
	_root.theme = DarkRelay.ui_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = DarkRelay.VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	_root.add_child(_fit)
	for page in [_room, _live, _after]:
		page.add_theme_constant_override("separation", DarkRelay.SP_3)
		page.visible = false
		_fit.add_child(page)
	_build_live()
	_selection.visible = false
	_selection.chosen.connect(func(choice: String) -> void: _act("choose", {"choice": choice}))
	_root.add_child(_selection)
	_offline = DarkRelay.label("Can't Reach The Account Service. Trying Again…", DarkRelay.FS_SMALL, DarkRelay.WARN)
	_offline.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_offline.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_offline.offset_top = 2
	_root.add_child(_offline)
	drafts.changed.connect(_refresh)
	RankedClient.instance(get_tree()).overlay.bar_changed.connect(_layout)
	_root.resized.connect(_layout)
	_layout()
	_refresh()


func _exit_tree() -> void:
	if is_instance_valid(_plan_panel) and _plan_panel.get_parent() == null:
		_plan_panel.free()


## Never below the 1280x720 layout: smaller windows shrink it.
func _layout() -> void:
	if not is_inside_tree():
		return
	var room := RankedClient.instance(get_tree()).overlay.menu_room()
	_fit.position.y = room
	var view := _root.size - Vector2(0, room)
	var fit := clampf(minf(view.x / 1280.0, view.y / 720.0), 0.01, 1.0)
	_fit.scale = Vector2.ONE * fit
	_fit.size = view / fit
	if board != null:
		board.apply_size(_fit.size)
	if _room.visible and not drafts.state.is_empty():
		_draw_room()
	if _after.visible and _after_small != _small() and not drafts.state.is_empty():
		_draw_after()


## The page after a draft is tighter in low windows.
func _small() -> bool:
	return _fit.size.y < 800.0


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		var typing := get_viewport().gui_get_focus_owner()
		if typing is LineEdit:
			typing.release_focus()
		elif _over_kind == "leave":
			_close_over()
		else:
			ask_to_leave()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER] and _live.visible and _over_kind == "":
		if get_viewport().gui_get_focus_owner() is LineEdit:
			return
		get_viewport().set_input_as_handled()
		lock_in()


# --------------------------------------------------------------- helpers

static func _button(text: String, action: Callable, big := false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = DarkRelay.H_LG if big else DarkRelay.H_MD
	if big:
		b.add_theme_font_size_override("font_size", DarkRelay.FS_SUB - 1)
	b.pressed.connect(action)
	return b


func _panel(margin := PAD, border := DarkRelay.HULL_EDGE) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := DarkRelay.panel_style(border, 1, DarkRelay.R_PANEL)
	style.set_content_margin_all(margin)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _wrapped(text: String, size: int, color: Color, width: float, centered := false) -> Label:
	var l := DarkRelay.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	if centered:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _spacer(height := 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	if height == 0:
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


## Centers `inside` in a column CONTENT_W wide.
func _middle(inside: Control) -> Control:
	var center := CenterContainer.new()
	inside.custom_minimum_size.x = CONTENT_W
	center.add_child(inside)
	return center


## The bar along the bottom: `line` on the left, then its buttons.
func _footer(line: String, buttons: Array) -> Control:
	var bar := PanelContainer.new()
	bar.custom_minimum_size.y = FOOTER_H
	var style := StyleBoxFlat.new()
	style.bg_color = DarkRelay.INSET
	style.border_color = DarkRelay.HULL_EDGE
	style.border_width_top = 1
	style.content_margin_left = PAD
	style.content_margin_right = PAD
	bar.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	bar.add_child(row)
	var words := DarkRelay.label(line, DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.set_meta("line", line)
	row.add_child(words)
	_notice_line = words
	for b: Button in buttons:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	_show_notice()
	return bar


func _clear(page: Control) -> void:
	for c in page.get_children():
		page.remove_child(c)
		c.queue_free()


## Sends a change. What the service answers shows for a few seconds.
func _act(action: String, data := {}, thanks := "") -> void:
	if _sending.has(action) and action != "invite":
		return
	_sending[action] = true
	Audio.play_ui("ui_click")
	var why: String = await drafts.act(action, data)
	_sending.erase(action)
	if is_inside_tree() and (why != "" or thanks != ""):
		say(why if why != "" else thanks, why != "")


func say(text: String, bad := false) -> void:
	_notice = text
	_notice_left = NOTICE_SECONDS
	_show_notice(bad)


func _show_notice(bad := false) -> void:
	if is_instance_valid(_notice_line) and not _live.visible:
		_notice_line.text = _notice if _notice != "" else str(_notice_line.get_meta("line", ""))
		_notice_line.add_theme_color_override("font_color", DarkRelay.BAD if bad else DarkRelay.TEXT_2 if _notice == "" else DarkRelay.GOOD)


func _format_name() -> String:
	return "%s · %s" % [CaptainDrafts.FORMATS.get(drafts.state.format, ""), CaptainDrafts.series_name(int(drafts.state.best), drafts.state.fearless)]


func _watching_text() -> String:
	var names: Array = drafts.state.watching
	return "Watching: " + ", ".join(names) if not names.is_empty() else ""


func _other() -> int:
	return 1 - maxi(drafts.me(), 0)


func _color_of(captain: int, in_game := {}) -> Color:
	var g: Dictionary = in_game if not in_game.is_empty() else drafts.game()
	if g.is_empty():
		return DarkRelay.UI_LINE if captain == drafts.me() else DarkRelay.TEXT_2
	return Game.team_color(CaptainDrafts.side_of(g, captain))


## "Ryan 1 - 0 Driftwood" in the sides' colors.
func _fill_score(row: HBoxContainer, size: int, in_game := {}) -> void:
	_clear(row)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	if drafts.captains().size() < 2:
		return
	var left := int(in_game.get("blue", 0))
	var wins := [int(drafts.captains()[left].wins), int(drafts.captains()[1 - left].wins)]
	row.add_child(DarkRelay.title_label("%s %d" % [drafts.name_of(left), wins[0]], size, _color_of(left, in_game)))
	row.add_child(DarkRelay.title_label("-", size, DarkRelay.TEXT_3))
	row.add_child(DarkRelay.title_label("%d %s" % [wins[1], drafts.name_of(1 - left)], size, _color_of(1 - left, in_game)))


# ---------------------------------------------------------------- redraw

func _refresh() -> void:
	_offline.visible = drafts.unreachable
	var s := drafts.state
	if s.is_empty():
		return
	var phase: String = s.phase
	var picking := phase == "selection"
	var fresh: bool = s.games.is_empty()
	_room.visible = phase == "room" or (picking and fresh)
	if not _room.visible and is_instance_valid(_friend_list):
		_friend_list.hide()
	_live.visible = phase == "draft"
	_after.visible = phase in ["result", "next", "done"] or (picking and not fresh)
	if phase != _seen_phase:
		if phase in ["selection", "draft", "result", "done"] and _seen_phase != "":
			Audio.play_ui("ui_confirm")
		_seen_phase = phase
		_shown_game = -1
		_saying = false
		_notice = ""
	# Redrawing under the mouse loses a press, so only when something changed.
	var now := var_to_str([phase, s.games, s.claim, s.watching, s.you, _shown_game, s.get("match"), _saying, _connecting,
		drafts.captains().map(func(c: Dictionary) -> Array: return [c.name, c.here, c.ready, c.wins])])
	if now != _drawn:
		_drawn = now
		if _room.visible:
			_draw_room()
		elif _after.visible:
			_draw_after()
	if _live.visible:
		_draw_live()
	_draw_selection()
	_draw_over()


func _process(delta: float) -> void:
	if drafts.state.is_empty():
		return
	if _notice != "":
		_notice_left -= delta
		if _notice_left <= 0.0:
			_notice = ""
			_show_notice()
	if _live.visible:
		_draw_clock()
	if _over_kind == "lost" and _over_text != null:
		_over_text.text = _lost_text()


# --------------------------------------------------------- waiting room

func _draw_room() -> void:
	_clear(_room)
	var s := drafts.state
	var short := _fit.size.y < 800.0
	_room.add_child(_spacer(DarkRelay.SP_2))
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", DarkRelay.SP_2)
	head.add_child(DarkRelay.title_label("Captain Draft", DarkRelay.FS_DISPLAY, DarkRelay.UI_LINE))
	head.add_child(DarkRelay.title_label("· " + _format_name(), DarkRelay.FS_DISPLAY, DarkRelay.TEXT_2))
	_room.add_child(head)
	var line := DarkRelay.label(room_text(), DarkRelay.FS_SUB, DarkRelay.WARN)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room.add_child(line)
	_room.add_child(_spacer())
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3 if short else DarkRelay.SP_5)
	_room.add_child(_middle(col))

	var card := _panel(DarkRelay.SP_4)
	col.add_child(card)
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override("separation", DarkRelay.SP_2)
	card.add_child(inside)
	var caption := DarkRelay.label("Your Draft Code" if drafts.me() >= 0 else "Draft Code", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.add_child(caption)
	var big := DarkRelay.title_label(s.code, 52 if short else 72, DarkRelay.SIGNAL)
	big.name = "Code"
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.add_child(big)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	inside.add_child(row)
	row.add_child(_button("Copy Code", copy_code))
	if drafts.me() >= 0 and Social.is_on():
		var ask := _button("Invite A Friend", func() -> void: pass)
		ask.pressed.connect(_open_friends.bind(ask))
		row.add_child(ask)

	var seats := HBoxContainer.new()
	seats.add_theme_constant_override("separation", DarkRelay.SP_4)
	col.add_child(seats)
	seats.add_child(_seat(0, short))
	var vs := DarkRelay.title_label("VS", DarkRelay.FS_SUB, DarkRelay.TEXT_3)
	vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seats.add_child(vs)
	seats.add_child(_seat(1, short))

	var rules := _panel(DarkRelay.SP_4)
	col.add_child(rules)
	var words := VBoxContainer.new()
	rules.add_child(words)
	var title := DarkRelay.label("Game 1", DarkRelay.FS_BODY)
	title.add_theme_font_override("font", DarkRelay.ui_font(600))
	words.add_child(title)
	words.add_child(_wrapped("A coin flip gives one captain First Selection: they choose a side or the draft order, and the other captain chooses the rest."
		+ (" After that, the loser of each game gets it." if int(s.best) > 1 else ""), DarkRelay.FS_BODY, DarkRelay.TEXT_2, CONTENT_W - 40))
	_room.add_child(_spacer())
	var buttons: Array = []
	if drafts.me() >= 0:
		buttons.append(_ready_button("Ready"))
	buttons.append(_button("Leave", ask_to_leave, true))
	_room.add_child(_footer(_watching_text(), buttons))


## What the waiting room is waiting for.
func room_text() -> String:
	var all := drafts.captains()
	if all.size() < 2:
		return "Give your code to a friend. The first person to join is the other captain." if drafts.me() >= 0 else "Waiting for the other captain."
	if drafts.me() < 0:
		return "The draft starts when both captains are ready."
	var other := drafts.name_of(_other())
	if not all[_other()].here:
		return "%s isn't here right now. The code brings them back." % other
	if all[drafts.me()].ready:
		return "You're ready. The draft starts when %s is ready too." % other
	return ("%s is ready. Press Ready to start." if all[_other()].ready else "Press Ready when you want to start.").replace("%s", other)


func _ready_button(text: String) -> Button:
	var on: bool = drafts.captains()[drafts.me()].ready
	var flip := func() -> void: _act("ready", {"ready": not on})
	var b := _button("Not Ready" if on else text, flip, true)
	b.name = "Ready"
	b.custom_minimum_size.x = 130
	DarkRelay.make_primary(b)
	return b


func _seat(captain: int, short: bool) -> Control:
	var here: bool = captain < drafts.captains().size()
	var mine := here and captain == drafts.me()
	var color := DarkRelay.UI_LINE if mine else DarkRelay.TEXT_2 if here else DarkRelay.TEXT_3
	var card := _panel(DarkRelay.SP_3 if short else PAD)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	card.add_child(col)
	var face := PanelContainer.new()
	face.custom_minimum_size = Vector2.ONE * (60 if short else 84)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var ring := StyleBoxFlat.new()
	ring.bg_color = Color(0, 0, 0, 0)
	ring.border_color = color
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(42)
	face.add_theme_stylebox_override("panel", ring)
	var letter := DarkRelay.title_label(drafts.name_of(captain).left(1).to_upper() if here else "?", 26 if short else 34, color)
	letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face.add_child(letter)
	col.add_child(face)
	var title := DarkRelay.title_label(drafts.name_of(captain, true), DarkRelay.FS_TITLE, DarkRelay.SIGNAL if here else DarkRelay.TEXT_3)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(title)
	var state := "Waiting For Someone To Join"
	var tone := DarkRelay.TEXT_3
	if here:
		var c: Dictionary = drafts.captains()[captain]
		state = "Not Here" if not c.here else "Ready" if c.ready else "Not Ready"
		tone = DarkRelay.WARN if not c.here else DarkRelay.GOOD if c.ready else DarkRelay.TEXT_2
	var status := DarkRelay.label(state, DarkRelay.FS_BODY, tone)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(status)
	return card


func copy_code() -> void:
	Audio.play_ui("ui_click")
	DisplayServer.clipboard_set(drafts.code)
	say("Code Copied.")


## A list of the friends who can be asked right now.
func _open_friends(from: Button) -> void:
	Audio.play_ui("ui_click")
	var menu := PopupMenu.new()
	_friend_list = menu
	_root.add_child(menu)
	var can: Array = Social.friends.filter(func(f: Dictionary) -> bool: return f.status in ["menu", "lobby", "queue", "practice", "bots", "tutorial"] and f.get("channel", "") == BuildChannel.id())
	for f: Dictionary in can:
		menu.add_item(f.name)
	if can.is_empty():
		menu.add_item("No Friends Online")
		menu.set_item_disabled(0, true)
	menu.index_pressed.connect(func(i: int) -> void: _act("invite", {"id": can[i].id}, "Invite Sent To %s." % can[i].name))
	menu.popup_hide.connect(menu.queue_free)
	var at := from.get_screen_transform() * Vector2(0, from.size.y + 4)
	menu.popup(Rect2i(Vector2i(at), Vector2i(220, 0)))


# ------------------------------------------------------ First Selection

func _draw_selection() -> void:
	var s := drafts.state
	var on: bool = s.phase == "selection"
	if on:
		_selection.names = [drafts.name_of(0), drafts.name_of(1)]
		_selection.timed = s.timer != "none"
		_selection.display({"holder": s.holder, "stage": 1 if s.choice == "" else 2, "first": s.choice, "left": drafts.clock().left,
			"chooser": s.chooser, "options": s.options}, int(s.chooser) == drafts.me())
	_selection.visible = on


# ------------------------------------------------------------ live board

func _build_live() -> void:
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, DarkRelay.SP_4)
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_live.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	pad.add_child(col)
	var top := HBoxContainer.new()
	col.add_child(top)
	var left := HBoxContainer.new()
	var right := HBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_END
	for part in [left, right]:
		part.add_theme_constant_override("separation", DarkRelay.SP_3)
		# Equal shares keep the score in the middle.
		part.custom_minimum_size.x = 380
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(left)
	top.add_child(_score)
	top.add_child(right)
	left.add_child(DarkRelay.title_label("Captain Draft", DarkRelay.FS_TITLE + 4, DarkRelay.SIGNAL))
	_series = DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	left.add_child(_series)
	_code_line = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	right.add_child(_code_line)
	var sound := _button("Sound On" if chimes else "Sound Off", func() -> void: pass)
	sound.tooltip_text = "A Chime When Your Turn Starts"
	sound.pressed.connect(func() -> void:
		chimes = not chimes
		sound.text = "Sound On" if chimes else "Sound Off"
		if chimes:
			Audio.play_ui("ui_confirm"))
	right.add_child(sound)
	right.add_child(_button("Leave", ask_to_leave))

	board = DraftBoard.new(store)
	board.name = "Board"
	board.live = true
	board.voyager_clicked.connect(hover)
	board.voyager_activated.connect(func(id: String) -> void:
		hover(id)
		if drafts.hover == id:
			lock_in())
	col.add_child(board)

	var bar := _panel(DarkRelay.SP_4)
	col.add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	bar.add_child(row)
	_clock = DarkRelay.title_label("", 44, DarkRelay.UI_LINE)
	_clock.custom_minimum_size.x = 118
	row.add_child(_clock)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_turn_line = DarkRelay.label("", DarkRelay.FS_SUB + 1, DarkRelay.SIGNAL)
	_turn_line.add_theme_font_override("font", DarkRelay.ui_font(600))
	words.add_child(_turn_line)
	_turn_sub = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	_turn_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_turn_sub)
	_plans = OptionButton.new()
	_plans.name = "Plans"
	_plans.focus_mode = Control.FOCUS_NONE
	_plans.custom_minimum_size = Vector2(190, DarkRelay.H_LG)
	_plans.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_plans.tooltip_text = "Open One Of Your Pick/Ban Plans. Only You See It."
	_plans.item_selected.connect(func(i: int) -> void: open_plan(_plans.get_item_text(i) if i > 0 else ""))
	row.add_child(_plans)
	_lock = _button("Lock In", lock_in, true)
	_lock.name = "Lock"
	_lock.custom_minimum_size.x = 190
	_lock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	DarkRelay.make_primary(_lock)
	row.add_child(_lock)


## The board's steps from the service's order: [{team, ban, index}].
static func steps_of(order: Array, blue: int) -> Array:
	var out: Array = []
	var next := {}
	for turn: Array in order:
		var team := Game.TEAM_BLUE if int(turn[0]) == blue else Game.TEAM_RED
		var ban := int(turn[1]) == 1
		var key := [team, ban]
		out.append({"team": team, "ban": ban, "index": next.get(key, 0)})
		next[key] = next.get(key, 0) + 1
	return out


func _draw_live() -> void:
	var s := drafts.state
	var g := drafts.game()
	var number: int = s.games.size()
	if _board_game != number:
		_board_game = number
		_series.text = "%s · Game %d Of %d" % [CaptainDrafts.series_name(int(s.best), s.fearless), number, int(s.best)] if int(s.best) > 1 else CaptainDrafts.FORMATS.get(s.format, "")
		_fill_score(_score, DarkRelay.FS_TITLE + 2, g)
		_score.visible = int(s.best) > 1
		_fill_plans()
		for captain in 2:
			var side := CaptainDrafts.side_of(g, captain)
			board.team_titles[side] = drafts.name_of(captain, true)
			board.team_subs[side] = "%s · Drafts %s" % [Game.side_name(side), "First" if int(g.first) == captain else "Second"]
			board.locks[side] = drafts.locks_of(captain)
		board.viewer = CaptainDrafts.side_of(g, drafts.me()) if drafts.me() >= 0 else -1
		board.set_format(s.format, steps_of(s.order, int(g.blue)))
		board.apply_size(_fit.size)
		_seen_turn = -1
	var watching: int = s.watching.size()
	_code_line.text = "Code %s%s" % [s.code, " · %d Watching" % watching if watching > 0 else ""]
	_code_line.tooltip_text = ", ".join(s.watching)
	for i in board.steps.size():
		var id: String = g.steps[i] if i < g.steps.size() else ""
		# A Voyager this build doesn't have yet shows as an empty step.
		board.fill[i] = id if store.by_id.has(id) else ""
	board.done = g.steps.size()
	board.cursor = g.steps.size()
	board.hover = drafts.hover if drafts.turn() == drafts.me() and drafts.me() >= 0 else ""
	for captain in 2:
		var reserve := float(drafts.captains()[captain].reserve)
		board.asides[CaptainDrafts.side_of(g, captain)] = "+%s Extra" % _time(reserve) if s.timer == "tournament" else ""
	if _seen_turn != g.steps.size():
		_seen_turn = g.steps.size()
		_draw_plan()
		if drafts.turn() == drafts.me() and drafts.me() >= 0 and chimes:
			Audio.play_ui("ui_confirm")
			if not DisplayServer.window_is_focused():
				DisplayServer.window_request_attention()
	board.refresh()
	_draw_turn()


func _draw_turn() -> void:
	var mine := drafts.me() >= 0 and drafts.turn() == drafts.me()
	var ban := drafts.turn_is_ban()
	var other := drafts.name_of(drafts.turn())
	var id := board.hover
	_turn_line.text = "Your Turn To %s" % ("Ban" if ban else "Pick") if mine else "%s Is %s" % [other, "Banning" if ban else "Picking"]
	_turn_sub.text = _notice if _notice != "" else "%s can't see what you're looking at until you lock it in." % drafts.name_of(_other()) if mine \
		else "Step %d Of %d" % [drafts.game().steps.size() + 1, board.steps.size()]
	_tint(_turn_sub, DarkRelay.WARN if _notice != "" else DarkRelay.TEXT_2)
	_lock.visible = drafts.me() >= 0
	_plans.visible = drafts.me() >= 0
	_lock.disabled = not mine or id == "" or _sending.has("lock")
	_lock.text = "%s %s" % ["Ban" if ban else "Lock In", store.by_id[id].display_name] if mine and id != "" else "Ban" if mine and ban else "Lock In"


func _draw_clock() -> void:
	var now := drafts.clock()
	var left: float = now.left
	var extra: bool = left <= 0.0 and now.reserve > 0.0
	_clock.visible = drafts.state.timer != "none"
	_clock.text = _time(now.reserve if extra else left)
	var mine := drafts.turn() == drafts.me()
	var low: bool = (now.reserve if extra else left) <= LOW_CLOCK
	_tint(_clock, DarkRelay.WARN if extra or (low and mine) else DarkRelay.UI_LINE if mine else _color_of(drafts.turn()))
	if extra:
		var side := CaptainDrafts.side_of(drafts.game(), drafts.turn())
		board._cols[side].aside.text = "+%s Extra" % _time(now.reserve)
	var line := ""
	if drafts.state.parked:
		line = "The clock waits until both captains are here."
	elif not drafts.captains()[0].here or not drafts.captains()[1].here:
		line = _lost_text()
	if line != "" and _notice == "":
		_turn_sub.text = line
	elif _notice == "" and _turn_sub.text != "" and not _over_kind == "lost":
		_draw_turn()


## Setting a color lays the label out again, so only when it changed (this
## runs every frame).
static func _tint(l: Label, col: Color) -> void:
	if l.get_theme_color("font_color") != col:
		l.add_theme_color_override("font_color", col)


static func _time(seconds: float) -> String:
	var n := ceili(maxf(0.0, seconds))
	return "%d:%02d" % [n / 60, n % 60]


## The player looks at a Voyager in their turn. Nobody else is told.
func hover(id: String) -> void:
	if drafts.me() < 0 or drafts.turn() != drafts.me() or board.used_as(id) != "":
		return
	if not board.allowed(board.cursor, id):
		_notice = "You Already Played %s This Series." % store.by_id[id].display_name
		_notice_left = NOTICE_SECONDS
		_draw_turn()
		return
	_notice = ""
	drafts.hover = id
	board.hover = id
	board.refresh()
	_draw_turn()


func lock_in() -> void:
	if drafts.turn() != drafts.me() or drafts.me() < 0 or board.hover == "" or _sending.has("lock"):
		return
	# Until the service answers, so a second press doesn't take the next turn.
	_lock.disabled = true
	await _act("lock", {"game": drafts.state.games.size(), "step": drafts.game().steps.size(), "id": board.hover})
	if is_inside_tree() and _live.visible and not drafts.state.is_empty():
		_draw_turn()


# ----------------------------------------------------------- saved plans

func _fill_plans() -> void:
	_plans.clear()
	_plans.add_item("My Saved Plans")
	for p: Dictionary in store.plans:
		if p.get("format", "") == drafts.state.format:
			_plans.add_item(p.name)
			if p.name == _plan.get("name", ""):
				_plans.select(_plans.item_count - 1)
	_plans.disabled = _plans.item_count == 1
	if _plans.disabled:
		_plans.tooltip_text = "You Have No Saved Plans For This Format"
	if not _plan.is_empty():
		_draw_plan()


## Shows a plan beside the player's own picks ("" closes it).
func open_plan(plan_name: String) -> void:
	_plan = store.get_plan(plan_name)
	_draw_plan()
	board.refresh()


## The plan's Voyagers for this game. What is gone already is dark; a click
## looks at one.
func _draw_plan() -> void:
	if is_instance_valid(_plan_panel):
		if _plan_panel.get_parent() != null:
			_plan_panel.get_parent().remove_child(_plan_panel)
		_plan_panel.queue_free()
	_plan_panel = null
	board.extra_panel = null
	board.extra_team = -1
	if _plan.is_empty() or drafts.me() < 0:
		return
	var games: Array = _plan.get("games", [_plan.steps])
	var at := mini(drafts.state.games.size(), games.size()) - 1
	var ids: Array = games[at] if at >= 0 and games[at] is Array else _plan.steps
	var ours := int(_plan.get("team", 0))
	var steps := DraftToolStore.steps_for(drafts.state.format, store.champions)
	_plan_panel = PanelContainer.new()
	_plan_panel.name = "PlanPanel"
	var style := DarkRelay.inset_style()
	style.border_color = Color(DarkRelay.UI_LINE, 0.5)
	style.set_border_width_all(1)
	_plan_panel.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_1 + 2)
	_plan_panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := DarkRelay.label(_plan.name, DarkRelay.FS_SMALL, DarkRelay.UI_LINE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)
	var close := _button("Close", func() -> void:
		_plans.select(0)
		open_plan(""))
	close.custom_minimum_size.y = DarkRelay.H_SM
	close.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	head.add_child(close)
	for part in [["Bans", ours, true], ["Picks", ours, false], ["Their Picks", 1 - ours, false]]:
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", DarkRelay.SP_1)
		row.add_theme_constant_override("v_separation", DarkRelay.SP_1)
		for i in mini(ids.size(), steps.size()):
			var id := str(ids[i])
			if steps[i].team == part[1] and steps[i].ban == part[2] and store.by_id.has(id):
				var pic := DraftBoard.small_portrait(store.by_id[id], 32)
				if board.used_as(id) != "":
					pic.modulate = Color(0.35, 0.35, 0.4)
				pic.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				pic.gui_input.connect(func(e: InputEvent) -> void:
					if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
						hover(id))
				row.add_child(pic)
		if row.get_child_count() > 0:
			col.add_child(DarkRelay.label(part[0], DarkRelay.FS_MICRO, DarkRelay.TEXT_3))
			col.add_child(row)
		else:
			row.free()
	if str(_plan.get("notes", "")) != "":
		col.add_child(_wrapped(_plan.notes, DarkRelay.FS_SMALL, DarkRelay.TEXT_2, 180))
	board.extra_panel = _plan_panel
	board.extra_team = CaptainDrafts.side_of(drafts.game(), drafts.me())


# --------------------------------------------------------- after a draft

func _draw_after() -> void:
	_clear(_after)
	_after_small = _small()
	var s := drafts.state
	var last: int = s.games.size() - 1
	var at := _shown_game if _shown_game >= 0 and _shown_game <= last else last
	var g: Dictionary = s.games[at]
	var pad := MarginContainer.new()
	for side in ["left", "right", "top"]:
		pad.add_theme_constant_override("margin_" + side, PAD if side != "top" else DarkRelay.SP_4)
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_after.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2 if _after_small else DarkRelay.SP_3)
	pad.add_child(col)
	var title := DarkRelay.title_label(after_title(at), DarkRelay.FS_DISPLAY, DarkRelay.UI_LINE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	if int(s.best) > 1:
		var score := HBoxContainer.new()
		_fill_score(score, DarkRelay.FS_TITLE + 2, g)
		col.add_child(score)
	var teams := HBoxContainer.new()
	teams.add_theme_constant_override("separation", DarkRelay.SP_4)
	col.add_child(teams)
	for captain in [int(g.blue), 1 - int(g.blue)]:
		teams.add_child(_lineup(g, captain))
	var line := HBoxContainer.new()
	col.add_child(line)
	var settling: bool = s.phase == "result" and at == last
	var ask := DarkRelay.label("How Do You Want To Settle It?" if settling and drafts.me() >= 0 else "", DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(ask)
	var verdict := DarkRelay.label(verdict_text(g), DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	verdict.name = "Verdict"
	line.add_child(verdict)
	if settling:
		col.add_child(_settle() if drafts.me() >= 0 else _watch_card())
	if int(s.best) > 1:
		col.add_child(DarkRelay.label("Series · First To %d" % (int(s.best) / 2 + 1), DarkRelay.FS_BODY, DarkRelay.TEXT_2))
		var cards := HBoxContainer.new()
		cards.add_theme_constant_override("separation", DarkRelay.SP_3)
		col.add_child(cards)
		for i in int(s.best):
			cards.add_child(_game_card(i, at))
	col.add_child(_spacer())
	var buttons: Array = []
	if drafts.me() >= 0:
		buttons.append(_button("Save As Plan", save_plan.bind(at), true))
		if s.phase == "next":
			buttons.append(_ready_button("Next Game"))
		elif s.phase == "result" and int(s.best) > 1:
			var next := _button("Next Game", func() -> void: pass, true)
			next.disabled = true
			next.tooltip_text = "Say Who Won First"
			buttons.append(next)
	buttons.append(_button("Leave", ask_to_leave, true))
	_after.add_child(_footer(after_text(), buttons))


func after_title(at: int) -> String:
	var s := drafts.state
	if s.phase == "done" and at == s.games.size() - 1:
		var winner := int(s.games[at].winner)
		return "%s Wins The Series" % drafts.name_of(winner) if int(s.best) > 1 else "%s Won" % drafts.name_of(winner)
	if int(s.games[at].winner) >= 0:
		return "%s Won Game %d" % [drafts.name_of(int(s.games[at].winner)), at + 1]
	return "Game %d Draft Complete" % (at + 1) if int(s.best) > 1 else "Draft Complete"


## The line at the bottom: what comes next.
func after_text() -> String:
	var s := drafts.state
	var watching := _watching_text()
	if s.phase == "done":
		return watching
	if s.phase == "result":
		return "Next: the loser of Game %d chooses a side or the draft order." % s.games.size() if int(s.best) > 1 else watching
	if s.phase == "next" and drafts.me() >= 0:
		var other: Dictionary = drafts.captains()[_other()]
		if not other.here:
			return "%s isn't here right now. The code %s brings them back." % [other.name, s.code]
		if drafts.captains()[drafts.me()].ready:
			return "Game %d starts when %s is ready too." % [s.games.size() + 1, other.name]
		if other.ready:
			return "%s is ready for Game %d." % [other.name, s.games.size() + 1]
	var loser := 1 - int(s.games[-1].winner)
	return "Next: you choose a side or the draft order." if loser == drafts.me() else "Next: %s chooses a side or the draft order." % drafts.name_of(loser)


func _lineup(g: Dictionary, captain: int) -> Control:
	var side := CaptainDrafts.side_of(g, captain)
	var color := Game.team_color(side)
	var card := _panel(DarkRelay.SP_4, Color(color, 0.55))
	(card.get_theme_stylebox("panel") as StyleBoxFlat).border_width_top = 3
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_3)
	card.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := DarkRelay.title_label("%s · %s" % [drafts.name_of(captain, true), Game.side_name(side)], DarkRelay.FS_TITLE, color)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)
	if int(g.winner) == captain:
		head.add_child(DarkRelay.label("Won", DarkRelay.FS_BODY, DarkRelay.GOOD))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	for id: String in g.picks[captain]:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cell)
		var who: ChampionData = store.by_id.get(id)
		var pic := DraftBoard.small_portrait(who, 48 if _after_small else 84)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cell.add_child(pic)
		var words := DarkRelay.label(who.display_name if who != null else id.capitalize(), DarkRelay.FS_SMALL)
		words.add_theme_font_override("font", DarkRelay.ui_font(600))
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(words)
	return card


## Which side the bots' sim data likes, from the mock draft's own numbers.
func verdict_text(g: Dictionary) -> String:
	if store.learned() == null:
		return ""
	var blue := int(g.blue)
	var scores := DraftTool.lineup_scores(store.learned(), [g.picks[blue], g.picks[1 - blue]])
	var ahead := float(scores[0]) - float(scores[1])
	if absf(ahead) < EVEN:
		return "Bot Sims Call It Even"
	return "Bot Sims %sFavor %s" % ["" if absf(ahead) >= CLEAR else "Slightly ", Game.side_name(Game.TEAM_BLUE if ahead > 0.0 else Game.TEAM_RED)]


## Three ways to a winner: play it, let bots play it, or say who won.
func _settle() -> Control:
	var s := drafts.state
	var row := HBoxContainer.new()
	row.name = "Settle"
	row.add_theme_constant_override("separation", DarkRelay.SP_4)
	var opened = s.get("match")
	var by := "" if opened == null else "You" if int(opened.by) == drafts.me() else drafts.name_of(int(opened.by))
	var bots: bool = opened != null and opened.bots
	var playing: bool = opened != null and opened.playing
	var count: String = {3: "six", 4: "eight"}.get(DraftToolStore.format_size(s.format), "ten")
	var line := "Opens a custom match with these %s Voyagers already in their seats. Bring friends, and bots take the empty seats." % count
	if opened != null and not bots:
		line = "The match is being played. You can still get in." if playing else "%s opened the custom match. The Voyagers are in their seats." % by
	var play := _settle_card(row, "Play It Yourselves", line)
	_play_button(play, "Load Into Custom Match" if opened == null or bots else "Join The Match" if playing else "Join The Lobby", false, opened != null and bots)
	line = "Bots play both teams in one online match, and you both watch the same game. It takes as long as a real match, about 30 minutes."
	if bots:
		line = "The bots are playing it now." if playing else "%s opened it. The bots start when one of you presses Watch Bots." % by
	var watch := _settle_card(row, "Watch Bots Play It", line)
	_play_button(watch, "Watch Bots Play It" if not bots else "Watch The Match" if playing else "Join The Lobby", true, opened != null and not bots)
	_say_card(row)
	return row


## A card of _settle: its title and line. Buttons go in the returned box, under
## the line.
func _settle_card(row: Control, title: String, line: String, color := DarkRelay.TEXT_2) -> VBoxContainer:
	var card := _panel(DarkRelay.SP_4)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = 1
	row.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	card.add_child(col)
	col.add_child(DarkRelay.title_label(title, DarkRelay.FS_TITLE, DarkRelay.SIGNAL))
	var words := _wrapped(line, DarkRelay.FS_BODY, color, 200)
	words.custom_minimum_size.y = 66
	words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(words)
	return col


func _play_button(card: Control, text: String, bots: bool, blocked: bool) -> void:
	var b := _button("Connecting…" if _connecting else text, play_it.bind(bots), not _after_small)
	b.name = "WatchBots" if bots else "Play"
	b.disabled = _connecting or blocked
	if blocked:
		b.tooltip_text = "The Other One Is Open Already"
	if not bots or text != "Watch Bots Play It":
		DarkRelay.make_primary(b)
	card.add_child(b)


## Goes to the online server with this draft (ui/main_menu.gd).
func play_it(bots: bool) -> void:
	var menu := get_tree().current_scene as MainMenu
	if menu == null or _connecting:
		return
	Audio.play_ui("ui_click")
	_connecting = true
	var opened = drafts.state.get("match")
	say("Connecting To The Online Server…")
	_refresh()
	menu.play_captain_draft(self, bots, opened != null and opened.playing)


## The menu couldn't get there.
func not_connected(why: String) -> void:
	_connecting = false
	_refresh()
	say(why, true)


## Someone watching the draft can watch its match too.
func _watch_card() -> Control:
	var row := HBoxContainer.new()
	row.name = "Settle"
	var opened = drafts.state.get("match")
	var card := _settle_card(row, "Who Won?", "The captains settle it." if opened == null else "The match is being played on the online server." if opened.playing else "The captains are in the online lobby.")
	if opened != null:
		_play_button(card, "Watch The Match", true, false)
	return row


## Who won: one captain says it, the other one agrees.
func _say_card(row: Control) -> void:
	var s := drafts.state
	var me := drafts.me()
	var other := drafts.name_of(_other())
	var claim = s.claim
	var tell := func(winner: int) -> Callable: return func() -> void: _act("result", {"game": s.games.size(), "winner": winner})
	var line := "Settled it another way? Say who won%s. %s has to agree." % [" and go straight to the next game" if int(s.best) > 1 else "", other]
	var buttons: Array[Button] = []
	var big := not _after_small
	if claim == null:
		if _saying:
			for captain in 2:
				buttons.append(_button("%s Won" % drafts.name_of(captain), tell.call(captain), big))
		else:
			var ask := _button("Say Who Won", func() -> void:
				Audio.play_ui("ui_click")
				_saying = true
				_refresh(), big)
			ask.name = "SayWhoWon"
			buttons.append(ask)
	elif int(claim.by) == me:
		line = "You said %s won. Waiting for %s to agree." % ["you" if int(claim.winner) == me else other, other]
		buttons.append(_button("Take It Back", tell.call(-1), big))
	else:
		line = "%s says %s won." % [other, "you" if int(claim.winner) == me else "they"]
		var agree := _button("Agree", tell.call(int(claim.winner)), big)
		agree.name = "Agree"
		DarkRelay.make_primary(agree)
		buttons.append(agree)
		buttons.append(_button("No, %s Won" % drafts.name_of(1 - int(claim.winner)), tell.call(1 - int(claim.winner)), big))
	var card := _settle_card(row, "Keep Drafting" if int(s.best) > 1 else "Say Who Won", line, DarkRelay.WARN if claim != null and int(claim.by) != me else DarkRelay.TEXT_2)
	var under := HBoxContainer.new()
	under.add_theme_constant_override("separation", DarkRelay.SP_2)
	card.add_child(under)
	for b in buttons:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text = b.text
		under.add_child(b)


## One game of the series: its picks and who won. Click it to see that draft.
func _game_card(i: int, shown: int) -> Control:
	var s := drafts.state
	var played: bool = i < s.games.size()
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := DarkRelay.inset_style()
	style.border_color = DarkRelay.UI_LINE if i == shown else DarkRelay.HULL_EDGE
	style.set_border_width_all(1)
	style.set_content_margin_all(DarkRelay.SP_3)
	card.add_theme_stylebox_override("panel", style)
	card.modulate.a = 1.0 if played else 0.45
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_2)
	card.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := DarkRelay.label("Game %d" % (i + 1), DarkRelay.FS_BODY)
	title.add_theme_font_override("font", DarkRelay.ui_font(600))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var note := ""
	var color := DarkRelay.TEXT_2
	if played and int(s.games[i].winner) >= 0:
		note = "%s Won" % drafts.name_of(int(s.games[i].winner))
		color = _color_of(int(s.games[i].winner), s.games[i])
	elif played:
		note = "No Result Yet"
	elif s.phase == "done":
		note = "Not Needed"
	elif i > int(s.best) / 2:
		note = "If Needed"
	var line := DarkRelay.label(note, DarkRelay.FS_SMALL, color)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(line)
	var size := DraftToolStore.format_size(s.format)
	for captain in ([int(s.games[i].blue), 1 - int(s.games[i].blue)] if played else [0, 1]):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", DarkRelay.SP_1 + 2)
		col.add_child(row)
		for k in size:
			var picks: Array = s.games[i].picks[captain] if played else []
			row.add_child(DraftBoard.small_portrait(store.by_id.get(picks[k]) if k < picks.size() else null, 28))
	if played:
		_let_through(col)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				show_game(i))
	return card


func _let_through(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in c.get_children():
		_let_through(child)


func show_game(i: int) -> void:
	Audio.play_ui("ui_click")
	_shown_game = i
	_refresh()


## Keeps a drafted game as a pick/ban plan. The planner's Blue drafts first.
func save_plan(at: int) -> void:
	var g: Dictionary = drafts.state.games[at]
	var plan := "Vs %s Game %d (%s)" % [drafts.name_of(_other()), at + 1, drafts.state.code]
	store.save_plan(plan, drafts.state.format, g.steps, "", {"games": [g.steps.duplicate()], "series": 1, "fearless": false,
		"team": 0 if int(g.first) == drafts.me() else 1})
	Audio.play_ui("ui_click")
	say("Saved As \"%s\"." % plan)


# --------------------------------------------- lost connection, leaving

## A captain is missing while the draft runs: say so, and what the clock does.
func _draw_over() -> void:
	var s := drafts.state
	var all := drafts.captains()
	var missing: bool = drafts.me() >= 0 and s.phase in ["selection", "draft"] and all.size() == 2 and not all[_other()].here
	if not missing:
		_waited = false
		if _over_kind == "lost":
			_close_over()
	elif not _waited and _over_kind == "":
		_open_over("lost", "%s Lost Connection" % drafts.name_of(_other()), _lost_text(), [
			["Keep Waiting", func() -> void:
				_waited = true
				_close_over()],
			["Save And Leave", drafts.leave]], "The code %s brings either of you back for 24 hours." % s.code)


## What the clock does while a captain is missing.
func _lost_text() -> String:
	var s := drafts.state
	var gone := _other() if drafts.me() >= 0 else 0 if not drafts.captains()[0].here else 1
	if s.timer == "none":
		return "There is no timer, so the draft waits for %s." % drafts.name_of(gone)
	if s.parked:
		return "The clock waits until both captains are here."
	var left := drafts.pause_left(gone)
	if left <= 0.0:
		return "The timer is running again. Missed bans are skipped and missed picks are random."
	return "The timer is paused for up to %s. After that it runs again, and missed bans are skipped and missed picks are random." % _time(left)


## Leaving a running draft asks first. A captain can come back with the code.
func ask_to_leave() -> void:
	if drafts.me() < 0 or not drafts.state.get("phase", "") in ["selection", "draft"]:
		Audio.play_ui("ui_close")
		drafts.leave()
		return
	_close_over()
	_open_over("leave", "Leave The Draft?", "The timer pauses for up to two minutes a game while you are gone. If you both leave, the draft waits."
			if drafts.state.timer != "none" else "The draft waits for you.", [
		["Stay", _close_over],
		["Save And Leave", drafts.leave]], "The code %s brings you back for 24 hours." % drafts.code)


func _open_over(kind: String, title: String, text: String, buttons: Array, under: String) -> void:
	_over_kind = kind
	_over = Control.new()
	_over.name = "Over"
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_over)
	var dim := ColorRect.new()
	dim.color = Color(DarkRelay.VOID, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.add_child(center)
	var box := PanelContainer.new()
	var style := DarkRelay.window_style()
	style.bg_color = DarkRelay.VOID
	style.set_content_margin_all(DarkRelay.SP_6)
	box.add_theme_stylebox_override("panel", style)
	center.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DarkRelay.SP_4)
	box.add_child(col)
	var head := DarkRelay.title_label(title, DarkRelay.FS_DISPLAY - 2, DarkRelay.WARN)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	_over_text = _wrapped(text, DarkRelay.FS_BODY + 1, DarkRelay.SIGNAL, 480, true)
	col.add_child(_over_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", DarkRelay.SP_2)
	col.add_child(row)
	for i in buttons.size():
		var b := _button(buttons[i][0], buttons[i][1], true)
		if i == 0:
			DarkRelay.make_primary(b)
		row.add_child(b)
	col.add_child(_wrapped(under, DarkRelay.FS_SMALL, DarkRelay.TEXT_2, 480, true))


func _close_over() -> void:
	if is_instance_valid(_over):
		_over.queue_free()
	_over = null
	_over_text = null
	_over_kind = ""
