class_name ChampionSelect
extends CanvasLayer
## Pre-match screen for testing: pick which champion you play and the team
## size, then start. Lists every ChampionData resource in res://data/, so a new
## champion shows up here as soon as its .tres file exists. Bots fill every
## other slot from the rosters in data/match_setup.tres, unless you pick a
## champion for a bot slot in the Bots rows below the team size (and, in 5v5,
## the lane that bot plays or the jungle). Each champion plays once per match:
## one that you or another bot slot picked is grayed out in the Bots rows. Read-only: it only reports the
## choice through `confirmed` and `bot_champions` / `bot_lanes`; core/main.gd
## starts the match.
##
## Click a card (or use the arrow keys) to pick. Enter or Start begins.
## Cards wrap into a grid of up to GRID_COLUMNS (fewer in a narrow window)
## inside a scrolling window GRID_VISIBLE_ROWS tall (one row in a short
## window; mouse wheel or the scroll bar), so the bot rows, relics and Start
## have room below it from 1280x720 up.
## Every other choice is a dropdown that shows an icon with its name, on one
## wrapping row under the champion's blurb: the mode (team size and map), your
## two utility spells (D and F; ui/spell_picker.gd) and, in 5v5, your three
## relics. Spells and relics follow the picked champion's class until you
## change them. Bot champion dropdowns show each champion's portrait.
## Hovering a card shows that champion's 3D model turning beside it, with its
## passive and abilities (ui/champion_hover_card.gd; Shift + mouse wheel to
## step through them).

signal confirmed(pick: ChampionData, team_size: int)

const DATA_DIR := "res://data/"
const CARD_SIZE := Vector2(226, 0)
## Side of the portrait on each card.
const CARD_PORTRAIT := 64
const GRID_COLUMNS := 8
## Rows of cards the champion window shows before it scrolls.
const GRID_VISIBLE_ROWS := 2
## Space kept free on each side of the Bots rows.
const BOTS_MARGIN := 16.0
## Windows shorter than this get tighter gaps between sections.
const SHORT_WINDOW_H := 800.0
## Icon size in the dropdowns and their lists.
const ICON := 24
## Portrait size in the bot Voyager dropdowns.
const BOT_PORTRAIT := 28
## Width of a bot's champion dropdown.
const BOT_PICK_W := 165.0
## Mode dropdown metadata for The Delta (3v3v3); team sizes are 1 and up.
const MODE_DELTA := -3
const FACTION_COLORS := {"Halcyon": Color(0.31, 0.76, 0.97), "Kestrel": Color(1.0, 0.66, 0.3), "Drifter": Color(0.62, 0.5, 0.85), "Home": Color(1.0, 0.9, 0.62)}
const COL_BG := DarkRelay.VOID
const COL_CARD := Color(DarkRelay.HULL, 0.95)
const COL_BORDER := Color(0.24, 0.29, 0.4, 0.9)
const COL_BLUE := Color(0.3, 0.55, 1.0)
const COL_RED := Color(1.0, 0.32, 0.28)
const COL_DIM := Color(0.72, 0.74, 0.8)

## Set by main.gd before the screen is added.
var setup: MatchSetup = null
## Online join (set by the main menu): no team size choice, the server decides
## teams. `lobby` is the server's lobby message, `server_name` its address.
var online := false
var lobby := {}
var server_name := ""
## 1v1 practice option: enemy cooldowns over their heads. Off by default; the
## checkbox only shows for 1v1 single player.
var show_enemy_cooldowns := false

