class_name Hud
extends CanvasLayer
## On-screen info. Builds and lays out the HUD pieces: the top bar (clock,
## kills, towers), your champion panel (level, abilities, health, mana, gold,
## stats), the item bar, the minimap, the kill feed, the Tab scoreboard, the
## recall bar, the talent picker, the respawn timer, the shop window, the
## post-game screen (stats and MVP, ui/post_game_screen.gd) and a controls
## reminder, and the playtest note box (F3). It also keeps the mouse inside
## the game window during the match. Every piece only reads game state.

## A team buff row was clicked (5v5); main.gd passes it to the controller.
signal team_buff_pressed(index)
## Right-click (or right-drag) on the minimap: move to world point `p`.
signal minimap_move(p, fresh)

var _mouse_retired := false
var champ = null
## Set by net/client_world.gd in an online match: the server restarts the
## match itself, so the R and F1 hints change.
var online := false
var lesson_match := false  ## Stays true when the lesson opens up to normal play.

var _top: TopBar
## Settings > Camera: ally portraits (above the minimap or on a screen edge), edge arrows.
var _portraits: AllyPortraits
var _arrows: OffscreenArrows
var _panel: ChampionPanel
var _console: MatchConsole
## Ground preview of the ability whose icon is hovered (see ChampionPanel.hovered_ability).
var _range_preview: AbilityRangePreview = null
var _minimap: Minimap
var _feed: KillFeed
## Multikills and team wipes, over the feed (see _place_feed).
var _kill_banner := KillBanner.new()
var _bond_banner := Label.new()
var _bond_timer := Timer.new()
## The utility quest item the player held last frame (to announce its reward).
var _quest_item: ItemData = null
var _scores: Scoreboard
var _respawn: Label
## What killed you, while dead (ui/death_recap_panel.gd).
var _death_recap := DeathRecapPanel.new()
## Pair synergies of the player's champion: lit while active.
var _bonds: BondBar
var _combo_flashes := {}
## Combo hits seen so far per bond name, to call out new ones.
var _bond_fires := {}
var _post_game: PostGameScreen
## The match ending while it plays, and the last notice that came meanwhile.
var _ending: MatchEnding
var _ending_notice := []
var _surrender_notice := []
var _objective_status := Label.new()
## Seconds the G prompt shows after your team stores a Signal Cell.
const SIGNAL_HINT_SECONDS := 10.0
var _signals_seen := 0
var _signal_hint_until := 0.0
var _recall: ProgressBar
var _help_scroll := ScrollContainer.new()
var _controls_top := HELP_TOP
## What the box holds: the Basics reminder text, or the full controls list.
var _help_box := VBoxContainer.new()
var _help: Label
var _controls_card := ControlsCard.new()
var _items: InventoryBar
var _shop: ShopPanel
## Buy Next button and the quick-buy queue, over the item grid.
var _quick_buy: QuickBuyBar
var _talents: TalentPicker
var _stat_points: StatPointPicker
## 5v5: team buff strip (F5..F8) on the left edge.
var _buffs: TeamBuffBar
var _ordnance_enabled := false
var _river_current: Label
## 5v5: the relic pick window (your relic itself sits in the item grid's
## relic slot, ui/inventory_bar.gd).
var _relic_picker: RelicPicker
static var _playtest_notice_shown := false
var _basics_tween: Tween
var _help_expanded := false
var _defer_controls := false
var _respawn_stack_active := false
var _placing_relic := false
## True while the Tab scoreboard or the post-game screen covers the middle of
## the screen: the controls reminder and the left side panels hide meanwhile.
var _overlay_open := false
## Keybinds.version the controls reminder was written for.
var _help_keys_version := -1
## The ping wheel (ui/ping_wheel.gd), opened by the player controller.
var _ping_wheel: PingWheel
## Objective respawn timers (ui/objective_timers_panel.gd), top left.
var _objectives: ObjectiveTimersPanel
## The playtest note box (F3, ui/playtest_note.gd), lower middle.
var _note: PlaytestNote
## Text chat (Enter / Shift+Enter, ui/chat_box.gd), bottom left.
var _chat: ChatBox
## Time.get_ticks_msec() of the last note sent (-1: none yet).
var _last_note_ms := -1
## Top-right buttons that replace the old F-key hints: Send Note (DEV
## builds), Controls (shows or hides the controls list) and Menu (Settings,
## Leave Match, Pause...). The keys still work and can be rebound.
var _corner: HBoxContainer
var _note_button: Button
var _controls_button: Button
var _menu_button: Button

## Width of the controls reminder box (top right). Long lines wrap inside it,
## only between hints, never in the middle of one.
const HELP_WIDTH := 430.0
## Space between the box's edge and its text.
const HELP_PAD := 12.0
## Longest hint, in letters, that stays on one line of the Controls list.
const HINT_WHOLE_MAX := 52
## Top of the controls reminder box, under the corner buttons.
const HELP_TOP := 46.0
## Remembers whether the controls reminder is open (F2) between matches.
const HUD_CONFIG := "user://hud.cfg"
const FEED_HEIGHT := 170.0
## The shop's height when the window has room for it (see _fit_shop).
const SHOP_MIN_HEIGHT := 528.0
## The shortest the shop gets on a small window.
const SHOP_FLOOR_HEIGHT := 440.0
## Size the player dragged the shop to (catalog columns, height in pixels),
## kept in HUD_CONFIG between matches. 0 = the default layout.
var _shop_cols := 0
var _shop_height := 0.0
const FEED_WIDTH := 404.0
## Room the chat box gets (log, quick chat buttons and the text line).
const CHAT_HEIGHT := 280.0
## Narrowest the announcements get to stay clear of the controls reminder.
const FEED_MIN_WIDTH := 320.0
## Width of the announcements right under the score bar, where the longest
## objective line fits on one row.
const FEED_WIDE := 620.0
## Where the middle of the announcements sits when the window is too narrow for
## them under the score bar, as a share of its height from the top.
const FEED_CENTER_Y := 0.3
## A card right under the score bar (the tutorial's lesson): the announcements
## go below it. Whoever sets it calls _place_feed when it changes size.
var top_card: Control
## Talent and stat pickers sit above the item grid (bottom left).
const PICKER_BOTTOM := MatchConsole.BODY.y + 9.0
## Space between the bond chips and the console under them.
const BOND_GAP := 6.0
## The open shop ends above the item grid and the Quick Buy bar on top of it:
## the bar hides when the shop touches it.
const SHOP_BOTTOM := MatchConsole.BODY.y + 4.0 + QuickBuyBar.HEIGHT + 2.0


