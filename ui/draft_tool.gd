class_name DraftTool
extends Control
## The main menu's Draft Tool (Collection > Draft Tool). The first three tabs
## are client-only, the last one talks to the account service:
##
## Pick/Ban Planner: the real tournament draft order (DraftToolStore.steps_for)
##   on a DraftBoard. Click a Voyager to fill the highlighted step; the cursor
##   moves on to the next empty step. Click any step to go back and change it.
##   Plans (steps, notes, format) are saved by name.
## Tier Lists: drag Voyagers between rows (S to D by default) and inside a
##   row; several lists, saved on this PC, with share codes. "Sim Strength" is
##   built from bot-sim data and is read only (duplicate it to edit).
## Mock Draft: you against the Draft AI (ui/draft_ai.gd), which follows the
##   tier list picked in the setup bar, in the style picked there. Its top
##   three choices and why show beside its picks unless Show AI Reasons is
##   off. Timers are optional; when yours runs out your hover locks, or the
##   AI fills a pick for you (a ban is skipped).
##   You: Watch AI Vs AI makes every side a Draft AI with its own tier list
##   and style (Speed, Pause), and the finished draft says which side the
##   bots' sim data favors.
## Captain Draft: two players draft against each other live with a code
##   (ui/captain_draft.gd, ui/captain_draft_screen.gd).
##
## Series (both the planner and the mock draft): Single Game, Bo3 or Bo5,
## with Fearless on by default for Bo3 and Bo5. Fearless is team-only, as in
## the Delta Cup rulebook: a team can't pick a Voyager it already played
## earlier in the series (the other team still can; bans are not limited).
## The planner switches between games freely; a mock draft goes on with
## Next Game once a draft is complete.
##
## Everything is stored in user://draft_tool.json (DraftToolStore).

signal closed

const TABS := ["Pick/Ban Planner", "Tier Lists", "Mock Draft", "Captain Draft"]
const AI_DELAY := 1.1
## Game meta set by Play This Draft: the next Voyager select starts its bot
## seats on Auto instead of the drafted teams.
const DRAFT_BOTS_META := "draft_tool_bots"
const WATCH_SPEEDS := ["Slow", "Normal", "Fast"]
const WATCH_DELAYS := [2.0, 1.1, 0.25]
const NEW_PLAN := "New Plan"
const SERIES := [1, 3, 5]
const SERIES_LABELS := ["Single Game", "Bo3", "Bo5"]

var store: DraftToolStore
var tab := 0

var _tab_buttons: Array = []
var _pages: Array = []
var _top_right: Array = []
var _status: Label

var _margin := MarginContainer.new()

# planner
var planner: DraftBoard
var _plan_history: Array = []
var _plan_format: OptionButton
var _plan_pick: OptionButton
var _plan_name: LineEdit
var _plan_notes: LineEdit
var _our_team := 0
var _plan_series := 1
var _plan_fearless := true
var _plan_games: Array = []
var _plan_game := 0
var _plan_series_pick: OptionButton
var _plan_fearless_box: CheckButton
var _plan_game_pick: OptionButton

# tier lists
var _tier_list := DraftToolStore.SIM_LIST
var _list_box: VBoxContainer
var _rows_box: VBoxContainer
var _unranked: HFlowContainer
var _list_title: LineEdit
var _ai_tag: Label
var _readonly_note: Label
var _unranked_search: LineEdit
var _unranked_class := ""
var _start_blank := false
var _tier_buttons := {}

# mock draft
var mock: DraftBoard
var ai: DraftAI
var _mock_format: OptionButton
var _mock_side: OptionButton
var _mock_list: OptionButton
var _mock_style: OptionButton
var _mock_timers: CheckButton
var _mock_reasons: CheckButton
var _mock_clock: Label
var _mock_state: Label
var _lock_button: Button
var _think: VBoxContainer
var _think_rows: VBoxContainer
var player_team := 0
var mock_step := 0
var _mock_time := 0.0
var _ai_wait := 0.0
var _mock_history: Array = []
var _ai_cache: Array = []
var _ai_cache_step := -1
var _mock_series := 1
var _mock_fearless := true
var _mock_games: Array = []
var _mock_game := 0
var _mock_series_pick: OptionButton
var _mock_fearless_box: CheckButton
var _next_game: Button
## Watch mode: every team is a Draft AI with its own tier list and style.
var watching := false
var team_ai: Array = []
var team_list: Array = []
## Setup-bar controls shown only when watching / only when you draft.
var _watch_box: Array = []
var _watch_lists: Array = []
var _watch_styles: Array = []
var _watch_labels: Array = []
var _solo_box: Array = []
var _watch_speed := 1
var _watch_pause: CheckButton
var _undo: Button
var _play_as: OptionButton
var _play_button: Button
## [team, id] for each entry of Play As.
var _play_rows: Array = []

var captain: CaptainDraft


func _init(tool_store: DraftToolStore = null) -> void:
	store = tool_store


func _ready() -> void:
	add_to_group(SettingsSync.EDITORS)
	name = "DraftTool"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if store == null:
		store = DraftToolStore.new()
	ai = DraftAI.new()
	for t in 3:
		team_ai.append(DraftAI.new())
		team_list.append("")
	_build()
	show_tab(0)
	_layout.call_deferred()
	resized.connect(_layout)


## Esc is caught in _input (before the menu and Settings shortcuts below
## this screen see it) unless a text box is being edited, which keeps it.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not (event.is_action_pressed("main_menu") or event.is_action_pressed("ui_cancel")):
		return
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit:
		f.release_focus()
		get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	close()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event is InputEventKey and event.pressed and not event.echo and tab == 2 \
			and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
		get_viewport().set_input_as_handled()
		lock_in()


func close() -> void:
	closed.emit()
	queue_free()


func _exit_tree() -> void:
	# The AI shortlist panel is out of the tree whenever it isn't the AI's
	# turn; free it with the screen.
	if mock != null and is_instance_valid(mock.extra_panel) and mock.extra_panel.get_parent() == null:
		mock.extra_panel.free()


func _layout() -> void:
	if not is_inside_tree():
		return
	var view := size
	# Preserve the planner's action rows below the board in small windows.
	var fit := clampf(minf(view.x / 1280.0, view.y / 720.0), 0.01, 1.0)
	_margin.scale = Vector2.ONE * fit
	_margin.size = view / fit
	planner.apply_size(_margin.size)
	mock.apply_size(_margin.size)


# ------------------------------------------------------------ shell

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = DarkRelay.VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := _margin
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", DarkRelay.SP_3)
	margin.add_child(root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", DarkRelay.SP_4)
	root.add_child(top)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", DarkRelay.SP_1)
	top.add_child(tabs)
	var group := ButtonGroup.new()
	for i in TABS.size():
		var b := _button(TABS[i], show_tab.bind(i))
		b.name = "Tab%d" % i
		b.toggle_mode = true
		b.button_group = group
		b.add_theme_font_size_override("font_size", DarkRelay.FS_SUB - 2)
		b.custom_minimum_size = Vector2(130, DarkRelay.H_LG - 4)
		tabs.add_child(b)
		_tab_buttons.append(b)
	# The status line fills the gap before the tab's own buttons and clips
	# rather than widening the bar.
	_status = DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.WARN)
	_status.name = "Status"
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(_status)
	var pages_box := MarginContainer.new()
	pages_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for builder in [_build_planner, _build_tiers, _build_mock, _build_captain]:
		var r: Array = builder.call()
		_top_right.append(r[0])
		# Board pages carry their setup row above the board; the tier page
		# keeps its few buttons in the top bar.
		if r[1] is VBoxContainer:
			r[1].add_child(r[0])
			r[1].move_child(r[0], 0)
		else:
			top.add_child(r[0])
		_pages.append(r[1])
		pages_box.add_child(r[1])
	root.add_child(pages_box)