var _champions: Array = []
var _cards: Array = []
## Mode dropdown: one item per team size (metadata = the team size), then
## The Delta (metadata MODE_DELTA).
var _mode_pick: OptionButton
const BOT_SETUP_CONFIG := "user://bot_setup.cfg"
var random_bots := false
var _random_box: CheckBox
var _enemy_cd_box: CheckBox
var _selected := 0
var _team_size := 2
## Offline: the Bonded line (pair synergies your team would have). Online:
## the server's match in progress.
var _lineup: RichTextLabel
var _detail: RichTextLabel
var _start := Button.new()
var _grid_scroll: ScrollContainer
var _filter := preload("res://ui/voyager_filter.gd").new()
var _grid: GridContainer
var _col: VBoxContainer
## Bot pickers stack champion over lane in narrow windows (see _layout()).
var _bots_stacked := false
## Measured width of the widest side-by-side Bots row (5v5, with lane
## pickers), so _layout() stacks them when they would run off screen. 0 until
## measured.
var _bots_wide_w := 0.0
## Rows of cards the champion window shows (GRID_VISIBLE_ROWS, or 1 in a
## short window).
var _visible_rows := GRID_VISIBLE_ROWS
## Bot picks, per team ([blue, red]) and team slot: a ChampionData (null =
## the roster's usual champion) and a MatchSetup lane choice. core/main.gd
## copies them to Game when the match starts.
var bot_champions: Array = [[], [], []]
var bot_lanes: Array = [[], [], []]
var _bots_box: VBoxContainer
## [team][slot] -> {"champ": OptionButton, "lane": OptionButton} (null for you).
var _bot_controls: Array = [[], [], []]
## 5v5 relic loadout: the 3 relic ids picked (main.gd reads it on confirm).
var relic_ids: Array = []
## True once the player has changed the loadout (otherwise it follows the
## picked champion's class default).
var _relics_custom := false
var _relic_row: HBoxContainer
## One OptionButton per loadout slot; item i is Relics.all()[i].
var _relic_picks: Array = []
## Your two utility spell ids, D then F (main.gd reads it on confirm).
var spell_ids: Array = []
## True once the player has changed their spells (otherwise they follow the
## picked champion's class pair).
var _spells_custom := false
var _spell_picker: SpellPicker
## Card under the mouse (-1 for none) and the floating card beside it.
var _hover := -1
var _hover_card: ChampionHoverCard


const SpireDraft = preload("res://net/spire_draft.gd")
const SpirePanel = preload("res://ui/spire_select.gd")
var _spire: SpireDraft
var _spire_panel: SpirePanel


func _ready() -> void:
	layer = 10
	_champions = find_champions()
	if setup != null:
		_team_size = clampi(setup.team_size, 1, setup.max_team_size())
		if setup.blue_team.size() > 0:
			_selected = maxi(0, _index_of(setup.blue_team[0]))
	if Game.picked_team_size > 0 and setup != null:
		_team_size = clampi(Game.picked_team_size, 1, setup.max_team_size())
	# 3v3v3 is always three per team.
	if _three():
		_team_size = MatchSetup.THREE_TEAM_SIZE
	if not Game.picked_spells.is_empty():
		spell_ids = Spells.checked_ids(Game.picked_spells)
		_spells_custom = true
	show_enemy_cooldowns = Game.picked_enemy_cooldowns
	bot_champions = Game.picked_bot_champions.duplicate(true)
	bot_lanes = Game.picked_bot_lanes.duplicate(true)
	for t in 3:
		if bot_champions.size() <= t:
			bot_champions.append([])
		if bot_lanes.size() <= t:
			bot_lanes.append([])
		bot_champions[t].resize(5)
		bot_lanes[t].resize(5)
		for i in 5:
			if bot_lanes[t][i] == null:
				bot_lanes[t][i] = MatchSetup.LANE_AUTO
	_build()
	_refresh()
	_layout.call_deferred()
	get_viewport().size_changed.connect(_layout)


## Every ChampionData resource in res://data/, sorted by name.
static func find_champions() -> Array:
	var out := []
	var dir := DirAccess.open(DATA_DIR)
	if dir == null:
		return out
	for f in dir.get_files():
		# Exported builds list "x.tres.remap"; load() still takes "x.tres".
		var file := f.trim_suffix(".remap")
		if not file.ends_with(".tres"):
			continue
		var res = load(DATA_DIR + file)
		if res is ChampionData:
			out.append(res)
	out.sort_custom(func(a, b) -> bool: return a.display_name < b.display_name)
	return out


