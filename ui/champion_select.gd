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
## A new player wants every option, with `voyager` (its id) picked.
signal all_options_pressed(voyager: String)

const FACTION_COLORS := {"Halcyon": DarkRelay.UI_LINE, "Kestrel": Color(1.0, 0.66, 0.3), "Drifter": Color(0.62, 0.5, 0.85), "Home": Color(1.0, 0.9, 0.62)}
const DATA_DIR := "res://data/"
const CARD_SIZE := Vector2(112, 0)
## Side of the portrait on each card.
const CARD_PORTRAIT := 38
## The layout is drawn for a 1600x900 window and scaled to the real window
## including when UI scaling leaves fewer than 1280x720 logical pixels.
const DESIGN_SIZE := Vector2(1600, 900)
const GRID_COLUMNS := 8
## Rows of cards the champion window shows before it scrolls.
const GRID_VISIBLE_ROWS := 2
## Icon size in the dropdowns and their lists.
const ICON := 24
## Portrait size in the bot Voyager dropdowns.
const BOT_PORTRAIT := 28
## Mode dropdown metadata for The Delta (3v3v3); team sizes are 1 and up.
const MODE_DELTA := -3
## Mode dropdown metadata for 5v5 on The Spire (5v5 is Relay Prime otherwise).
const MODE_SPIRE_FIVE := -4
const COL_BG := DarkRelay.VOID
const COL_BORDER := Color(0.24, 0.29, 0.4, 0.9)
const COL_DIM := Color(0.72, 0.74, 0.8)

## Set by main.gd before the screen is added.
var setup: MatchSetup = null
## Online join (set by the main menu): no team size choice, the server decides
## teams. `lobby` is the server's lobby message, `server_name` its address.
var online := false
## Single player: the two-team map picked (MatchSetup.two_team_map; "" for
## the size default). Main copies it to Game.picked_map on confirm.
var picked_map := ""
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
var _filler: Control   ## Takes the lineup's room in the bottom bar while it is hidden.
var _detail := preload("res://ui/voyager_select_detail.gd").new()
var _start := Button.new()
var _grid_scroll: ScrollContainer
var _filter := preload("res://ui/voyager_filter.gd").new()
var _grid: GridContainer
var _col: VBoxContainer
## Rows of cards the champion window shows (GRID_VISIBLE_ROWS, or 1 in a
## short window).
var _visible_rows := GRID_VISIBLE_ROWS
var _root: VBoxContainer
## The open bot Voyager picker window, if any (ui/bot_voyager_picker.gd).
var _bot_picker: Control = null
var _bg: ColorRect
## Bot picks, per team ([blue, red]) and team slot: a ChampionData (null =
## the roster's usual champion) and a MatchSetup lane choice. core/main.gd
## copies them to Game when the match starts.
var bot_champions: Array = [[], [], []]
var bot_lanes: Array = [[], [], []]
var _your_name: Label
var _your_portrait: Control
var _board := preload("res://ui/voyager_select_layout.gd").new()
var _mode_status: Label
var _back := Button.new()
var _header := preload("res://ui/voyager_select_header.gd").new()
## Jammer spots chosen for this match (index into the spots of
## data/jammer_rules.tres, -1 = none), blue then red. Set when the offline
## 5v5 Relay Prime Jammer pick ends, before `confirmed`; the match setup reads it.
var jammer_spots: Array = [-1, -1]
## The offline Jammer pick (you are your team's captain; red's bots pick at random).
var _jammer := JammerPickPanel.new()
## Tests: run the Jammer pick even before data/jammer_rules.tres exists.
var jammer_forced := false
var _jammer_on := false
var _jammer_left := 0.0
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
## Your Reactor page (core/reactor_page.gd) for the picked Voyager, always
## legal; main.gd copies it to Game.picked_reactor_page on confirm. Follows
## the page that Voyager last used (PlayerProfile), else Recommended.
var reactor_page := {}
## Its saved page slot (-1 = Recommended).
var reactor_slot := -1
## Off in tests: the Reactor reads and writes no saved pages.
var reactor_saves := true
## Voyager id picked when the screen opens ("" for the match setup's).
var marked := ""
## Matches 2 and 3 of a new player's plan (core/first_matches.gd): what the
## game sets for them stays off this screen. The link on the bottom bar ends
## the plan and brings every option back.
var _guided := false
var _all_options: LinkButton
var _reactor_tile: Button
var _reactor_panel: ReactorPanel = null
## Card under the mouse (-1 for none) and the floating card beside it.
var _hover := -1
var _hover_card: ChampionHoverCard