func show_tab(i: int) -> void:
	tab = i
	for k in _pages.size():
		_pages[k].visible = k == i
		_top_right[k].visible = k == i
		_tab_buttons[k].set_pressed_no_signal(k == i)
	for b in [planner, mock]:
		if not b.badge_chosen:
			b.badge_list = store.ai_list
	if i == 0:
		planner.refresh_badge_lists()
		planner.refresh()
	elif i == 1:
		_refresh_tiers()
		if _status.text == "":
			set_status("Tier Lists Are Saved On This PC")
	elif i == 2:
		_refresh_mock_lists()
		mock.refresh_badge_lists()
		# Tier lists may have changed on the Tier Lists tab: re-rank and
		# re-title.
		_ai_cache_step = -1
		_title_teams()
		_think_refresh()
	else:
		captain.refresh()


func _build_captain() -> Array:
	captain = CaptainDraft.new(store)
	return [Control.new(), captain]


## Opens the captain draft with this code (a friend's invite).
func join_captain_draft(code: String) -> void:
	show_tab(TABS.find("Captain Draft"))
	captain.join(code)


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = DarkRelay.H_MD
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


func _small(text: String, cb: Callable) -> Button:
	var b := _button(text, cb)
	b.custom_minimum_size.y = DarkRelay.H_SM
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	return b


func _caption(text: String) -> Label:
	var l := DarkRelay.label(text, DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _options(items: Array, cb: Callable) -> OptionButton:
	var o := OptionButton.new()
	o.focus_mode = Control.FOCUS_NONE
	o.custom_minimum_size.y = DarkRelay.H_MD
	for it in items:
		o.add_item(str(it))
	o.item_selected.connect(cb)
	return o


func _format_options(cb: Callable) -> OptionButton:
	var labels: Array = []
	for f in DraftToolStore.FORMAT_ORDER:
		labels.append(DraftToolStore.FORMATS[f].label)
	return _options(labels, func(i: int) -> void: cb.call(DraftToolStore.FORMAT_ORDER[i]))


func _bar_panel(parent: Control) -> HFlowContainer:
	var panel := PanelContainer.new()
	var ps := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_PANEL)
	ps.set_content_margin_all(DarkRelay.SP_3)
	panel.add_theme_stylebox_override("panel", ps)
	parent.add_child(panel)
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", DarkRelay.SP_3)
	h.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	panel.add_child(h)
	return h


func _setup_row() -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	row.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	return row


func set_status(text: String) -> void:
	_status.text = text


func _series_widgets(bar: Container, on_series: Callable, on_fearless: Callable) -> Array:
	bar.add_child(_caption("Series"))
	var pick := _options(SERIES_LABELS, func(i: int) -> void: on_series.call(SERIES[i]))
	pick.tooltip_text = "Single Game, Best Of 3 Or Best Of 5"
	bar.add_child(pick)
	var fear := CheckButton.new()
	fear.text = "Fearless"
	fear.focus_mode = Control.FOCUS_NONE
	fear.button_pressed = true
	fear.disabled = true
	fear.tooltip_text = "Team Fearless: A Team Can't Pick A Voyager It Already Played This Series"
	fear.toggled.connect(func(on: bool) -> void: on_fearless.call(on))
	bar.add_child(fear)
	return [pick, fear]


## locks[team] = {id: game} for game `game` of `games` (fills per game):
## Mock games run in order. The planner can edit any game, so it reserves
## picks from every other game, even ones later in the series.
static func series_locks(board: DraftBoard, games: Array, game: int, fearless: bool, planning := false) -> Array:
	var locks: Array = [{}, {}, {}]
	if not fearless:
		return locks
	for g in games.size() if planning else mini(game, games.size()):
		if g == game:
			continue
		var f: Array = games[g]
		for i in mini(f.size(), board.steps.size()):
			var s: Dictionary = board.steps[i]
			if not s.ban and str(f[i]) != "" and not locks[s.team].has(f[i]):
				locks[s.team][f[i]] = g + 1
	return locks


# ------------------------------------------------------------ planner

func _build_planner() -> Array:
	var right := _setup_row()
	right.add_child(_caption("Format"))
	_plan_format = _format_options(set_plan_format)
	_plan_format.name = "PlanFormat"
	right.add_child(_plan_format)
	right.add_child(_caption("Plan"))
	_plan_pick = _options([NEW_PLAN], func(i: int) -> void: load_plan(_plan_pick.get_item_text(i)))
	_plan_pick.name = "PlanPick"
	right.add_child(_plan_pick)

	var page := VBoxContainer.new()
	page.name = "PlannerPage"
	page.add_theme_constant_override("separation", DarkRelay.SP_3)
	planner = DraftBoard.new(store)
	planner.name = "PlannerBoard"
	page.add_child(planner)
	planner.step_clicked.connect(func(i: int) -> void:
		planner.cursor = i
		planner.refresh())
	planner.voyager_clicked.connect(plan_place)
	planner.voyager_activated.connect(plan_place)
	var bar := _bar_panel(page)
	bar.add_child(_button("Undo", plan_undo))
	bar.add_child(_button("Clear Step", plan_clear_step))
	bar.add_child(_button("Reset", plan_reset))
	var swap := _button("Swap Sides", plan_swap)
	swap.tooltip_text = "Plan From The Other Side Of The Draft"
	bar.add_child(swap)
	var sw := _series_widgets(bar, set_plan_series, func(on: bool) -> void:
		_plan_fearless = on
		_plan_history.clear()
		_apply_plan_locks())
	_plan_series_pick = sw[0]
	_plan_series_pick.name = "PlanSeries"
	_plan_fearless_box = sw[1]
	_plan_game_pick = _options(["Game 1"], func(i: int) -> void: set_plan_game(i))
	_plan_game_pick.name = "PlanGame"
	_plan_game_pick.visible = false
	bar.add_child(_plan_game_pick)
	_plan_name = LineEdit.new()
	_plan_name.name = "PlanName"
	_plan_name.placeholder_text = "Plan Name"
	_plan_name.custom_minimum_size = Vector2(170, DarkRelay.H_MD)
	_plan_name.focus_mode = Control.FOCUS_CLICK
	bar.add_child(_plan_name)
	_plan_notes = LineEdit.new()
	_plan_notes.name = "PlanNotes"
	_plan_notes.placeholder_text = "Notes For This Plan"
	_plan_notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plan_notes.custom_minimum_size = Vector2(260, DarkRelay.H_MD)
	_plan_notes.focus_mode = Control.FOCUS_CLICK
	bar.add_child(_plan_notes)
	bar.add_child(_button("Save Plan", save_plan))
	bar.add_child(_button("Delete Plan", delete_plan))
	var try := _button("Try It In Mock Draft", func() -> void:
		set_mock_format(planner.format)
		show_tab(2))
	DarkRelay.make_primary(try)
	bar.add_child(try)
	planner.ready.connect(func() -> void:
		planner.badge_list = store.ai_list
		planner.refresh_badge_lists()
		_set_plan_titles()
		_reset_plan_games()
		_refresh_plan_list()
		planner.refresh(), CONNECT_ONE_SHOT)
	return [right, page]


func _set_plan_titles() -> void:
	var teams := DraftToolStore.format_teams(planner.format)
	for t in 3:
		planner.team_titles[t] = Game.side_name(t) + " Team"
		var first := " · First Pick" if t == planner.first_pick_team() else ""
		planner.team_subs[t] = ("Our Side" if t == _our_team else "Expected Enemy Picks") + first if t < teams else ""


func set_plan_format(fmt: String) -> void:
	_our_team = 0
	planner.set_format(fmt)
	_plan_format.select(DraftToolStore.FORMAT_ORDER.find(fmt))
	_reset_plan_games()
	_set_plan_titles()
	planner.refresh()