func _index_of(d) -> int:
	for i in _champions.size():
		if _champions[i] == d or (d != null and _champions[i].resource_path == d.resource_path):
			return i
	return -1


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = COL_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Scrolls if a small window can't fit everything (bots, relics, Start).
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var col := VBoxContainer.new()
	_col = col
	col.add_theme_constant_override("separation", 10)
	center.add_child(col)

	var title := DarkRelay.label("Choose your Voyager", 32)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	# Offline there is no hint line under the title; online it names the server.
	if online:
		var sub := DarkRelay.label("Online match on %s. Click or use the arrow keys to pick, Enter to join. Esc goes back." % server_name, 16)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sub.add_theme_color_override("font_color", COL_DIM)
		col.add_child(sub)

	col.add_child(_filter)
	_filter.changed.connect(_apply_filter)
	var row := GridContainer.new()
	row.columns = mini(GRID_COLUMNS, maxi(1, _champions.size()))
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	_grid_scroll = ScrollContainer.new()
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_grid_scroll.add_child(row)
	var grid_center := CenterContainer.new()
	grid_center.add_child(_grid_scroll)
	col.add_child(grid_center)
	for i in _champions.size():
		var card := _make_card(i, _champions[i])
		row.add_child(card)
		_cards.append(card)
	_grid = row

	_detail = RichTextLabel.new()
	_detail.bbcode_enabled = true
	_detail.fit_content = true
	_detail.scroll_active = false
	_detail.custom_minimum_size = Vector2(1200, 72)
	_detail.add_theme_font_size_override("normal_font_size", 16)
	_detail.add_theme_font_size_override("bold_font_size", 18)
	var detail_center := CenterContainer.new()
	detail_center.add_child(_detail)
	col.add_child(detail_center)

	# Mode, spells and relics: dropdowns on one row that wraps in a narrow window.
	var options := HFlowContainer.new()
	options.alignment = FlowContainer.ALIGNMENT_CENTER
	options.add_theme_constant_override("h_separation", 22)
	options.add_theme_constant_override("v_separation", 6)
	col.add_child(options)
	var mode_box := HBoxContainer.new()
	mode_box.visible = not online
	mode_box.add_theme_constant_override("separation", 6)
	options.add_child(mode_box)
	mode_box.add_child(DarkRelay.label("Mode", 16))
	_mode_pick = _dropdown(190.0, "Team size and map")
	var max_size := setup.max_team_size() if setup != null else 1
	for n in range(1, max_size + 1):
		_mode_pick.add_item("%dv%d  ·  %s" % [n, n, MatchSetup.map_name(n)])
		_mode_pick.set_item_metadata(_mode_pick.item_count - 1, n)
	# Three teams of three on the triangle map.
	_mode_pick.add_item("3v3v3  ·  %s" % MatchSetup.map_title(MatchSetup.MAP_DELTA))
	_mode_pick.set_item_metadata(_mode_pick.item_count - 1, MODE_DELTA)
	_mode_pick.item_selected.connect(_on_mode_pick)
	mode_box.add_child(_mode_pick)
	_enemy_cd_box = CheckBox.new()
	_enemy_cd_box.text = "Enemy Cooldowns"
	_enemy_cd_box.tooltip_text = "1v1 practice: an enemy's ability and spell cooldowns show over its head once you have seen them used."
	_enemy_cd_box.focus_mode = Control.FOCUS_NONE
	_enemy_cd_box.add_theme_font_size_override("font_size", 14)
	_enemy_cd_box.button_pressed = show_enemy_cooldowns
	_enemy_cd_box.toggled.connect(func(on: bool) -> void: show_enemy_cooldowns = on)
	mode_box.add_child(_enemy_cd_box)
	if not online:
		var settings := ConfigFile.new()
		random_bots = Game.picked_random_bots
		if DisplayServer.get_name() != "headless":
			settings.load(BOT_SETUP_CONFIG)
			random_bots = settings.get_value("bots", "random_voyagers", random_bots) == true
		_random_box = CheckBox.new()
		_random_box.focus_mode = Control.FOCUS_NONE
		_random_box.add_theme_font_size_override("font_size", 14)
		_random_box.text = "Random Bot Voyagers"
		_random_box.button_pressed = random_bots
		_random_box.toggled.connect(func(on: bool) -> void:
			random_bots = on
			if DisplayServer.get_name() != "headless":
				settings.set_value("bots", "random_voyagers", on)
				settings.save(BOT_SETUP_CONFIG)
			_refresh())
		options.add_child(_random_box)
	# Utility spells: two of the pool, on D and F.
	_spell_picker = SpellPicker.new()
	_spell_picker.button_width = 175.0
	_spell_picker.ids = spell_ids.duplicate()
	_spell_picker.changed.connect(_on_spells_changed)
	options.add_child(_spell_picker)
	# Relay gate relic loadout (5v5 only): 3 of the 8, one dropdown each.
	_relic_row = HBoxContainer.new()
	_relic_row.add_theme_constant_override("separation", 6)
	options.add_child(_relic_row)
	_relic_row.add_child(DarkRelay.label("Relics", 16))
	for slot in 3:
		var rp := _dropdown(175.0, "Relic %d of your loadout" % (slot + 1))
		for r in Relics.all():
			rp.add_icon_item(AbilityIcons.relic(r), r.display_name)
			var at := rp.item_count - 1
			rp.set_item_metadata(at, r.id)
			rp.get_popup().set_item_tooltip(at, "%s (%s): %s" % [r.display_name, r.champion_class, r.text_at(1)])
		rp.item_selected.connect(_on_relic_pick.bind(slot))
		_relic_row.add_child(rp)
		_relic_picks.append(rp)

	_bots_box = VBoxContainer.new()
	_bots_box.visible = not online
	_bots_box.add_theme_constant_override("separation", 4)
	var bots_center := CenterContainer.new()
	bots_center.add_child(_bots_box)
	col.add_child(bots_center)
	_build_bots()

	_lineup = RichTextLabel.new()
	_lineup.bbcode_enabled = true
	_lineup.fit_content = true
	_lineup.scroll_active = false
	_lineup.custom_minimum_size = Vector2(900, 0)
	_lineup.add_theme_font_size_override("normal_font_size", 16)
	_lineup.add_theme_font_size_override("bold_font_size", 16)
	col.add_child(_lineup)

	_start.text = "Join Match  (Enter)" if online else "Start Match  (Enter)"
	_start.custom_minimum_size = Vector2(260, 48)
	_start.add_theme_font_size_override("font_size", 20)
	_start.focus_mode = Control.FOCUS_NONE
	_start.pressed.connect(_confirm)
	var start_row := CenterContainer.new()
	start_row.add_child(_start)
	col.add_child(start_row)
	_hover_card = ChampionHoverCard.new()
	_hover_card.hint = "Shift + scroll to see each ability"
	add_child(_hover_card)