const CARD = preload("res://ui/voyager_select_card.gd")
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
	for i in _champions.size():
		if marked != "" and _champions[i].resource_path.get_file().get_basename() == marked:
			_selected = i
	_guided = not online and FirstMatches.hides("bots")
	if _guided:
		reactor_saves = false
	if Game.picked_team_size > 0 and setup != null:
		_team_size = clampi(Game.picked_team_size, 1, setup.max_team_size())
	if not online:
		picked_map = Game.picked_map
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
	if _guided and marked != "":
		# The rows have their heights a frame later: bring the marked card up.
		await get_tree().process_frame
		await get_tree().process_frame
		if is_inside_tree():
			_grid_scroll.ensure_control_visible(_cards[_selected])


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
	_bg = ColorRect.new()
	_bg.color = VoyagerSelectLayout.BG
	add_child(_bg)

	# Everything sits in _root, sized to the window divided by the layer's
	# scale (see _layout): header, the three-column body, the bottom bar.
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 0)
	add_child(_root)
	_root.minimum_size_changed.connect(_fit_root, CONNECT_DEFERRED)
	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 24)
	pad.add_theme_constant_override("margin_right", 24)
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", 14)
	_root.add_child(pad)
	var col := VBoxContainer.new()
	_col = col
	col.add_theme_constant_override("separation", 12)
	pad.add_child(col)

	col.add_child(_header)
	_mode_status = _header.status
	_header.mode_label.text = "Online Match on %s" % server_name if online else "Offline vs Bots"
	_mode_status.text = "Pick your Voyager. Click a bot seat to set its Voyager and lane."

	col.add_child(_board)
	_board.selection.add_child(_filter)
	_filter.changed.connect(_apply_filter)
	var row := GridContainer.new()
	row.columns = mini(GRID_COLUMNS, maxi(1, _champions.size()))
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	_grid_scroll = ScrollContainer.new()
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid_scroll.add_child(row)
	_board.selection.add_child(_grid_scroll)
	for i in _champions.size():
		var card := _make_card(i, _champions[i])
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)
		_cards.append(card)
	_grid = row
	_board.selection.add_child(_detail)
	_board.selection.add_child(_jammer)
	_jammer.hide()
	_jammer.setup(JammerPickPanel.Role.CAPTAIN, 0)
	_jammer.spot_chosen.connect(func(i: int) -> void:
		jammer_spots[0] = i
		_jammer.set_team_state(0, i, -1)
		_draw_jammer_bar())
	_jammer.confirm_requested.connect(_confirm)

	# Bottom bar: mode, spells, relics, the bond line, then Start and Back.
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", VoyagerSelectLayout.bar_style())
	_root.add_child(bar)
	var options := HBoxContainer.new()
	options.add_theme_constant_override("separation", 8)
	bar.add_child(options)
	var mode_box := HBoxContainer.new()
	mode_box.visible = not online and not _guided
	mode_box.add_theme_constant_override("separation", 8)
	options.add_child(mode_box)
	_mode_pick = _dropdown(152.0, "Team size and map")
	var max_size := setup.max_team_size() if setup != null else 1
	for n in range(1, max_size + 1):
		_mode_pick.add_item("%dv%d · %s" % [n, n, MatchSetup.map_name(n)])
		_mode_pick.set_item_metadata(_mode_pick.item_count - 1, n)
	# The single lane at 5v5 too.
	if max_size >= MatchSetup.THREE_LANE_SIZE:
		var five := MatchSetup.THREE_LANE_SIZE
		_mode_pick.add_item("%dv%d · %s" % [five, five, MatchSetup.map_title(MatchSetup.MAP_SPIRE)])
		_mode_pick.set_item_metadata(_mode_pick.item_count - 1, MODE_SPIRE_FIVE)
	# Three teams of three on the triangle map.
	_mode_pick.add_item("3v3v3 · %s" % MatchSetup.map_title(MatchSetup.MAP_DELTA))
	_mode_pick.set_item_metadata(_mode_pick.item_count - 1, MODE_DELTA)
	_mode_pick.item_selected.connect(_on_mode_pick)
	mode_box.add_child(_mode_pick)
	_enemy_cd_box = CheckBox.new()
	_enemy_cd_box.text = "Enemy Cooldowns"
	_enemy_cd_box.tooltip_text = "1v1 practice: an enemy's ability and spell cooldowns show over its head once you have seen them used."
	_enemy_cd_box.focus_mode = Control.FOCUS_NONE
	_enemy_cd_box.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_enemy_cd_box.button_pressed = show_enemy_cooldowns
	_enemy_cd_box.toggled.connect(func(on: bool) -> void: show_enemy_cooldowns = on)
	mode_box.add_child(_enemy_cd_box)
	if not online:
		var settings := ConfigFile.new()
		random_bots = Game.picked_random_bots
		if DisplayServer.get_name() != "headless":
			# Not the last match's flag: The Delta always sets that one.
			settings.load(BOT_SETUP_CONFIG)
			random_bots = settings.get_value("bots", "random_voyagers", false) == true
		_random_box = CheckBox.new()
		_random_box.focus_mode = Control.FOCUS_NONE
		_random_box.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		_random_box.text = "Random Bot Voyagers"
		_random_box.tooltip_text = "Bots play random Voyagers each match."
		_random_box.button_pressed = random_bots
		_random_box.toggled.connect(func(on: bool) -> void:
			random_bots = on
			if DisplayServer.get_name() != "headless":
				settings.set_value("bots", "random_voyagers", on)
				settings.save(BOT_SETUP_CONFIG)
			_refresh())
	# Utility spells: two of the pool, on D and F.
	_spell_picker = SpellPicker.new()
	_spell_picker.button_width = 124.0
	_spell_picker.show_suggested = false
	_spell_picker.show_heading = false
	_spell_picker.ids = spell_ids.duplicate()
	_spell_picker.changed.connect(_on_spells_changed)
	_spell_picker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	options.add_child(_spell_picker)
	# Relay gate relic loadout (5v5 only): 3 of the 8, one dropdown each.
	_relic_row = HBoxContainer.new()
	_relic_row.add_theme_constant_override("separation", 8)
	options.add_child(_relic_row)
	_relic_row.add_child(DarkRelay.label("Relics", DarkRelay.FS_BODY, VoyagerSelectLayout.DIM))
	for slot in 3:
		var rp := _dropdown(104.0, "Relic %d of your loadout" % (slot + 1))
		rp.clip_text = false  # As wide as the relic's name; see _show_lineup.
		rp.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		rp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for r in Relics.all():
			rp.add_icon_item(AbilityIcons.relic(r), r.display_name)
			var at := rp.item_count - 1
			rp.set_item_metadata(at, r.id)
			rp.get_popup().set_item_tooltip(at, "%s (%s): %s" % [r.display_name, r.champion_class, r.text_at(1)])
		rp.item_selected.connect(_on_relic_pick.bind(slot))
		_relic_row.add_child(rp)
		_relic_picks.append(rp)

	# Reactor page (every mode): the Module icon, page name and tree points;
	# click to open the Reactor panel.
	_reactor_tile = Button.new()
	_reactor_tile.name = "ReactorTile"
	_reactor_tile.focus_mode = Control.FOCUS_NONE
	_reactor_tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# As wide as its text, so every point split shows in full, and as tall
	# without a Module icon as with one.
	_reactor_tile.custom_minimum_size = Vector2(150, ICON + 12)
	_reactor_tile.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_reactor_tile.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	_reactor_tile.add_theme_constant_override("icon_max_width", ICON + 4)
	_reactor_tile.pressed.connect(open_reactor)
	options.add_child(_reactor_tile)

	_lineup = RichTextLabel.new()
	_lineup.bbcode_enabled = true
	_lineup.fit_content = true
	_lineup.scroll_active = false
	_lineup.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lineup.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# This row stays inside DESIGN_SIZE.x (1600) at 5v5 with the three longest
	# relic names. A bond lineup takes that room, so relic names clip while it shows.
	_lineup.custom_minimum_size = Vector2(90, 0)
	_lineup.add_theme_font_size_override("normal_font_size", DarkRelay.FS_SMALL)
	options.add_child(_lineup)
	_filler = Control.new()
	_filler.name = "Filler"
	_filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.add_child(_filler)
	_show_lineup(false)
	if _guided:
		_add_guide(options)

	_start.text = "Join Match  (Enter)" if online else "Start Match  (Enter)"
	_start.focus_mode = Control.FOCUS_NONE
	_start.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	VoyagerSelectLayout.style_button(_start, true)
	_start.pressed.connect(_confirm)
	options.add_child(_start)
	_back.text = "Back  (Esc)"
	_back.focus_mode = Control.FOCUS_NONE
	_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	VoyagerSelectLayout.style_button(_back, false)
	_back.pressed.connect(_back_pressed)
	options.add_child(_back)
	for b: Control in [_mode_pick, _random_box, _enemy_cd_box]:
		if b != null:
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_build_bots()
	_hover_card = ChampionHoverCard.new()
	_hover_card.hint = "Shift + scroll to see each ability"
	# Its own unscaled layer: it places itself in window pixels.
	var hover_layer := CanvasLayer.new()
	hover_layer.layer = layer + 1
	add_child(hover_layer)
	hover_layer.add_child(_hover_card)


