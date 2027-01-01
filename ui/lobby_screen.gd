class_name LobbyScreen
extends Control
## The online lobby and champion draft (net/lobby.tscn), shown between
## joining a server and the match, and again after every match.
##
## Lobby: both teams' seats (players and bots). Click a bot seat to move
## there, press Ready; the lobby leader can Start without waiting. The leader
## also picks the next match's map and team size above the seats (M steps to
## the next map); everyone else sees the choice there. Draft: bans
## across the top, each team's picks down the sides (teammates' hovers in
## italics), whose turn it is and the timer in the middle, and the champion
## grid. Click a champion to hover it (teammates see that), then Lock in (or
## double-click, or Enter) on your turn. Hovering a champion card shows its
## 3D model and abilities beside it (ui/champion_hover_card.gd); the mouse
## wheel steps through the passive and Q/W/E/R. Under the grid, pick your
## two utility spells (D and F) any time until the draft ends; teammates see
## them on your seat.
##
## Spectators (joined with Spectate, or moved there with the Spectate button)
## see the seats and the draft but can't ready, start, hover or lock; the
## draft shows as no team sees it, so bans stay hidden until the ban turn
## ends. Clicking a free seat, or Play, takes a seat again (lobby only).
## When the match starts a spectator opens the match view like a player.
## With no player seated, a spectator gets Watch Bots in place of Start Now:
## every seat is a bot, the full draft runs, and the spectators watch it.
##
## Competition row (net/competition.gd), under the map row: the draft format
## (Standard or Tournament: one ban at a time, two ban phases), the series
## length (best of 1, 3 or 5) with its score, and a name for each team. A
## referee (joined with the admin password) or, with no referee online, the
## lobby leader can change them; everyone else sees them. Team names replace
## Blue / Red / Green everywhere in the match.
##
## Read-only: every choice goes to the server through DedicatedServer, and
## the screen redraws from the `_lobby` and `_draft` messages it sends back.

const MENU_SCENE := "res://menu.tscn"
const ONLINE_SCENE := "res://net/client.tscn"
const GRID_COLUMNS := 8
const CARD_SIZE := Vector2(112, 0)
const CARD_PORTRAIT := 38
const CARD = preload("res://ui/voyager_select_card.gd")
## Laid out at 1600x900 (the mockup) and scaled to the window, like the
## offline select (ui/champion_select.gd).
const DESIGN_SIZE := Vector2(1600, 900)
const MIN_SCALE := 0.8
const COL_DIM := Color(0.72, 0.74, 0.8)
const COL_GOOD := Color(0.55, 0.95, 0.6)

var net: DedicatedServer
var _champions: Array = []
var _by_path := {}
var _selected := ""
## Draft phase of the last state, so a ban choice is dropped when picks start.
var _last_draft_phase := ""
var _time_left := 0.0

var _header := preload("res://ui/voyager_select_header.gd").new()
var _title: Label
var _status: Label
## Big bar under the status during the draft, in the acting team's color:
## "RED TEAM IS BANNING", "YOUR TURN TO BAN", "BLUE TEAM IS PICKING".
var _turn_banner: PanelContainer
var _turn_drawn := []  # [text, color] the turn banner shows
var _turn_label: Label
## True while the banner asks the local player to act (it pulses).
var _turn_mine := false
var _bans: RichTextLabel
var _teams_row := preload("res://ui/voyager_select_layout.gd").new()
var _team_boxes: Array = []
var _filter := preload("res://ui/voyager_filter.gd").new()
var _grid: GridContainer
var _cards := {}
var _detail := preload("res://ui/voyager_select_detail.gd").new()
var _ready_btn: Button
var _start_btn: Button
var _spire_panel := preload("res://ui/spire_select.gd").new()
## Middle of the lobby before the draft: who is ready, what happens next.
var _waiting: Control
var _waiting_head: Label
var _waiting_count: Label
var _waiting_mode: Label
var _waiting_hint: Label
## The last server notice shown in the status line (kept in the lobby).
var _notice_text := ""
var _notice_left := 0.0
## The Jammer spot pick (5v5 Relay Prime), in the grid's place during the final phase.
var _jammer := JammerPickPanel.new()
## Our captain has pressed Place Jammer (the spot stays changeable on the server until time runs out).
var _jammer_placed := false
## Last teammate ping shown, so each ping flashes once.
var _jammer_ping_id := -1
## The captain's chosen spot before Place Jammer (-1 = none).
var _jammer_choice := -1
## Seconds left on the Jammer pick (draft_state.jammer.time_left, counted down here).
var _jammer_left := 0.0
var _resume_draft: Button
var _lock_btn: Button
## Opens the chosen Voyager with a Voyager Key (locked Voyagers only).
var _key_btn: Button
## The Voyager the Key button asks about again before it spends the Key.
var _key_asked := ""
var _key_busy := false
## Spectate (from a seat) or Play (back to a seat), lobby only.
var _spectate_btn: Button
var _friends_btn: Button
var _leave_btn: Button
var _remove_draft: Button
## "Spectating: ..." line under the status.
var _watchers: Label
## Competition row: draft format, series, team names, series reset.
var _comp_row: HFlowContainer
var _draft_pick: OptionButton
var _series_pick: OptionButton
var _name_edits: Array = []
var _reset_series_btn: Button
var _selection_row := HFlowContainer.new()
var _swap_sides := Button.new()
var _first_pick := Button.new()
var _pick_info := Label.new()
## Two-team tournaments: the First Selection window before the draft.
var _first_sel := FirstSelectionPanel.new()
## The series line under the competition row: game, score in team colors,
## referee, password.
var _comp_info: RichTextLabel
## Tournament pick reserves, one per team in its color, under the turn banner.
var _reserve_line: RichTextLabel
## Local copies of each team's reserve, counted down between draft messages.
var _reserve_left: Array = []
var _has_reserve := false
## Lobby settings row: map and team size (the leader can change them).
var _settings_row: HBoxContainer
var _map_pick: OptionButton
var _size_pick: OptionButton
var _next_map_btn: Button
var _scroll: ScrollContainer
## Path of the champion card under the mouse ("" for none), and the floating
## card beside it.
var _hover := ""
var _hover_card: ChampionHoverCard
var _loadout_summary := DarkRelay.label("", DarkRelay.FS_BODY)
var _spell_picker: SpellPicker
## Reactor tile in the bottom bar (opens ui/reactor_panel.gd) and the open
## panel, or null. The server keeps each seat's page (net/draft.gd).
var _reactor_tile: Button
## The looks our account has for the Voyager we chose.
var _skin_drop: OptionButton
var _skin_ids := []
var _skin_voyager := ""
var _skin_busy := false
## Spells and the Reactor tile, shown together while drafting.
var _loadout_box: HBoxContainer
var _reactor_panel: ReactorPanel = null
## Voyager whose remembered page we last sent (so a new pick sends its own).
var _reactor_sent_for := ""
## The broadcast draft board laid over the lobby for spectators during a
## draft (ui/broadcast_draft.gd). The spectate_broadcast key (B) switches it
## off and on; it starts on, except for referees, who need the lobby buttons.
var _broadcast: BroadcastDraft
var _broadcast_on := true
var _broadcast_set := false
## The hover card sits on its own unscaled layer: it places itself in window pixels.
var _hover_layer := CanvasLayer.new()


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_window)
	_fit_window()
	_champions = ChampionSelect.find_champions()
	for c in _champions:
		_by_path[c.resource_path] = c
	_build()
	_boot.call_deferred()


func _boot() -> void:
	net = DedicatedServer.instance(get_tree())
	var delay_control := PauseBanner.make_delay_control(net)
	_comp_row.add_sibling(delay_control)
	if not net.is_client():
		_back_to_menu("Not Connected To A Server.")
		return
	net.lobby_received.connect(func(_i: Dictionary) -> void: _refresh())
	net.draft_received.connect(_on_draft)
	net.welcomed.connect(func(_c: int, _t: int) -> void: _open_match())
	net.notice_received.connect(_on_notice)
	net.rejected.connect(func(reason: String) -> void: _back_to_menu("The Server Said: " + reason))
	net.disconnected.connect(func() -> void: _back_to_menu("Lost Connection To The Server."))
	net.ranked_over.connect(func(why: String) -> void: _back_to_menu(why))
	if net.my_champ_id != 0 or net.watch_ready:
		_open_match()
		return
	_on_draft(net.draft_state)
	if AccountSession.signed_in() and await AccountProgress.refresh(self) and is_inside_tree():
		_refresh()


## Scales the screen so the 1600x900 layout fills the window (never below
## MIN_SCALE; past that the body scrolls).
func _fit_window() -> void:
	var win := get_viewport().get_visible_rect().size
	var k := maxf(MIN_SCALE, minf(win.x / DESIGN_SIZE.x, win.y / DESIGN_SIZE.y))
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	scale = Vector2(k, k)
	position = Vector2.ZERO
	size = win / k
	if _reactor_panel != null:
		_reactor_panel.position = Vector2.ZERO
		_reactor_panel.size = size


func _on_notice(text: String, color: Color) -> void:
	text = TeamColors.local_text(text, color)
	_notice_text = text
	_status.text = text
	_notice_left = 3.0 if _phase() == DedicatedServer.PHASE_DRAFT else 0.0


func _process(delta: float) -> void:
	if _notice_left > 0.0:
		_notice_left = maxf(0.0, _notice_left - delta)
		if _notice_left == 0.0:
			_update_banner()
	if _turn_banner != null and _turn_banner.visible:
		_turn_banner.modulate.a = 0.78 + 0.22 * sin(Time.get_ticks_msec() / 180.0) if _turn_mine else 1.0
	if _jammer_left > 0.0:
		_jammer_left = maxf(0.0, _jammer_left - delta)
	if _time_left > 0.0 or _jammer_on():
		_time_left = maxf(0.0, _time_left - delta)
		_update_banner()
	elif _reserve_team() >= 0:
		# The turn clock ran out: the picking team's reserve drains instead.
		var t := _reserve_team()
		_reserve_left[t] = maxf(0.0, float(_reserve_left[t]) - delta)
		_update_banner()
	_update_hover()
	var cd: float = net.lobby.get("countdown", -1.0) if net != null else -1.0
	if cd >= 0.0 and _phase() == DedicatedServer.PHASE_LOBBY:
		net.lobby.countdown = maxf(0.0, cd - delta)
		_update_banner()


## Mouse wheel over a champion card steps through its passive and abilities
## (instead of scrolling the grid).
func _input(event: InputEvent) -> void:
	if _reactor_panel != null or _hover == "" or not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_hover_card.cycle(1)
	elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_hover_card.cycle(-1)
	else:
		return
	_hover_card.show_for(_by_path[_hover], _cards[_hover].get_global_rect())
	get_viewport().set_input_as_handled()