## Fits the screen to the window (1280x720 and up): as many card columns
## as fit across (up to GRID_COLUMNS), bot pickers side by side or stacked,
## and the champion window two rows tall, or one if the screen is short.
## Runs on start and whenever the window is resized.
func _layout() -> void:
	if _grid == null or _cards.is_empty():
		return
	var win: Vector2 = get_viewport().get_visible_rect().size
	var gap_x: float = _grid.get_theme_constant("h_separation")
	var card_w := 0.0
	var card_h := 0.0
	for c in _cards:
		var m: Vector2 = c.get_combined_minimum_size()
		card_w = maxf(card_w, m.x)
		card_h = maxf(card_h, m.y)
	var usable := win.x - 40.0 - 14.0
	_grid.columns = clampi(int((usable + gap_x) / (card_w + gap_x)), 1, mini(GRID_COLUMNS, _cards.size()))
	_detail.custom_minimum_size.x = minf(1200.0, win.x - 60.0)
	# Bot rows: champion and lane side by side, unless the measured row (or,
	# before it is measured, about 280 px a slot) is wider than the window.
	# (3v3v3 has three slots a team, so it fits side by side on narrower screens.)
	var slots := MatchSetup.THREE_TEAM_SIZE if _three() else 5
	var need := _bots_wide_w if _bots_wide_w > 0.0 else 120.0 + slots * 280.0
	var stacked := not online and win.x < need + 2 * BOTS_MARGIN
	if stacked != _bots_stacked:
		_bots_stacked = stacked
		_build_bots()
		_refresh()
	# Short windows (720p): tighter gaps between sections so Start stays on screen.
	_col.add_theme_constant_override("separation", 6 if win.y < SHORT_WINDOW_H else 10)
	_size_grid_window(card_w, card_h)
	# Too tall for the window with two rows of cards: show one.
	await get_tree().process_frame
	var tall: float = _col.get_combined_minimum_size().y
	var rows := _visible_rows
	if _visible_rows > 1 and tall > win.y:
		rows = 1
	elif _visible_rows == 1 and tall + card_h + _grid.get_theme_constant("v_separation") <= win.y:
		rows = GRID_VISIBLE_ROWS
	if rows != _visible_rows:
		_visible_rows = rows
		_size_grid_window(card_w, card_h)


## Sizes the champion window to the grid's width (plus the scroll bar) and
## _visible_rows rows of cards, and keeps the picked card in view.
func _size_grid_window(card_w: float, card_h: float) -> void:
	var cols := _grid.columns
	var rows := ceili(_cards.size() / float(cols))
	var shown := mini(rows, _visible_rows)
	var gap_x: float = _grid.get_theme_constant("h_separation")
	var gap_y: float = _grid.get_theme_constant("v_separation")
	_grid_scroll.custom_minimum_size = Vector2(cols * card_w + (cols - 1) * gap_x + (14.0 if rows > shown else 0.0), shown * card_h + (shown - 1) * gap_y)
	if _selected < _cards.size():
		_grid_scroll.ensure_control_visible.call_deferred(_cards[_selected])