## What the game sets for a new player, and the link to every option, before
## the Start button.
func _add_guide(options: HBoxContainer) -> void:
	var rest := DarkRelay.label(FirstMatches.set_for_you(), DarkRelay.FS_BODY, DarkRelay.TEXT_2)
	options.add_child(rest)
	options.move_child(rest, _lineup.get_index())
	var note := DarkRelay.label("✓ Set For You", DarkRelay.FS_SUB - 1, DarkRelay.GOOD)
	options.add_child(note)
	options.move_child(note, rest.get_index())
	_all_options = LinkButton.new()
	_all_options.name = "AllOptions"
	_all_options.text = "Show All Options"
	_all_options.tooltip_text = "Ends the first matches plan and opens the normal Voyager select. Settings can bring it back."
	_all_options.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	_all_options.focus_mode = Control.FOCUS_NONE
	_all_options.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_all_options.add_theme_font_size_override("font_size", 16)
	_all_options.add_theme_color_override("font_color", DarkRelay.UI_LINE)
	_all_options.pressed.connect(func() -> void:
		all_options_pressed.emit(_champions[_selected].resource_path.get_file().get_basename()))
	options.add_child(_all_options)
	_board.allies.hide()
	_board.opponents.hide()
	_reactor_tile.hide()


## Fits the screen to the window (1280x720 and up). The screen is laid out
## for DESIGN_SIZE and the layer is scaled to the window, so it always fills
## it top to bottom like the mockup; the grid gets as many card columns as
## fit (up to GRID_COLUMNS) and scrolls when there are more rows than room.
## Runs on start and whenever the window is resized.
func _layout() -> void:
	if _root == null:
		return
	var win: Vector2 = get_viewport().get_visible_rect().size
	var k := maxf(0.01, minf(win.x / DESIGN_SIZE.x, win.y / DESIGN_SIZE.y))
	scale = Vector2(k, k)
	_fit_root()
	if _grid == null or _cards.is_empty():
		return
	var gap_x: float = _grid.get_theme_constant("h_separation")
	var usable := win.x / k - 48.0 - 2.0 * VoyagerSelectLayout.SIDE_WIDTH - 40.0
	if not _board.allies.visible:
		usable += 2.0 * (VoyagerSelectLayout.SIDE_WIDTH + 20.0)
	_grid.columns = clampi(int((usable - 14.0 + gap_x) / (CARD_SIZE.x + gap_x)), 1, mini(GRID_COLUMNS, _cards.size()))
	_detail.fit_width(usable)
	if _selected < _cards.size():
		_grid_scroll.ensure_control_visible.call_deferred(_cards[_selected])