func _update_hover() -> void:
	var at := ""
	var mouse := get_viewport().get_mouse_position()
	# The Reactor editor covers the grid: no hover card over it.
	var board_up := (_broadcast != null and _broadcast.visible) or _reactor_panel != null
	if not board_up and _scroll.is_visible_in_tree() and _scroll.get_global_rect().has_point(mouse):
		for path in _cards:
			var card: PanelContainer = _cards[path]
			if card.visible and card.mouse_filter != Control.MOUSE_FILTER_IGNORE and card.get_global_rect().has_point(mouse):
				at = path
				break
	if at == _hover:
		return
	_hover = at
	_draw_cards()
	if at == "":
		_hover_card.show_for(null, Rect2())
	else:
		_hover_card.show_for(_by_path[at], _cards[at].get_global_rect())


func _unhandled_input(event: InputEvent) -> void:
	if _reactor_panel != null:
		return
	if net != null and net.spectating and _phase() == DedicatedServer.PHASE_DRAFT \
			and not (get_viewport().gui_get_focus_owner() is LineEdit) \
			and Keybinds.pressed(event, "spectate_broadcast") and BroadcastDraft.can_show(net.draft_state):
		get_viewport().set_input_as_handled()
		_broadcast_on = not _broadcast_on
		_broadcast_set = true
		_refresh()
		return
	if event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		_leave()
	elif event is InputEventKey and event.pressed and not event.echo \
			and (event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_KP_ENTER):
		get_viewport().set_input_as_handled()
		if _phase() == DedicatedServer.PHASE_DRAFT:
			_lock()
		elif _phase() == DedicatedServer.PHASE_LOBBY:
			_toggle_ready()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		get_viewport().set_input_as_handled()
		_cycle_map()


# ------------------------------------------------------------ building

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = VoyagerSelectLayout.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 14)
	root.add_child(margin)
	var body_scroll := ScrollContainer.new()
	# Sideways too: the team panels can be wider than a small window at a large
	# UI scale, and must not push the bottom bar's buttons out of it.
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.follow_focus = true
	margin.add_child(body_scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	body_scroll.add_child(col)

	# Header: mode on the left, title and the gold status line in the
	# middle, the turn clock on the right.
	_title = _header.title
	_title.text = "Lobby"
	_header.mode_label.text = "Online"
	col.add_child(_header)
	_status = _header.status
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Whose turn it is, in the acting team's color (a slim pill under the status).
	var banner_row := CenterContainer.new()
	col.add_child(banner_row)
	_turn_banner = PanelContainer.new()
	_turn_banner.name = "TurnBanner"
	_turn_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_turn_banner.visible = false
	_turn_label = DarkRelay.label("", DarkRelay.FS_BODY)
	_turn_label.name = "TurnLabel"
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn_banner.add_child(_turn_label)
	# The pick reserves sit beside the pill, so the grid keeps its rows.
	var banner_box := HBoxContainer.new()
	banner_box.add_theme_constant_override("separation", 22)
	banner_row.add_child(banner_box)
	banner_box.add_child(_turn_banner)
	_reserve_line = _rich_line(13)
	_reserve_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	banner_box.add_child(_reserve_line)
	_watchers = DarkRelay.label("", DarkRelay.FS_SMALL)
	_watchers.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_watchers.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_watchers.add_theme_color_override("font_color", VoyagerSelectLayout.DIM)
	_watchers.visible = false
	col.add_child(_watchers)

	_settings_row = HBoxContainer.new()
	_settings_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_settings_row.add_theme_constant_override("separation", 10)
	col.add_child(_settings_row)
	_settings_row.add_child(DarkRelay.label("Map", DarkRelay.FS_BODY, VoyagerSelectLayout.DIM))
	_map_pick = _dropdown(190.0)
	for id in MatchSetup.MAPS:
		_map_pick.add_item(MatchSetup.map_title(id))
		_map_pick.set_item_metadata(_map_pick.item_count - 1, id)
	_map_pick.item_selected.connect(func(i: int) -> void:
		_send_settings(_map_pick.get_item_metadata(i), _lobby_size()))
	_settings_row.add_child(_map_pick)
	_next_map_btn = Button.new()
	_next_map_btn.text = "Next Map  (M)"
	_next_map_btn.focus_mode = Control.FOCUS_NONE
	VoyagerSelectLayout.style_button(_next_map_btn, false)
	_next_map_btn.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_next_map_btn.custom_minimum_size.y = 32
	_next_map_btn.pressed.connect(_cycle_map)
	_settings_row.add_child(_next_map_btn)
	_settings_row.add_child(DarkRelay.label("   Team Size", DarkRelay.FS_BODY, VoyagerSelectLayout.DIM))
	_size_pick = _dropdown(90.0)
	for n in range(1, DedicatedServer.MAX_TEAM_SIZE + 1):
		_size_pick.add_item("%dv%d" % [n, n])
		_size_pick.set_item_metadata(_size_pick.item_count - 1, n)
	_size_pick.item_selected.connect(func(i: int) -> void:
		_send_settings(_lobby_map(), _size_pick.get_item_metadata(i)))
	_settings_row.add_child(_size_pick)

	_build_comp_row(col)

	_bans = RichTextLabel.new()
	_bans.bbcode_enabled = true
	_bans.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bans.fit_content = true
	_bans.scroll_active = false
	_bans.add_theme_font_size_override("normal_font_size", DarkRelay.FS_BODY)
	_bans.add_theme_font_size_override("bold_font_size", DarkRelay.FS_BODY)
	_bans.add_theme_color_override("default_color", VoyagerSelectLayout.SOFT)
	col.add_child(_bans)

	col.add_child(_teams_row)
	var mid := _teams_row.selection
	for t in 3:
		_team_boxes.append(_team_box(t))
		_teams_row.place_team(_team_boxes[t].panel, t == 0)

	var scroll := ScrollContainer.new()
	_build_waiting(mid)
	mid.add_child(_spire_panel)
	_spire_panel.hide()
	_spire_panel.chosen.connect(func(path: String): net.send_lock(path))
	mid.add_child(_filter)
	_filter.changed.connect(_apply_filter)
	_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size.y = 175
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mid.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = GRID_COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.resized.connect(func():
		_grid.columns = clampi(int((scroll.size.x - 8.0 + 6.0) / (CARD_SIZE.x + 6.0)), 1, GRID_COLUMNS))
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_grid)
	for c in _champions:
		var card := _make_card(c)
		_grid.add_child(card)
		_cards[c.resource_path] = card
	mid.add_child(_detail)
	mid.add_child(_jammer)
	_jammer.hide()
	# The captain's choice goes to the server as the team's hover (teammates
	# see it live); Place Jammer sends it as the final spot.
	_jammer.spot_chosen.connect(func(i: int) -> void:
		_jammer_choice = i
		net.send_jammer_hover(i)
		_refresh())
	_jammer.spot_pinged.connect(func(i: int) -> void: net.send_jammer_ping(i))
	_jammer.confirm_requested.connect(_place_jammer)
	_jammer.fog_changed.connect(_refresh)

	# Bottom bar: spells and Reactor, then the loadout and bond line with the
	# main buttons. In a narrow window the second group drops to its own line.
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", VoyagerSelectLayout.bar_style())
	root.add_child(bar)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 6)
	bar.add_child(flow)
	_loadout_box = HBoxContainer.new()
	_loadout_box.add_theme_constant_override("separation", 12)
	flow.add_child(_loadout_box)
	var buttons := HBoxContainer.new()
	buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_theme_constant_override("separation", 12)
	flow.add_child(buttons)
	_spell_picker = SpellPicker.new()
	_spell_picker.button_width = 140.0
	_spell_picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_spell_picker.changed.connect(func(ids: Array) -> void: net.send_spells(ids))
	var spells_label := DarkRelay.label("Spells", DarkRelay.FS_BODY, VoyagerSelectLayout.DIM)
	spells_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_loadout_box.add_child(spells_label)
	_loadout_box.add_child(_spell_picker)
	_reactor_tile = Button.new()
	_reactor_tile.name = "ReactorTile"
	_reactor_tile.focus_mode = Control.FOCUS_NONE
	_reactor_tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_reactor_tile.custom_minimum_size = Vector2(190, 36)
	_reactor_tile.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_reactor_tile.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_reactor_tile.add_theme_constant_override("icon_max_width", 28)
	_reactor_tile.pressed.connect(_open_reactor)
	_loadout_box.add_child(_reactor_tile)
	_skin_drop = _dropdown(150)
	_skin_drop.name = "SkinDropdown"
	_skin_drop.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skin_drop.tooltip_text = "The look you wear in this match. You open more in the Collection."
	_skin_drop.allow_reselect = true
	_skin_drop.item_selected.connect(_wear_skin)
	_skin_drop.hide()
	_loadout_box.add_child(_skin_drop)
	# Room for the list in a small window.
	_skin_drop.visibility_changed.connect(func() -> void: spells_label.visible = not _skin_drop.visible)
	_loadout_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loadout_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_loadout_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loadout_summary.custom_minimum_size.x = 160
	_loadout_summary.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_loadout_summary.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_loadout_summary.add_theme_color_override("font_color", DarkRelay.GOLD)
	buttons.add_child(_loadout_summary)
	var filler := Control.new()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(filler)
	_loadout_summary.visibility_changed.connect(func(): filler.visible = not _loadout_summary.visible)
	_ready_btn = _button("Ready  (Enter)", _toggle_ready, true)
	buttons.add_child(_ready_btn)
	_start_btn = _button("Start Now", func() -> void: net.send_start(), false)
	_start_btn.tooltip_text = "Start the draft without waiting for everyone to be ready (lobby leader only)"
	buttons.add_child(_start_btn)
	_lock_btn = _button("Lock In  (Enter)", _lock, true)
	buttons.add_child(_lock_btn)
	_key_btn = _button("", _open_with_key, true)
	_key_btn.name = "KeyButton"
	_key_btn.hide()
	buttons.add_child(_key_btn)
	_resume_draft = _button("Resume Draft", func(): net.send_pause(false), false)
	_resume_draft.hide()
	buttons.add_child(_resume_draft)
	_spectate_btn = _button("Spectate", func() -> void: net.send_spectate(not net.spectating), false)
	_spectate_btn.tooltip_text = "Watch the next match instead of playing (a bot takes your seat)"
	buttons.add_child(_spectate_btn)
	_friends_btn = _button("Invite Friends", Social.open_panel, false)
	_friends_btn.tooltip_text = "See which friends are online and invite them to this lobby"
	_friends_btn.hide()
	buttons.add_child(_friends_btn)
	_leave_btn = _button("Leave  (Esc)", _leave, false)
	buttons.add_child(_leave_btn)
	_first_sel.hide()
	_first_sel.chosen.connect(func(choice: String) -> void: net.send_first_selection(choice))
	add_child(_first_sel)
	_hover_card = ChampionHoverCard.new()
	add_child(_hover_layer)
	_hover_layer.layer = 2
	_hover_layer.add_child(_hover_card)