func _make_card(i: int, d: ChampionData) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = CARD_SIZE
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(_on_card_input.bind(i))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	# Head-and-shoulders portrait rendered from the Voyager's in-game model
	# (tools/champion_portraits), over a backdrop in its own color.
	var portrait := TextureRect.new()
	portrait.texture = AbilityIcons.portrait(d)
	portrait.custom_minimum_size = Vector2(CARD_PORTRAIT, CARD_PORTRAIT)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(portrait)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(box)

	var name_label := DarkRelay.label(d.display_name, 19)
	box.add_child(name_label)
	var cls := DarkRelay.label("%s · %s" % [d.class_and_style(), d.faction], 13)
	cls.add_theme_color_override("font_color", COL_DIM)
	box.add_child(cls)

	# Abilities are on the hover card (scroll to step through), which keeps
	# the cards short enough for the bot and relic rows to fit below.

	var ranged := "melee" if d.attack_range < 3.0 else "range %.1f" % d.attack_range
	var stats := DarkRelay.label("%d HP  %d KIN  %s" % [int(d.max_hp), int(d.attack_damage), ranged], 12)
	stats.add_theme_color_override("font_color", COL_DIM)
	box.add_child(stats)
	return card


func _on_card_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.double_click:
			_select(i)
			_confirm()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_select(i)


func _apply_filter() -> void:
	var first := -1
	for i in _cards.size():
		_cards[i].visible = _filter.matches(_champions[i])
		if first < 0 and _cards[i].visible:
			first = i
	_filter.empty.visible = first < 0
	_start.disabled = first < 0
	if first >= 0 and not _cards[_selected].visible:
		_select(first)


func _step_visible(step: int) -> void:
	var shown := []
	for i in _cards.size():
		if _cards[i].visible:
			shown.append(i)
	if not shown.is_empty():
		_select(shown[wrapi(shown.find(_selected) + step, 0, shown.size())])


func _unhandled_input(event: InputEvent) -> void:
	if _spire != null:
		if event.is_action_pressed("ui_cancel"):
			_close_spire()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: Key = event.physical_keycode
	if k == KEY_LEFT:
		_step_visible(-1)
	elif k == KEY_RIGHT:
		_step_visible(1)
	elif k == KEY_UP:
		_step_visible(-_grid.columns)
	elif k == KEY_DOWN:
		_step_visible(_grid.columns)
	elif k == KEY_ENTER or k == KEY_KP_ENTER:
		_confirm()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _spire != null:
		_spire_panel.show_time(_spire.time_left)
		_spire.tick(delta)
		return
	var at := -1
	var mouse := get_viewport().get_mouse_position()
	var in_window := _grid_scroll != null and _grid_scroll.get_global_rect().has_point(mouse)
	for i in _cards.size():
		if in_window and _cards[i].is_visible_in_tree() and _cards[i].get_global_rect().has_point(mouse):
			at = i
			break
	if at != _hover:
		_set_hover(at)


func _set_hover(i: int) -> void:
	_hover = i
	if i < 0:
		_hover_card.show_for(null, Rect2())
	else:
		_hover_card.show_for(_champions[i], _cards[i].get_global_rect())


## Shift + mouse wheel over a card steps through its passive and abilities
## (the plain wheel scrolls the champion window).
func _input(event: InputEvent) -> void:
	if _hover < 0 or not (event is InputEventMouseButton and event.pressed and event.shift_pressed):
		return
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_hover_card.cycle(1)
	elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_hover_card.cycle(-1)
	else:
		return
	_hover_card.show_for(_champions[_hover], _cards[_hover].get_global_rect())
	get_viewport().set_input_as_handled()


## A compact dropdown in the screen's style (icons up to ICON pixels).
func _dropdown(width: float, tip: String) -> OptionButton:
	var b := OptionButton.new()
	b.focus_mode = Control.FOCUS_NONE
	b.fit_to_longest_item = false
	b.custom_minimum_size = Vector2(width, 0)
	b.tooltip_text = tip
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_constant_override("icon_max_width", ICON)
	b.get_popup().add_theme_constant_override("icon_max_width", ICON)
	b.get_popup().add_theme_font_size_override("font_size", 14)
	return b


## Puts the relic at `index` in loadout slot `slot`; if another slot had it,
## the two swap.
func _on_relic_pick(index: int, slot: int) -> void:
	_relics_custom = true
	var id: String = _relic_picks[slot].get_item_metadata(index)
	var at := relic_ids.find(id)
	while relic_ids.size() < 3:
		relic_ids.append("")
	if at >= 0 and at != slot:
		relic_ids[at] = relic_ids[slot]
	relic_ids[slot] = id
	_refresh()