## Keeps _root exactly the window's size in layout units. Called again when
## its contents shrink, since a Control never shrinks back by itself.
func _fit_root() -> void:
	if _root == null:
		return
	_root.position = Vector2.ZERO
	_root.size = get_viewport().get_visible_rect().size / scale.x
	if _bot_picker != null:
		_bot_picker.position = Vector2.ZERO
		_bot_picker.size = _root.size
	if _reactor_panel != null:
		_reactor_panel.position = Vector2.ZERO
		_reactor_panel.size = _root.size
	# Anchors don't follow the layer's scale: size the backdrop by hand.
	_bg.position = Vector2.ZERO
	_bg.size = _root.size


## Mouse position in the layer's own (unscaled) coordinates.
func _local_mouse() -> Vector2:
	return get_viewport().get_mouse_position() / scale


func _make_card(i: int, d: ChampionData) -> PanelContainer:
	var card := preload("res://ui/voyager_select_card.gd").build(d, CARD_SIZE, CARD_PORTRAIT, true)
	card.gui_input.connect(_on_card_input.bind(i))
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
	_start.disabled = first < 0 and not _is_spire_mode()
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
	if _bot_picker != null or _reactor_panel != null:
		return
	if _spire != null:
		if event.is_action_pressed("ui_cancel"):
			_close_spire()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: Key = event.physical_keycode
	if _jammer_on and k != KEY_ESCAPE and k != KEY_ENTER and k != KEY_KP_ENTER:
		return
	if k == KEY_ESCAPE:
		_back_pressed()
	elif k == KEY_LEFT:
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
	if _jammer_on:
		_jammer_left = maxf(0.0, _jammer_left - delta)
		_header.show_time(_jammer_left, true)
		_jammer.set_time_left(_jammer_left)
		if _jammer_left <= 0.0:
			if jammer_spots[0] < 0:
				jammer_spots[0] = randi() % _jammer.spot_names.size()
			_finish_jammer()
		return
	if _spire != null:
		_header.show_time(_spire.time_left, true)
		_spire.tick(delta)
		return
	var at := -1
	var mouse := _local_mouse()
	var in_window := _bot_picker == null and _reactor_panel == null and _grid_scroll != null and _grid_scroll.get_global_rect().has_point(mouse)
	for i in _cards.size():
		if in_window and _cards[i].is_visible_in_tree() and _cards[i].get_global_rect().has_point(mouse):
			at = i
			break
	if at != _hover:
		_set_hover(at)


func _set_hover(i: int) -> void:
	var previous := _hover
	_hover = i
	for index in [previous, i]:
		if index >= 0 and index < _cards.size():
			_cards[index].add_theme_stylebox_override("panel", CARD.style(index == _selected or index == i))
	if i < 0:
		_hover_card.show_for(null, Rect2())
	else:
		var r: Rect2 = _cards[i].get_global_rect()
		_hover_card.show_for(_champions[i], Rect2(r.position * scale, r.size * scale))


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
	var r: Rect2 = _cards[_hover].get_global_rect()
	_hover_card.show_for(_champions[_hover], Rect2(r.position * scale, r.size * scale))
	get_viewport().set_input_as_handled()


## Shows or hides the note in the bottom bar (bonds, or the match being joined).
## Relic names clip while it shows, so the bar never outgrows the window.
func _show_lineup(on: bool) -> void:
	_lineup.visible = on
	_filler.visible = not on
	for rp in _relic_picks:
		rp.clip_text = on


## A compact dropdown in the screen's style (icons up to ICON pixels).
func _dropdown(width: float, tip: String) -> OptionButton:
	var b := OptionButton.new()
	b.focus_mode = Control.FOCUS_NONE
	b.fit_to_longest_item = false
	b.clip_text = true
	b.custom_minimum_size = Vector2(width, 0)
	b.tooltip_text = tip
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	b.add_theme_constant_override("icon_max_width", ICON)
	b.add_theme_constant_override("arrow_margin", DarkRelay.SP_1)
	b.get_popup().add_theme_constant_override("icon_max_width", ICON)
	b.get_popup().add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.05) if state == "hover" else Color(0, 0, 0, 0)
		sb.border_color = VoyagerSelectLayout.TITLE if state == "hover" else VoyagerSelectLayout.BORDER
		if state == "focus":
			sb.border_color = Color(0, 0, 0, 0)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(DarkRelay.R_CTL)
		sb.corner_detail = 1
		sb.content_margin_left = 8
		sb.content_margin_right = 6
		sb.content_margin_top = 5
		sb.content_margin_bottom = 5
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_color_override("font_color", VoyagerSelectLayout.SOFT)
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
	if _jammer_on:
		return
	var n := int(_mode_pick.get_item_metadata(i))
	picked_map = MatchSetup.MAP_SPIRE if n == MODE_SPIRE_FIVE else ""
	if n == MODE_DELTA:
		_set_three_teams()
	elif n == MODE_SPIRE_FIVE:
		_set_team_size(MatchSetup.THREE_LANE_SIZE)
	else:
		_set_team_size(n)


## The map this match plays: The Delta in 3v3v3, otherwise the two-team map
## for the team size and the picked map (MatchSetup.two_team_map).
func _map_id() -> String:
	return MatchSetup.MAP_DELTA if _three() else MatchSetup.two_team_map(_team_size, picked_map)


## Picks 3v3v3 for the match (kept for restarts, like the team size).
func _set_three_teams() -> void:
	if setup == null:
		return
	setup.mode = MatchSetup.Mode.THREE_TEAMS
	_team_size = MatchSetup.THREE_TEAM_SIZE
	_build_bots()
	_refresh()
	_layout()