## A dropdown in the mockup's outlined style.
func _dropdown(width: float) -> OptionButton:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(width, 32)
	o.focus_mode = Control.FOCUS_NONE
	o.clip_text = true
	o.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	o.add_theme_constant_override("arrow_margin", DarkRelay.SP_2)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = VoyagerSelectLayout.SEAT
		sb.draw_center = state != "focus"
		sb.border_color = VoyagerSelectLayout.TITLE if state == "hover" else VoyagerSelectLayout.BORDER
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(DarkRelay.R_CTL)
		sb.corner_detail = 1
		sb.content_margin_left = 10
		sb.content_margin_right = 8
		o.add_theme_stylebox_override(state, sb)
	return o


## The card in the middle of the lobby before the draft starts: the ready
## count, the match's map, size and draft, and what starts the draft. With a
## captain draft loaded (net/loaded_draft.gd), its series and Remove Draft.
func _build_waiting(mid: VBoxContainer) -> void:
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(center)
	_waiting = center
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	var sb := VoyagerSelectLayout.seat_style(false)
	sb.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", sb)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 18)
	stack.add_child(panel)
	center.add_child(stack)
	_remove_draft = _button("Remove Draft", func() -> void: net.send_draft_remove(), false)
	_remove_draft.custom_minimum_size.y = 36
	_remove_draft.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_remove_draft.tooltip_text = "Go back to a normal lobby, where everyone drafts"
	stack.add_child(_remove_draft)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	_waiting_head = DarkRelay.title_label("", 24, VoyagerSelectLayout.TITLE)
	_waiting_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_waiting_head)
	_waiting_count = DarkRelay.title_label("", 40, VoyagerSelectLayout.TEXT)
	_waiting_count.name = "ReadyCount"
	_waiting_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_waiting_count)
	_waiting_mode = DarkRelay.label("", DarkRelay.FS_BODY, VoyagerSelectLayout.SOFT)
	_waiting_mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_waiting_mode)
	var line := ColorRect.new()
	line.color = VoyagerSelectLayout.BORDER
	line.custom_minimum_size = Vector2(0, 1)
	col.add_child(line)
	_waiting_hint = DarkRelay.label("", DarkRelay.FS_BODY, VoyagerSelectLayout.DIM)
	_waiting_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_waiting_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_waiting_hint)


func _draw_waiting(show: bool) -> void:
	_waiting.visible = show
	if not show:
		return
	var l := net.lobby
	var players := 0
	var ready := 0
	for row in l.get("seats", []):
		for seat in row:
			if seat.peer != 0:
				players += 1
				if seat.get("ready", false):
					ready += 1
	_waiting_count.text = "%d Of %d Ready" % [ready, players]
	_waiting_count.add_theme_color_override("font_color",
		COL_GOOD if players > 0 and ready == players else VoyagerSelectLayout.TEXT)
	var loaded := _loaded()
	_waiting_head.text = "Waiting For The Draft" if loaded.is_empty() else "Captain Draft Loaded"
	_waiting_mode.get_parent().move_child(_waiting_mode, 2 if loaded.is_empty() else 1)
	_waiting_mode.add_theme_color_override("font_color", VoyagerSelectLayout.SOFT if loaded.is_empty() else VoyagerSelectLayout.TEXT)
	_remove_draft.visible = loaded.get("can_remove", false)
	if not loaded.is_empty():
		_waiting_mode.text = loaded_line(loaded)
		_waiting_count.visible = players > 0
		_waiting_hint.text = "There is no second draft. You get %d seconds to choose spells, your Reactor page%s, then the match starts. The result goes back to your series." % [
			LoadedDraft.CHOOSE, " and the Jammer spot" if JammerRules.enabled(str(l.get("map", "")), int(l.get("team_size", 0)), 2) else ""] if players > 0 or not net.spectating \
			else "There is no second draft. Press Watch Bots and bots play both teams while you all watch the same game. The result goes back to your series."
		return
	_waiting_count.visible = true
	var size: int = l.get("team_size", 0)
	var map_id := str(l.get("map", ""))
	var draft_kind := "Tournament Draft" if l.get("comp", {}).get("draft") == "tournament" else "Standard Draft"
	_waiting_mode.text = "%s  ·  %s  ·  %s" % [MatchSetup.size_label(size, map_id), MatchSetup.map_name(size, map_id), draft_kind]
	var hints: PackedStringArray = []
	if _from_queue():
		_waiting_count.text = "%d Of %d Here" % [players, 2 * size] if _is_ranked() else "%d Player%s Here" % [players, "" if players == 1 else "s"]
		_waiting_mode.text = net.queue_mode().capitalize() + "  ·  %s  ·  %s" % [MatchSetup.size_label(size, map_id), MatchSetup.map_name(size, map_id)]
		_waiting_hint.text = "The draft starts when everyone is here." + ("\nNames of other players show once the match loads." if _is_ranked() else "")
		return
	if l.get("comp", {}).get("draft") == "tournament":
		hints.append("The referee starts the draft once every seat is filled.")
	else:
		hints.append("The draft starts when every player is ready, or when the lobby leader presses Start Now.")
	if not net.spectating:
		hints.append("Click an open seat to move there.")
	_waiting_hint.text = "\n".join(hints)


## The captain draft loaded into this lobby, or {}.
func _loaded() -> Dictionary:
	return net.lobby.get("loaded", {}) if _phase() == DedicatedServer.PHASE_LOBBY else {}


## "Ryan vs Driftwood · Game 2 Of 5 · Ryan leads 1-0"
static func loaded_line(loaded: Dictionary) -> String:
	var parts := ["%s vs %s" % loaded.names]
	if int(loaded.best) > 1:
		parts.append("Game %d Of %d" % [loaded.game, loaded.best])
		var wins: Array = loaded.wins
		if wins[0] + wins[1] > 0:
			parts.append("Tied %d-%d" % wins if wins[0] == wins[1] else "%s Leads %d-%d" % [loaded.names[0 if wins[0] > wins[1] else 1], wins.max(), wins.min()])
	return "  ·  ".join(parts)


func _build_comp_row(col: VBoxContainer) -> void:
	_comp_row = HFlowContainer.new()
	_comp_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_comp_row.add_theme_constant_override("separation", 10)
	col.add_child(_comp_row)
	_comp_row.add_child(DarkRelay.label("Draft", DarkRelay.FS_BODY, VoyagerSelectLayout.DIM))
	_draft_pick = _dropdown(140.0)
	_draft_pick.add_item("Standard")
	_draft_pick.set_item_metadata(0, Competition.FORMAT_STANDARD)
	_draft_pick.add_item("Tournament")
	_draft_pick.set_item_metadata(1, Competition.FORMAT_TOURNAMENT)
	var update_hint := func() -> void:
		_draft_pick.tooltip_text = "Standard: hidden bans all at once, then picks.\nTournament: one ban at a time, seen by everyone, in two phases around the picks; teams can pause (Menu > Pause, or %s)." % Keybinds.labels("pause_match")
	update_hint.call()
	_draft_pick.mouse_entered.connect(update_hint)
	_draft_pick.focus_entered.connect(update_hint)
	_draft_pick.item_selected.connect(func(i: int) -> void:
		net.send_lobby_rules({"draft": _draft_pick.get_item_metadata(i)}))
	_comp_row.add_child(_draft_pick)
	_comp_row.add_child(DarkRelay.label("  Series", DarkRelay.FS_BODY, VoyagerSelectLayout.DIM))
	_series_pick = _dropdown(80.0)
	for n in Competition.SERIES_LENGTHS:
		_series_pick.add_item("Bo%d" % n)
		_series_pick.set_item_metadata(_series_pick.item_count - 1, n)
	_series_pick.item_selected.connect(func(i: int) -> void:
		net.send_lobby_rules({"series": _series_pick.get_item_metadata(i)}))
	_comp_row.add_child(_series_pick)
	_comp_row.add_child(DarkRelay.label("  Team Names", DarkRelay.FS_BODY, VoyagerSelectLayout.DIM))
	for t in 3:
		var e := LineEdit.new()
		e.custom_minimum_size = Vector2(130, 32)
		e.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		e.max_length = Competition.MAX_NAME_LENGTH
		e.placeholder_text = Game.side_name(t)
		e.tooltip_text = "Name for the %s team (Enter to set)" % Game.side_name(t).to_lower()
		e.add_theme_color_override("font_color", Game.team_color(t).lightened(0.3))
		e.text_submitted.connect(func(_txt: String) -> void: _send_team_names())
		e.focus_exited.connect(_send_team_names)
		_comp_row.add_child(e)
		_name_edits.append(e)
	_reset_series_btn = Button.new()
	_reset_series_btn.text = "Reset Series"
	_reset_series_btn.focus_mode = Control.FOCUS_NONE
	VoyagerSelectLayout.style_button(_reset_series_btn, false)
	_reset_series_btn.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_reset_series_btn.custom_minimum_size.y = 32
	_reset_series_btn.pressed.connect(func() -> void: net.send_series_reset())
	_comp_row.add_child(_reset_series_btn)
	# Team name boxes in the search box's style, so they read as fields.
	for e in _name_edits:
		var box := StyleBoxFlat.new()
		box.bg_color = VoyagerSelectLayout.SEAT
		box.border_color = VoyagerSelectLayout.BORDER
		box.set_border_width_all(1)
		box.set_corner_radius_all(DarkRelay.R_CTL)
		box.corner_detail = 1
		box.content_margin_left = 10
		box.content_margin_right = 8
		e.add_theme_stylebox_override("normal", box)
		e.add_theme_stylebox_override("read_only", box)
		var focus := box.duplicate() as StyleBoxFlat
		focus.border_color = VoyagerSelectLayout.TITLE
		e.add_theme_stylebox_override("focus", focus)
		e.add_theme_color_override("font_uneditable_color", e.get_theme_color("font_color"))
		e.add_theme_color_override("font_placeholder_color", VoyagerSelectLayout.DIM)
	# The series line sits on its own row under the controls.
	_comp_info = _rich_line(14)
	col.add_child(_comp_info)
	col.add_child(_selection_row)
	_selection_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_selection_row.add_child(_pick_info)
	_selection_row.add_child(_swap_sides)
	_selection_row.add_child(_first_pick)
	_swap_sides.text = "Swap Sides"
	_swap_sides.pressed.connect(func(): net.send_lobby_rules({"swap_sides": true}))
	_first_pick.pressed.connect(func(): net.send_lobby_rules({"selection_team": 1 - int(net.lobby.get("selection_team", 0))}))