func _on_spells_changed(ids: Array) -> void:
	_spells_custom = true
	spell_ids = ids.duplicate()


func _select(i: int) -> void:
	_selected = i
	if _grid_scroll != null and i < _cards.size():
		_grid_scroll.ensure_control_visible(_cards[i])
	_refresh()


func _set_team_size(n: int) -> void:
	if setup != null:
		setup.mode = MatchSetup.Mode.CLASSIC
	_team_size = n
	_build_bots()
	_refresh()
	_layout()


func _on_mode_pick(i: int) -> void:
	var n := int(_mode_pick.get_item_metadata(i))
	if n == MODE_DELTA:
		_set_three_teams()
	else:
		_set_team_size(n)


## Picks 3v3v3 for the match (kept for restarts, like the team size).
func _set_three_teams() -> void:
	if setup == null:
		return
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	_team_size = MatchSetup.THREE_TEAM_SIZE
	_build_bots()
	_refresh()
	_layout()


## The Bots rows: per team, one column per slot with a champion picker and,
## on the 5v5 map, a lane picker (Top, Mid, Bottom or Jungle). "Auto" keeps
## the roster's champion and the map's usual lane.
func _build_bots() -> void:
	if _bots_box == null:
		return
	for c in _bots_box.get_children():
		c.queue_free()
	_bot_controls = [[], [], []]
	var lanes := _team_size >= 5 or _three()
	for team in _teams():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_bots_box.add_child(row)
		var head := DarkRelay.label("%s bots" % Game.team_name(team), 16)
		head.custom_minimum_size = Vector2(90, 0)
		head.add_theme_color_override("font_color", Game.team_color(team).lightened(0.25))
		row.add_child(head)
		for slot in _team_size:
			var cell: BoxContainer = VBoxContainer.new() if _bots_stacked else HBoxContainer.new()
			cell.add_theme_constant_override("separation", 2)
			row.add_child(cell)
			if team == Game.TEAM_BLUE and slot == 0:
				var you := DarkRelay.label("You", 14)
				you.custom_minimum_size = Vector2(BOT_PICK_W + (112 if lanes and not _bots_stacked else 0), 0)
				you.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				cell.add_child(you)
				_bot_controls[team].append(null)
				continue
			var champ_pick := _dropdown(BOT_PICK_W, "This bot's Voyager")
			champ_pick.add_theme_font_size_override("font_size", 13)
			# Portraits read better a little larger than spell and relic icons.
			champ_pick.add_theme_constant_override("icon_max_width", BOT_PORTRAIT)
			champ_pick.get_popup().add_theme_constant_override("icon_max_width", BOT_PORTRAIT)
			champ_pick.add_item("Auto")
			for d in _champions:
				champ_pick.add_icon_item(AbilityIcons.portrait(d), d.display_name)
			var cur = bot_champions[team][slot]
			champ_pick.select(_index_of(cur) + 1 if cur != null else 0)
			champ_pick.item_selected.connect(_on_bot_champion.bind(team, slot))
			cell.add_child(champ_pick)
			var lane_pick := _dropdown(BOT_PICK_W if _bots_stacked else 110.0, "Where this bot plays")
			lane_pick.add_theme_font_size_override("font_size", 13)
			lane_pick.visible = lanes
			var choices := _lane_choices(team)
			var keys: Array = choices.keys()
			for i in keys.size():
				lane_pick.add_item("Lane: " + choices[keys[i]])
				lane_pick.set_item_metadata(i, keys[i])
				if keys[i] == bot_lanes[team][slot]:
					lane_pick.select(i)
			lane_pick.item_selected.connect(_on_bot_lane.bind(lane_pick, team, slot))
			cell.add_child(lane_pick)
			_bot_controls[team].append({"champ": champ_pick, "lane": lane_pick})
		if lanes and not _bots_stacked:
			_bots_wide_w = maxf(_bots_wide_w if team == Game.TEAM_RED else 0.0, row.get_combined_minimum_size().x)


func _on_bot_champion(index: int, team: int, slot: int) -> void:
	var d = _champions[index - 1] if index > 0 else null
	# Each champion once per match: another bot slot (any team) that had it goes back to Auto.
	if d != null:
		for t in bot_champions.size():
			for i in bot_champions[t].size():
				if (t != team or i != slot) and bot_champions[t][i] == d:
					bot_champions[t][i] = null
	bot_champions[team][slot] = d
	_refresh()


func _on_bot_lane(index: int, button: OptionButton, team: int, slot: int) -> void:
	bot_lanes[team][slot] = button.get_item_metadata(index)
	_refresh()