func _reset_plan_games() -> void:
	_plan_games.clear()
	for g in _plan_series:
		var f: Array = []
		f.resize(planner.steps.size())
		f.fill("")
		_plan_games.append(f)
	_plan_game = 0
	planner.fill = _plan_games[0].duplicate()
	planner.cursor = 0
	_plan_history.clear()
	_plan_game_pick.clear()
	for g in _plan_series:
		_plan_game_pick.add_item("Game %d" % (g + 1))
	_plan_game_pick.visible = _plan_series > 1
	_plan_game_pick.select(0)
	_plan_fearless_box.disabled = _plan_series == 1
	_apply_plan_locks()


## Sets the planner's series length (1, 3 or 5). Games already planned are
## kept as far as they fit.
func set_plan_series(n: int) -> void:
	_sync_plan_game()
	var old := _plan_games.duplicate(true)
	_plan_series = n
	_plan_series_pick.select(SERIES.find(n))
	_reset_plan_games()
	for g in mini(old.size(), _plan_games.size()):
		_plan_games[g] = old[g]
	planner.fill = _plan_games[0].duplicate()
	planner.cursor = planner.fill.find("")
	_apply_plan_locks()


func _sync_plan_game() -> void:
	if _plan_game < _plan_games.size():
		_plan_games[_plan_game] = planner.fill.duplicate()


## Shows game `g` of the planned series.
func set_plan_game(g: int) -> void:
	if g < 0 or g >= _plan_games.size():
		return
	_sync_plan_game()
	_plan_game = g
	_plan_game_pick.select(g)
	planner.fill = _plan_games[g].duplicate()
	planner.cursor = planner.fill.find("")
	_plan_history.clear()
	_apply_plan_locks()


func _apply_plan_locks() -> void:
	_sync_plan_game()
	var fearless := _plan_fearless and _plan_series > 1
	# Old saves and plans made before enabling Fearless can already have
	# repeats. Keep each team's earliest pick and leave later slots open.
	if fearless:
		var removed := false
		for g in range(1, _plan_games.size()):
			var prior := series_locks(planner, _plan_games, g, true)
			for i in planner.steps.size():
				var step: Dictionary = planner.steps[i]
				if not step.ban and prior[step.team].has(_plan_games[g][i]):
					_plan_games[g][i] = ""
					removed = true
		if removed:
			planner.fill = _plan_games[_plan_game].duplicate()
			planner.cursor = planner.fill.find("")
			set_status("Fearless cleared repeated picks from later games.")
	planner.locks = series_locks(planner, _plan_games, _plan_game, fearless, true)
	planner.refresh()


func _plan_snapshot() -> void:
	_plan_history.append([planner.fill.duplicate(), planner.cursor])
	if _plan_history.size() > 100:
		_plan_history.pop_front()


## Puts `id` in the planner's highlighted step and moves to the next empty
## step. A Voyager already used elsewhere moves here.
func plan_place(id: String) -> void:
	if planner.cursor < 0 or planner.cursor >= planner.steps.size():
		planner.cursor = planner.fill.find("")
		if planner.cursor < 0:
			return
	if not planner.allowed(planner.cursor, id):
		set_status("%s Already Played %s This Series" % [Game.side_name(planner.steps[planner.cursor].team), store.by_id[id].display_name])
		return
	_plan_snapshot()
	var old := planner.fill.find(id)
	if old >= 0:
		planner.fill[old] = ""
	planner.fill[planner.cursor] = id
	var next := -1
	for k in range(1, planner.steps.size() + 1):
		var j := (planner.cursor + k) % planner.steps.size()
		if planner.fill[j] == "":
			next = j
			break
	planner.cursor = next
	planner.refresh()


func plan_undo() -> void:
	if _plan_history.is_empty():
		return
	var s: Array = _plan_history.pop_back()
	planner.fill = s[0]
	planner.cursor = s[1]
	planner.refresh()


func plan_clear_step() -> void:
	if planner.cursor < 0 or planner.fill[planner.cursor] == "":
		return
	_plan_snapshot()
	planner.fill[planner.cursor] = ""
	planner.refresh()


func plan_reset() -> void:
	_plan_snapshot()
	planner.fill.fill("")
	planner.cursor = 0
	planner.refresh()


func plan_swap() -> void:
	_our_team = (_our_team + 1) % DraftToolStore.format_teams(planner.format)
	_set_plan_titles()
	planner.refresh()


func _refresh_plan_list() -> void:
	var keep := _plan_name.text
	_plan_pick.clear()
	_plan_pick.add_item(NEW_PLAN)
	for n in store.plan_names():
		_plan_pick.add_item(n)
		if n == keep:
			_plan_pick.select(_plan_pick.item_count - 1)


func save_plan() -> void:
	var n := _plan_name.text.strip_edges()
	if n == "" or n == NEW_PLAN:
		set_status("Name The Plan First")
		return
	_sync_plan_game()
	store.save_plan(n, planner.format, _plan_games[0], _plan_notes.text,
		{"games": _plan_games.duplicate(true), "series": _plan_series, "fearless": _plan_fearless, "team": _our_team})
	_refresh_plan_list()
	set_status("Saved On This PC")


func delete_plan() -> void:
	var n := _plan_name.text.strip_edges()
	if store.get_plan(n).is_empty():
		return
	store.delete_plan(n)
	_plan_name.text = ""
	_refresh_plan_list()
	_plan_pick.select(0)
	set_status("Plan Deleted")


func load_plan(n: String) -> void:
	if n == NEW_PLAN:
		_plan_name.text = ""
		_plan_notes.text = ""
		set_plan_format(planner.format)
		return
	var p := store.get_plan(n)
	if p.is_empty():
		return
	_plan_series = int(p.get("series", 1)) if int(p.get("series", 1)) in SERIES else 1
	_plan_series_pick.select(SERIES.find(_plan_series))
	_plan_fearless = bool(p.get("fearless", true))
	_plan_fearless_box.set_pressed_no_signal(_plan_fearless)
	set_plan_format(str(p.get("format", "t5")))
	var games: Array = p.get("games", [p.steps])
	for g in mini(games.size(), _plan_games.size()):
		var src: Array = games[g] if games[g] is Array else []
		var f: Array = _plan_games[g]
		for i in mini(src.size(), f.size()):
			var id := str(src[i])
			f[i] = id if store.by_id.has(id) and not f.has(id) else ""
	_our_team = clampi(int(p.get("team", 0)), 0, DraftToolStore.format_teams(planner.format) - 1)
	_set_plan_titles()
	planner.fill = _plan_games[0].duplicate()
	planner.cursor = planner.fill.find("")
	_apply_plan_locks()
	_plan_name.text = n
	_plan_notes.text = str(p.get("notes", ""))
	planner.refresh()


# ------------------------------------------------------------ tier lists