## A centered one-line rich text label (team names in their colors).
func _rich_line(font_size: int) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", font_size)
	r.add_theme_font_size_override("bold_font_size", font_size)
	r.add_theme_color_override("default_color", COL_DIM)
	r.visible = false
	return r


## `text` in team `t`'s color, bold.
func _team_bb(t: int, text: String) -> String:
	return "[b][color=#%s]%s[/color][/b]" % [VoyagerSelectLayout.team_color(t).lightened(0.25).to_html(false), text]


func _send_team_names() -> void:
	if net == null or not _is_leader():
		return
	var names: Array = _name_edits.map(func(e): return e.text)
	var have: Array = net.lobby.get("comp", {}).get("team_names", ["", "", ""])
	var cleaned: Array = names.map(func(n): return Competition.clean_name(n))
	if cleaned != have:
		net.send_lobby_rules({"team_names": names})


func _draw_comp() -> void:
	var c: Dictionary = net.lobby.get("comp", {})
	var lobby_phase := _phase() == DedicatedServer.PHASE_LOBBY
	_comp_row.visible = lobby_phase and not c.is_empty() and not _from_queue() and _loaded().is_empty()
	_selection_row.visible = _comp_row.visible and c.get("draft") == "tournament" and net.lobby.get("team_count") == 2
	if _selection_row.visible:
		var holder := int(net.lobby.get("selection_team", -1))
		if bool(net.lobby.get("order_fixed", false)) or holder < 0:
			# The referee or event fixed the draft order: no First Selection step.
			_pick_info.text = "%s Drafts First" % Game.team_name(int(net.lobby.first_team))
			_pick_info.add_theme_color_override("font_color", VoyagerSelectLayout.team_color(int(net.lobby.first_team)).lightened(0.3))
		else:
			_pick_info.text = "First Selection: %s chooses a side or the draft order" % Game.team_name(holder)
			_pick_info.add_theme_color_override("font_color", VoyagerSelectLayout.team_color(holder).lightened(0.3))
		_first_pick.text = "First Selection: %s" % Game.team_name(maxi(holder, 0))
		_first_pick.tooltip_text = "Give First Selection to the other team"
		_first_pick.visible = net.lobby.get("referee", false) and not bool(net.lobby.get("order_fixed", false))
		_swap_sides.visible = _first_pick.visible
	_comp_info.visible = false
	if not _comp_row.visible:
		return
	var admin := _is_leader()
	for i in _draft_pick.item_count:
		if _draft_pick.get_item_metadata(i) == c.get("draft", ""):
			_draft_pick.select(i)
	for i in _series_pick.item_count:
		if int(_series_pick.get_item_metadata(i)) == int(c.get("series", 1)):
			_series_pick.select(i)
	_draft_pick.disabled = not admin
	_series_pick.disabled = not admin
	var names: Array = c.get("team_names", ["", "", ""])
	var teams: int = net.lobby.get("team_count", 2)
	for t in _name_edits.size():
		var e: LineEdit = _name_edits[t]
		e.visible = t < teams
		e.editable = admin
		if not e.has_focus():
			e.text = str(names[t]) if t < names.size() else ""
	_reset_series_btn.visible = admin and int(c.get("series", 1)) > 1
	var parts: Array = []
	var series := int(c.get("series", 1))
	if series > 1:
		var wins: Array = c.get("series_wins", [0, 0, 0])
		var score: Array = []
		for t in teams:
			score.append("%s %d" % [_team_bb(t, _team_title(t)), int(wins[t])])
		var head := "Series Over" if c.get("series_over", false) else "Game %d Of Bo%d" % [int(c.get("games", 0)) + 1, series]
		parts.append(head + "    " + "  –  ".join(score))
	if c.get("fearless", false) and c.get("draft") == "tournament":
		parts.append("Fearless")
	var refs: Array = net.lobby.get("referees", [])
	if not refs.is_empty():
		parts.append("Referee: " + ", ".join(refs))
	if c.get("password", false):
		parts.append("Password Set")
	_comp_info.text = "[center]%s[/center]" % "      ·      ".join(parts)
	_comp_info.visible = not parts.is_empty()


func _team_box(team: int) -> Dictionary:
	var box := VoyagerSelectLayout.team_panel(team, "")
	# The team's Jammer line under the seats while the Jammer pick runs.
	var jam := VBoxContainer.new()
	jam.add_theme_constant_override("separation", 2)
	jam.hide()
	jam.add_child(HSeparator.new())
	jam.add_child(DarkRelay.label("", DarkRelay.FS_SMALL, VoyagerSelectLayout.DIM))
	jam.add_child(DarkRelay.label("", DarkRelay.FS_BODY, VoyagerSelectLayout.TEXT))
	box.box.add_child(jam)
	box["jammer"] = jam
	return box


func _make_card(d: ChampionData) -> PanelContainer:
	var card := CARD.build(d, CARD_SIZE, CARD_PORTRAIT, false)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.gui_input.connect(_on_card_input.bind(d.resource_path))
	card.focus_entered.connect(_focus_card.bind(d.resource_path))
	return card