func _ready() -> void:
	_top = TopBar.new()
	add_child(_top)
	var bar := TopBar.bar_size()
	var half_w := bar.x / 2.0
	_anchor(_top, 0.5, 0.0, 0.5, 0.0, -half_w, 0, half_w, bar.y)
	# Settings > Camera extras: ally portraits (placed by _place_portraits; hold
	# one to look at that ally) and edge arrows to allies in trouble.
	_arrows = OffscreenArrows.new()
	add_child(_arrows)
	_portraits = AllyPortraits.new()
	add_child(_portraits)
	Display.portrait_place_changed.connect(func(_p: String) -> void:
		_place_minimap()
		_place_feed())

	# The metal under the panel, the items and the minimap; _place_minimap
	# places all four.
	_console = MatchConsole.new()
	add_child(_console)
	_panel = ChampionPanel.new()
	_panel.champ = champ
	add_child(_panel)

	# Talent choice, bottom left (clear of the panel at 1280 x 720). Both
	# pickers grow up from their bottom edge to fit their cards.
	_talents = TalentPicker.new()
	_talents.champ = champ
	add_child(_talents)
	_anchor(_talents, 0.0, 1.0, 0.0, 1.0, 16, -PICKER_BOTTOM, 16 + TalentPicker.WIDTH, -PICKER_BOTTOM)
	# Leftover skill points buy stats, in the same spot (never both at once).
	_stat_points = StatPointPicker.new()
	_stat_points.champ = champ
	add_child(_stat_points)
	for picker: Control in [_talents, _stat_points]:
		picker.resized.connect(_fit_choices.bind(picker))
	_anchor(_stat_points, 0.0, 1.0, 0.0, 1.0, 16, -PICKER_BOTTOM, 16 + TalentPicker.WIDTH, -PICKER_BOTTOM)

	# Items: a 3 x 2 grid (plus the ward slot) in the console, left of the stats.
	_items = InventoryBar.new()
	_items.champ = champ
	add_child(_items)

	_recall = ProgressBar.new()
	_recall.max_value = Champion.recall_time()
	_recall.show_percentage = false
	_recall.visible = false
	add_child(_recall)
	add_child(_objective_status)
	_objective_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_objective_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anchor(_objective_status, 0.5, 1.0, 0.5, 1.0, -245, -252, 245, -226)
	_anchor(_recall, 0.5, 1.0, 0.5, 1.0, -150, -226, 150, -208)

	_minimap = Minimap.new()
	_minimap.champ = champ
	add_child(_minimap)
	_minimap.move_ordered.connect(func(p, fresh): minimap_move.emit(p, fresh))
	_minimap.draw_refused.connect(func(why: String): notice(why, Color(1.0, 0.8, 0.6)))
	_place_minimap()
	Display.minimap_layout_changed.connect(_on_minimap_layout_changed)
	get_viewport().size_changed.connect(_on_minimap_layout_changed)

	_bond_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bond_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bond_banner.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_bond_banner.add_theme_font_size_override("font_size", DarkRelay.FS_SUB)
	_bond_banner.add_theme_constant_override("outline_size", 5)
	_bond_banner.hide()
	add_child(_bond_banner)
	_bond_timer.one_shot = true
	_bond_timer.wait_time = 1.5
	add_child(_bond_timer)
	_bond_timer.timeout.connect(func():
		_bond_banner.hide()
		_place_feed())
	Game.bond_callout.connect(_on_bond_callout)
	add_child(KillFlash.new())
	_feed = KillFeed.new()
	add_child(_feed)
	add_child(_kill_banner)
	_kill_banner.changed.connect(_place_feed)
	_kill_banner.unplaced.connect(func(text: String, team: int) -> void:
		_place_feed()
		_feed.add_line(text, Game.team_color(team).lightened(0.2), true))
	_place_feed()
	_connect_team_systems()
	# Objective respawn timers, top left (above the 5v5 team buff strip).
	_objectives = ObjectiveTimersPanel.new()
	_objectives.champ = champ
	add_child(_objectives)
	_anchor(_objectives, 0.0, 0.0, 0.0, 0.0, 16, 8, 16 + ObjectiveTimersPanel.WIDTH, 144)
	if Game.map_info.has("koi"):
		_river_current = Label.new()
		_river_current.text = "≋  River Current   +30% Move Speed"
		_river_current.modulate = Color("cdb4ff")
		_river_current.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_river_current.visible = false
		add_child(_river_current)
		_anchor(_river_current, 0.5, 1.0, 0.5, 1.0, -160, -153, 160, -127)
	# Reserve the full bar height even if the window starts small and grows.
	var bond_bottom := -ChampionPanel.PANEL_SIZE.y - BOND_GAP
	var bond_top := bond_bottom - BondBar.BondChip.H
	# Online the server runs the team systems on every map but The Spire.
	if Game.team_systems != null or (online and Game.map_id != MatchSetup.MAP_SPIRE):
		_buffs = TeamBuffBar.new()
		_buffs.champ = champ
		add_child(_buffs)
		_anchor(_buffs, 0.0, 0.0, 0.0, 0.0, 16, 150, 16 + TeamBuffBar.SIZE.x, 150 + TeamBuffBar.SIZE.y)
		_buffs.pressed.connect(func(i): team_buff_pressed.emit(i))
		_buffs.visibility_changed.connect(_place_feed)
		_talents.visibility_changed.connect(_sync_ordnance)
		_stat_points.visibility_changed.connect(_sync_ordnance)
		_relic_picker = RelicPicker.new()
		_relic_picker.champ = champ
		_relic_picker.visibility_changed.connect(_place_feed)
		add_child(_relic_picker)
		_relic_picker.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_relic_picker.resized.connect(_place_feed)
		var picker_bottom := bond_top
		_anchor(_relic_picker, 0.5, 1.0, 0.5, 1.0, -RelicPicker.SIZE.x / 2.0, picker_bottom - RelicPicker.SIZE.y, RelicPicker.SIZE.x / 2.0, picker_bottom)
	_bonds = BondBar.new()
	add_child(_bonds)
	# Directly over the ability bar (the Voyager panel), with a small gap.
	_anchor(_bonds, 0.5, 1.0, 0.5, 1.0, -400, bond_top, 400, bond_bottom)

	_respawn = _label(Vector2.ZERO, 40)
	_respawn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_respawn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_respawn.add_theme_constant_override("line_spacing", 0)
	_respawn.add_theme_color_override("font_color", Color(1.0, 0.75, 0.7))
	_anchor(_respawn, 0.5, 0.5, 0.5, 0.5, -300, -160, 300, -100)
	_respawn.visible = false
	_respawn.visibility_changed.connect(_place_feed)
	add_child(_death_recap)
	_items.slot_left_clicked.connect(_on_slot_left_clicked)
	_items.slot_right_clicked.connect(_on_slot_right_clicked)
	_items.slot_sell_pressed.connect(_on_slot_sell_pressed)
	_items.slot_dropped.connect(_on_slot_dropped)

	_scores = Scoreboard.new()
	_scores.champ = champ
	_scores.visible = false
	Reports.sent.clear()
	tree_exiting.connect(Social.close_report)
	add_child(_scores)
	_anchor(_scores, 0.5, 0.5, 0.5, 0.5, -Scoreboard.WIDTH / 2.0, -100, Scoreboard.WIDTH / 2.0, 100)

	# Controls reminder, top right. It wraps inside a fixed-width box so it
	# never runs off the screen as keys are added, and F2 folds it to one line.
	_help = _label(Vector2.ZERO, 13)
	_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_help_scroll)
	_help_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_help_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help_scroll.add_child(_help_box)
	_help.reparent(_help_box)
	_help_box.add_child(_controls_card)
	_help_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_help_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	# A dark panel keeps the list readable over the map, and its margin keeps
	# the text clear of the scroll bar.
	var help_box := DarkRelay.panel_style(DarkRelay.HULL_EDGE, 1, DarkRelay.R_CTL)
	help_box.content_margin_left = HELP_PAD
	help_box.content_margin_right = HELP_PAD
	help_box.content_margin_top = 6
	help_box.content_margin_bottom = 10
	_help_scroll.add_theme_stylebox_override("panel", help_box)
	_anchor(_help_scroll, 1.0, 0.0, 1.0, 0.0, -16 - HELP_WIDTH, HELP_TOP, -16, HELP_TOP)
	_help_box.visibility_changed.connect(_sync_help_box)
	_build_corner_buttons()
	_place_top_corners()
	get_viewport().size_changed.connect(_place_top_corners)
	_help_box.minimum_size_changed.connect(_place_feed)
	_help_scroll.visibility_changed.connect(_place_feed)
	get_viewport().size_changed.connect(_place_feed)
	if FirstMatches.current != 1:
		_load_help_state()
	else:
		# The Next Step card stands in for the Basics reminder.
		_set_help_expanded(false)
	# Settings > Camera: the alert key hint shows only while that option is on.
	Display.camera_option_changed.connect(_on_camera_option_changed)

	# Added last so it draws over everything else.
	_shop = ShopPanel.new()
	_shop.champ = champ
	_shop.visible = false
	add_child(_shop)
	# Down to just above the item bar; _fit_shop keeps it under the score bar.
	_anchor(_shop, 1.0, 0.0, 1.0, 1.0, -16 - ShopPanel.width_for(3), 48, -16, -SHOP_BOTTOM)
	_shop.custom_minimum_size = Vector2(0, SHOP_MIN_HEIGHT)
	# The controls reminder sits under the shop; hide it while the shop is open.
	_shop.visibility_changed.connect(_refresh_side_panels)
	_shop.resize_dragged.connect(_on_shop_resize_dragged)
	_load_shop_size()
	_quick_buy = QuickBuyBar.new()
	_quick_buy.shop = _shop
	_quick_buy.recap = _death_recap
	# The talent and stat pickers sit in the same spot: the strip waits for them.
	_quick_buy.blockers = [_talents, _stat_points, _relic_picker]
	add_child(_quick_buy)
	# Right over the item grid, as wide as it: pins on top, Buy Next under them.
	get_viewport().size_changed.connect(_fit_shop)
	_fit_shop()
	if FirstMatches.current > 0 and Game.practice == null and not online:
		_refresh_side_panels()
		var guide := FirstMatchGuide.new()
		guide.hud = self
		guide.champ = champ
		add_child(guide)

	# Ping wheel over everything; team pings go in the feed.
	_ping_wheel = PingWheel.new()
	add_child(_ping_wheel)
	Pings.ensure().shown.connect(_on_ping_shown)
	Pings.ensure().announced.connect(func(sender: String, text: String):
		notice(SmartPings.feed_text(sender, text), SmartPings.COLOR))

	# Text chat, bottom left above the quick-buy strip. Before the note box so
	# the note still gets the keyboard first while it is open.
	_chat = ChatBox.new()
	_chat.my_name = _my_chat_name()
	add_child(_chat)
	var chat_bottom := -MatchConsole.BODY.y - 12.0 - QuickBuyBar.HEIGHT
	_anchor(_chat, 0.0, 1.0, 0.0, 1.0, 16, chat_bottom - CHAT_HEIGHT, 16 + ChatBox.WIDTH, chat_bottom)
	_chat.send.connect(_on_chat_send)

	# Playtest note box (F3), lower middle above the item bar. Added last so
	# it gets the keyboard before the rest of the HUD while it is open.
	_note = PlaytestNote.new()
	add_child(_note)
	var nw := PlaytestNote.WIDTH / 2.0
	_anchor(_note, 0.5, 1.0, 0.5, 1.0, -nw, -330, nw, -230)
	_note.visibility_changed.connect(_refresh_side_panels)
	_note.submitted.connect(_on_note_submitted)

	Game.match_ended.connect(_on_match_ended)
	_confine_mouse(get_window().has_focus())
	add_child(MouseFence.new())
	# Name the map in the feed as the match starts.
	(func() -> void:
		notice("Welcome to %s" % Game.map_name(), DarkRelay.UI_LINE)
		if BuildChannel.is_dev() and not _playtest_notice_shown:
			_playtest_notice_shown = true
			notice("Playtest: click Send Note (top right) to send a note with a screenshot", DarkRelay.TEXT_2)).call_deferred()


## Keeps the cursor inside the game window for the whole match, windowed or
## fullscreen, so edge panning and clicks near the edge never land on another
## window or monitor. It is freed while the game is in the background (Alt+Tab
## or a click elsewhere frees it, coming back confines it again) and when the
## match ends and the HUD goes (menus, Voyager select).
## MouseFence keeps renewing it in fullscreen, where Windows can drop it.
func retire_mouse() -> void:
	_confine_mouse(false)
	_mouse_retired = true


func _confine_mouse(on: bool) -> void:
	if _mouse_retired or DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED if on else Input.MOUSE_MODE_VISIBLE


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_confine_mouse(false)
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_confine_mouse(true)
		NOTIFICATION_EXIT_TREE:
			_confine_mouse(false)


func _on_camera_option_changed(_key: String, _on: bool) -> void:
	_refresh_help_text()


## Drop only the corners that would cover the score strip.
func _place_top_corners() -> void:
	var screen := get_viewport().get_visible_rect().size
	var bar := TopBar.bar_size()
	var room := (screen.x - bar.x) * 0.5 - 16.0
	var drop := bar.y if ObjectiveTimersPanel.WIDTH > room else 0.0
	_objectives.position.y = 8.0 + drop
	if _buffs != null:
		_buffs.position.y = 150.0 + drop
		_fit_choices(_talents)
		_fit_choices(_stat_points)
	var buttons_drop := bar.y if _corner.get_combined_minimum_size().x > room else 0.0
	_corner.position.y = 10.0 + buttons_drop
	_controls_top = maxf(HELP_TOP + buttons_drop, bar.y + 8.0 if HELP_WIDTH > room else HELP_TOP)
	_help_scroll.offset_top = _controls_top


func _build_corner_buttons() -> void:
	_corner = HBoxContainer.new()
	_corner.name = "CornerButtons"
	_corner.alignment = BoxContainer.ALIGNMENT_END
	_corner.add_theme_constant_override("separation", 6)
	_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_corner)
	_anchor(_corner, 1.0, 0.0, 1.0, 0.0, -16 - HELP_WIDTH, 10, -16, 38)
	_note_button = _corner_button("Send Note", "HudSendNote", open_playtest_note)
	_note_button.visible = BuildChannel.is_dev()
	_controls_button = _corner_button("Controls", "HudControls", toggle_controls)
	_controls_button.toggle_mode = true
	_menu_button = _corner_button("Menu", "HudMenu", func() -> void: Audio.toggle_settings())
	_refresh_corner_tooltips()