func _build_tiers() -> Array:
	var right := HBoxContainer.new()
	right.add_theme_constant_override("separation", DarkRelay.SP_2)
	right.add_child(_button("Copy Share Code", copy_share_code))
	right.add_child(_button("Paste Code", func() -> void: paste_code(DisplayServer.clipboard_get())))

	var page := HBoxContainer.new()
	page.name = "TierPage"
	page.add_theme_constant_override("separation", DarkRelay.SP_4)
	var side := PanelContainer.new()
	side.custom_minimum_size.x = 290
	var ss := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_PANEL)
	ss.set_content_margin_all(DarkRelay.SP_4)
	side.add_theme_stylebox_override("panel", ss)
	page.add_child(side)
	var sc := VBoxContainer.new()
	sc.add_theme_constant_override("separation", DarkRelay.SP_2)
	side.add_child(sc)
	sc.add_child(DarkRelay.title_label("My Tier Lists", DarkRelay.FS_TITLE))
	var ls := ScrollContainer.new()
	ls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(ls)
	_list_box = VBoxContainer.new()
	_list_box.name = "Lists"
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", DarkRelay.SP_2)
	ls.add_child(_list_box)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	g.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	sc.add_child(g)
	for pair in [["New List", tier_new], ["Duplicate", tier_duplicate], ["Delete", tier_delete], ["Use For Draft AI", tier_use_for_ai]]:
		var b := _button(pair[0], pair[1])
		b.name = pair[0].replace(" ", "")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)
	sc.add_child(_caption("New Lists Start From"))
	var start := HBoxContainer.new()
	start.add_theme_constant_override("separation", DarkRelay.SP_2)
	sc.add_child(start)
	var sim_b := _small("Sim Strength", Callable())
	var blank_b := _small("Blank", Callable())
	for b in [sim_b, blank_b]:
		b.toggle_mode = true
		start.add_child(b)
	sim_b.button_pressed = true
	sim_b.pressed.connect(func() -> void:
		_start_blank = false
		sim_b.set_pressed_no_signal(true)
		blank_b.set_pressed_no_signal(false))
	blank_b.pressed.connect(func() -> void:
		_start_blank = true
		sim_b.set_pressed_no_signal(false)
		blank_b.set_pressed_no_signal(true))
	var hint := DarkRelay.label("Drag Voyagers between rows. Order inside a row matters too: the Draft AI reads each row left to right, most wanted first. Click a row's letter to rename it.", DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = 250
	sc.add_child(hint)

	var main := VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", DarkRelay.SP_3)
	page.add_child(main)
	var lp := PanelContainer.new()
	lp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lp.size_flags_stretch_ratio = 3.0
	var lps := DarkRelay.window_style()
	lps.set_content_margin_all(DarkRelay.SP_4)
	lp.add_theme_stylebox_override("panel", lps)
	main.add_child(lp)
	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", DarkRelay.SP_2)
	lp.add_child(lcol)
	var head := HFlowContainer.new()
	head.add_theme_constant_override("h_separation", DarkRelay.SP_3)
	head.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	lcol.add_child(head)
	_list_title = LineEdit.new()
	_list_title.name = "ListName"
	_list_title.focus_mode = Control.FOCUS_CLICK
	_list_title.custom_minimum_size = Vector2(240, DarkRelay.H_MD)
	_list_title.add_theme_font_override("font", DarkRelay.display_font(true))
	_list_title.add_theme_font_size_override("font_size", DarkRelay.FS_TITLE)
	_list_title.flat = true
	_list_title.tooltip_text = "Click To Rename"
	_list_title.text_submitted.connect(func(t: String) -> void: tier_rename(t))
	_list_title.focus_exited.connect(func() -> void: tier_rename(_list_title.text))
	head.add_child(_list_title)
	_ai_tag = DarkRelay.label(" Draft AI Uses This List ", DarkRelay.FS_SMALL, Color.WHITE)
	var tag_box := StyleBoxFlat.new()
	tag_box.bg_color = DarkRelay.NEBULA
	tag_box.set_corner_radius_all(DarkRelay.R_CHIP)
	tag_box.set_content_margin_all(3)
	_ai_tag.add_theme_stylebox_override("normal", tag_box)
	_ai_tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_ai_tag)
	_readonly_note = _caption("Read Only: Duplicate It To Edit")
	head.add_child(_readonly_note)
	_tier_buttons["add"] = _small("Add Row", func() -> void:
		store.add_row(_tier_list)
		_refresh_tiers())
	_tier_buttons["sort"] = _small("Sort Rows By Sim Strength", func() -> void:
		var l := store.get_list(_tier_list)
		for r in l.get("rows", []).size():
			store.sort_row(_tier_list, r)
		_refresh_tiers())
	_tier_buttons["reset"] = _small("Reset To Sim Strength", func() -> void:
		store.reset_to_sim(_tier_list)
		_refresh_tiers())
	for k in ["add", "sort", "reset"]:
		head.add_child(_tier_buttons[k])
	var rs := ScrollContainer.new()
	rs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lcol.add_child(rs)
	_rows_box = VBoxContainer.new()
	_rows_box.name = "Rows"
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.add_theme_constant_override("separation", DarkRelay.SP_1)
	rs.add_child(_rows_box)

	var up := PanelContainer.new()
	up.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var ups := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_PANEL)
	ups.set_content_margin_all(DarkRelay.SP_3)
	up.add_theme_stylebox_override("panel", ups)
	main.add_child(up)
	var ucol := VBoxContainer.new()
	ucol.add_theme_constant_override("separation", DarkRelay.SP_2)
	up.add_child(ucol)
	var uh := HFlowContainer.new()
	uh.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	ucol.add_child(uh)
	var ut := DarkRelay.label("Unranked", DarkRelay.FS_BODY + 1)
	ut.add_theme_font_override("font", DarkRelay.ui_font(700))
	uh.add_child(ut)
	_unranked_search = LineEdit.new()
	_unranked_search.placeholder_text = "Search Voyagers"
	_unranked_search.clear_button_enabled = true
	_unranked_search.focus_mode = Control.FOCUS_CLICK
	_unranked_search.custom_minimum_size = Vector2(180, DarkRelay.H_SM)
	_unranked_search.text_changed.connect(func(_t: String) -> void: _refresh_tiers())
	uh.add_child(_unranked_search)
	var chips: Array = []
	for c in ["All"] + DraftBoard.CLASSES:
		var b := _small(c, Callable())
		b.toggle_mode = true
		b.button_pressed = c == "All"
		chips.append(b)
		uh.add_child(b)
		b.pressed.connect(func() -> void:
			_unranked_class = "" if c == "All" else c
			for o in chips:
				o.set_pressed_no_signal(o == b)
			_refresh_tiers())
	var us := ScrollContainer.new()
	us.size_flags_vertical = Control.SIZE_EXPAND_FILL
	us.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ucol.add_child(us)
	_unranked = HFlowContainer.new()
	_unranked.name = "Unranked"
	_unranked.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unranked.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_unranked.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	_unranked.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	_unranked.set_drag_forwarding(Callable(), _can_drop, _drop_on.bind(-1, -1))
	us.add_child(_unranked)
	us.set_drag_forwarding(Callable(), _can_drop, _drop_on.bind(-1, -1))
	return [right, page]


func _refresh_tiers() -> void:
	if store.get_list(_tier_list).is_empty():
		_tier_list = store.ai_list
	for c in _list_box.get_children():
		c.queue_free()
	for n in store.list_names():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.toggle_mode = true
		b.button_pressed = n == _tier_list
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = DarkRelay.H_LG
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tags: Array = []
		if n == store.ai_list:
			tags.append("Draft AI")
		if store.is_read_only(n):
			tags.append("Auto")
		b.text = n + ("   · " + ", ".join(tags) if not tags.is_empty() else "")
		b.clip_text = true
		b.pressed.connect(func() -> void:
			var was := _tier_list
			if _list_title.has_focus():
				_list_title.release_focus()  # saves a typed title
			# The list being renamed keeps its new name.
			if n != was:
				_tier_list = n
			_refresh_tiers())
		_list_box.add_child(b)
	var list := store.get_list(_tier_list)
	var ro := store.is_read_only(_tier_list)
	_list_title.text = _tier_list
	_list_title.editable = not ro
	_ai_tag.visible = _tier_list == store.ai_list
	_readonly_note.visible = ro
	for k in _tier_buttons:
		_tier_buttons[k].disabled = ro
	for c in _rows_box.get_children():
		_rows_box.remove_child(c)
		c.queue_free()
	var rows: Array = list.get("rows", [])
	for r in rows.size():
		_rows_box.add_child(_make_tier_row(list, r, ro))
	for c in _unranked.get_children():
		_unranked.remove_child(c)
		c.queue_free()
	var q := _unranked_search.text.strip_edges().to_lower()
	for id in store.unranked(list):
		var d: ChampionData = store.by_id[id]
		if _unranked_class != "" and d.champion_class != _unranked_class:
			continue
		if q != "" and not d.display_name.to_lower().contains(q):
			continue
		_unranked.add_child(_tier_tile(id, -1, -1, ro))
	_refresh_mock_lists()