func _button(text: String, cb: Callable, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	VoyagerSelectLayout.style_button(b, primary)
	b.pressed.connect(cb)
	return b


# ------------------------------------------------------------ actions

func _apply_filter() -> void:
	var count := 0
	for d in _champions:
		var card: Control = _cards[d.resource_path]
		card.visible = _filter.matches(d)
		if card.visible:
			count += 1
	_filter.empty.visible = count == 0
	if _selected != "" and not _cards[_selected].visible:
		_selected = ""
		_refresh()


func _series_locked(path: String) -> bool:
	var team: int = net.lobby.get("team", -1)
	var locks: Array = net.draft_state.get("team_locks", [])
	return net.draft_state.get("phase") != Draft.PHASE_BAN and team >= 0 and team < locks.size() and path in locks[team]


## New Voyagers join ranked a week after their release.
func _ranked_held(path: String) -> bool:
	return path in net.draft_state.get("held", [])


## True while our account still has to unlock this Voyager on this server.
func _needs_key(path: String) -> bool:
	return net != null and not net.spectating and net.voyager_locks.has(path)


## Teammates see what we want to pick; a Voyager we can't pick stays private.
func _send_hover(path: String) -> void:
	if not _needs_key(path) or net.draft_state.get("phase") == Draft.PHASE_BAN:
		net.send_hover(path)
	else:
		net.send_hover("") # A private selection replaces any public hover.


## Spends a Voyager Key on the chosen Voyager. The first press asks, the
## second one spends.
func _open_with_key() -> void:
	if _key_busy or not _needs_key(_selected):
		return
	# A Key that is already spent needs no question, only the server told.
	if _key_asked != _selected and not _opened(_selected):
		_key_asked = _selected
		_refresh()
		return
	_key_busy = true
	_key_asked = ""
	var path := _selected
	_refresh()
	var why := await AccountProgress.unlock(self, AccountProgress.voyager_id(_by_path[path]))
	if not is_inside_tree():
		return
	if why == "":
		var told: bool = await net.refresh_ticket()
		if not is_inside_tree():
			return
		if told:
			_on_notice("%s is yours to play." % _name_of(path), DarkRelay.GOOD)
			# It couldn't be shown to the team while it was locked. The ticket
			# goes first on the same channel, so the server knows by now.
			if _selected == path:
				net.send_hover(path)
		else:
			_on_notice("%s is yours, but the match server hasn't heard yet. Press the button again." % _name_of(path), DarkRelay.WARN)
	else:
		_on_notice(why, DarkRelay.WARN)
	_key_busy = false
	_refresh()


func _opened(path: String) -> bool:
	return AccountProgress.voyager_id(_by_path[path]) in AccountProgress.current().get("owned", [])


func _draw_key_button(shown: bool) -> void:
	var locked := shown and _needs_key(_selected)
	_key_btn.visible = locked
	_lock_btn.visible = _lock_btn.visible and not locked
	if not locked:
		_key_asked = ""
		return
	var progress := AccountProgress.current()
	var keys := int(progress.get("keys", 0))
	# Opened already, but the match server missed it: pressing tells it again.
	var opened := _opened(_selected)
	_key_btn.disabled = _key_busy or keys < 1 and not opened
	if _key_busy:
		_key_btn.text = "Opening…"
	elif progress.is_empty():
		_key_btn.text = "Locked"
	elif opened:
		_key_btn.text = "Use %s" % _name_of(_selected)
	elif keys < 1:
		_key_btn.text = "Locked: No Voyager Keys"
	elif _key_asked == _selected:
		_key_btn.text = "Spend 1 Key On %s?" % _name_of(_selected)
	else:
		_key_btn.text = "Open With 1 Key  (%d Left)" % keys
	_key_btn.tooltip_text = "Every account level gives one Voyager Key. A Key opens one Voyager for good." if not progress.is_empty() \
		else "Sign in with Discord in the launcher to earn Voyager Keys."


func _focus_card(path: String) -> void:
	if net != null and not net.spectating and _phase() == DedicatedServer.PHASE_DRAFT and _selected != path and not _series_locked(path) and not _ranked_held(path):
		_selected = path
		_send_hover(path)
		_refresh()


func _on_card_input(event: InputEvent, path: String) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _phase() != DedicatedServer.PHASE_DRAFT or net.spectating or _series_locked(path) or _ranked_held(path):
		return
	_selected = path
	_send_hover(path)
	if event.double_click:
		_lock()
	_refresh()


func _lock() -> void:
	if net.draft_state.get("spire", false):
		return
	if _jammer_on():
		_place_jammer()
		return
	var act = _my_action()
	if _selected != "" and act != null and (act[2] >= 0 or not _needs_key(_selected)):
		net.send_lock(_selected)


# ------------------------------------------------------------ Jammer pick

## True while the draft's final phase carries a Jammer pick (5v5 Relay Prime).
func _jammer_on() -> bool:
	var st := net.draft_state if net != null else {}
	return _phase() == DedicatedServer.PHASE_DRAFT and st.get("phase", "") == Draft.PHASE_FINAL \
		and (st.has("jammer") or st.has("jammer_teams")) and not st.get("spire", false)


func _jammer_captain() -> bool:
	if net.spectating:
		return false
	var j: Dictionary = net.draft_state.get("jammer", {})
	return int(j.get("captain_seat", -2)) == int(net.lobby.get("seat", -1))


func _place_jammer() -> void:
	if not _jammer_on() or not _jammer_captain() or _jammer_placed:
		return
	if _jammer_choice < 0:
		return
	net.send_jammer_spot(_jammer_choice)
	_jammer_placed = true
	_refresh()


func _captain_name(t: int, seat: int) -> String:
	var teams: Array = net.draft_state.get("teams", [])
	if t < teams.size() and seat >= 0 and seat < teams[t].size():
		return str(teams[t][seat].get("name", ""))
	return ""


## Feeds the panel from the draft state (players: own team only; spectators: both).
func _draw_jammer() -> void:
	var st := net.draft_state
	var team := int(net.lobby.get("team", 0))
	if net.spectating:
		if _jammer.role != JammerPickPanel.Role.SPECTATOR:
			_jammer.setup(JammerPickPanel.Role.SPECTATOR, 0)
		var both: Array = st.get("jammer_teams", [])
		for t in 2:
			var e: Dictionary = both[t] if t < both.size() else {}
			var cap := _captain_name(t, int(e.get("captain_seat", -1)))
			if _jammer.captain_names[t] != cap:
				_jammer.captain_names[t] = cap
				_jammer.setup(JammerPickPanel.Role.SPECTATOR, 0)
			_jammer.set_team_state(t, int(e.get("spot", -1)), int(e.get("hover", -1)))
	else:
		var role := JammerPickPanel.Role.CAPTAIN if _jammer_captain() else JammerPickPanel.Role.TEAMMATE
		if _jammer.role != role or _jammer.local_team != team:
			_jammer.setup(role, clampi(team, 0, 1))
		var j: Dictionary = st.get("jammer", {})
		var spot := int(j.get("spot", -1))
		# The server keeps the spot once placed (or picked at random when time ran out).
		if spot >= 0:
			_jammer_placed = true
			_jammer_choice = spot
		var hov := int(j.get("hover", -1))
		if role == JammerPickPanel.Role.CAPTAIN:
			# Our own choice shows at once; the server's hover echo follows.
			_jammer.set_team_state(_jammer.local_team, _jammer_choice, -1)
		else:
			# Teammates: the captain's choice (the server's hover) until it's placed.
			_jammer.set_team_state(_jammer.local_team, spot, hov if spot < 0 else -1)
		var ping: Dictionary = j.get("ping", {})
		if not ping.is_empty() and int(ping.get("id", -1)) != _jammer_ping_id:
			_jammer_ping_id = int(ping.get("id", -1))
			_jammer.ping(_jammer.local_team, int(ping.get("spot", -1)))
	_jammer.set_placed(_jammer_placed)
	_jammer.set_time_left(_jammer_left)
	_draw_jammer_lines()


## "Your Jammer" / "Enemy Jammer" under each team's seats (spectators: both teams).
func _draw_jammer_lines() -> void:
	var mine := int(net.lobby.get("team", 0))
	for t in _team_boxes.size():
		var jam: VBoxContainer = _team_boxes[t].jammer
		jam.visible = t < 2
		if t >= 2:
			continue
		var head: Label = jam.get_child(1)
		var line: Label = jam.get_child(2)
		var shown: bool = _jammer.map.shown_teams.has(t)
		if net.spectating:
			head.text = Game.side_name(t) + " Jammer"
		else:
			head.text = "Your Jammer" if t == mine else "Enemy Jammer"
		var spot: int = _jammer.picks[t]
		if not shown:
			line.text = ("Hidden In %s View" % Game.side_name(1 - t)) if net.spectating else "Hidden Until 8:30"
		elif spot >= 0:
			line.text = _jammer.spot_name(spot, t) + ("" if _jammer_placed or net.spectating else "  (Not Final)")
		elif net.spectating or not _jammer_captain():
			line.text = "Captain Is Choosing…"
		else:
			line.text = "Not Placed"
		line.add_theme_color_override("font_color", VoyagerSelectLayout.DIM if not shown else VoyagerSelectLayout.TEXT)


## True if we may change the lobby settings and start: the server says so
## ("admin": a referee, or the lobby leader while no referee is online).
func _is_leader() -> bool:
	return net != null and bool(net.lobby.get("admin", net.lobby.get("leader", 0) == net.lobby.get("you", -1)))


func _lobby_map() -> String:
	return str(net.lobby.get("map", MatchSetup.default_map(_lobby_size())))


func _lobby_size() -> int:
	return int(net.lobby.get("team_size", 1))


## Asks the server for a new map and team size (lobby leader only; the
## pickers snap back to the server's choice when it says no).
func _send_settings(map: String, size: int) -> void:
	if _is_leader() and _phase() == DedicatedServer.PHASE_LOBBY:
		# The Delta takes at most three a team: a bigger size comes down to fit.
		net.send_lobby_settings(map, mini(size, MatchSetup.max_size_on(map)))
	_refresh.call_deferred()


func _human_count() -> int:
	var humans := 0
	for row in net.lobby.get("seats", []):
		for seat in row:
			if seat.peer != 0:
				humans += 1
	return humans


## Keep the team size when possible, making room for all seated players.
func _cycle_map() -> void:
	if _is_leader() and _phase() == DedicatedServer.PHASE_LOBBY:
		var humans := _human_count()
		var candidate := MatchSetup.next_map(_lobby_map())
		for i in MatchSetup.MAPS.size() - 1:
			var needed := ceili(float(humans) / MatchSetup.teams_on(candidate))
			if needed <= MatchSetup.max_size_on(candidate):
				_send_settings(candidate, maxi(_lobby_size(), needed))
				return
			candidate = MatchSetup.next_map(candidate)


func _draw_settings() -> void:
	var lobby_phase := _phase() == DedicatedServer.PHASE_LOBBY
	_settings_row.visible = lobby_phase and not _from_queue() and _loaded().is_empty()
	if not lobby_phase:
		return
	var leader := _is_leader()
	var map := _lobby_map()
	for i in _map_pick.item_count:
		if _map_pick.get_item_metadata(i) == map:
			_map_pick.select(i)
	var size := _lobby_size()
	var humans := _human_count()
	var teams: int = net.lobby.get("team_count", 2)
	for i in _size_pick.item_count:
		var n: int = _size_pick.get_item_metadata(i)
		_size_pick.set_item_text(i, MatchSetup.size_label(n, map))
		if n == size:
			_size_pick.select(i)
		# Too small for everyone in the lobby, or too big for the map.
		_size_pick.set_item_disabled(i, n * teams < humans or n > MatchSetup.max_size_on(map))
	_map_pick.disabled = not leader
	_next_map_btn.visible = leader
	_size_pick.disabled = not leader
	var tip := "Next match's %s (lobby leader: change it here%s)" 
	_map_pick.tooltip_text = tip % ["map", ", or press M for the next map"] if leader else "The lobby leader picks the map"
	_size_pick.tooltip_text = tip % ["team size", ""] if leader else "The lobby leader picks the team size"


func _toggle_ready() -> void:
	var me := _my_seat()
	if not me.is_empty():
		net.send_ready(not me.get("ready", false))


func _on_seat_pressed(team: int, seat: int) -> void:
	if _phase() == DedicatedServer.PHASE_LOBBY:
		net.send_seat(team, seat)


func _close_reactor() -> void:
	if is_instance_valid(_reactor_panel):
		_reactor_panel.hide()
		_reactor_panel.queue_free()
	_reactor_panel = null


func _on_draft(state: Dictionary) -> void:
	_time_left = state.get("time_left", 0.0)
	# The Jammer pick has its own clock (it can outlast the final phase's).
	_jammer_left = float(state.get("jammer", {}).get("time_left", 0.0))
	_reserve_left = state.get("reserve", []).duplicate()
	# Ranked has no pick reserve at all: every team's starts at zero.
	_has_reserve = not _reserve_left.is_empty() and not _is_ranked()
	var draft_phase := str(state.get("phase", ""))
	if draft_phase != _last_draft_phase:
		_close_reactor()
		# Never carry a choice between bans and picks in either direction.
		if _last_draft_phase == "ban" or draft_phase == "ban":
			_selected = ""
		_last_draft_phase = draft_phase
	# Our pick is locked or taken by someone else: drop the selection.
	if _selected != "" and (_taken().has(_selected) or _series_locked(_selected)):
		_selected = ""
	_refresh()


func _open_match() -> void:
	MatchLoading.change(self, ONLINE_SCENE, "Joining Match", _back_to_menu)


## Leaving the draft of a match from a queue has a price, so it asks first.
func _leave() -> void:
	if net == null or not _from_queue() or net.spectating or net.replaying:
		_back_to_menu("")
		return
	if get_node_or_null("LeavePrompt") != null:
		return
	var prompt := LeavePrompt.new()
	prompt.name = "LeavePrompt"
	prompt.message = "Leave the unranked match?\nA bot drafts for you. You can rejoin from the main menu, but if you\ndon't, you wait before you can queue again."
	if _is_ranked():
		var deadline := "If you aren't back in 45 seconds"
		if net.lobby.get("phase") == DedicatedServer.PHASE_LOBBY:
			deadline = "If you don't return in time"
		prompt.message = "Leave the ranked match?\n%s, the match is called off for\neveryone, you lose points and you wait before you can queue again." % deadline
	prompt.confirmed.connect(_back_to_menu.bind(""))
	prompt.quit_action = net.leave
	add_child(prompt)


func _from_queue() -> bool:
	return net.queue_mode() != ""


func _is_ranked() -> bool:
	return net.queue_mode() == RankedMatch.RANKED


func _back_to_menu(notice: String) -> void:
	MatchLoading.cancel(self)
	if net != null:
		if _from_queue() and not net.spectating and not net.replaying:
			RankedClient.instance(get_tree()).open_screen = net.queue_mode()
		net.leave()
		net.stop_local_server()
	MainMenu.notice = notice
	get_tree().change_scene_to_file.call_deferred(MENU_SCENE)


# ------------------------------------------------------------ state helpers

## "Blue team", the team's tournament name, or the captain's team.
func _team_title(t: int) -> String:
	if t < _loaded().get("names", []).size():
		return "%s's Team" % _loaded().names[t]
	var n := Game.team_name(t)
	return n + " Team" if n == Game.side_name(t) else n


func _phase() -> String:
	return net.lobby.get("phase", "") if net != null else ""


func _my_seat() -> Dictionary:
	var l := net.lobby
	var t: int = l.get("team", -1)
	var s: int = l.get("seat", -1)
	if t < 0 or s < 0 or t >= l.get("seats", []).size():
		return {}
	return l.seats[t][s]


## The draft step we must act on now, as [team, seat, ban], or null.
func _my_action() -> Variant:
	for a in net.draft_state.get("active", []):
		if a[0] == net.lobby.get("team", -1) and a[1] == net.lobby.get("seat", -1):
			return a
	return null


## Champion paths picked or banned (as far as we can see).
func _banned(path: String) -> bool:
	for row in net.draft_state.get("bans", []):
		if row.has(path):
			return true
	return false


func _taken() -> Dictionary:
	var out := {}
	var st := net.draft_state
	for row in st.get("teams", []):
		for s in row:
			if s.pick != "":
				out[s.pick] = true
	for row in st.get("bans", []):
		for b in row:
			if b != "" and b != "?":
				out[b] = true
	return out


func _name_of(path: String) -> String:
	var d = _by_path.get(path)
	return d.display_name if d != null else path.get_file().get_basename().capitalize()


# ------------------------------------------------------------ drawing

func _refresh() -> void:
	if net == null:
		return
	var phase := _phase()
	var l := net.lobby
	var drafting := phase == DedicatedServer.PHASE_DRAFT and not net.draft_state.is_empty()
	if not drafting:
		_reactor_sent_for = ""
		_last_draft_phase = ""
		_close_reactor()
	var size: int = l.get("team_size", 0)
	var map_id := str(l.get("map", ""))
	_title.text = ("Voyager Select  ·  %s  ·  %s" if drafting else "Lobby  ·  %s  ·  %s") % [MatchSetup.size_label(size, map_id), MatchSetup.map_name(size, map_id)]
	if net.match_name != "" and net.match_name != "Match":
		_title.text = net.match_name + "  ·  " + _title.text
	var draft_kind := "Tournament" if l.get("comp", {}).get("draft") == "tournament" else "Standard"
	_header.mode_label.text = net.queue_mode().capitalize() if _from_queue() else ("Online Draft · " + draft_kind) if drafting else "Online Lobby"
	if drafting and bool(net.draft_state.get("spire", false)):
		_header.mode_label.text = "The Spire · " + ("Team Pool" if net.draft_state.get("shared", false) else "Personal Pools")
	_draw_settings()
	_draw_comp()
	var spire: bool = drafting and bool(net.draft_state.get("spire", false))
	_spire_panel.visible = spire
	if spire:
		_spire_panel.display(net.draft_state, l.get("team", -1), l.get("seat", -1))
	var jam := _jammer_on()
	_scroll.visible = drafting and not spire and not jam
	_filter.visible = drafting and not spire and not jam
	_detail.visible = drafting and not spire and not jam
	_jammer.visible = jam
	if jam:
		_draw_jammer()
	else:
		_jammer_placed = false
		_jammer_choice = -1
		for box in _team_boxes:
			box.jammer.hide()
	var watching := net.spectating
	_loadout_box.visible = drafting and not watching and net.draft_state.get("phase", "") != Draft.PHASE_DONE
	_bans.visible = drafting and not spire
	_ready_btn.visible = phase == DedicatedServer.PHASE_LOBBY and not watching and not _from_queue()
	# Watch Bots: a spectator in a lobby with no player seated starts a match
	# of bots only (the server's rpc_lobby_start), to watch the draft and match.
	var watch_bots: bool = watching and bool(l.get("can_watch_bots", false))
	_start_btn.visible = phase == DedicatedServer.PHASE_LOBBY and ((l.get("admin", false) and not l.get("referees", []).is_empty() if l.get("comp", {}).get("draft") == "tournament" else _is_leader()) or watch_bots)
	_start_btn.text = "Watch Bots" if watch_bots else "Start Now"
	_start_btn.disabled = watch_bots and bool(l.get("watch_bots", false))
	_leave_btn.text = "Back To The Draft  (Esc)" if MainMenu.draft_code != "" else "Leave  (Esc)"
	_start_btn.tooltip_text = "Start the match now" if not _loaded().is_empty() \
		else ("Start a match where every seat is a bot, with the full draft, and watch it" if watch_bots
		else "Start the draft without waiting for everyone to be ready (lobby leader only)")
	_resume_draft.visible = drafting and net.draft_state.get("pick_paused", false) and _is_leader()
	_lock_btn.visible = drafting and not watching and not spire and (not jam or _jammer_captain())
	_spectate_btn.visible = phase == DedicatedServer.PHASE_LOBBY and not _from_queue()
	_friends_btn.visible = phase == DedicatedServer.PHASE_LOBBY and Social.is_on() and not _from_queue()
	var sel: Dictionary = l.get("selection", {})
	_first_sel.visible = phase == DedicatedServer.PHASE_SELECTION and not sel.is_empty()
	if _first_sel.visible:
		var can_choose: bool = bool(l.get("referee", false)) or (not watching and int(l.get("team", -1)) == int(sel.get("chooser", -2)))
		_first_sel.display(sel, can_choose)
	_spectate_btn.text = "Play (Take A Seat)" if watching else "Spectate"
	var me := _my_seat()
	_ready_btn.text = ("Not Ready" if me.get("ready", false) else "Ready") + "  (Enter)"
	var act = _my_action()
	var need_key: bool = _needs_key(_selected) and (act == null or act[2] < 0)
	_lock_btn.disabled = act == null or _selected == "" or need_key
	if act != null:
		_lock_btn.text = ("Ban " if act[2] >= 0 else "Lock In ") + (_name_of(_selected) if _selected != "" else "") + "  (Enter)"
	else:
		_lock_btn.text = "Lock In  (Enter)"
	if jam:
		var spot: int = _jammer.picks[_jammer.local_team]
		_lock_btn.disabled = spot < 0 or _jammer_placed
		_lock_btn.text = "Jammer Placed" if _jammer_placed else ("Place Jammer At %d  (Enter)" % (spot + 1) if spot >= 0 else "Place Jammer  (Enter)")
		_title.text = "Voyager Select  ·  " + ("Jammer Placement" if watching else "Place Your Jammer")
	_draw_key_button(_lock_btn.visible and not jam and need_key and net.draft_state.get("phase") == Draft.PHASE_PICK)
	_draw_waiting(phase == DedicatedServer.PHASE_LOBBY)
	_draw_broadcast(drafting and not spire and watching and not jam)
	_draw_teams(drafting)
	_draw_spectators()
	if drafting:
		_draw_bans()
		_draw_cards()
		_draw_detail()
		_draw_spells()
	_draw_loadout_summary(drafting)
	_update_banner()


## The broadcast board over the lobby while a spectator watches a draft.
func _draw_broadcast(show: bool) -> void:
	if not _broadcast_set:
		_broadcast_on = not net.lobby.get("referee", false)
	var on := show and _broadcast_on and BroadcastDraft.can_show(net.draft_state)
	if not on:
		if _broadcast != null:
			_broadcast.visible = false
		return
	if _broadcast == null:
		_broadcast = BroadcastDraft.new()
		_broadcast.name = "BroadcastDraft"
		_broadcast.by_path = _by_path
		add_child(_broadcast)
	var was_hidden := not _broadcast.visible
	_broadcast.visible = true
	_broadcast.comp = net.lobby.get("comp", {})
	_broadcast.subtitle = _broadcast_subtitle()
	if _broadcast.state != net.draft_state:
		_broadcast.set_state(net.draft_state)
	if was_hidden:
		_broadcast.show_hint("%s: lobby view (Voyager list, spectators)" % Keybinds.short_label("spectate_broadcast"))


## "RELAY PRIME · TOURNAMENT DRAFT · BO3" for the board's header.
func _broadcast_subtitle() -> String:
	var l := net.lobby
	var parts: Array = [MatchSetup.map_name(l.get("team_size", 0), str(l.get("map", "")))]
	var c: Dictionary = l.get("comp", {})
	parts.append("Tournament Draft" if c.get("draft", "") == "tournament" else "Draft")
	var series: int = int(c.get("series", 1))
	if series > 1:
		parts.append("Game %d · Bo%d" % [int(c.get("games", 0)) + 1, series])
	return "  ·  ".join(parts).to_upper()


## Who is spectating, on the line under the status.
func _draw_spectators() -> void:
	var names: Array = net.lobby.get("spectators", [])
	var text := "Spectating: " + ", ".join(names) if not names.is_empty() else ""
	if net.spectating:
		text = "You Are Spectating" + (" (With %s)" % ", ".join(names.filter(
			func(n): return n != _my_spectator_name(names))) if names.size() > 1 else "")
	_watchers.text = text
	_watchers.visible = text != ""


## Our own name among the spectators: the server names us in "you" by peer
## id only, so take the profile name it would have cleaned up.
func _my_spectator_name(names: Array) -> String:
	var mine := PlayerProfile.sanitize(PlayerProfile.player_name())
	return mine if names.has(mine) else ""


func _draw_teams(drafting: bool) -> void:
	var l := net.lobby
	var seats: Array = l.get("seats", [])
	var drafted: Array = _loaded().get("voyagers", [])
	var st := net.draft_state
	var active := {}
	# Team -> "BANNING" or "PICKING" while one of its seats has to act.
	var acting := {}
	for a in st.get("active", []):
		active["%d:%d" % [a[0], a[1]]] = a[2]
		acting[a[0]] = "BANNING" if a[2] >= 0 else "PICKING"
	for t in _team_boxes.size():
		var box: Dictionary = _team_boxes[t]
		_teams_row.place_team(box.panel, t == maxi(0, int(l.get("team", 0))))
		box.panel.visible = t < seats.size()
		if t >= seats.size():
			continue
		var col := VoyagerSelectLayout.team_color(t)
		# The team (or teams, in the ban turn) whose move it is gets a
		# thicker border, a stronger tint and a Banning / Picking tag.
		var turn: String = acting.get(t, "") if drafting else ""
		box.head.text = _team_title(t) + ("  ·  " + turn.capitalize() if turn != "" else "")
		box.head.add_theme_color_override("font_color", col)
		var lit: bool = drafting and (turn != "" or st.get("picking_team", -1) == t or st.get("banning_team", -1) == t)
		var sb := VoyagerSelectLayout.team_style(t)
		if lit:
			sb.set_border_width_all(2)
			sb.bg_color = Color(col, 0.14)
		box.panel.add_theme_stylebox_override("panel", sb)
		for c in box.seats.get_children():
			c.queue_free()
		for s in seats[t].size():
			var seat: Dictionary = seats[t][s]
			var you: bool = t == l.get("team", -1) and s == l.get("seat", -1)
			var who: String = seat.name if seat.peer != 0 else "Bot"
			if seat.get("held", false):
				who = seat.name + " (disconnected)"
			elif seat.peer == 0 and l.get("comp", {}).get("draft") == "tournament":
				who = "Open"
			if you:
				who += " (You)"
			var line := ""
			var spells := ""
			var picked = null
			if drafting and t < st.get("teams", []).size():
				var ds: Dictionary = st.teams[t][s]
				picked = _by_path.get(ds.pick if ds.pick != "" else ds.hover)
				if active.has("%d:%d" % [t, s]):
					line = "Banning" if active["%d:%d" % [t, s]] >= 0 else "Picking"
					if ds.hover != "":
						line += " · " + _name_of(ds.hover)
				elif ds.pick != "":
					line = "Locked " + _name_of(ds.pick)
				elif ds.hover != "":
					line = "Hovering " + _name_of(ds.hover)
				else:
					line = "Waiting"
				var sp: Array = ds.get("spells", [])
				if not sp.is_empty():
					spells = " / ".join(sp.map(func(id): return Spells.by_id(id).short_name if Spells.by_id(id) != null else id))
			elif seat.peer != 0:
				line = "Ready" if seat.ready else "Not Ready"
			elif not drafting:
				line = "Click to take this seat" if _phase() == DedicatedServer.PHASE_LOBBY and not you and not _from_queue() else ""
			var parts := VoyagerSelectLayout.seat(you)
			if t < drafted.size() and s < drafted[t].size():
				# The Voyager is what you choose here, so it comes first.
				picked = _by_path.get(drafted[t][s])
				line = "%s  ·  %s" % [who, line if seat.peer != 0 else "Open"]
				who = _name_of(drafted[t][s])
			parts.portrait.voyager = picked
			parts.name.text = who
			parts.sub.text = line
			var account: Array = seat.get("card", [])
			if account.size() >= 3 and seat.peer != 0:
				parts.badge.badge = account[0]
				parts.badge.visible = BadgeIcon.known(account[0])
				var title: String = Cosmetics.item_name("title", account[3]) if account.size() > 3 else ""
				if not drafting:
					var bits := PackedStringArray()
					if account[2] > 0:
						bits.append("Level %d" % account[2])
					if title != "":
						bits.append(title)
					bits.append(line)
					parts.sub.text = "  ·  ".join(bits)
			if seat.ready and not drafting and seat.peer != 0:
				parts.sub.add_theme_color_override("font_color", COL_GOOD)
			var box_seat: PanelContainer = parts.box
			box_seat.tooltip_text = "%s\n%s%s" % [who, line, ("\nSpells: " + spells) if spells != "" else ""]
			if account.size() >= 3 and seat.peer != 0:
				var badge_title := BadgeIcon.title(account[0], account[1])
				if account[2] > 0:
					box_seat.tooltip_text += "\nAccount level %d" % account[2]
				if badge_title != "":
					box_seat.tooltip_text += "\n" + badge_title
				if account.size() > 3 and Cosmetics.item_name("title", account[3]) != "":
					box_seat.tooltip_text += "\n" + Cosmetics.item_name("title", account[3])
			var can_move: bool = not drafting and not _from_queue() and seat.peer == 0 and _phase() == DedicatedServer.PHASE_LOBBY
			if can_move:
				box_seat.tooltip_text = "Move to this seat" if drafted.is_empty() else "Play %s" % who
				box_seat.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				box_seat.gui_input.connect(func(e: InputEvent) -> void:
					if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
						_on_seat_pressed(t, s))
			elif account.size() >= 3 and seat.peer != 0 and not you and not drafting and Social.is_on() and _phase() == DedicatedServer.PHASE_LOBBY:
				# Only signed-in players have a card, and a profile.
				box_seat.tooltip_text += "\nClick to view their profile"
				box_seat.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				box_seat.gui_input.connect(func(e: InputEvent) -> void:
					if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
						Social.open_profile({"name": seat.name}))
			box.seats.add_child(box_seat)


func _draw_bans() -> void:
	var parts := PackedStringArray()
	var bans: Array = net.draft_state.get("bans", [])
	for t in bans.size():
		var names := PackedStringArray()
		for b in bans[t]:
			names.append("Hidden" if b == "?" else ("—" if b == "" else _ban_text(b)))
		var col := VoyagerSelectLayout.team_color(t)
		var now := ""
		if t in _banning_teams(net.draft_state):
			now = "  [color=#%s]· Banning Now[/color]" % VoyagerSelectLayout.GOLD.to_html(false)
		parts.append("[b][color=#%s]%s Bans[/color][/b]  %s%s" % [col.to_html(false), Game.team_name(t),
			"   ".join(names) if not names.is_empty() else "None", now])
	_bans.text = "[center]%s[/center]" % "          ".join(parts)


## A banned Voyager: a dimmed portrait, then the name.
func _ban_text(path: String) -> String:
	var tex := AbilityIcons.portrait(_by_path.get(path))
	var pic := ""
	if tex != null and tex.resource_path != "":
		pic = "[img width=26 height=26 color=#8f8f96]%s[/img] " % tex.resource_path
	return pic + _name_of(path)


## Teams whose ban we can see is under way: the tournament's banning team,
## else every team with an open ban slot we're shown (our own in standard
## drafts, where other teams' bans stay hidden).
func _banning_teams(st: Dictionary) -> Array:
	if st.get("phase", "") != Draft.PHASE_BAN:
		return []
	var bt: int = st.get("banning_team", -1)
	if bt >= 0:
		return [bt]
	var teams := []
	for a in st.get("active", []):
		if a[2] >= 0 and not teams.has(a[0]):
			teams.append(a[0])
	return teams


## The turn banner: who acts now, in their team's color, with the timer.
## Standard drafts ban all at once, so the banner says so.
func _draw_turn_banner() -> void:
	var st := net.draft_state if net != null else {}
	var show: bool = _phase() == DedicatedServer.PHASE_DRAFT and not st.is_empty() and not st.get("spire", false)
	_turn_banner.visible = show
	_turn_mine = false
	if not show:
		return
	var mine: int = net.lobby.get("team", -1)
	var act = _my_action()
	var secs := ceili(_time_left)
	var text := ""
	var col := DarkRelay.UI_LINE
	match st.get("phase", ""):
		Draft.PHASE_BAN:
			var bt: int = st.get("banning_team", -1)
			if act != null:
				text = "YOUR TURN TO BAN"
				col = _banner_color(mine)
				_turn_mine = true
			elif bt >= 0:
				text = ("YOUR TEAM IS BANNING" if bt == mine else "%s IS BANNING" % _team_title(bt).to_upper())
				col = _banner_color(bt)
			else:
				var teams := _banning_teams(st)
				if teams.has(mine):
					text = "YOUR TEAM IS BANNING"
					col = _banner_color(mine)
				else:
					text = "BAN PHASE: ALL TEAMS BAN AT ONCE"
					col = DarkRelay.NEBULA.lightened(0.25)
		Draft.PHASE_PICK:
			var pt: int = st.get("picking_team", -1)
			if act != null:
				text = "YOUR TURN TO PICK"
				col = _banner_color(mine)
				_turn_mine = true
			elif pt >= 0:
				text = ("YOUR TEAM IS PICKING" if pt == mine else "%s IS PICKING" % _team_title(pt).to_upper())
				col = _banner_color(pt)
		_:
			text = "DRAFT COMPLETE"
			col = COL_DIM
			if _jammer_on():
				if net.spectating:
					text = "JAMMER PICK  ·  SPECTATING"
					col = DarkRelay.UI_LINE
				else:
					var cap := _captain_name(mine, int(net.draft_state.get("jammer", {}).get("captain_seat", -1)))
					text = "JAMMER PICK  ·  CAPTAIN: %s%s" % [cap.to_upper(), " (YOU)" if _jammer_captain() else ""]
					if _jammer_placed:
						text = "JAMMER PLACED"
					col = _banner_color(mine)
					_turn_mine = _jammer_captain() and not _jammer_placed
	if text == "":
		_turn_banner.visible = false
		return
	if secs > 0 and st.get("phase", "") in [Draft.PHASE_BAN, Draft.PHASE_PICK]:
		text += "   ·   %d s" % secs
	elif _reserve_team() >= 0:
		text += "   ·   ON RESERVE"
	if [text, col] == _turn_drawn:
		return
	_turn_drawn = [text, col]
	_turn_label.text = text
	_turn_label.add_theme_color_override("font_color", col.lightened(0.35))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(col, 0.14)
	sb.border_color = col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	_turn_banner.add_theme_stylebox_override("panel", sb)


## The team whose tournament pick reserve is draining now (its turn clock ran
## out), or -1.
func _reserve_team() -> int:
	if net == null or _time_left > 0.0 or _phase() != DedicatedServer.PHASE_DRAFT:
		return -1
	var st := net.draft_state
	if not st.get("tournament", false) or st.get("phase", "") != Draft.PHASE_PICK or st.get("pick_paused", false):
		return -1
	var t: int = st.get("picking_team", -1)
	return t if t >= 0 and t < _reserve_left.size() and float(_reserve_left[t]) > 0.0 else -1


## "Reserve  Team 1:44  ·  Team 2:00" under the turn banner in a tournament
## draft; the team using its reserve now is marked.
func _draw_reserves() -> void:
	var st := net.draft_state
	var show: bool = _phase() == DedicatedServer.PHASE_DRAFT and st.get("tournament", false) and not st.get("spire", false) and _has_reserve
	_reserve_line.visible = show
	if not show:
		return
	var using := _reserve_team()
	var parts: Array = []
	for t in _reserve_left.size():
		var secs := ceili(float(_reserve_left[t]))
		var clock := "%d:%02d" % [secs / 60, secs % 60]
		if t == using:
			clock = "[color=#%s]%s In Use[/color]" % [VoyagerSelectLayout.GOLD.to_html(false), clock]
		parts.append("%s %s" % [_team_bb(t, _team_title(t)), clock])
	_reserve_line.text = "Reserve    %s" % "      ".join(parts)


func _banner_color(t: int) -> Color:
	if t < 0:
		return VoyagerSelectLayout.TITLE
	return VoyagerSelectLayout.team_color(t)


func _draw_cards() -> void:
	var taken := _taken()
	for path in _cards:
		var card: PanelContainer = _cards[path]
		var d: ChampionData = _by_path[path]
		var held := _ranked_held(path)
		var locked := _series_locked(path) or held
		card.tooltip_text = "New Voyagers join Ranked a week after their release" if held else ("Played earlier in this series" if locked else "")
		var gone := taken.has(path) or locked
		var on: bool = path == _selected
		var highlighted: bool = on or path == _hover
		card.add_theme_stylebox_override("panel", CARD.style(highlighted))
		var need_key := _needs_key(path)
		card.modulate = Color(1, 1, 1, 0.35) if gone else (Color(0.62, 0.66, 0.78) if need_key else Color.WHITE)
		var tag := d.champion_class
		if locked:
			tag = "Too New" if held else "Played"
		elif _banned(path):
			tag = "Banned"
		elif taken.has(path):
			tag = "Taken"
		elif need_key:
			tag = "Locked"
			card.tooltip_text = "Open it with a Voyager Key. You can still ban it."
		CARD.set_tag(card, tag)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE if gone and not locked else Control.MOUSE_FILTER_STOP
		card.focus_mode = Control.FOCUS_NONE if gone or net.spectating else Control.FOCUS_ALL


func _draw_detail() -> void:
	var shown: ChampionData = _by_path.get(_selected)
	_detail.display(shown, "Click a Voyager to show your team what you want. Lock it in on your turn.", AccountProgress.worn_skin(shown) if shown != null else "")


## Our spells as the server has them, and the class to suggest for: our pick,
## else our hover, else the card we clicked.
func _draw_spells() -> void:
	var st := net.draft_state
	var t: int = net.lobby.get("team", -1)
	var s: int = net.lobby.get("seat", -1)
	if t < 0 or s < 0 or t >= st.get("teams", []).size() or s >= st.teams[t].size():
		return
	var seat: Dictionary = st.teams[t][s]
	var path: String = seat.pick if seat.pick != "" else (seat.hover if seat.hover != "" else _selected)
	var d = _by_path.get(path)
	_spell_picker.set_class(d.champion_class if d != null else "")
	_spell_picker.show_ids(seat.get("spells", []))
	_draw_reactor(seat, d, path)
	_draw_skins(d)


## The Reactor tile shows our seat's page as the server has it. When our
## Voyager changes, send the page we last used on it (Recommended needs no
## message: the server's default).
func _draw_reactor(seat: Dictionary, d, path: String) -> void:
	if _reactor_tile == null:
		return
	var page = seat.get("reactor_page", {})
	if not (page is Dictionary) or page.is_empty():
		page = ReactorPage.recommended(d.champion_class if d != null else "")
	if d != null and path != _reactor_sent_for:
		_reactor_sent_for = path
		var pages := PlayerProfile.reactor_pages()
		var s := PlayerProfile.reactor_page_for(ReactorPanel.voyager_id(d))
		if s >= 0 and s < pages.size() and ReactorPage.problem(pages[s].get("page", {}), d) == "":
			net.send_reactor_page(ReactorPage.normalized(pages[s].page))
		else:
			# Recommended for this Voyager: the server's default ({}).
			net.send_reactor_page({})
	var m := ReactorPage.rules().find(String(page.get("module", "")))
	_reactor_tile.icon = AbilityIcons.reactor(m) if m != null else null
	var trees := PackedStringArray()
	for t in ReactorPageRules.TREES:
		trees.append(str(ReactorPage.tree_points(page, t)))
	_reactor_tile.text = "Reactor  ·  %s" % "/".join(trees)
	_reactor_tile.tooltip_text = "Reactor: %s\nClick to edit your page." % ReactorPage.summary(page)


## The looks our account has for Voyager `d`. Hidden when there is only the
## default one.
func _draw_skins(d: ChampionData) -> void:
	var skins = AccountProgress.current().get("skins")
	var id := AccountProgress.voyager_id(d) if d != null else ""
	var mine := []
	if skins is Dictionary and d != null:
		mine = AccountProgress.skins_of(AccountProgress.current(), id).filter(func(skin: String) -> bool: return skin in skins.owned)
	_skin_drop.visible = not mine.is_empty()
	_skin_drop.disabled = _skin_busy
	if mine.is_empty() or _skin_busy:
		return
	_skin_voyager = id
	# Filling it again would close the open list.
	if _skin_ids != [""] + mine:
		_skin_ids = [""] + mine
		_skin_drop.clear()
		for skin: String in _skin_ids:
			_skin_drop.add_item("Default Look" if skin == "" else VoyagerSkins.skin_name(skin))
	_skin_drop.select(maxi(0, _skin_ids.find(AccountProgress.worn_skin(d))))


## Wears the look and shows the match server a new ticket with it.
func _wear_skin(index: int) -> void:
	if _skin_busy:
		return
	_skin_busy = true
	_skin_drop.disabled = true
	var why := await AccountProgress.wear_skin(self, _skin_voyager, _skin_ids[index])
	if not is_inside_tree():
		return
	var told: bool = why == "" and await net.refresh_ticket()
	if not is_inside_tree():
		return
	_skin_busy = false
	if why != "":
		_on_notice(why, DarkRelay.WARN)
	elif not told:
		_on_notice("You wear it now, but the match server hasn't heard yet. Pick it again.", DarkRelay.WARN)
	_refresh()


func _open_reactor() -> void:
	if _reactor_panel != null:
		return
	var st := net.draft_state
	var t: int = net.lobby.get("team", -1)
	var s: int = net.lobby.get("seat", -1)
	if t < 0 or s < 0 or t >= st.get("teams", []).size() or s >= st.teams[t].size():
		return
	var seat: Dictionary = st.teams[t][s]
	var path: String = seat.pick if seat.pick != "" else (seat.hover if seat.hover != "" else _selected)
	var panel := ReactorPanel.new()
	panel.name = "ReactorPanel"
	panel.voyager = _by_path.get(path)
	panel.changed.connect(func(page: Dictionary, slot: int) -> void: net.send_reactor_page({} if slot < 0 else page))
	panel.done.connect(func(_p: Dictionary, _s: int) -> void: _reactor_panel = null)
	_reactor_panel = panel
	add_child(panel)
	panel.position = Vector2.ZERO
	panel.size = size


## The server assigns the standard relic loadout online. Show it alongside confirmed team bonds.
func _draw_loadout_summary(drafting: bool) -> void:
	var lines := PackedStringArray()
	var team: int = net.lobby.get("team", -1)
	var teams: Array = net.draft_state.get("teams", [])
	if drafting and not net.spectating and team >= 0 and team < teams.size():
		var lineup := []
		var selected: ChampionData = _by_path.get(_selected)
		for i in teams[team].size():
			var seat: Dictionary = teams[team][i]
			var pick: ChampionData = _by_path.get(seat.get("pick", ""))
			if pick != null:
				lineup.append(pick)
				if i == net.lobby.get("seat", -1):
					selected = pick
		if _lobby_map() == MatchSetup.MAP_PRIME and _lobby_size() == 5 and selected != null:
			var relics := Relics.default_loadout(selected.champion_class)
			lines.append("Relics: " + ", ".join(relics.map(func(r): return r.display_name)))
		var opponents := []
		for t in teams.size():
			if t != team:
				for seat in teams[t]:
					var enemy: ChampionData = _by_path.get(seat.get("pick", ""))
					if enemy != null:
						opponents.append(enemy)
		var bonds := Synergies.bonds_for(lineup, opponents)
		if not bonds.is_empty():
			lines.append("Bonded: " + ", ".join(bonds.map(func(b): return b.display_name)))
	_loadout_summary.text = "    ".join(lines)
	_loadout_summary.visible = not lines.is_empty()


## The status line between the finished draft and the match.
func _final_line(secs: int) -> String:
	return ("Draft complete. The match loads in %d s" if net.spectating \
		else "Choose your spells and your Reactor page. The match loads in %d s") % secs


func _update_banner() -> void:
	if net == null:
		return
	_draw_turn_banner()
	_draw_reserves()
	var rt := _reserve_team()
	if rt >= 0:
		_header.show_time(float(_reserve_left[rt]), true)
	else:
		if _jammer_on():
			_header.show_time(_jammer_left, _jammer_left > 0.0)
		else:
			_header.show_time(_time_left, _phase() == DedicatedServer.PHASE_DRAFT and _time_left > 0.0)
	var l := net.lobby
	match _phase():
		DedicatedServer.PHASE_LOBBY:
			var cd: float = l.get("countdown", -1.0)
			if cd >= 0.0:
				_status.text = ("Draft starts in %d..." if _loaded().is_empty() else "Starting in %d...") % ceili(cd)
			elif _status.text != _notice_text:
				# Only a server notice stays up in the lobby. Every other line
				# (the countdown, draft, Jammer, loading and results hints of a
				# series' last game) is rebuilt below.
				_status.text = ""
			if _status.text == "":
				_status.text = "" if _from_queue() else "Every seat must be filled for a tournament match." if l.get("comp", {}).get("draft") == "tournament" else "Press Ready when you're set. Bots fill every empty seat."
			if net.spectating and _status.text.begins_with("Press Ready"):
				_status.text = "You're spectating. The match opens when the players start."
			if cd < 0.0 and _status.text != _notice_text:
				if not _loaded().is_empty():
					_status.text = "Click the Voyager you want to play. Bots play the rest." if not net.spectating \
						else "You're spectating. Click a free Voyager to play it." if not l.get("can_watch_bots", false) \
						else "Press Watch Bots when everyone is here to watch."
				elif MainMenu.draft_code != "":
					_status.text = "The captain draft isn't loaded here any more. Back To The Draft takes you to your series."
		DedicatedServer.PHASE_DRAFT:
			if _notice_left > 0.0:
				_status.text = _notice_text
				if _jammer_on():
					_jammer.set_time_left(_jammer_left)
				return
			var st := net.draft_state
			var secs := ceili(_time_left)
			if st.get("spire", false):
				_status.text = _final_line(secs) if st.get("phase") == Draft.PHASE_FINAL else ""
				return
			var act = _my_action()
			match st.get("phase", ""):
				# The turn banner below names the team and the timer; the
				# status line only says what to do.
				Draft.PHASE_BAN:
					var bt: int = st.get("banning_team", -1)
					if act != null:
						_status.text = "Click a Voyager, then press Ban  (Enter)"
					elif bt >= 0:
						_status.text = ""
					else:
						_status.text = "Every team bans at the same time. Bans show when the turn ends."
				Draft.PHASE_PICK:
					_status.text = "Click a Voyager, then press Lock In  (Enter)" if act != null else ""
				Draft.PHASE_FINAL, Draft.PHASE_DONE:
					_status.text = _final_line(secs)
					if _jammer_on():
						if net.spectating:
							_status.text = "Both captains are placing their Jammers, live"
						elif _jammer_placed:
							_status.text = "Your team Jammer is placed. The match loads in %d s" % secs
						elif _jammer_captain():
							_status.text = "Pick a spot on your half, then press Place Jammer  (Enter)"
						else:
							_status.text = "Your captain is placing the team Jammer. Click a spot to ping it."
						_jammer.set_time_left(_jammer_left)
			if st.get("pick_paused", false) and not st.active.is_empty():
				var pending: Array = st.active[0]
				_status.text = "Draft paused: %s has nothing hovered" % st.teams[pending[0]][pending[1]].name
		DedicatedServer.PHASE_SELECTION:
			_status.text = "First Selection: the draft starts when both teams have chosen."
		DedicatedServer.PHASE_MATCH:
			_status.text = "Loading %s..." % MatchSetup.map_name(int(l.get("team_size", 0)), str(l.get("map", "")))
		DedicatedServer.PHASE_RESULTS:
			_status.text = "The last match is ending. The lobby opens in a few seconds."
