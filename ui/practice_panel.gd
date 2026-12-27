class_name PracticePanel
extends CanvasLayer
## The Practice Range's Practice Tool (core/practice_range.gd), laid out like
## League's practice tool. Everything here only calls the range's public
## methods; the simulation lives in PracticeRange, TrainingDummy and
## PracticeLog.
##
## - The tool window down the left edge (Hide or F4 folds it to a tab), with
##   four tabs:
##   - Voyager: your portrait card (Change opens the Voyager select portrait
##     picker and swaps at once), level and gold steppers, Load Saved Build,
##     Clear Items, the cheats (No Cooldowns, Infinite Mana, Free Items,
##     Invulnerable, Lock Health At Full, Last-Hit Helper), actions (Refill,
##     Teleport, Revive, Reset Skills, Reset Cooldowns, Kill Self) and
##     Restart Range / Reset Everything.
##   - Game: the game clock (pause, fast-forward), minion waves (auto, now,
##     side, kind, freeze, ignore you, kill all), practice turrets, and the
##     damage meter switch.
##   - Dummies: place any dummy kind for either team at the cursor, the
##     settings new dummies get, the list of dummies on the deck (click one to
##     edit it), Reset, Default Row and Remove All.
##   - Bots: pick the next bot's Voyager, add it as an ally or enemy.
## - A time bar under the match clock: pause, +30 s, +1:00, Spawn Wave,
##   Restart.
## - The damage meter docked on the right (ui/practice_meter.gd).
## - A dummy's settings card (ui/practice_dummy_card.gd), opened from the
##   list or by Alt+clicking a dummy on the deck.
##
## Practice keys (rebindable, Settings > Key Bindings > Practice Range): F5
## Refill, F6 Teleport to the cursor, F7 Place Dummy, F8 Spawn Wave,
## Shift+F4 Damage Meter.
##
## Every control has focus turned off, so Q, W, E, R and Space never press a
## panel button by accident.

const WIDTH := 436.0
const TOP := 60.0
const REFRESH := 0.25
const COL_DIM := DarkRelay.TEXT_2
const RANDOM := "Random Voyager"
const PORTRAIT := 56.0
const ROW_ICON := 20.0
const TABS := ["Voyager", "Game", "Dummies", "Bots"]
## Names of the wave sides and kinds (PracticeRange.wave_side / wave_kind).
const SIDES := ["Both Sides", "Ally Only", "Enemy Only"]
const WAVE_KINDS := ["Normal", "With Cannon", "Super"]
const LABEL_W := 64.0
## Waits this long after the last slider move before applying it.
const SETTLE := 0.45

var practice = null
## The match HUD (for notices and its own click areas).
var hud = null
var meter_view: PracticeMeter = null
var _box: PanelContainer
var _tab: Button
var _scroll: ScrollContainer
var _pages: Array = []
var _tab_buttons: Array = []
var _voyagers: Array = []
## Your Voyager's card and the bot pick's card (portrait + name + class).
var _me_card: Dictionary = {}
var _bot_card: Dictionary = {}
## The Voyager the next added bot plays (index in _voyagers), or -1 for Random.
var _bot_choice := -1
## The open portrait picker (BotVoyagerPicker), if any.
var _picker: Control = null
var _level_num: Label
var _max_button: Button
var _gold_num: Label
var _builds: OptionButton
var _checks := {}
var _key_version := Keybinds.version
var _key_label: Label
var _key_buttons := {}
var _clock: Label
var _pause_buttons: Array = []
var _timebar: PanelContainer
var _dummy_list: VBoxContainer
var _dummy_head: Label
var _dummy_rows: Array = []
var _dummy_sig := "?"
var _place_chips: Array = []
var _team_chips: Array = []
var _new_sliders := {}
var _card: PracticeDummyCard = null
## Waiting for a click on the deck: "" (no), "dummy" or "teleport".
var picking := ""
var _pick_hint: Label
var _refresh := 0.0
var _pending := {}
## Panel open (not folded) and the open tab, remembered across reloads.
static var open := true
static var tab := 0
## Kind and team the next placed dummy gets.
static var place_kind := TrainingDummy.Kind.FIGHTER
static var place_team := 1  # Game.TEAM_RED


func _ready() -> void:
	layer = 6
	_voyagers = ChampionSelect.find_champions()
	_build()
	_build_timebar()
	meter_view = PracticeMeter.new()
	meter_view.practice = practice
	meter_view.panel = self
	add_child(meter_view)
	meter_view.visible = PracticeMeter.shown
	_pick_hint = DarkRelay.label("", DarkRelay.FS_BODY, DarkRelay.SIGNAL)
	_pick_hint.add_theme_stylebox_override("normal", DarkRelay.panel_style(Color(DarkRelay.WARN, 0.6), 1, DarkRelay.R_CHIP))
	_pick_hint.visible = false
	add_child(_pick_hint)
	_box.visible = open
	_tab.visible = not open
	_show_tab(tab)
	if is_instance_valid(hud) and is_instance_valid(hud._shop):
		hud._shop.visibility_changed.connect(_sync_shop)
		_sync_shop()


func _sync_shop() -> void:
	visible = not hud._shop.visible
	if not visible:
		_close_picker()
		_end_pick()


func show_panel() -> void:
	open = true
	_box.visible = true
	_tab.visible = false


func toggle() -> void:
	open = not open
	_box.visible = open
	_tab.visible = not open