func _make_tier_row(list: Dictionary, r: int, ro: bool) -> Control:
	var row: Dictionary = list.rows[r]
	# Bound now: clicking another list frees this row, and the focus-exit
	# commit below must still go to this list.
	var list_name: String = list.name
	var h := HBoxContainer.new()
	h.name = "Row%d" % r
	h.add_theme_constant_override("separation", DarkRelay.SP_3)
	h.custom_minimum_size.y = 96
	var lab := PanelContainer.new()
	lab.custom_minimum_size = Vector2(84, 88)
	var ls := StyleBoxFlat.new()
	ls.bg_color = Color(str(row.color))
	ls.set_corner_radius_all(DarkRelay.R_CTL)
	ls.corner_detail = 1
	lab.add_theme_stylebox_override("panel", ls)
	h.add_child(lab)
	var lv := VBoxContainer.new()
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lab.add_child(lv)
	var name_edit := LineEdit.new()
	name_edit.text = str(row.label)
	name_edit.flat = true
	name_edit.editable = not ro
	name_edit.focus_mode = Control.FOCUS_CLICK
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.max_length = 12
	name_edit.add_theme_font_override("font", DarkRelay.display_font(true))
	name_edit.add_theme_font_size_override("font_size", DarkRelay.FS_DISPLAY if str(row.label).length() <= 2 else DarkRelay.FS_BODY)
	name_edit.add_theme_color_override("font_color", DarkRelay.VOID)
	name_edit.add_theme_color_override("font_uneditable_color", DarkRelay.VOID)
	name_edit.text_submitted.connect(func(t: String) -> void:
		store.rename_row(list_name, r, t)
		_refresh_tiers.call_deferred())
	name_edit.focus_exited.connect(func() -> void:
		if name_edit.text != str(row.label):
			store.rename_row(list_name, r, name_edit.text)
			_refresh_tiers.call_deferred())
	lv.add_child(name_edit)
	if not ro and list.rows.size() > 1:
		var rm := _small("Remove", func() -> void:
			var focus := get_viewport().gui_get_focus_owner()
			if focus is LineEdit and _rows_box.is_ancestor_of(focus):
				focus.release_focus()
			store.remove_row(list_name, r)
			_refresh_tiers.call_deferred())
		rm.tooltip_text = "Remove This Row (Its Voyagers Become Unranked)"
		rm.flat = true
		rm.add_theme_color_override("font_color", Color(DarkRelay.VOID, 0.7))
		lv.add_child(rm)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", DarkRelay.SP_2)
	flow.add_theme_constant_override("v_separation", DarkRelay.SP_2)
	flow.set_drag_forwarding(Callable(), _can_drop, _drop_on.bind(r, -1))
	h.set_drag_forwarding(Callable(), _can_drop, _drop_on.bind(r, -1))
	h.add_child(flow)
	for i in row.ids.size():
		flow.add_child(_tier_tile(str(row.ids[i]), r, i, ro))
	return h


func _tier_tile(id: String, row: int, at: int, ro: bool) -> Control:
	var t := DraftBoard.make_tile(store.by_id[id], 68)
	var root: Control = t.root
	if ro:
		root.mouse_default_cursor_shape = Control.CURSOR_ARROW
		return root
	root.mouse_default_cursor_shape = Control.CURSOR_DRAG
	root.set_drag_forwarding(
		func(_pos: Vector2) -> Variant:
			var prev := DraftBoard.make_tile(store.by_id[id], 68)
			prev.root.modulate = Color(1, 1, 1, 0.85)
			prev.root.rotation_degrees = -4
			root.set_drag_preview(prev.root)
			return {"draft_tool_voyager": id},
		_can_drop,
		func(pos: Vector2, data: Variant) -> void:
			# Dropped on a tile: land before it (left half) or after it.
			var after := pos.x > root.size.x * 0.5
			_drop_on(pos, data, row, at + (1 if after else 0) if row >= 0 else -1))
	return root