## The team panels: your team on the left, the others stacked on the right.
## Each seat shows a round portrait; each bot seat has a Voyager dropdown
## and, on the 5v5 map, a lane dropdown (Top, Mid, Bottom or Jungle).
## "Auto" keeps the roster's Voyager (a random one on The Delta) and the map's
## usual lane.
func _build_bots() -> void:
	if _random_box != null and _random_box.get_parent() != null:
		_random_box.get_parent().remove_child(_random_box)
	for column in [_board.allies, _board.opponents]:
		for child in column.get_children():
			column.remove_child(child)
			child.queue_free()
	_bot_controls = [[], [], []]
	var lanes := _map_id() == MatchSetup.MAP_PRIME
	for team in _teams():
		var team_box := VoyagerSelectLayout.team_panel(team, "%s Team" % Game.team_name(team))
		_board.place_team(team_box.panel, team == Game.TEAM_BLUE)
		if team == Game.TEAM_BLUE and _three():
			var note := DarkRelay.label("Three teams of three. Last team standing wins.", DarkRelay.FS_SMALL, VoyagerSelectLayout.DIM)
			note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			team_box.box.add_child(note)
			team_box.box.move_child(note, 1)
		if team == Game.TEAM_BLUE and _random_box != null:
			team_box.box.add_child(_random_box)
		for slot in _team_size:
			var mine: bool = team == Game.TEAM_BLUE and slot == 0
			var st := VoyagerSelectLayout.seat(mine)
			team_box.seats.add_child(st.box)
			if mine:
				_your_portrait = st.portrait
				_your_name = st.sub
				st.name.text = "You"
				_bot_controls[team].append(null)
				continue
			st.name.text = "Bot %d" % (slot + 1)
			st.sub.hide()
			var champ_pick := _dropdown(110.0 if lanes else 150.0, "This bot's Voyager")
			champ_pick.add_theme_font_size_override("font_size", DarkRelay.FS_MICRO)
			# The button shows the name only; the list shows portraits.
			champ_pick.add_theme_constant_override("icon_max_width", 16)
			champ_pick.get_popup().add_theme_constant_override("icon_max_width", BOT_PORTRAIT)
			champ_pick.add_item("Auto")
			for d in _champions:
				champ_pick.add_icon_item(AbilityIcons.portrait(d), d.display_name)
			var cur = bot_champions[team][slot]
			champ_pick.select(_index_of(cur) + 1 if cur != null else 0)
			champ_pick.item_selected.connect(_on_bot_champion.bind(team, slot))
			# Clicking the seat's Voyager button opens the centered picker
			# window instead of the dropdown's long list.
			champ_pick.get_popup().about_to_popup.connect(_open_bot_picker.bind(champ_pick, team, slot))
			st.controls.show()
			st.controls.add_child(champ_pick)
			var lane_pick := _dropdown(92.0, "Where this bot plays")
			lane_pick.add_theme_font_size_override("font_size", DarkRelay.FS_MICRO)
			lane_pick.visible = lanes
			var choices := _lane_choices(team)
			var keys: Array = choices.keys()
			for i in keys.size():
				lane_pick.add_item("Lane: " + choices[keys[i]] if keys[i] == MatchSetup.LANE_AUTO else choices[keys[i]])
				lane_pick.set_item_metadata(i, keys[i])
				if keys[i] == bot_lanes[team][slot]:
					lane_pick.select(i)
			lane_pick.item_selected.connect(_on_bot_lane.bind(lane_pick, team, slot))
			st.controls.add_child(lane_pick)
			# Name and dropdowns share the column right of the portrait; with a
			# lane picker too, the dropdowns take the seat's full width below.
			if lanes:
				var col: Control = st.controls.get_parent()
				col.remove_child(st.controls)
				var wide := VBoxContainer.new()
				wide.add_theme_constant_override("separation", 6)
				var row: Control = st.box.get_child(0)
				st.box.remove_child(row)
				st.box.add_child(wide)
				wide.add_child(row)
				wide.add_child(st.controls)
			_bot_controls[team].append({"champ": champ_pick, "lane": lane_pick, "portrait": st.portrait,
				"name": st.name, "slot": slot})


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


## Opens the bot Voyager picker for `team`'s seat `slot` in the middle of
## the screen (the dropdown's own list is closed right away). The OptionButton
## stays the seat's record of its pick, so picking selects an item on it.
func _open_bot_picker(button: OptionButton, team: int, slot: int) -> void:
	button.get_popup().hide.call_deferred()
	if _bot_picker != null or _all_random():
		return
	var taken := []
	for d in _champions:
		taken.append(_taken_elsewhere(d, team, slot))
	var cur = bot_champions[team][slot]
	# Item 0 holds the Auto Voyager's name (see _sync_bot_controls).
	var auto_name := str(button.get_item_metadata(0)) if button.get_item_metadata(0) != null else ""
	var picker := BotVoyagerPicker.new()
	_bot_picker = picker
	add_child(picker)
	picker.setup("Pick A Voyager For %s Bot %d" % [Game.team_name(team), slot + 1], _champions, taken, _index_of(cur) if cur != null else -1, auto_name)
	_fit_root()
	_set_hover(-1)
	picker.chosen.connect(func(index: int) -> void:
		_close_bot_picker()
		button.select(index + 1)
		button.item_selected.emit(index + 1))
	picker.cancelled.connect(_close_bot_picker)