## True when the match setup plays 3v3v3.
func _three() -> bool:
	return setup != null and setup.mode == MatchSetup.Mode.THREE_TEAMS and not online


## Teams in the match this screen sets up.
func _teams() -> Array:
	return Game.TEAMS.slice(0, 3 if _three() else 2)


## Lane picks for `team`'s bots: the 5v5 lanes, or in 3v3v3 the two triangle
## lanes that team plays (by name), plus Auto and Jungle.
func _lane_choices(team: int) -> Dictionary:
	if not _three():
		return MatchSetup.LANE_CHOICES
	var tri: TriangleLayout = load("res://data/map/triangle.tres")
	var out := {MatchSetup.LANE_AUTO: "Auto"}
	for i in 3:
		if TriangleLayout.lane_teams(i).has(team):
			out[i] = tri.lane_names[i]
	out[MatchSetup.LANE_JUNGLE] = "Jungle"
	return out


func _confirm() -> void:
	if not online and not _three() and MatchSetup.default_map(_team_size) == MatchSetup.MAP_SPIRE:
		if _spire == null:
			_open_spire()
		return
	if _champions.is_empty() or not _cards[_selected].visible:
		return
	Game.picked_spire_lineup = []
	confirmed.emit(_champions[_selected], _team_size)


func _open_spire() -> void:
	_spire = SpireDraft.new()
	var solo_rules: DraftRules = preload("res://data/draft_rules.tres").duplicate()
	solo_rules.final_time = 0.0
	_spire.setup(solo_rules, 2, _team_size, _champions)
	_spire.set_human(0, 0, true)
	_col.hide()
	_set_hover(-1)
	_spire_panel = SpirePanel.new()
	_spire_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_spire_panel)
	var back := Button.new()
	back.text = "Back"
	_spire_panel.add_child(back)
	back.pressed.connect(_close_spire)
	_spire_panel.chosen.connect(func(path: String): _spire.lock(0, 0, load(path)))
	_spire.changed.connect(func(): _spire_panel.display(_spire.state_for_seat(0, 0), 0, 0))
	_spire.finished.connect(func():
		var picks := _spire.picks()
		Game.picked_spire_lineup = picks.duplicate(true)
		var chosen: ChampionData = picks[0][0]
		if not _spells_custom:
			spell_ids = Spells.default_ids(chosen.champion_class)
		confirmed.emit(chosen, _team_size))
	_spire.start()


func _close_spire() -> void:
	_spire = null
	_spire_panel.queue_free()
	_spire_panel = null
	_col.show()