func _can_drop(_pos: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("draft_tool_voyager") and not store.is_read_only(_tier_list)


func _drop_on(_pos: Vector2, data: Variant, row: int, at: int) -> void:
	if not _can_drop(_pos, data):
		return
	tier_place(str(data.draft_tool_voyager), row, at)


## Moves `id` to row `row` at `at` (-1 end; row -1 unranked) in the open list.
func tier_place(id: String, row: int, at := -1) -> void:
	if store.place(_tier_list, id, row, at):
		_refresh_tiers.call_deferred()


func open_tier_list(n: String) -> void:
	_tier_list = n
	_refresh_tiers()


func tier_new() -> void:
	_list_title.release_focus()
	var l := store.new_list("My Tier List", _start_blank)
	_tier_list = l.name
	_refresh_tiers()


func tier_duplicate() -> void:
	_list_title.release_focus()
	var l := store.duplicate_list(_tier_list)
	if not l.is_empty():
		_tier_list = l.name
	_refresh_tiers()


func tier_delete() -> void:
	if store.is_read_only(_tier_list):
		return
	store.delete_list(_tier_list)
	_tier_list = store.ai_list
	_refresh_tiers()


func tier_rename(t: String) -> void:
	if store.is_read_only(_tier_list):
		_list_title.text = _tier_list
		return
	var n := store.rename_list(_tier_list, t)
	if n != _tier_list:
		for k in team_list.size():
			if team_list[k] == _tier_list:
				team_list[k] = n
		_tier_list = n
		_refresh_tiers.call_deferred()


func tier_use_for_ai() -> void:
	store.ai_list = _tier_list
	store.save()
	_refresh_tiers()


func copy_share_code() -> void:
	DisplayServer.clipboard_set(store.share_code(_tier_list))
	set_status("Share Code Copied")


func paste_code(code: String) -> void:
	_list_title.release_focus()
	var n := store.import_code(code)
	if n == "":
		set_status("That Isn't A Tier List Code")
		return
	_tier_list = n
	_refresh_tiers()


## The open tier list's name (for tests).
func open_list_name() -> String:
	return _tier_list


# ------------------------------------------------------------ mock draft

func _build_mock() -> Array:
	var right := _setup_row()
	right.add_child(_caption("Format"))
	_mock_format = _format_options(set_mock_format)
	_mock_format.name = "MockFormat"
	right.add_child(_mock_format)
	right.add_child(_caption("You"))
	_mock_side = _options([Game.side_name(0), Game.side_name(1), "Watch AI Vs AI"], func(i: int) -> void:
		set_mock_side(i))
	_mock_side.name = "MockSide"
	_mock_side.tooltip_text = "Draft As One Side, Or Watch The Draft AIs Draft Against Each Other"
	right.add_child(_mock_side)
	var solo_cap := _caption("AI List")
	right.add_child(solo_cap)
	_mock_list = _options([], func(i: int) -> void:
		store.ai_list = _mock_list.get_item_text(i)
		store.save()
		if not mock.badge_chosen:
			mock.badge_list = store.ai_list
			mock.refresh_badge_lists()
		_ai_cache_step = -1
		_think_refresh())
	_mock_list.name = "MockList"
	right.add_child(_mock_list)
	var style_cap := _caption("AI Style")
	right.add_child(style_cap)
	var styles: Array = DraftAI.STYLES.map(func(s): return DraftAI.STYLE_LABELS[s])
	_mock_style = _options(styles, func(i: int) -> void:
		ai.style = DraftAI.STYLES[i]
		_ai_cache_step = -1
		_think_refresh())
	_mock_style.name = "MockStyle"
	_mock_style.select(DraftAI.STYLES.find(ai.style))
	right.add_child(_mock_style)
	_solo_box = [solo_cap, _mock_list, style_cap, _mock_style]
	for t in 3:
		var team := t
		var cap := _caption(Game.side_name(t))
		cap.add_theme_color_override("font_color", Game.team_color(t))
		right.add_child(cap)
		var lo := _options([], func(i: int) -> void:
			set_watch_list(team, _watch_lists[team].get_item_text(i)))
		lo.name = "WatchList%d" % t
		lo.tooltip_text = "The Tier List This Side's Draft AI Follows"
		right.add_child(lo)
		var so := _options(styles, func(i: int) -> void:
			set_watch_style(team, DraftAI.STYLES[i]))
		so.name = "WatchStyle%d" % t
		right.add_child(so)
		_watch_labels.append(cap)
		_watch_lists.append(lo)
		_watch_styles.append(so)
	var speed_cap := _caption("Speed")
	right.add_child(speed_cap)
	var sp := _options(WATCH_SPEEDS, func(i: int) -> void: _watch_speed = i)
	sp.name = "WatchSpeed"
	sp.select(_watch_speed)
	right.add_child(sp)
	_watch_pause = CheckButton.new()
	_watch_pause.name = "WatchPause"
	_watch_pause.text = "Pause"
	_watch_pause.focus_mode = Control.FOCUS_NONE
	right.add_child(_watch_pause)
	_watch_box = [speed_cap, sp, _watch_pause]
	_mock_timers = CheckButton.new()
	_mock_timers.text = "Timers"
	_mock_timers.focus_mode = Control.FOCUS_NONE
	_mock_timers.button_pressed = true
	_mock_timers.toggled.connect(func(_on: bool) -> void: _reset_clock())
	right.add_child(_mock_timers)
	_solo_box.append(_mock_timers)
	_mock_reasons = CheckButton.new()
	_mock_reasons.text = "Show AI Reasons"
	_mock_reasons.focus_mode = Control.FOCUS_NONE
	_mock_reasons.button_pressed = true
	_mock_reasons.toggled.connect(func(_on: bool) -> void: _think_refresh())
	right.add_child(_mock_reasons)

	var page := VBoxContainer.new()
	page.name = "MockPage"
	page.add_theme_constant_override("separation", DarkRelay.SP_3)
	mock = DraftBoard.new(store)
	mock.name = "MockBoard"
	page.add_child(mock)
	mock.voyager_clicked.connect(mock_hover)
	mock.voyager_activated.connect(func(id: String) -> void:
		if mock_hover(id):
			lock_in())
	_think = VBoxContainer.new()
	_think.name = "AIThinking"
	_think.add_theme_constant_override("separation", DarkRelay.SP_2)
	_think.add_child(DarkRelay.label("Draft AI Is Thinking…", DarkRelay.FS_SMALL, DarkRelay.ENERGY_TEXT))
	_think_rows = VBoxContainer.new()
	_think_rows.add_theme_constant_override("separation", DarkRelay.SP_2)
	_think.add_child(_think_rows)
	var think_panel := PanelContainer.new()
	var tps := DarkRelay.inset_style()
	tps.border_color = Color(DarkRelay.NEBULA, 0.9)
	tps.set_border_width_all(1)
	tps.set_content_margin_all(DarkRelay.SP_3)
	think_panel.add_theme_stylebox_override("panel", tps)
	think_panel.add_child(_think)
	mock.extra_panel = think_panel
	var bar := _bar_panel(page)
	_mock_clock = DarkRelay.title_label("", DarkRelay.FS_DISPLAY, DarkRelay.SIGNAL)
	_mock_clock.name = "MockClock"
	_mock_clock.custom_minimum_size.x = 80
	bar.add_child(_mock_clock)
	_mock_state = DarkRelay.label("", DarkRelay.FS_SUB)
	_mock_state.name = "MockState"
	_mock_state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_mock_state)
	var sw := _series_widgets(bar, set_mock_series, func(on: bool) -> void:
		_mock_fearless = on
		restart_mock())
	_mock_series_pick = sw[0]
	_mock_series_pick.name = "MockSeries"
	_mock_fearless_box = sw[1]
	_next_game = _button("Next Game", next_mock_game)
	_next_game.name = "NextGame"
	_next_game.visible = false
	DarkRelay.make_primary(_next_game)
	bar.add_child(_next_game)
	_undo = _button("Undo", mock_undo)
	_undo.tooltip_text = "Undo My Last Ban Or Pick"
	bar.add_child(_undo)
	bar.add_child(_button("Restart", restart_game))
	bar.add_child(_button("Swap Sides", swap_mock_sides))
	bar.add_child(_button("Save As Plan", func() -> void:
		set_plan_format(mock.format)
		planner.fill = mock.fill.duplicate()
		planner.cursor = planner.fill.find("")
		_our_team = maxi(0, player_team)
		_set_plan_titles()
		_plan_name.text = ""
		_plan_notes.text = ""
		show_tab(0)
		set_status("Name The Plan, Then Save It")))
	_play_as = _options([], func(_i: int) -> void: pass)
	_play_as.name = "PlayAs"
	_play_as.tooltip_text = "The Voyager You Play; Bots Play The Rest Of The Draft"
	_play_as.visible = false
	bar.add_child(_play_as)
	_play_button = _button("Play This Draft", func() -> void: play_draft())
	_play_button.name = "PlayDraft"
	_play_button.tooltip_text = "Start A Bot Game With These Teams"
	_play_button.visible = false
	DarkRelay.make_primary(_play_button)
	bar.add_child(_play_button)
	_lock_button = _button("Lock In", lock_in)
	_lock_button.name = "LockIn"
	DarkRelay.make_primary(_lock_button)
	bar.add_child(_lock_button)
	mock.ready.connect(func() -> void:
		mock.badge_list = store.ai_list
		mock.refresh_badge_lists()
		set_mock_format(mock.format), CONNECT_ONE_SHOT)
	return [right, page]


func _refresh_mock_lists() -> void:
	if _mock_list == null:
		return
	_mock_list.clear()
	var names := store.list_names()
	for n in names:
		_mock_list.add_item(n)
		if n == store.ai_list:
			_mock_list.select(_mock_list.item_count - 1)
	for t in _watch_lists.size():
		if not names.has(team_list[t]):
			team_list[t] = store.ai_list
		var o: OptionButton = _watch_lists[t]
		o.clear()
		for n in names:
			o.add_item(n)
			if n == team_list[t]:
				o.select(o.item_count - 1)


func set_mock_format(fmt: String) -> void:
	mock.set_format(fmt)
	_mock_format.select(DraftToolStore.FORMAT_ORDER.find(fmt))
	var teams := DraftToolStore.format_teams(fmt)
	_mock_side.clear()
	for t in teams:
		_mock_side.add_item(Game.side_name(t))
	_mock_side.add_item("Watch AI Vs AI")
	if not watching:
		player_team = mini(player_team, teams - 1)
	_show_watch_controls()
	restart_mock()


func _show_watch_controls() -> void:
	var teams := DraftToolStore.format_teams(mock.format)
	for c in _solo_box:
		c.visible = not watching
	for c in _watch_box:
		c.visible = watching
	for t in _watch_labels.size():
		_watch_labels[t].visible = watching and t < teams
		_watch_lists[t].visible = watching and t < teams
		_watch_styles[t].visible = watching and t < teams
	if _undo != null:
		_undo.visible = not watching
		_lock_button.visible = not watching


## Picks the side you draft as; the last entry, past the teams, watches the
## Draft AIs draft against each other.
func set_mock_side(i: int) -> void:
	var teams := DraftToolStore.format_teams(mock.format)
	watching = i >= teams
	player_team = -1 if watching else i
	_show_watch_controls()
	if watching:
		_refresh_mock_lists()
		for t in 3:
			_watch_styles[t].select(DraftAI.STYLES.find(team_ai[t].style))
	restart_mock()