func _corner_button(text: String, node_name: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	b.custom_minimum_size = Vector2(0, 28)
	b.pressed.connect(cb)
	_corner.add_child(b)
	return b


func _refresh_corner_tooltips() -> void:
	if _corner == null:
		return
	_note_button.tooltip_text = "Send a playtest note with a screenshot. Key: %s" % _k("playtest_note")
	_controls_button.tooltip_text = "Show or hide the controls list. Key: %s" % _k("toggle_controls")
	_menu_button.tooltip_text = "Settings, key bindings, Leave Match and Quit To Desktop. Key: %s" % _k("main_menu")
	_controls_button.set_pressed_no_signal(_help_expanded)


## The Controls button and the toggle_controls key: show or hide the full
## controls list (remembered between matches).
func toggle_controls() -> void:
	_set_help_expanded(not _help_expanded)
	_save_help_expanded(_help_expanded)


## The reminder's backing shows only while there is something in it: the
## first-match Basics card or the full list. Folded, the Controls button
## stands in for it.
func _sync_help_box() -> void:
	_help_scroll.visible = not _defer_controls and _help_box.visible and (_help_expanded or _basics_tween != null)


func _set_help_expanded(on: bool) -> void:
	if _basics_tween != null:
		_basics_tween.kill()
		_basics_tween = null
		_help.self_modulate.a = 1.0
	_help_expanded = on
	_refresh_help_text()


func _refresh_help_text() -> void:
	_help_keys_version = Keybinds.version
	_refresh_corner_tooltips()
	if _help_scroll.is_inside_tree():
		_sync_help_box()
	# The Basics reminder is plain text; the full list is the card.
	_help.visible = _basics_tween != null or not _help_expanded
	_controls_card.visible = not _help.visible
	if _basics_tween != null:
		_help.text = _keep_hints_whole([
			"Basics   Right-Click: Move / Attack",
			"%s: Abilities   %s: Learn A Rank" % [_ks(["ability_q", "ability_w", "ability_e", "ability_r"]),
					_ks(["level_ability_q", "level_ability_w", "level_ability_e", "level_ability_r"])],
			"%s: Shop   %s: Recall" % [_k("toggle_shop"), _k("recall")],
		])
		return
	if not _help_expanded:
		_help.text = _keep_hints_whole(["%s: Controls" % _k("toggle_controls")])
		return
	# The card shows the list; the label keeps the same wording as plain text.
	var sections := controls_sections()
	_controls_card.set_sections(sections, HELP_WIDTH - 2.0 * HELP_PAD - 12.0)
	_help.text = _keep_hints_whole(sections.map(func(section: Array) -> String:
		return "   ".join(section[1].map(func(e: Array) -> String: return "%s: %s" % e))))


## Every control with the player's own keys, as [title, [[keys, action], ...]]
## per group, for the controls list.
func controls_sections() -> Array:
	var camera := [
		[_k("center_camera"), "Center Camera"], [_k("toggle_camera_lock"), "Camera Lock"], ["Wheel", "Zoom"],
		["%s / %s (Drag)" % [_ks(["camera_pan_up", "camera_pan_down", "camera_pan_left", "camera_pan_right"]), _k("camera_drag")], "Pan"],
		["%s (Hold)" % _ks(["camera_ally_1", "camera_ally_2", "camera_ally_3", "camera_ally_4"]), "Look At An Ally (Or Hold Their Portrait)"],
	]
	if Display.camera_option("alert_key"):
		camera.append(["%s (Hold)" % _k("camera_alert"), "Newest Alert"])
	return [
		["Move And Fight", [
			["Right-Click", "Move / Attack"], ["%s + Left-Click" % _k("attack_move"), "Attack-Move"],
			[_k("stop"), "Stop"], ["%s (Hold)" % _k("target_champions_only"), "Voyagers Only"],
			[_ks(["ability_q", "ability_w", "ability_e", "ability_r"]), "Abilities At Cursor"],
			[_ks(["level_ability_q", "level_ability_w", "level_ability_e", "level_ability_r"]), "Learn A Rank"],
			[_ks(["spell_1", "spell_2"]), "Utility Spells"],
			[_ks(["talent_1", "talent_2", "talent_3", "talent_4"]), "Talent Or Stat Point"],
			[_k("toggle_range"), "Attack Range"], [_k("toggle_last_hit_helper"), "Last-Hit Helper"],
			[_k("death_recap"), "Death Recap (While Dead)"],
		]],
		["Items And Base", [
			[_k("recall"), "Recall"], [_k("base_teleport"), "Base Teleport"],
			[_k("place_ward"), "Ward"], [_k("relic_active"), "Relic"],
			[_k("toggle_shop"), "Shop (At Your Fountain Or While Dead)"],
			[_ks(["item_slot_1", "item_slot_2", "item_slot_3", "item_slot_4", "item_slot_5", "item_slot_6"]), "Use The Item In That Slot (Drag Items To Rearrange)"],
			[_k("interact"), "Recapture / Pick Up / Use Cell"],
		]],
		["Team Ordnance (Relay Prime 5v5)", [
			["Jammer", "Hold The Enemy Ring After 8:30 To Unlock It"],
			["Click The Strip", "Buy Ordnance From Pool Gold"],
		]],
		["Camera And Minimap", camera + [
			["Left-Click Minimap", "Look"], ["Right-Click Minimap", "Move"],
			["Ctrl + Drag Minimap", "Draw For Your Team"],
		]],
		["Team", [
			["%s (Hold) Or Alt + Left-Click" % _k("ping"), "Ping Wheel"],
			["Tap %s" % _k("ping"), "Quick Ping (Ping An Enemy To Track It)"],
			["Alt + Left-Click", "Tell Your Team An Ability, Item Or Timer"],
			[_k("chat_team"), "Team Chat"], [_k("chat_all"), "All Chat"],
			["Tab In Chat", "Switch To All, Or The Friend Who Wrote To You"],
			["Click A Name", "Mute In Chat"], [_k("scoreboard") + " (Hold)", "Scoreboard"],
			[_k("surrender"), "Surrender Vote / Yes"], [_k("surrender_no"), "Vote No"],
			[_k("main_menu"), "Menu: Settings, Key Bindings, %s, Leave" % ("Pause" if online else "Change Voyager")],
		]],
	]


## Joins the reminder's lines. Each line holds hints three spaces apart; the
## spaces inside a hint become no-break spaces, so a narrow box wraps between
## hints ("C: attack range" stays on one line) and never in the middle of one.
static func _keep_hints_whole(lines: Array) -> String:
	var out: Array = []
	for line in lines:
		var hints: Array = []
		for hint in str(line).split("   ", false):
			var h := hint.strip_edges()
			# A hint too long for the box has to wrap at its own spaces.
			hints.append(h.replace(" ", "\u00a0") if h.length() <= HINT_WHOLE_MAX else h)
		out.append("   ".join(hints))
	return "\n".join(out)


## Show Basics once per profile. Later matches restore the last F2 choice.
func _load_help_state() -> void:
	var cfg := ConfigFile.new()
	cfg.load(HUD_CONFIG)
	if cfg.has_section_key("controls", "expanded"):
		_set_help_expanded(bool(Display.setting(cfg, "controls", "expanded", false)))
		return
	_save_help_expanded(false)
	_show_basics()


func _show_basics() -> void:
	_set_help_expanded(false)
	_basics_tween = create_tween()
	_basics_tween.tween_interval(60.0)
	_basics_tween.tween_property(_help, "self_modulate:a", 0.0, 0.35)
	_basics_tween.tween_callback(_set_help_expanded.bind(false))
	_refresh_help_text()


func _save_help_expanded(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load(HUD_CONFIG)
	cfg.set_value("controls", "expanded", on)
	cfg.save(HUD_CONFIG)


## Shows the controls reminder only when nothing covers it (shop, Tab
## scoreboard, post-game screen, match over), and hides the left side panels
## (team buffs, objective timers) under a full-screen overlay.
func _refresh_side_panels() -> void:
	if _help == null:
		return
	var help_on := not _overlay_open and not (_shop != null and _shop.visible) and not Game.game_over
	_feed.visible = help_on and not (_note != null and _note.is_open())
	if _help_box.visible != help_on:
		_help_box.visible = help_on
		_sync_help_box()
	if is_instance_valid(_objectives):
		_objectives.visible = not _overlay_open and not FirstMatches.hides("timers")
	if _corner != null:
		_corner.visible = not _overlay_open
		_controls_button.visible = not Game.game_over
	_place_feed()


## The key bound to `action`, for the controls reminder. Static so other
## HUD panels (ChampionPanel) word key hints the same way.
static func _k(action: String) -> String:
	var t := Keybinds.label(action)
	return t if t != "" else "(unbound)"


## Several actions' keys, e.g. "Q W E R", "1-6" or "Ctrl + 1-4".
static func _ks(list: Array) -> String:
	return _join_keys(list.map(func(a): return _k(a)))


static func _join_keys(keys: Array) -> String:
	if keys.size() > 1 and keys.all(func(k): return k.begins_with("Ctrl+")):
		return "Ctrl + " + _join_keys(keys.map(func(k): return k.substr(5)))
	if keys.size() > 1 and keys.all(func(k): return k.begins_with("Alt+")):
		return "Alt + " + _join_keys(keys.map(func(k): return k.substr(4)))
	for run in [["1", "2", "3", "4", "5", "6"], ["F5", "F6", "F7", "F8"]]:
		if keys.size() > 2 and keys == run.slice(0, keys.size()):
			return "%s-%s" % [keys[0], keys[-1]]
	return " ".join(keys) if keys.size() > 2 else "/".join(keys)


## Default minimap sizes (px at 100%): a square for the three-lane and
## triangle maps, a wide strip for The Spire (it clears the champion panel at
## 1280 x 720).
const MINIMAP_SQUARE := Vector2(230, 230)
const MINIMAP_STRIP := Vector2(270, 96)


## Sizes and places the minimap from Settings > Gameplay > Minimap (size
## percent and side), never wider than the room beside the item grid and
## ability panel. Talent and stat pickers move above it when it is on the
## left.
func _place_minimap() -> void:
	if _minimap == null:
		return
	var base := MINIMAP_SQUARE if Game.lanes.size() > 1 else MINIMAP_STRIP
	var want := base * (Display.minimap_scale / 100.0)
	var screen := get_viewport().get_visible_rect().size
	var left := Display.minimap_side == "left"
	# The abilities keep their usual place near the middle while that fits.
	# Reserve the map's corner before shrinking the body on narrow screens.
	if want.x > screen.x * 0.25:
		want *= screen.x * 0.25 / want.x
	var dock := want.x + MatchConsole.MAP_FRAME + MatchConsole.MAP_EDGE + MatchConsole.DOCK_GAP
	var start := dock if left else MatchConsole.SIDE_GAP
	var end := screen.x - (MatchConsole.SIDE_GAP if left else dock)
	var fit := clampf((end - start) / MatchConsole.BODY.x, 0.01, 1.0)
	var body := MatchConsole.BODY * fit
	var x := clampf(screen.x * 0.5 - MatchConsole.MIDDLE * fit, start, end - body.x)
	_place_bottom(_panel, ChampionPanel.PANEL_SIZE, MatchConsole.PANEL_AT, x - screen.x * 0.5, fit)
	_place_bottom(_items, InventoryBar.GRID_SIZE, MatchConsole.ITEMS_AT, x - screen.x * 0.5, fit)
	var edge := MatchConsole.MAP_EDGE
	if left:
		_anchor(_minimap, 0.0, 1.0, 0.0, 1.0, edge, -edge - want.y, edge + want.x, -edge)
	else:
		_anchor(_minimap, 1.0, 1.0, 1.0, 1.0, -edge - want.x, -edge - want.y, -edge, -edge)
	_console.place(Rect2(Vector2(x, screen.y - body.y), body),
		Rect2(Vector2(edge if left else screen.x - edge - want.x, screen.y - edge - want.y), want), left)
	_place_portraits()
	_fit_choices(_talents)
	_fit_choices(_stat_points)


## Refit when a tier's text changes the panel height, even without a resize.
func _fit_choices(picker: Control) -> void:
	if _minimap == null:
		return
	var screen := get_viewport().get_visible_rect().size
	var top := TopBar.bar_size().y + 8.0
	var x := 16.0
	var bottom := MatchConsole.BODY.y * _items.scale.y + 9.0
	if Display.minimap_side == "left":
		var above := -_minimap.offset_top + MatchConsole.MAP_FRAME + 8.0
		if Display.portrait_place == "minimap":
			above += 4.0 + AllyPortraits.SIZE.y
		if screen.y - above - top >= picker.size.y:
			bottom = maxf(bottom, above)
		else:
			x = 24.0 + maxf(_minimap.size.x, AllyPortraits.SIZE.x)
	var fit := minf((screen.y - bottom - top) / maxf(1.0, picker.size.y), (screen.x - x - 8.0) / TalentPicker.WIDTH)
	picker.scale = Vector2.ONE * clampf(fit, 0.01, 1.0)
	picker.pivot_offset = Vector2(0.0, picker.size.y)
	picker.position = Vector2(x, screen.y - bottom - picker.size.y)
	if _ordnance_enabled:
		var rect := picker.get_global_rect()
		var bar := _buffs.get_global_rect()
		if rect.intersects(bar):
			var span := _announcement_span(bar.end.x + 8.0, screen.x - 8.0, rect.position.y, rect.end.y)
			if span.y - span.x >= rect.size.x:
				picker.position.x = span.x
		_sync_ordnance()


## If neither side has room, give the open choice exclusive use of the space.
func _sync_ordnance() -> void:
	var bar := _buffs.get_global_rect()
	_buffs.visible = _ordnance_enabled and not _overlay_open \
			and not (_talents.visible and bar.intersects(_talents.get_global_rect())) \
			and not (_stat_points.visible and bar.intersects(_stat_points.get_global_rect()))


## Places `c` (`base` at full scale) at `at` in the console's body, whose left
## edge is `x` from the middle of the screen.
func _place_bottom(c: Control, base: Vector2, at: Vector2, x: float, fit: float) -> void:
	x += at.x * fit
	var y := (at.y - MatchConsole.BODY.y) * fit
	c.scale = Vector2.ONE * fit
	_anchor(c, 0.5, 1.0, 0.5, 1.0, x, y, x + base.x, y + base.y)


func _on_minimap_layout_changed() -> void:
	_place_minimap()
	_place_feed()
	if _shop != null:
		_fit_shop()


## Puts the ally portraits where Settings > Camera > Portrait Position says:
## a row just above the minimap, or a column on the left edge (below the
## team buff and relic panels) or the right edge (between the kill feed and
## the minimap).
func _place_portraits() -> void:
	if _portraits == null:
		return
	var place := Display.portrait_place
	_portraits.vertical = place != "minimap"
	var v := AllyPortraits.VSIZE
	match place:
		"left":
			_anchor(_portraits, 0.0, 0.5, 0.0, 0.5, 12, -v.y / 2.0 + 40, 12 + v.x, v.y / 2.0 + 40)
		"right":
			_anchor(_portraits, 1.0, 0.5, 1.0, 0.5, -12 - v.x, -v.y / 2.0 - 24, -12, v.y / 2.0 - 24)
		_:
			var s := AllyPortraits.SIZE
			var bottom := _minimap.offset_top - MatchConsole.MAP_FRAME - 4.0
			var edge := MatchConsole.MAP_EDGE
			if Display.minimap_side == "left":
				_anchor(_portraits, 0.0, 1.0, 0.0, 1.0, edge, bottom - s.y, edge + s.x, bottom)
			else:
				_anchor(_portraits, 1.0, 1.0, 1.0, 1.0, -edge - s.x, bottom - s.y, -edge, bottom)


## Half the width of the announcements under the score bar: FEED_WIDE, or less
## to clear the timers and team buffs (left) and the corner buttons (right).
## Under FEED_WIDTH / 2 there is no room for them there.
func _feed_half_width(screen: Vector2) -> float:
	var half := FEED_WIDE / 2.0
	var top := TopBar.bar_size().y + 8.0
	for c: Control in [_objectives, _buffs]:
		if c != null and c.visible and c.get_rect().position.y < top + FEED_HEIGHT:
			half = minf(half, screen.x / 2.0 - c.get_rect().end.x - 8.0)
	if _corner != null and _corner.get_rect().end.y > top:
		half = minf(half, _corner.get_rect().end.x - _corner.get_combined_minimum_size().x - 8.0 - screen.x / 2.0)
	return half


## Announcements sit centered right under the score bar, clear of the fight in
## the middle of the screen, with room for the corner HUD. A window too narrow
## for that has them in its upper third (their middle at FEED_CENTER_Y). When the controls reminder (top right) would overlap them, they
## get narrower; on a window too narrow even for that they drop back to the
## middle of the screen, under the controls box, as before.
func _place_feed() -> void:
	if _feed == null or _placing_relic or not is_inside_tree():
		return
	var screen := get_viewport().get_visible_rect().size
	_bond_banner.scale = Vector2.ONE
	if _objectives != null:
		_objectives.scale = Vector2.ONE
	if _respawn_stack_active:
		_respawn_stack_active = false
		var bond_y := screen.y - BOND_GAP - ChampionPanel.PANEL_SIZE.y - BondBar.BondChip.H
		_bonds.position.y = bond_y
		if _relic_picker != null:
			_relic_picker.scale = Vector2.ONE
			_set_relic_bottom(bond_y - screen.y)
	var keep_center := false
	if _respawn != null and _respawn.visible:
		var compact := screen.x < 1280.0 and get_window().content_scale_factor > 1.0
		var line := _respawn.get_theme_font("font").get_string_size(_respawn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40)
		var font_size := 24 if line.x > 380.0 else 40
		_respawn.add_theme_font_size_override("font_size", font_size)
		var normal := Rect2(screen * 0.5 - Vector2(190, 160), Vector2(380, 60))
		if compact and (_help_expanded or normal.position.y < TopBar.bar_size().y + 34.0 \
				or normal.intersects(_objectives.get_rect()) or normal.end.y > _announcement_limit(screen) \
				or (_buffs != null and _buffs.visible and normal.intersects(_buffs.get_rect()))):
			_kill_banner.place(0.0, 0.0, 0.0)
			_place_respawn_stack(screen)
			return
		keep_center = compact
		# Keep the original center and height, leaving the Controls column clear.
		var half := clampf(screen.x * 0.5 - HELP_WIDTH - 20.0, 190.0, 300.0)
		_anchor(_respawn, 0.5, 0.5, 0.5, 0.5, -half, -160, half, -100)
	if _defer_controls:
		_defer_controls = false
		_sync_help_box()
	if _help_scroll.visible and _help_expanded and get_window().content_scale_factor > 1.0 \
			and screen.x - 16.0 - HELP_WIDTH - 8.0 < screen.x * 0.5 + FEED_MIN_WIDTH * 0.5:
		_kill_banner.place(0.0, 0.0, 0.0)
		_place_controls_above_feed(screen)
		return
	_feed.scale = Vector2.ONE
	_help_scroll.scale = Vector2.ONE
	if _help_scroll.is_inside_tree():
		_help_scroll.position = Vector2(screen.x - 16.0 - HELP_WIDTH, _controls_top)
	var half_width := _feed_half_width(screen)
	var high := half_width >= FEED_WIDTH / 2.0
	if not high:
		half_width = minf(FEED_WIDTH / 2.0, maxf(1.0, screen.x / 2.0 - 16.0))
	var half_height := FEED_HEIGHT / 2.0
	# 0 is raised to the first line under the score bar below.
	var center_y := 0.0 if high else screen.y * FEED_CENTER_Y
	_feed.alignment = BoxContainer.ALIGNMENT_BEGIN if high else BoxContainer.ALIGNMENT_CENTER
	if _help_scroll != null and _help_scroll.visible:
		var room := _help_scroll.get_rect().position.x - 8.0 - screen.x / 2.0
		if room < half_width:
			if room >= FEED_MIN_WIDTH / 2.0:
				half_width = room
			else:
				high = false
				center_y = screen.y / 2.0
	var top_limit := TopBar.bar_size().y + 8.0
	if is_instance_valid(top_card) and top_card.is_visible_in_tree():
		top_limit = maxf(top_limit, top_card.get_rect().end.y + 8.0)
	# A kill banner takes the top of the feed's own room, never more than that.
	var banner_h := _kill_banner.place(screen.x / 2.0, top_limit, 2.0 * half_width if high and not keep_center else 0.0)
	if banner_h > 0.0:
		top_limit += banner_h + 6.0
		half_height -= (banner_h + 6.0) / 2.0
		# On a low window the fight is close: two announcements at most.
		if screen.y < 900.0:
			half_height = minf(half_height, (2.0 * KillFeed.FONT_SIZE * 1.4 + KillFeed.SEPARATION) / 2.0 + 3.0)
	center_y = maxf(center_y, top_limit + half_height)
	var top := center_y - half_height
	var bottom := center_y + half_height
	# Stay above the relic picker, recall bar, objective status line (cell and
	# ruin channels) and the minimap when they are under it.
	var limit := _announcement_limit(screen)
	if _minimap != null and _minimap.visible:
		var map_left := _minimap.offset_left + (screen.x if _minimap.anchor_left > 0.5 else 0.0)
		var map_right := _minimap.offset_right + (screen.x if _minimap.anchor_right > 0.5 else 0.0)
		if screen.x / 2.0 + half_width > map_left and screen.x / 2.0 - half_width < map_right:
			limit = minf(limit, screen.y + _minimap.offset_top - 8.0)
	if bottom > limit:
		top = maxf(top_limit, limit - (bottom - top))
		bottom = maxf(top + 1.0, limit)
	var center_x := screen.x / 2.0
	if keep_center and _bond_banner.visible:
		# Use the gap above the centered countdown for the banner, and the
		# free channel strip below it for the feed.
		var y := _respawn.position.y - 30.0
		_anchor(_bond_banner, 0, 0, 0, 0, center_x - 190.0, y, center_x + 190.0, y + 26.0)
		top = _respawn.get_rect().end.y + 4.0
		bottom = minf(limit, top + FEED_HEIGHT)
		half_width = minf(half_width, 190.0)
	elif _bond_banner.visible:
		# Keep the feed and banner in one column to the left of an expanded
		# help panel. On a narrow screen the column can move off center.
		if _help_scroll != null and _help_scroll.visible:
			var right := maxf(17.0, _help_scroll.get_rect().position.x - 8.0)
			half_width = minf(half_width, (right - 8.0) * 0.5)
			center_x = minf(center_x, right - half_width)
		var banner_end := minf(limit, screen.y / 3.0)
		if _respawn != null and _respawn.visible:
			var respawn_rect := _respawn.get_rect()
			if center_x + half_width > respawn_rect.position.x and center_x - half_width < respawn_rect.end.x:
				if respawn_rect.position.y - top_limit >= 64.0:
					banner_end = minf(banner_end, respawn_rect.position.y - 6.0)
				else:
					top_limit = maxf(top_limit, respawn_rect.end.y + 6.0)
		var banner_y := maxf(top_limit + 32.0, minf(bottom, banner_end - 26.0))
		bottom = banner_y - 4.0
		top = maxf(top_limit, bottom - FEED_HEIGHT)
		_anchor(_bond_banner, 0, 0, 0, 0, center_x - half_width, banner_y, center_x + half_width, banner_y + 26)
	elif _respawn != null and _respawn.visible:
		var countdown := _respawn.get_rect()
		if Rect2(center_x - half_width, top, 2.0 * half_width, bottom - top).intersects(countdown):
			var above := countdown.position.y - 6.0
			var below := countdown.end.y + 6.0
			if above - top_limit >= minf(FEED_HEIGHT, limit - below):
				bottom = above
				top = maxf(top_limit, bottom - FEED_HEIGHT)
			else:
				top = below
				bottom = maxf(top + 1.0, minf(limit, top + FEED_HEIGHT))
	# The kill feed is placed once before the Controls box is built.
	if _help != null and _help_scroll.visible:
		# Even a collapsed scroll area needs room for its panel margins.
		var beside := _help_scroll.get_rect().position.x >= center_x + half_width + 8.0
		if not beside:
			top = minf(bottom - 1.0, maxf(top, _help_scroll.offset_top + _help_scroll.get_combined_minimum_size().y + 8.0))
		var help_bottom := top - 8.0
		if beside:
			help_bottom = screen.y - 8.0
			# Stop above the minimap and the ally portraits when they are below it.
			for c in [_minimap, _portraits]:
				if c != null and c.visible and c.get_rect().end.x > _help_scroll.get_rect().position.x and c.get_rect().position.y > screen.y * 0.4:
					help_bottom = minf(help_bottom, c.get_rect().position.y - 8.0)
		# The backing's top and bottom margins add to the text's height.
		var pad_y := _help_scroll.get_theme_stylebox("panel").get_minimum_size().y
		_help_scroll.offset_bottom = minf(help_bottom, _help_scroll.offset_top + _help_box.get_combined_minimum_size().y + pad_y)
	_feed.max_height = bottom - top
	_anchor(_feed, 0, 0, 0, 0, center_x - half_width, top, center_x + half_width, bottom)


## Use the designed height, not the transient minimum while card text wraps.
## GROW_DIRECTION_BEGIN keeps the lower edge fixed as the cards settle.
func _set_relic_bottom(offset: float) -> void:
	_placing_relic = true
	_relic_picker.offset_top = offset - RelicPicker.SIZE.y
	_relic_picker.offset_bottom = offset
	_placing_relic = false


## While dead the recall strip is free. Stack the feed, banner, Controls
## and countdown between the score strip and the bottom HUD, in that order.
func _place_respawn_stack(screen: Vector2) -> void:
	_respawn_stack_active = true
	var top := TopBar.bar_size().y + 4.0
	var bottom := minf(_panel.position.y, _items.position.y) - 2.0
	var banner := 28.0 if _bond_banner.visible else 0.0
	# Reclaim the gap above the scaled ability bar before fitting the relics.
	_bonds.position.y = bottom - BondBar.BondChip.H - 2.0
	if _bonds.visible and _bonds.get_child_count() > 0:
		bottom = _bonds.position.y - 2.0
	var picker := _relic_picker != null and _relic_picker.visible
	var small := picker and screen.y < 480.0
	var label_h := 32.0 if small else 60.0
	if small:
		_respawn.add_theme_font_size_override("font_size", 24)
	if picker:
		var p := _relic_picker
		_set_relic_bottom(bottom - screen.y)
		p.pivot_offset = Vector2(p.size.x * 0.5, p.size.y)
		var available := bottom - top - banner - label_h - 50.0
		p.scale = Vector2.ONE * clampf(minf(available / p.size.y, (screen.x - 16.0) / p.size.x), 0.1, 1.0)
		bottom = p.get_global_rect().position.y - 2.0
	var space := bottom - top - label_h - 4.0 - banner
	var defer := space < 117.0
	if _buffs != null and _buffs.visible:
		var side := _announcement_span(_buffs.get_rect().end.x + 4.0, screen.x - 16.0, top, bottom)
		defer = defer or side.y - side.x < HELP_WIDTH * 0.75
	if defer != _defer_controls:
		_defer_controls = defer
		_sync_help_box()
	var help := _help_scroll.visible
	var fit := clampf((space - 42.0) / 100.0, 0.75, 1.0)
	var box_h := minf(124.0, maxf(100.0, space - 54.0)) if help else 0.0
	var room := maxf(1.0, space - box_h * fit)
	var k := clampf(room / 54.0, 0.75, 1.0)
	var feed_h := minf(FEED_HEIGHT, room / k)
	var box_y := top + feed_h * k + banner + 2.0
	var label_y := box_y + box_h * fit + 2.0
	var span := _announcement_span(8.0, screen.x - 8.0, label_y, label_y + label_h)
	if _buffs != null and _buffs.visible and label_y + label_h > _buffs.position.y and label_y < _buffs.get_rect().end.y:
		span.x = maxf(span.x, _buffs.get_rect().end.x + 4.0)
	if label_y < _objectives.position.y + _objectives.size.y * 0.75 + 4.0:
		span.x = maxf(span.x, _objectives.position.x + _objectives.size.x * 0.75 + 4.0)
	if span.y - span.x < 350.0:
		_respawn.add_theme_font_size_override("font_size", 24)
	var width := minf(600.0, span.y - span.x)
	var x := clampf((screen.x - width) * 0.5, span.x, span.y - width)
	_anchor(_respawn, 0, 0, 0, 0, x, label_y, x + width, label_y + label_h)
	_help_scroll.scale = Vector2.ONE
	var clear_y := label_y
	if help:
		var bounds := _announcement_span(8.0, screen.x - 16.0, box_y, label_y)
		if _buffs != null and _buffs.visible and box_y < _buffs.get_rect().end.y and label_y > _buffs.position.y:
			bounds.x = maxf(bounds.x, _buffs.get_rect().end.x + 4.0)
		fit = minf(fit, (bounds.y - bounds.x) / HELP_WIDTH)
		_help_scroll.scale = Vector2.ONE * fit
		_help_scroll.position = Vector2(bounds.y - HELP_WIDTH * fit, box_y)
		_help_scroll.offset_bottom = box_y + box_h
		if _help_scroll.position.x < _objectives.get_rect().end.x + 4.0:
			clear_y = box_y
	# Keep the timers above the first row which needs their column.
	_objectives.scale = Vector2.ONE * clampf((clear_y - _objectives.position.y - 4.0) / _objectives.size.y, 0.75, 1.0)
	var left := _objectives.get_global_rect().end.x + 4.0
	var right := _corner.get_rect().end.x - _corner.get_combined_minimum_size().x - 4.0
	var feed_span := _announcement_span(left, right, top, box_y)
	var w := minf(FEED_WIDTH, (feed_span.y - feed_span.x) / k)
	var fx := clampf((screen.x - w * k) * 0.5, feed_span.x, feed_span.y - w * k)
	_feed.scale = Vector2.ONE * k
	_feed.max_height = feed_h
	_anchor(_feed, 0, 0, 0, 0, fx, top, fx + w, top + feed_h)
	if _bond_banner.visible:
		# The banner sits below the corner buttons and can use their column.
		var text_w := ceilf(_bond_banner.get_theme_font("font").get_string_size(_bond_banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, DarkRelay.FS_SUB).x) + 2.0
		var bounds := _announcement_span(8.0, screen.x - 8.0, box_y - 28.0, box_y - 2.0)
		if box_y - 28.0 < _objectives.get_global_rect().end.y:
			var max_w := bounds.y - text_w * 0.75 - _objectives.position.x - 4.0
			_objectives.scale = Vector2.ONE * clampf(max_w / _objectives.size.x, 0.75, _objectives.scale.x)
			bounds.x = maxf(bounds.x, _objectives.get_global_rect().end.x + 4.0)
		if _buffs != null and _buffs.visible and box_y > _buffs.position.y:
			bounds.x = maxf(bounds.x, _buffs.get_rect().end.x + 4.0)
		var scale_x := clampf((bounds.y - bounds.x) / text_w, 0.75, 1.0)
		_bond_banner.scale = Vector2.ONE * scale_x
		var bx := clampf((screen.x - text_w * scale_x) * 0.5, bounds.x, bounds.y - text_w * scale_x)
		_anchor(_bond_banner, 0, 0, 0, 0, bx, box_y - 28.0, bx + text_w, box_y - 2.0)


## The death_recap key: opens or closes the full recap while dead.
func toggle_death_recap() -> void:
	if is_instance_valid(champ) and not champ.alive and not champ.last_recap.is_empty():
		_death_recap.open = not _death_recap.open


## Shows the recap over the ability bar while dead. The strip hides where it
## would cover something else; the full recap, opened on purpose, only makes
## way for the shop and the scoreboard.
func _update_death_recap(dead: bool) -> void:
	var p := _death_recap
	if not dead:
		p.open = false
	if not dead or champ.last_recap.is_empty() or _overlay_open or (Game.is_eliminated(champ.team) and not p.open):
		p.visible = false
		return
	p.show_recap(champ.last_recap)
	var screen := get_viewport().get_visible_rect().size
	var bottom := _panel.get_global_rect().position.y - 8.0
	for c: Control in [_bonds, _relic_picker]:
		if c != null and c.visible and (c != _bonds or c.get_child_count() > 0):
			bottom = minf(bottom, c.get_global_rect().position.y - 4.0)
	var top := _respawn.get_global_rect().end.y + 6.0
	var h := p.height_for(bottom - top)
	var k := 1.0
	# Free width at this height, between the pickers and Buy Next on the left
	# and the ally portraits and minimap.
	var span := _announcement_span(8.0, screen.x - 8.0, bottom - h, bottom)
	for c: Control in [_talents, _stat_points, _quick_buy]:
		if c == _quick_buy and p.open:
			continue
		if c.is_visible_in_tree() and c.get_global_rect().end.y > bottom - h and c.get_global_rect().position.y < bottom:
			span.x = maxf(span.x, c.get_global_rect().end.x + 8.0)
	if p.open:
		if span.y - span.x < DeathRecapPanel.WIDTH * 0.75:
			span = Vector2(8.0, screen.x - 8.0)
		k = clampf(minf((bottom - top) / h, (span.y - span.x) / DeathRecapPanel.WIDTH), 0.6, 1.0)
	else:
		k = minf(1.0, (span.y - span.x) / DeathRecapPanel.WIDTH)
		if k < 0.75:
			p.visible = false
			return
	var w := DeathRecapPanel.WIDTH * k
	var at := Vector2(clampf(_panel.get_global_rect().get_center().x - w * 0.5, span.x, maxf(span.x, span.y - w)), bottom - h * k).round()
	p.place(at, h, k)
	var rect := Rect2(at, Vector2(w, h * k))
	var fits := true
	if not p.open:
		fits = at.y >= top
		for c: Control in [_feed, _help_scroll, _objectives, _buffs, _bond_banner]:
			if c != null and c.visible and c.get_global_rect().intersects(rect):
				fits = false
	if _shop.visible and _shop.get_global_rect().intersects(rect):
		fits = false
	p.visible = fits


func _announcement_limit(screen: Vector2) -> float:
	var limit := screen.y + _objective_status.offset_top - 8.0
	if _relic_picker != null and _relic_picker.visible:
		limit = minf(limit, _relic_picker.position.y)
	if _recall != null:
		limit = minf(limit, screen.y + _recall.offset_top - 8.0)
	return limit


## Leave the channel and recall strip free. If even two rows and a wrapped
## announcement cannot fit above it, put Controls below the strip instead.
func _place_controls_above_feed(screen: Vector2) -> void:
	var box := _help_scroll
	var pad := box.get_theme_stylebox("panel").get_minimum_size().y
	var limit := _announcement_limit(screen)
	var below := limit - _controls_top < 0.75 * 124.0 + 62.0
	var hud_top := minf(_panel.position.y, _items.position.y) - 8.0
	var banner_y := minf(_recall.get_rect().end.y + 4.0, hud_top - 26.0)
	var y := maxf(_controls_top, _recall.get_rect().end.y + 8.0) if below else _controls_top
	if below and _bond_banner.visible:
		y = maxf(y, banner_y + 30.0)
	var height := minf(100.0 if below else 124.0, _help_box.get_combined_minimum_size().y + pad)
	var timers := _objectives.get_rect()
	var available := _announcement_span(8.0, screen.x - 16.0, y, y + height + 8.0)
	var left := available.x
	var right := available.y
	# Use the gap to the right of the timers, or the space below them.
	if y < timers.end.y and right - timers.end.x - 8.0 >= HELP_WIDTH * 0.75:
		left = maxf(left, timers.end.x + 8.0)
	elif below:
		y = maxf(y, timers.end.y + 4.0)
	var fit := minf(1.0, (right - left) / HELP_WIDTH)
	if below:
		fit = minf(fit, (hud_top - y) / maxf(height, 1.0))
	else:
		fit = minf(fit, (limit - y - 62.0) / maxf(height, 1.0))
	box.scale = Vector2.ONE * clampf(fit, 0.75, 1.0)
	box.position = Vector2(right - HELP_WIDTH * box.scale.x, y)
	box.offset_bottom = y + height
	var top := TopBar.bar_size().y + 8.0 if below else box.get_global_rect().end.y + 8.0
	if _respawn.visible:
		top = maxf(top, _respawn.get_global_rect().end.y + 6.0)
		# Dead players cannot recall. Use the free strip until the next panel.
		if below and not _recall.visible and (_relic_picker == null or not _relic_picker.visible):
			limit = minf(box.position.y, banner_y if _bond_banner.visible else hud_top) - 8.0
	var room := maxf(1.0, limit - top)
	# A VBox keeps at least its newest line, even when it wraps to two rows.
	var k := clampf(room / 54.0, 0.75, 1.0)
	_feed.scale = Vector2.ONE * k
	_feed.max_height = clampf(room / k, 1.0, FEED_HEIGHT)
	var start := timers.end.x + 8.0 if top < timers.end.y else 8.0
	var end := screen.x - 8.0
	if top < _corner.get_rect().end.y:
		end = _corner.get_rect().end.x - _corner.get_combined_minimum_size().x - 8.0
	var span := _announcement_span(start, end, top, top + _feed.max_height * k)
	start = span.x
	end = span.y
	var feed_w := minf(FEED_WIDTH, maxf(1.0, end - start) / k)
	var x := clampf((screen.x - feed_w * k) * 0.5, start, end - feed_w * k)
	_anchor(_feed, 0, 0, 0, 0, x, top, x + feed_w, top + _feed.max_height)
	if _bond_banner.visible:
		var banner_left := timers.end.x + 8.0 if banner_y < timers.end.y else 8.0
		var bounds := _announcement_span(banner_left, screen.x - 8.0, banner_y, banner_y + 26.0)
		var width := minf(FEED_WIDTH, bounds.y - bounds.x)
		var bx := clampf((screen.x - width) * 0.5, bounds.x, bounds.y - width)
		_anchor(_bond_banner, 0, 0, 0, 0, bx, banner_y, bx + width, banner_y + 26.0)


## The banner and feed cross different parts of the minimap and portrait row.
func _announcement_span(left: float, right: float, top: float, bottom: float) -> Vector2:
	for c: Control in [_minimap, _portraits]:
		if c == null or not c.visible:
			continue
		var rect := c.get_global_rect()
		if rect.position.y >= bottom or rect.end.y <= top:
			continue
		if rect.get_center().x < get_viewport().get_visible_rect().size.x * 0.5:
			left = maxf(left, rect.end.x + 8.0)
		else:
			right = minf(right, rect.position.x - 8.0)
	return Vector2(left, right)


## Fit the shop above the bottom HUD. Scale only when the scrollable
## layout has reached its minimum height. A size the player dragged the
## shop to wins, as far as the window has room for it.
func _fit_shop() -> void:
	var screen := get_viewport().get_visible_rect().size
	var cols := 3 if screen.x - 32.0 >= ShopPanel.width_for(3) else 2
	if _shop_cols > 0:
		cols = _shop_cols
		while cols > ShopPanel.MIN_COLUMNS and screen.x - 32.0 < ShopPanel.width_for(cols):
			cols -= 1
	_shop.set_columns(cols)
	var top := TopBar.bar_size().y + 4.0
	var bottom := minf(-SHOP_BOTTOM, _minimap.offset_top - MatchConsole.MAP_FRAME - 1.0)
	var room := screen.y + bottom - top
	var height := clampf(room, SHOP_FLOOR_HEIGHT, SHOP_MIN_HEIGHT)
	if _shop_height > 0.0:
		# The drag handle can go taller than the default, down to the item bar.
		height = clampf(_shop_height, ShopPanel.MIN_HEIGHT, maxf(room, ShopPanel.MIN_HEIGHT))
	_shop.custom_minimum_size.y = height
	# Never narrower than the panel's own minimum, so its right edge stays on screen.
	var width := maxf(ShopPanel.width_for(cols), _shop.get_combined_minimum_size().x)
	_anchor(_shop, 1.0, 0.0, 1.0, 0.0, -16 - width, top, -16, top + height)
	_shop.pivot_offset = Vector2(_shop.size.x, 0)
	var width_scale := maxf(1.0, screen.x - 32.0) / _shop.size.x
	var height_scale := room / _shop.size.y if room > 0.0 else 1.0
	_shop.scale = Vector2.ONE * minf(1.0, minf(width_scale, height_scale))
	var grid := InventoryBar.GRID_SIZE
	var left := maxf(0.0, screen.x / 2.0 + _items.offset_left)
	var bar_bottom := -MatchConsole.BODY.y * _items.scale.y - 4.0
	_quick_buy.scale = _items.scale
	_quick_buy.pivot_offset.y = QuickBuyBar.HEIGHT
	_anchor(_quick_buy, 0.0, 1.0, 0.0, 1.0, left, bar_bottom - QuickBuyBar.HEIGHT, left + grid.x, bar_bottom)


## The player dragged the shop's edge: lay it out at that size and keep it.
## `finished` is true on release (or a reset), when the size is saved.
func _on_shop_resize_dragged(columns: int, height: float, finished := true) -> void:
	_shop_cols = 0 if columns <= 0 else clampi(columns, ShopPanel.MIN_COLUMNS, ShopPanel.MAX_COLUMNS)
	_shop_height = maxf(0.0, height)
	_fit_shop()
	if not finished:
		return
	var cfg := ConfigFile.new()
	cfg.load(HUD_CONFIG)
	cfg.set_value("shop", "columns", _shop_cols)
	cfg.set_value("shop", "height", _shop_height)
	cfg.save(HUD_CONFIG)


func _load_shop_size() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(HUD_CONFIG) != OK:
		return
	_shop_cols = clampi(int(Display.setting(cfg, "shop", "columns", 0)), 0, ShopPanel.MAX_COLUMNS)
	_shop_height = maxf(0.0, float(Display.setting(cfg, "shop", "height", 0.0)))


func _anchor(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, o_r: float, ob: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = ol
	c.offset_top = ot
	c.offset_right = o_r
	c.offset_bottom = ob


func _label(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


func _process(_delta: float) -> void:
	if _river_current != null:
		_river_current.visible = is_instance_valid(champ) and champ.alive and PrismKoiCamp.current_at(champ.team, champ.global_position)
	_update_range_preview()
	_items.sell_enabled = _shop.visible and not Game.game_over
	_scores.visible = Input.is_action_pressed("scoreboard") and not _note.is_open() and not _chat.is_open() \
			and not (get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit)
	# The talent and stat pickers share the chat's corner: the closed log waits.
	_chat.log_hidden = _talents.visible or _stat_points.visible
	if _help_keys_version != Keybinds.version:
		_refresh_help_text()
	if _post_game != null:
		# Holding Tab after the match swaps to the classic scoreboard.
		_post_game.visible = not _scores.visible
	var overlay := _scores.visible or (_post_game != null and _post_game.visible)
	if overlay != _overlay_open:
		_overlay_open = overlay
		_refresh_side_panels()
	if _scores.visible:
		_scores.reporting = online and Reports.look(DedicatedServer.instance(get_tree()))
	if champ == null or not is_instance_valid(champ):
		return
	if _buffs != null:
		var enabled: bool = not FirstMatches.hides("ordnance") and (Game.team_systems.calldowns_enabled() if Game.team_systems != null else not champ.team_buffs.is_empty())
		if enabled != _ordnance_enabled:
			_ordnance_enabled = enabled
			_fit_choices(_talents)
			_fit_choices(_stat_points)
		_sync_ordnance()
	_update_bonds(_delta)
	_watch_quest()
	var dead: bool = not champ.alive and not Game.game_over
	if dead:
		var previous := _respawn.text
		if Game.is_eliminated(champ.team):
			_respawn.text = KillFeed.title_case("Your team is out. Watch the last two teams fight it out.")
		else:
			_respawn.text = KillFeed.title_case("Respawning in %d") % int(ceilf(champ.respawn_left))
		# A team can be eliminated while its countdown is already visible.
		if _respawn.visible and previous != _respawn.text:
			_place_feed()
	_respawn.visible = dead
	_update_death_recap(dead)
	var status := ""
	if champ.is_channeling():
		status = champ.channel_label
	elif champ.alive and not champ.is_recalling():
		var action := TeamCells.action_at(champ)
		var cell_use := TeamCells.prompt(action)
		var signals := TeamCells.stored(champ.team, "signal")
		if signals > _signals_seen:
			_signal_hint_until = Game.match_time + SIGNAL_HINT_SECONDS
		_signals_seen = signals
		# A beacon can go down almost anywhere: say so only for a while.
		if cell_use != "" and (action.action != "plant" or Game.match_time < _signal_hint_until):
			status = "[%s]  %s" % [Keybinds.labels("interact"), cell_use]
		var zone := KitZone.usable_by(champ) if not KitZone.active.is_empty() else null
		if zone != null:
			status = "[%s]  %s" % [Keybinds.labels("interact"), zone.use_text(champ)]
	_objective_status.text = status
	_recall.visible = champ.is_recalling() or champ.is_channeling()
	if champ.is_recalling():
		_recall.max_value = champ.recall_duration()
		_recall.value = _recall.max_value - champ.recall_left
	elif champ.is_channeling():
		_recall.max_value = maxf(champ.channel_time, 0.01)
		_recall.value = champ.channel_time - champ.channel_left


func _on_gate_rebuilt(t: int) -> void:
	notice(LaneGate.rebuilt_notice(t), Game.team_color(t))


## 5v5: announce Salvage drone events in the feed.
func _connect_team_systems() -> void:
	# The capture objective (The Delta's Reactor, The Spire's Beacon). Offline
	# only: online the server sends these lines as notices.
	var reactor := Game.reactor()
	if reactor != null and not reactor.visual_only:
		reactor.opened.connect(func(): notice(CaptureReactor.open_notice(reactor.rules, reactor.site), ThreeLaneMap.PIT_GLOW))
		reactor.captured.connect(func(t): notice(CaptureReactor.capture_notice(t, reactor.rules, reactor.waves_left[t] > 0), Game.team_color(t)))
		reactor.opening_soon.connect(func(): notice(CaptureReactor.soon_notice(reactor.rules, reactor.site), ThreeLaneMap.PIT_GLOW))
	if not Game.gate_rebuilt.is_connected(_on_gate_rebuilt):
		Game.gate_rebuilt.connect(_on_gate_rebuilt)
	var ts = Game.team_systems
	if ts == null:
		return
	ts.objective_soon.connect(func(kind): notice(TeamSystems.soon_notice(kind, ts.rules.objective_warning_seconds, Game.team_count), ThreeLaneMap.PIT_GLOW))
	ts.siege_started.connect(func(t): notice(TeamSystems.siege_notice(t, ts.rules), Game.team_color(t)))
	ts.drones_spawned.connect(func(_n): notice(TeamSystems.drone_wave_notice(Game.team_count), ThreeLaneMap.PIT_GLOW))
	ts.drones_taken.connect(func(t, n): notice("%s took the salvage (%d / %d)" % [Game.team_name(t), n, Game.rules.packs_to_unlock], Game.team_color(t)))
	ts.pool_items_unlocked.connect(func(t): notice("%s can now buy items with pool gold" % Game.team_name(t), Game.team_color(t)))
	ts.hauler_notice.connect(func(message): notice(message, ThreeLaneMap.PIT_GLOW))
	ts.gate_ready.connect(func(): notice(TeamSystems.gate_ready_notice(), ThreeLaneMap.PIT_GLOW))
	ts.gate_fight_started.connect(func(t, who): notice(TeamSystems.gate_engaged_notice(who), Game.team_color(t)))
	ts.gate_fight_ended.connect(func(w):
		if w < 0:
			notice(TeamSystems.gate_timeout_notice(), ThreeLaneMap.PIT_GLOW)
		else:
			notice(TeamSystems.gate_won_notice(w, ts), Game.team_color(w)))
	ts.buff_started.connect(func(t, b, who, point):
		if b.id != "supply_pod" or Game.viewer_sees_landing(t, point):
			notice("%s started %s (%s)" % [who.unit_name, b.display_name, Game.team_name(t)], b.color))
	ts.cell_stored.connect(func(t, kind, count, kept):
		if t == Game.viewer_team():
			notice(TeamCells.stored_notice(kind, count, kept), TeamCells.color(kind)))
	ts.cell_spent.connect(func(who, action):
		if who.team == Game.viewer_team():
			notice(TeamCells.spent_notice(who, action), TeamCells.color("signal" if action == "plant" else "power")))
	ts.cell_missed.connect(func(who, kind):
		if who == Game.player:
			notice(TeamCells.missed_notice(kind), TeamCells.color(kind)))
	ts.calldowns_unlocked.connect(func(t): notice("%s unlocked Ordnance" % Game.team_name(t), Game.team_color(t)))


var _minimap_listener := Callable()


## Lights base teleport destinations on the minimap while picking one.
func set_teleport_preview(on: bool) -> void:
	if _minimap != null:
		_minimap.show_teleports = on


## Routes the next minimap left-click to `cb` (a world point), e.g. for
## picking a base teleport destination.
func listen_minimap_clicks(cb: Callable) -> void:
	_minimap_listener = cb
	if not _minimap.world_clicked.is_connected(_on_minimap_clicked):
		_minimap.world_clicked.connect(_on_minimap_clicked)


func _on_minimap_clicked(p: Vector3) -> void:
	if _minimap_listener.is_valid():
		var cb := _minimap_listener
		_minimap_listener = Callable()
		cb.call(p)


func _on_bond_callout(id: String, kind: String, label: String, unit, partner) -> void:
	if kind == "callout":
		_panel.cue_callout(id, unit, partner)
	_bond_banner.text = KillFeed.title_case(label)
	var tint: Color = BondBar.TEMPLATE_COLORS.get(kind, BondBar.GOLD)
	_bond_banner.add_theme_color_override("font_color", tint)
	_bond_banner.show()
	_bond_timer.start()
	_place_feed()


func _update_bonds(delta: float) -> void:
	if _bonds == null:
		return
	var rows: Array = []
	if Game.synergies != null:
		rows = Game.synergies.hud_rows(champ)
	elif champ != null and is_instance_valid(champ) and champ.get("bond_rows") is Array:
		rows = champ.bond_rows
	for bond_name in _combo_flashes.keys():
		_combo_flashes[bond_name] -= delta
		if _combo_flashes[bond_name] <= 0.0:
			_combo_flashes.erase(bond_name)
	for r in rows:
		var fires: int = int(r[3])
		var seen: int = _bond_fires.get(r[0], -1)
		_bond_fires[r[0]] = fires
		if seen >= 0 and fires > seen:
			_combo_flashes[r[0]] = 1.2
	var had_bonds := _bonds.visible and _bonds.get_child_count() > 0
	_bonds.show_rows(rows, _combo_flashes)
	if _respawn.visible and had_bonds != _bonds.visible:
		_place_feed()


## Opens the ping wheel around screen point `at`.
func open_ping_wheel(at: Vector2) -> void:
	_ping_wheel.open(at)


func ping_wheel_mouse(m: Vector2) -> void:
	_ping_wheel.set_mouse(m)


func close_ping_wheel() -> void:
	_ping_wheel.close()


func ping_wheel_open() -> bool:
	return _ping_wheel != null and _ping_wheel.visible


## The ally whose portrait or off-screen arrow is under
## screen point `m`, or null. Global abilities (Lagrange's W and R) aim there.
func ally_under(m: Vector2):
	if _portraits != null and _portraits.visible and _portraits.get_global_rect().has_point(m):
		var i: int = _portraits._index_at(m - _portraits.get_global_rect().position)
		if i >= 0:
			return _portraits._allies()[i]
	if _arrows != null:
		for a in _arrows.arrows():
			if m.distance_to(a.at) <= OffscreenArrows.RADIUS + 6.0:
				return a.unit
	return null


## World point under screen point `m` if it is over the minimap, else null
## (so a ping can be dropped on the minimap).
func minimap_point(m: Vector2):
	if _minimap == null or not _minimap.visible or not _minimap.get_global_rect().has_point(m):
		return null
	return _minimap.from_map(m - _minimap.get_global_rect().position)


## The HUD box under screen point `m` that a smart ping can announce
## (SmartPings): {kind, index, label}, or {} for none. Ability and spell
## boxes, item slots and objective timer rows.
func announce_under(m: Vector2) -> Dictionary:
	if _panel != null and _panel.is_visible_in_tree() and _panel.get_global_rect().has_point(m):
		var hit := _panel.announce_at(_panel.get_global_transform().affine_inverse() * m)
		if not hit.is_empty():
			hit["label"] = ""
			return hit
	if _items != null and _items.is_visible_in_tree():
		var slot := _items.slot_at(m)
		if slot >= 0:
			return {"kind": SmartPings.ITEM, "index": slot, "label": ""}
	if _objectives != null and _objectives.is_visible_in_tree():
		var label := _objectives.label_at(_objectives.get_global_transform().affine_inverse() * m)
		if label != "":
			return {"kind": SmartPings.OBJECTIVE, "index": 0, "label": SmartPings.objective_request(champ, label)}
	return {}


func _on_ping_shown(ping: Dictionary) -> void:
	notice(Pings.feed_text(ping), Pings.type_info(ping.type).color)


## Announces the utility quest's completion reward in the feed when the quest
## item turns into its upgrade. Reads the inventory, so it works online too.
func _watch_quest() -> void:
	var inv: Inventory = champ.inventory
	if inv == null:
		return
	var held := inv.find_effect("utility_quest")
	if held == null and _quest_item != null:
		var w := inv.ward_item()
		if w != null and w.id == _quest_item.upgrades_to:
			var reward := int(_quest_item.param("completion_gold", 0.0))
			notice("%s complete: %s%s unlocked" % [_quest_item.display_name,
					("+%d gold, " % reward) if reward > 0 else "", w.display_name], DarkRelay.GOLD)
	_quest_item = held


## The scoreboard keeps the final numbers (ClientWorld.open_clips).
func freeze_scores() -> void:
	_scores.freeze()


## Short message in the centered feed, e.g. why G did nothing.
func notice(text: String, col := Color(0.85, 0.87, 0.92)) -> void:
	if text == "":
		return
	if is_instance_valid(_post_game):
		_post_game.show_notice(text, col)
	elif _ending != null:
		_ending_notice = [text, col]
	elif text.ends_with(" team surrendered."):
		# The deciding notice precedes match_ended. Do not carry a much
		# earlier elimination through to the results of a three-team game.
		_surrender_notice = [text, col, Time.get_ticks_msec()]
	if _feed != null:
		_feed.add_line(text, col)


func _unhandled_input(event: InputEvent) -> void:
	# Nothing opens unseen behind the match ending.
	if MatchEnding.playing != null:
		return
	if Keybinds.pressed(event, "toggle_controls"):
		toggle_controls()
		get_viewport().set_input_as_handled()
		return
	if Keybinds.pressed(event, "playtest_note"):
		get_viewport().set_input_as_handled()
		open_playtest_note()
		return
	if Game.game_over or champ == null or not is_instance_valid(champ):
		return
	if Keybinds.pressed(event, "toggle_shop"):
		_shop.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and _shop.visible:
		_shop.hide()
		get_viewport().set_input_as_handled()


## Takes a screenshot and opens the playtest note box (the F3 key). Works any
## time in a match, after it ends too; one note every PlaytestReports.COOLDOWN seconds.
func open_playtest_note() -> void:
	if _note.is_open():
		return
	if _last_note_ms >= 0:
		var left := PlaytestReports.COOLDOWN - (Time.get_ticks_msec() - _last_note_ms) / 1000.0
		if left > 0.0:
			notice("You can send another playtest note in %d s." % ceili(left), Color(1.0, 0.8, 0.6))
			return
	_note.open(PlaytestNote.capture(get_viewport()))


## A chat line from the server (net/client_world.gd), ours included.
func chat_line(scope: int, team: int, sender: String, voyager: String, text: String) -> void:
	if _chat != null:
		_chat.my_name = _my_chat_name()
		_chat.add_message(scope, team, sender, voyager, text)


## The name the server puts on our chat lines (the name we joined with).
func _my_chat_name() -> String:
	if champ != null and is_instance_valid(champ) and champ.player_name != "":
		return champ.player_name
	return AccountSession.display_name() if AccountSession.signed_in() else PlayerProfile.player_name()


## The chat box sent a line (or quick line `quick`). Online it goes to the
## server, which sends it back to us with everyone else's copy. Offline only
## bots are here and they can't read, so it just shows in our log.
func _on_chat_send(scope: int, text: String, quick: int) -> void:
	if online:
		var net := DedicatedServer.instance(get_tree())
		if net.is_client():
			net.send_chat(scope, text, quick)
		else:
			_chat.add_system("Not connected: your message wasn't sent.")
		return
	var line := Chat.quick_line(quick) if quick >= 0 else text
	var team: int = champ.team if champ != null and is_instance_valid(champ) else Game.TEAM_BLUE
	var voyager: String = champ.data.display_name if champ != null and is_instance_valid(champ) else ""
	_chat.add_message(scope, team, _chat.my_name, voyager, line)


## Online the note goes to the server, which adds the player, Voyager, map
## and match time and saves it. Either way it is also saved on this computer
## and posted to the Discord feedback channel (core/playtest_relay.gd), which
## retries at the next launch if it couldn't send.
func _on_note_submitted(text: String, jpg: PackedByteArray) -> void:
	_last_note_ms = Time.get_ticks_msec()
	var details := {
		"Client build": FeedbackReport.game_version(),
		"Client OS": (OS.get_name() + " " + OS.get_version()).strip_edges(),
	}
	if online:
		var net := DedicatedServer.instance(get_tree())
		if net.is_client():
			net.send_playtest_note(text, jpg, details.duplicate())
			notice("Sending your playtest note...", DarkRelay.UI_LINE)
			_save_note_copy(text, details, jpg, "online match")
		else:
			notice("Not connected: the playtest note wasn't sent.", Color(1.0, 0.6, 0.5))
		return
	details["Player"] = AccountSession.display_name() if AccountSession.signed_in() else PlayerProfile.player_name()
	if champ != null and is_instance_valid(champ):
		details["Voyager"] = champ.data.display_name
		details["Team"] = Game.team_name(champ.team)
	details["Map"] = Game.map_name()
	details["Match time"] = PlaytestReports.clock_text(Game.match_time)
	details["Phase"] = "post-game" if Game.game_over else "offline match"
	details["Server build"] = "(offline)"
	var path := PlaytestReports.save(text, details, jpg)
	if path == "":
		notice("Couldn't save the playtest note.", Color(1.0, 0.6, 0.5))
	elif FeedbackReport.webhook_url() != "":
		notice("Playtest note saved and sent to the team.", DarkRelay.UI_LINE)
		PlaytestRelay.kick(get_tree())
	else:
		notice("Playtest note saved in %s" % ProjectSettings.globalize_path(path.get_base_dir()), DarkRelay.UI_LINE)


## Online: this computer's copy of a note the server also saves, so it can be
## posted to Discord with what the client knows.
func _save_note_copy(text: String, details: Dictionary, jpg: PackedByteArray, phase: String) -> void:
	details["Player"] = AccountSession.display_name() if AccountSession.signed_in() else PlayerProfile.player_name()
	if champ != null and is_instance_valid(champ):
		details["Voyager"] = champ.data.display_name
		details["Team"] = Game.team_name(champ.team)
	details["Map"] = Game.map_name()
	details["Match time"] = PlaytestReports.clock_text(Game.match_time)
	details["Phase"] = "post-game" if Game.game_over else phase
	if PlaytestReports.save(text, details, jpg) != "":
		PlaytestRelay.kick(get_tree())


## True while a button pressed on the minimap is still held (looking or
## steering from it), even if the mouse has since left it.
func minimap_busy() -> bool:
	return _minimap != null and _minimap.is_busy()


## True while the mouse is over a HUD panel that takes clicks, so the player
## controller doesn't steer the champion through the shop or item bar.
## Tests pass the spot `at`: a headless game has no mouse.
func mouse_over_ui(at := Vector2.INF) -> bool:
	var m := at if at != Vector2.INF else get_viewport().get_mouse_position()
	if _portraits != null and _portraits.visible and _portraits._has_point(_portraits.get_global_transform().affine_inverse() * m):
		return true
	for c in [_shop, _items, _panel, _minimap, _talents, _stat_points, _buffs, _relic_picker]:
		if c != null and c.visible and (c as Control).get_global_rect().has_point(m):
			return true
	# Bare metal of the console; the low rail lets clicks through.
	if _console != null and _console.is_visible_in_tree() and _console._has_point(m):
		return true
	if _quick_buy != null and _quick_buy.mouse_over(m):
		return true
	if _scores.over_flag():
		return true
	# The open chat box (closed, its log lets clicks through).
	if _chat != null and _chat.is_open() and _chat.get_global_rect().has_point(m):
		return true
	# The corner buttons (Send Note, Controls, Menu).
	for c in [_note_button, _controls_button, _menu_button]:
		if c != null and c.is_visible_in_tree() and c.get_global_rect().has_point(m):
			return true
	# Other click-taking panels (the surrender vote box and button).
	for c in get_tree().get_nodes_in_group(SurrenderBanner.HUD_CLICK_GROUP):
		if c is Control and c.is_visible_in_tree() and (c as Control).get_global_rect().has_point(m):
			return true
	# The Practice Range panel (ui/practice_panel.gd).
	if Game.practice != null and Game.practice.panel != null and Game.practice.panel.mouse_over():
		return true
	return false


## Left-click an item slot: open it in the shop (where it can be sold).
func _on_slot_left_clicked(slot: int) -> void:
	if Game.game_over:
		return
	_shop.open_slot(slot)


## Hovering an ability icon draws its range and shape on the ground around
## your Voyager; moving off it (or the ability changing rank) redraws or clears it.
func _update_range_preview() -> void:
	var a: AbilityData = _panel.hovered_ability() if _panel != null else null
	if _range_preview != null and (not is_instance_valid(_range_preview) or a == null or _range_preview.ability != a):
		if is_instance_valid(_range_preview):
			_range_preview.queue_free()
		_range_preview = null
	if a != null and _range_preview == null and Game.world != null and champ != null and is_instance_valid(champ):
		_range_preview = AbilityRangePreview.new()
		_range_preview.setup(champ, a)
		Game.world.add_child(_range_preview)


## Right-click an item slot: sell it if the shop is open, otherwise nothing.
func _on_slot_right_clicked(slot: int) -> void:
	if Game.game_over:
		return
	# Only sells while the shop is open: a stray right-click in a fight (a
	# move order that lands on the grid) never pops the shop up.
	if _shop.visible:
		_shop.sell_slot(slot)


## The item slot's hover Sell button (shown only while the shop is open).
func _on_slot_sell_pressed(slot: int) -> void:
	if not Game.game_over and _shop.visible:
		_shop.sell_slot(slot)


## An item was dragged onto another slot: swap them (an order, so it reaches
## the server online). Number keys follow the item.
func _on_slot_dropped(from: int, to: int) -> void:
	if champ != null and is_instance_valid(champ) and not Game.game_over:
		champ.order_swap_slots(from, to)


func _on_match_ended(winner_team: int) -> void:
	if MatchIntro.playing != null:
		MatchIntro.playing.finish()
	_shop.hide()
	_help_box.hide()
	if champ != null and is_instance_valid(champ) and Game.practice == null and not lesson_match:
		FirstMatches.finish(champ.data.resource_path.get_file().get_basename())
	_ending = MatchEnding.begin(get_tree(), winner_team)
	if _ending == null:
		_show_post_game(winner_team)
		return
	# The fall of the base and the winners first, then the results.
	if not _surrender_notice.is_empty() and Time.get_ticks_msec() - _surrender_notice[2] < 3000:
		_ending_notice = _surrender_notice
	hide()
	_ending.finished.connect(func(_results: bool) -> void:
		_ending = null
		_show_post_game(winner_team)
		# A frame later, when the panels under the results are put away.
		# The Top Plays, which may start right away, keep the HUD hidden.
		# So does the Summary, which covers the window.
		if _post_game.summary == null and (_post_game.plays == null or _post_game.plays.clips == null):
			get_tree().process_frame.connect(show, CONNECT_ONE_SHOT)
		if not _ending_notice.is_empty():
			_post_game.show_notice(_ending_notice[0], _ending_notice[1]))


## Once the screen is in the tree: the account XP the match paid.
func _follow_xp(screen: PostGameScreen, match_id: String) -> void:
	if is_instance_valid(screen):
		screen.follow_account(match_id)


## Builds the post-game screen. Offline the stats come from the simulation
## here; online from the server, which sent them with the result.
func _show_post_game(winner_team: int) -> void:
	var rows := []
	var net = get_tree().root.get_node_or_null(DedicatedServer.NODE_NAME) if online else null
	if net != null and not net.final_stats.is_empty():
		rows = net.final_stats
	else:
		rows = MatchStats.summary_rows(winner_team)
	var dim := ColorRect.new()
	dim.color = Color(DarkRelay.VOID, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_anchor(dim, 0, 0, 1, 1, 0, 0, 0, 0)
	_post_game = PostGameScreen.new()
	_post_game.winner_team = winner_team
	_post_game.online = online
	_post_game.match_seconds = Game.match_time
	if champ != null and is_instance_valid(champ):
		_post_game.my_team = champ.team
		_post_game.me_id = champ.get_meta("net_id") if champ.has_meta("net_id") else champ.get_instance_id()
	var sizes := {}
	for r in rows:
		sizes[r.team] = sizes.get(r.team, 0) + 1
	_post_game.map_name = MatchSetup.map_name(sizes.values().max() if not sizes.is_empty() else 1, Game.map_id)
	if net != null:
		_post_game.follow_results(net)
		_post_game.from_queue = net.queue_mode() != ""
		if not net.replaying and not net.spectating and net.queue_mode() == RankedMatch.RANKED:
			_post_game.follow_ranked.call_deferred(net.lobby.ranked)
	_post_game.reporting = Reports.look(net)
	if not online and FirstMatches.current > 0:
		_post_game.next_match = FirstMatches.stage()
	if net != null:
		for r: Dictionary in rows:
			for u in Game.units:
				if is_instance_valid(u) and u.is_champion and u.get_meta("net_id", -1) == int(r.id):
					r.player = Reports.player_of(u)
					r.person = Reports.person_on(u)
					r.left = u.player_name == ""
	_post_game.set_rows(rows)
	var mine := rows.filter(func(r: Dictionary) -> bool: return int(r.id) == _post_game.me_id)
	if net != null and not net.replaying and not net.spectating and AccountSession.signed_in() and not mine.is_empty() and not mine[0].get("card", []).is_empty() and mine[0].card[2] > 0:
		_follow_xp.call_deferred(_post_game, net.lobby.get("report", {}).get("match", ""))
	var scene := get_tree().get_first_node_in_group(AudioSettings.LEAVE_GROUP)
	_post_game.can_change_voyager = scene != null and scene.has_method("can_change_voyager") and scene.can_change_voyager()
	if scene != null:
		_post_game.play_again_pressed.connect(func() -> void:
			if is_instance_valid(scene) and scene.has_method("play_again"):
				scene.play_again())
		_post_game.change_voyager_pressed.connect(func() -> void:
			if is_instance_valid(scene) and scene.has_method("change_voyager"):
				scene.change_voyager())
		_post_game.main_menu_pressed.connect(func() -> void:
			if is_instance_valid(scene) and scene.has_method("leave_match"):
				scene.leave_match())
	_post_game.dimmer = dim
	_post_game.add_summary()
	add_child(_post_game)
	if not _surrender_notice.is_empty() and Time.get_ticks_msec() - _surrender_notice[2] < 3000:
		_post_game.show_notice(_surrender_notice[0], _surrender_notice[1])
	# The Summary and the Top Plays hide the HUD (ClientWorld.open_clips): what
	# belongs to the results moves to a layer of its own.
	var has_plays: bool = net != null and not net.replaying and (net.top_plays_coming or not net.top_plays.is_empty())
	if has_plays or _post_game.summary != null:
		var results := CanvasLayer.new()
		results.name = "Results"
		results.layer = layer
		add_child(results)
		for c: Control in [dim, _post_game, _scores, _chat, _note]:
			if c != null:
				c.reparent(results, false)
		if _post_game.summary != null:
			hide()
	if has_plays:
		_post_game.follow_top_plays(net)
	# Post-game chat ("gg") stays usable: the chat box, then the note box,
	# go back on top of the results.
	if _chat != null:
		_chat.move_to_front()
	if _note != null:
		_note.move_to_front()
	_post_game.visibility_changed.connect(func() -> void:
		dim.visible = _post_game.visible)