## True when the mouse is over the tool, the time bar, the meter, a dummy
## card or the picker (the HUD asks, so a click here never moves your Voyager).
func mouse_over() -> bool:
	if not visible:
		return false
	var m := _box.get_viewport().get_mouse_position()
	if _picker != null:
		return true
	for c in [_box, _tab, _timebar, meter_view, _card]:
		if c != null and is_instance_valid(c) and c.visible and (c as Control).get_global_rect().has_point(m):
			return true
	return false


# ------------------------------------------------------------ input

func _input(event: InputEvent) -> void:
	if not visible or Audio.settings_open() or is_instance_valid(_picker):
		return
	# A pending pick (place a dummy, teleport) takes the next click on the deck.
	# The wheel still zooms; only a left or right click ends the pick.
	if picking != "" and event is InputEventMouseButton and event.pressed \
			and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		get_viewport().set_input_as_handled()
		if event.button_index == MOUSE_BUTTON_LEFT and not _over_ui():
			_finish_pick(_ground())
		else:
			_end_pick()
		return
	if picking != "" and event.is_action_pressed("main_menu"):
		get_viewport().set_input_as_handled()
		_end_pick()
		return
	# Alt + click a dummy on the deck opens its settings card.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and event.alt_pressed and not _over_ui() and practice != null and practice.has_method("dummy_near"):
		var d = practice.dummy_near(_ground(), 2.0)
		if d != null:
			get_viewport().set_input_as_handled()
			open_dummy_card(d)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or Audio.settings_open() or is_instance_valid(_picker):
		return
	if Keybinds.pressed(event, "practice_meter"):
		get_viewport().set_input_as_handled()
		set_meter_shown(not PracticeMeter.shown)
	elif Keybinds.pressed(event, "practice_panel"):
		get_viewport().set_input_as_handled()
		toggle()
	elif Keybinds.pressed(event, "practice_refill"):
		get_viewport().set_input_as_handled()
		_act("refill")
	elif Keybinds.pressed(event, "practice_teleport"):
		get_viewport().set_input_as_handled()
		_act("teleport_to", [_ground()])
	elif Keybinds.pressed(event, "practice_place_dummy"):
		get_viewport().set_input_as_handled()
		_place_dummy_at(_ground())
	elif Keybinds.pressed(event, "practice_spawn_wave"):
		get_viewport().set_input_as_handled()
		_act("spawn_wave_now")


## The deck point under the mouse.
func _ground() -> Vector3:
	var cam = Game.camera
	if cam != null and is_instance_valid(cam) and cam.has_method("mouse_ground_point"):
		return cam.mouse_ground_point()
	return Vector3.ZERO


func _over_ui() -> bool:
	if mouse_over():
		return true
	return hud != null and is_instance_valid(hud) and hud.mouse_over_ui()


## Waits for a click on the deck to place a dummy ("dummy") or teleport
## ("teleport"). Right-click or Esc cancels.
func start_pick(what: String) -> void:
	picking = what
	_pick_hint.text = "  %s: Click The Deck. Right-Click Or Esc Cancels.  " % ("Place Dummy" if what == "dummy" else "Teleport")
	_pick_hint.visible = true


func _finish_pick(p: Vector3) -> void:
	var what := picking
	_end_pick()
	if what == "dummy":
		_place_dummy_at(p)
	elif what == "teleport":
		_act("teleport_to", [p])


func _end_pick() -> void:
	picking = ""
	_pick_hint.visible = false


func _place_dummy_at(p: Vector3) -> void:
	if practice == null or not practice.has_method("place_dummy"):
		return
	var s := new_dummy_settings()
	var d = practice.place_dummy(s, p)
	if d == null:
		_notice("The deck holds 16 dummies at most. Remove one first.")
	_dummy_sig = "?"


# ------------------------------------------------------------ per frame

func _process(delta: float) -> void:
	if _key_version != Keybinds.version:
		_key_version = Keybinds.version
		_key_label.text = Keybinds.labels("practice_panel")
		var tips := _tips()
		for button in _key_buttons.keys():
			if not is_instance_valid(button):
				_key_buttons.erase(button)
				continue
			button.tooltip_text = tips[_key_buttons[button]]
		_tab.tooltip_text = tips["Practice Tool"]
		_checks.free_items.tooltip_text = tips["Free Items"]
		_checks.last_hit_helper.tooltip_text = tips["Last-Hit Helper"]
		_checks.meter.tooltip_text = tips["Meter"]
	for k in _pending.keys():
		_pending[k] -= delta
		if _pending[k] <= 0.0:
			_pending.erase(k)
			_apply(k)
	if _pick_hint.visible:
		_pick_hint.position = get_viewport().get_mouse_position() + Vector2(18, 18)
	# Show levels earned from XP before the next stepper click.
	if _box.visible and practice != null and is_instance_valid(practice.player) and _level_num.text != str(practice.player.level):
		_level_num.text = str(practice.player.level)
	_refresh -= delta
	if _refresh > 0.0:
		return
	_refresh = REFRESH
	_update_clock()
	if _box.visible:
		_update_labels()
		if tab == 2:
			_update_dummy_list()


# ------------------------------------------------------------- building