## Turns Watch AI Vs AI on or off (from code and tests).
func set_watching(on: bool) -> void:
	set_mock_side(DraftToolStore.format_teams(mock.format) if on else 0)


func set_watch_list(team: int, list_name: String) -> void:
	team_list[team] = list_name
	var o: OptionButton = _watch_lists[team]
	for i in o.item_count:
		if o.get_item_text(i) == list_name:
			o.select(i)
	if watching and team < mock.team_titles.size():
		_title_teams()
	_ai_cache_step = -1
	_think_refresh()


func set_watch_style(team: int, style: String) -> void:
	team_ai[team].style = style
	_watch_styles[team].select(DraftAI.STYLES.find(style))
	if watching:
		_title_teams()
	_ai_cache_step = -1
	_think_refresh()


## Swap Sides: you move to the next team; when watching, the Draft AIs
## trade tier lists and styles instead.
func swap_mock_sides() -> void:
	var teams := DraftToolStore.format_teams(mock.format)
	if watching:
		var lists: Array = team_list.slice(0, teams)
		var styles: Array = team_ai.slice(0, teams).map(func(a): return a.style)
		for t in teams:
			team_list[t] = lists[(t + teams - 1) % teams]
			team_ai[t].style = styles[(t + teams - 1) % teams]
		set_mock_side(teams)
		return
	player_team = (player_team + 1) % teams
	restart_mock()


func _title_teams() -> void:
	for t in 3:
		var first := " · First Pick" if t == mock.first_pick_team() else ""
		if watching:
			mock.team_titles[t] = team_list[t]
			mock.team_subs[t] = "%s%s · %s" % [Game.side_name(t), first, DraftAI.STYLE_LABELS[team_ai[t].style]]
		else:
			mock.team_titles[t] = "You" if t == player_team else "Draft AI"
			mock.team_subs[t] = Game.side_name(t) + first
	mock.refresh()


func set_mock_series(n: int) -> void:
	_mock_series = n
	_mock_series_pick.select(SERIES.find(n))
	_mock_fearless_box.disabled = n == 1
	restart_mock()


## Starts the series over from game 1.
func restart_mock() -> void:
	_mock_games.clear()
	_mock_game = 0
	restart_game()


## Goes on to the next game of the series, with fearless locks from the
## games before it.
func next_mock_game() -> void:
	if mock_step < mock.steps.size() or _mock_game + 1 >= _mock_series:
		return
	_mock_games.append(mock.fill.duplicate())
	_mock_game += 1
	restart_game()


## Starts the current game's draft over.
func restart_game() -> void:
	if mock == null or mock.steps.is_empty():
		return
	_mock_games.resize(_mock_game)
	mock.locks = series_locks(mock, _mock_games, _mock_game, _mock_fearless and _mock_series > 1)
	mock.fill.fill("")
	mock_step = 0
	mock.hover = ""
	_mock_history.clear()
	_mock_side.select(DraftToolStore.format_teams(mock.format) if watching else player_team)
	_title_teams()
	mock.extra_team = -1
	_begin_step()


func _begin_step() -> void:
	_ai_cache_step = -1
	mock.hover = ""
	mock.cursor = mock_step if mock_step < mock.steps.size() else -1
	_reset_clock()
	_next_game.visible = false
	_fill_play_as()
	if mock_step >= mock.steps.size():
		var more := _mock_game + 1 < _mock_series
		_mock_state.text = "Game %d Draft Complete" % (_mock_game + 1) if _mock_series > 1 else "Draft Complete"
		var verdict := draft_verdict() if watching else ""
		if verdict != "":
			_mock_state.text += " · " + verdict
		_next_game.visible = more
		_mock_clock.text = ""
		_lock_button.disabled = true
		mock.extra_team = -1
		mock.refresh()
		return
	var s: Dictionary = mock.steps[mock_step]
	var yours: bool = s.team == player_team
	_ai_wait = 0.0 if yours else (WATCH_DELAYS[_watch_speed] if watching else AI_DELAY)
	_lock_button.disabled = not yours
	var who := "You Are" if yours else "%s Is" % Game.side_name(s.team)
	var game := "Game %d Of %d · " % [_mock_game + 1, _mock_series] if _mock_series > 1 else ""
	_mock_state.text = "%s%s %s (Step %d Of %d)" % [game, who, "Banning" if s.ban else "Picking", mock_step + 1, mock.steps.size()]
	_think_refresh()


func _reset_clock() -> void:
	if mock == null or mock_step >= mock.steps.size():
		return
	var rules: DraftRules = load("res://data/draft_rules.tres")
	_mock_time = (rules.ban_time if mock.steps[mock_step].ban else rules.pick_time) if rules != null else 30.0


## The AI's ranked choices for the current step, computed once per step so
## the shortlist on screen and the pick it locks agree.
func _ai_step_choices() -> Array:
	if _ai_cache_step != mock_step or _ai_cache.is_empty():
		var s: Dictionary = mock.steps[mock_step]
		_ai_cache = _ai_choices(s.team, s.ban)
		_ai_cache_step = mock_step
	return _ai_cache


func _ai_choices(team: int, ban: bool) -> Array:
	var mine := mock.picks_of(team)
	var theirs: Array = []
	for t in DraftToolStore.format_teams(mock.format):
		if t != team:
			theirs.append_array(mock.picks_of(t))
	return ai_of(team).rank(mock.free_ids(team, not ban), mine, theirs, store.get_list(list_of(team)), store.by_id, store.learned(), ban)


## The Draft AI that drafts for `team`: its own one when watching.
func ai_of(team: int) -> DraftAI:
	return team_ai[team] if watching else ai


## The tier list `team`'s Draft AI follows.
func list_of(team: int) -> String:
	return team_list[team] if watching and team_list[team] != "" else store.ai_list


## Which finished draft the bots' sim data likes best: each team's mean
## Voyager strength plus mean synergy inside the team and counters into the
## other teams' picks (the same numbers the AI drafted with).
func draft_scores() -> Array:
	return lineup_scores(store.learned(), range(DraftToolStore.format_teams(mock.format)).map(mock.picks_of))


## The same for any teams of Voyager ids.
static func lineup_scores(learned: LearnedDraft, lineups: Array) -> Array:
	var out: Array = []
	for t in lineups.size():
		var mine: Array = lineups[t]
		var theirs: Array = []
		for o in lineups.size():
			if o != t:
				theirs.append_array(lineups[o])
		var total := 0.0
		if learned != null and not mine.is_empty():
			for id in mine:
				var key := str(id)
				var syn: Array = []
				for m in mine:
					if m != id:
						syn.append(DraftAI._syn(learned, key, str(m)))
				var ctr: Array = theirs.map(func(e): return learned.counter.get(key + "|" + str(e), 0.0))
				total += float(learned.strength.get(key, 0.0)) + DraftAI._mean(syn) + DraftAI._mean(ctr)
			total /= mine.size()
		out.append(total)
	return out


## Fills Play As once the draft is done: every drafted Voyager, your side's
## first pick selected (Blue's when watching).
func _fill_play_as() -> void:
	var done := mock_step >= mock.steps.size()
	_play_as.visible = done
	_play_button.visible = done
	_play_as.clear()
	_play_rows.clear()
	if not done:
		return
	var mine := maxi(0, player_team)
	var first := -1
	for t in DraftToolStore.format_teams(mock.format):
		for id in mock.picks_of(t):
			if not store.by_id.has(id):
				continue
			_play_rows.append([t, id])
			_play_as.add_item("%s · %s" % [Game.side_name(t), store.by_id[id].display_name])
			if t == mine and first < 0:
				first = _play_rows.size() - 1
	# OptionButton automatically selects the first item as it is added.
	if first >= 0:
		_play_as.select(first)