func _close_bot_picker() -> void:
	if _bot_picker != null:
		_bot_picker.queue_free()
		_bot_picker = null


func _on_bot_lane(index: int, button: OptionButton, team: int, slot: int) -> void:
	bot_lanes[team][slot] = button.get_item_metadata(index)
	_refresh()


## True when the match setup plays 3v3v3.
func _three() -> bool:
	return setup != null and setup.mode == MatchSetup.Mode.THREE_TEAMS and not online


## True when "Random Bot Voyagers" fills every bot seat. The Delta has no such
## box: each seat there is random until you pick its Voyager.
func _all_random() -> bool:
	return random_bots and not _three()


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


func _is_spire_mode() -> bool:
	return not online and _map_id() == MatchSetup.MAP_SPIRE


func _confirm() -> void:
	if _jammer_on:
		if jammer_spots[0] >= 0:
			_finish_jammer()
		return
	if _jammer_applies() and not _champions.is_empty() and _cards[_selected].visible:
		_open_jammer()
		return
	if _is_spire_mode():
		if _spire == null:
			_open_spire()
		return
	if _champions.is_empty() or not _cards[_selected].visible:
		return
	Game.picked_spire_lineup = []
	confirmed.emit(_champions[_selected], _team_size)


## The Jammer pick runs before an offline 5v5 match on Relay Prime, once the
## Jammer objective exists (its rules, data/jammer_rules.tres).
func _jammer_applies() -> bool:
	return not online and not FirstMatches.hides("jammer") and _team_size == 5 and _map_id() == MatchSetup.MAP_PRIME \
		and (jammer_forced or ResourceLoader.exists(JammerPickPanel.RULES_PATH))


func _lock_jammer_setup(locked: bool) -> void:
	_mode_pick.disabled = locked
	_random_box.disabled = locked
	for team in _bot_controls:
		for bot in team:
			if bot != null:
				bot.champ.disabled = locked or _all_random()
				bot.lane.disabled = locked


func _open_jammer() -> void:
	_jammer_on = true
	_lock_jammer_setup(true)
	_jammer_left = _jammer.pick_seconds
	jammer_spots = [-1, randi() % _jammer.spot_names.size()]
	_jammer.set_placed(false)
	_jammer.set_team_state(0, -1, -1)
	for c: Control in [_filter, _grid_scroll, _detail]:
		c.hide()
	_jammer.show()
	_hover_card.show_for(null, Rect2())
	_draw_jammer_bar()


func _close_jammer() -> void:
	_jammer_on = false
	_jammer.hide()
	_lock_jammer_setup(false)
	for c: Control in [_filter, _grid_scroll, _detail]:
		c.show()
	_header.show_time(0.0, false)
	_refresh()


func _finish_jammer() -> void:
	_jammer_on = false
	_jammer.set_placed(true)
	_header.show_time(0.0, false)
	Game.picked_spire_lineup = []
	confirmed.emit(_champions[_selected], _team_size)


func _draw_jammer_bar() -> void:
	var spot: int = jammer_spots[0]
	_header.title.text = "Voyager Select  ·  Place Your Jammer"
	_mode_status.text = "Pick a spot on your half, then press Place Jammer  (Enter)"
	_start.disabled = spot < 0
	# Same width as Start Match, so the bottom bar keeps its layout.
	_start.text = "Place Jammer  (Enter)"
	_back.text = "Back  (Esc)"


func _back_pressed() -> void:
	if _jammer_on:
		_close_jammer()
	elif _spire != null:
		_close_spire()
	else:
		LeavePrompt.go_to_menu(get_tree())


func _open_spire() -> void:
	_spire = SpireDraft.new()
	var solo_rules: DraftRules = preload("res://data/draft_rules.tres").duplicate()
	solo_rules.final_time = 0.0
	_spire.setup(solo_rules, 2, _team_size, _champions)
	_spire.set_human(0, 0, true)
	_set_hover(-1)
	for child in _board.selection.get_children():
		child.hide()
	_mode_pick.disabled = true
	_start.hide()
	_show_lineup(false)
	_board.allies.show()
	_board.opponents.show()
	_spire_panel = SpirePanel.new()
	_board.selection.add_child(_spire_panel)
	_spire_panel.chosen.connect(func(path: String): _spire.lock(0, 0, load(path)))
	_spire.changed.connect(_display_spire)
	_spire.finished.connect(func():
		var picks := _spire.picks()
		Game.picked_spire_lineup = picks.duplicate(true)
		var chosen: ChampionData = picks[0][0]
		if not _spells_custom:
			spell_ids = Spells.default_ids(chosen.champion_class)
		_sync_reactor(chosen)
		confirmed.emit(chosen, _team_size))
	# Keep the hidden toggle on the select screen while the draft replaces
	# the team panels. Cancel reuses it and completing the draft frees it.
	_random_box.reparent(self, false)
	_spire.start()


func _display_spire() -> void:
	var state := _spire.state_for_seat(0, 0)
	var picked: ChampionData = _spire.seats[0][0].pick
	_reactor_tile.disabled = picked == null
	if picked != null:
		_sync_reactor(picked)
	_spire_panel.display(state, 0, 0)
	_mode_status.text = "Confirm your Voyager from the team pool" if state.shared else "Choose from your three Voyagers"
	_header.mode_label.text = "The Spire · Team pool" if state.shared else "The Spire · Personal pools"
	for t in state.teams.size():
		var column := _board.allies if t == 0 else _board.opponents
		for old in column.get_children():
			column.remove_child(old)
			old.queue_free()
		var team_box := VoyagerSelectLayout.team_panel(t, "%s Team" % Game.team_name(t))
		column.add_child(team_box.panel)
		for index in state.teams[t].size():
			var seat: Dictionary = state.teams[t][index]
			var mine: bool = t == 0 and index == 0
			var st := VoyagerSelectLayout.seat(mine)
			team_box.seats.add_child(st.box)
			var pick := str(seat.get("pick", ""))
			st.portrait.voyager = load(pick) if pick != "" else null
			st.name.text = "You" if mine else "Bot"
			st.sub.text = st.portrait.voyager.display_name if st.portrait.voyager != null else ("Choosing from 3" if mine else "Choosing")