func _refresh() -> void:
	for i in _cards.size():
		var on := i == _selected
		var sb := StyleBoxFlat.new()
		sb.bg_color = COL_CARD.lightened(0.08) if on else COL_CARD
		sb.border_color = _champions[i].color_tint if on else COL_BORDER
		sb.set_border_width_all(4 if on else 1)
		sb.set_corner_radius_all(14)
		sb.corner_detail = 1
		sb.set_content_margin_all(8)
		_cards[i].add_theme_stylebox_override("panel", sb)
	if _mode_pick != null:
		var want := MODE_DELTA if _three() else _team_size
		for i in _mode_pick.item_count:
			if int(_mode_pick.get_item_metadata(i)) == want:
				_mode_pick.select(i)
	if _enemy_cd_box != null:
		_enemy_cd_box.visible = Game.enemy_cooldowns_allowed(_team_size, online) and not _three()
	if setup == null or _champions.is_empty():
		return
	var pick: ChampionData = _champions[_selected]
	if not _relics_custom:
		relic_ids = Relics.default_loadout(pick.champion_class).map(func(r): return r.id)
	if not _spells_custom:
		spell_ids = Spells.default_ids(pick.champion_class)
	_spell_picker.set_class(pick.champion_class)
	_spell_picker.show_ids(spell_ids)
	_relic_row.visible = _team_size >= 5 and not _three() and not online
	_sync_relic_picks()
	var fc: Color = FACTION_COLORS.get(pick.faction, COL_DIM)
	# Name and one-line blurb; the lore is in the tooltip, not a third line.
	_detail.text = "[center][b]%s[/b], %s  [color=#%s](%s)[/color]\n%s[/center]" % [
		pick.display_name, pick.title.to_lower() if pick.title != "" else pick.champion_class.to_lower(),
		fc.to_html(false), pick.faction, pick.description]
	_detail.tooltip_text = pick.lore
	if online:
		var humans: Array = lobby.get("humans", [0, 0])
		_lineup.text = "[center]%dv%d on %s: %d blue, %d red. You join the smaller team.[/center]" % [
			lobby.get("team_size", 0), lobby.get("team_size", 0), MatchSetup.map_name(int(lobby.get("team_size", 0)), str(lobby.get("map", ""))), humans[0], humans[1]]
		return
	var spire_mode := not _three() and MatchSetup.default_map(_team_size) == MatchSetup.MAP_SPIRE
	_bots_box.visible = not spire_mode
	_random_box.visible = not spire_mode
	_start.text = "Open Spire Draft  (Enter)" if spire_mode else "Start Match  (Enter)"
	if spire_mode:
		_lineup.text = "[center]Choose your Voyager in the Spire draft.[/center]"
		_lineup.visible = true
		return
	# Your champion can't also be a bot (on any team): such a bot pick goes back to Auto.
	for t in bot_champions.size():
		for i in bot_champions[t].size():
			var d = bot_champions[t][i]
			if d != null and (d == pick or d.resource_path == pick.resource_path):
				bot_champions[t][i] = null
	# Each champion once per match: the same resolution main.gd spawns.
	var lineups := setup.match_lineups(_teams(), pick, _team_size, bot_champions, _champions)
	var blue: Array = lineups[Game.TEAM_BLUE]
	var red: Array = lineups[Game.TEAM_RED]
	_sync_bot_controls(Game.TEAM_BLUE, blue)
	_sync_bot_controls(Game.TEAM_RED, red)
	if _three():
		_sync_bot_controls(Game.TEAM_GREEN, lineups[Game.TEAM_GREEN])
	# Who plays is in the Bots dropdowns; only the pair synergies get a line.
	var bonds := PackedStringArray()
	for syn in Synergies.bonds_for(blue):
		bonds.append("%s (%s + %s)" % [syn.display_name, syn.champion_a.display_name, syn.champion_b.display_name])
	_lineup.visible = not random_bots and not bonds.is_empty()
	_lineup.text = "[center][color=#%s]Bonded: %s[/color][/center]" % [Color(1.0, 0.82, 0.35).to_html(false), ", ".join(bonds)]


## Shows the loadout in the three relic dropdowns.
func _sync_relic_picks() -> void:
	var all_relics := Relics.all()
	for slot in _relic_picks.size():
		var rp: OptionButton = _relic_picks[slot]
		var id = relic_ids[slot] if slot < relic_ids.size() else ""
		var at := -1
		for j in all_relics.size():
			if all_relics[j].id == id:
				at = j
		rp.select(at)
		var col: Color = all_relics[at].color if at >= 0 else COL_DIM
		rp.add_theme_color_override("font_color", col)
		rp.add_theme_color_override("font_hover_color", col.lightened(0.2))
		rp.add_theme_color_override("font_pressed_color", col.lightened(0.2))
		rp.tooltip_text = rp.get_popup().get_item_tooltip(at) if at >= 0 else "Relic %d" % (slot + 1)


## Shows each bot slot's resolved champion: "Auto: Name" when left on Auto.
## Champions you or another bot slot (either team) picked are grayed out and
## marked "(taken)", since each champion plays once per match.
func _sync_bot_controls(team: int, list: Array) -> void:
	for slot in mini(_bot_controls[team].size(), list.size()):
		var c = _bot_controls[team][slot]
		if c == null:
			continue
		var b: OptionButton = c["champ"]
		b.disabled = random_bots
		if random_bots:
			b.set_item_text(0, "Random")
			b.set_item_icon(0, null)
			b.select(0)
			continue
		b.set_item_text(0, "Auto: %s" % list[slot].display_name)
		b.set_item_icon(0, AbilityIcons.portrait(list[slot]))
		for j in _champions.size():
			var taken := _taken_elsewhere(_champions[j], team, slot)
			b.set_item_text(j + 1, _champions[j].display_name + (" (Taken)" if taken else ""))
			b.set_item_disabled(j + 1, taken)
		var cur = bot_champions[team][slot]
		b.select(_index_of(cur) + 1 if cur != null else 0)


## True if `d` is your champion or another bot slot's pick (either team).
func _taken_elsewhere(d: ChampionData, team: int, slot: int) -> bool:
	if _index_of(d) == _selected:
		return true
	for t in bot_champions.size():
		for i in mini(bot_champions[t].size(), _team_size):
			var o = bot_champions[t][i]
			if (t != team or i != slot) and o != null and (o == d or o.resource_path == d.resource_path):
				return true
	return false