## The match a finished draft starts: {"lineups": [team][slot] ChampionData,
## "size", "map", "three"}. The side you play goes first (offline you are
## always slot 0 of the first team), so playing Red swaps the teams and in
## 3v3v3 the teams rotate; your Voyager takes slot 0. {} until the draft is
## finished and every pick is a known Voyager.
func draft_match(row := -1) -> Dictionary:
	if mock == null or mock_step < mock.steps.size() or _play_rows.is_empty():
		return {}
	var at: Array = _play_rows[clampi(row if row >= 0 else _play_as.selected, 0, _play_rows.size() - 1)]
	var teams := DraftToolStore.format_teams(mock.format)
	var size := int(DraftToolStore.FORMATS[mock.format].size)
	var lineups: Array = []
	for k in teams:
		var t: int = (int(at[0]) + k) % teams
		var ids: Array = mock.picks_of(t)
		if k == 0:
			ids.erase(at[1])
			ids.push_front(at[1])
		var row_data: Array = []
		for id in ids:
			if not store.by_id.has(id):
				return {}
			row_data.append(store.by_id[id])
		if row_data.size() != size:
			return {}
		lineups.append(row_data)
	var three := teams == 3
	var map := MatchSetup.MAP_DELTA if three else (MatchSetup.MAP_PRIME if size >= MatchSetup.THREE_LANE_SIZE else MatchSetup.MAP_SPIRE)
	return {"lineups": lineups, "size": size, "map": map, "three": three}


## Play This Draft: starts an offline bot game with the drafted teams, you
## as the Voyager picked in Play As. Returns false when the draft can't be
## played (not finished).
func play_draft(start := true) -> bool:
	var m := draft_match()
	if m.is_empty():
		set_status("Finish The Draft First")
		return false
	var lineups: Array = m.lineups
	var setup: MatchSetup = load("res://data/match_setup.tres")
	setup.mode = MatchSetup.Mode.THREE_TEAMS if m.three else MatchSetup.Mode.CLASSIC
	Game.picked_spire_lineup = []
	Game.picked_champion = lineups[0][0]
	Game.picked_team_size = m.size
	Game.picked_map = "" if m.three else m.map
	Game.picked_match_setup = {}
	Game.picked_random_bots = false
	var bots: Array = [[], [], []]
	for t in lineups.size():
		bots[t] = lineups[t].duplicate()
	bots[0][0] = null
	Game.picked_bot_champions = bots
	Game.picked_bot_lanes = [[], [], []]
	# Class-default relics and spells for the drafted Voyager, not the ones
	# from an earlier match.
	Game.picked_relics = []
	Game.picked_spells = []
	Game.use_recommended_reactor_page()
	Game.picked_enemy_cooldowns = false
	# Voyager select clears the drafted bot seats next time (ui/main_menu.gd).
	Game.set_meta(DRAFT_BOTS_META, true)
	if not start:
		return true
	var host: Node = get_tree().current_scene if get_tree().current_scene != null else self
	MatchLoading.change(host, "res://main.tscn", "Starting Your Draft", func(msg: String) -> void: set_status(msg))
	return true


func draft_verdict() -> String:
	var sc := draft_scores()
	if sc.is_empty() or store.learned() == null:
		return ""
	var best := 0
	for t in sc.size():
		if sc[t] > sc[best]:
			best = t
	var parts: Array = []
	for t in sc.size():
		parts.append("%s %+.2f" % [Game.side_name(t), sc[t]])
	if sc.count(sc[best]) > 1:
		return "Sim Data Calls It Even (%s)" % ", ".join(parts)
	return "Sim Data Favors %s (%s)" % [Game.side_name(best), ", ".join(parts)]


func _think_refresh() -> void:
	if mock == null or _think_rows == null:
		return
	for c in _think_rows.get_children():
		c.queue_free()
	var active: bool = mock_step < mock.steps.size() and mock.steps[mock_step].team != player_team
	mock.extra_team = mock.steps[mock_step].team if active and _mock_reasons.button_pressed else -1
	if mock.extra_team >= 0:
		var s: Dictionary = mock.steps[mock_step]
		var list := store.get_list(list_of(s.team))
		for r in _ai_step_choices().slice(0, 3):
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", DarkRelay.SP_2)
			row.add_child(AbilityIcons.rect(AbilityIcons.portrait(store.by_id[r.id]), 36))
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 0)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var at := DraftToolStore.tier_of(list, r.id)
			var tier := " · %s" % list.rows[at.x].label if at.x >= 0 else ""
			var nm := DarkRelay.label(store.by_id[r.id].display_name + tier, DarkRelay.FS_SMALL)
			nm.add_theme_font_override("font", DarkRelay.ui_font(700))
			v.add_child(nm)
			var why := DarkRelay.label(r.reason, DarkRelay.FS_MICRO + 1, DarkRelay.TEXT_2)
			why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			why.custom_minimum_size.x = 160
			v.add_child(why)
			row.add_child(v)
			_think_rows.add_child(row)
	mock.refresh()


func _process(delta: float) -> void:
	# The mock draft waits while another tab or the Profile is on top.
	if not is_visible_in_tree() or mock == null or tab != 2 or mock_step >= mock.steps.size():
		return
	var s: Dictionary = mock.steps[mock_step]
	if s.team != player_team:
		_mock_clock.text = ""
		_mock_clock.visible = false
		if not (watching and _watch_pause.button_pressed):
			_ai_wait -= delta
		if _ai_wait <= 0.0:
			ai_lock()
		return
	if _mock_timers.button_pressed:
		_mock_time -= delta
		_mock_clock.text = "0:%02d" % maxi(0, ceili(_mock_time))
		_mock_clock.add_theme_color_override("font_color", DarkRelay.BAD if _mock_time < 6.0 else Game.team_color(player_team))
		if _mock_time <= 0.0:
			_time_up()
	else:
		_mock_clock.text = ""
	_mock_clock.visible = _mock_clock.text != ""


func _time_up() -> void:
	var s: Dictionary = mock.steps[mock_step]
	if mock.hover != "" and not mock.fill.has(mock.hover):
		lock_in()
	elif s.ban:
		_commit("")
	else:
		var r := _ai_choices(player_team, false)
		_commit(r[0].id if not r.is_empty() else "")


## Hovers `id` for the player's step (shown faintly in the step). Returns
## false when it can't be taken (not your turn, used, or fearless-locked).
func mock_hover(id: String) -> bool:
	if mock_step >= mock.steps.size() or mock.steps[mock_step].team != player_team or mock.fill.has(id):
		return false
	if not mock.allowed(mock_step, id):
		set_status("You Already Played %s This Series" % store.by_id[id].display_name)
		return false
	mock.hover = id
	mock.refresh()
	return true


## Locks the player's hovered Voyager.
func lock_in() -> void:
	if mock_step >= mock.steps.size() or mock.steps[mock_step].team != player_team:
		return
	if mock.hover == "" or mock.fill.has(mock.hover):
		set_status("Pick A Voyager First")
		return
	_commit(mock.hover)


## The AI locks its top choice for the current step.
func ai_lock() -> void:
	if mock_step >= mock.steps.size():
		return
	var r := _ai_step_choices()
	_commit(r[0].id if not r.is_empty() else "")


func _commit(id: String) -> void:
	_ai_cache_step = -1
	if mock.steps[mock_step].team == player_team:
		_mock_history.append(mock_step)
	mock.fill[mock_step] = id
	mock_step += 1
	_begin_step()


## Rewinds to just before the player's last step.
func mock_undo() -> void:
	if _mock_history.is_empty():
		return
	var to: int = _mock_history.pop_back()
	for i in range(to, mock.steps.size()):
		mock.fill[i] = ""
	mock_step = to
	_begin_step()