func _close_spire() -> void:
	_spire = null
	_reactor_tile.disabled = false
	_spire_panel.queue_free()
	_spire_panel = null
	_header.show_time(0, false)
	_mode_pick.disabled = false
	_start.show()
	_header.mode_label.text = "Offline vs Bots"
	for child in _board.selection.get_children():
		if not child.is_queued_for_deletion():
			child.show()
	_build_bots()
	_refresh()
	_layout.call_deferred()


func _refresh() -> void:
	for i in _cards.size():
		_cards[i].add_theme_stylebox_override("panel", CARD.style(i == _selected or i == _hover))
	var map_id := _map_id()
	_header.title.text = "Voyager Select  ·  %s  ·  %s" % [MatchSetup.size_label(_team_size, map_id), MatchSetup.map_title(map_id)]
	if _mode_pick != null:
		var want := MODE_DELTA if _three() else _team_size
		if not _three() and _team_size == MatchSetup.THREE_LANE_SIZE and map_id == MatchSetup.MAP_SPIRE:
			want = MODE_SPIRE_FIVE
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
	_relic_row.visible = _map_id() == MatchSetup.MAP_PRIME and not online and not FirstMatches.hides("relics")
	_spell_picker.visible = not FirstMatches.hides("spells")
	_sync_relic_picks()
	_sync_reactor(pick)
	_detail.display(pick)
	if is_instance_valid(_your_portrait):
		_your_portrait.set("voyager", pick)
		_your_name.text = "%s · %s" % [pick.display_name, pick.champion_class]
	if online:
		var humans: Array = lobby.get("humans", [0, 0])
		_lineup.text = "[center]%dv%d on %s: %d %s, %d %s. You join the smaller team.[/center]" % [
			lobby.get("team_size", 0), lobby.get("team_size", 0), MatchSetup.map_name(int(lobby.get("team_size", 0)), str(lobby.get("map", ""))), humans[0], Game.side_name(0).to_lower(), humans[1], Game.side_name(1).to_lower()]
		_show_lineup(true)
		return
	if _jammer_on:
		_draw_jammer_bar()
		return
	var spire_mode := _is_spire_mode()
	_start.disabled = not spire_mode and _filter.empty.visible
	_board.allies.visible = not spire_mode and not _guided
	_board.opponents.visible = not spire_mode and not _guided
	_random_box.visible = not spire_mode and not _three()
	_start.text = "Open Spire Draft  (Enter)" if spire_mode else "Start Match  (Enter)"
	_mode_status.text = "Pick a mode, then open the Spire draft." if spire_mode else ("Pick your Voyager. Click a bot seat to set its Voyager." if _map_id() != MatchSetup.MAP_PRIME else "Pick your Voyager. Click a bot seat to set its Voyager and lane.")
	if _three():
		_mode_status.text = "Pick your Voyager. Bots play random Voyagers unless you click a seat and pick one."
	_header.mode_label.text = "Offline vs Bots · Three teams" if _three() else "Offline vs Bots"
	if _guided:
		_header.title.text = "Match %d Of %d  ·  5v5  ·  %s" % [FirstMatches.current, FirstMatches.LAST, MatchSetup.map_title(map_id)]
		_mode_status.text = "Pick any Voyager. The rest is set for you."
		if marked != "" and pick.resource_path.get_file().get_basename() == marked:
			_mode_status.text = "%s is marked from last time. Pick any Voyager you like." % pick.display_name
	if spire_mode:
		_lineup.text = "[center]Choose your Voyager in the Spire draft.[/center]"
		_show_lineup(true)
		return
	# Your champion can't also be a bot (on any team): such a bot pick goes back to Auto.
	for t in bot_champions.size():
		for i in bot_champions[t].size():
			var d = bot_champions[t][i]
			if d != null and (d == pick or d.resource_path == pick.resource_path):
				bot_champions[t][i] = null
	# Each champion once per match: the same resolution main.gd spawns.
	# On The Delta only your picks are known; null seats are random.
	var lineups := bot_champions.map(func(row): return row.slice(0, _team_size)) if _three() \
		else setup.match_lineups(_teams(), pick, _team_size, bot_champions, _champions)
	if _three():
		lineups[Game.TEAM_BLUE][0] = pick
	var blue: Array = lineups[Game.TEAM_BLUE]
	var red: Array = lineups[Game.TEAM_RED]
	_sync_bot_controls(Game.TEAM_BLUE, blue)
	_sync_bot_controls(Game.TEAM_RED, red)
	if _three():
		_sync_bot_controls(Game.TEAM_GREEN, lineups[Game.TEAM_GREEN])
	var assigned := {}
	if not _all_random():
		for team in _teams():
			for chosen in bot_champions[team].slice(0, _team_size):
				if chosen != null:
					assigned[chosen.resource_path] = true
	for i in _cards.size():
		var taken := assigned.has(_champions[i].resource_path)
		_cards[i].modulate.a = 0.35 if taken else 1.0
		var last: bool = _guided and marked != "" and _champions[i].resource_path.get_file().get_basename() == marked
		CARD.set_tag(_cards[i], _champions[i].champion_class + (" · Taken" if taken else (" · Last Played" if last else "")))
	var opponents := red.duplicate()
	if _three():
		opponents.append_array(lineups[Game.TEAM_GREEN])
	var bonds := PackedStringArray()
	var names := PackedStringArray()
	for syn in Synergies.bonds_for(blue, opponents):
		names.append(syn.display_name)
		var members: String = syn.faction if syn.trigger == "squad" else "%s + %s" % [syn.champion_a.display_name, syn.champion_b.display_name]
		bonds.append("%s (%s)" % [syn.display_name, members])
	_show_lineup(not _all_random() and not bonds.is_empty() and not _guided)
	_lineup.text = "[center][color=#%s]Bonded: %s[/color][/center]" % [DarkRelay.GOLD.to_html(false), ", ".join(names)]
	_lineup.tooltip_text = "Bonded: " + ", ".join(bonds)