func _build() -> void:
	_tab = Button.new()
	_tab.text = "Practice Tool"
	_tab.name = "PracticeTab"
	_tab.tooltip_text = _tips()["Practice Tool"]
	_tab.focus_mode = Control.FOCUS_NONE
	_tab.position = Vector2(8, TOP)
	_tab.pressed.connect(show_panel)
	add_child(_tab)

	_box = PanelContainer.new()
	_box.name = "PracticePanel"
	_box.add_theme_stylebox_override("panel", DarkRelay.window_style())
	_box.position = Vector2(6, TOP)
	_box.custom_minimum_size = Vector2(WIDTH, 0)
	add_child(_box)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, DarkRelay.SP_3)
	_box.add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", DarkRelay.SP_2)
	margin.add_child(outer)

	var head := HBoxContainer.new()
	outer.add_child(head)
	var title := DarkRelay.title_label("Practice Tool", DarkRelay.FS_TITLE, DarkRelay.UI_LINE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var key := DarkRelay.label(Keybinds.labels("practice_panel"), DarkRelay.FS_MICRO, DarkRelay.TEXT_2)
	_key_label = key
	key.add_theme_stylebox_override("normal", DarkRelay.inset_style(DarkRelay.R_CHIP))
	key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(key)
	var hide_button := _small_button("Hide", toggle)
	hide_button.name = "PracticeHide"
	head.add_child(hide_button)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", DarkRelay.SP_1)
	outer.add_child(tabs)
	var group := ButtonGroup.new()
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.name = "PracticeTab" + TABS[i]
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = DarkRelay.H_MD
		b.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
		b.pressed.connect(_show_tab.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(WIDTH - 2 * DarkRelay.SP_3, 0)
	outer.add_child(_scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(pages)
	for builder in [_build_voyager_page, _build_game_page, _build_dummies_page, _build_bots_page]:
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", DarkRelay.SP_2)
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pages.add_child(page)
		builder.call(page)
		_pages.append(page)
	_fit_height()
	get_viewport().size_changed.connect(_fit_height)
	_update_labels()


func _show_tab(i: int) -> void:
	tab = clampi(i, 0, TABS.size() - 1)
	for k in _pages.size():
		_pages[k].visible = k == tab
		_tab_buttons[k].set_pressed_no_signal(k == tab)
	if tab == 0:
		_fill_builds()
	if tab == 2:
		_dummy_sig = "?"
		_update_dummy_list()
	_fit_height.call_deferred()


func _build_voyager_page(col: VBoxContainer) -> void:
	col.add_child(_section("Your Voyager"))
	_me_card = _voyager_card("Change", "Pick any Voyager; the range swaps to it at once", open_voyager_picker)
	_me_card.box.name = "PracticeVoyager"
	col.add_child(_me_card.box)
	_show_card(_me_card, _current_index())

	col.add_child(_section("Level And Gold"))
	var lv := _row()
	lv.add_child(_fixed_label("Level"))
	lv.add_child(_small_button("-", func() -> void: _step_level(-1)))
	_level_num = DarkRelay.title_label("1", DarkRelay.FS_SUB, DarkRelay.SIGNAL)
	_level_num.custom_minimum_size.x = 40
	_level_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(_level_num)
	lv.add_child(_small_button("+", func() -> void: _step_level(1)))
	lv.add_child(_spacer())
	lv.add_child(_small_button("Level 1", func() -> void: _set_level(1)))
	_max_button = _small_button("Max (%d)" % Champion.max_level(), func() -> void: _set_level(Champion.max_level()))
	lv.add_child(_max_button)
	col.add_child(lv)

	var gold := _row()
	gold.add_child(_fixed_label("Gold"))
	_gold_num = DarkRelay.title_label("0", DarkRelay.FS_SUB, DarkRelay.GOLD)
	_gold_num.custom_minimum_size.x = 80
	gold.add_child(_gold_num)
	gold.add_child(_spacer())
	gold.add_child(_small_button("+1,000", func() -> void: _act("add_gold", [1000])))
	gold.add_child(_small_button("+5,000", func() -> void: _act("add_gold", [5000])))
	gold.add_child(_small_button("Reset", func() -> void: _act("reset_gold")))
	col.add_child(gold)

	var build := _row()
	build.add_child(_fixed_label("Build"))
	_builds = OptionButton.new()
	_builds.name = "PracticeBuilds"
	_builds.focus_mode = Control.FOCUS_NONE
	_builds.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_builds.fit_to_longest_item = false
	_builds.clip_text = true
	_builds.tooltip_text = "Buy one of your saved builds (Items And Builds screen) for free"
	_builds.item_selected.connect(_on_build_picked)
	build.add_child(_builds)
	build.add_child(_small_button("Clear Items", func() -> void: _act("clear_items")))
	col.add_child(build)

	col.add_child(_section("Cheats"))
	var grid := _grid(2)
	grid.add_child(_check("no_cooldowns", "No Cooldowns", func(on: bool) -> void: PracticeRange.no_cooldowns = on,
		"Abilities, spells and item actives are ready again the moment you use them"))
	grid.add_child(_check("infinite_mana", "Infinite Mana", func(on: bool) -> void: PracticeRange.infinite_mana = on,
		"Mana stays full"))
	grid.add_child(_check("free_items", "Free Items", func(on: bool) -> void: practice.set_free_items(on),
		_tips()["Free Items"]))
	grid.add_child(_check("invulnerable", "Invulnerable", func(on: bool) -> void: _act("set_invulnerable", [on]),
		"You take no damage"))
	grid.add_child(_check("lock_health", "Lock Health", func(on: bool) -> void: _act("set_lock_health", [on]),
		"Damage still lands (and shows on the meter) but your health refills at once"))
	grid.add_child(_check("last_hit_helper", "Last-Hit Helper", func(on: bool) -> void: Game.last_hit_helper = on,
		_tips()["Last-Hit Helper"]))
	col.add_child(grid)

	col.add_child(_section("Actions"))
	var acts := _grid(3)
	acts.add_child(_wide_button("Refill", func() -> void: _act("refill")))
	acts.add_child(_wide_button("Teleport", func() -> void: start_pick("teleport")))
	acts.add_child(_wide_button("Revive", func() -> void: _act("revive")))
	acts.add_child(_wide_button("Reset Skills", func() -> void: _act("reset_skills")))
	acts.add_child(_wide_button("Reset Cooldowns", _reset_cooldowns))
	acts.add_child(_wide_button("Kill Self", func() -> void: _act("kill_self")))
	col.add_child(acts)

	col.add_child(_section("Range"))
	var range_row := _grid(2)
	range_row.add_child(_wide_button("Restart Range", func() -> void: practice.restart()))
	var reset := _wide_button("Reset Everything", func() -> void: _act("reset_everything"))
	reset.add_theme_color_override("font_color", Color("FFB0AB"))
	range_row.add_child(reset)
	col.add_child(range_row)


func _build_game_page(col: VBoxContainer) -> void:
	col.add_child(_section("Game Clock"))
	var clock_row := _row()
	_clock = DarkRelay.title_label("00:00", DarkRelay.FS_DISPLAY, DarkRelay.SIGNAL)
	_clock.custom_minimum_size.x = 96
	clock_row.add_child(_clock)
	clock_row.add_child(_spacer())
	var pause := _small_button("Pause", _toggle_pause)
	_pause_buttons.append(pause)
	clock_row.add_child(pause)
	clock_row.add_child(_small_button("+0:30", func() -> void: _act("fast_forward", [30.0])))
	clock_row.add_child(_small_button("+1:00", func() -> void: _act("fast_forward", [60.0])))
	clock_row.add_child(_small_button("+5:00", func() -> void: _act("fast_forward", [300.0])))
	col.add_child(clock_row)
	col.add_child(_note("Fast-forward ages the match: later waves get their later-game minions and cannons, and time-based income catches up."))

	col.add_child(_section("Minion Waves"))
	var grid := _grid(2)
	grid.add_child(_check("auto_waves", "Auto Waves", func(on: bool) -> void: _act("set_auto_waves", [on]),
		"A wave leaves each end every 30 seconds of game time"))
	grid.add_child(_check("freeze_minions", "Freeze Minions", func(on: bool) -> void: _act("set_freeze_minions", [on]),
		"Minions stand still and stop attacking, for last-hit practice"))
	grid.add_child(_check("minions_ignore_you", "Minions Ignore You", func(on: bool) -> void: _act("set_minions_ignore_you", [on]),
		"Minions never attack you"))
	col.add_child(grid)
	col.add_child(_chip_row("Spawn", SIDES, "wave_side", func(i: int) -> void: practice.set("wave_side", i)))
	col.add_child(_chip_row("Wave", WAVE_KINDS, "wave_kind", func(i: int) -> void: practice.set("wave_kind", i)))
	var wave_row := _grid(2)
	var now := _wide_button("Spawn Wave Now", func() -> void: _act("spawn_wave_now"))
	DarkRelay.make_primary(now)
	wave_row.add_child(now)
	wave_row.add_child(_wide_button("Kill All Minions", func() -> void: _act("kill_all_minions")))
	col.add_child(wave_row)
	col.add_child(_note("Waves walk the deck from each end and meet in the middle: practice last hits, freezing, slow pushes and wave clear."))

	col.add_child(_section("Turrets"))
	var turrets := _grid(2)
	turrets.add_child(_check("practice_turrets", "Practice Turrets", func(on: bool) -> void: _act("set_practice_turrets", [on]),
		"One ally and one enemy turret near the ends of the deck, for dive and turret-aggro practice"))
	turrets.add_child(_check("turrets_never_die", "Turrets Never Die", func(on: bool) -> void: _act("set_turrets_never_die", [on]),
		"Practice turrets refill instead of falling"))
	col.add_child(turrets)

	col.add_child(_section("Damage Meter"))
	var meter_row := _grid(2)
	var shown := CheckBox.new()
	shown.text = "Show Damage Meter"
	shown.button_pressed = PracticeMeter.shown
	shown.focus_mode = Control.FOCUS_NONE
	shown.tooltip_text = _tips()["Meter"]
	shown.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	shown.toggled.connect(set_meter_shown)
	_checks["meter"] = shown
	meter_row.add_child(shown)
	meter_row.add_child(_wide_button("Reset Meter", func() -> void: practice.meter.reset()))
	col.add_child(meter_row)


func _build_dummies_page(col: VBoxContainer) -> void:
	col.add_child(_section("Place A Dummy"))
	var kinds := HFlowContainer.new()
	kinds.add_theme_constant_override("h_separation", DarkRelay.SP_1)
	kinds.add_theme_constant_override("v_separation", DarkRelay.SP_1)
	var kind_group := ButtonGroup.new()
	for k in TrainingDummy.NAMES.size():
		var chip := _chip(dummy_name(k), kind_group, k == place_kind)
		chip.icon = _dot(TrainingDummy.TINTS[k])
		chip.pressed.connect(func() -> void: place_kind = k)
		kinds.add_child(chip)
		_place_chips.append(chip)
	col.add_child(kinds)
	var team_row := _row()
	var team_group := ButtonGroup.new()
	for t in [Game.TEAM_RED, Game.TEAM_BLUE]:
		var chip := _chip("Enemy" if t == Game.TEAM_RED else "Ally", team_group, t == place_team)
		chip.icon = _dot(Game.team_color(t))
		chip.pressed.connect(func() -> void: place_team = t)
		team_row.add_child(chip)
		_team_chips.append(chip)
	team_row.add_child(_spacer())
	var place := _small_button("Place At Cursor", func() -> void: start_pick("dummy"))
	place.name = "PracticePlaceDummy"
	DarkRelay.make_primary(place)
	team_row.add_child(place)
	col.add_child(team_row)

	col.add_child(_section("New Dummy Settings"))
	var d: Dictionary = _defaults()
	for spec in PracticeDummyCard.SLIDERS:
		var key: String = spec[0]
		var row := PracticeDummyCard.slider_row(spec, float(d.get(key, spec[2])), func(v: float) -> void:
			_new_sliders[key].value_label.text = PracticeDummyCard.value_text(key, v)
			_pending["new_" + key] = SETTLE)
		_new_sliders[key] = row
		col.add_child(row.box)
	var flags := _grid(2)
	flags.add_child(_check("dummies_cast", "Dummies Cast At You", func(on: bool) -> void: PracticeRange.dummies_cast = on,
		"Every dummy fires a Training Bolt (an enemy ability) at you within 10 m, for passives that need enemy ability hits, like Accretor's. Fights Back dummies always do"))
	var walks := CheckBox.new()
	walks.text = "New Dummies Walk"
	walks.button_pressed = bool(d.get("walks", false))
	walks.focus_mode = Control.FOCUS_NONE
	walks.tooltip_text = "New dummies strafe side to side (Moving dummies always do)"
	walks.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	walks.toggled.connect(func(on: bool) -> void: _set_default("walks", on))
	flags.add_child(walks)
	col.add_child(flags)

	_dummy_head = DarkRelay.caps_label("On The Deck", DarkRelay.UI_LINE)
	col.add_child(_dummy_head)
	_dummy_list = VBoxContainer.new()
	_dummy_list.add_theme_constant_override("separation", DarkRelay.SP_1)
	col.add_child(_dummy_list)
	var buttons := _grid(3)
	buttons.add_child(_wide_button("Reset Dummies", func() -> void: practice.reset_dummies()))
	buttons.add_child(_wide_button("Default Row", func() -> void:
		_act("restore_default_row")
		_dummy_sig = "?"))
	var remove := _wide_button("Remove All", func() -> void:
		_act("remove_all_dummies")
		_dummy_sig = "?")
	remove.add_theme_color_override("font_color", Color("FFB0AB"))
	buttons.add_child(remove)
	col.add_child(buttons)
	col.add_child(_note("Click a dummy in the list, or Alt+Click it on the deck, to change its settings."))


func _build_bots_page(col: VBoxContainer) -> void:
	col.add_child(_section("Bots (Normal Bot AI)"))
	_bot_card = _voyager_card("Pick", "Pick the Voyager the next bot plays (Random = one not already on the deck)", open_bot_picker)
	_bot_card.box.name = "PracticeBotPick"
	col.add_child(_bot_card.box)
	_show_card(_bot_card, _bot_choice)
	var bot_row := _grid(3)
	bot_row.add_child(_wide_button("Add Ally", func() -> void: _add_bot(Game.TEAM_BLUE)))
	bot_row.add_child(_wide_button("Add Enemy", func() -> void: _add_bot(Game.TEAM_RED)))
	bot_row.add_child(_wide_button("Remove Bots", func() -> void: practice.clear_bots()))
	col.add_child(bot_row)
	col.add_child(_note("Bots join at your level and play with the normal bot AI, so you can try combos and pair bonds."))


## The small bar under the match clock: Pause, +30 s, +1:00, Spawn Wave, Restart.
func _build_timebar() -> void:
	_timebar = PanelContainer.new()
	_timebar.name = "PracticeTimeBar"
	_timebar.add_theme_stylebox_override("panel", DarkRelay.window_style(DarkRelay.R_CTL))
	add_child(_timebar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_1)
	_timebar.add_child(row)
	var pause := _small_button("Pause", _toggle_pause)
	_pause_buttons.append(pause)
	row.add_child(pause)
	row.add_child(_small_button("+0:30", func() -> void: _act("fast_forward", [30.0])))
	row.add_child(_small_button("+1:00", func() -> void: _act("fast_forward", [60.0])))
	row.add_child(_small_button("Spawn Wave", func() -> void: _act("spawn_wave_now")))
	row.add_child(_small_button("Restart", func() -> void: practice.restart()))
	_place_timebar()
	get_viewport().size_changed.connect(_place_timebar)


func _place_timebar() -> void:
	var w := get_viewport().get_visible_rect().size.x
	_timebar.reset_size()
	_timebar.position = Vector2(round((w - _timebar.size.x) * 0.5), 62)


## Fits the open tab (scrolling past the most room there is: the tool
## ends above the item slots and stat pickers, lower left).
func _fit_height() -> void:
	if _scroll == null or _pages.is_empty():
		return
	var h := get_viewport().get_visible_rect().size.y
	var room := maxf(240.0, h - TOP - 250.0)
	var need: float = _pages[tab].get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = minf(need, room)
	_box.reset_size()


# --------------------------------------------------------------- pieces

func _caption(text: String) -> Label:
	return DarkRelay.label(text, DarkRelay.FS_BODY, COL_DIM)


func _fixed_label(text: String) -> Label:
	var l := _caption(text)
	l.custom_minimum_size.x = LABEL_W
	return l


func _note(text: String) -> Label:
	var l := DarkRelay.label(text, DarkRelay.FS_SMALL, DarkRelay.TEXT_3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDTH - 40
	return l


func _row() -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", DarkRelay.SP_1)
	return r


func _grid(cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", DarkRelay.SP_1)
	g.add_theme_constant_override("v_separation", DarkRelay.SP_1)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g


func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c



## Tooltips of the tool's buttons, by label (kept out of the button calls,
## where the Title Case check reads every string as a label).
func _tips() -> Dictionary:
	return {
		"Practice Tool": "Open the Practice Tool. Key: %s" % Keybinds.labels("practice_panel"),
		"Free Items": "The shop (%s) opens anywhere on the deck and you always have the gold for anything" % Keybinds.labels("toggle_shop"),
		"Last-Hit Helper": "Marks a minion your next basic attack would kill. Key: %s" % Keybinds.labels("toggle_last_hit_helper"),
		"Meter": "The meter docked on the right. Key: %s" % Keybinds.labels("practice_meter"),
		"-": "One level down",
		"+": "One level up (skill points to spend as usual)",
		"Reset": "Gold back to 0",
		"Refill": "Full health and mana. Key: %s" % Keybinds.labels("practice_refill"),
		"Teleport": "Click the deck to jump there. Key (to the cursor): %s" % Keybinds.labels("practice_teleport"),
		"Revive": "Come back to life at once",
		"Reset Skills": "Refunds every skill point so you can level your abilities in a new order",
		"Reset Cooldowns": "Everything ready again, once",
		"Kill Self": "Die now (to practice respawns and revives)",
		"Restart Range": "Reloads the range and keeps your Voyager, level, items, bots, dummies and settings",
		"Reset Everything": "Level 1, no items, gold, bots or extra dummies, every cheat off",
		"Pause": "Stops the clock, the waves and the minions. You, dummies and bots keep going",
		"Spawn Wave Now": "Key: %s" % Keybinds.labels("practice_spawn_wave"),
		"Place At Cursor": "Then click the deck. Key (at the cursor): %s" % Keybinds.labels("practice_place_dummy"),
		"Reset Dummies": "Every dummy back home at full health",
		"Default Row": "Back to one dummy of each kind in a row",
		"+0:30": "Fast-forward the game clock 30 seconds",
		"+1:00": "Fast-forward the game clock a minute",
		"+5:00": "Fast-forward the game clock five minutes",
		"Spawn Wave": "Key: %s" % Keybinds.labels("practice_spawn_wave"),
		"Restart": "Restart the range, keeping everything you set",
		"X": "Remove this dummy",
		"Level 1": "Back to level 1",
		"Clear Items": "Sells nothing back: just empties your item slots",
		"Hide": "Fold the Practice Tool to a small tab. Key: %s" % Keybinds.labels("practice_panel"),
	}

func _small_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = _tips().get(text, "")
	if text in ["Refill", "Teleport", "Spawn Wave Now", "Place At Cursor", "Spawn Wave", "Hide"]:
		_key_buttons[b] = text
	b.custom_minimum_size.y = DarkRelay.H_SM
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	b.pressed.connect(cb)
	return b


func _wide_button(text: String, cb: Callable) -> Button:
	var b := _small_button(text, cb)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## A cheat or setting checkbox; `key` names the PracticeRange flag it shows.
func _check(key: String, text: String, cb: Callable, tip: String) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = _flag(key)
	c.focus_mode = Control.FOCUS_NONE
	c.tooltip_text = tip
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_theme_font_size_override("font_size", DarkRelay.FS_BODY)
	c.toggled.connect(cb)
	_checks[key] = c
	return c


func _chip(text: String, group: ButtonGroup, on: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = group
	b.button_pressed = on
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = DarkRelay.H_SM
	b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
	return b


## A labeled row of chips; `key` is the PracticeRange index it shows.
func _chip_row(caption: String, names: Array, key: String, cb: Callable) -> HBoxContainer:
	var row := _row()
	row.add_child(_fixed_label(caption))
	var group := ButtonGroup.new()
	var current := int(practice.get(key)) if practice != null and practice.get(key) != null else 0
	for i in names.size():
		var chip := _chip(names[i], group, i == current)
		chip.pressed.connect(func() -> void:
			if practice != null:
				cb.call(i))
		row.add_child(chip)
	return row


## A small colored dot (chip icons).
static func _dot(c: Color) -> Texture2D:
	var img := Image.create(10, 10, false, Image.FORMAT_RGBA8)
	for x in 10:
		for y in 10:
			var r := Vector2(x - 4.5, y - 4.5).length()
			img.set_pixel(x, y, Color(c, clampf(4.6 - r, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## A small caps section header with a thin rule under it.
func _section(text: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l := DarkRelay.caps_label(text.to_upper(), DarkRelay.UI_LINE)
	box.add_child(l)
	var rule := ColorRect.new()
	rule.color = Color(DarkRelay.UI_LINE, 0.25)
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(rule)
	return box


## A Voyager card: portrait, name, class line and a button that opens a picker.
## Returns {box, portrait, name, info, button}.
func _voyager_card(button_text: String, tip: String, cb: Callable) -> Dictionary:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", DarkRelay.inset_style())
	box.tooltip_text = tip
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", DarkRelay.SP_3)
	box.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", DarkRelay.panel_style(Color(DarkRelay.UI_LINE, 0.5), 1, DarkRelay.R_CHIP))
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(frame)
	var portrait := AbilityIcons.rect(null, PORTRAIT)
	frame.add_child(portrait)
	var unknown := DarkRelay.title_label("?", DarkRelay.FS_DISPLAY, DarkRelay.TEXT_3)
	unknown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unknown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	unknown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(unknown)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	var name_l := DarkRelay.label("", DarkRelay.FS_SUB, DarkRelay.SIGNAL)
	name_l.clip_text = true
	text.add_child(name_l)
	var info := DarkRelay.label("", DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
	info.clip_text = true
	text.add_child(info)
	var b := _small_button(button_text, cb)
	b.tooltip_text = tip
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(76, DarkRelay.H_SM)
	DarkRelay.make_primary(b)
	row.add_child(b)
	return {"box": box, "portrait": portrait, "unknown": unknown, "name": name_l, "info": info, "button": b}


## Shows Voyager `index` (in _voyagers) on `card`, or Random for -1.
func _show_card(card: Dictionary, index: int) -> void:
	if index < 0 or index >= _voyagers.size():
		card.portrait.texture = null
		card.unknown.visible = true
		card.name.text = RANDOM
		card.info.text = "Any Voyager not already on the deck"
		return
	var d: ChampionData = _voyagers[index]
	card.portrait.texture = AbilityIcons.portrait(d)
	card.unknown.visible = false
	card.name.text = d.display_name
	card.info.text = "%s · %s" % [d.champion_class, d.title] if d.title != "" else d.champion_class


# ------------------------------------------------------ Voyager pickers

## Index of the Voyager you play now in _voyagers (-1 when unknown).
func _current_index() -> int:
	if practice == null or practice.player == null or practice.player.data == null:
		return -1
	for i in _voyagers.size():
		if _voyagers[i].resource_path == practice.player.data.resource_path:
			return i
	return -1


## Opens the portrait picker to swap your Voyager (Auto = a random one).
func open_voyager_picker() -> void:
	_open_picker("Practice As", _current_index(), "Random", "Click a Voyager to swap to it. The range keeps your settings, items and bots.",
		func(index: int) -> void:
			if practice == null:
				return
			var d: ChampionData = _voyagers[index] if index >= 0 else _random_free()
			if d != null:
				practice.swap_to(d))


## Opens the portrait picker for the next bot's Voyager (Auto = Random).
func open_bot_picker() -> void:
	_open_picker("Pick A Voyager For The Next Bot", _bot_choice, "Random", "Click a Voyager, then Add Ally or Add Enemy.",
		func(index: int) -> void:
			_bot_choice = index
			_show_card(_bot_card, _bot_choice))


func _open_picker(heading: String, current: int, auto_name: String, hint: String, on_pick: Callable) -> void:
	_close_picker()
	var picker := BotVoyagerPicker.new()
	_picker = picker
	add_child(picker)
	var taken := []
	taken.resize(_voyagers.size())
	taken.fill(false)
	picker.setup(heading, _voyagers, taken, current, auto_name, hint)
	picker.chosen.connect(func(index: int) -> void:
		_close_picker()
		on_pick.call(index))
	picker.cancelled.connect(_close_picker)


func _close_picker() -> void:
	if _picker != null:
		_picker.queue_free()
		_picker = null


## Any Voyager not already on the deck (any at all when every one is).
func _random_free() -> ChampionData:
	if _voyagers.is_empty():
		return null
	var used: Array = practice.voyagers_in_play().map(func(x): return x.resource_path) if practice != null else []
	var free := _voyagers.filter(func(x): return not used.has(x.resource_path))
	return (free if not free.is_empty() else _voyagers).pick_random()


# ------------------------------------------------------------- actions

## Calls the range's `method` with `args` if it has it (false if not).
func _act(method: String, args := []) -> bool:
	if practice == null or not practice.has_method(method):
		push_warning("Practice Range: %s is not available" % method)
		return false
	practice.callv(method, args)
	_refresh = 0.0
	return true


## A PracticeRange setting (static var) as a bool; false when it doesn't exist.
func _flag(key: String) -> bool:
	if key == "last_hit_helper":
		return Game.last_hit_helper
	if practice == null:
		return false
	return practice.get(key) == true


func _notice(text: String) -> void:
	if hud != null and is_instance_valid(hud) and hud.has_method("notice"):
		hud.notice(text)


func _step_level(by: int) -> void:
	if practice != null and practice.player != null:
		_set_level(practice.player.level + by)


func _set_level(lv: int) -> void:
	if practice != null and practice.player != null and lv != practice.player.level:
		practice.set_level(lv)
		# Rapid presses can fit inside one periodic label refresh.
		_level_num.text = str(practice.player.level)


func _reset_cooldowns() -> void:
	_act("reset_cooldowns")


func _toggle_pause() -> void:
	_act("set_clock_paused", [not _flag("clock_paused")])


func set_meter_shown(on: bool) -> void:
	PracticeMeter.shown = on
	if meter_view != null:
		meter_view.visible = on
	if _checks.has("meter"):
		_checks["meter"].set_pressed_no_signal(on)
	if _card != null and is_instance_valid(_card):
		_card._place()


func _fill_builds() -> void:
	if _builds == null:
		return
	_builds.clear()
	var names: PackedStringArray = practice.saved_build_names() if practice != null and practice.has_method("saved_build_names") else PackedStringArray()
	_builds.add_item("Load Saved Build" if not names.is_empty() else "No Saved Builds")
	for n in names:
		_builds.add_item(n)
	_builds.disabled = names.is_empty()
	_builds.select(0)


func _on_build_picked(index: int) -> void:
	if index <= 0:
		return
	var build_name := _builds.get_item_text(index)
	_builds.select(0)
	if _act("load_build", [build_name]):
		_notice("Loaded %s." % build_name)


func _add_bot(team: int) -> void:
	var d: ChampionData = _voyagers[_bot_choice] if _bot_choice >= 0 and _bot_choice < _voyagers.size() else _random_free()
	if d != null:
		practice.add_bot(team, d)


func _apply(key: String) -> void:
	if practice == null:
		return
	if key.begins_with("new_"):
		var k := key.substr(4)
		_set_default(k, _new_sliders[k].slider.value)


# ------------------------------------------------------ dummy settings

## The settings new dummies get (PracticeRange.dummy_defaults).
func _defaults() -> Dictionary:
	var d = practice.get("dummy_defaults") if practice != null else null
	return d if d is Dictionary else {}


func _set_default(key: String, value) -> void:
	var d = practice.get("dummy_defaults") if practice != null else null
	if d is Dictionary:
		d[key] = int(value) if key == "level" else value


## The settings for the next placed dummy: the defaults with the chosen
## kind and team.
func new_dummy_settings() -> Dictionary:
	for key in _pending.keys():
		if key.begins_with("new_"):
			_pending.erase(key)
			_apply(key)
	var s := _defaults().duplicate()
	s["kind"] = place_kind
	s["team"] = place_team
	if place_kind == TrainingDummy.Kind.MOVING:
		s["walks"] = true
	return s


## Opens the settings card for dummy `d`.
func open_dummy_card(d) -> void:
	if d == null or not is_instance_valid(d):
		return
	if _card != null and is_instance_valid(_card):
		_card.close()
	_card = PracticeDummyCard.new()
	_card.practice = practice
	_card.dummy = d
	_card.closed.connect(func() -> void:
		_card = null
		_dummy_sig = "?")
	add_child(_card)


func _update_dummy_list() -> void:
	if practice == null or _dummy_list == null:
		return
	var live: Array = practice.dummies.filter(func(x): return is_instance_valid(x))
	var sig := "%d|" % live.size()
	for d in live:
		sig += "%d:%d:%d:%d:%d:%d:%d;" % [d.get_instance_id(), d.kind, d.team, d.level, roundi(d.max_hp),
			roundi(d.armor), roundi(d.energy_resist)]
	if sig != _dummy_sig:
		_dummy_sig = sig
		_rebuild_dummy_list(live)
	for r in _dummy_rows:
		var d = r.dummy
		if is_instance_valid(d) and d.max_hp > 0.0:
			r.bar.value = d.hp / d.max_hp * 100.0


func _rebuild_dummy_list(live: Array) -> void:
	for c in _dummy_list.get_children():
		_dummy_list.remove_child(c)
		c.queue_free()
	_dummy_rows.clear()
	_dummy_head.text = ("On The Deck (%d)" % live.size()).to_upper()
	for d in live:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = _dot(TrainingDummy.TINTS[d.kind])
		b.text = "%s%s · Lv %d" % ["" if d.team != Game.TEAM_BLUE else "Ally ", dummy_name(d.kind), d.level]
		b.tooltip_text = "Click to change this dummy's settings"
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = DarkRelay.H_SM
		b.add_theme_font_size_override("font_size", DarkRelay.FS_SMALL)
		b.pressed.connect(open_dummy_card.bind(d))
		var row := _row()
		row.add_child(b)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(70, 6)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill := StyleBoxFlat.new()
		fill.bg_color = Game.team_color(d.team)
		fill.set_corner_radius_all(3)
		var back := StyleBoxFlat.new()
		back.bg_color = DarkRelay.INSET
		back.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", back)
		row.add_child(bar)
		var res := DarkRelay.label("Res %d/%d" % [roundi(d.armor), roundi(d.energy_resist)], DarkRelay.FS_SMALL, DarkRelay.TEXT_2)
		res.custom_minimum_size.x = 74
		res.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(res)
		var x := _small_button("X", func() -> void:
			_act("remove_dummy", [d])
			_dummy_sig = "?")
		row.add_child(x)
		_dummy_list.add_child(row)
		_dummy_rows.append({"dummy": d, "bar": bar})
	_fit_height.call_deferred()


# --------------------------------------------------------------- labels

func _update_labels() -> void:
	var p = practice.player if practice != null else null
	if p != null and is_instance_valid(p):
		_level_num.text = str(p.level)
		_gold_num.text = "Free" if PracticeRange.free_items else _thousands(p.gold)
	for key in _checks:
		if key != "meter":
			_checks[key].set_pressed_no_signal(_flag(key))


func _update_clock() -> void:
	var paused := _flag("clock_paused")
	for b in _pause_buttons:
		b.text = "Resume" if paused else "Pause"
	if _clock != null and practice != null:
		_clock.text = practice.clock_text()


## A dummy kind's name in Title Case ("Fights Back"), for buttons and titles.
static func dummy_name(kind: int) -> String:
	return String(TrainingDummy.NAMES[kind]).capitalize()


static func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out