## Loads the Reactor page `pick` last used (Recommended if none or if it no
## longer fits the rules) and shows it on the Reactor tile.
func _sync_reactor(pick: ChampionData) -> void:
	if _reactor_tile == null or pick == null:
		return
	reactor_slot = -1
	reactor_page = ReactorPage.recommended(pick.champion_class)
	var name := "Recommended"
	if reactor_saves:
		var pages := PlayerProfile.reactor_pages()
		var s := PlayerProfile.reactor_page_for(ReactorPanel.voyager_id(pick))
		if s >= 0 and s < pages.size() and ReactorPage.problem(pages[s].get("page", {}), pick) == "":
			reactor_slot = s
			reactor_page = ReactorPage.normalized(pages[s].get("page", {}))
			name = String(pages[s].get("name", "Page %d" % (s + 1)))
	_show_reactor_tile(name)


func _show_reactor_tile(page_name: String) -> void:
	var m := ReactorPage.rules().find(String(reactor_page.get("module", "")))
	_reactor_tile.icon = AbilityIcons.reactor(m) if m != null else null
	var trees := PackedStringArray()
	for t in ReactorPageRules.TREES:
		trees.append(str(ReactorPage.tree_points(reactor_page, t)))
	_reactor_tile.text = "Reactor  %s" % "/".join(trees)
	_reactor_tile.tooltip_text = "Reactor: %s\n%s\nWeapons / Hull / Systems points. Click to edit." % [page_name, ReactorPage.summary(reactor_page)]


## Opens the Reactor panel for the picked Voyager.
func open_reactor() -> void:
	if _reactor_panel != null or _champions.is_empty() or _reactor_tile.disabled:
		return
	_set_hover(-1)
	var panel := ReactorPanel.new()
	panel.name = "ReactorPanel"
	panel.voyager = _spire.seats[0][0].pick if _spire != null else _champions[_selected]
	panel.save_enabled = reactor_saves
	if not reactor_saves:
		panel.slot = -1
	panel.changed.connect(_on_reactor_changed)
	panel.done.connect(func(_p: Dictionary, _s: int) -> void:
		_reactor_panel = null)
	_reactor_panel = panel
	add_child(panel)
	_fit_root()


func _on_reactor_changed(page: Dictionary, slot: int) -> void:
	reactor_page = page.duplicate(true)
	reactor_slot = slot
	var name := "Recommended"
	if _reactor_panel != null and slot >= 0 and slot < _reactor_panel.pages.size():
		name = String(_reactor_panel.pages[slot].get("name", "Page %d" % (slot + 1)))
	_show_reactor_tile(name)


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
		rp.icon = null  # Closed: just the colored name, as in the mockup.
		var col: Color = all_relics[at].color if at >= 0 else COL_DIM
		rp.add_theme_color_override("font_color", col)
		rp.add_theme_color_override("font_hover_color", col.lightened(0.2))
		rp.add_theme_color_override("font_pressed_color", col.lightened(0.2))
		rp.tooltip_text = rp.get_popup().get_item_tooltip(at) if at >= 0 else "Relic %d" % (slot + 1)


## Shows each bot slot's resolved champion (the seat title says "Auto" when left on Auto).
## Champions you or another bot slot (either team) picked are grayed out and
## marked "(taken)", since each champion plays once per match.
func _sync_bot_controls(team: int, list: Array) -> void:
	for slot in mini(_bot_controls[team].size(), list.size()):
		var c = _bot_controls[team][slot]
		if c == null:
			continue
		c.portrait.voyager = null if _all_random() else list[slot]
		var b: OptionButton = c["champ"]
		b.disabled = _all_random()
		if _all_random():
			c.name.text = "Bot %d" % (c.slot + 1)
			b.set_item_text(0, "Random")
			b.set_item_icon(0, null)
			b.select(0)
			continue
		# The button is narrow, so it shows the name alone ("Auto: Lum" was cut
		# off) and the seat title says whether the bot is on Auto.
		var auto_name: String = list[slot].display_name if list[slot] != null else "Random"
		b.set_item_text(0, auto_name)
		b.set_item_metadata(0, auto_name)
		b.set_item_icon(0, AbilityIcons.portrait(list[slot]) if list[slot] != null else null)
		var on_auto = bot_champions[team][slot] == null
		c.name.text = "Bot %d%s" % [c.slot + 1, "  ·  Auto" if on_auto else ""]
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
